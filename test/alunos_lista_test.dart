import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_personal_pro/core/utils.dart';
import 'package:gs_personal_pro/data/mock_db.dart';
import 'package:gs_personal_pro/models/models.dart';
import 'package:gs_personal_pro/screens/personal/alunos.dart';
import 'package:gs_personal_pro/state/app_state.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });
  test('iniciais não quebra com nome vazio ou só espaços', () {
    expect(iniciais(''), '?');
    expect(iniciais('   '), '?');
    expect(iniciais('Ana'), 'A');
    expect(iniciais('Ana Paula'), 'AP');
  });

  test('planoById não quebra com lista de planos vazia', () {
    final backup = List<Plano>.from(MockDB.planos);
    MockDB.planos = [];
    try {
      final p = MockDB.planoById('qualquer');
      expect(p.nome, isNotEmpty);
    } finally {
      MockDB.planos = backup;
    }
  });

  test('mesclarPorId: nuvem vazia nunca apaga o local; nuvem vence conflito', () {
    final local = [
      Aluno(id: 'a1', nome: 'Local', telefone: '1', nascimento: DateTime(2000, 1, 1), peso: 70, altura: 1.7, objetivo: Objetivo.hipertrofia, planoId: 'p1', vencimento: DateTime.now()),
    ];
    final vazio = mesclarPorId<Aluno>(local, [], (a) => a.id);
    expect(vazio.length, 1);

    final remoto = [
      Aluno(id: 'a1', nome: 'Nuvem', telefone: '2', nascimento: DateTime(2000, 1, 1), peso: 80, altura: 1.7, objetivo: Objetivo.hipertrofia, planoId: 'p1', vencimento: DateTime.now()),
      Aluno(id: 'a2', nome: 'Novo', telefone: '3', nascimento: DateTime(2000, 1, 1), peso: 60, altura: 1.6, objetivo: Objetivo.emagrecimento, planoId: 'p1', vencimento: DateTime.now()),
    ];
    final mesclado = mesclarPorId<Aluno>(local, remoto, (a) => a.id);
    expect(mesclado.length, 2);
    expect(mesclado.firstWhere((a) => a.id == 'a1').nome, 'Nuvem');
  });

  testWidgets('Lista de alunos exibe o aluno cadastrado (regressão: lista vazia)', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Viewport alto para todos os itens da lista caberem (ListView é lazy)
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: AlunosScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Buscar aluno...'), findsOneWidget);

    container.read(alunosProvider.notifier).add(Aluno(
      id: 't1', nome: 'Teste da Silva', telefone: '(11) 90000-0000',
      nascimento: DateTime(1995, 1, 1), peso: 70, altura: 1.7,
      objetivo: Objetivo.hipertrofia, planoId: 'p1',
      vencimento: DateTime.now().add(const Duration(days: 30)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Teste da Silva'), findsOneWidget);
  });

  testWidgets('Lista não quebra com aluno de nome vazio (mostra ?)', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: AlunosScreen()),
    ));
    await tester.pumpAndSettle();

    container.read(alunosProvider.notifier).add(Aluno(
      id: 't2', nome: '', telefone: '(11) 90000-0000',
      nascimento: DateTime(1995, 1, 1), peso: 70, altura: 1.7,
      objetivo: Objetivo.hipertrofia, planoId: 'p1',
      vencimento: DateTime.now().add(const Duration(days: 30)),
    ));
    await tester.pumpAndSettle();

    // Não pode lançar exceção e a lista deve continuar renderizando
    expect(tester.takeException(), isNull);
  });
}
