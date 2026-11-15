import 'package:flutter/material.dart';
import 'dashboard.dart';
import 'alunos.dart';
import 'treinos.dart';
import 'avaliacoes.dart';
import 'financeiro.dart';

class PersonalShell extends StatefulWidget {
  final int tab;
  const PersonalShell({super.key, this.tab = 0});
  @override
  State<PersonalShell> createState() => _PersonalShellState();
}
class _PersonalShellState extends State<PersonalShell> {
  late int idx;
  @override
  void initState() { super.initState(); idx = widget.tab; }
  @override
  Widget build(BuildContext context) {
    final telas = const [DashboardScreen(), AlunosScreen(), TreinosScreen(), AvaliacoesScreen(), FinanceiroScreen()];
    return Scaffold(
      body: telas[idx],
      bottomNavigationBar: NavigationBar(selectedIndex: idx, onDestinationSelected: (i) => setState(() => idx = i), destinations: const [
        NavigationDestination(icon: Icon(Icons.dashboard), label: 'Início'),
        NavigationDestination(icon: Icon(Icons.people), label: 'Alunos'),
        NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Treinos'),
        NavigationDestination(icon: Icon(Icons.assessment), label: 'Avaliações'),
        NavigationDestination(icon: Icon(Icons.attach_money), label: 'Financeiro'),
      ]),
    );
  }
}
