import 'dart:math' as math;

import 'package:flutter/material.dart';

/// All 12 operational animation states of the KRISHI AI companion robot.
enum KrishiRobotState {
  idle,
  greeting,
  listening,
  thinking,
  speaking,
  processingImage,
  executingAction,
  success,
  warning,
  error,
  sleeping,
  offline,
}

/// Independently animated mouth shapes for speech-driven lip synchronization.
enum KrishiMouthShape {
  closed,
  slightlyOpen,
  fullyOpen,
  roundedO,
  wide,
  smile,
}

/// Living animated agricultural robot companion painted with layered vector
/// [CustomPainter] (rounded 3D-shaded white head, dark digital face, expressive
/// blinking eyes, speech-driven mouth shapes, swaying leaf sprout, and hovering
/// shadow).
class KrishiRobotAvatar extends StatefulWidget {
  const KrishiRobotAvatar({
    super.key,
    this.size = 76,
    this.state = KrishiRobotState.idle,
    this.mouthShape,
    this.soundLevel = 0.0,
    this.showGroundShadow = false,
  });

  final double size;
  final KrishiRobotState state;
  final KrishiMouthShape? mouthShape;
  final double soundLevel;
  final bool showGroundShadow;

  @override
  State<KrishiRobotAvatar> createState() => _KrishiRobotAvatarState();
}

class _KrishiRobotAvatarState extends State<KrishiRobotAvatar>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _hoverController;
  late final AnimationController _blinkController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _hoverController.stop();
      _blinkController.stop();
    } else if (state == AppLifecycleState.resumed) {
      if (!_hoverController.isAnimating) _hoverController.repeat();
      if (!_blinkController.isAnimating) _blinkController.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hoverController.dispose();
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      label: 'KRISHI AI Robot (${widget.state.name})',
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _hoverController,
          _blinkController,
        ]),
        builder: (BuildContext context, _) {
          final double hoverT = reduceMotion ? 0.0 : _hoverController.value;
          final double blinkT = reduceMotion ? 0.0 : _blinkController.value;

          // 6–10 dp vertical hovering float (8 dp amplitude in idle/sleeping)
          final double amplitude = switch (widget.state) {
            KrishiRobotState.offline => 2.0,
            KrishiRobotState.speaking => 3.5,
            _ => 8.0,
          };
          final double floatY = reduceMotion
              ? 0.0
              : math.sin(hoverT * 2 * math.pi) * (amplitude * 0.5);

          // Subtle head tilt/nod on greeting, speaking, success
          final double tiltRad = reduceMotion
              ? 0.0
              : switch (widget.state) {
                  KrishiRobotState.greeting =>
                    math.sin(hoverT * 4 * math.pi) * 0.05,
                  KrishiRobotState.speaking =>
                    math.sin(hoverT * 2 * math.pi) * 0.03,
                  KrishiRobotState.success =>
                    math.sin(hoverT * 4 * math.pi) * 0.04,
                  _ => 0.0,
                };

          final double shadowScale = reduceMotion
              ? 1.0
              : (1.0 - (floatY / 24.0)).clamp(0.82, 1.08);

          return SizedBox(
            width: widget.size,
            height: widget.size + (widget.showGroundShadow ? 12 : 0),
            child: Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                if (widget.showGroundShadow)
                  Positioned(
                    bottom: 2,
                    child: Transform.scale(
                      scaleX: shadowScale,
                      scaleY: shadowScale,
                      child: Container(
                        width: widget.size * 0.56,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Transform.translate(
                  offset: Offset(0, floatY),
                  child: Transform.rotate(
                    angle: tiltRad,
                    child: CustomPaint(
                      size: Size.square(widget.size),
                      painter: _KrishiRobotPainter(
                        state: widget.state,
                        mouthShape: widget.mouthShape,
                        soundLevel: widget.soundLevel,
                        hoverPhase: hoverT,
                        blinkPhase: blinkT,
                        primaryGreen: colorScheme.primary,
                        accentGreen: const Color(0xFF4ADE80),
                        warningAmber: const Color(0xFFF59E0B),
                        errorRed: colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KrishiRobotPainter extends CustomPainter {
  _KrishiRobotPainter({
    required this.state,
    required this.mouthShape,
    required this.soundLevel,
    required this.hoverPhase,
    required this.blinkPhase,
    required this.primaryGreen,
    required this.accentGreen,
    required this.warningAmber,
    required this.errorRed,
  });

  final KrishiRobotState state;
  final KrishiMouthShape? mouthShape;
  final double soundLevel;
  final double hoverPhase;
  final double blinkPhase;
  final Color primaryGreen;
  final Color accentGreen;
  final Color warningAmber;
  final Color errorRed;

  bool get _isBlinking {
    // Varying-interval natural blink windows inside the 5.2s cycle
    return (blinkPhase > 0.14 && blinkPhase < 0.18) ||
        (blinkPhase > 0.62 && blinkPhase < 0.66) ||
        (blinkPhase > 0.69 && blinkPhase < 0.72);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h * 0.56);

    // Listening / speaking / processing ambient rings
    if (state == KrishiRobotState.listening ||
        state == KrishiRobotState.processingImage ||
        state == KrishiRobotState.executingAction) {
      final double levelBoost =
          state == KrishiRobotState.listening ? (soundLevel.clamp(0.0, 1.0) * 0.08) : 0.0;
      final double wave =
          0.44 + math.sin(hoverPhase * 2 * math.pi) * 0.04 + levelBoost;
      final Paint wavePaint = Paint()
        ..color = primaryGreen.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032;
      canvas.drawCircle(center, w * wave, wavePaint);
      canvas.drawCircle(
        center,
        w * (wave + 0.06),
        wavePaint..color = primaryGreen.withValues(alpha: 0.10),
      );
    }

    // Small green leaf sprout on top with gentle sway
    final double leafSway = math.sin(hoverPhase * 2 * math.pi) * w * 0.025;
    final Paint stemPaint = Paint()
      ..color = primaryGreen
      ..strokeWidth = w * 0.042
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final Path stem = Path()
      ..moveTo(w * 0.50, h * 0.26)
      ..quadraticBezierTo(w * 0.50, h * 0.15, w * 0.54 + leafSway, h * 0.10);
    canvas.drawPath(stem, stemPaint);

    canvas.save();
    canvas.translate(w * 0.60 + leafSway, h * 0.12);
    canvas.rotate(-0.35 + (leafSway / w));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: w * 0.21,
        height: h * 0.11,
      ),
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[accentGreen, primaryGreen],
        ).createShader(Rect.fromLTWH(-w * 0.1, -h * 0.05, w * 0.2, h * 0.1)),
    );
    canvas.restore();

    // Rounded side ear pods with soft shading
    final Paint earPaint = Paint()..color = const Color(0xFFDCEEE2);
    final Paint earAccent = Paint()..color = primaryGreen;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.44, w * 0.09, h * 0.24),
        Radius.circular(w * 0.05),
      ),
      earPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.50, w * 0.04, h * 0.12),
        Radius.circular(w * 0.03),
      ),
      earAccent,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.85, h * 0.44, w * 0.09, h * 0.24),
        Radius.circular(w * 0.05),
      ),
      earPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.88, h * 0.50, w * 0.04, h * 0.12),
        Radius.circular(w * 0.03),
      ),
      earAccent,
    );

    // Rounded white robot head with subtle 3D dimensional shading & border
    final RRect headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.25, w * 0.76, h * 0.62),
      Radius.circular(w * 0.25),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFFFFFFF), Color(0xFFE7F2EA)],
        ).createShader(headRect.outerRect),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..color = const Color(0xFFD0E2D6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022,
    );

    // Dark glossy digital face visor
    final RRect visorRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.20, h * 0.34, w * 0.60, h * 0.42),
      Radius.circular(w * 0.15),
    );
    canvas.drawRRect(
      visorRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF1F3829), Color(0xFF0E1B13)],
        ).createShader(visorRect.outerRect),
    );

    // Expressive eyes (with subtle glance & blink)
    final Color eyeColor = switch (state) {
      KrishiRobotState.warning => warningAmber,
      KrishiRobotState.error => errorRed,
      KrishiRobotState.offline => const Color(0xFF94A3B8),
      KrishiRobotState.sleeping => const Color(0xFF86EFAC),
      _ => const Color(0xFF6EE7B7),
    };

    final double glanceX = state == KrishiRobotState.thinking
        ? math.sin(hoverPhase * 2 * math.pi) * w * 0.03
        : (state == KrishiRobotState.idle
            ? math.sin(blinkPhase * 2 * math.pi) * w * 0.015
            : 0.0);
    final double glanceY =
        state == KrishiRobotState.thinking ? -h * 0.02 : 0.0;

    final Offset leftEye = Offset(w * 0.38 + glanceX, h * 0.50 + glanceY);
    final Offset rightEye = Offset(w * 0.62 + glanceX, h * 0.50 + glanceY);

    if (state == KrishiRobotState.sleeping || _isBlinking) {
      final Paint closedEye = Paint()
        ..color = eyeColor
        ..strokeWidth = w * 0.036
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: leftEye, width: w * 0.12, height: h * 0.07),
        0.15,
        2.84,
        false,
        closedEye,
      );
      canvas.drawArc(
        Rect.fromCenter(center: rightEye, width: w * 0.12, height: h * 0.07),
        0.15,
        2.84,
        false,
        closedEye,
      );
    } else if (state == KrishiRobotState.greeting ||
        state == KrishiRobotState.success) {
      final Paint happyEye = Paint()
        ..color = eyeColor
        ..strokeWidth = w * 0.042
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(center: leftEye, width: w * 0.12, height: h * 0.08),
        math.pi,
        math.pi,
        false,
        happyEye,
      );
      canvas.drawArc(
        Rect.fromCenter(center: rightEye, width: w * 0.12, height: h * 0.08),
        math.pi,
        math.pi,
        false,
        happyEye,
      );
    } else {
      final double eyeRadius =
          state == KrishiRobotState.listening ? w * 0.062 : w * 0.054;
      canvas.drawCircle(
        leftEye,
        eyeRadius * 1.4,
        Paint()..color = eyeColor.withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        rightEye,
        eyeRadius * 1.4,
        Paint()..color = eyeColor.withValues(alpha: 0.25),
      );
      canvas.drawCircle(leftEye, eyeRadius, Paint()..color = eyeColor);
      canvas.drawCircle(rightEye, eyeRadius, Paint()..color = eyeColor);
      // Tiny highlight dot
      canvas.drawCircle(
        leftEye.translate(-w * 0.015, -h * 0.015),
        w * 0.016,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        rightEye.translate(-w * 0.015, -h * 0.015),
        w * 0.016,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    // Animated Mouth (strictly speech-driven when speaking)
    final Offset mouthCenter = Offset(w * 0.50, h * 0.64);
    final Paint mouthStroke = Paint()
      ..color = eyeColor
      ..strokeWidth = w * 0.032
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final Paint mouthFill = Paint()..color = eyeColor;

    final KrishiMouthShape resolvedMouth = _resolveMouthShape();
    switch (resolvedMouth) {
      case KrishiMouthShape.smile:
        canvas.drawArc(
          Rect.fromCenter(center: mouthCenter, width: w * 0.20, height: h * 0.09),
          0.15,
          2.84,
          false,
          mouthStroke,
        );
      case KrishiMouthShape.closed:
        canvas.drawLine(
          mouthCenter.translate(-w * 0.07, 0),
          mouthCenter.translate(w * 0.07, 0),
          mouthStroke,
        );
      case KrishiMouthShape.slightlyOpen:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: mouthCenter,
              width: w * 0.14,
              height: h * 0.045,
            ),
            Radius.circular(w * 0.03),
          ),
          mouthFill,
        );
      case KrishiMouthShape.fullyOpen:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: mouthCenter,
              width: w * 0.17,
              height: h * 0.095,
            ),
            Radius.circular(w * 0.05),
          ),
          mouthFill,
        );
      case KrishiMouthShape.roundedO:
        canvas.drawOval(
          Rect.fromCenter(
            center: mouthCenter,
            width: w * 0.10,
            height: h * 0.085,
          ),
          mouthFill,
        );
      case KrishiMouthShape.wide:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: mouthCenter,
              width: w * 0.22,
              height: h * 0.055,
            ),
            Radius.circular(w * 0.03),
          ),
          mouthFill,
        );
    }

    // Small thinking processing dots above visor when thinking
    if (state == KrishiRobotState.thinking) {
      for (int i = 0; i < 3; i++) {
        final double active =
            ((hoverPhase * 3 - i).abs() < 0.5) ? 1.0 : 0.35;
        canvas.drawCircle(
          Offset(w * (0.43 + i * 0.07), h * 0.39),
          w * 0.018,
          Paint()..color = accentGreen.withValues(alpha: active),
        );
      }
    }
  }

  KrishiMouthShape _resolveMouthShape() {
    if (state == KrishiRobotState.speaking) {
      return mouthShape ?? KrishiMouthShape.slightlyOpen;
    }
    switch (state) {
      case KrishiRobotState.greeting:
      case KrishiRobotState.success:
        return KrishiMouthShape.smile;
      case KrishiRobotState.idle:
        // Occasional friendly smile during idle
        return blinkPhase > 0.78 ? KrishiMouthShape.smile : KrishiMouthShape.closed;
      case KrishiRobotState.error:
      case KrishiRobotState.warning:
      case KrishiRobotState.listening:
      case KrishiRobotState.thinking:
      case KrishiRobotState.sleeping:
      case KrishiRobotState.offline:
      case KrishiRobotState.processingImage:
      case KrishiRobotState.executingAction:
        return KrishiMouthShape.closed;
      case KrishiRobotState.speaking:
        return mouthShape ?? KrishiMouthShape.slightlyOpen;
    }
  }

  @override
  bool shouldRepaint(covariant _KrishiRobotPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.mouthShape != mouthShape ||
      oldDelegate.soundLevel != soundLevel ||
      oldDelegate.hoverPhase != hoverPhase ||
      oldDelegate.blinkPhase != blinkPhase;
}
