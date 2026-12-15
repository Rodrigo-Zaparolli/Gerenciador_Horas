import 'package:flutter/material.dart';

class TrackingTableViewport extends StatelessWidget {
  const TrackingTableViewport({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
              constraints: BoxConstraints(
                  minWidth:
                      constraints.hasBoundedWidth ? constraints.maxWidth : 0),
              child: child)));
}

class TrackingTableHeader extends StatelessWidget {
  const TrackingTableHeader(this.label, {super.key, this.width = 126});
  final String label;
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      child: Text(label,
          maxLines: 2,
          softWrap: true,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold)));
}
