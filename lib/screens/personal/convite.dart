import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/cloud_sync.dart';
import '../../data/store.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Convite/link do personal: aluno entra pelo código e fica vinculado.
class ConviteScreen extends ConsumerStatefulWidget {
  const ConviteScreen({super.key});
  @override
  ConsumerState<ConviteScreen> createState() => _ConviteScreenState();
}

class _ConviteScreenState extends ConsumerState<ConviteScreen> {
  late Future<String> _fut;
  bool _publicando = false;
  @override
  void initState() { super.initState(); _fut = Store.getCodigoConvite(); }

  Future<void> _compartilhar(String codigo) async {
    await Share.share(linkConvite(codigo), subject: 'Treine comigo no GS Personal Pro');
  }

  Future<void> _publicarAgora(String codigo) async {
    setState(() => _publicando = true);
    final ok = await CloudSync.publicarPacoteCompleto();
    if (!mounted) return;
    setState(() => _publicando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok
      ? 'Publicado! Seus alunos já podem vincular com o código $codigo. ✅'
      : 'Não foi possível publicar. Verifique se você está logado e com internet.')));
  }

  @override
  Widget build(BuildContext context) {
    final vinculados = ref.watch(alunosProvider).where((a) => a.vinculado).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Meu link do personal')),
      body: FutureBuilder<String>(
        future: _fut,
        builder: (c, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final codigo = snap.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              GestureDetector(
                onTap: () { Clipboard.setData(ClipboardData(text: codigo)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código copiado!'))); },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF0EA5E9), Color(0xFF10B981)]), borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    const Text('Seu código do personal (toque para copiar)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(codigo, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2)),
                    Text('gs-personal-pro.web.app/join/$codigo', style: const TextStyle(color: Colors.white70, fontSize: 12), textAlign: TextAlign.center),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: () => _compartilhar(codigo), icon: const Icon(Icons.share), label: const Text('Compartilhar link (WhatsApp, etc.)')),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _publicando ? null : () => _publicarAgora(codigo),
                icon: const Icon(Icons.cloud_upload),
                label: Text(_publicando ? 'Publicando...' : 'Publicar alunos e treinos agora'),
              ),
              const SizedBox(height: 8),
              if (CloudSync.uid != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                  child: const Text('✓ Código da sua conta: igual em todos os aparelhos. O aluno valida pela nuvem.', style: TextStyle(fontSize: 12)),
                )
              else
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
                      title: const Text('Regenerar código?'),
                      content: const Text('Alunos com o código antigo precisarão do novo para vincular.'),
                      actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Regenerar'))],
                    ));
                    if (ok == true) setState(() => _fut = Store.regenerarCodigo());
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Gerar novo código'),
                ),
              const SizedBox(height: 16),
              const Text('Como funciona', style: TextStyle(fontWeight: FontWeight.bold)),
              const Text('1. Compartilhe seu código ou link com o aluno.\n2. O aluno entra no app e toca em "Vincular meu personal".\n3. Seus treinos passam a aparecer para ele e cada treino gera check-in/check-out automático para você acompanhar.'),
              const SizedBox(height: 16),
              SectionTitle(titulo: 'Alunos vinculados (${vinculados.length})'),
              ...vinculados.map((a) => Card(child: ListTile(leading: AvatarAluno(nome: a.nome, fotoUrl: a.fotoUrl), title: Text(a.nome), subtitle: Text(a.telefone)))),
              if (vinculados.isEmpty) const Text('Nenhum aluno vinculado pelo código ainda.', style: TextStyle(color: Colors.grey)),
            ]),
          );
        },
      ),
    );
  }
}
