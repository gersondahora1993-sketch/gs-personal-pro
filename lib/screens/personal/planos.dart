import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/app_state.dart';
import '../../models/models.dart';

/// Tela de gestão de planos do personal (controle interno).
/// O personal cadastra seus próprios planos (mensal, trimestral, semestral, anual)
/// para conferência e controle de alunos e cobranças.
/// Não há assinatura automática dentro do app — este é apenas controle de gestão.
class PlanosScreen extends ConsumerStatefulWidget {
  const PlanosScreen({super.key});

  @override
  ConsumerState<PlanosScreen> createState() => _PlanosScreenState();
}

class _PlanosScreenState extends ConsumerState<PlanosScreen> {
  @override
  Widget build(BuildContext context) {
    final planos = ref.watch(planosProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Meus Planos de Controle')),
      floatingActionButton: FloatingActionButton(
        onPressed: _novoPlano,
        child: const Icon(Icons.add),
        tooltip: 'Cadastrar novo plano',
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: const Text(
            'Cadastre aqui os planos que usa para controlar seus alunos e cobranças. '
            'Este é apenas um controle interno — não há cobrança automática dentro do app.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: planos.isEmpty
              ? const Center(child: Text('Nenhum plano cadastrado ainda.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: planos.length,
                  itemBuilder: (c, i) {
                    final p = planos[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: const Icon(Icons.card_membership, color: Color(0xFF0EA5E9)),
                        title: Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('R\$ ${p.valor.toStringAsFixed(2)} • ${p.duracaoDias} dias'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            ref.read(planosProvider.notifier).remove(p.id);
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }

  void _novoPlano() {
    final nome = TextEditingController();
    final valor = TextEditingController(text: '100');
    final dias = TextEditingController(text: '30');

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Novo plano de controle'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nome, decoration: const InputDecoration(labelText: 'Nome do plano')),
          TextField(controller: valor, decoration: const InputDecoration(labelText: 'Valor R\$'), keyboardType: TextInputType.number),
          TextField(controller: dias, decoration: const InputDecoration(labelText: 'Duração (dias)'), keyboardType: TextInputType.number),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              ref.read(planosProvider.notifier).add(Plano(
                id: newId(),
                nome: nome.text.isEmpty ? 'Novo plano' : nome.text,
                valor: double.tryParse(valor.text.replaceAll(',', '.')) ?? 100,
                duracaoDias: int.tryParse(dias.text) ?? 30,
              ));
              Navigator.pop(c);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}
