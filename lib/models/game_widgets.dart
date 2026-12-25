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
        // Подпрыгивание при броске (дуга вверх-вниз)
        final double bounceY = -12.0 * (4 * t * (1 - t));
        final double scale = 1.0 + 0.18 * (4 * t * (1 - t));

        // 3D-вращение по трём осям: X, Y и Z (полный оборот 2*pi = 6.2832 рад)
        final double rotX = t * 6.2832;
        final double rotY = t * 6.2832 * dir;
        final double rotZ = t * 6.2832 * dir;

        // Вычисляем соседнюю грань, которая видна при повороте куба
        final int sideVal = ((widget.val + widget.seedOffset + 1) % 6) + 1;

        final Matrix4 matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0025) // Перспектива для настоящего 3D-эффекта
          ..translateByDouble(0.0, bounceY, 0.0, 1.0)
          ..scaleByDouble(scale, scale, 1.0, 1.0)
          ..rotateX(rotX)
          ..rotateY(rotY)
          ..rotateZ(rotZ);

        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                // Объёмная 3D-толщина (нижняя грань куба)
                const BoxShadow(
                  color: Color(0xFF64748B),
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
                // Тень на стол под подпрыгивающим кубиком
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 8 + (bounceY.abs() * 0.6),
                  offset: Offset(0, 7 + bounceY.abs() * 0.5),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Боковая 3D-грань, проявляющаяся в момент вращения
                if (widget.isRollingDice)
                  Transform.translate(
                    offset: Offset(4 * dir, 3),
                    child: _buildFace(sideVal, isSide: true),
                  ),
                // Основная передняя грань
                _buildFace(widget.val),
              ],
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
