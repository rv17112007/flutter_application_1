import 'package:material_ui/material_ui.dart';

class DiceBoxWidget extends StatelessWidget {
  final int val;
  final int seedOffset;
  final bool isRollingDice;

  const DiceBoxWidget({
    super.key,
    required this.val,
    this.seedOffset = 0,
    required this.isRollingDice,
  });

  @override
  Widget build(BuildContext context) {
    final Map<int, List<int>> pipMap = {
      1: List.of([4]),
      2: List.of([2, 6]),
      3: List.of([2, 4, 6]),
      4: List.of([0, 2, 6, 8]),
      5: List.of([0, 2, 4, 6, 8]),
      6: List.of([0, 2, 3, 5, 6, 8]),
    };
    final activePips = pipMap[val] ?? List.of([4]);
    final bool isRed = val == 1 || val == 6;

    final double angle = isRollingDice
        ? ((val + seedOffset) % 2 == 0 ? 0.24 : -0.24)
        : 0.0;
    final double offsetY = isRollingDice ? -6.0 : 0.0;
    final double scale = isRollingDice ? 1.14 : 1.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOutBack,
      transformAlignment: Alignment.center,
      transform: Matrix4.identity()
        ..multiply(Matrix4.translationValues(0.0, offsetY, 0.0))
        ..rotateZ(angle)
        ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFE6E9EF),
            Color(0xFFC2C8D4),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        border: Border.all(
          color: isRollingDice ? Colors.amberAccent : Colors.white,
          width: isRollingDice ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isRollingDice
                ? Colors.amberAccent.withValues(alpha: 0.45)
                : Colors.black54,
            blurRadius: isRollingDice ? 12 : 6,
            offset: Offset(2, isRollingDice ? 8 : 4),
          ),
          const BoxShadow(
            color: Color(0xFF8C96A8),
            blurRadius: 0,
            offset: Offset(1.5, 2.5),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF4F6FA),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: 9,
          itemBuilder: (context, idx) {
            if (!activePips.contains(idx)) return const SizedBox.shrink();
            return Center(
              child: Container(
                width: 7.5,
                height: 7.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(0.3, 0.3),
                    colors: isRed
                        ? [const Color(0xFFFF5252), const Color(0xFF9E0000)]
                        : [const Color(0xFF455A64), const Color(0xFF101820)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.white,
                      blurRadius: 1,
                      offset: Offset(0.5, 0.5),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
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
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _pulseAnim = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
    if (widget.isActive && !widget.isMoving) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PlayerTokenWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool shouldPulse = widget.isActive && !widget.isMoving;
    if (shouldPulse && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!shouldPulse && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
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
      animation: _pulseAnim,
      builder: (context, child) {
        final double activeBounce =
            (widget.isActive && !widget.isMoving) ? -6.5 * _pulseAnim.value : 0.0;
        final double activeScale =
            (widget.isActive && !widget.isMoving) ? 1.0 + 0.66 * _pulseAnim.value : 1.0;

        final double currentScale = widget.isMoving
            ? 2.1
            : (widget.isPreparing ? 1.35 : activeScale);
        final double liftOffset = widget.isMoving
            ? -12.0
            : (widget.isPreparing ? -5.0 : activeBounce);

        return AnimatedContainer(
          duration: Duration(milliseconds: widget.isActive ? 80 : 140),
          curve: Curves.easeOutBack,
          transform: Matrix4.translationValues(0, liftOffset, 0),
          child: AnimatedScale(
            scale: currentScale,
            duration: Duration(milliseconds: widget.isActive ? 80 : 140),
            curve: Curves.easeOutBack,
            child: child,
          ),
        );
      },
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
            color: widget.isActive ? Colors.amberAccent : Colors.white,
            width: widget.isActive ? 2.2 : 1.5,
          ),
          boxShadow: [
            if (widget.isActive)
              BoxShadow(
                color: Colors.amberAccent.withValues(alpha: 0.85),
                blurRadius: 8,
                spreadRadius: 1.5,
              ),
            const BoxShadow(
              color: Colors.black54,
              blurRadius: 3,
              offset: Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          widget.label,
          style: TextStyle(
            color: Colors.white,
            fontSize: widget.size * 0.45,
            fontWeight: FontWeight.w900,
            shadows: const [
              Shadow(color: Colors.black87, blurRadius: 2),
            ],
          ),
        ),
      ),
    );
  }
}
