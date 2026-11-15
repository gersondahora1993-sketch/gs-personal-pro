import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../state/app_state.dart';
import '../../state/assinatura.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/foto_evolucao.dart';
import '../../core/utils.dart';
import '../../data/cloud_sync.dart';
import '../../data/mock_db.dart';
import '../../data/store.dart';
import 'treinos.dart';

class AlunosScreen extends ConsumerStatefulWidget {
  const AlunosScreen({super.key});
  @override
  ConsumerState<AlunosScreen> createState() => _AlunosScreenState();
}
class _AlunosScreenState extends ConsumerState<AlunosScreen> {
  String busca = '';
  @override
  Widget build(BuildContext context) {
    final alunos = ref.watch(alunosProvider).where((a) => a.nome.toLowerCase().contains(busca.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Alunos'), actions: [
        IconButton(icon: const Icon(Icons.person_add), tooltip: 'Adicionar aluno', onPressed: () => context.push('/personal/alunos/novo')),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: () => context.push('/personal/alunos/novo'), child: const Icon(Icons.add)),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar aluno...'), onChanged: (v) => setState(() => busca = v))),
        Expanded(child: ListView.builder(itemCount: alunos.length, itemBuilder: (c, i) {
          final a = alunos[i];
          final plano = MockDB.planoById(a.planoId);
          return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
            leading: AvatarAluno(nome: a.nome, fotoUrl: a.fotoUrl),
            title: Text(a.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${a.objetivo.label} • ${plano.nome} • Venc: ${DateFormat('dd/MM').format(a.vencimento)}${a.ativo ? '' : ' • INATIVO'}'),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (op) => _opcaoAluno(context, ref, a, op),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'editar', child: Text('Editar')),
                PopupMenuItem(value: 'ativo', child: Text(a.ativo ? 'Desativar' : 'Ativar')),
                const PopupMenuItem(value: 'excluir', child: Text('Excluir', style: TextStyle(color: Colors.red))),
              ],
            ),
            onTap: () => context.push('/personal/alunos/${a.id}'),
          ));
        })),
      ]),
    );
  }

  Future<void> _opcaoAluno(BuildContext context, WidgetRef ref, Aluno a, String op) async {
    if (op == 'editar') {
      context.push('/personal/alunos/${a.id}/editar');
      return;
    }
    if (op == 'ativo') {
      ref.read(alunosProvider.notifier).toggleAtivo(a.id);
      return;
    }
    // excluir
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Excluir ${a.nome}?'),
        content: const Text('O aluno e tudo vinculado a ele (treinos, avaliações, pagamentos e fotos) serão apagados deste aparelho e da nuvem. Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await excluirAlunoCompleto(ref, a.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${a.nome} excluído(a).')));
    }
  }
}

class AlunoDetalheScreen extends ConsumerWidget {
  final String alunoId;
  const AlunoDetalheScreen({super.key, required this.alunoId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alunos = ref.watch(alunosProvider);
    final aluno = alunos.firstWhere((a) => a.id == alunoId);
    final treinos = ref.watch(treinosProvider).where((t) => t.alunoId == alunoId).toList();
    final avaliacoes = ref.watch(avaliacoesProvider).where((a) => a.alunoId == alunoId).toList();
    final pagamentos = ref.watch(pagamentosProvider).where((p) => p.alunoId == alunoId).toList();
    final avisos = ref.watch(avisosProvider).where((n) => n.alunoId == alunoId).toList();
    return Scaffold(
      appBar: AppBar(title: Text(aluno.nome), actions: [
        IconButton(onPressed: () => context.push('/personal/alunos/${aluno.id}/editar'), icon: const Icon(Icons.edit)),
      ]),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          AvatarAluno(nome: aluno.nome, fotoUrl: aluno.fotoUrl, radius: 32),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(aluno.nome, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('${aluno.telefone} • ${calcIdade(aluno.nascimento)} anos'),
            Text('${aluno.peso.toStringAsFixed(1)} kg • ${aluno.altura.toStringAsFixed(2)} m • IMC ${calcIMC(aluno.peso, aluno.altura).toStringAsFixed(1)}'),
            Chip(label: Text(aluno.objetivo.label), visualDensity: VisualDensity.compact),
          ])),
        ]))),
        if (aluno.restricoes.isNotEmpty) Card(color: Colors.orange.shade50, child: ListTile(leading: const Icon(Icons.medical_services, color: Colors.orange), title: const Text('Restrições'), subtitle: Text(aluno.restricoes))),
        if (aluno.observacoes.isNotEmpty) Card(child: ListTile(leading: const Icon(Icons.notes), title: const Text('Observações'), subtitle: Text(aluno.observacoes))),
        const SectionTitle(titulo: 'Treinos (A-E)'),
        ...treinos.map((t) => Card(child: ListTile(
          leading: CircleAvatar(child: Text(t.letra)),
          title: Text('Treino ${t.letra} — ${t.titulo}'),
          subtitle: Text('${t.exercicios.length} exercícios'),
          trailing: TreinoMenu(treino: t),
          onTap: () => context.push('/personal/treinos/${t.id}'),
        ))),
        FilledButton.tonal(onPressed: () => context.push('/personal/treinos/novo?alunoId=${aluno.id}'), child: const Text('+ Novo treino para este aluno')),
        const SizedBox(height: 8),
        const SectionTitle(titulo: 'Histórico de avaliações'),
        ...avaliacoes.map((av) => Card(child: ListTile(
          leading: const Icon(Icons.monitor_weight, color: Colors.purple),
          title: Text('${av.peso.toStringAsFixed(1)} kg • IMC ${av.imc.toStringAsFixed(1)}'),
          subtitle: Text('${DateFormat('dd/MM/yyyy').format(av.data)} • Cintura ${av.cintura}cm • Abd ${av.abdomen}cm'),
          onTap: () => context.push('/personal/avaliacoes/${av.id}'),
        ))),
        FilledButton.tonal(onPressed: () => context.push('/personal/avaliacoes/nova?alunoId=${aluno.id}'), child: const Text('+ Nova avaliação')),
        const SizedBox(height: 8),
        const SectionTitle(titulo: 'Histórico de pagamentos'),
        ...pagamentos.map((p) => Card(child: ListTile(
          leading: Icon(p.status == StatusPagamento.pago ? Icons.check_circle : Icons.pending, color: p.status == StatusPagamento.pago ? Colors.green : Colors.orange),
          title: Text('R\$ ${p.valor.toStringAsFixed(2)} — ${p.status.name}'),
          subtitle: Text('Venc: ${DateFormat('dd/MM/yyyy').format(p.vencimento)}'),
          trailing: p.status != StatusPagamento.pago ? TextButton(onPressed: () => ref.read(pagamentosProvider.notifier).darBaixa(p.id), child: const Text('Dar baixa')) : null,
        ))),
        const SizedBox(height: 8),
        SectionTitle(titulo: 'Fotos de evolução ${aluno.autorizouFotos ? "(autorizado)" : "(sem autorização)"}'),
        if (!aluno.autorizouFotos) const Text('Aluno ainda não autorizou uso de fotos.', style: TextStyle(color: Colors.grey)),
        if (aluno.autorizouFotos) ...[
          _FotosEvolucaoStrip(alunoId: aluno.id),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _adicionarFotos(context, ref, aluno.id),
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Adicionar fotos de evolução'),
          ),
        ],
        const SizedBox(height: 8),
        const SectionTitle(titulo: 'Avisos enviados'),
        ...avisos.map((n) => Card(child: ListTile(title: Text(n.titulo), subtitle: Text(n.mensagem)))),
        FilledButton.icon(onPressed: () {
          final c = TextEditingController();
          showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Enviar aviso'), content: TextField(controller: c, decoration: const InputDecoration(hintText: 'Mensagem...'), maxLines: 3),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')), FilledButton(onPressed: () { ref.read(avisosProvider.notifier).add(Aviso(id: newId(), alunoId: aluno.id, titulo: 'Aviso do personal', mensagem: c.text, data: DateTime.now())); Navigator.pop(ctx); }, child: const Text('Enviar'))]));
        }, icon: const Icon(Icons.send), label: const Text('Enviar aviso')),
      ])),
    );
  }
}

/// Faixa horizontal com as fotos reais de evolução (de todas as avaliações).
class _FotosEvolucaoStrip extends ConsumerWidget {
  final String alunoId;
  const _FotosEvolucaoStrip({required this.alunoId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avs = ref.watch(avaliacoesProvider).where((a) => a.alunoId == alunoId).toList()
      ..sort((a, b) => b.data.compareTo(a.data));
    final fotos = avs
        .expand((av) => av.fotos.map((f) => (foto: f, data: av.data)))
        .toList();
    if (fotos.isEmpty) {
      return const Text('Nenhuma foto ainda. Toque em "Adicionar fotos de evolução".', style: TextStyle(color: Colors.grey));
    }
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: fotos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (c, i) => Column(children: [
          FotoThumb(path: fotos[i].foto, onTap: () => verFotoGrande(context, fotos[i].foto)),
          const SizedBox(height: 2),
          Text(DateFormat('dd/MM/yy').format(fotos[i].data), style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ]),
      ),
    );
  }
}

/// Adiciona fotos (galeria ou câmera) à avaliação mais recente do aluno.
Future<void> _adicionarFotos(BuildContext context, WidgetRef ref, String alunoId) async {
  final avs = ref.read(avaliacoesProvider).where((a) => a.alunoId == alunoId).toList()
    ..sort((a, b) => b.data.compareTo(a.data));
  if (avs.isEmpty) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Crie primeiro uma avaliação física para este aluno.'),
      action: SnackBarAction(label: 'Criar', onPressed: () => context.push('/personal/avaliacoes/nova?alunoId=$alunoId')),
    ));
    return;
  }

  final origem = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('Galeria (pode escolher várias)'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
      ListTile(leading: const Icon(Icons.photo_camera), title: const Text('Câmera'), onTap: () => Navigator.pop(c, ImageSource.camera)),
    ])),
  );
  if (origem == null) return; // usuário fechou sem escolher
  List<String> caminhos = [];
  try {
    final picker = ImagePicker();
    if (origem == ImageSource.camera) {
      final f = await picker.pickImage(source: ImageSource.camera, maxWidth: 1200);
      if (f != null) caminhos = [f.path];
    } else {
      final fs = await picker.pickMultiImage(maxWidth: 1200);
      caminhos = fs.map((f) => f.path).toList();
    }
  } catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto indisponível neste dispositivo: $e')));
    return;
  }
  if (caminhos.isEmpty) return;
  ref.read(avaliacoesProvider.notifier).adicionarFotos(avs.first.id, caminhos);
  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${caminhos.length} foto(s) adicionada(s)! 📸')));
}

class AlunoFormScreen extends ConsumerStatefulWidget {
  final String? alunoId;
  const AlunoFormScreen({super.key, this.alunoId});
  @override
  ConsumerState<AlunoFormScreen> createState() => _AlunoFormScreenState();
}
class _AlunoFormScreenState extends ConsumerState<AlunoFormScreen> {
  final _form = GlobalKey<FormState>();
  late TextEditingController nome, tel, peso, altura, restr, obs;
  Objetivo obj = Objetivo.hipertrofia;
  String planoId = 'p1';
  String? fotoPath;
  bool autorizou = false;
  bool ativo = true;
  DateTime? nascimento;
  @override
  void initState() {
    super.initState();
    Aluno? a;
    if (widget.alunoId != null) {
      try { a = ref.read(alunosProvider).firstWhere((x) => x.id == widget.alunoId); } catch (_) {}
    }
    nome = TextEditingController(text: a?.nome ?? '');
    tel = TextEditingController(text: a?.telefone ?? '');
    peso = TextEditingController(text: a != null ? a.peso.toString() : '70');
    altura = TextEditingController(text: a != null ? a.altura.toString() : '1.70');
    restr = TextEditingController(text: a?.restricoes ?? '');
    obs = TextEditingController(text: a?.observacoes ?? '');
    if (a != null) { obj = a.objetivo; planoId = a.planoId; fotoPath = a.fotoUrl; autorizou = a.autorizouFotos; ativo = a.ativo; nascimento = a.nascimento; }
  }
  Future<void> _escolherNascimento() async {
    final agora = DateTime.now();
    final inicial = nascimento ?? DateTime(agora.year - 25, agora.month, agora.day);
    final data = await showDatePicker(
      context: context,
      initialDate: inicial.isAfter(agora) ? agora : inicial,
      firstDate: DateTime(1920),
      lastDate: agora,
      helpText: 'Data de nascimento',
      cancelText: 'Cancelar',
      confirmText: 'OK',
    );
    if (data != null) setState(() => nascimento = data);
  }
  Future<void> _pickFoto() async {
    try {
      final picker = ImagePicker();
      final f = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
      if (f != null) setState(() => fotoPath = f.path);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto indisponível neste dispositivo: $e')));
    }
  }
  @override
  Widget build(BuildContext context) {
    final planos = ref.watch(planosProvider);
    return Scaffold(appBar: AppBar(title: Text(widget.alunoId == null ? 'Novo aluno' : 'Editar aluno')),
      body: Form(key: _form, child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [
          AvatarAluno(nome: nome.text.isEmpty ? '?' : nome.text, fotoUrl: fotoPath, radius: 30),
          const SizedBox(width: 12),
          OutlinedButton.icon(onPressed: _pickFoto, icon: const Icon(Icons.photo_camera), label: const Text('Foto do aluno')),
        ]),
        const SizedBox(height: 8),
        TextFormField(controller: nome, decoration: const InputDecoration(labelText: 'Nome *'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome' : null),
        const SizedBox(height: 8),
        TextFormField(controller: tel, decoration: const InputDecoration(labelText: 'Telefone *'), validator: (v) => v!.isEmpty ? 'Informe o telefone' : null),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _escolherNascimento,
          icon: const Icon(Icons.cake),
          label: Text(nascimento == null
              ? 'Data de nascimento (toque para escolher)'
              : 'Nasc: ${DateFormat('dd/MM/yyyy').format(nascimento!)} • ${calcIdade(nascimento!)} anos'),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextFormField(controller: peso, decoration: const InputDecoration(labelText: 'Peso (kg)'), keyboardType: TextInputType.number)),
          const SizedBox(width: 8),
          Expanded(child: TextFormField(controller: altura, decoration: const InputDecoration(labelText: 'Altura (m)'), keyboardType: TextInputType.number)),
        ]),
        const SizedBox(height: 8),
        DropdownButtonFormField<Objetivo>(value: obj, decoration: const InputDecoration(labelText: 'Objetivo'), items: Objetivo.values.map((o) => DropdownMenuItem(value: o, child: Text(o.label))).toList(), onChanged: (v) => setState(() => obj = v!)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: planoId, decoration: const InputDecoration(labelText: 'Plano'), items: [for (final p in planos) DropdownMenuItem(value: p.id, child: Text('${p.nome} — R\$ ${p.valor}'))], onChanged: (v) => setState(() => planoId = v!)),
        const SizedBox(height: 8),
        TextFormField(controller: restr, decoration: const InputDecoration(labelText: 'Restrições'), maxLines: 2),
        const SizedBox(height: 8),
        TextFormField(controller: obs, decoration: const InputDecoration(labelText: 'Observações'), maxLines: 2),
        CheckboxListTile(value: autorizou, onChanged: (v) => setState(() => autorizou = v ?? false), title: const Text('Autoriza fotos de evolução')),
        CheckboxListTile(value: ativo, onChanged: (v) => setState(() => ativo = v ?? true), title: const Text('Aluno ativo')),
        const SizedBox(height: 16),
        FilledButton(onPressed: () {
          if (!_form.currentState!.validate()) return;
          final not = ref.read(alunosProvider.notifier);
          if (widget.alunoId == null) {
            final assinatura = ref.read(assinaturaProvider);
            final total = ref.read(alunosProvider).length;
            if (assinatura.maxAlunos >= 0 && total >= assinatura.maxAlunos) {
              context.push('/planos');
              return;
            }
            not.add(Aluno(id: newId(), nome: nome.text.trim(), telefone: tel.text, fotoUrl: fotoPath, nascimento: nascimento ?? DateTime(1995, 1, 1), peso: double.tryParse(peso.text.replaceAll(',', '.')) ?? 70, altura: double.tryParse(altura.text.replaceAll(',', '.')) ?? 1.70, objetivo: obj, planoId: planoId, vencimento: DateTime.now().add(const Duration(days: 30)), restricoes: restr.text, observacoes: obs.text, autorizouFotos: autorizou, ativo: ativo));
          } else {
            final atual = ref.read(alunosProvider).firstWhere((x) => x.id == widget.alunoId);
            atual.nome = nome.text.trim(); atual.telefone = tel.text; atual.fotoUrl = fotoPath;
            atual.peso = double.tryParse(peso.text.replaceAll(',', '.')) ?? atual.peso;
            atual.altura = double.tryParse(altura.text.replaceAll(',', '.')) ?? atual.altura;
            atual.objetivo = obj; atual.planoId = planoId; atual.restricoes = restr.text; atual.observacoes = obs.text;
            atual.autorizouFotos = autorizou; atual.ativo = ativo;
            if (nascimento != null) atual.nascimento = nascimento!;
            not.update(atual);
          }
          context.pop();
        }, child: const Text('Salvar')),
      ]))),
    );
  }
}
