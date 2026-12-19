import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  WebViewController? _webCtrl;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _configurar();
  }

  @override
  void dispose() {
    _webCtrl?.clearCache();
    super.dispose();
  }

  void _configurar() {
    final ex = MockDB.exercicioById(widget.exercicioId);
    final video = ex.videoEfetivo;
    final ytId = extrairYoutubeId(video);
    String url;
    if (ytId != null) {
      url = 'https://www.youtube.com/embed/$ytId?autoplay=0&playsinline=1&rel=0&modestbranding=1&fs=0&iv_load_policy=3';
    } else if (video.isNotEmpty && !video.contains('youtube')) {
      url = video;
    } else {
      url = 'https://www.youtube.com/embed?listType=search&list=${Uri.encodeComponent(ex.nome)}';
    }

    _webCtrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (NavigationRequest request) {
          // Bloqueia qualquer tentativa de abrir fora do app
          // Mantém tudo dentro do WebView
          if (request.url.contains('youtube.com/watch') || request.url.contains('youtube.com/results')) {
            // Redireciona para embed dentro do app
            final newUrl = request.url.contains('watch')
                ? 'https://www.youtube.com/embed/${extrairYoutubeId(request.url) ?? ""}?autoplay=0&playsinline=1&rel=0&modestbranding=1&fs=0'
                : 'https://www.youtube.com/embed?listType=search&list=${Uri.encodeComponent(ex.nome)}';
            _webCtrl?.loadRequest(Uri.parse(newUrl));
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
        onPageFinished: (String url) {
          if (mounted) setState(() => _carregando = false);
        },
      ))
      ..loadRequest(Uri.parse(url));
    setState(() {});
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
    final isPersonal = ref.watch(sessaoProvider).perfil == Perfil.personal;

    return Scaffold(
      appBar: AppBar(title: Text(ex.nome), actions: [
        if (isPersonal) IconButton(icon: const Icon(Icons.link), tooltip: 'Vincular outro vídeo', onPressed: _editarLink),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Player embutido via WebView — funciona em Android, iOS, Web, Windows, macOS, Linux
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              child: Stack(
                children: [
                  WebViewWidget(controller: _webCtrl!),
                  if (_carregando)
                    Container(
                      color: Colors.grey.shade200,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(ex.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${ex.grupo} • Demonstração com pessoa real', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Text(ex.descricao),
          const SizedBox(height: 16),
          Text('Vídeo embutido — assista aqui mesmo, sem sair do app.', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          if (isPersonal) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _editarLink, icon: const Icon(Icons.link), label: const Text('Trocar vídeo (link próprio)')),
          ],
        ]),
      ),
    );
  }
}
