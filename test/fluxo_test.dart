import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gs_personal_pro/data/cloud_sync.dart';
import 'package:gs_personal_pro/models/models.dart';
import 'package:gs_personal_pro/state/app_state.dart';
import 'package:gs_personal_pro/state/assinatura.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Personal cria um plano mensal', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final plano = Plano(id: newId(), nome: 'Mensal Personal 3x/sem', valor: 450, duracaoDias: 30);
    container.read(planosProvider.notifier).add(plano);

    final planos = container.read(planosProvider);
    expect(planos.any((p) => p.id == plano.id && p.nome == 'Mensal Personal 3x/sem'), isTrue);
  });

  test('Personal cadastra um aluno novo', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final aluno = Aluno(
      id: newId(), nome: 'Fulano de Tal', telefone: '(11) 90000-0000',
      nascimento: DateTime(1992, 3, 15), peso: 78, altura: 1.75,
      objetivo: Objetivo.hipertrofia, planoId: 'p3',
      vencimento: DateTime.now().add(const Duration(days: 30)),
    );
    container.read(alunosProvider.notifier).add(aluno);

    final alunos = container.read(alunosProvider);
    expect(alunos.any((a) => a.id == aluno.id && a.nome == 'Fulano de Tal'), isTrue);
  });

  test('Personal monta uma ficha de treino (Treino A) com exercícios', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final alunoId = newId();
    final treino = Treino(
      id: newId(), alunoId: alunoId, letra: 'A', titulo: 'Peito + Tríceps',
      data: DateTime.now(),
      exercicios: [
        TreinoExercicio(exercicioId: 'e1', series: 4, repeticoes: '10-12', intervaloSeg: 90, cargaInicial: 40),
        TreinoExercicio(exercicioId: 'e5', series: 3, repeticoes: '12', intervaloSeg: 60, cargaInicial: 20),
      ],
    );
    container.read(treinosProvider.notifier).add(treino);

    final t = container.read(treinosProvider).firstWhere((x) => x.id == treino.id);
    expect(t.letra, 'A');
    expect(t.exercicios.length, 2);
    expect(t.exercicios.first.series, 4);
  });

  test('Personal vincula o aluno pelo código de convite', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final aluno = Aluno(
      id: newId(), nome: 'Aluna Vinculada', telefone: '(11) 91111-1111',
      nascimento: DateTime(1995, 5, 5), peso: 62, altura: 1.62,
      objetivo: Objetivo.emagrecimento, planoId: 'p2',
      vencimento: DateTime.now().add(const Duration(days: 30)),
    );
    container.read(alunosProvider.notifier).add(aluno);

    const codigo = 'GS-ABC123';
    container.read(alunosProvider.notifier).vincular(aluno.id, codigo);

    final vinculado = container.read(alunosProvider).firstWhere((a) => a.id == aluno.id);
    expect(vinculado.vinculado, isTrue);
    expect(vinculado.codigoPersonal, codigo);
    expect(vinculado.vinculadoEm, isNotNull);
  });

  test('Fluxo completo: check-in, marcar exercícios com carga e check-out', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final alunoId = newId();
    final treinoId = newId();
    final treino = Treino(
      id: treinoId, alunoId: alunoId, letra: 'B', titulo: 'Costas + Bíceps',
      data: DateTime.now(),
      exercicios: [
        TreinoExercicio(exercicioId: 'e3', series: 4, repeticoes: '10', intervaloSeg: 90, cargaInicial: 50),
        TreinoExercicio(exercicioId: 'e4', series: 3, repeticoes: '12', intervaloSeg: 60, cargaInicial: 14),
      ],
    );
    container.read(treinosProvider.notifier).add(treino);

    // CHECK-IN: aluno inicia o treino
    final sessao = container.read(sessoesProvider.notifier).iniciar(treinoId, alunoId);
    expect(sessao.emAndamento, isTrue);
    expect(sessao.treinoId, treinoId);
    expect(sessao.alunoId, alunoId);

    // Treino em andamento visível para o aluno
    final ativa = container.read(sessoesProvider.notifier).ativaDe(alunoId);
    expect(ativa?.id, sessao.id);

    // Aluno conclui o 1º exercício e registra a carga usada
    container.read(sessoesProvider.notifier).definirCarga(sessao.id, 0, 55);
    container.read(sessoesProvider.notifier).toggleCheck(sessao.id, 0, null);
    container.read(sessoesProvider.notifier).toggleCheck(sessao.id, 1, null);

    var emAndamento = container.read(sessoesProvider).firstWhere((s) => s.id == sessao.id);
    expect(emAndamento.checks[0], isTrue);
    expect(emAndamento.checks[1], isTrue);
    expect(emAndamento.cargas[0], 55);
    expect(emAndamento.concluidos, 2);

    // CHECK-OUT: aluno finaliza com nota e feedback
    container.read(sessoesProvider.notifier).concluir(sessao.id, nota: 5, feedback: 'Treino pesado, gostei!');

    final finalizada = container.read(sessoesProvider).firstWhere((s) => s.id == sessao.id);
    expect(finalizada.emAndamento, isFalse);
    expect(finalizada.fim, isNotNull);
    expect(finalizada.nota, 5);
    expect(finalizada.feedback, 'Treino pesado, gostei!');
    expect(finalizada.duracaoSeg, greaterThanOrEqualTo(0));

    // Não há mais treino em andamento
    expect(container.read(sessoesProvider.notifier).ativaDe(alunoId), isNull);
  });

  test('Personal lança mensalidade e dá baixa no pagamento', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final alunoId = newId();
    final pagamento = Pagamento(
      id: newId(), alunoId: alunoId, valor: 450,
      vencimento: DateTime.now().add(const Duration(days: 5)),
    );
    container.read(pagamentosProvider.notifier).add(pagamento);

    var p = container.read(pagamentosProvider).firstWhere((x) => x.id == pagamento.id);
    expect(p.status, StatusPagamento.pendente);

    container.read(pagamentosProvider.notifier).darBaixa(pagamento.id);

    p = container.read(pagamentosProvider).firstWhere((x) => x.id == pagamento.id);
    expect(p.status, StatusPagamento.pago);
    expect(p.pagoEm, isNotNull);
  });

  test('Personal duplica um treino para outro aluno', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final alunoA = newId();
    final alunoB = newId();
    final treino = Treino(
      id: newId(), alunoId: alunoA, letra: 'C', titulo: 'Pernas',
      data: DateTime.now(),
      exercicios: [TreinoExercicio(exercicioId: 'e2', series: 4, repeticoes: '12', intervaloSeg: 90, cargaInicial: 60)],
    );
    container.read(treinosProvider.notifier).add(treino);

    container.read(treinosProvider.notifier).duplicar(treino.id, alunoB);

    final copias = container.read(treinosProvider).where((t) => t.alunoId == alunoB).toList();
    expect(copias.length, 1);
    expect(copias.first.titulo, contains('cópia'));
    expect(copias.first.exercicios.length, 1);
  });

  test('Adesão: teste grátis, assinatura e cancelamento', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Começa grátis com limite de 1 aluno
    var a = container.read(assinaturaProvider);
    expect(a.pro, isFalse);
    expect(a.maxAlunos, 1);

    // Inicia o teste grátis de 10 dias → libera tudo
    await container.read(assinaturaProvider.notifier).iniciarTeste();
    a = container.read(assinaturaProvider);
    expect(a.emTeste, isTrue);
    expect(a.maxAlunos, -1); // ilimitado durante o teste
    expect(a.pro, isTrue);

    // Assina o plano Entrada (3 alunos)
    await container.read(assinaturaProvider.notifier).assinar(PlanoTipo.entrada, dias: 30);
    a = container.read(assinaturaProvider);
    expect(a.maxAlunos, 3);

    // Assina o Ilimitado
    await container.read(assinaturaProvider.notifier).assinar(PlanoTipo.ilimitado, dias: 365);
    a = container.read(assinaturaProvider);
    expect(a.maxAlunos, -1);
    expect(a.pro, isTrue);
  });

  test('Cancelamento volta ao plano grátis (sem teste ativo)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(assinaturaProvider.notifier).assinar(PlanoTipo.ilimitado, dias: 365);
    expect(container.read(assinaturaProvider).maxAlunos, -1);

    await container.read(assinaturaProvider.notifier).cancelar();
    final a = container.read(assinaturaProvider);
    expect(a.tipo, PlanoTipo.gratis);
    expect(a.pro, isFalse);
    expect(a.maxAlunos, 1);
  });

  test('Código de convite é determinístico por conta (igual em todos os aparelhos)', () {
    const uid = 'abc123XYZ789DEF456ghi000jkl';
    final c1 = CloudSync.codigoParaUid(uid);
    final c2 = CloudSync.codigoParaUid(uid);
    expect(c1, c2);
    expect(c1, startsWith('GS-'));
    expect(extrairCodigoConvite('meu código é $c1'), c1);

    // UIDs diferentes geram códigos diferentes
    expect(CloudSync.codigoParaUid('outro-uid-000111222333'), isNot(c1));
  });

  test('extrairCodigoConvite entende link completo e código solto', () {
    expect(extrairCodigoConvite('GS-9G4DSY'), 'GS-9G4DSY');
    expect(
      extrairCodigoConvite('Treine comigo! https://gs-personal-pro.web.app/join/GS-9G4DSY'),
      'GS-9G4DSY',
    );
    expect(extrairCodigoConvite('sem código aqui'), '');
  });

  test('Personal edita um treino existente (troca exercícios e cargas)', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final t = Treino(
      id: newId(), alunoId: 'a1', letra: 'A', titulo: 'Antigo',
      data: DateTime.now(),
      exercicios: [TreinoExercicio(exercicioId: 'e1', series: 3, repeticoes: '12', intervaloSeg: 60, cargaInicial: 10)],
    );
    container.read(treinosProvider.notifier).add(t);

    container.read(treinosProvider.notifier).update(Treino(
      id: t.id, alunoId: 'a1', letra: 'A', titulo: 'Novo título',
      data: DateTime.now(),
      exercicios: [
        TreinoExercicio(exercicioId: 'e1', series: 4, repeticoes: '10', intervaloSeg: 90, cargaInicial: 20),
        TreinoExercicio(exercicioId: 'e5', series: 3, repeticoes: '12', intervaloSeg: 60, cargaInicial: 15),
      ],
    ));

    final editado = container.read(treinosProvider).firstWhere((x) => x.id == t.id);
    expect(editado.titulo, 'Novo título');
    expect(editado.exercicios.length, 2);
    expect(editado.exercicios.first.series, 4);
    expect(editado.exercicios.first.cargaInicial, 20);
  });

  test('Personal exclui um treino (mantém os outros)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final t1 = Treino(id: newId(), alunoId: 'a1', letra: 'A', titulo: 'Sair', data: DateTime.now(), exercicios: []);
    final t2 = Treino(id: newId(), alunoId: 'a1', letra: 'B', titulo: 'Ficar', data: DateTime.now(), exercicios: []);
    container.read(treinosProvider.notifier).add(t1);
    container.read(treinosProvider.notifier).add(t2);

    await container.read(treinosProvider.notifier).remover(t1.id);

    expect(container.read(treinosProvider).any((t) => t.id == t1.id), isFalse);
    expect(container.read(treinosProvider).any((t) => t.id == t2.id), isTrue);
  });

  test('Vincular guarda o personalUid (vindo da nuvem)', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final aluno = Aluno(
      id: newId(), nome: 'Tamires', telefone: '(11) 90000-0000',
      nascimento: DateTime(1995, 1, 1), peso: 57, altura: 1.65,
      objetivo: Objetivo.condicionamento, planoId: 'p1',
      vencimento: DateTime.now().add(const Duration(days: 30)),
    );
    container.read(alunosProvider.notifier).add(aluno);
    container.read(alunosProvider.notifier).vincular(aluno.id, 'GS-ABC123', personalUid: 'uid-do-personal');

    final v = container.read(alunosProvider).firstWhere((a) => a.id == aluno.id);
    expect(v.vinculado, isTrue);
    expect(v.personalUid, 'uid-do-personal');
  });

  test('Adicionar fotos de evolução anexa à avaliação', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final av = Avaliacao(
      id: newId(), alunoId: 'a1', data: DateTime.now(),
      peso: 70, altura: 1.70, cintura: 80, abdomen: 84, bracoDir: 35, coxaDir: 58,
      pescoco: 38, torax: 95, quadril: 92, bracoEsq: 34.5,
      antebraco: 28, coxaEsq: 57, panturrilha: 37, gordura: 18.5,
    );
    container.read(avaliacoesProvider.notifier).add(av);
    container.read(avaliacoesProvider.notifier).adicionarFotos(av.id, ['/tmp/foto1.jpg', '/tmp/foto2.jpg']);

    final atual = container.read(avaliacoesProvider).firstWhere((a) => a.id == av.id);
    expect(atual.fotos, ['/tmp/foto1.jpg', '/tmp/foto2.jpg']);
    expect(atual.pescoco, 38);
    expect(atual.quadril, 92);
    expect(atual.gordura, 18.5);

    // Serialização mantém as medidas novas (e carrega antigas sem elas)
    final json = atual.toJson();
    expect(json['pescoco'], 38);
    final antiga = Avaliacao.fromJson({'id': 'x', 'alunoId': 'a', 'data': DateTime.now().toIso8601String()});
    expect(antiga.pescoco, 0);
    expect(antiga.gordura, 0);

    // Lista vazia não altera nada
    container.read(avaliacoesProvider.notifier).adicionarFotos(av.id, []);
    expect(container.read(avaliacoesProvider).firstWhere((a) => a.id == av.id).fotos.length, 2);
  });

  test('Excluir aluno remove tudo vinculado a ele (e mantém os outros)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final a1 = Aluno(id: newId(), nome: 'Sair', telefone: '1', nascimento: DateTime(2000, 1, 1), peso: 70, altura: 1.7, objetivo: Objetivo.hipertrofia, planoId: 'p1', vencimento: DateTime.now());
    final a2 = Aluno(id: newId(), nome: 'Ficar', telefone: '2', nascimento: DateTime(2000, 1, 1), peso: 70, altura: 1.7, objetivo: Objetivo.hipertrofia, planoId: 'p1', vencimento: DateTime.now());
    container.read(alunosProvider.notifier).add(a1);
    container.read(alunosProvider.notifier).add(a2);

    final t1 = Treino(id: newId(), alunoId: a1.id, letra: 'A', titulo: 'T1', data: DateTime.now(), exercicios: []);
    final t2 = Treino(id: newId(), alunoId: a2.id, letra: 'A', titulo: 'T2', data: DateTime.now(), exercicios: []);
    container.read(treinosProvider.notifier).add(t1);
    container.read(treinosProvider.notifier).add(t2);

    container.read(avaliacoesProvider.notifier).add(Avaliacao(id: newId(), alunoId: a1.id, data: DateTime.now(), peso: 70, altura: 1.7, cintura: 80, abdomen: 84, bracoDir: 35, coxaDir: 58));
    container.read(pagamentosProvider.notifier).add(Pagamento(id: newId(), alunoId: a1.id, valor: 100, vencimento: DateTime.now()));
    container.read(avisosProvider.notifier).add(Aviso(id: newId(), alunoId: a1.id, titulo: 'x', mensagem: 'y', data: DateTime.now()));

    // Mesmo fluxo da UI: remover (cascata no MockDB) + recarregar os providers
    container.read(alunosProvider.notifier).remover(a1.id);
    container.read(treinosProvider.notifier).reload();
    container.read(avaliacoesProvider.notifier).reload();
    container.read(pagamentosProvider.notifier).reload();
    container.read(avisosProvider.notifier).reload();
    container.read(sessoesProvider.notifier).reload();

    expect(container.read(alunosProvider).any((a) => a.id == a1.id), isFalse);
    expect(container.read(alunosProvider).any((a) => a.id == a2.id), isTrue);
    expect(container.read(treinosProvider).any((t) => t.id == t1.id), isFalse);
    expect(container.read(treinosProvider).any((t) => t.id == t2.id), isTrue);
    expect(container.read(avaliacoesProvider).any((a) => a.alunoId == a1.id), isFalse);
    expect(container.read(pagamentosProvider).any((p) => p.alunoId == a1.id), isFalse);
    expect(container.read(avisosProvider).any((n) => n.alunoId == a1.id), isFalse);
  });
}
