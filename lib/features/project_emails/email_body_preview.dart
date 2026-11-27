import 'activity_report_header.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pasteboard/pasteboard.dart';
import '../../core/platform/image_paste.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'email_document.dart';
import 'sharepoint_email_links.dart';

class EmailBodyPreview extends StatelessWidget {
  final String body;
  final Uint8List? productsImage;
  final Map<String, String> linkLabels;
  final TextEditingController? controller;
  final VoidCallback? onChanged;
  final ValueChanged<Uint8List>? onImagePasted;
  final bool enabled;
  final bool reviewPlugin;
  const EmailBodyPreview(
      {super.key,
      required this.body,
      this.productsImage,
      this.linkLabels = const {},
      this.controller,
      this.onChanged,
      this.onImagePasted,
      this.reviewPlugin = false,
      this.enabled = true});

  @override
  Widget build(BuildContext context) {
    if (controller != null) {
      return _InlineEmailEditor(
          controller: controller!,
          productsImage: productsImage,
          enabled: enabled,
          reviewPlugin: reviewPlugin,
          onChanged: onChanged,
          onImagePasted: onImagePasted);
    }
    final parts = (productsImage == null
            ? body.replaceAll(
                productsImageMarker, '[PREENCHER: Produtos adquiridos]')
            : emailBodyWithProductsImage(body))
        .split(productsImageMarker);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < parts.length; i++) ...[
        if (parts[i].isNotEmpty)
          EmailPendingText(emailLinkDisplayText(parts[i], linkLabels)),
        if (i < parts.length - 1 && productsImage != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Image.memory(productsImage!,
                key: i == 0
                    ? const ValueKey('email-products-image-preview')
                    : null,
                height: 220,
                fit: BoxFit.contain,
                alignment: Alignment.centerLeft),
          ),
      ],
    ]);
  }
}

class _InlineEmailEditor extends StatefulWidget {
  const _InlineEmailEditor(
      {required this.controller,
      required this.enabled,
      this.reviewPlugin = false,
      this.productsImage,
      this.onChanged,
      this.onImagePasted});
  final TextEditingController controller;
  final Uint8List? productsImage;
  final bool enabled;
  final bool reviewPlugin;
  final VoidCallback? onChanged;
  final ValueChanged<Uint8List>? onImagePasted;
  @override
  State<_InlineEmailEditor> createState() => _InlineEmailEditorState();
}

class _InlineEmailEditorState extends State<_InlineEmailEditor> {
  final editors = <_PendingTextController>[];
  int count = 0;
  List<String> separators = [];
  bool writing = false;
  final _focus = FocusNode();
  late final void Function() _stopPaste;

  void _pasteImage(Uint8List bytes) {
    if (mounted && widget.enabled && widget.onImagePasted != null) {
      widget.onImagePasted!(bytes);
    }
  }

  Future<void> _pasteDesktop() async {
    try {
      final bytes = await Pasteboard.image;
      if (!mounted || !widget.enabled || !_focus.hasFocus) return;
      if (bytes != null)
        _pasteImage(bytes);
      else
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorStateOfType<EditableTextState>()
            ?.pasteText(SelectionChangedCause.keyboard);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
            content: Text(
                'Nao foi possivel colar o print. Use Selecionar imagem.')));
    }
  }

  @override
  void initState() {
    super.initState();
    _stopPaste = listenForImagePaste(
        accepts: () =>
            mounted &&
            widget.enabled &&
            widget.onImagePasted != null &&
            _focus.hasFocus,
        onImage: _pasteImage,
        onError: () {
          if (mounted)
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
                content: Text(
                    'Nao foi possivel colar o print. Use Selecionar imagem.')));
        });
    widget.controller.addListener(sync);
    sync();
  }

  void sync() {
    if (writing) return;
    final source = widget.productsImage == null
        ? widget.controller.text
        : emailBodyWithProductsImage(widget.controller.text);
    final pattern = RegExp([RegExp.escape(productsImageMarker),
      if (widget.reviewPlugin) RegExp.escape(activityReportTitle)].join('|'));
    separators = pattern.allMatches(source).map((match) => match.group(0)!).toList();
    final parts = source.split(pattern);
    while (editors.length < parts.length) {
      editors.add(_PendingTextController());
    }
    for (var i = 0; i < parts.length; i++) {
      editors[i].reviewPlugin = widget.reviewPlugin;
      if (editors[i].text != parts[i]) {
        final offset =
            editors[i].selection.baseOffset.clamp(0, parts[i].length);
        editors[i].value = TextEditingValue(
            text: parts[i], selection: TextSelection.collapsed(offset: offset));
      }
    }
    if (count != parts.length) setState(() => count = parts.length);
  }

  void changed() {
    writing = true;
    try {
      final result = StringBuffer();
      for (var i = 0; i < count; i++) {
        result.write(editors[i].text);
        if (i < separators.length) result.write(separators[i]);
      }
      widget.controller.text = result.toString();
    } finally {
      writing = false;
    }
    widget.onChanged?.call();
  }

  @override
  void didUpdateWidget(covariant _InlineEmailEditor old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(sync);
      widget.controller.addListener(sync);
    }
    sync();
  }

  @override
  void dispose() {
    _stopPaste();
    _focus.dispose();
    widget.controller.removeListener(sync);
    for (final controller in editors) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
      focusNode: _focus,
      onKeyEvent: (_, event) {
        if (widget.enabled &&
            event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.tab &&
            !HardwareKeyboard.instance.isShiftPressed) {
          final focused = FocusManager.instance.primaryFocus;
          final field =
              focused?.context?.findAncestorStateOfType<EditableTextState>();
          if (field != null) {
            field.userUpdateTextEditingValue(
                field.widget.controller.value.copyWith(
                    text: field.widget.controller.text.replaceRange(
                        field.widget.controller.selection.start,
                        field.widget.controller.selection.end,
                        '\t'),
                    selection: TextSelection.collapsed(
                        offset: field.widget.controller.selection.start + 1)),
                SelectionChangedCause.keyboard);
            changed();
            return KeyEventResult.handled;
          }
        }
        if (!kIsWeb &&
            widget.enabled &&
            widget.onImagePasted != null &&
            event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.keyV &&
            (HardwareKeyboard.instance.isControlPressed ||
                HardwareKeyboard.instance.isMetaPressed)) {
          unawaited(_pasteDesktop());
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.reviewPlugin)
            const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                    'Revise as datas e as atividades destacadas antes de gerar o e-mail.',
                    style: TextStyle(
                        color: Color(0xFFB77818),
                        fontWeight: FontWeight.w600))),
          for (var i = 0; i < count; i++) ...[
            TextField(
                key: ValueKey('email-inline-body-$i'),
                controller: editors[i],
                enabled: widget.enabled,
                minLines: 1,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                    labelText: i == 0 ? 'Mensagem — editável' : null,
                    hintText: 'Escreva diretamente no corpo do e-mail…',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8)),
                onChanged: (_) => changed()),
            if (i < separators.length && separators[i] == activityReportTitle)
              const ActivityReportHeader(key: ValueKey('email-activity-report-header')),
            if (i < count - 1 && separators[i] == productsImageMarker && widget.productsImage != null)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Image.memory(widget.productsImage!,
                      key: i == 0
                          ? const ValueKey('email-products-image-preview')
                          : null,
                      height: 220,
                      fit: BoxFit.contain,
                      alignment: Alignment.centerLeft)),
          ],
          Wrap(spacing: 8, children: [
            for (final url in RegExp(r'https?://[^\s<>]+')
                .allMatches(widget.controller.text)
                .map((match) => match.group(0)!)
                .toSet())
              TextButton.icon(
                  key: ValueKey('email-link-$url'),
                  onPressed: widget.enabled
                      ? () => launchUrl(Uri.parse(url),
                          mode: LaunchMode.externalApplication)
                      : null,
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(promobSupportLinkLabels[url] ?? url)),
          ]),
        ],
      ));
}

class _PendingTextController extends TextEditingController {
  bool reviewPlugin = false;
  @override
  TextSpan buildTextSpan(
      {required BuildContext context,
      TextStyle? style,
      required bool withComposing}) {
    if (withComposing &&
        value.composing.isValid &&
        !value.composing.isCollapsed) {
      return super.buildTextSpan(
          context: context, style: style, withComposing: withComposing);
    }
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final match in RegExp(
            reviewPlugin
                ? r'\[PREENCHER: [^\]]+\]|\b\d{2}/\d{2}/\d{4}\b|^- .+$'
                : r'\[PREENCHER: [^\]]+\]',
            multiLine: true)
        .allMatches(text)) {
      spans.add(TextSpan(text: text.substring(offset, match.start)));
      spans.add(TextSpan(
          text: match.group(0),
          style: const TextStyle(
              color: Color(0xFF823900),
              backgroundColor: Color(0xFFFFE4AA),
              fontWeight: FontWeight.bold)));
      offset = match.end;
    }
    spans.add(TextSpan(text: text.substring(offset)));
    return TextSpan(style: style, children: spans);
  }
}

class EmailPendingText extends StatelessWidget {
  const EmailPendingText(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final matches = RegExp(r'\[PREENCHER: [^\]]+\]').allMatches(text).toList();
    if (matches.isEmpty) return SelectableText(text);
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final match in matches) {
      spans.add(TextSpan(text: text.substring(offset, match.start)));
      spans.add(TextSpan(
          text: match.group(0),
          style: const TextStyle(
              color: Color(0xFF823900),
              backgroundColor: Color(0xFFFFE4AA),
              fontWeight: FontWeight.bold)));
      offset = match.end;
    }
    spans.add(TextSpan(text: text.substring(offset)));
    return SelectableText.rich(
        TextSpan(style: DefaultTextStyle.of(context).style, children: spans));
  }
}
