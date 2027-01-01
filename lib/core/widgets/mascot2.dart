import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A self-contained, animated vector mascot widget built with pure Dart Canvas,
/// updated to match the "AI Operation Running in Background" animation keyframes[cite: 3, 4].
class UniversityMascotWidget extends StatefulWidget {
  const UniversityMascotWidget({
    super.key,
    this.primaryColor = const Color(0xFFFFFFFF),
    this.secondaryColor = const Color(0xFFFF7A1A),
    this.outlineColor = const Color(0xFF2B343B),
    this.isProcessing = true,
    this.isComplete = false,
    this.size = 280.0,
    this.onTap,
  });

  /// Owl feather plumage color (crisp white by default)[cite: 3, 4].
  final Color primaryColor;

  /// Hoodie and beak accent color (vibrant orange by default)[cite: 3, 4].
  final Color secondaryColor;

  /// Smooth cartoon ink outline and glasses frame color[cite: 3, 4].
  final Color outlineColor;

  /// When true, mascot is in background processing mode with floating AI gears & data[cite: 4].
  final bool isProcessing;

  /// When true, mascot shows the successful operation complete thumbs-up[cite: 4].
  final bool isComplete;

  /// Square bounding dimension; scales cleanly to any size without clipping[cite: 3, 4].
  final double size;

  /// Optional callback invoked when the user taps the mascot[cite: 3, 4].
  final VoidCallback? onTap;

  @override
  State<UniversityMascotWidget> createState() => UniversityMascotWidgetState();
}

class UniversityMascotWidgetState extends State<UniversityMascotWidget>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _blinkController;
  late final AnimationController _processingController;
  late final AnimationController _completionController;
  late final AnimationController _tapController;

  Timer? _blinkTimer;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();

    // 1. Continuous breathing & subtle bobbing loop (2.4s cycle)[cite: 4]
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    // 2. Natural periodic eye blink (180ms)[cite: 4]
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scheduleNextBlink();

    // 3. AI Processing swirl and gear rotation loop (3.0s cycle)[cite: 4]
    _processingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    // 4. Smooth transition into completion/success[cite: 4]
    _completionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: widget.isComplete ? 1.0 : 0.0,
    );

    // 5. Brief tapping feedback animation[cite: 4]
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
  }

  @override
  void didUpdateWidget(covariant UniversityMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isComplete != oldWidget.isComplete) {
      if (widget.isComplete) {
        _completionController.forward();
      } else {
        _completionController.reverse();
      }
    }
  }

  void _scheduleNextBlink() {
    final int delayMs = 2500 + math.Random().nextInt(1500);
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () async {
      if (_isDisposed || !mounted) return;
      await _blinkController.forward();
      if (_isDisposed || !mounted) return;
      await _blinkController.reverse();
      if (_isDisposed || !mounted) return;
      _scheduleNextBlink();
    });
  }

  Future<void> triggerTapSpark() async {
    if (_tapController.isAnimating) return;
    await _tapController.forward(from: 0.0);
    _tapController.reset();
  }

  void _handleTap() {
    triggerTapSpark();
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _blinkTimer?.cancel();
    _idleController.dispose();
    _blinkController.dispose();
    _processingController.dispose();
    _completionController.dispose();
    _tapController.dispose();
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
            _processingController,
            _completionController,
            _tapController,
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
                processT: _processingController.value,
                completeT: _completionController.value,
                tapT: _tapController.value,
                isProcessing: widget.isProcessing,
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
    required this.processT,
    required this.completeT,
    required this.tapT,
    required this.isProcessing,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final Color outlineColor;
  final double idleT;
  final double blinkT;
  final double processT;
  final double completeT;
  final double tapT;
  final bool isProcessing;

  Color get _hoodieShadow => Color.lerp(secondaryColor, Colors.black, 0.16)!;
  Color get _hoodieHighlight => Color.lerp(secondaryColor, Colors.white, 0.24)!;
  Color get _plumageShadow => Color.lerp(primaryColor, const Color(0xFFD5DCE2), 0.65)!;
  Color get _talonColor => const Color(0xFFB39B88);
  Color get _browColor => const Color(0xFFA88F7B);

  // AI Hologram Brand Colors[cite: 4]
  final Color _aiCyan = const Color(0xFF26D0CE);
  final Color _aiPurple = const Color(0xFF9D4EDD);
  final Color _aiBlue = const Color(0xFF00B4D8);
  final Color _successGreen = const Color(0xFF2EC4B6);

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
    final double torsoBobY = -5.5 * breathWave;

    // 1. Background shadow[cite: 4]
    _drawGroundShadow(canvas, torsoBobY);

    // 2. Swirling background AI operation graphics (if processing & not yet fully completed)[cite: 4]
    if (isProcessing && completeT < 0.95) {
      _drawAIBackgroundGraphics(canvas, torsoBobY);
    }

    canvas.save();
    canvas.translate(500.0, 815.0);
    canvas.scale(1.0, 1.0);
    canvas.translate(-500.0, -815.0);

    // 3. Mascot Anatomy[cite: 4]
    _drawFeetAndBelly(canvas, torsoBobY);
    _drawLeftArm(canvas, torsoBobY);
    _drawHoodieTorso(canvas, torsoBobY);
    _drawSmartphoneAndRightArm(canvas, torsoBobY);
    _drawHead(canvas, torsoBobY);

    // 4. Sparks and overlays from operation tapping or completion[cite: 4]
    _drawForegroundEffects(canvas, torsoBobY);

    canvas.restore();
    canvas.restore();
  }

  Paint _strokePaint(double width, {Color? color}) => Paint()
    ..isAntiAlias = true
    ..color = color ?? outlineColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fillPaint(Color color) => Paint()
    ..isAntiAlias = true
    ..color = color
    ..style = PaintingStyle.fill;

  void _drawGroundShadow(Canvas canvas, double bobY) {
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(500.0, 815.0),
        width: 390.0,
        height: 36.0,
      ),
      _fillPaint(outlineColor.withValues(alpha: 0.08)),
    );
  }

  void _drawAIBackgroundGraphics(Canvas canvas, double bobY) {
    final double alpha = (1.0 - completeT).clamp(0.0, 1.0);
    if (alpha <= 0.0) return;

    canvas.save();
    canvas.translate(0.0, bobY * 0.8);

    // Rotating holographic orbital rings overhead[cite: 4]
    final double spinAngle = processT * math.pi * 2.0;

    // Orbital path 1 (Cyan)[cite: 4]
    canvas.save();
    canvas.translate(500.0, 150.0);
    canvas.rotate(-spinAngle * 0.4);
    final Paint ringPaint1 =
        _strokePaint(4.0, color: _aiCyan.withValues(alpha: alpha * 0.45))
          ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset.zero, width: 240.0, height: 60.0),
      0.0,
      math.pi * 1.3,
      false,
      ringPaint1,
    );
    canvas.restore();

    // Orbital path 2 (Purple)[cite: 4]
    canvas.save();
    canvas.translate(500.0, 140.0);
    canvas.rotate(spinAngle * 0.6);
    final Paint ringPaint2 =
        _strokePaint(3.5, color: _aiPurple.withValues(alpha: alpha * 0.4))
          ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset.zero, width: 190.0, height: 48.0),
      math.pi * 0.4,
      math.pi * 1.1,
      false,
      ringPaint2,
    );
    canvas.restore();

    // Floating gears & nodes[cite: 4]
    _drawFloatingGear(
      canvas,
      const Offset(430.0, 120.0),
      size: 28.0,
      spin: spinAngle,
      color: _aiCyan.withValues(alpha: alpha),
    );
    _drawFloatingGear(
      canvas,
      const Offset(560.0, 105.0),
      size: 36.0,
      spin: -spinAngle * 0.8,
      color: _aiPurple.withValues(alpha: alpha),
    );
    _drawFloatingGear(
      canvas,
      const Offset(620.0, 160.0),
      size: 22.0,
      spin: spinAngle * 1.2,
      color: _aiBlue.withValues(alpha: alpha),
    );

    // Floating binary data bits (0s and 1s)[cite: 4]
    _drawFloatingText(canvas, '10', const Offset(410.0, 165.0), alpha: alpha * 0.7);
    _drawFloatingText(canvas, '01', const Offset(585.0, 150.0), alpha: alpha * 0.7);
    _drawFloatingText(canvas, '1', const Offset(365.0, 130.0), alpha: alpha * 0.5);
    _drawFloatingText(canvas, '0', const Offset(645.0, 115.0), alpha: alpha * 0.5);

    // Micro sparks / floating nodes[cite: 4]
    final math.Random rand = math.Random(42);
    for (int i = 0; i < 6; i++) {
      final double phase = (processT + rand.nextDouble()) % 1.0;
      final double radius = 100.0 + rand.nextDouble() * 110.0;
      final double angle = -math.pi * 0.2 - phase * math.pi * 0.7;
      final double x = 500.0 + math.cos(angle) * radius;
      final double y = 145.0 + math.sin(angle) * radius * 0.4;
      final double sparkleSize = (3.0 + math.sin(phase * math.pi) * 4.5) * alpha;

      canvas.drawCircle(
        Offset(x, y),
        sparkleSize,
        _fillPaint(
          i % 2 == 0
              ? _aiCyan.withValues(alpha: alpha * 0.8)
              : _aiBlue.withValues(alpha: alpha * 0.8),
        ),
      );
    }

    canvas.restore();
  }

  void _drawFloatingGear(
    Canvas canvas,
    Offset center, {
    required double size,
    required double spin,
    required Color color,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(spin);

    final Paint gearPaint = Paint()
      ..isAntiAlias = true
      ..color = color
      ..style = PaintingStyle.fill;

    const int teeth = 8;
    final double rOuter = size * 0.5;
    final double rInner = size * 0.35;
    final double rHole = size * 0.16;

    final Path gearPath = Path();
    for (int i = 0; i < teeth; i++) {
      final double angle = i * 2 * math.pi / teeth;

      final double x1 = math.cos(angle - 0.15) * rInner;
      final double y1 = math.sin(angle - 0.15) * rInner;
      final double x2 = math.cos(angle - 0.1) * rOuter;
      final double y2 = math.sin(angle - 0.1) * rOuter;
      final double x3 = math.cos(angle + 0.1) * rOuter;
      final double y3 = math.sin(angle + 0.1) * rOuter;
      final double x4 = math.cos(angle + 0.15) * rInner;
      final double y4 = math.sin(angle + 0.15) * rInner;

      if (i == 0) {
        gearPath.moveTo(x1, y1);
      } else {
        gearPath.lineTo(x1, y1);
      }
      gearPath.lineTo(x2, y2);
      gearPath.lineTo(x3, y3);
      gearPath.lineTo(x4, y4);
    }
    gearPath.close();

    canvas.drawPath(gearPath, gearPaint);
    canvas.drawCircle(Offset.zero, rHole, _fillPaint(const Color(0xFFF6F5F2)));
    canvas.drawCircle(Offset.zero, rHole, _strokePaint(2.0, color: color));

    canvas.restore();
  }

  void _drawFloatingText(
    Canvas canvas,
    String text,
    Offset position, {
    required double alpha,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: _aiBlue.withValues(alpha: alpha),
          fontSize: 13.0,
          fontWeight: FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, position - Offset(tp.width / 2, tp.height / 2));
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

  void _drawLeftArm(Canvas canvas, double bobY) {
    canvas.save();
    canvas.translate(0.0, bobY);

    if (completeT > 0.05) {
      // SUCCESS STATE: Left arm giving a cheerful thumbs-up[cite: 4]
      canvas.save();
      canvas.translate(330.0, 580.0);
      final double angle = math.sin(completeT * math.pi) * 0.12;
      canvas.rotate(angle);

      final Path sleeve = Path()
        ..moveTo(10.0, -60.0)
        ..cubicTo(-45.0, -40.0, -65.0, -10.0, -55.0, 35.0)
        ..cubicTo(-40.0, 45.0, -10.0, 45.0, 12.0, 35.0)
        ..cubicTo(5.0, 0.0, 12.0, -35.0, 25.0, -55.0)
        ..close();
      canvas.drawPath(sleeve, _fillPaint(secondaryColor));
      canvas.drawPath(sleeve, _strokePaint(8.5));

      final Path cuff = Path()
        ..moveTo(-53.0, 20.0)
        ..lineTo(10.0, 20.0)
        ..lineTo(12.0, 35.0)
        ..lineTo(-55.0, 35.0)
        ..close();
      canvas.drawPath(cuff, _fillPaint(_hoodieShadow));
      canvas.drawPath(cuff, _strokePaint(7.5));

      final Path thumbHand = Path()
        ..moveTo(-50.0, 30.0)
        ..cubicTo(-65.0, 32.0, -78.0, 15.0, -78.0, -5.0)
        ..cubicTo(-78.0, -25.0, -60.0, -22.0, -52.0, -8.0)
        ..cubicTo(-48.0, -3.0, -46.0, 5.0, -42.0, 15.0)
        ..cubicTo(-42.0, 22.0, -32.0, 28.0, -30.0, 36.0)
        ..cubicTo(-32.0, 46.0, -52.0, 48.0, -56.0, 38.0)
        ..close();

      canvas.drawPath(thumbHand, _fillPaint(primaryColor));
      canvas.drawPath(thumbHand, _strokePaint(8.5));
      canvas.restore();
    } else {
      // IDLE / PROCESSING STATE: Left arm resting naturally[cite: 4]
      final Path sleeve = Path()
        ..moveTo(336.0, 488.0)
        ..cubicTo(276.0, 535.0, 256.0, 610.0, 276.0, 675.0)
        ..cubicTo(298.0, 682.0, 328.0, 683.0, 352.0, 678.0)
        ..cubicTo(344.0, 618.0, 352.0, 556.0, 368.0, 512.0)
        ..close();

      canvas.drawPath(sleeve, _fillPaint(secondaryColor));
      canvas.drawPath(sleeve, _strokePaint(8.5));

      final Path cuff = Path()
        ..moveTo(273.0, 654.0)
        ..cubicTo(298.0, 662.0, 326.0, 663.0, 350.0, 658.0)
        ..lineTo(352.0, 678.0)
        ..cubicTo(328.0, 683.0, 298.0, 682.0, 276.0, 675.0)
        ..close();
      canvas.drawPath(cuff, _fillPaint(_hoodieShadow));
      canvas.drawPath(cuff, _strokePaint(7.5));

      final Path hand = Path()
        ..moveTo(286.0, 672.0)
        ..cubicTo(277.0, 704.0, 290.0, 728.0, 305.0, 722.0)
        ..cubicTo(312.0, 719.0, 311.0, 704.0, 313.0, 704.0)
        ..cubicTo(315.0, 704.0, 313.0, 738.0, 330.0, 742.0)
        ..cubicTo(345.0, 745.0, 348.0, 726.0, 348.0, 708.0)
        ..cubicTo(348.0, 692.0, 348.0, 680.0, 348.0, 672.0)
        ..close();

      canvas.drawPath(hand, _fillPaint(primaryColor));
      canvas.drawPath(hand, _strokePaint(8.5));
    }

    canvas.restore();
  }

  void _drawHoodieTorso(Canvas canvas, double bobY) {
    canvas.save();
    canvas.translate(0.0, bobY);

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

    final Path bottomHem = Path()
      ..moveTo(354.0, 694.0)
      ..cubicTo(428.0, 710.0, 572.0, 710.0, 646.0, 694.0)
      ..lineTo(642.0, 718.0)
      ..cubicTo(572.0, 734.0, 428.0, 734.0, 358.0, 718.0)
      ..close();
    canvas.drawPath(bottomHem, _fillPaint(_hoodieShadow));
    canvas.drawPath(bottomHem, _strokePaint(8.0));

    final Path pocket = Path()
      ..moveTo(426.0, 594.0)
      ..lineTo(548.0, 594.0)
      ..cubicTo(552.0, 632.0, 558.0, 666.0, 564.0, 696.0)
      ..cubicTo(512.0, 703.0, 448.0, 703.0, 396.0, 696.0)
      ..cubicTo(412.0, 662.0, 422.0, 628.0, 426.0, 594.0)
      ..close();
    canvas.drawPath(pocket, _fillPaint(_hoodieHighlight.withValues(alpha: 0.25)));
    canvas.drawPath(pocket, _strokePaint(8.0));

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

    final Path leftFold = Path()
      ..moveTo(334.0, 454.0)
      ..cubicTo(388.0, 478.0, 442.0, 502.0, 492.0, 526.0);
    final Path rightFold = Path()
      ..moveTo(666.0, 454.0)
      ..cubicTo(612.0, 478.0, 558.0, 502.0, 508.0, 526.0);
    canvas.drawPath(leftFold, _strokePaint(7.0));
    canvas.drawPath(rightFold, _strokePaint(7.0));

    canvas.drawLine(const Offset(465.0, 526.0), const Offset(465.0, 576.0), _strokePaint(7.5));
    canvas.drawLine(const Offset(535.0, 526.0), const Offset(535.0, 554.0), _strokePaint(7.5));

    canvas.restore();
  }

  void _drawSmartphoneAndRightArm(Canvas canvas, double bobY) {
    canvas.save();
    canvas.translate(0.0, bobY);

    // 1. Right Orange Sleeve[cite: 4]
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

    // 2. White wing hand holding smartphone[cite: 4]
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

    // 3. Dark Smartphone / Device[cite: 4]
    canvas.save();
    canvas.translate(568.0, 608.0);
    canvas.rotate(0.12);

    final RRect phoneBody = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 104.0, height: 148.0),
      const Radius.circular(16.0),
    );
    canvas.drawRRect(phoneBody, _fillPaint(outlineColor));
    canvas.drawRRect(phoneBody, _strokePaint(8.5));

    final RRect screenInner = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(1.0, 1.0), width: 86.0, height: 130.0),
      const Radius.circular(10.0),
    );

    if (completeT > 0.05) {
      // Completed Success state: Radiant green screen with white checkmark[cite: 4]
      canvas.drawRRect(screenInner, _fillPaint(_successGreen));

      final Path checkPath = Path()
        ..moveTo(-16.0, 4.0)
        ..lineTo(-4.0, 16.0)
        ..lineTo(18.0, -12.0);
      canvas.drawPath(checkPath, _strokePaint(10.0, color: Colors.white));
    } else {
      // Processing state: Cyan/Blue glowing data interface[cite: 4]
      canvas.drawRRect(screenInner, _fillPaint(const Color(0xFF142436)));

      final double screenPulse = 0.5 + 0.5 * math.sin(processT * math.pi * 2.0);
      final Paint uiPaint = Paint()
        ..isAntiAlias = true
        ..color = _aiCyan.withValues(alpha: 0.3 + 0.5 * screenPulse)
        ..style = PaintingStyle.fill;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0.0, 35.0), width: 64.0, height: 10.0),
          const Radius.circular(5.0),
        ),
        uiPaint,
      );

      canvas.drawLine(
        const Offset(-28.0, -35.0),
        const Offset(28.0, -35.0),
        _strokePaint(4.0, color: _aiCyan.withValues(alpha: 0.6)),
      );
      canvas.drawLine(
        const Offset(-28.0, -15.0),
        const Offset(12.0, -15.0),
        _strokePaint(4.0, color: _aiBlue.withValues(alpha: 0.5)),
      );
      canvas.drawLine(
        const Offset(-28.0, 5.0),
        const Offset(5.0, 5.0),
        _strokePaint(4.0, color: _aiBlue.withValues(alpha: 0.5)),
      );
    }

    canvas.drawCircle(
      const Offset(0.0, -62.0),
      3.5,
      _fillPaint(Colors.white.withValues(alpha: 0.8)),
    );

    // Stylus / Pen tapping during active operation[cite: 4]
    if (completeT < 0.9) {
      canvas.save();
      final double tapDip = math.sin(tapT * math.pi);
      final double idleTap = isProcessing
          ? 0.08 * math.sin(processT * math.pi * 6.0)
          : 0.0;
      canvas.translate(16.0 - 8.0 * tapDip, -18.0 + 10.0 * tapDip);
      canvas.rotate(0.35 + 0.25 * tapDip + idleTap);

      final Path stylus = Path()
        ..moveTo(-4.0, -20.0)
        ..lineTo(4.0, -20.0)
        ..lineTo(4.0, 14.0)
        ..lineTo(0.0, 24.0)
        ..lineTo(-4.0, 14.0)
        ..close();
      canvas.drawPath(stylus, _fillPaint(Colors.white));
      canvas.drawPath(stylus, _strokePaint(3.5));
      canvas.restore();
    }

    canvas.restore();
    canvas.restore();
  }

  void _drawHead(Canvas canvas, double bobY) {
    final double headTilt = (isProcessing && completeT < 0.5)
        ? 0.05 * math.sin(processT * math.pi * 2.0)
        : 0.0;

    canvas.save();
    canvas.translate(500.0, 470.0 + bobY * 1.15);
    canvas.rotate(headTilt);
    canvas.translate(-500.0, -470.0);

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

    final bool happyEyes = completeT > 0.5;
    final double browRaise = happyEyes ? -8.0 : 0.0;
    _drawEyebrow(canvas, center: Offset(426.0, 274.0 + browRaise), angle: -0.22);
    _drawEyebrow(canvas, center: Offset(574.0, 274.0 + browRaise), angle: 0.22);

    const Offset leftEyeCenter = Offset(425.0, 355.0);
    const Offset rightEyeCenter = Offset(575.0, 355.0);

    final Offset pupilOffset = (isProcessing && !happyEyes)
        ? Offset(
            6.0 * math.cos(processT * math.pi * 2.0),
            -4.0 + 4.0 * math.sin(processT * math.pi * 2.0),
          )
        : Offset.zero;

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
    _drawBeak(canvas, happyEyes);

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

  void _drawBeak(Canvas canvas, bool isHappy) {
    final double mouthOpen = isHappy ? 8.0 : 0.0;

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

  void _drawForegroundEffects(Canvas canvas, double bobY) {
    canvas.save();
    canvas.translate(0.0, bobY);

    // Tap burst sparks around the device[cite: 4]
    if (tapT > 0.01) {
      final double alpha = (1.0 - tapT).clamp(0.0, 1.0);
      final double radius = 25.0 + tapT * 45.0;
      const Offset origin = Offset(580.0, 595.0);

      for (int i = 0; i < 5; i++) {
        final double angle = -math.pi * 0.85 + (i * math.pi * 0.35);
        final Offset pos = origin + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
        canvas.drawCircle(
          pos,
          4.0 * alpha,
          _fillPaint(_aiCyan.withValues(alpha: alpha)),
        );
      }
    }

    // Completion celebration burst[cite: 4]
    if (completeT > 0.1) {
      final double burstProgress = ((completeT - 0.1) / 0.9).clamp(0.0, 1.0);
      final double alpha = math.sin(burstProgress * math.pi);
      const Offset center = Offset(568.0, 608.0);

      for (int i = 0; i < 8; i++) {
        final double angle = (i * math.pi * 2.0 / 8.0) + (burstProgress * 0.5);
        final double dist = 50.0 + burstProgress * 70.0;
        final Offset sparkPos = center + Offset(math.cos(angle) * dist, math.sin(angle) * dist);
        canvas.drawCircle(
          sparkPos,
          5.0 * alpha,
          _fillPaint(
            i % 2 == 0
                ? _successGreen.withValues(alpha: alpha)
                : secondaryColor.withValues(alpha: alpha),
          ),
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OwlMascotPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.idleT != idleT ||
        oldDelegate.blinkT != blinkT ||
        oldDelegate.processT != processT ||
        oldDelegate.completeT != completeT ||
        oldDelegate.tapT != tapT ||
        oldDelegate.isProcessing != isProcessing;
  }
}

/// Demo screen for previewing background AI processing, completion, and tap sparks[cite: 4].
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key});

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  final GlobalKey<UniversityMascotWidgetState> _mascotKey = GlobalKey();
  bool _isProcessing = true;
  bool _isComplete = false;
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
          'AI Operation Mascot',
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
                  isProcessing: _isProcessing,
                  isComplete: _isComplete,
                  primaryColor: const Color(0xFFFFFFFF),
                  secondaryColor: const Color(0xFFFF7A1A),
                  outlineColor: const Color(0xFF2B343B),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tap the mascot to trigger device sparks',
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
                  FilledButton.icon(
                    onPressed: () => setState(() {
                      _isProcessing = true;
                      _isComplete = false;
                    }),
                    style: FilledButton.styleFrom(
                      backgroundColor: _isProcessing && !_isComplete
                          ? const Color(0xFFFF7A1A)
                          : const Color(0xFF2B343B),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: const Text('Processing'),
                  ),
                  FilledButton.icon(
                    onPressed: () => setState(() {
                      _isComplete = !_isComplete;
                    }),
                    style: FilledButton.styleFrom(
                      backgroundColor: _isComplete
                          ? const Color(0xFF2EC4B6)
                          : const Color(0xFF2B343B),
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: Text(_isComplete ? 'Completed' : 'Mark Complete'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _mascotKey.currentState?.triggerTapSpark(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2B343B),
                    ),
                    icon: const Icon(Icons.touch_app_rounded, size: 18),
                    label: const Text('Tap Spark'),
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