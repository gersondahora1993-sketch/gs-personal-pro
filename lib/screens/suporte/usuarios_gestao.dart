import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../state/app_state.dart';
import '../../models/models.dart';

/// Tela de gestão de usuários — exclusiva para o suporte master.
/// Permite listar, editar, desativar e excluir usuários cadastrados no sistema.
/// Não há assinatura automática: a cobrança é feita manualmente pelo WhatsApp.
class UsuariosGestaoScreen extends ConsumerWidget {
  static const emailMaster = 'suporte@gspersonalpro.com.br'; // Altere para o seu email de suporte

  const UsuariosGestaoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuarios = ref.watch(usuariosProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestão de Usuários (Suporte Master)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () {
              ref.read(sessaoProvider.notifier).logout();
              context.go('/');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.supervised_user_circle, color: Color(0xFF0EA5E9), size: 28),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Usuários cadastrados',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Apenas o suporte master pode acessar esta tela. '
                  'Você pode editar, desativar ou excluir qualquer usuário do sistema. '
                  'A cobrança é feita manualmente via WhatsApp.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: usuarios.isEmpty
                ? const Center(child: Text('Nenhum usuário cadastrado ainda.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: usuarios.length,
                    itemBuilder: (c, i) {
                      final u = usuarios[i];
                      final ehMaster = u.email == emailMaster;
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: ehMaster ? Colors.amber : Colors.blue,
                            child: Text(
                              u.email.isNotEmpty ? u.email[0].toUpperCase() : '?',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(
                            u.nome.isNotEmpty ? u.nome : u.email,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: ehMaster ? Colors.amber.shade800 : Colors.black87,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.email, style: const TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Chip(
                                    label: Text(
                                      u.isSuporte ? 'SUPORTE' : 'CLIENTE',
                                      style: const TextStyle(fontSize: 10, color: Colors.white),
                                    ),
                                    backgroundColor: u.isSuporte ? Colors.amber : Colors.blue,
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  const SizedBox(width: 8),
                                  Chip(
                                    label: Text(
                                      u.ativo ? 'ATIVO' : 'INATIVO',
                                      style: const TextStyle(fontSize: 10, color: Colors.white),
                                    ),
                                    backgroundColor: u.ativo ? Colors.green : Colors.grey,
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: ehMaster
                              ? const Icon(Icons.shield, color: Colors.amber)
                              : PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert),
                                  onSelected: (op) async {
                                    if (op == 'editar') {
                                      _editarUsuario(context, ref, u);
                                    } else if (op == 'toggle') {
                                      ref.read(usuariosProvider.notifier).toggleAtivo(u.id);
                                    } else if (op == 'excluir') {
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (d) => AlertDialog(
                                          title: const Text('Excluir usuário?'),
                                          content: Text('Todos os dados de ${u.nome} (${u.email}) serão apagados. Essa ação não pode ser desfeita.'),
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
                                      if (ok == true && context.mounted) {
                                        ref.read(usuariosProvider.notifier).remover(u.id);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Usuário ${u.nome} excluído.')),
                                        );
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'editar',
                                      child: Row(
                                        children: [
                                          const Icon(Icons.edit, size: 18),
                                          const SizedBox(width: 8),
                                          const Text('Editar'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Row(
                                        children: [
                                          Icon(u.ativo ? Icons.block : Icons.check_circle, size: 18),
                                          const SizedBox(width: 8),
                                          Text(u.ativo ? 'Desativar' : 'Ativar'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'excluir',
                                      child: Row(
                                        children: [
                                          const Icon(Icons.delete, size: 18, color: Colors.red),
                                          const SizedBox(width: 8),
                                          const Text('Excluir', style: TextStyle(color: Colors.red)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: () => _cadastrarUsuario(context, ref),
              icon: const Icon(Icons.person_add),
              label: const Text('Cadastrar novo usuário manualmente'),
            ),
          ),
        ],
      ),
    );
  }

  void _editarUsuario(BuildContext context, WidgetRef ref, Usuario u) {
    final nomeCtrl = TextEditingController(text: u.nome);
    final emailCtrl = TextEditingController(text: u.email);
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Editar usuário'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome')),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              ref.read(usuariosProvider.notifier).update(Usuario(
                id: u.id,
                email: emailCtrl.text.trim(),
                nome: nomeCtrl.text.trim(),
                dataCadastro: u.dataCadastro,
                ativo: u.ativo,
                isSuporte: u.isSuporte,
              ));
              Navigator.pop(d);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  void _cadastrarUsuario(BuildContext context, WidgetRef ref) {
    final nomeCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Novo usuário'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome')),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              ref.read(usuariosProvider.notifier).add(Usuario(
                id: newId(),
                email: emailCtrl.text.trim(),
                nome: nomeCtrl.text.trim(),
                dataCadastro: DateTime.now(),
                ativo: true,
                isSuporte: false,
              ));
              Navigator.pop(d);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}
