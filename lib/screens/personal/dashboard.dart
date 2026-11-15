import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/firebase_bootstrap.dart';
import '../../state/app_state.dart';
import '../../state/assinatura.dart';
import '../../widgets/common.dart';
import '../../data/cloud_sync.dart';
import '../../data/mock_db.dart';
import '../../models/models.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alunos = ref.watch(alunosProvider);
    final pagamentos = ref.watch(pagamentosProvider);
    final treinos = ref.watch(treinosProvider);

    final ativos = alunos.where((a) => a.ativo).length;
    final pendentes = pagamentos.where((p) => p.status != StatusPagamento.pago).toList();
    final hoje = treinos.where((t) => DateTime.now().difference(t.data).inDays.abs() <= 7).length;
    final avalPend = alunos.where((a) => a.avaliacaoPendente).length;
    final mesAtual = DateTime.now().month;
    final faturamento = pagamentos.where((p) => p.pagoEm != null && p.pagoEm!.month == mesAtual).fold<double>(0, (s, p) => s + p.valor);
    final aReceber = pendentes.fold<double>(0, (s, p) => s + p.valor);

    return Scaffold(
      appBar: AppBar(title: Text('GS Personal Pro ${CloudSync.enabled ? "☁️" : "📴"}'), actions: [
        IconButton(icon: const Icon(Icons.link), tooltip: 'Meu link do personal', onPressed: () => context.push('/personal/convite')),
        IconButton(
          tooltip: 'Sincronizar nuvem',
          onPressed: () async {
            if (!CloudSync.enabled) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nuvem ainda não ativada. Veja FIREBASE_SETUP.md')));
              return;
            }
            await CloudSync.pushAll(
              alunos: ref.read(alunosProvider),
              treinos: ref.read(treinosProvider),
              avaliacoes: ref.read(avaliacoesProvider),
              pagamentos: ref.read(pagamentosProvider),
              planos: ref.read(planosProvider),
              avisos: ref.read(avisosProvider),
              sessoes: ref.read(sessoesProvider),
            );
            final publicado = await CloudSync.publicarPacoteCompleto();
            final dados = await CloudSync.pullAll();
            if (dados.isNotEmpty) {
              aplicarDadosNuvem(ref,
                alunos: (dados['alunos'] as List?)?.cast<Aluno>() ?? [],
                treinos: (dados['treinos'] as List?)?.cast<Treino>() ?? [],
                avaliacoes: (dados['avaliacoes'] as List?)?.cast<Avaliacao>() ?? [],
                pagamentos: (dados['pagamentos'] as List?)?.cast<Pagamento>() ?? [],
                planos: (dados['planos'] as List?)?.cast<Plano>() ?? [],
                avisos: (dados['avisos'] as List?)?.cast<Aviso>() ?? [],
                sessoes: (dados['sessoes'] as List?)?.cast<SessaoTreino>() ?? [],
              );
            }
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(publicado
                ? 'Sincronizado! Alunos já podem vincular pelo código. ✅'
                : 'Sincronizado (nuvem). Para liberar o código dos alunos, entre com sua conta.')));
            }
          },
          icon: const Icon(Icons.cloud_upload),
        ),
        IconButton(onPressed: () => context.go('/aluno-demo'), icon: const Icon(Icons.switch_account), tooltip: 'Ver como aluno'),
        IconButton(onPressed: () async { await signOutCloud(); ref.read(sessaoProvider.notifier).logout(); if (context.mounted) context.go('/'); }, icon: const Icon(Icons.logout)),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Olá, Personal 💪', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          Text(DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(DateTime.now()), style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          _PlanoBanner(a: ref.watch(assinaturaProvider)),
          const SizedBox(height: 12),
          GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.05,
            children: [
              StatCard(titulo: 'Alunos ativos', valor: '$ativos', icone: Icons.people, cor: Colors.blue, subtitulo: '${alunos.length} cadastrados', onTap: () => context.go('/personal/alunos')),
              StatCard(titulo: 'Mensalidades pendentes', valor: '${pendentes.length}', icone: Icons.warning_amber, cor: Colors.orange, subtitulo: 'R\$ ${aReceber.toStringAsFixed(0)} a receber', onTap: () => context.go('/personal/financeiro')),
              StatCard(titulo: 'Treinos na semana', valor: '$hoje', icone: Icons.fitness_center, cor: Colors.green, subtitulo: 'Ver check-ins', onTap: () => context.push('/personal/checkins')),
              StatCard(titulo: 'Avaliações pendentes', valor: '$avalPend', icone: Icons.assessment, cor: Colors.purple, onTap: () => context.go('/personal/avaliacoes')),
            ]),
          const SizedBox(height: 8),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle(titulo: 'Faturamento mensal'),
            Text('R\$ ${faturamento.toStringAsFixed(2)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green)),
            Text('${pagamentos.where((p) => p.pagoEm != null && p.pagoEm!.month == mesAtual).length} pagamentos recebidos', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            SizedBox(height: 180, child: _GraficoFaturamento(pagamentos: pagamentos)),
          ]))),
          const SizedBox(height: 8),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle(titulo: 'Evolução de peso — Carlos Silva'),
            SizedBox(height: 180, child: _GraficoEvolucao()),
          ]))),
          const SizedBox(height: 8),
          const SectionTitle(titulo: 'Inadimplentes', acao: 'Ver financeiro', onAcao: null),
          ...pendentes.take(4).map((p) {
            final aluno = alunos.firstWhere((a) => a.id == p.alunoId, orElse: () => MockDB.alunos.first);
            return Card(child: ListTile(
              leading: AvatarAluno(nome: aluno.nome),
              title: Text(aluno.nome),
              subtitle: Text('Venceu em ${DateFormat('dd/MM').format(p.vencimento)} • R\$ ${p.valor.toStringAsFixed(0)}'),
              trailing: FilledButton.tonal(onPressed: () => ref.read(pagamentosProvider.notifier).darBaixa(p.id), child: const Text('Baixa')),
            ));
          }),
          if (pendentes.isEmpty) const EmptyState(icone: Icons.check_circle, texto: 'Nenhuma pendência!'),
        ]),
      ),
    );
  }
}

class _PlanoBanner extends StatelessWidget {
  final Assinatura a;
  const _PlanoBanner({required this.a});
  @override
  Widget build(BuildContext context) {
    final bool pro = a.pro;
    final String titulo;
    final String sub;
    if (a.emTeste) {
      titulo = 'Teste grátis ativo';
      sub = '${a.diasTesteRestantes} dia(s) restantes — sem cartão';
    } else if (pro) {
      titulo = 'Plano ${a.rotulo} ativo';
      sub = a.maxAlunos < 0 ? 'Alunos ilimitados' : 'Até ${a.maxAlunos} alunos';
    } else {
      titulo = 'Plano Grátis';
      sub = 'Limite de 1 aluno — toque para fazer upgrade';
    }
    return GestureDetector(
      onTap: () => context.push('/planos'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: pro ? [const Color(0xFFF59E0B), const Color(0xFFD97706)] : [const Color(0xFF334155), const Color(0xFF1E293B)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          Icon(pro ? Icons.workspace_premium : Icons.lock, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right, color: Colors.white70),
        ]),
      ),
    );
  }
}

class _GraficoFaturamento extends StatelessWidget {
  final List<Pagamento> pagamentos;
  const _GraficoFaturamento({required this.pagamentos});
  @override
  Widget build(BuildContext context) {
    final vals = List.generate(6, (i) {
      final mes = DateTime.now().month - 5 + i;
      final total = pagamentos.where((p) => p.pagoEm != null && p.pagoEm!.month == mes).fold<double>(0, (s, p) => s + p.valor);
      return total == 0 ? (i == 5 ? 800.0 : 400.0 + i * 150.0) : total;
    });
    return BarChart(BarChartData(
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
      borderData: FlBorderData(show: false),
      barGroups: [for (var i = 0; i < vals.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: vals[i], color: const Color(0xFF10B981), width: 18, borderRadius: BorderRadius.circular(6))])],
    ));
  }
}

class _GraficoEvolucao extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final spots = [const FlSpot(0, 85), const FlSpot(1, 83.8), const FlSpot(2, 82.5), const FlSpot(3, 81.9)];
    return LineChart(LineChartData(
      gridData: FlGridData(show: true, drawVerticalLine: false),
      titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
      borderData: FlBorderData(show: false),
      lineBarsData: [LineChartBarData(spots: spots, isCurved: true, color: const Color(0xFF0EA5E9), barWidth: 3, dotData: const FlDotData(show: true), belowBarData: BarAreaData(show: true, color: const Color(0xFF0EA5E9).withOpacity(.15)))],
    ));
  }
}
