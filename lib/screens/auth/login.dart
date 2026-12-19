import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/firebase_bootstrap.dart';
import '../../data/cloud_sync.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Email do suporte master — altere para o seu email de suporte.
const String kEmailSuporte = 'suporte@gspersonalpro.com.br';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final email = TextEditingController();
  final senha = TextEditingController();
  bool loading = false;
  String? erro;
  int _aba = 0; // 0 = Personal, 1 = Aluno
  bool _senhaVisivel = false;
  bool _lembrar = true;
  String? _sessaoAtivaEmail;

  static const _kEmail = 'gs_login_email_v1';
  static const _kLembrar = 'gs_login_lembrar_v1';

  @override
  void initState() {
    super.initState();
    _carregarLembranca();
  }

  Future<void> _carregarLembranca() async {
    final sp = await SharedPreferences.getInstance();
    final lembrar = sp.getBool(_kLembrar) ?? true;
    final salvo = sp.getString(_kEmail);
    final atual = usuarioAtual();
    if (!mounted) return;
    setState(() {
      _lembrar = lembrar;
      if (lembrar && salvo != null && salvo.isNotEmpty) email.text = salvo;
      if (atual != null && atual.email != null) {
        _sessaoAtivaEmail = atual.email;
        CloudSync.enabled = true;
        CloudSync.uid = atual.uid;
      }
    });
  }

  Future<void> _salvarLembranca() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kLembrar, _lembrar);
    if (_lembrar) {
      await sp.setString(_kEmail, email.text.trim());
    } else {
      await sp.remove(_kEmail);
    }
  }

  Future<void> _autenticar({required bool criar}) async {
    if (email.text.isEmpty || senha.text.isEmpty) {
      setState(() => erro = 'Informe email e senha.');
      return;
    }
    setState(() { loading = true; erro = null; });
    try {
      final cred = criar
          ? await signUpEmail(email.text.trim(), senha.text)
          : await signInEmail(email.text.trim(), senha.text);
      CloudSync.enabled = true;
      CloudSync.uid = cred.user?.uid;
      await _salvarLembranca();

      // Se acabou de criar conta, registra o usuário na lista de gestão
      if (criar && cred.user != null) {
        final emailDigitado = email.text.trim();
        final jaExiste = ref.read(usuariosProvider).any((u) => u.email == emailDigitado);
        if (!jaExiste) {
          ref.read(usuariosProvider.notifier).add(Usuario(
            id: cred.user!.uid,
            email: emailDigitado,
            nome: emailDigitado.split('@').first,
            dataCadastro: DateTime.now(),
            ativo: true,
            isSuporte: emailDigitado == kEmailSuporte,
          ));
        }
      }

      // Baixa os dados da nuvem (se já existirem)
      final dados = await CloudSync.pullAll();
      if (!mounted) return;
      if (dados.isNotEmpty) {
        aplicarDadosNuvem(ref,
          alunos: (dados['alunos'] as List?)?.cast<Aluno>() ?? [],
          treinos: (dados['treinos'] as List?)?.cast<Treino>() ?? [],
          avaliacoes: (dados['avaliacoes'] as List?)?.cast<Avaliacao>() ?? [],
          pagamentos: (dados['pagamentos'] as List?)?.cast<Pagamento>() ?? [],
          planos: (dados['planos'] as List?)?.cast<Plano>() ?? [],
          avisos: (dados['avisos'] as List?)?.cast<Aviso>() ?? [],
          usuarios: (dados['usuarios'] as List?)?.cast<Usuario>() ?? [],
          sessoes: (dados['sessoes'] as List?)?.cast<SessaoTreino>() ?? [],
        );
      }

      // Se for o email de suporte master, vai para gestão de usuários
      final emailDigitado = email.text.trim();
      if (emailDigitado == kEmailSuporte) {
        ref.read(sessaoProvider.notifier).comoSuporte(email: emailDigitado);
        if (!mounted) return;
        context.go('/suporte/usuarios');
      } else {
        await _entrarComoPersonal(email: emailDigitado);
      }
    } catch (e) {
      setState(() => erro = 'Não foi possível entrar. Verifique email/senha ou se a nuvem está ativada.\n($e)');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// Entra como personal.
  Future<void> _entrarComoPersonal({String? email}) async {
    ref.read(sessaoProvider.notifier).comoPersonal(email: email);
    if (!mounted) return;
    context.go('/personal');
  }

  @override
  Widget build(BuildContext context) {
    final alunos = ref.watch(alunosProvider);
    final online = CloudSync.enabled;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 12),
            // Logo do app
            Center(child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset('assets/icon/app_icon.png', width: 120, height: 120, fit: BoxFit.cover),
            )),
            const SizedBox(height: 16),
            const Center(child: Text('GS Personal Pro', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold))),
            const SizedBox(height: 4),
            Center(child: Text(online ? 'Nuvem conectada ☁️' : 'Sua academia na palma da mão', style: const TextStyle(color: Colors.grey, fontSize: 14))),
            const SizedBox(height: 24),
            // Abas Personal / Aluno
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, icon: Icon(Icons.admin_panel_settings), label: Text('Personal')),
                ButtonSegment(value: 1, icon: Icon(Icons.person), label: Text('Aluno')),
              ],
              selected: {_aba},
              onSelectionChanged: (s) => setState(() { _aba = s.first; erro = null; }),
              showSelectedIcon: false,
              style: ButtonStyle(
                minimumSize: WidgetStateProperty.all(const Size.fromHeight(48)),
              ),
            ),
            const SizedBox(height: 24),
            if (_aba == 0) ...[
              // ===== PERSONAL =====
              if (_sessaoAtivaEmail != null)
                Card(color: Colors.green.shade50, child: ListTile(
                  leading: const Icon(Icons.verified_user, color: Colors.green),
                  title: Text('Continuar como $_sessaoAtivaEmail'),
                  subtitle: const Text('Sua sessão está salva neste aparelho'),
                  trailing: FilledButton(onPressed: _entrarComoPersonal, child: const Text('Entrar')),
                )),
              if (_sessaoAtivaEmail != null) const SizedBox(height: 12),
              TextField(controller: email, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)), keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 12),
              TextField(
                controller: senha,
                decoration: InputDecoration(
                  labelText: 'Senha',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_senhaVisivel ? Icons.visibility_off : Icons.visibility),
                    tooltip: _senhaVisivel ? 'Ocultar senha' : 'Mostrar senha',
                    onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
                  ),
                ),
                obscureText: !_senhaVisivel,
              ),
              Row(children: [
                Checkbox(value: _lembrar, onChanged: (v) => setState(() => _lembrar = v ?? true)),
                const Expanded(child: Text('Lembrar de mim neste aparelho')),
              ]),
              if (erro != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(erro!, style: const TextStyle(color: Colors.red, fontSize: 12))),
              const SizedBox(height: 16),
              FilledButton(onPressed: loading ? null : () => _autenticar(criar: false), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)), child: Text(loading ? 'Conectando...' : 'Entrar')),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: loading ? null : () => _autenticar(criar: true), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: const Text('Criar conta')),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _entrarComoPersonal,
                icon: const Icon(Icons.offline_bolt),
                label: const Text('Continuar offline'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ] else ...[
              // ===== ALUNO =====
              FilledButton.icon(
                onPressed: () {
                  if (alunos.any((a) => a.ativo)) {
                    ref.read(sessaoProvider.notifier).comoAluno(
                      alunos.firstWhere((a) => a.ativo).id,
                    );
                  }
                  context.go('/aluno/vincular');
                },
                icon: const Icon(Icons.link),
                label: const Text('Tenho o código do meu personal'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              ),
              const SizedBox(height: 16),
              const Text('Ou continue num perfil deste aparelho:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              const SizedBox(height: 8),
              ...alunos.where((a) => a.ativo && a.vinculado).map((a) => Card(
                elevation: 0,
                color: const Color(0xFFF8FAFC),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: AvatarAluno(nome: a.nome, fotoUrl: a.fotoUrl),
                  title: Text(a.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(a.telefone),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () { ref.read(sessaoProvider.notifier).comoAluno(a.id); context.go('/aluno'); },
                ),
              )),
              if (alunos.where((a) => a.ativo && a.vinculado).isEmpty)
                const Padding(padding: EdgeInsets.all(16), child: Text('Nenhum perfil vinculado ainda.\nUse o código do seu personal acima. 👆', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
            ],
          ]),
        ),
      ),
    );
  }
}
