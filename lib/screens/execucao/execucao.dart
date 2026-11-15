import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/mock_db.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../state/assinatura.dart';

/// Execução do treino pelo aluno (estilo MFit):
/// check-in ao iniciar, vídeos por exercício, descanso entre séries,
/// registro de carga, check-out ao finalizar + feedback.
class ExecucaoTreinoScreen extends ConsumerStatefulWidget {
  final String treinoId;
  const ExecucaoTreinoScreen({super.key, required this.treinoId});
  @override
  ConsumerState<ExecucaoTreinoScreen> createState() => _ExecucaoTreinoScreenState();
}

class _ExecucaoTreinoScreenState extends ConsumerState<ExecucaoTreinoScreen> {
  Timer? _timer;

  @override
  void initState() { super.initState(); _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() {}); }); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  String _fmt(int s) {
    final m = s ~/ 60;
    if (m < 60) return '${m.toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
    return '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  void _descanso(int segundos) {
    var rest = segundos;
    showModalBottomSheet(context: context, isDismissible: false, builder: (c) => StatefulBuilder(builder: (c, setM) {
      Timer.periodic(const Duration(seconds: 1), (t) {
        if (rest <= 1) { t.cancel(); if (Navigator.canPop(c)) Navigator.pop(c); return; }
        rest--;
        setM(() {});
      });
      return Container(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Descanse', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(_fmt(rest), style: const TextStyle(fontSize: 56, fontWeight: FontWeight.bold, color: Color(0xFF0EA5E9))),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Pular descanso')),
      ]));
    }));
  }

  Future<void> _checkin(String alunoId, String alunoNome) async {
    final assinatura = ref.read(assinaturaProvider);
    if (!assinatura.ativa) {
      await showDialog(context: context, builder: (c) => AlertDialog(
        title: const Text('Recurso do GS Pro'),
        content: const Text('O check-in/check-out é um recurso do GS Pro. Assine para liberar.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Agora não')), FilledButton(onPressed: () { Navigator.pop(c); context.push('/planos'); }, child: const Text('Ver planos'))],
      ));
      return;
    }
    ref.read(sessoesProvider.notifier).iniciar(widget.treinoId, alunoId);
    ref.read(avisosProvider.notifier).add(Aviso(
      id: newId(), alunoId: alunoId, titulo: 'Check-in: $alunoNome começou a treinar',
      mensagem: 'Iniciou o treino às ${TimeOfDay.now().format(context)}.', data: DateTime.now()));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Check-in registrado às ${TimeOfDay.now().format(context)} 💪')));
  }

  Future<void> _checkout(SessaoTreino s, String alunoNome, int totalEx) async {
    int nota = 5;
    final fb = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, setD) => AlertDialog(
      title: const Text('Check-out — como foi?'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Avalie este treino:'),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 1; i <= 5; i++) IconButton(icon: Icon(Icons.star, color: i <= nota ? Colors.amber : Colors.grey), onPressed: () => setD(() => nota = i))]),
        TextField(controller: fb, decoration: const InputDecoration(labelText: 'Feedback (opcional)'), maxLines: 2),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Finalizar'))],
    )));
    if (ok != true) return;
    ref.read(sessoesProvider.notifier).concluir(s.id, nota: nota, feedback: fb.text);
    final atualizada = ref.read(sessoesProvider).firstWhere((x) => x.id == s.id);
    ref.read(avisosProvider.notifier).add(Aviso(
      id: newId(), alunoId: s.alunoId,
      titulo: 'Check-out: $alunoNome concluiu o treino',
      mensagem: '${atualizada.concluidos}/$totalEx exercícios em ${atualizada.duracaoFmt} • nota $nota/5${fb.text.isNotEmpty ? ' • "${fb.text}"' : ''}',
      data: DateTime.now()));
    if (mounted) {
      showDialog(context: context, builder: (c) => AlertDialog(
        title: const Text('Treino concluído! 🎉'),
        content: Text('${atualizada.concluidos}/$totalEx exercícios em ${atualizada.duracaoFmt}.\nSeu personal já foi avisado.'),
        actions: [FilledButton(onPressed: () { Navigator.pop(c); context.pop(); }, child: const Text('Fechar'))],
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessaoPerfil = ref.watch(sessaoProvider);
    final alunoId = sessaoPerfil.alunoId;
    final treinos = ref.watch(treinosProvider);
    Treino? treino;
    try { treino = treinos.firstWhere((t) => t.id == widget.treinoId); } catch (_) {}

    if (treino == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Treino não encontrado')));
    final t = treino;
    if (alunoId == null) {
      return Scaffold(appBar: AppBar(title: Text('Treino ${t.letra}')),
        body: const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Entre como aluno para executar este treino e registrar check-in/check-out.'))));
    }

    final sessoes = ref.watch(sessoesProvider);
    SessaoTreino? ativa;
    try { ativa = sessoes.lastWhere((s) => s.alunoId == alunoId && s.treinoId == t.id && s.emAndamento); } catch (_) {}
    final concluidas = sessoes.where((s) => s.alunoId == alunoId && s.treinoId == t.id && !s.emAndamento).length;

    String alunoNome() {
      try { return ref.read(alunosProvider).firstWhere((a) => a.id == alunoId).nome; } catch (_) { return 'Aluno'; }
    }

    return Scaffold(
      appBar: AppBar(title: Text('Treino ${t.letra} — ${t.titulo}')),
      body: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: ativa != null ? Colors.green.shade50 : Colors.blue.shade50,
          child: Row(children: [
            Icon(ativa != null ? Icons.timer : Icons.info_outline, color: ativa != null ? Colors.green : Colors.blue),
            const SizedBox(width: 8),
            Expanded(child: Text(
              ativa != null
                  ? 'Em treino • ${_fmt(DateTime.now().difference(ativa.inicio).inSeconds)} • ${ativa.concluidos}/${t.exercicios.length} concluídos'
                  : 'Toque em Iniciar para fazer check-in${concluidas > 0 ? ' • feito $concluidas x' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w600))),
          ])),
        Expanded(child: ListView.builder(padding: const EdgeInsets.all(12), itemCount: t.exercicios.length, itemBuilder: (c, i) {
          final ex = t.exercicios[i];
          final refEx = MockDB.exercicioById(ex.exercicioId);
          final feito = ativa?.checks[i] ?? false;
          return Card(color: feito ? Colors.green.shade50 : null, child: Padding(padding: const EdgeInsets.all(8), child: Column(children: [
            ListTile(
              leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(refEx.imagemUrl, width: 52, height: 52, fit: BoxFit.cover, errorBuilder: (ctx, e, s) => const Icon(Icons.fitness_center))),
              title: Text(refEx.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${ex.series}x ${ex.repeticoes} • Descanso ${ex.intervaloSeg}s • Carga ${ex.cargaInicial}kg'),
              trailing: IconButton(icon: const Icon(Icons.play_circle, color: Colors.red, size: 32), tooltip: 'Ver vídeo demonstrativo', onPressed: () => context.push('/video?exId=${refEx.id}')),
            ),
            Row(children: [
              Expanded(child: TextFormField(
                initialValue: '${ativa?.cargas[i] ?? ex.cargaInicial}',
                enabled: ativa != null,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Carga usada (kg)', isDense: true),
                onChanged: (v) { final d = double.tryParse(v.replaceAll(',', '.')); if (d != null && ativa != null) ref.read(sessoesProvider.notifier).definirCarga(ativa.id, i, d); },
              )),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: ativa == null ? null : () {
                  ref.read(sessoesProvider.notifier).toggleCheck(ativa!.id, i, null);
                  final agoraFeito = !(ativa.checks[i] ?? false);
                  if (agoraFeito && ex.intervaloSeg > 0) _descanso(ex.intervaloSeg);
                },
                child: Text(feito ? 'Concluído ✓' : 'Concluir'),
              ),
            ]),
          ])));
        })),
        SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: double.infinity, child: ativa == null
            ? FilledButton.icon(onPressed: () => _checkin(alunoId, alunoNome()), icon: const Icon(Icons.play_arrow), label: const Text('INICIAR TREINO (check-in)'))
            : FilledButton.icon(onPressed: () => _checkout(ativa!, alunoNome(), t.exercicios.length), icon: const Icon(Icons.stop_circle), label: const Text('FINALIZAR TREINO (check-out)'), style: FilledButton.styleFrom(backgroundColor: Colors.green))))),
      ]),
    );
  }
}
