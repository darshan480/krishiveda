import 'dart:io';

import 'package:flutter/material.dart';

/// Displays a locally stored profile photograph or falls back to user initials.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.fullName,
    this.photoPath,
    this.radius = 40,
    this.onTapEdit,
  });

  final String fullName;
  final String? photoPath;
  final double radius;
  final VoidCallback? onTapEdit;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final File? file = (photoPath != null && photoPath!.isNotEmpty)
        ? File(photoPath!)
        : null;
    final bool hasFile = file != null && file.existsSync();

    final String initial = fullName.trim().isNotEmpty
        ? fullName.trim().substring(0, 1).toUpperCase()
        : 'K';

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        CircleAvatar(
          radius: radius,
          backgroundColor: colorScheme.primaryContainer,
          backgroundImage: hasFile ? FileImage(file) : null,
          child: hasFile
              ? null
              : Text(
                  initial,
                  style: TextStyle(
                    fontSize: radius * 0.72,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
        ),
        if (onTapEdit != null)
          Positioned(
            right: -2,
            bottom: -2,
            child: Material(
              color: colorScheme.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTapEdit,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    size: 16,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
