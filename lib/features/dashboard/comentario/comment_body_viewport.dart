import 'package:flutter/material.dart';

/// Allows the editor and attachments to remain reachable in short windows.
class CommentBodyViewport extends StatelessWidget {
  const CommentBodyViewport(
      {super.key, required this.child, this.minimumHeight = 520});
  final Widget child;
  final double minimumHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
        if (size.maxHeight >= minimumHeight) return child;
        return SingleChildScrollView(
          child: SizedBox(
              height: minimumHeight, width: size.maxWidth, child: child),
        );
      });
}
