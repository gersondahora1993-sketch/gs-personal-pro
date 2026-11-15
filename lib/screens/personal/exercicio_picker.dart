import 'package:flutter/material.dart';
import '../../data/mock_db.dart';
import '../../models/models.dart';

/// Grade de grupos musculares para o personal montar treinos.
class GrupoMuscular {
  final String nome;
  final String imagem;
  final Color cor;
  const GrupoMuscular(this.nome, this.imagem, this.cor);
}

const gruposMusculares = [
  GrupoMuscular('Peito', 'assets/grupos/peitoral.jpeg', Color(0xFFEF4444)),
  GrupoMuscular('Costas', 'assets/grupos/costas.jpeg', Color(0xFF6366F1)),
  GrupoMuscular('Pernas', 'assets/grupos/pernas.jpeg', Color(0xFF10B981)),
  GrupoMuscular('Glúteos', 'assets/grupos/gluteos.jpeg', Color(0xFFEC4899)),
  GrupoMuscular('Ombros', 'assets/grupos/ombro.jpeg', Color(0xFFF59E0B)),
  GrupoMuscular('Bíceps', 'assets/grupos/biceps.jpeg', Color(0xFF0EA5E9)),
  GrupoMuscular('Tríceps', 'assets/grupos/triceps.jpeg', Color(0xFF8B5CF6)),
  GrupoMuscular('Antebraço', 'assets/grupos/antebraco.jpeg', Color(0xFFF97316)),
  GrupoMuscular('Abdômen', 'assets/grupos/abdomen.jpeg', Color(0xFF14B8A6)),
  GrupoMuscular('Exercícios funcionais', 'assets/grupos/funcional.jpeg', Color(0xFF84CC16)),
  GrupoMuscular('Cardio', 'assets/grupos/cardio.jpeg', Color(0xFFF43F5E)),
  GrupoMuscular('Alongamento', 'assets/grupos/alongamento.jpeg', Color(0xFF06B6D4)),
];

GrupoMuscular grupoDe(String nome) =>
    gruposMusculares.firstWhere((g) => g.nome == nome,
        orElse: () => GrupoMuscular(nome, 'assets/grupos/peitoral.jpeg', const Color(0xFF94A3B8)));

List<ExercicioRef> exerciciosDoGrupo(String grupo) =>
    MockDB.exercicios.where((e) => e.grupo == grupo).toList();

/// Card individual de grupo (usado na grade).
class GrupoCard extends StatelessWidget {
  final GrupoMuscular grupo;
  final int total;
  final VoidCallback onTap;
  const GrupoCard({super.key, required this.grupo, required this.total, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(12), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(grupo.imagem, width: 52, height: 52, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(width: 52, height: 52, color: grupo.cor.withValues(alpha: .12), child: Icon(Icons.fitness_center, color: grupo.cor)))),
          const SizedBox(height: 8),
          Text(grupo.nome, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text('$total exercícios', style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ])),
      ),
    );
  }
}

/// Tela seletora: grade de grupos → lista de exercícios → retorna o escolhido.
class SelecionarExercicioScreen extends StatefulWidget {
  final String? titulo;
  const SelecionarExercicioScreen({super.key, this.titulo});
  @override
  State<SelecionarExercicioScreen> createState() => _SelecionarExercicioScreenState();
}

class _SelecionarExercicioScreenState extends State<SelecionarExercicioScreen> {
  String? _grupo;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo ?? (_grupo == null ? 'Escolha o grupo muscular' : _grupo!))),
      body: _grupo == null ? _grade() : _lista(_grupo!),
    );
  }

  Widget _grade() {
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.92,
      children: [for (final g in gruposMusculares)
        GrupoCard(grupo: g, total: exerciciosDoGrupo(g.nome).length, onTap: () => setState(() => _grupo = g.nome))],
    );
  }

  Widget _lista(String grupo) {
    final exercicios = exerciciosDoGrupo(grupo);
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: exercicios.length,
      itemBuilder: (c, i) {
        final e = exercicios[i];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 5),
          child: ListTile(
            leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(e.imagemUrl, width: 54, height: 54, fit: BoxFit.cover, errorBuilder: (ctx, err, stk) => const Icon(Icons.fitness_center))),
            title: Text(e.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(e.descricao, maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.add_circle, color: Color(0xFF10B981)),
            onTap: () => Navigator.pop(context, e),
          ),
        );
      },
    );
  }
}
