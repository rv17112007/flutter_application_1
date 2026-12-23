import 'dart:math';
import 'package:material_ui/material_ui.dart';

class FireworksOverlay extends StatefulWidget {
  final VoidCallback onComplete;
  const FireworksOverlay({super.key, required this.onComplete});

  @override
  State<FireworksOverlay> createState() => _FireworksOverlayState();
}

class _FireworksOverlayState extends State<FireworksOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_FireworkSpark> _sparks;

  @override
  void initState() {
    super.initState();
    final rnd = Random();
    final palette = [
      Colors.amberAccent,
      Colors.orangeAccent,
      Colors.cyanAccent,
      Colors.pinkAccent,
      Colors.lightGreenAccent,
      Colors.yellow,
    ];

    final centers = [
      const Offset(0.32, 0.35),
      const Offset(0.68, 0.32),
      const Offset(0.50, 0.48),
    ];

    _sparks = [];
    for (int b = 0; b < centers.length; b++) {
      final delay = b * 0.16;
      for (int i = 0; i < 36; i++) {
        final angle = (2 * pi * i) / 36 + (rnd.nextDouble() - 0.5) * 0.18;
        final speed = 90.0 + rnd.nextDouble() * 140.0;
        _sparks.add(_FireworkSpark(
          origin: centers[b],
          angle: angle,
          speed: speed,
          delay: delay,
          size: 3.0 + rnd.nextDouble() * 3.5,
          color: palette[rnd.nextInt(palette.length)],
        ));
      }
    }

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..forward().whenComplete(widget.onComplete);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _FireworksPainter(
              progress: _controller.value,
              sparks: _sparks,
            ),
          );
        },
      ),
    );
  }
}

class _FireworkSpark {
  final Offset origin;
  final double angle;
  final double speed;
  final double delay;
  final double size;
  final Color color;

  _FireworkSpark({
    required this.origin,
    required this.angle,
    required this.speed,
    required this.delay,
    required this.size,
    required this.color,
  });
}

class _FireworksPainter extends CustomPainter {
  final double progress;
  final List<_FireworkSpark> sparks;

  _FireworksPainter({required this.progress, required this.sparks});

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in sparks) {
      if (progress < s.delay) continue;
      final localT = ((progress - s.delay) / (1.0 - s.delay)).clamp(0.0, 1.0);
      final ease = Curves.easeOutCubic.transform(localT);

      final cx = s.origin.dx * size.width;
      final cy = s.origin.dy * size.height;

      final dx = cos(s.angle) * s.speed * ease;
      final dy = sin(s.angle) * s.speed * ease + (localT * localT * 75.0);

      final alpha = (1.0 - localT).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = s.color.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(cx + dx, cy + dy), s.size * (1.0 - localT * 0.4), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter oldDelegate) => true;
}
