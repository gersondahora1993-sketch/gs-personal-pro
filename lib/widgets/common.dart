import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/photo_loader.dart';
import '../core/utils.dart';

class AvatarAluno extends StatelessWidget {
  final String nome;
  final String? fotoUrl;
  final double radius;
  const AvatarAluno({super.key, required this.nome, this.fotoUrl, this.radius = 22});
  bool get _isLocal => !kIsWeb && fotoUrl != null && fotoUrl!.isNotEmpty && (fotoUrl!.startsWith('/') || fotoUrl!.startsWith('file:') || RegExp(r'^[A-Za-z]:\\').hasMatch(fotoUrl!));
  @override
  Widget build(BuildContext context) {
    if (_isLocal) {
      return CircleAvatar(radius: radius, backgroundImage: imagemDeArquivo(fotoUrl!), onBackgroundImageError: (_, __) {});
    }
    if (fotoUrl != null && fotoUrl!.isNotEmpty) {
      return CircleAvatar(radius: radius, backgroundImage: NetworkImage(fotoUrl!), onBackgroundImageError: (_, __) {});
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: Text(iniciais(nome), style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimaryContainer)),
    );
  }
}

class StatCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icone;
  final Color cor;
  final String? subtitulo;
  final VoidCallback? onTap;
  const StatCard({super.key, required this.titulo, required this.valor, required this.icone, required this.cor, this.subtitulo, this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: cor.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icone, color: cor, size: 22)),
            const SizedBox(height: 10),
            Text(valor, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(titulo, style: const TextStyle(fontSize: 13, color: Colors.grey)),
            if (subtitulo != null) Text(subtitulo!, style: TextStyle(fontSize: 11, color: cor, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String titulo;
  final String? acao;
  final VoidCallback? onAcao;
  const SectionTitle({super.key, required this.titulo, this.acao, this.onAcao});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      if (acao != null) TextButton(onPressed: onAcao, child: Text(acao!)),
    ]);
  }
}

class EmptyState extends StatelessWidget {
  final IconData icone;
  final String texto;
  const EmptyState({super.key, required this.icone, required this.texto});
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(24), child: Column(children: [
      Icon(icone, size: 48, color: Colors.grey.shade400),
      const SizedBox(height: 8),
      Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
    ]));
  }
}
