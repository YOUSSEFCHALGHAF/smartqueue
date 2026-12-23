import 'package:flutter/material.dart';

class Carte extends StatelessWidget {
  const Carte({
    super.key,
    required this.child,
    this.onTap,
    this.bordure,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? bordure;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final forme = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: bordure == null ? BorderSide.none : BorderSide(color: bordure!, width: 2),
    );
    return Material(
      color: Colors.white,
      shape: forme,
      child: InkWell(
        customBorder: forme,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}