import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/cloud_sync.dart';
import '../data/mock_db.dart';
import '../data/store.dart';
import '../models/models.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

Future<void> persist(WidgetRef ref) async {
  await Store.save(
    alunos: ref.read(alunosProvider),
    treinos: ref.read(treinosProvider),
    avaliacoes: ref.read(avaliacoesProvider),
    pagamentos: ref.read(pagamentosProvider),
    planos: ref.read(planosProvider),
    avisos: ref.read(avisosProvider),
    usuarios: ref.read(usuariosProvider),
  );
}

Future<void> persistLists({
  required List<Aluno> alunos,
  required List<Treino> treinos,
  required List<Avaliacao> avaliacoes,
  required List<Pagamento> pagamentos,
  required List<Plano> planos,
  required List<Aviso> avisos,
  required List<Usuario> usuarios,
}) => Store.save(alunos: alunos, treinos: treinos, avaliacoes: avaliacoes, pagamentos: pagamentos, planos: planos, avisos: avisos, usuarios: usuarios);

enum Perfil { personal, aluno, suporte }

class Sessao {
  final Perfil perfil;
  final String? alunoId;
  final String? email;
  const Sessao({this.perfil = Perfil.personal, this.alunoId, this.email});
}

class SessaoNotifier extends StateNotifier<Sessao> {
  SessaoNotifier() : super(const Sessao());
  void comoPersonal({String? email}) => state = Sessao(perfil: Perfil.personal, email: email);
  void comoAluno(String alunoId, {String? email}) => state = Sessao(perfil: Perfil.aluno, alunoId: alunoId, email: email);
  void comoSuporte({String? email}) => state = Sessao(perfil: Perfil.suporte, email: email);
  void logout() => state = const Sessao();
  bool get isSuporte => state.perfil == Perfil.suporte;
}
final sessaoProvider = StateNotifierProvider<SessaoNotifier, Sessao>((_) => SessaoNotifier());

void _saveInBackground(List<Aluno> alunos, List<Treino> treinos, List<Avaliacao> avs, List<Pagamento> pags, List<Plano> planos, List<Aviso> avisos, List<Usuario> usuarios) {
  persistLists(alunos: alunos, treinos: treinos, avaliacoes: avs, pagamentos: pags, planos: planos, avisos: avisos, usuarios: usuarios);
}

class AlunosNotifier extends StateNotifier<List<Aluno>> {
  AlunosNotifier() : super(List.from(MockDB.alunos));
  void _persist(List<Aluno> alunos) {
    MockDB.alunos = List.from(alunos);
    _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios);
  }
  void add(Aluno a) { state = [...state, a]; _persist(state); CloudSync.publicarPacoteCompleto(); }
  void update(Aluno a) { state = [for (final x in state) if (x.id == a.id) a else x]; _persist(state); CloudSync.publicarPacoteCompleto(); }
  void toggleAtivo(String id) { state = [for (final x in state) if (x.id == id) (x..ativo = !x.ativo) else x]; _persist(state); }
  void vincular(String alunoId, String codigo, {String? personalUid}) {
    state = [for (final x in state) if (x.id == alunoId) x.vincular(codigo, personalUid: personalUid) else x];
    _persist(state);
  }

  /// Exclui o aluno e tudo vinculado a ele (treinos, avaliações,
  /// pagamentos, avisos e sessões) no MockDB e no estado de alunos.
  /// Use excluirAlunoCompleto() para também recarregar os demais
  /// providers e limpar a nuvem.
  void remover(String alunoId) {
    MockDB.alunos = [for (final x in MockDB.alunos) if (x.id != alunoId) x];
    MockDB.treinos = [for (final t in MockDB.treinos) if (t.alunoId != alunoId) t];
    MockDB.avaliacoes = [for (final a in MockDB.avaliacoes) if (a.alunoId != alunoId) a];
    MockDB.pagamentos = [for (final p in MockDB.pagamentos) if (p.alunoId != alunoId) p];
    MockDB.avisos = [for (final n in MockDB.avisos) if (n.alunoId != alunoId) n];
    Store.sessoesCache = [for (final s in Store.sessoesCache) if (s.alunoId != alunoId) s];
    _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios);
    Store.saveSessoes(Store.sessoesCache);
    state = List.from(MockDB.alunos);
  }
  void reload() => state = List.from(MockDB.alunos);
}
final alunosProvider = StateNotifierProvider<AlunosNotifier, List<Aluno>>((_) => AlunosNotifier());

class TreinosNotifier extends StateNotifier<List<Treino>> {
  TreinosNotifier() : super(List.from(MockDB.treinos));
  void _persist(List<Treino> t) { MockDB.treinos = List.from(t); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void add(Treino t) { state = [...state, t]; _persist(state); CloudSync.publicarPacoteCompleto(); }
  void update(Treino t) { state = [for (final x in state) if (x.id == t.id) t else x]; _persist(state); CloudSync.publicarPacoteCompleto(); }
  void duplicar(String treinoId, String novoAlunoId) {
    final orig = state.firstWhere((t) => t.id == treinoId);
    final copia = Treino(
      id: _uuid.v4(), alunoId: novoAlunoId, letra: orig.letra,
      titulo: '${orig.titulo} (cópia)', data: DateTime.now(),
      exercicios: orig.exercicios.map((e) => TreinoExercicio(
        exercicioId: e.exercicioId, series: e.series, repeticoes: e.repeticoes,
        intervaloSeg: e.intervaloSeg, cargaInicial: e.cargaInicial)).toList(),
    );
    add(copia);
  }
  void marcarConcluido(String treinoId, int index, bool v, double? carga) {
    final t = state.firstWhere((x) => x.id == treinoId);
    t.exercicios[index].concluido = v;
    if (carga != null) t.exercicios[index].cargaAtual = carga;
    state = [...state];
    _persist(state);
  }
  void reload() => state = List.from(MockDB.treinos);

  /// Exclui um treino (local + nuvem + pacote público).
  Future<void> remover(String treinoId) async {
    state = [for (final x in state) if (x.id != treinoId) x];
    _persist(state);
    await CloudSync.excluirTreinoDaNuvem(treinoId);
    try {
      final codigo = await Store.getCodigoConvite();
      await CloudSync.removerTreinoDoPacote(codigo, treinoId);
    } catch (_) {}
    await CloudSync.publicarPacoteCompleto();
  }
}
final treinosProvider = StateNotifierProvider<TreinosNotifier, List<Treino>>((_) => TreinosNotifier());

class AvaliacoesNotifier extends StateNotifier<List<Avaliacao>> {
  AvaliacoesNotifier() : super(List.from(MockDB.avaliacoes));
  void _persist() {
    MockDB.avaliacoes = List.from(state);
    _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios);
    CloudSync.publicarPacoteCompleto();
  }

  void add(Avaliacao a) {
    state = [...state, a];
    _persist();
  }

  /// Anexa fotos de evolução a uma avaliação existente.
  void adicionarFotos(String avaliacaoId, List<String> caminhos) {
    if (caminhos.isEmpty) return;
    state = [
      for (final a in state)
        if (a.id == avaliacaoId)
          Avaliacao(
            id: a.id, alunoId: a.alunoId, data: a.data,
            peso: a.peso, altura: a.altura, cintura: a.cintura,
            abdomen: a.abdomen, bracoDir: a.bracoDir, coxaDir: a.coxaDir,
            pescoco: a.pescoco, torax: a.torax, quadril: a.quadril,
            bracoEsq: a.bracoEsq, antebraco: a.antebraco, coxaEsq: a.coxaEsq,
            panturrilha: a.panturrilha, gordura: a.gordura,
            observacao: a.observacao, fotos: [...a.fotos, ...caminhos],
          )
        else
          a,
    ];
    _persist();
  }

  void reload() => state = List.from(MockDB.avaliacoes);
}
final avaliacoesProvider = StateNotifierProvider<AvaliacoesNotifier, List<Avaliacao>>((_) => AvaliacoesNotifier());

class PagamentosNotifier extends StateNotifier<List<Pagamento>> {
  PagamentosNotifier() : super(List.from(MockDB.pagamentos));
  void add(Pagamento p) { state = [...state, p]; MockDB.pagamentos = List.from(state); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void darBaixa(String id) { state = [for (final x in state) if (x.id == id) (x..pagoEm = DateTime.now()) else x]; MockDB.pagamentos = List.from(state); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void reload() => state = List.from(MockDB.pagamentos);
}
final pagamentosProvider = StateNotifierProvider<PagamentosNotifier, List<Pagamento>>((_) => PagamentosNotifier());

class PlanosNotifier extends StateNotifier<List<Plano>> {
  PlanosNotifier() : super(List.from(MockDB.planos));
  void add(Plano p) { state = [...state, p]; MockDB.planos = List.from(state); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void remove(String id) { state = [...state]..removeWhere((p) => p.id == id); MockDB.planos = List.from(state); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void reload() => state = List.from(MockDB.planos);
}
final planosProvider = StateNotifierProvider<PlanosNotifier, List<Plano>>((_) => PlanosNotifier());

class AvisosNotifier extends StateNotifier<List<Aviso>> {
  AvisosNotifier() : super(List.from(MockDB.avisos));
  void add(Aviso a) { state = [...state, a]; MockDB.avisos = List.from(state); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void marcarLido(String id) { state = [for (final x in state) if (x.id == id) (x..lido = true) else x]; MockDB.avisos = List.from(state); _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios); }
  void reload() => state = List.from(MockDB.avisos);
}
final avisosProvider = StateNotifierProvider<AvisosNotifier, List<Aviso>>((_) => AvisosNotifier());

class UsuariosNotifier extends StateNotifier<List<Usuario>> {
  UsuariosNotifier() : super(List.from(MockDB.usuarios));
  void _persist(List<Usuario> usuarios) {
    MockDB.usuarios = List.from(usuarios);
    _saveInBackground(MockDB.alunos, MockDB.treinos, MockDB.avaliacoes, MockDB.pagamentos, MockDB.planos, MockDB.avisos, MockDB.usuarios);
  }
  void add(Usuario u) { state = [...state, u]; _persist(state); CloudSync.publicarPacoteCompleto(); }
  void update(Usuario u) { state = [for (final x in state) if (x.id == u.id) u else x]; _persist(state); CloudSync.publicarPacoteCompleto(); }
  void toggleAtivo(String id) { state = [for (final x in state) if (x.id == id) (x..ativo = !x.ativo) else x]; _persist(state); }
  void remover(String id) {
    state = [for (final x in state) if (x.id != id) x];
    _persist(state);
    CloudSync.publicarPacoteCompleto();
  }
  void reload() => state = List.from(MockDB.usuarios);
}
final usuariosProvider = StateNotifierProvider<UsuariosNotifier, List<Usuario>>((_) => UsuariosNotifier());

class SessoesNotifier extends StateNotifier<List<SessaoTreino>> {
  SessoesNotifier() : super(List.from(Store.sessoesCache));
  void _persist() => Store.saveSessoes(state);

  /// CHECK-IN: aluno inicia o treino.
  SessaoTreino iniciar(String treinoId, String alunoId) {
    final s = SessaoTreino(id: _uuid.v4(), treinoId: treinoId, alunoId: alunoId, inicio: DateTime.now());
    state = [...state, s];
    _persist();
    return s;
  }

  void toggleCheck(String sessaoId, int index, double? carga) {
    final s = state.firstWhere((x) => x.id == sessaoId);
    s.checks[index] = !(s.checks[index] ?? false);
    if (carga != null) s.cargas[index] = carga;
    state = [...state];
    _persist();
  }

  void definirCarga(String sessaoId, int index, double carga) {
    final s = state.firstWhere((x) => x.id == sessaoId);
    s.cargas[index] = carga;
    state = [...state];
    _persist();
  }

  /// CHECK-OUT: aluno finaliza o treino.
  void concluir(String sessaoId, {int? nota, String? feedback}) {
    final s = state.firstWhere((x) => x.id == sessaoId);
    s.fim = DateTime.now();
    s.nota = nota ?? s.nota;
    s.feedback = feedback ?? s.feedback;
    state = [...state];
    _persist();
  }

  SessaoTreino? ativaDe(String alunoId) {
    try { return state.lastWhere((s) => s.alunoId == alunoId && s.emAndamento); } catch (_) { return null; }
  }

  List<SessaoTreino> doDia(DateTime dia) => state.where((s) =>
    s.inicio.year == dia.year && s.inicio.month == dia.month && s.inicio.day == dia.day).toList();

  void reload() => state = List.from(Store.sessoesCache);
}
final sessoesProvider = StateNotifierProvider<SessoesNotifier, List<SessaoTreino>>((_) => SessoesNotifier());

/// Exclusão completa de um aluno: remove localmente (com cascata),
/// recarrega todos os providers e limpa a nuvem privada + pacote público.
Future<void> excluirAlunoCompleto(WidgetRef ref, String alunoId) async {
  ref.read(alunosProvider.notifier).remover(alunoId);
  ref.read(treinosProvider.notifier).reload();
  ref.read(avaliacoesProvider.notifier).reload();
  ref.read(pagamentosProvider.notifier).reload();
  ref.read(avisosProvider.notifier).reload();
  ref.read(sessoesProvider.notifier).reload();
  await CloudSync.excluirAlunoDaNuvem(alunoId);
  try {
    final codigo = await Store.getCodigoConvite();
    await CloudSync.removerDoPacotePublico(codigo, alunoId);
  } catch (_) {}
  await CloudSync.publicarPacoteCompleto();
}

/// Mescla duas listas por id (nuvem vence em caso de conflito).
/// Assim, uma nuvem vazia nunca apaga os dados locais.
List<T> mesclarPorId<T>(List<T> local, List<T> nuvem, String Function(T) idDe) {
  final idsNuvem = nuvem.map(idDe).toSet();
  return [
    ...nuvem,
    for (final item in local) if (!idsNuvem.contains(idDe(item))) item,
  ];
}

/// Aplica dados baixados da nuvem no estado local (mescla por id, usa após um pull).
void aplicarDadosNuvem(
  WidgetRef ref, {
  required List<Aluno> alunos,
  required List<Treino> treinos,
  required List<Avaliacao> avaliacoes,
  required List<Pagamento> pagamentos,
  required List<Plano> planos,
  required List<Aviso> avisos,
  required List<Usuario> usuarios,
  required List<SessaoTreino> sessoes,
}) {
  final mAlunos = mesclarPorId(ref.read(alunosProvider), alunos, (a) => a.id);
  final mTreinos = mesclarPorId(ref.read(treinosProvider), treinos, (t) => t.id);
  final mAvaliacoes = mesclarPorId(ref.read(avaliacoesProvider), avaliacoes, (a) => a.id);
  final mPagamentos = mesclarPorId(ref.read(pagamentosProvider), pagamentos, (p) => p.id);
  final mPlanos = mesclarPorId(ref.read(planosProvider), planos, (p) => p.id);
  final mAvisos = mesclarPorId(ref.read(avisosProvider), avisos, (n) => n.id);
  final mUsuarios = mesclarPorId(ref.read(usuariosProvider), usuarios, (u) => u.id);
  final mSessoes = mesclarPorId(ref.read(sessoesProvider), sessoes, (s) => s.id);

  MockDB.alunos = List.from(mAlunos);
  MockDB.treinos = List.from(mTreinos);
  MockDB.avaliacoes = List.from(mAvaliacoes);
  MockDB.pagamentos = List.from(mPagamentos);
  MockDB.planos = List.from(mPlanos);
  MockDB.avisos = List.from(mAvisos);
  MockDB.usuarios = List.from(mUsuarios);
  Store.sessoesCache = List.from(mSessoes);

  // Persiste localmente (em segundo plano)
  Store.save(alunos: mAlunos, treinos: mTreinos, avaliacoes: mAvaliacoes,
      pagamentos: mPagamentos, planos: mPlanos, avisos: mAvisos, usuarios: mUsuarios);
  Store.saveSessoes(mSessoes);

  ref.read(alunosProvider.notifier).reload();
  ref.read(treinosProvider.notifier).reload();
  ref.read(avaliacoesProvider.notifier).reload();
  ref.read(pagamentosProvider.notifier).reload();
  ref.read(planosProvider.notifier).reload();
  ref.read(avisosProvider.notifier).reload();
  ref.read(usuariosProvider.notifier).reload();
  ref.read(sessoesProvider.notifier).reload();
}
