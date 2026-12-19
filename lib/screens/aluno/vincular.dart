import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/cloud_sync.dart';
import '../../data/mock_db.dart';
import '../../data/store.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Aluno vincula-se ao personal em 2 passos:
/// 1) cola o código/link; 2) escolhe o próprio nome na lista do personal
/// (baixada da nuvem) — assim nunca entra no perfil errado.
class VincularScreen extends ConsumerStatefulWidget {
  const VincularScreen({super.key});
  @override
  ConsumerState<VincularScreen> createState() => _VincularScreenState();
}

class _VincularScreenState extends ConsumerState<VincularScreen> {
  final tec = TextEditingController();
  String? erro;
  bool loading = false;
  String? _codigoOk;
  List<Aluno>? _candidatos;

  Future<void> _buscar() async {
    final codigo = extrairCodigoConvite(tec.text);
    if (codigo.isEmpty) { setState(() => erro = 'Cole o código (ex: GS-ABC123) ou o link do seu personal.'); return; }
    setState(() { loading = true; erro = null; _candidatos = null; });

    // 1) Valida o código na nuvem e lista os alunos do personal.
    Map<String, dynamic>? achado;
    List<Aluno> remotos = [];
    bool falhaRede = false;
    try {
      achado = await CloudSync.buscarPersonalPorCodigo(codigo);
      if (achado != null) {
        remotos = await CloudSync.listarAlunosPublicos(codigo);
      }
    } catch (_) {
      falhaRede = true;
    }

    if (!mounted) return;
    if (falhaRede) {
      // Sem internet ou sem permissão: tenta o modo local (mesmo aparelho).
      final esperado = await Store.getCodigoConvite();
      if (codigo != esperado) {
        setState(() { loading = false; erro = 'Sem conexão com a nuvem. Verifique a internet e tente de novo.'; });
        return;
      }
      setState(() { loading = false; _codigoOk = codigo; _candidatos = []; });
      return;
    }
    if (achado == null) {
      setState(() { loading = false; erro = 'Código não encontrado. Confira com seu personal.'; });
      return;
    }
    if (remotos.isEmpty) {
      setState(() { loading = false; erro = 'Código válido! Mas seu personal ainda não publicou a lista de alunos. Peça para ele abrir o app e tocar em sincronizar.'; });
      return;
    }
    setState(() { loading = false; _codigoOk = codigo; _candidatos = remotos; });
  }

  Future<void> _escolher(Aluno remoto) async {
    setState(() => loading = true);
    try {
      // Baixa treinos + avaliações dela e salva localmente.
      final treinos = await CloudSync.baixarTreinosAluno(_codigoOk!, remoto.id);
      final avs = await CloudSync.baixarAvaliacoesAluno(_codigoOk!, remoto.id);

      // Mescla no estado local (sem duplicar).
      final alunosAtuais = List<Aluno>.from(ref.read(alunosProvider));
      final idx = alunosAtuais.indexWhere((a) => a.id == remoto.id);
      final vinculado = remoto.vincular(_codigoOk!, personalUid: remoto.personalUid);
      if (idx >= 0) {
        alunosAtuais[idx] = vinculado;
      } else {
        alunosAtuais.add(vinculado);
      }
      MockDB.alunos = List.from(alunosAtuais);
      await Store.save(alunos: MockDB.alunos, treinos: MockDB.treinos, avaliacoes: MockDB.avaliacoes, pagamentos: MockDB.pagamentos, planos: MockDB.planos, avisos: MockDB.avisos, usuarios: MockDB.usuarios);

      final treinosAtuais = List<Treino>.from(ref.read(treinosProvider));
      for (final t in treinos) {
        final i = treinosAtuais.indexWhere((x) => x.id == t.id);
        if (i >= 0) { treinosAtuais[i] = t; } else { treinosAtuais.add(t); }
      }
      MockDB.treinos = List.from(treinosAtuais);

      final avsAtuais = List<Avaliacao>.from(ref.read(avaliacoesProvider));
      for (final a in avs) {
        if (!avsAtuais.any((x) => x.id == a.id)) avsAtuais.add(a);
      }
      MockDB.avaliacoes = List.from(avsAtuais);
      await Store.save(alunos: MockDB.alunos, treinos: MockDB.treinos, avaliacoes: MockDB.avaliacoes, pagamentos: MockDB.pagamentos, planos: MockDB.planos, avisos: MockDB.avisos, usuarios: MockDB.usuarios);

      ref.read(alunosProvider.notifier).reload();
      ref.read(treinosProvider.notifier).reload();
      ref.read(avaliacoesProvider.notifier).reload();
      ref.read(sessaoProvider.notifier).comoAluno(remoto.id);
    } catch (e) {
      if (mounted) {
        setState(() { loading = false; erro = 'Falha ao baixar seus dados. Tente de novo. ($e)'; });
        return;
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vinculado! Seus treinos foram baixados. 🎉')));
      context.go('/aluno');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vincular meu personal')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.link, size: 56, color: Color(0xFF0EA5E9)),
          const SizedBox(height: 8),
          if (_candidatos == null) ...[
            const Text('Cole abaixo o código ou link que seu personal compartilhou:', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextField(controller: tec, decoration: const InputDecoration(labelText: 'Código ou link', hintText: 'GS-XXXXXX ou https://...'), maxLines: 3),
            if (erro != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(erro!, style: const TextStyle(color: Colors.red))),
            const SizedBox(height: 12),
            FilledButton(onPressed: loading ? null : _buscar, child: Text(loading ? 'Buscando...' : 'Buscar')),
          ] else if (_candidatos!.isEmpty) ...[
            // Modo local (mesmo aparelho): vincula o perfil escolhido na entrada.
            const Text('Código válido neste aparelho. Escolha seu perfil abaixo ou volte e entre como aluno:', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => context.go('/'), child: const Text('Escolher meu perfil')),
            if (erro != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(erro!, style: const TextStyle(color: Colors.red))),
          ] else ...[
            Text('Encontrei ${(_candidatos!).length} aluno(s). Toque no SEU nome:', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Expanded(child: ListView.builder(
              itemCount: _candidatos!.length,
              itemBuilder: (c, i) {
                final a = _candidatos![i];
                return Card(child: ListTile(
                  leading: AvatarAluno(nome: a.nome, fotoUrl: a.fotoUrl),
                  title: Text(a.nome),
                  subtitle: Text(a.telefone.isEmpty ? 'Toque para entrar' : a.telefone),
                  trailing: loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.chevron_right),
                  onTap: loading ? null : () => _escolher(a),
                ));
              },
            )),
            if (erro != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(erro!, style: const TextStyle(color: Colors.red))),
            TextButton(onPressed: loading ? null : () => setState(() { _candidatos = null; _codigoOk = null; }), child: const Text('Usar outro código')),
          ],
        ]),
      ),
    );
  }
}
