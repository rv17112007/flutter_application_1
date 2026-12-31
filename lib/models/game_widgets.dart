import 'dart:math';
import 'package:material_ui/material_ui.dart';

class DiceBoxWidget extends StatefulWidget {
  final int val;
  final int seedOffset;
  final bool isRollingDice;

  const DiceBoxWidget({
    super.key,
    required this.val,
    required this.seedOffset,
    required this.isRollingDice,
  });

  @override
  State<DiceBoxWidget> createState() => _DiceBoxWidgetState();
}

class _DiceBoxWidgetState extends State<DiceBoxWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.isRollingDice) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant DiceBoxWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRollingDice && !oldWidget.isRollingDice) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _buildFace(int faceVal, {bool isSide = false}) {
    final Map<int, List<int>> pipMap = {
      1: List.of([4]),
      2: List.of([2, 6]),
      3: List.of([2, 4, 6]),
      4: List.of([0, 2, 6, 8]),
      5: List.of([0, 2, 4, 6, 8]),
      6: List.of([0, 2, 3, 5, 6, 8]),
    };
    final activePips = pipMap[faceVal] ?? List.of([4]);
    final bool isRed = faceVal == 1 || faceVal == 6;

    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isSide
              ? const [
                  Color(0xFFD5DCE4),
                  Color(0xFFB4C0CC),
                  Color(0xFF94A3B8),
                ]
              : const [
                  Color(0xFFFFFFFF),
                  Color(0xFFF1F5F9),
                  Color(0xFFCBD5E1),
                ],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(
          color: isSide ? Colors.white60 : Colors.white,
          width: 1.5,
        ),
      ),
      child: GridView.builder(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
        ),
        itemCount: 9,
        itemBuilder: (_, idx) {
          if (!activePips.contains(idx)) return const SizedBox.shrink();
          return Center(
            child: Container(
              width: 8.5,
              height: 8.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isRed ? const Color(0xFFD32F2F) : const Color(0xFF1E293B),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 1,
                    offset: Offset(0, 0.8),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double dir = widget.seedOffset == 0 ? 1.0 : -1.0;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final double t = Curves.easeOutCubic.transform(_ctrl.value);
        final double bounceY = -12.0 * (4 * t * (1 - t));
        final double scale = 1.0 + 0.18 * (4 * t * (1 - t));
        final double rotZ = t * 6.2832 * dir;
        final int sideVal = ((widget.val + widget.seedOffset + 1) % 6) + 1;

        return Transform.translate(
          offset: Offset(0, bounceY),
          child: Transform.scale(
            scale: scale,
            child: Transform.rotate(
              angle: rotZ,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    const BoxShadow(
                      color: Color(0xFF64748B),
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 8 + (bounceY.abs() * 0.6),
                      offset: Offset(0, 7 + bounceY.abs() * 0.5),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    if (widget.isRollingDice)
                      Transform.translate(
                        offset: Offset(4 * dir, 3),
                        child: _buildFace(sideVal, isSide: true),
                      ),
                    _buildFace(widget.val),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PlayerTokenWidget extends StatefulWidget {
  final Color baseColor;
  final double size;
  final bool isMoving;
  final bool isActive;
  final bool isPreparing;
  final String label;

  const PlayerTokenWidget({
    super.key,
    required this.baseColor,
    required this.size,
    required this.isMoving,
    required this.isActive,
    required this.isPreparing,
    required this.label,
  });

  @override
  State<PlayerTokenWidget> createState() => _PlayerTokenWidgetState();
}

class _PlayerTokenWidgetState extends State<PlayerTokenWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blinkCtrl;

  @override
  void initState() {
    super.initState();
    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    if (widget.isActive && !widget.isMoving) {
      _blinkCtrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PlayerTokenWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool shouldBlink = widget.isActive && !widget.isMoving;
    if (shouldBlink && !_blinkCtrl.isAnimating) {
      _blinkCtrl.repeat(reverse: true);
    } else if (!shouldBlink && _blinkCtrl.isAnimating) {
      _blinkCtrl.stop();
      _blinkCtrl.reset();
    }
  }

  @override
  void dispose() {
    _blinkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HSLColor hsl = HSLColor.fromColor(widget.baseColor);
    final Color lightShade =
        hsl.withLightness((hsl.lightness + 0.25).clamp(0.0, 1.0)).toColor();
    final Color darkShade =
        hsl.withLightness((hsl.lightness - 0.25).clamp(0.0, 1.0)).toColor();

    return AnimatedBuilder(
      animation: _blinkCtrl,
      builder: (context, child) {
        final double glow =
            (widget.isActive && !widget.isMoving) ? _blinkCtrl.value : 0.0;
        final double bounceY = widget.isPreparing
            ? -7.0
            : ((widget.isActive && !widget.isMoving) ? -5.0 * glow : 0.0);

        return Transform.translate(
          offset: Offset(0, bounceY),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.35),
                radius: 0.9,
                colors: [
                  lightShade,
                  widget.baseColor,
                  darkShade,
                ],
              ),
              border: Border.all(
                color: widget.isActive
                    ? Color.lerp(Colors.white, Colors.amberAccent, glow)!
                    : Colors.white,
                width: widget.isActive ? (1.8 + 1.0 * glow) : 1.5,
              ),
              boxShadow: [
                if (widget.isActive)
                  BoxShadow(
                    color: Colors.amberAccent.withValues(alpha: 0.35 + 0.65 * glow),
                    blurRadius: 4 + 8 * glow,
                    spreadRadius: 0.5 + 2.0 * glow,
                  ),
                const BoxShadow(
                  color: Colors.black54,
                  blurRadius: 3,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            widget.label,
            maxLines: 1,
            style: TextStyle(
              fontSize: widget.size * 0.36,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.3,
              height: 1.0,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// единая кнопка ЗАКРЫТЬ я всех окон
class GoldActionButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool autofocus;
  final List<Color> gradientColors;

  const GoldActionButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.autofocus = true,
    this.gradientColors = const [Color(0xFF00897B), Color(0xFF00BFA5)],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(colors: gradientColors),
        border: Border.all(color: Colors.amberAccent, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.amberAccent.withValues(alpha: 0.45),
            blurRadius: 12,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: gradientColors.last.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ElevatedButton(
        autofocus: autofocus,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            color: Colors.white,
            shadows: [
              Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1)),
            ],
          ),
        ),
      ),
    );
  }
}
class TokenFlyAnimator {
  static Future<void> flyToTile({
    required BuildContext context,
    required GlobalKey boardKey,
    required int gridCols,
    required int gridRows,
    required int startRow,
    required int startCol,
    required int endRow,
    required int endCol,
    required Color baseColor,
    required String label,
    Duration duration = const Duration(milliseconds: 1050),
  }) async {
    final boardBox = boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (boardBox == null) return;

    final Offset boardTopLeft = boardBox.localToGlobal(Offset.zero);
    final double cellW = boardBox.size.width / gridCols;
    final double cellH = boardBox.size.height / gridRows;

    final Offset startCenter = Offset(
      boardTopLeft.dx + (startCol + 0.5) * cellW,
      boardTopLeft.dy + (startRow + 0.5) * cellH,
    );
    final Offset endCenter = Offset(
      boardTopLeft.dx + (endCol + 0.5) * cellW,
      boardTopLeft.dy + (endRow + 0.5) * cellH,
    );

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingTokenOverlay(
        baseColor: baseColor,
        label: label,
        start: startCenter,
        end: endCenter,
        duration: duration,
        onComplete: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );

    Overlay.of(context).insert(entry);
    await Future.delayed(duration);
  }
}

class _FlyingTokenOverlay extends StatefulWidget {
  final Color baseColor;
  final String label;
  final Offset start;
  final Offset end;
  final Duration duration;
  final VoidCallback onComplete;

  const _FlyingTokenOverlay({
    required this.baseColor,
    required this.label,
    required this.start,
    required this.end,
    required this.duration,
    required this.onComplete,
  });

  @override
  State<_FlyingTokenOverlay> createState() => _FlyingTokenOverlayState();
}

class _FlyingTokenOverlayState extends State<_FlyingTokenOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..forward().whenComplete(widget.onComplete);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double size = 34.0;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final double t = Curves.easeInOutCubic.transform(_ctrl.value);
          final double arcY = -65.0 * sin(t * pi);
          final Offset pos = Offset.lerp(widget.start, widget.end, t)! + Offset(0, arcY);
          final double scale = 1.0 + 2.0 * sin(t * pi); // Было 0.55 -> теперь плавно до 3.0 и обратно к 1.0

          return Stack(
            children: [
              Positioned(
                left: pos.dx - size / 2,
                top: pos.dy - size / 2,
                child: Transform.scale(
                  scale: scale,
                  child: PlayerTokenWidget(
                    baseColor: widget.baseColor,
                    size: size,
                    isMoving: true,
                    isActive: true,
                    isPreparing: false,
                    label: widget.label,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}