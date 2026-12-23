import 'package:flutter/material.dart';

/// Shared brand emblem representing KRISHIVEDA's agricultural intelligence core.
class AppBrandMark extends StatelessWidget {
  const AppBrandMark({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Icon(
        Icons.eco_rounded,
        size: size * 0.54,
        color: colorScheme.onPrimaryContainer,
        semanticLabel: 'KRISHIVEDA emblem',
      ),
    );
  }
}
