import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../state/app_state.dart';
import '../../models/models.dart';
import '../../data/mock_db.dart';
import '../../data/store.dart';
import '../../widgets/common.dart';
import 'exercicio_picker.dart';

class TreinosScreen extends ConsumerWidget {
  const TreinosScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treinos = ref.watch(treinosProvider);
    final alunos = ref.watch(alunosProvider);
    Aluno? nomeDe(String id) { try { return alunos.firstWhere((a) => a.id == id); } catch (_) { return null; } }
    return Scaffold(
      appBar: AppBar(title: const Text('Treinos'), actions: [
        IconButton(icon: const Icon(Icons.library_books), tooltip: 'Biblioteca de exercícios', onPressed: () => context.push('/personal/treinos/biblioteca')),
        IconButton(icon: const Icon(Icons.add), tooltip: 'Novo treino', onPressed: () => context.push('/personal/treinos/novo')),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: () => context.push('/personal/treinos/novo'), child: const Icon(Icons.add)),
      body: ListView.builder(itemCount: treinos.length, padding: const EdgeInsets.all(12), itemBuilder: (c, i) {
        final t = treinos[i];
        final a = nomeDe(t.alunoId);
        final concl = t.exercicios.where((e) => e.concluido).length;
        return Card(child: ListTile(
          leading: CircleAvatar(backgroundColor: Colors.green.shade100, child: Text(t.letra, style: const TextStyle(fontWeight: FontWeight.bold))),
          title: Text('${a?.nome ?? '?'} — Treino ${t.letra}: ${t.titulo}'),
          subtitle: LinearProgressIndicator(value: t.exercicios.isEmpty ? 0 : concl / t.exercicios.length),
          trailing: TreinoMenu(treino: t),
          onTap: () => context.push('/personal/treinos/${t.id}'),
        ));
      }),
    );
  }
}

/// Menu ⋮ do treino: abrir, editar, duplicar, compartilhar, excluir.
class TreinoMenu extends ConsumerWidget {
  final Treino treino;
  const TreinoMenu({super.key, required this.treino});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (op) => _acao(context, ref, op),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'abrir', child: Text('Abrir')),
        PopupMenuItem(value: 'editar', child: Text('Editar')),
        PopupMenuItem(value: 'duplicar', child: Text('Duplicar')),
        PopupMenuItem(value: 'compartilhar', child: Text('Compartilhar')),
        PopupMenuItem(value: 'excluir', child: Text('Excluir', style: TextStyle(color: Colors.red))),
      ],
    );
  }

  Future<void> _acao(BuildContext context, WidgetRef ref, String op) async {
    final t = treino;
    if (op == 'abrir') {
      context.push('/personal/treinos/${t.id}');
      return;
    }
    if (op == 'editar') {
      context.push('/personal/treinos/${t.id}/editar');
      return;
    }
    if (op == 'duplicar') {
      final alunos = ref.read(alunosProvider);
      String? destino = alunos.isNotEmpty ? alunos.first.id : null;
      final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: const Text('Duplicar treino para:'),
        content: DropdownButtonFormField<String>(value: destino, items: [for (final a in alunos) DropdownMenuItem(value: a.id, child: Text(a.nome))], onChanged: (v) => destino = v),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Duplicar'))],
      ));
      if (ok == true && destino != null && context.mounted) {
        ref.read(treinosProvider.notifier).duplicar(t.id, destino!);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Treino duplicado!')));
      }
      return;
    }
    if (op == 'compartilhar') {
      final codigo = await Store.getCodigoConvite();
      String aluno = '?';
      try { aluno = ref.read(alunosProvider).firstWhere((a) => a.id == t.alunoId).nome; } catch (_) {}
      await Share.share(
        'Treino ${t.letra} — ${t.titulo} ($aluno)\n${t.exercicios.length} exercícios com vídeo demonstrativo.\n\n${linkConvite(codigo)}',
        subject: 'Treino ${t.letra} — ${t.titulo}',
      );
      return;
    }
    // excluir
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text('Excluir Treino ${t.letra} — ${t.titulo}?'),
      content: const Text('O treino será apagado deste aparelho e da nuvem. O histórico de treinos já concluídos pelo aluno é mantido.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(c, true), child: const Text('Excluir')),
      ],
    ));
    if (ok == true && context.mounted) {
      await ref.read(treinosProvider.notifier).remover(t.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Treino excluído.')));
      }
    }
  }
}

class BibliotecaScreen extends ConsumerStatefulWidget {
  const BibliotecaScreen({super.key});
  @override
  ConsumerState<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends ConsumerState<BibliotecaScreen> {
  void _editarVideo(ExercicioRef e) {
    final tec = TextEditingController(text: e.videoLinkPersonalizado);
    showDialog(context: context, builder: (c) => AlertDialog(
      title: Text('Vídeo — ${e.nome}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: tec, decoration: const InputDecoration(labelText: 'Link YouTube ou mp4', hintText: 'https://...'), maxLines: 2),
        const SizedBox(height: 8),
        const Text('Vazio = usa o vídeo demonstrativo padrão.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(onPressed: () async {
          await Store.saveVideoLink(e.id, tec.text.trim());
          if (mounted) { Navigator.pop(c); setState(() {}); }
        }, child: const Text('Salvar')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isPersonal = ref.watch(sessaoProvider).perfil == Perfil.personal;
    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca de exercícios')),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.92,
        children: [for (final g in gruposMusculares)
          GrupoCard(grupo: g, total: exerciciosDoGrupo(g.nome).length, onTap: () => _abrirGrupo(g))],
      ),
    );
  }

  void _abrirGrupo(GrupoMuscular g) {
    final isPersonal = ref.read(sessaoProvider).perfil == Perfil.personal;
    final exercicios = exerciciosDoGrupo(g.nome);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => Scaffold(
      appBar: AppBar(title: Text(g.nome)),
      body: ListView.builder(padding: const EdgeInsets.all(12), itemCount: exercicios.length, itemBuilder: (c, i) {
        final e = exercicios[i];
        return Card(margin: const EdgeInsets.symmetric(vertical: 5), child: ListTile(
          leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(e.imagemUrl, width: 56, height: 56, fit: BoxFit.cover, errorBuilder: (ctx, err, stk) => const Icon(Icons.fitness_center, size: 40))),
          title: Text(e.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(e.descricao, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(icon: const Icon(Icons.play_circle, color: Colors.red), tooltip: 'Assistir demonstração', onPressed: () => context.push('/video?exId=${e.id}')),
            if (isPersonal) IconButton(icon: const Icon(Icons.link, size: 20), tooltip: 'Vincular outro vídeo', onPressed: () => _editarVideo(e)),
          ]),
        ));
      }),
    )));
  }
}

class TreinoDetalheScreen extends ConsumerWidget {
  final String treinoId;
  const TreinoDetalheScreen({super.key, required this.treinoId});

  Future<void> _compartilhar(BuildContext context, WidgetRef ref, Treino t) async {
    final codigo = await Store.getCodigoConvite();
    String aluno = '?';
    try { aluno = ref.read(alunosProvider).firstWhere((a) => a.id == t.alunoId).nome; } catch (_) {}
    await Share.share(
      'Treino ${t.letra} — ${t.titulo} ($aluno)\n${t.exercicios.length} exercícios com vídeo demonstrativo.\n\n${linkConvite(codigo)}',
      subject: 'Treino ${t.letra} — ${t.titulo}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final treinos = ref.watch(treinosProvider);
    final t = treinos.firstWhere((x) => x.id == treinoId);
    return Scaffold(appBar: AppBar(title: Text('Treino ${t.letra} — ${t.titulo}'), actions: [
      IconButton(icon: const Icon(Icons.edit), tooltip: 'Editar treino', onPressed: () => context.push('/personal/treinos/${t.id}/editar')),
      IconButton(icon: const Icon(Icons.share), tooltip: 'Compartilhar treino + link', onPressed: () => _compartilhar(context, ref, t)),
    ]),
      body: ListView.builder(padding: const EdgeInsets.all(12), itemCount: t.exercicios.length + 1, itemBuilder: (c, i) {
        if (i == 0) {
          return Card(color: Colors.green.shade50, child: Padding(padding: const EdgeInsets.all(12), child: Text('${t.exercicios.length} exercícios • Marque como concluído ao executar', style: const TextStyle(fontWeight: FontWeight.w600))));
        }
        final ex = t.exercicios[i - 1];
        final refEx = MockDB.exercicioById(ex.exercicioId);
        return Card(child: CheckboxListTile(
          value: ex.concluido,
          onChanged: (v) => ref.read(treinosProvider.notifier).marcarConcluido(t.id, i - 1, v ?? false, ex.cargaAtual),
          secondary: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(refEx.imagemUrl, width: 52, height: 52, fit: BoxFit.cover, errorBuilder: (ctx, err, stk) => const Icon(Icons.fitness_center))),
          title: Text(refEx.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${ex.series}x ${ex.repeticoes} • Intervalo ${ex.intervaloSeg}s • Carga inicial ${ex.cargaInicial}kg'),
            if (ex.cargaAtual != null) Text('Última carga: ${ex.cargaAtual}kg', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
            Row(children: [
              const Text('Carga hoje: '),
              SizedBox(width: 70, child: TextFormField(initialValue: '${ex.cargaAtual ?? ex.cargaInicial}', keyboardType: TextInputType.number, decoration: const InputDecoration(isDense: true, suffixText: 'kg'), onChanged: (v) => ex.cargaAtual = double.tryParse(v.replaceAll(',', '.')))),
              const Spacer(),
              TextButton.icon(onPressed: () => context.push('/video?exId=${refEx.id}'), icon: const Icon(Icons.play_circle, color: Colors.red, size: 20), label: const Text('Ver vídeo')),
            ]),
          ]),
        ));
      }));
  }
}

class TreinoFormScreen extends ConsumerStatefulWidget {
  final String? alunoPreselecionado;
  final String? treinoId; // se informado, edita o treino existente
  const TreinoFormScreen({super.key, this.alunoPreselecionado, this.treinoId});
  @override
  ConsumerState<TreinoFormScreen> createState() => _TreinoFormScreenState();
}
class _TreinoFormScreenState extends ConsumerState<TreinoFormScreen> {
  String letra = 'A';
  final titulo = TextEditingController(text: 'Novo treino');
  String? alunoId;
  final List<TreinoExercicio> itens = [];
  bool get editando => widget.treinoId != null;
  @override
  void initState() {
    super.initState();
    alunoId = widget.alunoPreselecionado;
    if (widget.treinoId != null) {
      try {
        final t = ref.read(treinosProvider).firstWhere((x) => x.id == widget.treinoId);
        letra = t.letra;
        titulo.text = t.titulo;
        alunoId = t.alunoId;
        itens.addAll(t.exercicios.map((e) => TreinoExercicio(
          exercicioId: e.exercicioId, series: e.series, repeticoes: e.repeticoes,
          intervaloSeg: e.intervaloSeg, cargaInicial: e.cargaInicial,
          cargaAtual: e.cargaAtual, obs: e.obs)));
      } catch (_) {}
    }
  }
  @override
  Widget build(BuildContext context) {
    final alunos = ref.watch(alunosProvider);
    alunoId ??= alunos.isNotEmpty ? alunos.first.id : null;
    return Scaffold(appBar: AppBar(title: Text(editando ? 'Editar treino' : 'Novo treino')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () {
        if (alunoId == null || itens.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escolha aluno e adicione exercícios'))); return; }
        if (editando) {
          ref.read(treinosProvider.notifier).update(Treino(id: widget.treinoId!, alunoId: alunoId!, letra: letra, titulo: titulo.text, data: DateTime.now(), exercicios: List.from(itens)));
        } else {
          ref.read(treinosProvider.notifier).add(Treino(id: newId(), alunoId: alunoId!, letra: letra, titulo: titulo.text, data: DateTime.now(), exercicios: List.from(itens)));
        }
        context.pop();
      }, label: const Text('Salvar'), icon: const Icon(Icons.save)),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
        DropdownButtonFormField<String>(value: alunoId, decoration: const InputDecoration(labelText: 'Aluno'), items: [for (final a in alunos) DropdownMenuItem(value: a.id, child: Text(a.nome))], onChanged: (v) => setState(() => alunoId = v)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(value: letra, decoration: const InputDecoration(labelText: 'Treino'), items: ['A','B','C','D','E'].map((l) => DropdownMenuItem(value: l, child: Text('Treino $l'))).toList(), onChanged: (v) => setState(() => letra = v!))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: TextField(controller: titulo, decoration: const InputDecoration(labelText: 'Título (ex: Peito+Tríceps)'))),
        ]),
        const SizedBox(height: 12),
        const SectionTitle(titulo: 'Exercícios'),
        ...itens.asMap().entries.map((en) {
          final idx = en.key; final it = en.value;
          final refEx = MockDB.exercicioById(it.exercicioId);
          return Card(child: ListTile(
            title: Text(refEx.nome),
            subtitle: Text('${it.series}x ${it.repeticoes} • ${it.intervaloSeg}s • ${it.cargaInicial}kg'),
            trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => setState(() => itens.removeAt(idx))),
          ));
        }),
        OutlinedButton.icon(onPressed: _addExercicio, icon: const Icon(Icons.add), label: const Text('Adicionar exercício')),
      ])));
  }
  Future<void> _addExercicio() async {
    final escolhido = await Navigator.of(context).push<ExercicioRef>(
      MaterialPageRoute(builder: (_) => const SelecionarExercicioScreen(titulo: 'Escolha o grupo muscular')),
    );
    if (escolhido == null || !mounted) return;
    await _configurarExercicio(escolhido);
  }

  Future<void> _configurarExercicio(ExercicioRef ex) async {
    final series = TextEditingController(text: '3');
    final reps = TextEditingController(text: '12');
    final intervalo = TextEditingController(text: '60');
    final carga = TextEditingController(text: '10');
    if (!mounted) return;
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(ex.nome),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: TextField(controller: series, decoration: const InputDecoration(labelText: 'Séries'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: reps, decoration: const InputDecoration(labelText: 'Reps')))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: TextField(controller: intervalo, decoration: const InputDecoration(labelText: 'Intervalo (s)'), keyboardType: TextInputType.number)), const SizedBox(width: 8), Expanded(child: TextField(controller: carga, decoration: const InputDecoration(labelText: 'Carga (kg)'), keyboardType: TextInputType.number))]),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Adicionar')),
      ],
    ));
    if (ok == true && mounted) {
      setState(() => itens.add(TreinoExercicio(exercicioId: ex.id, series: int.tryParse(series.text) ?? 3, repeticoes: reps.text, intervaloSeg: int.tryParse(intervalo.text) ?? 60, cargaInicial: double.tryParse(carga.text.replaceAll(',', '.')) ?? 0)));
    }
  }
}
