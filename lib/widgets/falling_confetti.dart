import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class FallingConfetti extends StatefulWidget {
  const FallingConfetti({super.key});

  @override
  State<FallingConfetti> createState() => _FallingConfettiState();
}

class _FallingConfettiState extends State<FallingConfetti>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..forward();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _ConfettiPainter(_controller)),
  );
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> animation;

  _ConfettiPainter(this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final progress = animation.value;
    if (progress >= 1) return;
    const colors = [
      Color(0xFFFFE254),
      Color(0xFFAE75EA),
      Color(0xFF65D8AA),
      Color(0xFFECF9BD),
    ];
    final random = math.Random(42);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Three overlapping waves; each piece falls for 2.4–2.6 seconds.
    for (var i = 0; i < 72; i++) {
      final startX = random.nextDouble() * size.width;
      final startY = -12 - random.nextDouble() * 120;
      final delay = (i ~/ 24) * 0.6 + random.nextDouble() * 0.2;
      final duration = 2.4 + random.nextDouble() * 0.2;
      final fall = (progress * 4 - delay) / duration;
      final phase = random.nextDouble() * math.pi * 2;
      if (fall < 0 || fall >= 1) continue;
      final x = startX + math.sin(fall * math.pi * 2 + phase) * 18;
      final y = startY + (size.height + 20 - startY) * fall;
      paint.color = colors[i % colors.length];
      canvas.drawArc(
        Rect.fromLTWH(x, y, 7, 9),
        phase + fall * math.pi * 2,
        2,
        false,
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      animation != oldDelegate.animation;
}
