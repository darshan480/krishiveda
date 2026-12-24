import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import 'krishi_robot_avatar.dart';

/// Living hovering KRISHI AI robot positioned at bottom-right above the bottom
/// navigation bar with a transparent surrounding area and animated ground shadow.
class FloatingKrishiAiButton extends StatefulWidget {
  const FloatingKrishiAiButton({
    super.key,
    required this.onPressed,
    this.isOffline = false,
  });

  final VoidCallback onPressed;
  final bool isOffline;

  @override
  State<FloatingKrishiAiButton> createState() => _FloatingKrishiAiButtonState();
}

class _FloatingKrishiAiButtonState extends State<FloatingKrishiAiButton> {
  Timer? _sleepTimer;
  bool _isSleeping = false;
  bool _isGreeting = false;

  @override
  void initState() {
    super.initState();
    _armSleepTimer();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    super.dispose();
  }

  void _armSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = Timer(const Duration(seconds: 25), () {
      if (!mounted) return;
      setState(() => _isSleeping = true);
    });
  }

  void _handleTap() {
    setState(() {
      _isSleeping = false;
      _isGreeting = true;
    });
    _armSleepTimer();
    widget.onPressed();
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() => _isGreeting = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double robotSize = (screenWidth * 0.19).clamp(72.0, 84.0);

    final KrishiRobotState state = _isGreeting
        ? KrishiRobotState.greeting
        : (_isSleeping
            ? KrishiRobotState.sleeping
            : (widget.isOffline
                ? KrishiRobotState.offline
                : KrishiRobotState.idle));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _handleTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        splashColor: AppColors.primaryGreen.withValues(alpha: 0.12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                _isSleeping ? 'Tap to wake' : 'Ask KRISHI AI',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.darkPrimaryText
                      : AppColors.primaryText,
                ),
              ),
            ),
            const SizedBox(width: 4),
            KrishiRobotAvatar(
              size: robotSize,
              state: state,
              showGroundShadow: true,
            ),
          ],
        ),
      ),
    );
  }
}
