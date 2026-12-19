import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../data/mock_db.dart';
import '../../data/store.dart';
import '../../state/app_state.dart';

String? extrairYoutubeId(String url) {
  final m = RegExp(r'(?:v=|youtu\.be/|embed/|shorts/)([A-Za-z0-9_-]{6,})').firstMatch(url);
  return m?.group(1);
}

/// Tela do vídeo demonstrativo. Reproduz o vídeo DENTRO do app (sem abrir o YouTube).
class VideoDemoScreen extends ConsumerStatefulWidget {
  final String exercicioId;
  const VideoDemoScreen({super.key, required this.exercicioId});
  @override
  ConsumerState<VideoDemoScreen> createState() => _VideoDemoScreenState();
}

class _VideoDemoScreenState extends ConsumerState<VideoDemoScreen> {
  YoutubePlayerController? _ctrl;

  @override
  void initState() {
    super.initState();
    _configurar();
  }

  @override
  void dispose() {
    _ctrl?.close();
    super.dispose();
  }

  void _configurar() {
    final ex = MockDB.exercicioById(widget.exercicioId);
    final video = ex.videoEfetivo;
    final ytId = extrairYoutubeId(video);
    _ctrl?.close();
    _ctrl = null;

    if (ytId != null) {
      _ctrl = YoutubePlayerController.fromVideoId(
        videoId: ytId,
        autoPlay: false,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
          mute: false,
        ),
      );
    }
    setState(() {});
  }

  Future<void> _abrirExterno(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível abrir o vídeo')));
    }
  }

  void _editarLink() {
    final ex = MockDB.exercicioById(widget.exercicioId);
    final tec = TextEditingController(text: ex.videoLinkPersonalizado);
    showDialog(context: context, builder: (c) => AlertDialog(
      title: const Text('Vincular vídeo do exercício'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: tec, decoration: const InputDecoration(labelText: 'Link YouTube ou mp4', hintText: 'https://...'), maxLines: 2),
        const SizedBox(height: 8),
        const Text('Dica: grave você ou seu aluno executando e cole o link. O vídeo padrão volta se deixar vazio.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(onPressed: () async {
          await Store.saveVideoLink(ex.id, tec.text.trim());
          if (mounted) { Navigator.pop(c); _configurar(); }
        }, child: const Text('Salvar')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ex = MockDB.exercicioById(widget.exercicioId);
    final video = ex.videoEfetivo;
    final ytId = extrairYoutubeId(video);
    final isPersonal = ref.watch(sessaoProvider).perfil == Perfil.personal;

    return Scaffold(
      appBar: AppBar(title: Text(ex.nome), actions: [
        if (isPersonal) IconButton(icon: const Icon(Icons.link), tooltip: 'Vincular outro vídeo', onPressed: _editarLink),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Player embutido (YouTube via iframe) — funciona em todas as plataformas
          if (_ctrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: YoutubePlayer(
                controller: _ctrl!,
                aspectRatio: 16 / 9,
              ),
            )
          else if (ytId != null)
            // Fallback: thumbnail com botão para abrir externo
            GestureDetector(
              onTap: () => _abrirExterno(video),
              child: Stack(alignment: Alignment.center, children: [
                ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(
                  'https://i.ytimg.com/vi/$ytId/hqdefault.jpg', height: 200, width: double.infinity, fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Container(height: 200, width: double.infinity, color: Colors.grey.shade200, child: const Icon(Icons.fitness_center, size: 64)),
                )),
                Container(padding: const EdgeInsets.all(14), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.play_arrow, color: Colors.white, size: 36)),
              ]),
            )
          else
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(ex.imagemUrl, height: 200, width: double.infinity, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(height: 200, color: Colors.grey.shade200, child: const Icon(Icons.fitness_center, size: 64)))),

          const SizedBox(height: 12),
          Text(ex.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${ex.grupo} • Demonstração com pessoa real', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Text(ex.descricao),
          const SizedBox(height: 16),

          // Ações quando não há player embutido
          if (_ctrl == null) ...[
            if (ytId != null)
              FilledButton.icon(onPressed: () => _abrirExterno(video), icon: const Icon(Icons.play_circle), label: const Text('Assistir demonstração'))
            else if (video.isEmpty)
              FilledButton.icon(
                onPressed: () => _abrirExterno('https://www.youtube.com/results?search_query=${Uri.encodeComponent(ex.nome)}'),
                icon: const Icon(Icons.search),
                label: const Text('Buscar demonstração no YouTube'),
              )
            else
              FilledButton.icon(onPressed: () => _abrirExterno(video), icon: const Icon(Icons.play_arrow), label: const Text('Reproduzir vídeo')),
          ] else ...[
            Text('Vídeo embutido — assista aqui mesmo, sem sair do app.', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],

          if (isPersonal) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _editarLink, icon: const Icon(Icons.link), label: const Text('Trocar vídeo (link próprio)')),
          ],
        ]),
      ),
    );
  }
}
