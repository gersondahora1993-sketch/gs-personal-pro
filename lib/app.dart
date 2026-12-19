import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/auth/login.dart';
import 'screens/personal/shell.dart';
import 'screens/personal/alunos.dart';
import 'screens/personal/treinos.dart';
import 'screens/personal/avaliacoes.dart';
import 'screens/personal/checkins.dart';
import 'screens/personal/planos.dart';
import 'screens/personal/convite.dart';
import 'screens/suporte/usuarios_gestao.dart';
import 'screens/aluno/aluno_area.dart';
import 'screens/aluno/vincular.dart';
import 'screens/execucao/execucao.dart';
import 'screens/execucao/video_demo.dart';
import 'core/theme.dart';

final router = GoRouter(initialLocation: '/', routes: [
  GoRoute(path: '/', builder: (_, __) => const LoginScreen()),
  GoRoute(path: '/personal', builder: (_, __) => const PersonalShell(tab: 0)),
  GoRoute(path: '/personal/alunos', builder: (_, __) => const PersonalShell(tab: 1)),
  GoRoute(path: '/personal/treinos', builder: (_, __) => const PersonalShell(tab: 2)),
  GoRoute(path: '/personal/avaliacoes', builder: (_, __) => const PersonalShell(tab: 3)),
  GoRoute(path: '/personal/financeiro', builder: (_, __) => const PersonalShell(tab: 4)),
  GoRoute(path: '/personal/alunos/novo', builder: (_, __) => const AlunoFormScreen()),
  GoRoute(path: '/personal/alunos/:id', builder: (_, s) => AlunoDetalheScreen(alunoId: s.pathParameters['id']!)),
  GoRoute(path: '/personal/alunos/:id/editar', builder: (_, s) => AlunoFormScreen(alunoId: s.pathParameters['id'])),
  GoRoute(path: '/personal/treinos/novo', builder: (_, s) => TreinoFormScreen(alunoPreselecionado: s.uri.queryParameters['alunoId'])),
  GoRoute(path: '/personal/treinos/:id/editar', builder: (_, s) => TreinoFormScreen(treinoId: s.pathParameters['id'])),
  GoRoute(path: '/personal/treinos/biblioteca', builder: (_, __) => const BibliotecaScreen()),
  GoRoute(path: '/personal/treinos/:id', builder: (_, s) => TreinoDetalheScreen(treinoId: s.pathParameters['id']!)),
  GoRoute(path: '/personal/avaliacoes/nova', builder: (_, s) => AvaliacaoFormScreen(alunoPreselecionado: s.uri.queryParameters['alunoId'])),
  GoRoute(path: '/personal/avaliacoes/:id', builder: (_, s) => AvaliacaoDetalheScreen(avaliacaoId: s.pathParameters['id']!)),
  GoRoute(path: '/personal/checkins', builder: (_, __) => const CheckinsScreen()),
  GoRoute(path: '/personal/convite', builder: (_, __) => const ConviteScreen()),
  GoRoute(path: '/planos', builder: (_, __) => const PlanosScreen()),
  GoRoute(path: '/suporte/usuarios', builder: (_, __) => const UsuariosGestaoScreen()),
  GoRoute(path: '/aluno/vincular', builder: (_, __) => const VincularScreen()),
  GoRoute(path: '/execucao/:id', builder: (_, s) => ExecucaoTreinoScreen(treinoId: s.pathParameters['id']!)),
  GoRoute(path: '/video', builder: (_, s) => VideoDemoScreen(exercicioId: s.uri.queryParameters['exId'] ?? 'e1')),
  GoRoute(path: '/aluno', builder: (_, __) => const AlunoAreaScreen()),
  GoRoute(path: '/aluno-demo', builder: (_, __) => const AlunoAreaScreen()),
]);

class GSApp extends StatelessWidget {
  const GSApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'GS Personal Pro',
      theme: AppTheme.light,
      darkTheme: AppTheme.darkTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
