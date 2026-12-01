import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../state/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../core/report.dart';

class FinanceiroScreen extends ConsumerStatefulWidget {
  const FinanceiroScreen({super.key});
  @override
  ConsumerState<FinanceiroScreen> createState() => _FinanceiroScreenState();
}
class _FinanceiroScreenState extends ConsumerState<FinanceiroScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }
  @override
  Widget build(BuildContext context) {
    final pagamentos = ref.watch(pagamentosProvider);
    final alunos = ref.watch(alunosProvider);
    final recebidos = pagamentos.where((p) => p.status == StatusPagamento.pago).fold<double>(0, (s, p) => s + p.valor);
    final aReceber = pagamentos.where((p) => p.status != StatusPagamento.pago).fold<double>(0, (s, p) => s + p.valor);
    final inadimplentes = pagamentos.where((p) => p.status == StatusPagamento.atrasado).toList();
    String nome(String id) { try { return alunos.firstWhere((a) => a.id == id).nome; } catch (_) { return '?'; } }
    return Scaffold(
      appBar: AppBar(title: const Text('Financeiro'), bottom: TabBar(controller: _tab, tabs: const [Tab(text: 'Resumo'), Tab(text: 'Mensalidades')])),
      floatingActionButton: FloatingActionButton(onPressed: _novaCobranca, child: const Icon(Icons.add)),
      body: TabBarView(controller: _tab, children: [
        SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
          Row(children: [
            Expanded(child: StatCard(titulo: 'Recebido (mês)', valor: 'R\$ ${recebidos.toStringAsFixed(0)}', icone: Icons.trending_up, cor: Colors.green)),
            const SizedBox(width: 8),
            Expanded(child: StatCard(titulo: 'A receber', valor: 'R\$ ${aReceber.toStringAsFixed(0)}', icone: Icons.pending, cor: Colors.orange)),
          ]),
          const SizedBox(height: 8),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle(titulo: 'Relatório de faturamento'),
            Text('Total recebido: R\$ ${recebidos.toStringAsFixed(2)}'),
            Text('Inadimplência: ${inadimplentes.length} aluno(s) — R\$ ${inadimplentes.fold<double>(0, (s, p) => s + p.valor).toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => gerarRelatorioFaturamento(pagamentos: pagamentos, alunos: alunos), icon: const Icon(Icons.picture_as_pdf), label: const Text('Exportar relatório PDF')),
          ]))),
          const SizedBox(height: 8),
          const SectionTitle(titulo: 'Lembretes de vencimento'),
          ...pagamentos.where((p) => p.status != StatusPagamento.pago).take(5).map((p) => Card(child: ListTile(
            leading: const Icon(Icons.notifications, color: Colors.orange),
            title: Text('${nome(p.alunoId)} — R\$ ${p.valor.toStringAsFixed(0)}'),
            subtitle: Text('Vence ${DateFormat('dd/MM/yyyy').format(p.vencimento)}'),
            trailing: TextButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lembrete enviado para ${nome(p.alunoId)}'))), child: const Text('Lembrar')),
          ))),
        ])),
        ListView.builder(padding: const EdgeInsets.all(12), itemCount: pagamentos.length, itemBuilder: (c, i) {
          final p = pagamentos[i];
          final st = p.status;
          return Card(child: ListTile(
            leading: Icon(st == StatusPagamento.pago ? Icons.check_circle : Icons.warning, color: st == StatusPagamento.pago ? Colors.green : Colors.red),
            title: Text('${nome(p.alunoId)} — R\$ ${p.valor.toStringAsFixed(2)}'),
            subtitle: Text('Venc: ${DateFormat('dd/MM/yyyy').format(p.vencimento)} • ${st.name} • ${p.metodo}'),
            trailing: st != StatusPagamento.pago ? FilledButton.tonal(onPressed: () => ref.read(pagamentosProvider.notifier).darBaixa(p.id), child: const Text('Baixa')) : null,
          ));
        }),

      ]),
    );
  }
  void _novaCobranca() {
    final alunos = ref.read(alunosProvider);
    String? alunoId = alunos.isNotEmpty ? alunos.first.id : null;
    final valor = TextEditingController(text: '150');
    showDialog(context: context, builder: (c) => AlertDialog(title: const Text('Nova mensalidade'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<String>(value: alunoId, items: [for (final a in alunos) DropdownMenuItem(value: a.id, child: Text(a.nome))], onChanged: (v) => alunoId = v),
      TextField(controller: valor, decoration: const InputDecoration(labelText: 'Valor R\$'), keyboardType: TextInputType.number),
    ]), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')), FilledButton(onPressed: () {
      if (alunoId == null) return;
      ref.read(pagamentosProvider.notifier).add(Pagamento(id: newId(), alunoId: alunoId!, valor: double.tryParse(valor.text.replaceAll(',', '.')) ?? 150, vencimento: DateTime.now().add(const Duration(days: 30))));
      Navigator.pop(c);
    }, child: const Text('Lançar'))]));
  }
}
