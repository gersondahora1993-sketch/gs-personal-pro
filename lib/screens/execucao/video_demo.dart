import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'video_webview_stub.dart' if (dart.library.io) 'video_webview_io.dart';
import '../../data/mock_db.dart';
import '../../data/store.dart';
import '../../state/app_state.dart';

String? extrairYoutubeId(String url) {
  final m = RegExp(r'(?:v=|youtu\.be/|embed/|shorts/)([A-Za-z0-9_-]{6,})').firstMatch(url);
  return m?.group(1);
}

class VideoDemoScreen extends ConsumerStatefulWidget {
  final String exercicioId;
  const VideoDemoScreen({super.key, required this.exercicioId});
  @override
  ConsumerState<VideoDemoScreen> createState() => _VideoDemoScreenState();
}

class _VideoDemoScreenState extends ConsumerState<VideoDemoScreen> {
  Object? _webCtrl;
  String _origin = 'https://gs-personal-pro.web.app';
  String? _viewType;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _configurar();
  }

  @override
  void dispose() {
    if (!kIsWeb) { clearWebViewCache(_webCtrl); }
    super.dispose();
  }

  void _configurar() {
    _errorMsg = null;
    try {
      final ex = MockDB.exercicioById(widget.exercicioId);
      final video = ex.videoEfetivo;
      final ytId = extrairYoutubeId(video);
      String url = '';
      if (ytId != null) {
        final origin = kIsWeb ? Uri.base.origin : 'https://gs-personal-pro.web.app';
        url = 'https://www.youtube.com/embed/$ytId?autoplay=0&playsinline=1&rel=0&modestbranding=1&fs=0&iv_load_policy=3&origin=$origin';
      } else if (video.isNotEmpty && !video.contains('youtube')) {
        url = video;
      } else {
        _webCtrl = createMobileWebViewController(
          initialUrl: url,
          origin: _origin,
          exerciseName: ex.nome,
          extractYoutubeId: extrairYoutubeId,
          onPageFinished: () {
            if (mounted) setState(() {});
          },
        );
      }
    } catch (e) {
      _errorMsg = 'Não foi possível carregar o vídeo: $e';
    }
    if (mounted) setState(() {});
  }

  void _editarLink() {
    final ex = MockDB.exercicioById(widget.exercicioId);
    final tec = TextEditingController(text: ex.videoLinkPersonalizado);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Vincular vídeo do exercício'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: tec,
            decoration: const InputDecoration(labelText: 'Link YouTube ou mp4', hintText: 'https://...'),
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          const Text(
            'Dica: grave você ou seu aluno executando e cole o link. O vídeo padrão volta se deixar vazio.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              await Store.saveVideoLink(ex.id, tec.text.trim());
              if (!mounted) return;
              Navigator.pop(c);
              _configurar();
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = MockDB.exercicioById(widget.exercicioId);
    final isPersonal = ref.watch(sessaoProvider).perfil == Perfil.personal;

    return Scaffold(
      appBar: AppBar(
        title: Text(ex.nome),
        actions: [
          if (isPersonal)
            IconButton(icon: const Icon(Icons.link), tooltip: 'Vincular outro vídeo', onPressed: _editarLink),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: _errorMsg != null
                  ? Container(
                      color: Colors.grey.shade200,
                      padding: const EdgeInsets.all(16),
                      child: Center(child: Text(_errorMsg!, textAlign: TextAlign.center)),
                    )
                  : (kIsWeb && _viewType != null
                      ? HtmlElementView(viewType: _viewType as String)
                      : (_webCtrl != null
                          ? buildMobileWebView(_webCtrl)
                          : Container(
                              color: Colors.grey.shade200,
                              child: const Center(child: CircularProgressIndicator()),
                            ))),
            ),
          ),
          const SizedBox(height: 12),
          Text(ex.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${ex.grupo} • Demonstração com pessoa real', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Text(ex.descricao),
          const SizedBox(height: 16),
          const Text('Vídeo embutido — assista aqui mesmo, sem sair do app.', style: TextStyle(color: Colors.grey, fontSize: 12)),
          if (isPersonal) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _editarLink, icon: const Icon(Icons.link), label: const Text('Trocar vídeo (link próprio)')),
          ],
        ]),
      ),
    );
  }
}
