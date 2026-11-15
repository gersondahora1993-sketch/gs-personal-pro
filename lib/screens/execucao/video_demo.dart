import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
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
  VideoPlayerController? _ctrl;
  bool _carregandoVideo = false;
  WebViewController? _webCtrl;
  String? _webUrl;

  /// WebView (YouTube embutido) só existe em Android/iOS/macOS. No Windows/Linux
  /// não há suporte, então mantemos o fallback de abrir no navegador.
  bool get _suportaWebView =>
      !kIsWeb &&
      defaultTargetPlatform != TargetPlatform.windows &&
      defaultTargetPlatform != TargetPlatform.linux;

  @override
  void initState() {
    super.initState();
    _configurarWeb();
  }

  @override
  void dispose() { _ctrl?.dispose(); super.dispose(); }

  void _configurarWeb() {
    if (!_suportaWebView) return;
    final ex = MockDB.exercicioById(widget.exercicioId);
    final video = ex.videoEfetivo;
    final ytId = extrairYoutubeId(video);
    String url;
    if (ytId != null) {
      url = 'https://www.youtube.com/embed/$ytId?autoplay=1&playsinline=1&rel=0';
    } else if (video.isNotEmpty && !video.contains('youtube')) {
      url = video;
    } else {
      url = 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(ex.nome)}';
    }
    if (url != _webUrl) {
      _webUrl = url;
      _webCtrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(Uri.parse(url));
    }
  }

  Future<void> _abrirExterno(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível abrir o vídeo')));
    }
  }

  Future<void> _rodarLocal(String path) async {
    if (!path.startsWith('http')) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Use um link (YouTube ou mp4 http). Arquivo local não é suportado no navegador.')));
      return;
    }
    setState(() => _carregandoVideo = true);
    try {
      _ctrl?.dispose();
      final c = VideoPlayerController.networkUrl(Uri.parse(path));
      await c.initialize();
      _ctrl = c;
      await c.play();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao carregar vídeo: $e')));
    } finally {
      if (mounted) setState(() => _carregandoVideo = false);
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
          if (mounted) { Navigator.pop(c); setState(() => _configurarWeb()); }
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
    final mostrarWeb = _suportaWebView && (ytId != null || (video.isEmpty));

    return Scaffold(
      appBar: AppBar(title: Text(ex.nome), actions: [
        if (isPersonal) IconButton(icon: const Icon(Icons.link), tooltip: 'Vincular outro vídeo', onPressed: _editarLink),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Player embutido (WebView) ou thumbnail
          if (mostrarWeb && _webCtrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: video.isEmpty ? 420 : 220,
                child: WebViewWidget(controller: _webCtrl!),
              ),
            )
          else if (ytId != null)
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
          else if (_ctrl != null && _ctrl!.value.isInitialized)
            ClipRRect(borderRadius: BorderRadius.circular(16), child: AspectRatio(aspectRatio: _ctrl!.value.aspectRatio, child: VideoPlayer(_ctrl!)))
          else
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(ex.imagemUrl, height: 200, width: double.infinity, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(height: 200, color: Colors.grey.shade200, child: const Icon(Icons.fitness_center, size: 64)))),
          const SizedBox(height: 12),
          Text(ex.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${ex.grupo} • Demonstração com pessoa real', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Text(ex.descricao),
          const SizedBox(height: 16),
          // Ações (só quando não está embutido no WebView)
          if (!mostrarWeb) ...[
            if (ytId != null)
              FilledButton.icon(onPressed: () => _abrirExterno(video), icon: const Icon(Icons.play_circle), label: const Text('Assistir demonstração'))
            else if (video.isEmpty)
              FilledButton.icon(
                onPressed: () => _abrirExterno('https://www.youtube.com/results?search_query=${Uri.encodeComponent(ex.nome)}'),
                icon: const Icon(Icons.search),
                label: const Text('Buscar demonstração no YouTube'),
              )
            else ...[
              if (_carregandoVideo) const Center(child: CircularProgressIndicator()),
              if (_ctrl != null && _ctrl!.value.isInitialized)
                Row(children: [
                  FilledButton.icon(onPressed: () => setState(() => _ctrl!.value.isPlaying ? _ctrl!.pause() : _ctrl!.play()), icon: Icon(_ctrl!.value.isPlaying ? Icons.pause : Icons.play_arrow), label: Text(_ctrl!.value.isPlaying ? 'Pausar' : 'Reproduzir')),
                ])
              else
                FilledButton.icon(onPressed: () => _rodarLocal(video), icon: const Icon(Icons.play_arrow), label: const Text('Reproduzir vídeo')),
            ],
          ] else if (video.isEmpty) ...[
            Text('Resultados do YouTube para "${ex.nome}" — assista aqui mesmo.', style: const TextStyle(color: Colors.grey, fontSize: 12)),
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
