import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../state/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class AlunoAreaScreen extends ConsumerWidget {
  const AlunoAreaScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessao = ref.watch(sessaoProvider);
    final alunoId = sessao.alunoId;
    if (alunoId == null) return const Scaffold(body: Center(child: Text('Selecione um aluno no login')));
    final aluno = ref.watch(alunosProvider).firstWhere((a) => a.id == alunoId);
    final treinos = ref.watch(treinosProvider).where((t) => t.alunoId == alunoId).toList();
    final avaliacoes = ref.watch(avaliacoesProvider).where((a) => a.alunoId == alunoId).toList();
    final avisos = ref.watch(avisosProvider).where((n) => n.alunoId == alunoId).toList();
    final pagamentos = ref.watch(pagamentosProvider).where((p) => p.alunoId == alunoId).toList();
    final ativa = ref.watch(sessoesProvider.notifier).ativaDe(alunoId);
    return Scaffold(
      appBar: AppBar(title: const Text('Meu treino'), actions: [
        IconButton(icon: const Icon(Icons.logout), onPressed: () { ref.read(sessaoProvider.notifier).logout(); context.go('/'); }),
      ]),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
          AvatarAluno(nome: aluno.nome, radius: 28),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Olá, ${aluno.nome.split(' ').first}! 💪', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('Objetivo: ${aluno.objetivo.label}'),
          ])),
        ]))),
        if (!aluno.vinculado)
          Card(color: Colors.orange.shade50, child: ListTile(
            leading: const Icon(Icons.link, color: Colors.orange),
            title: const Text('Vincular meu personal'),
            subtitle: const Text('Cole o código/link que ele te enviou'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/aluno/vincular'),
          ))
        else
          Card(color: Colors.green.shade50, child: ListTile(
            leading: const Icon(Icons.verified, color: Colors.green),
            title: const Text('Vinculado ao seu personal'),
            subtitle: Text('Código ${aluno.codigoPersonal}'),
          )),
        if (ativa != null)
          Card(color: Colors.green.shade100, child: ListTile(
            leading: const Icon(Icons.timer, color: Colors.green),
            title: const Text('Treino em andamento'),
            subtitle: const Text('Toque para continuar de onde parou'),
            trailing: const Icon(Icons.play_arrow),
            onTap: () => context.push('/execucao/${ativa.treinoId}'),
          )),
        if (avisos.where((n) => !n.lido).isNotEmpty)
          Card(color: Colors.blue.shade50, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Avisos do personal', style: TextStyle(fontWeight: FontWeight.bold)),
            ...avisos.where((n) => !n.lido).map((n) => ListTile(title: Text(n.titulo), subtitle: Text(n.mensagem), trailing: TextButton(onPressed: () => ref.read(avisosProvider.notifier).marcarLido(n.id), child: const Text('OK')))),
          ]))),
        const SectionTitle(titulo: 'Meus treinos de hoje'),
        ...treinos.map((t) => Card(child: ListTile(
          leading: CircleAvatar(child: Text(t.letra)),
          title: Text('Treino ${t.letra} — ${t.titulo}'),
          subtitle: Text('${t.exercicios.length} exercícios com vídeo • tocar para iniciar'),
          trailing: const Icon(Icons.play_arrow, color: Colors.green),
          onTap: () => context.push('/execucao/${t.id}'),
        ))),
        const SizedBox(height: 8),
        const Text('Minha evolução (peso)', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 170, child: Card(child: Padding(padding: const EdgeInsets.all(12), child: avaliacoes.isEmpty
          ? const Center(child: Text('Sem avaliações ainda'))
          : LineChart(LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
              borderData: FlBorderData(show: false),
              lineBarsData: [LineChartBarData(spots: [for (var i = 0; i < avaliacoes.length; i++) FlSpot(i.toDouble(), avaliacoes[i].peso)], isCurved: true, color: Colors.green, barWidth: 3, dotData: const FlDotData(show: true))],
            ))))),
        const SizedBox(height: 8),
        const Text('Minhas avaliações', style: TextStyle(fontWeight: FontWeight.bold)),
        ...avaliacoes.map((av) => Card(child: ListTile(
          leading: const Icon(Icons.assessment, color: Colors.purple),
          title: Text('${av.peso.toStringAsFixed(1)} kg • IMC ${av.imc.toStringAsFixed(1)}'),
          subtitle: Text(DateFormat('dd/MM/yyyy').format(av.data)),
          onTap: () => context.push('/personal/avaliacoes/${av.id}'),
        ))),
        const SizedBox(height: 8),
        const Text('Mensalidades', style: TextStyle(fontWeight: FontWeight.bold)),
        ...pagamentos.map((p) => Card(child: ListTile(
          leading: Icon(p.pagoEm != null ? Icons.check_circle : Icons.pending, color: p.pagoEm != null ? Colors.green : Colors.orange),
          title: Text('R\$ ${p.valor.toStringAsFixed(2)}'),
          subtitle: Text('Venc: ${DateFormat('dd/MM/yyyy').format(p.vencimento)}'),
        ))),
      ])),
    );
  }
}
