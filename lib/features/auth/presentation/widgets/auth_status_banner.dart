import 'package:flutter/material.dart';

/// Shared inline status banner for authentication errors, info, or config notices.
class AuthStatusBanner extends StatelessWidget {
  const AuthStatusBanner({
    super.key,
    required this.message,
    this.isError = false,
    this.isWarning = false,
  });

  final String message;
  final bool isError;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color bgColor = isError
        ? colorScheme.errorContainer
        : isWarning
            ? colorScheme.tertiaryContainer
            : colorScheme.primaryContainer;
    final Color fgColor = isError
        ? colorScheme.onErrorContainer
        : isWarning
            ? colorScheme.onTertiaryContainer
            : colorScheme.onPrimaryContainer;
    final IconData icon = isError
        ? Icons.error_outline_rounded
        : isWarning
            ? Icons.info_outline_rounded
            : Icons.check_circle_outline_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: fgColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: fgColor,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
