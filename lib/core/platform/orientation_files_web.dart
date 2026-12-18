import 'dart:js_interop';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

String _url(Uint8List bytes) => web.URL.createObjectURL(
    web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: 'application/pdf')));

class OrientationPdfView extends StatefulWidget {
  const OrientationPdfView({super.key, required this.bytes});
  final Uint8List bytes;
  @override
  State<OrientationPdfView> createState() => _OrientationPdfViewState();
}

class _OrientationPdfViewState extends State<OrientationPdfView> {
  late String url;
  @override
  void initState() {
    super.initState();
    url = _url(widget.bytes);
  }

  @override
  void didUpdateWidget(covariant OrientationPdfView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bytes != widget.bytes) {
      web.URL.revokeObjectURL(url);
      url = _url(widget.bytes);
    }
  }

  @override
  void dispose() {
    web.URL.revokeObjectURL(url);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
      key: ValueKey(url),
      tagName: 'iframe',
      onElementCreated: (element) {
        final frame = element as web.HTMLIFrameElement;
        frame.src = '$url#toolbar=1&navpanes=0';
        frame.title = 'Visualizador de PDF com paginação';
        frame.style
          ..width = '100%'
          ..height = '100%'
          ..border = '0';
      });
}

class OrientationDropZone extends StatelessWidget {
  const OrientationDropZone(
      {super.key,
      required this.onFile,
      required this.onError,
      required this.maxFileBytes});
  final int maxFileBytes;
  final Future<void> Function(String, String, Uint8List) onFile;
  final void Function(String) onError;
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
        height: 65,
        child: HtmlElementView.fromTagName(
            tagName: 'div',
            onElementCreated: (element) {
              final div = element as web.HTMLDivElement;
              div.textContent = 'Arraste imagens e PDFs aqui';
              div.style
                ..width = '100%'
                ..height = '100%'
                ..boxSizing = 'border-box'
                ..display = 'flex'
                ..alignItems = 'center'
                ..justifyContent = 'center'
                ..border = '1px dashed currentColor'
                ..borderRadius = '12px'
                ..fontFamily = 'sans-serif'
                ..color =
                    'rgb(${(color.r * 255).round()},${(color.g * 255).round()},${(color.b * 255).round()})';
              div.addEventListener(
                  'dragover',
                  ((web.Event e) {
                    e.preventDefault();
                  }).toJS);
              div.addEventListener(
                  'drop',
                  ((web.Event raw) {
                    raw.preventDefault();
                    final files = (raw as web.DragEvent).dataTransfer?.files;
                    if (files == null) return;
                    () async {
                      for (var i = 0; i < files.length; i++) {
                        final file = files.item(i)!;
                        if (file.size > maxFileBytes) {
                          onError(
                              '"${file.name}" passa de ${maxFileBytes ~/ (1024 * 1024)} MB. Reduza o arquivo e tente de novo.');
                          continue;
                        }
                        try {
                          final buffer = await file.arrayBuffer().toDart;
                          await onFile(file.name, file.type,
                              Uint8List.view(buffer.toDart));
                        } catch (_) {
                          onError('Não foi possível ler "${file.name}".');
                        }
                      }
                    }();
                  }).toJS);
            }));
  }
}

Future<void> openOrientationPdf(Uint8List bytes, String name,
    {bool download = false}) async {
  final url = _url(bytes);
  if (download) {
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    link.click();
  } else {
    web.window.open(url, '_blank', 'noopener');
  }
  Future.delayed(
      const Duration(minutes: 2), () => web.URL.revokeObjectURL(url));
}
