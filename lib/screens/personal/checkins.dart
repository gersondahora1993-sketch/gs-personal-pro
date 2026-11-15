import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/mock_db.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// Personal acompanha quem treinou: check-in (início) e check-out (fim).
class CheckinsScreen extends ConsumerStatefulWidget {
  const CheckinsScreen({super.key});
  @override
  ConsumerState<CheckinsScreen> createState() => _CheckinsScreenState();
}

class _CheckinsScreenState extends ConsumerState<CheckinsScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }

  String _nomeAluno(String id, List<Aluno> alunos) {
    try { return alunos.firstWhere((a) => a.id == id).nome; } catch (_) { return '?'; }
  }

  String _treinoTitulo(String treinoId, String alunoId) {
    try {
      final t = MockDB.treinos.firstWhere((t) => t.id == treinoId);
      return 'Treino ${t.letra} — ${t.titulo}';
    } catch (_) { return 'Treino'; }
  }

  List<Widget> _ultimas(List<SessaoTreino> sessoes, List<Aluno> alunos) {
    final ord = List<SessaoTreino>.from(sessoes)..sort((a, b) => b.inicio.compareTo(a.inicio));
    return [
      for (final ss in ord.take(30))
        Card(child: ListTile(
          leading: Icon(ss.emAndamento ? Icons.play_circle : Icons.check_circle, color: ss.emAndamento ? Colors.orange : Colors.green),
          title: Text('${_nomeAluno(ss.alunoId, alunos)} — ${_treinoTitulo(ss.treinoId, ss.alunoId)}'),
          subtitle: Text('${DateFormat('dd/MM HH:mm').format(ss.inicio)} • ${ss.emAndamento ? 'em treino' : ss.duracaoFmt}${ss.nota != null ? ' • nota ${ss.nota}/5' : ''}${ss.feedback != null && ss.feedback!.isNotEmpty ? '\n"${ss.feedback}"' : ''}'),
        )),
    ];
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final alunos = ref.watch(alunosProvider).where((a) => a.ativo).toList();
    final sessoes = ref.watch(sessoesProvider);
    final hoje = DateTime.now();
    final deHoje = sessoes.where((s) => s.inicio.year == hoje.year && s.inicio.month == hoje.month && s.inicio.day == hoje.day).toList()
      ..sort((a, b) => b.inicio.compareTo(a.inicio));

    Widget statusAluno(Aluno a) {
      final s = deHoje.where((x) => x.alunoId == a.id).toList()..sort((x, y) => y.inicio.compareTo(x.inicio));
      if (s.isEmpty) {
        return const Chip(label: Text('Não treinou'), backgroundColor: Color(0xFFF1F5F9));
      }
      final ult = s.first;
      if (ult.emAndamento) {
        return Chip(label: Text('Treinando desde ${DateFormat('HH:mm').format(ult.inicio)}'), backgroundColor: const Color(0xFFFEF3C7));
      }
      return Chip(label: Text('Treinou ${ult.duracaoFmt}'), backgroundColor: const Color(0xFFDCFCE7));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Presença — check-in/out'), bottom: TabBar(controller: _tab, tabs: const [Tab(text: 'Hoje'), Tab(text: 'Histórico')])),
      body: TabBarView(controller: _tab, children: [
        // HOJE
        ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: alunos.length + 1,
          itemBuilder: (c, i) {
            if (i == 0) {
              final treinaram = deHoje.where((s) => !s.emAndamento).map((s) => s.alunoId).toSet().length;
              final emTreino = deHoje.where((s) => s.emAndamento).length;
              return Card(color: Colors.blue.shade50, child: Padding(padding: const EdgeInsets.all(14), child: Text('$treinaram de ${alunos.length} alunos treinaram hoje • $emTreino treinando agora', style: const TextStyle(fontWeight: FontWeight.bold))));
            }
            final a = alunos[i - 1];
            final lista = deHoje.where((x) => x.alunoId == a.id).toList();
            return Card(child: ExpansionTile(
              leading: AvatarAluno(nome: a.nome, fotoUrl: a.fotoUrl),
              title: Text(a.nome),
              subtitle: statusAluno(a),
              children: lista.isEmpty
                  ? [const ListTile(title: Text('Sem registro hoje.', style: TextStyle(color: Colors.grey)))]
                  : [for (final s in lista) ListTile(
                      leading: Icon(s.emAndamento ? Icons.play_circle : Icons.check_circle, color: s.emAndamento ? Colors.orange : Colors.green),
                      title: Text(_treinoTitulo(s.treinoId, s.alunoId)),
                      subtitle: Text('Check-in ${DateFormat('HH:mm').format(s.inicio)}${s.fim != null ? ' • Check-out ${DateFormat('HH:mm').format(s.fim!)} (${s.duracaoFmt})' : ' • em treino'} • ${s.concluidos} exercícios${s.nota != null ? ' • nota ${s.nota}/5' : ''}'),
                    )],
            ));
          },
        ),
        // HISTÓRICO + ADERÊNCIA
        SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle(titulo: 'Aderência (últimos 7 dias)'),
            ...alunos.map((a) {
              final dias = sessoes.where((s) => s.alunoId == a.id && !s.emAndamento && hoje.difference(s.inicio).inDays < 7).map((s) => '${s.inicio.day}/${s.inicio.month}').toSet().length;
              return Card(child: ListTile(
                leading: AvatarAluno(nome: a.nome, fotoUrl: a.fotoUrl),
                title: Text(a.nome),
                subtitle: LinearProgressIndicator(value: dias / 7),
                trailing: Text('$dias/7 dias'),
              ));
            }),
            const SizedBox(height: 8),
            const SectionTitle(titulo: 'Últimas sessões'),
            ..._ultimas(sessoes, alunos),
          ]),
        ),
      ]),
    );
  }
}
