import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/photo_loader.dart';

ImageProvider provedorFoto(String path) {
  if (path.startsWith('http') || path.startsWith('blob:') || kIsWeb) {
    return NetworkImage(path);
  }
  return imagemDeArquivo(path);
}

/// Miniatura de foto de evolução (arquivo local, rede ou blob da web).
class FotoThumb extends StatelessWidget {
  final String path;
  final double width;
  final double height;
  final VoidCallback? onTap;
  const FotoThumb({super.key, required this.path, this.width = 90, this.height = 110, this.onTap});

  @override
  Widget build(BuildContext context) {
    final img = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image(
        image: provedorFoto(path),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          child: const Icon(Icons.broken_image, color: Colors.grey),
        ),
      ),
    );
    if (onTap == null) return img;
    return GestureDetector(onTap: onTap, child: img);
  }
}

void verFotoGrande(BuildContext context, String path) {
  showDialog(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: Stack(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image(
            image: provedorFoto(path),
            fit: BoxFit.contain,
            errorBuilder: (ctx, e, s) => Container(
              height: 300,
              color: Colors.grey.shade900,
              child: const Center(child: Icon(Icons.broken_image, color: Colors.white, size: 48)),
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            style: IconButton.styleFrom(backgroundColor: Colors.black54),
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(c),
          ),
        ),
      ]),
    ),
  );
}
