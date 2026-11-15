import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../state/app_state.dart';
import '../../models/models.dart';
import '../../core/utils.dart';
import '../../widgets/common.dart';
import '../../widgets/foto_evolucao.dart';

class AvaliacoesScreen extends ConsumerWidget {
  const AvaliacoesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avaliacoes = ref.watch(avaliacoesProvider);
    final alunos = ref.watch(alunosProvider);
    final pend = alunos.where((a) => a.avaliacaoPendente).toList();
    String nome(String id) { try { return alunos.firstWhere((a) => a.id == id).nome; } catch (_) { return '?'; } }
    return Scaffold(
      appBar: AppBar(title: const Text('Avaliações físicas')),
      floatingActionButton: FloatingActionButton(onPressed: () => context.push('/personal/avaliacoes/nova'), child: const Icon(Icons.add)),
      body: SingleChildScrollView(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (pend.isNotEmpty) Card(color: Colors.purple.shade50, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Avaliações pendentes', style: TextStyle(fontWeight: FontWeight.bold)),
          ...pend.map((a) => ListTile(leading: AvatarAluno(nome: a.nome), title: Text(a.nome), trailing: FilledButton(onPressed: () => context.push('/personal/avaliacoes/nova?alunoId=${a.id}'), child: const Text('Avaliar')))),
        ]))),
        const SectionTitle(titulo: 'Histórico'),
        ...avaliacoes.map((av) => Card(child: ListTile(
          leading: const Icon(Icons.monitor_weight, color: Colors.purple),
          title: Text('${nome(av.alunoId)} — ${av.peso.toStringAsFixed(1)}kg (IMC ${av.imc.toStringAsFixed(1)})'),
          subtitle: Text(DateFormat('dd/MM/yyyy').format(av.data)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/personal/avaliacoes/${av.id}'),
        ))),
      ])),
    );
  }
}

class AvaliacaoDetalheScreen extends ConsumerWidget {
  final String avaliacaoId;
  const AvaliacaoDetalheScreen({super.key, required this.avaliacaoId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final av = ref.watch(avaliacoesProvider).firstWhere((x) => x.id == avaliacaoId);
    final todas = ref.watch(avaliacoesProvider).where((x) => x.alunoId == av.alunoId).toList()..sort((a, b) => a.data.compareTo(b.data));
    return Scaffold(appBar: AppBar(title: const Text('Detalhe da avaliação')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
          Text('${av.peso.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          Text('IMC ${av.imc.toStringAsFixed(1)} — ${classificarIMC(av.imc)}', style: const TextStyle(color: Colors.grey)),
          const Divider(),
          _linha('Altura', '${av.altura.toStringAsFixed(2)} m'),
          _linha('Cintura', '${av.cintura} cm'),
          _linha('Abdômen', '${av.abdomen} cm'),
          _linha('Braço dir.', '${av.bracoDir} cm'),
          _linha('Coxa dir.', '${av.coxaDir} cm'),
          if (av.bracoEsq > 0) _linha('Braço esq.', '${av.bracoEsq} cm'),
          if (av.coxaEsq > 0) _linha('Coxa esq.', '${av.coxaEsq} cm'),
          if (av.pescoco > 0) _linha('Pescoço', '${av.pescoco} cm'),
          if (av.torax > 0) _linha('Tórax', '${av.torax} cm'),
          if (av.quadril > 0) _linha('Quadril', '${av.quadril} cm'),
          if (av.antebraco > 0) _linha('Antebraço', '${av.antebraco} cm'),
          if (av.panturrilha > 0) _linha('Panturrilha', '${av.panturrilha} cm'),
          if (av.gordura > 0) _linha('% Gordura', '${av.gordura}%'),
          _linha('Data', DateFormat('dd/MM/yyyy').format(av.data)),
          if (av.observacao.isNotEmpty) _linha('Obs', av.observacao),
        ]))),
        const SizedBox(height: 8),
        const Text('Evolução do peso', style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 180, child: Card(child: Padding(padding: const EdgeInsets.all(12), child: LineChart(LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
          borderData: FlBorderData(show: false),
          lineBarsData: [LineChartBarData(spots: [for (var i = 0; i < todas.length; i++) FlSpot(i.toDouble(), todas[i].peso)], isCurved: true, color: Colors.purple, barWidth: 3, dotData: const FlDotData(show: true))],
        ))))),
        const SizedBox(height: 8),
        const Text('Comparativo de fotos', style: TextStyle(fontWeight: FontWeight.bold)),
        const Text('Exibido somente com autorização do aluno.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 8),
        if (av.fotos.isEmpty)
          const Text('Nenhuma foto nesta avaliação.', style: TextStyle(color: Colors.grey))
        else
          SizedBox(
            height: 170,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: av.fotos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (c, i) => FotoThumb(path: av.fotos[i], width: 120, height: 170, onTap: () => verFotoGrande(context, av.fotos[i])),
            ),
          ),
      ])));
  }
  Widget _linha(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(k, style: const TextStyle(color: Colors.grey)), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))]));
}

class AvaliacaoFormScreen extends ConsumerStatefulWidget {
  final String? alunoPreselecionado;
  const AvaliacaoFormScreen({super.key, this.alunoPreselecionado});
  @override
  ConsumerState<AvaliacaoFormScreen> createState() => _AvaliacaoFormScreenState();
}
class _AvaliacaoFormScreenState extends ConsumerState<AvaliacaoFormScreen> {
  String? alunoId;
  final peso = TextEditingController(text: '75');
  final altura = TextEditingController(text: '1.75');
  final cintura = TextEditingController(text: '80');
  final abdomen = TextEditingController(text: '84');
  final braco = TextEditingController(text: '35');
  final coxa = TextEditingController(text: '58');
  final pescoco = TextEditingController();
  final torax = TextEditingController();
  final quadril = TextEditingController();
  final bracoEsq = TextEditingController();
  final antebraco = TextEditingController();
  final coxaEsq = TextEditingController();
  final panturrilha = TextEditingController();
  final gordura = TextEditingController();
  final obs = TextEditingController();
  final List<String> fotos = [];
  double _num(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.')) ?? 0;
  double get _imc {
    final p = double.tryParse(peso.text.replaceAll(',', '.')) ?? 0;
    final a = double.tryParse(altura.text.replaceAll(',', '.')) ?? 0;
    return calcIMC(p, a);
  }
  @override
  void initState() { super.initState(); alunoId = widget.alunoPreselecionado; }
  @override
  Widget build(BuildContext context) {
    final alunos = ref.watch(alunosProvider);
    alunoId ??= alunos.isNotEmpty ? alunos.first.id : null;
    return Scaffold(appBar: AppBar(title: const Text('Nova avaliação')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () {
        if (alunoId == null) return;
        ref.read(avaliacoesProvider.notifier).add(Avaliacao(
          id: newId(), alunoId: alunoId!, data: DateTime.now(),
          peso: double.tryParse(peso.text.replaceAll(',', '.')) ?? 0,
          altura: double.tryParse(altura.text.replaceAll(',', '.')) ?? 0,
          cintura: double.tryParse(cintura.text.replaceAll(',', '.')) ?? 0,
          abdomen: double.tryParse(abdomen.text.replaceAll(',', '.')) ?? 0,
          bracoDir: double.tryParse(braco.text.replaceAll(',', '.')) ?? 0,
          coxaDir: double.tryParse(coxa.text.replaceAll(',', '.')) ?? 0,
          pescoco: _num(pescoco), torax: _num(torax), quadril: _num(quadril),
          bracoEsq: _num(bracoEsq), antebraco: _num(antebraco),
          coxaEsq: _num(coxaEsq), panturrilha: _num(panturrilha),
          gordura: _num(gordura),
          observacao: obs.text, fotos: List.from(fotos)));
        context.pop();
      }, label: const Text('Salvar'), icon: const Icon(Icons.save)),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
        DropdownButtonFormField<String>(value: alunoId, decoration: const InputDecoration(labelText: 'Aluno'), items: [for (final a in alunos) DropdownMenuItem(value: a.id, child: Text(a.nome))], onChanged: (v) => setState(() => alunoId = v)),
        const SizedBox(height: 8),
        Card(color: Colors.purple.shade50, child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          const Icon(Icons.calculate, color: Colors.purple),
          const SizedBox(width: 8),
          Text('IMC automático: ${_imc.toStringAsFixed(1)} — ${classificarIMC(_imc)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ]))),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: peso, decoration: const InputDecoration(labelText: 'Peso (kg)'), keyboardType: TextInputType.number, onChanged: (_) => setState(() {}))), const SizedBox(width: 8), Expanded(child: TextField(controller: altura, decoration: const InputDecoration(labelText: 'Altura (m)'), keyboardType: TextInputType.number, onChanged: (_) => setState(() {})))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: cintura, decoration: const InputDecoration(labelText: 'Cintura (cm)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: abdomen, decoration: const InputDecoration(labelText: 'Abdômen (cm)'), keyboardType: TextInputType.number))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: braco, decoration: const InputDecoration(labelText: 'Braço dir (cm)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: bracoEsq, decoration: const InputDecoration(labelText: 'Braço esq (cm)'), keyboardType: TextInputType.number))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: coxa, decoration: const InputDecoration(labelText: 'Coxa dir (cm)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: coxaEsq, decoration: const InputDecoration(labelText: 'Coxa esq (cm)'), keyboardType: TextInputType.number))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: pescoco, decoration: const InputDecoration(labelText: 'Pescoço (cm)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: torax, decoration: const InputDecoration(labelText: 'Tórax (cm)'), keyboardType: TextInputType.number))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: quadril, decoration: const InputDecoration(labelText: 'Quadril (cm)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: antebraco, decoration: const InputDecoration(labelText: 'Antebraço (cm)'), keyboardType: TextInputType.number))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: panturrilha, decoration: const InputDecoration(labelText: 'Panturrilha (cm)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: gordura, decoration: const InputDecoration(labelText: '% Gordura'), keyboardType: TextInputType.number))]),
        const SizedBox(height: 8),
        TextField(controller: obs, decoration: const InputDecoration(labelText: 'Observações'), maxLines: 2),
        const SizedBox(height: 8),
        Row(children: [
          OutlinedButton.icon(onPressed: () async {
            try {
              final picker = ImagePicker();
              final f = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
              if (f != null) setState(() => fotos.add(f.path));
            } catch (e) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto indisponível: $e')));
            }
          }, icon: const Icon(Icons.photo_camera), label: Text('Fotos (${fotos.length})')),
          if (fotos.isNotEmpty) TextButton(onPressed: () => setState(() => fotos.clear()), child: const Text('Limpar')),
        ]),
      ])));
  }
}
