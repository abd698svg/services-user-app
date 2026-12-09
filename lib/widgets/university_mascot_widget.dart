import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A self-contained, animated vector mascot widget built with pure Dart Canvas.
class UniversityMascotWidget extends StatefulWidget {
  const UniversityMascotWidget({
    super.key,
    this.primaryColor = const Color(0xFFFFFFFF),
    this.secondaryColor = const Color(0xFFFF7A1A),
    this.outlineColor = const Color(0xFF2B343B),
    this.isThinking = false,
    this.size = 280.0,
    this.onTap,
  });

  /// Owl feather plumage color (crisp white by default).
  final Color primaryColor;

  /// Hoodie and beak accent color (vibrant orange by default).
  final Color secondaryColor;

  /// Smooth cartoon ink outline and glasses frame color.
  final Color outlineColor;

  /// When true, tilts the head, shifts pupils upward, and pulses thought bubbles.
  final bool isThinking;

  /// Square bounding dimension; scales cleanly to any size without clipping.
  final double size;

  /// Optional callback invoked when the user taps the mascot.
  final VoidCallback? onTap;

  @override
  State<UniversityMascotWidget> createState() => UniversityMascotWidgetState();
}

class UniversityMascotWidgetState extends State<UniversityMascotWidget>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _blinkController;
  late final AnimationController _waveController;
  late final AnimationController _celebrateController;
  late final AnimationController _thinkingController;

  late final Animation<double> _waveProgress;
  late final Animation<double> _thinkingProgress;

  Timer? _blinkTimer;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();

    // 1. Continuous gentle breathing/bobbing loop (2.6s cycle)
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    // 2. Natural periodic eye blink (180ms snap close & open)
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scheduleNextBlink();

    // 3. Lively arm-waving gesture (1.25s snappy multi-wag)
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _waveProgress = CurvedAnimation(
      parent: _waveController,
      curve: Curves.easeInOutCubic,
    );

    // 4. Joyful squash-and-stretch celebration jump
    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    // 5. Smooth transition into/out of Thinking state
    _thinkingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: widget.isThinking ? 1.0 : 0.0,
    );
    _thinkingProgress = CurvedAnimation(
      parent: _thinkingController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant UniversityMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isThinking != oldWidget.isThinking) {
      if (widget.isThinking) {
        _thinkingController.forward();
      } else {
        _thinkingController.reverse();
      }
    }
  }

  void _scheduleNextBlink() {
    final int delayMs = 3000 + math.Random().nextInt(1000);
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (_isDisposed || !mounted) return;
      if (_celebrateController.isAnimating || _waveController.isAnimating) {
        _scheduleNextBlink();
        return;
      }
      await _blinkController.forward();
      if (_isDisposed || !mounted) return;
      await _blinkController.reverse();
      if (_isDisposed || !mounted) return;
      _scheduleNextBlink();
    });
  }

  /// Triggers a lively, multi-wag arm-waving animation.
  Future<void> wave() async {
    if (_waveController.isAnimating) return;
    await _waveController.forward(from: 0.0);
    _waveController.reset();
  }

  /// Triggers a joyful squash-and-stretch jump with a happy expression.
  Future<void> celebrate() async {
    if (_celebrateController.isAnimating) return;
    await _celebrateController.forward(from: 0.0);
    _celebrateController.reset();
  }

  void _handleTap() {
    wave();
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _blinkTimer?.cancel();
    _idleController.dispose();
    _blinkController.dispose();
    _waveController.dispose();
    _celebrateController.dispose();
    _thinkingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _idleController,
            _blinkController,
            _waveController,
            _celebrateController,
            _thinkingController,
          ]),
          builder: (context, _) {
            return CustomPaint(
              isComplex: true,
              willChange: true,
              size: Size.square(widget.size),
              painter: _OwlMascotPainter(
                primaryColor: widget.primaryColor,
                secondaryColor: widget.secondaryColor,
                outlineColor: widget.outlineColor,
                idleT: _idleController.value,
                blinkT: _blinkController.value,
                waveT: _waveProgress.value,
                celebrateT: _celebrateController.value,
                thinkingT: _thinkingProgress.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OwlMascotPainter extends CustomPainter {
  _OwlMascotPainter({
    required this.primaryColor,
    required this.secondaryColor,
    required this.outlineColor,
    required this.idleT,
    required this.blinkT,
    required this.waveT,
    required this.celebrateT,
    required this.thinkingT,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final Color outlineColor;
  final double idleT;
  final double blinkT;
  final double waveT;
  final double celebrateT;
  final double thinkingT;

  Color get _hoodieShadow => Color.lerp(secondaryColor, Colors.black, 0.16)!;
  Color get _hoodieHighlight => Color.lerp(secondaryColor, Colors.white, 0.24)!;
  Color get _plumageShadow => Color.lerp(primaryColor, const Color(0xFFD5DCE2), 0.65)!;
  Color get _talonColor => const Color(0xFFB39B88);
  Color get _browColor => const Color(0xFFA88F7B);

  @override
  void paint(Canvas canvas, Size size) {
    final double minDim = math.min(size.width, size.height);
    final double scale = minDim / 1000.0;
    final double dx = (size.width - minDim) / 2.0;
    final double dy = (size.height - minDim) / 2.0;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final double breathWave = math.sin(idleT * math.pi);

    // Lively wave kinematics: anticipation dip -> high lift -> 4 energetic wags -> settle
    double waveLiftEnvelope = 0.0;
    double waveWagAngle = 0.0;
    double waveBodyBounceY = 0.0;
    double waveHeadTilt = 0.0;
    final bool isWaving = waveT > 0.0 && waveT < 1.0;

    if (isWaving) {
      if (waveT < 0.14) {
        // Quick anticipation dip
        final double t = waveT / 0.14;
        final double dip = math.sin(t * math.pi);
        waveLiftEnvelope = -0.14 * dip;
        waveBodyBounceY = 7.0 * dip;
      } else {
        // Lift & sustain high wave, then smoothly lower in final 18%
        final double activeT = ((waveT - 0.14) / 0.86).clamp(0.0, 1.0);
        if (activeT < 0.80) {
          waveLiftEnvelope = math.sin((activeT / 0.80) * math.pi * 0.5).clamp(0.0, 1.0);
          // Smoothly ease into full lift
          waveLiftEnvelope = Curves.easeOutBack.transform(
            (activeT / 0.22).clamp(0.0, 1.0),
          );
        } else {
          final double exitT = (activeT - 0.80) / 0.20;
          waveLiftEnvelope = (1.0 - Curves.easeInCubic.transform(exitT)).clamp(0.0, 1.0);
        }

        // 4 snappy back-and-forth wags during the raised phase
        final double wagPhase = ((waveT - 0.18) / 0.66).clamp(0.0, 1.0);
        final double wagEnvelope = math.sin(wagPhase * math.pi);
        waveWagAngle = math.sin(wagPhase * math.pi * 8.0) * 0.36 * wagEnvelope;
        waveBodyBounceY = -10.0 * wagEnvelope * (0.5 + 0.5 * math.sin(wagPhase * math.pi * 8.0).abs());
        waveHeadTilt = 0.09 * wagEnvelope * math.sin(wagPhase * math.pi * 4.0);
      }
    }

    // Celebration jump arc + squash & stretch
    double jumpOffsetY = 0.0;
    double scaleX = 1.0;
    double scaleY = 1.0;
    final bool isCelebrating = celebrateT > 0.0 && celebrateT < 1.0;

    if (isCelebrating) {
      if (celebrateT < 0.18) {
        final double t = celebrateT / 0.18;
        final double s = math.sin(t * math.pi * 0.5);
        scaleX = 1.0 + 0.09 * s;
        scaleY = 1.0 - 0.10 * s;
      } else if (celebrateT < 0.72) {
        final double t = (celebrateT - 0.18) / 0.54;
        final double arc = math.sin(t * math.pi);
        jumpOffsetY = -88.0 * arc;
        scaleX = 1.0 - 0.06 * arc;
        scaleY = 1.0 + 0.08 * arc;
      } else {
        final double t = (celebrateT - 0.72) / 0.28;
        final double bounce = math.sin(t * math.pi);
        scaleX = 1.0 + 0.07 * bounce;
        scaleY = 1.0 - 0.08 * bounce;
      }
    }

    _drawGroundShadow(canvas, jumpOffsetY, scaleX);

    canvas.save();
    canvas.translate(500.0, 815.0 + jumpOffsetY);
    canvas.scale(scaleX, scaleY);
    canvas.translate(-500.0, -815.0);

    final double torsoBobY = -5.5 * breathWave + waveBodyBounceY;

    _drawFeetAndBelly(canvas, torsoBobY);
    _drawWavingArm(
      canvas,
      bobY: torsoBobY,
      liftEnvelope: waveLiftEnvelope,
      wagAngle: waveWagAngle,
      isCelebrating: isCelebrating,
    );
    _drawHoodieTorso(canvas, torsoBobY);
    _drawTabletAndHoldingArm(canvas, torsoBobY);
    _drawHead(
      canvas,
      bobY: torsoBobY,
      extraTilt: waveHeadTilt,
      isCelebrating: isCelebrating,
      isWavingHappy: isWaving && waveLiftEnvelope > 0.55,
    );

    if (thinkingT > 0.01) {
      _drawThoughtBubbles(canvas, torsoBobY);
    }

    canvas.restore();
    canvas.restore();
  }

  Paint _strokePaint(double width) => Paint()
    ..isAntiAlias = true
    ..color = outlineColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fillPaint(Color color) => Paint()
    ..isAntiAlias = true
    ..color = color
    ..style = PaintingStyle.fill;

  void _drawGroundShadow(Canvas canvas, double jumpOffsetY, double scaleX) {
    final double airborneFactor = (jumpOffsetY.abs() / 90.0).clamp(0.0, 1.0);
    final double shadowWidth = (390.0 * scaleX) * (1.0 - 0.28 * airborneFactor);
    final double shadowAlpha = 0.08 * (1.0 - 0.55 * airborneFactor);

    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(500.0, 815.0),
        width: shadowWidth,
        height: 36.0 * (1.0 - 0.25 * airborneFactor),
      ),
      _fillPaint(outlineColor.withValues(alpha: shadowAlpha)),
    );
  }

  void _drawFeetAndBelly(Canvas canvas, double bobY) {
    _drawSingleTalon(canvas, centerX: 420.0, topY: 758.0 + bobY * 0.25, mirror: false);
    _drawSingleTalon(canvas, centerX: 578.0, topY: 758.0 + bobY * 0.25, mirror: true);

    canvas.save();
    canvas.translate(0.0, bobY * 0.45);

    final Path bellyPath = Path()
      ..moveTo(366.0, 722.0)
      ..cubicTo(372.0, 762.0, 412.0, 774.0, 452.0, 768.0)
      ..quadraticBezierTo(500.0, 776.0, 548.0, 768.0)
      ..cubicTo(588.0, 774.0, 628.0, 762.0, 634.0, 722.0)
      ..close();

    canvas.drawPath(bellyPath, _fillPaint(primaryColor));

    final Path bellyShade = Path()
      ..moveTo(374.0, 742.0)
      ..quadraticBezierTo(500.0, 778.0, 626.0, 742.0)
      ..cubicTo(615.0, 765.0, 580.0, 772.0, 548.0, 768.0)
      ..quadraticBezierTo(500.0, 776.0, 452.0, 768.0)
      ..cubicTo(420.0, 772.0, 385.0, 765.0, 374.0, 742.0)
      ..close();
    canvas.drawPath(bellyShade, _fillPaint(_plumageShadow));
    canvas.drawPath(bellyPath, _strokePaint(8.5));

    canvas.restore();
  }

  void _drawSingleTalon(
    Canvas canvas, {
    required double centerX,
    required double topY,
    required bool mirror,
  }) {
    canvas.save();
    canvas.translate(centerX, topY);
    if (mirror) canvas.scale(-1.0, 1.0);

    final Path talon = Path()
      ..moveTo(-26.0, 0.0)
      ..cubicTo(-27.0, 8.0, -28.0, 14.0, -28.0, 18.0)
      ..cubicTo(-54.0, 18.0, -60.0, 44.0, -38.0, 48.0)
      ..cubicTo(-28.0, 50.0, -20.0, 44.0, -16.0, 40.0)
      ..cubicTo(-8.0, 50.0, 10.0, 50.0, 18.0, 41.0)
      ..cubicTo(26.0, 47.0, 48.0, 46.0, 48.0, 31.0)
      ..cubicTo(48.0, 18.0, 32.0, 15.0, 22.0, 16.0)
      ..cubicTo(22.0, 11.0, 22.0, 5.0, 22.0, 0.0)
      ..close();

    canvas.drawPath(talon, _fillPaint(_talonColor));
    canvas.drawPath(talon, _strokePaint(8.5));

    canvas.drawArc(
      const Rect.fromLTWH(-25.0, 22.0, 14.0, 18.0),
      0.3,
      2.1,
      false,
      _strokePaint(6.0),
    );
    canvas.drawArc(
      const Rect.fromLTWH(10.0, 22.0, 14.0, 18.0),
      0.7,
      2.1,
      false,
      _strokePaint(6.0),
    );

    canvas.restore();
  }

  void _drawWavingArm(
    Canvas canvas, {
    required double bobY,
    required double liftEnvelope,
    required double wagAngle,
    required bool isCelebrating,
  }) {
    double shoulderAngle = 0.0;
    double wristWag = 0.0;

    if (isCelebrating) {
      final double cheerEnvelope = math.sin(celebrateT * math.pi);
      shoulderAngle = 2.15 * cheerEnvelope;
      wristWag = math.sin(celebrateT * math.pi * 6.0) * 0.25 * cheerEnvelope;
    } else if (liftEnvelope != 0.0 || wagAngle != 0.0) {
      // Lift arm high (~2.25 rad clockwise in canvas space swings left arm upward)
      shoulderAngle = 2.25 * liftEnvelope + wagAngle * 0.65;
      wristWag = wagAngle * 0.85;
    }

    canvas.save();
    canvas.translate(332.0, 512.0 + bobY);
    canvas.rotate(shoulderAngle);
    canvas.translate(-332.0, -512.0);

    // 1. Smooth Wing-Hand (3-feathered wing tip with rounded curves)
    canvas.save();
    canvas.translate(316.0, 676.0);
    canvas.rotate(wristWag);
    canvas.translate(-316.0, -676.0);

    final Path wingHand = Path()
      ..moveTo(286.0, 672.0)
      ..cubicTo(277.0, 704.0, 290.0, 728.0, 305.0, 722.0)
      ..cubicTo(312.0, 719.0, 311.0, 704.0, 313.0, 704.0)
      ..cubicTo(315.0, 704.0, 313.0, 738.0, 330.0, 742.0)
      ..cubicTo(345.0, 745.0, 348.0, 726.0, 348.0, 708.0)
      ..cubicTo(348.0, 692.0, 348.0, 680.0, 348.0, 672.0)
      ..close();

    canvas.drawPath(wingHand, _fillPaint(primaryColor));
    canvas.drawPath(wingHand, _strokePaint(8.5));

    final Path featherLine = Path()
      ..moveTo(311.0, 682.0)
      ..cubicTo(309.0, 696.0, 309.0, 708.0, 310.0, 718.0);
    canvas.drawPath(featherLine, _strokePaint(7.0));
    canvas.restore();

    // 2. Smooth Orange Sleeve
    final Path sleeve = Path()
      ..moveTo(336.0, 488.0)
      ..cubicTo(276.0, 535.0, 256.0, 610.0, 276.0, 675.0)
      ..cubicTo(298.0, 682.0, 328.0, 683.0, 352.0, 678.0)
      ..cubicTo(344.0, 618.0, 352.0, 556.0, 368.0, 512.0)
      ..close();

    canvas.drawPath(sleeve, _fillPaint(secondaryColor));
    canvas.drawPath(sleeve, _strokePaint(8.5));

    // Ribbed Cuff Band
    final Path cuff = Path()
      ..moveTo(273.0, 654.0)
      ..cubicTo(298.0, 662.0, 326.0, 663.0, 350.0, 658.0)
      ..lineTo(352.0, 678.0)
      ..cubicTo(328.0, 683.0, 298.0, 682.0, 276.0, 675.0)
      ..close();
    canvas.drawPath(cuff, _fillPaint(_hoodieShadow));
    canvas.drawPath(cuff, _strokePaint(7.5));

    canvas.restore();
  }

  void _drawHoodieTorso(Canvas canvas, double bobY) {
    canvas.save();
    canvas.translate(0.0, bobY);

    // Smooth Hoodie Body Silhouette
    final Path body = Path()
      ..moveTo(335.0, 485.0)
      ..cubicTo(332.0, 565.0, 342.0, 655.0, 358.0, 718.0)
      ..cubicTo(428.0, 734.0, 572.0, 734.0, 642.0, 718.0)
      ..cubicTo(658.0, 655.0, 668.0, 565.0, 665.0, 485.0)
      ..close();

    canvas.drawPath(body, _fillPaint(secondaryColor));

    final Path sideShade = Path()
      ..moveTo(346.0, 510.0)
      ..cubicTo(344.0, 580.0, 350.0, 650.0, 364.0, 704.0)
      ..lineTo(385.0, 708.0)
      ..cubicTo(372.0, 648.0, 368.0, 580.0, 372.0, 515.0)
      ..close();
    canvas.drawPath(sideShade, _fillPaint(_hoodieShadow.withValues(alpha: 0.45)));

    canvas.drawPath(body, _strokePaint(9.0));

    // Ribbed Bottom Hem
    final Path bottomHem = Path()
      ..moveTo(354.0, 694.0)
      ..cubicTo(428.0, 710.0, 572.0, 710.0, 646.0, 694.0)
      ..lineTo(642.0, 718.0)
      ..cubicTo(572.0, 734.0, 428.0, 734.0, 358.0, 718.0)
      ..close();
    canvas.drawPath(bottomHem, _fillPaint(_hoodieShadow));
    canvas.drawPath(bottomHem, _strokePaint(8.0));

    // Smooth Kangaroo Pouch Pocket with rounded corners
    final Path pocket = Path()
      ..moveTo(426.0, 594.0)
      ..lineTo(548.0, 594.0)
      ..cubicTo(552.0, 632.0, 558.0, 666.0, 564.0, 696.0)
      ..cubicTo(512.0, 703.0, 448.0, 703.0, 396.0, 696.0)
      ..cubicTo(412.0, 662.0, 422.0, 628.0, 426.0, 594.0)
      ..close();
    canvas.drawPath(pocket, _fillPaint(_hoodieHighlight.withValues(alpha: 0.25)));
    canvas.drawPath(pocket, _strokePaint(8.0));

    // Smooth Hood Collar Wrap
    final Path collar = Path()
      ..moveTo(334.0, 412.0)
      ..cubicTo(304.0, 434.0, 306.0, 480.0, 350.0, 494.0)
      ..cubicTo(404.0, 511.0, 454.0, 525.0, 500.0, 540.0)
      ..cubicTo(546.0, 525.0, 596.0, 511.0, 650.0, 494.0)
      ..cubicTo(694.0, 480.0, 696.0, 434.0, 666.0, 412.0)
      ..cubicTo(664.0, 452.0, 588.0, 486.0, 500.0, 494.0)
      ..cubicTo(412.0, 486.0, 336.0, 452.0, 334.0, 412.0)
      ..close();

    canvas.drawPath(collar, _fillPaint(secondaryColor));
    canvas.drawPath(collar, _strokePaint(9.0));

    // Inner Collar Fold Crease Lines
    final Path leftFold = Path()
      ..moveTo(334.0, 454.0)
      ..cubicTo(388.0, 478.0, 442.0, 502.0, 492.0, 526.0);
    final Path rightFold = Path()
      ..moveTo(666.0, 454.0)
      ..cubicTo(612.0, 478.0, 558.0, 502.0, 508.0, 526.0);
    canvas.drawPath(leftFold, _strokePaint(7.0));
    canvas.drawPath(rightFold, _strokePaint(7.0));

    // Hoodie Drawstrings
    canvas.drawLine(const Offset(465.0, 526.0), const Offset(465.0, 576.0), _strokePaint(7.5));
    canvas.drawLine(const Offset(535.0, 526.0), const Offset(535.0, 554.0), _strokePaint(7.5));

    canvas.restore();
  }

  void _drawTabletAndHoldingArm(Canvas canvas, double bobY) {
    canvas.save();
    canvas.translate(0.0, bobY);

    // 1. Dark Slate Tablet angled in front of chest
    canvas.save();
    canvas.translate(568.0, 608.0);
    canvas.rotate(0.16);

    final RRect tabletBody = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 112.0, height: 142.0),
      const Radius.circular(18.0),
    );
    canvas.drawRRect(tabletBody, _fillPaint(outlineColor));
    canvas.drawRRect(tabletBody, _strokePaint(8.5));

    final RRect screenInner = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(2.0, 2.0), width: 92.0, height: 122.0),
      const Radius.circular(11.0),
    );
    canvas.drawRRect(
      screenInner,
      _fillPaint(Color.lerp(outlineColor, Colors.white, 0.08)!),
    );

    canvas.drawCircle(const Offset(-36.0, -50.0), 4.5, _fillPaint(Colors.white));

    canvas.save();
    canvas.translate(22.0, -24.0);
    canvas.rotate(0.32);
    final Path stylus = Path()
      ..moveTo(-4.0, -20.0)
      ..lineTo(4.0, -20.0)
      ..lineTo(4.0, 14.0)
      ..lineTo(0.0, 24.0)
      ..lineTo(-4.0, 14.0)
      ..close();
    canvas.drawPath(stylus, _fillPaint(Colors.white));
    canvas.restore();

    canvas.restore();

    // 2. Smooth Right Orange Sleeve
    final Path rightSleeve = Path()
      ..moveTo(664.0, 488.0)
      ..cubicTo(748.0, 550.0, 748.0, 668.0, 678.0, 686.0)
      ..cubicTo(656.0, 691.0, 636.0, 687.0, 622.0, 678.0)
      ..lineTo(626.0, 616.0)
      ..cubicTo(644.0, 616.0, 658.0, 613.0, 666.0, 608.0)
      ..cubicTo(662.0, 575.0, 650.0, 540.0, 646.0, 514.0)
      ..close();

    canvas.drawPath(rightSleeve, _fillPaint(secondaryColor));
    canvas.drawPath(rightSleeve, _strokePaint(8.5));

    final Path elbowCrease = Path()
      ..moveTo(646.0, 586.0)
      ..cubicTo(656.0, 604.0, 668.0, 606.0, 682.0, 600.0);
    canvas.drawPath(elbowCrease, _strokePaint(7.0));

    // 3. Smooth White Wing-Hand Fingers Gripping Tablet
    final Path grippingHand = Path()
      ..moveTo(626.0, 614.0)
      ..cubicTo(598.0, 604.0, 574.0, 604.0, 568.0, 618.0)
      ..cubicTo(564.0, 627.0, 576.0, 634.0, 594.0, 636.0)
      ..cubicTo(566.0, 634.0, 548.0, 640.0, 550.0, 652.0)
      ..cubicTo(552.0, 662.0, 570.0, 666.0, 588.0, 666.0)
      ..cubicTo(568.0, 668.0, 558.0, 676.0, 564.0, 686.0)
      ..cubicTo(572.0, 696.0, 602.0, 694.0, 624.0, 680.0)
      ..close();

    canvas.drawPath(grippingHand, _fillPaint(primaryColor));
    canvas.drawPath(grippingHand, _strokePaint(8.5));

    canvas.restore();
  }

  void _drawHead(
    Canvas canvas, {
    required double bobY,
    required double extraTilt,
    required bool isCelebrating,
    required bool isWavingHappy,
  }) {
    final double headTilt = -0.13 * thinkingT + extraTilt;

    canvas.save();
    canvas.translate(500.0, 470.0 + bobY * 1.15);
    canvas.rotate(headTilt);
    canvas.translate(-500.0, -470.0);

    // Smooth, organic head & feather silhouette built purely with cubic/quadratic curves
    final Path headContour = Path()
      ..moveTo(324.0, 232.0)
      ..cubicTo(310.0, 238.0, 316.0, 272.0, 354.0, 292.0)
      ..cubicTo(338.0, 318.0, 328.0, 344.0, 325.0, 366.0)
      ..cubicTo(320.0, 376.0, 316.0, 382.0, 319.0, 386.0)
      ..cubicTo(323.0, 390.0, 332.0, 386.0, 335.0, 390.0)
      ..cubicTo(337.0, 396.0, 328.0, 408.0, 331.0, 413.0)
      ..cubicTo(335.0, 417.0, 342.0, 410.0, 346.0, 412.0)
      ..cubicTo(366.0, 466.0, 434.0, 490.0, 500.0, 492.0)
      ..cubicTo(566.0, 490.0, 634.0, 466.0, 654.0, 412.0)
      ..cubicTo(658.0, 410.0, 665.0, 417.0, 669.0, 413.0)
      ..cubicTo(672.0, 408.0, 663.0, 396.0, 665.0, 390.0)
      ..cubicTo(668.0, 386.0, 677.0, 390.0, 681.0, 386.0)
      ..cubicTo(684.0, 382.0, 680.0, 376.0, 675.0, 366.0)
      ..cubicTo(672.0, 344.0, 662.0, 318.0, 646.0, 292.0)
      ..cubicTo(684.0, 272.0, 690.0, 238.0, 676.0, 232.0)
      ..cubicTo(678.0, 212.0, 676.0, 186.0, 668.0, 188.0)
      ..cubicTo(646.0, 212.0, 616.0, 224.0, 588.0, 224.0)
      ..cubicTo(566.0, 206.0, 536.0, 200.0, 514.0, 202.0)
      ..cubicTo(519.0, 194.0, 526.0, 188.0, 522.0, 184.0)
      ..cubicTo(504.0, 181.0, 484.0, 192.0, 474.0, 204.0)
      ..cubicTo(432.0, 206.0, 392.0, 216.0, 368.0, 224.0)
      ..cubicTo(350.0, 212.0, 336.0, 186.0, 326.0, 188.0)
      ..cubicTo(320.0, 198.0, 322.0, 218.0, 324.0, 232.0)
      ..close();

    canvas.drawPath(headContour, _fillPaint(primaryColor));

    final Path chinShade = Path()
      ..moveTo(356.0, 428.0)
      ..cubicTo(385.0, 472.0, 442.0, 488.0, 500.0, 490.0)
      ..cubicTo(558.0, 488.0, 615.0, 472.0, 644.0, 428.0)
      ..cubicTo(605.0, 464.0, 554.0, 476.0, 500.0, 476.0)
      ..cubicTo(446.0, 476.0, 395.0, 464.0, 356.0, 428.0)
      ..close();
    canvas.drawPath(chinShade, _fillPaint(_plumageShadow));

    canvas.drawPath(headContour, _strokePaint(9.0));

    final bool happyEyes = isCelebrating || isWavingHappy;
    final double browRaise = happyEyes ? -8.0 : (-5.0 * thinkingT);
    _drawEyebrow(canvas, center: Offset(426.0, 274.0 + browRaise), angle: -0.22);
    _drawEyebrow(canvas, center: Offset(574.0, 274.0 + browRaise), angle: 0.22);

    const Offset leftEyeCenter = Offset(425.0, 355.0);
    const Offset rightEyeCenter = Offset(575.0, 355.0);

    final Offset pupilOffset = Offset(
      11.0 * thinkingT,
      -13.0 * thinkingT,
    );

    _drawSingleEye(
      canvas,
      center: leftEyeCenter,
      pupilOffset: pupilOffset,
      blinkT: blinkT,
      isHappy: happyEyes,
    );
    _drawSingleEye(
      canvas,
      center: rightEyeCenter,
      pupilOffset: pupilOffset,
      blinkT: blinkT,
      isHappy: happyEyes,
    );

    _drawGlasses(canvas, leftEyeCenter, rightEyeCenter);
    _drawBeak(canvas, isCelebrating);

    canvas.restore();
  }

  void _drawEyebrow(Canvas canvas, {required Offset center, required double angle}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final RRect brow = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 46.0, height: 15.0),
      const Radius.circular(8.0),
    );
    canvas.drawRRect(brow, _fillPaint(_browColor));
    canvas.restore();
  }

  void _drawSingleEye(
    Canvas canvas, {
    required Offset center,
    required Offset pupilOffset,
    required double blinkT,
    required bool isHappy,
  }) {
    if (isHappy) {
      final Path happyArc = Path()
        ..moveTo(center.dx - 26.0, center.dy + 6.0)
        ..quadraticBezierTo(center.dx, center.dy - 22.0, center.dx + 26.0, center.dy + 6.0);
      canvas.drawPath(happyArc, _strokePaint(9.0));
      return;
    }

    const double eyeRadius = 46.0;

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: eyeRadius)),
    );

    canvas.drawCircle(center, eyeRadius, _fillPaint(Colors.white));

    final Offset irisCenter = center + pupilOffset;
    canvas.drawCircle(irisCenter, 24.0, _fillPaint(outlineColor));

    canvas.drawCircle(
      irisCenter + const Offset(-8.5, -7.5),
      6.5,
      _fillPaint(Colors.white),
    );
    canvas.drawCircle(
      irisCenter + const Offset(8.5, 8.5),
      2.8,
      _fillPaint(Colors.white.withValues(alpha: 0.85)),
    );

    final Path lowerLid = Path()
      ..moveTo(center.dx - 46.0, center.dy + 22.0)
      ..quadraticBezierTo(center.dx, center.dy + 4.0, center.dx + 46.0, center.dy + 22.0)
      ..lineTo(center.dx + 46.0, center.dy + 52.0)
      ..lineTo(center.dx - 46.0, center.dy + 52.0)
      ..close();
    canvas.drawPath(lowerLid, _fillPaint(primaryColor));
    canvas.drawArc(
      Rect.fromLTWH(center.dx - 32.0, center.dy + 13.0, 64.0, 26.0),
      math.pi * 1.08,
      math.pi * 0.84,
      false,
      _strokePaint(6.5),
    );

    if (blinkT > 0.01) {
      final double lidY = center.dy - eyeRadius + (eyeRadius * 2.05 * blinkT);
      canvas.drawRect(
        Rect.fromLTRB(
          center.dx - 50.0,
          center.dy - 50.0,
          center.dx + 50.0,
          lidY,
        ),
        _fillPaint(primaryColor),
      );
      canvas.drawLine(
        Offset(center.dx - 46.0, lidY),
        Offset(center.dx + 46.0, lidY),
        _strokePaint(7.5),
      );
    }

    canvas.restore();
  }

  void _drawGlasses(Canvas canvas, Offset leftCenter, Offset rightCenter) {
    const double lensRadius = 56.0;
    final Paint framePaint = _strokePaint(9.5);

    canvas.drawCircle(leftCenter, lensRadius, framePaint);
    canvas.drawCircle(rightCenter, lensRadius, framePaint);

    final Path topBridge = Path()
      ..moveTo(leftCenter.dx + lensRadius - 2.0, leftCenter.dy - 12.0)
      ..quadraticBezierTo(500.0, leftCenter.dy - 22.0, rightCenter.dx - lensRadius + 2.0, rightCenter.dy - 12.0);
    final Path bottomBridge = Path()
      ..moveTo(leftCenter.dx + lensRadius, leftCenter.dy + 2.0)
      ..quadraticBezierTo(500.0, leftCenter.dy - 6.0, rightCenter.dx - lensRadius, rightCenter.dy + 2.0);
    canvas.drawPath(topBridge, _strokePaint(8.0));
    canvas.drawPath(bottomBridge, _strokePaint(7.5));

    canvas.drawLine(
      Offset(leftCenter.dx - lensRadius, leftCenter.dy - 12.0),
      const Offset(331.0, 329.0),
      _strokePaint(8.5),
    );
    canvas.drawLine(
      Offset(rightCenter.dx + lensRadius, rightCenter.dy - 12.0),
      const Offset(669.0, 329.0),
      _strokePaint(8.5),
    );
  }

  void _drawBeak(Canvas canvas, bool isCelebrating) {
    final double mouthOpen = isCelebrating ? 10.0 * math.sin(celebrateT * math.pi) : 0.0;

    final Path lowerBeak = Path()
      ..moveTo(476.0, 392.0)
      ..quadraticBezierTo(500.0, 434.0 + mouthOpen, 524.0, 392.0)
      ..close();
    canvas.drawPath(lowerBeak, _fillPaint(_hoodieShadow));
    canvas.drawPath(lowerBeak, _strokePaint(7.5));

    final Path upperBeak = Path()
      ..moveTo(500.0, 360.0)
      ..cubicTo(482.0, 362.0, 470.0, 378.0, 473.0, 394.0)
      ..quadraticBezierTo(500.0, 412.0, 527.0, 394.0)
      ..cubicTo(530.0, 378.0, 518.0, 362.0, 500.0, 360.0)
      ..close();
    canvas.drawPath(upperBeak, _fillPaint(secondaryColor));
    canvas.drawPath(upperBeak, _strokePaint(8.0));

    canvas.drawCircle(const Offset(492.0, 381.0), 2.8, _fillPaint(outlineColor));
    canvas.drawCircle(const Offset(508.0, 381.0), 2.8, _fillPaint(outlineColor));
  }

  void _drawThoughtBubbles(Canvas canvas, double bobY) {
    final double pulse = 0.88 + 0.12 * math.sin(idleT * math.pi * 2.0);
    final double alpha = thinkingT.clamp(0.0, 1.0);

    final Paint bubbleFill = _fillPaint(primaryColor.withValues(alpha: alpha));
    final Paint bubbleStroke = Paint()
      ..isAntiAlias = true
      ..color = outlineColor.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5;

    canvas.save();
    canvas.translate(705.0, 198.0 + bobY);
    canvas.scale(thinkingT * pulse);
    canvas.drawCircle(Offset.zero, 11.0, bubbleFill);
    canvas.drawCircle(Offset.zero, 11.0, bubbleStroke);
    canvas.restore();

    canvas.save();
    canvas.translate(744.0, 156.0 + bobY);
    canvas.scale(thinkingT * (1.0 / pulse));
    canvas.drawCircle(Offset.zero, 18.0, bubbleFill);
    canvas.drawCircle(Offset.zero, 18.0, bubbleStroke);
    canvas.restore();

    canvas.save();
    canvas.translate(812.0, 102.0 + bobY);
    canvas.scale(thinkingT * pulse);

    final RRect cloudRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 92.0, height: 56.0),
      const Radius.circular(28.0),
    );
    canvas.drawRRect(cloudRect, bubbleFill);
    canvas.drawRRect(cloudRect, bubbleStroke);

    final Paint dotPaint = _fillPaint(secondaryColor.withValues(alpha: alpha));
    canvas.drawCircle(const Offset(-20.0, 0.0), 5.5, dotPaint);
    canvas.drawCircle(const Offset(0.0, 0.0), 5.5, dotPaint);
    canvas.drawCircle(const Offset(20.0, 0.0), 5.5, dotPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OwlMascotPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.idleT != idleT ||
        oldDelegate.blinkT != blinkT ||
        oldDelegate.waveT != waveT ||
        oldDelegate.celebrateT != celebrateT ||
        oldDelegate.thinkingT != thinkingT;
  }
}

/// Interactive demo screen to preview Idle, Thinking, Wave, and Celebrate states.
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final GlobalKey<UniversityMascotWidgetState> _mascotKey = GlobalKey();
  bool _isThinking = false;
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    final Color bgColor =
        _isDarkMode ? const Color(0xFF14181D) : const Color(0xFFF6F5F2);
    final Color cardColor =
        _isDarkMode ? const Color(0xFF1E242B) : Colors.white;
    final Color textColor =
        _isDarkMode ? Colors.white : const Color(0xFF2B343B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'University Mascot Preview',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle Light / Dark Theme',
            icon: Icon(
              _isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: textColor,
            ),
            onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: UniversityMascotWidget(
                  key: _mascotKey,
                  size: 280,
                  isThinking: _isThinking,
                  primaryColor: const Color(0xFFFFFFFF), // White feathers
                  secondaryColor: const Color(0xFFFF7A1A), // Orange hoodie
                  outlineColor: const Color(0xFF2B343B),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tap the owl to wave!',
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.65),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  _ActionButton(
                    label: 'Idle',
                    icon: Icons.self_improvement_rounded,
                    isActive: !_isThinking,
                    onPressed: () => setState(() => _isThinking = false),
                  ),
                  _ActionButton(
                    label: 'Thinking',
                    icon: Icons.psychology_rounded,
                    isActive: _isThinking,
                    onPressed: () => setState(() => _isThinking = !_isThinking),
                  ),
                  _ActionButton(
                    label: 'Wave',
                    icon: Icons.waving_hand_rounded,
                    onPressed: () => _mascotKey.currentState?.wave(),
                  ),
                  _ActionButton(
                    label: 'Celebrate',
                    icon: Icons.celebration_rounded,
                    onPressed: () => _mascotKey.currentState?.celebrate(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isActive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor:
            isActive ? const Color(0xFFFF7A1A) : const Color(0xFF2B343B),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
