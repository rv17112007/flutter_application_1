import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'game_enums.dart';

class AnimatedChanceIcon extends StatefulWidget {
  final String? imagePath;
  const AnimatedChanceIcon({super.key, this.imagePath});

  @override
  State<AnimatedChanceIcon> createState() => _AnimatedChanceIconState();
}

class _AnimatedChanceIconState extends State<AnimatedChanceIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double angleY = (t - 0.5) * 0.55;
        final double liftY = (t - 0.5) * -4.0;
        final double scale = 0.96 + (t * 0.08);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.003)
            ..multiply(Matrix4.translationValues(0.0, liftY, 0.0))
            ..rotateY(angleY)
            ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
          child: child,
        );
      },
      child: Container(
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFD54F),
              Color(0xFFFF8F00),
              Color(0xFFE65100),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.deepOrange.withValues(alpha: 0.45),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: widget.imagePath != null
              ? Transform.scale(
                  scale: 1.04,
                  child: Image.asset(
                    widget.imagePath!,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                )
              : const Center(
                  child: Text(
                    '?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          color: Color(0xFFBF360C),
                          offset: Offset(1.5, 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class AnimatedGoToJailIcon extends StatefulWidget {
  final String? imagePath;
  const AnimatedGoToJailIcon({super.key, this.imagePath});

  @override
  State<AnimatedGoToJailIcon> createState() => _AnimatedGoToJailIconState();
}

class _AnimatedGoToJailIconState extends State<AnimatedGoToJailIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double tiltZ = sin(_controller.value * pi * 2) * 0.08;
        final double scale = 0.96 + (t * 0.07);
        final Color sirenColor = Color.lerp(
          const Color(0xFFD32F2F),
          const Color(0xFF1565C0),
          t,
        )!;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.003)
            ..rotateZ(tiltZ)
            ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
          child: Container(
            margin: EdgeInsets.zero,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  sirenColor.withValues(alpha: 0.85),
                  const Color(0xFF1A237E),
                  const Color(0xFF0D1333),
                ],
              ),
              border: Border.all(
                color: Color.lerp(Colors.redAccent, Colors.lightBlueAccent, t)!,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: sirenColor.withValues(alpha: 0.65),
                  blurRadius: 7,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: widget.imagePath != null
            ? Transform.scale(
                scale: 1.32,
                child: Image.asset(
                  widget.imagePath!,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
              )
            : const Center(
                child: Icon(
                  Icons.local_police_rounded,
                  color: Colors.amberAccent,
                  size: 28,
                ),
              ),
      ),
    );
  }
}

class AnimatedStartIcon extends StatefulWidget {
  const AnimatedStartIcon({super.key});

  @override
  State<AnimatedStartIcon> createState() => _AnimatedStartIconState();
}

class _AnimatedStartIconState extends State<AnimatedStartIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double shiftX = (t - 0.5) * 5.0;

        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF66BB6A),
                Color(0xFF2E7D32),
                Color(0xFF1B5E20),
              ],
            ),
            border: Border.all(color: Colors.amberAccent, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.45),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tr('СТАРТ', 'GO'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.8,
                      height: 1.0,
                      shadows: [
                        Shadow(color: Colors.black54, offset: Offset(1, 1), blurRadius: 2),
                      ],
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(-shiftX - 11, 0),
                    child: RotatedBox(
                      quarterTurns: 2,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.double_arrow_rounded,
                            color: Colors.amberAccent,
                            size: 26,
                          ),
                          Transform.translate(
                            offset: const Offset(-11, 0),
                            child: const Icon(
                              Icons.double_arrow_rounded,
                              color: Colors.amberAccent,
                              size: 26,
                            ),
                          ),
                          Transform.translate(
                            offset: const Offset(-22, 0),
                            child: const Icon(
                              Icons.double_arrow_rounded,
                              color: Colors.amberAccent,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    '+200',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: Colors.amberAccent,
                      height: 1.0,
                      shadows: [
                        Shadow(color: Colors.black54, offset: Offset(1, 1), blurRadius: 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AnimatedParkingIcon extends StatefulWidget {
  const AnimatedParkingIcon({super.key});

  @override
  State<AnimatedParkingIcon> createState() => _AnimatedParkingIconState();
}

class _AnimatedParkingIconState extends State<AnimatedParkingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_controller.value);
        final double scale = 0.96 + (t * 0.08);
        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF42A5F5),
                Color(0xFF1565C0),
                Color(0xFF0D47A1),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.45),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: scale,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, offset: Offset(1, 2), blurRadius: 2),
                        ],
                      ),
                      child: const Text(
                        'P',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1565C0),
                          height: 1.05,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tr('ПАРКОВКА', 'PARKING'),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.4,
                      shadows: [
                        Shadow(color: Colors.black54, offset: Offset(1, 1), blurRadius: 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
class AnimatedTaxIcon extends StatefulWidget {
final String title;
const AnimatedTaxIcon({super.key, required this.title});
@override
State createState() => _AnimatedTaxIconState();
}
class _AnimatedTaxIconState extends State<AnimatedTaxIcon>
with SingleTickerProviderStateMixin {
late final AnimationController _controller;
@override
void initState() {
super.initState();
_controller = AnimationController(
vsync: this,
duration: const Duration(milliseconds: 2000),
)..repeat(reverse: true);
}
@override
void dispose() {
_controller.dispose();
super.dispose();
}
@override
Widget build(BuildContext context) {
final String amount = widget.title.contains('200') ? '-200' : '-100';
return AnimatedBuilder(
animation: _controller,
builder: (context, child) {
final double t = Curves.easeInOut.transform(_controller.value);
final double angleY = (t - 0.5) * 0.45;
return Container(
width: double.infinity,
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(5),
gradient: const LinearGradient(
begin: Alignment.topLeft,
end: Alignment.bottomRight,
colors: [
Color(0xFFEF5350),
Color(0xFFC62828),
Color(0xFF8E0000),
],
),
border: Border.all(color: Colors.amber.shade200, width: 1.2),
boxShadow: [
BoxShadow(
color: Colors.red.withValues(alpha: 0.4),
blurRadius: 5,
offset: const Offset(0, 2),
),
],
),
child: FittedBox(
fit: BoxFit.scaleDown,
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
child: Column(
mainAxisSize: MainAxisSize.min,
mainAxisAlignment: MainAxisAlignment.center,
children: [
Transform(
alignment: Alignment.center,
transform: Matrix4.identity()
..setEntry(3, 2, 0.003)
..rotateY(angleY),
child: const Icon(
Icons.monetization_on_rounded,
color: Colors.amberAccent,
size: 20,
),
),
Text(
tr('НАЛОГ', 'Tax'),
style: const TextStyle(
fontSize: 12.5,
fontWeight: FontWeight.w900,
color: Colors.white,
height: 1.05,
),
),
Text(
amount,
style: const TextStyle(
fontSize: 16.5,
fontWeight: FontWeight.w800,
color: Colors.amberAccent,
height: 1.05,
),
),
],
),
),
),
);
},
);
}
}
class AnimatedJailIcon extends StatefulWidget {
final String? imagePath;
final bool hasPrisoners;
const AnimatedJailIcon({super.key, this.imagePath, required this.hasPrisoners});
@override
State createState() => _AnimatedJailIconState();
}
class _AnimatedJailIconState extends State<AnimatedJailIcon>
with SingleTickerProviderStateMixin {
late final AnimationController _controller;
@override
void initState() {
super.initState();
_controller = AnimationController(
vsync: this,
duration: const Duration(milliseconds: 1900),
)..repeat(reverse: true);
}
@override
void dispose() {
_controller.dispose();
super.dispose();
}
@override
Widget build(BuildContext context) {
return AnimatedBuilder(
animation: _controller,
builder: (context, child) {
final double t = Curves.easeInOut.transform(_controller.value);
final double scale = 0.97 + (t * 0.06);
final Color borderColor = widget.hasPrisoners
? Color.lerp(Colors.amberAccent, Colors.redAccent, t)!
: const Color(0xFF90CAF9);
return Transform(
alignment: Alignment.center,
transform: Matrix4.identity()
..setEntry(3, 2, 0.003)
..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
child: Container(
width: double.infinity,
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(5),
gradient: LinearGradient(
begin: Alignment.topLeft,
end: Alignment.bottomRight,
colors: widget.hasPrisoners
? [
const Color(0xFFE65100),
const Color(0xFF4527A0),
const Color(0xFF1A237E),
]
: [
const Color(0xFF546E7A),
const Color(0xFF263238),
const Color(0xFF102027),
],
),
border: Border.all(
color: borderColor,
width: widget.hasPrisoners ? 1.6 : 1.2,
),
boxShadow: [
BoxShadow(
color: borderColor.withValues(alpha: widget.hasPrisoners ? 0.6 : 0.35),
blurRadius: widget.hasPrisoners ? 7 : 4,
offset: const Offset(0, 2),
),
],
),
child: child,
),
);
},
child: ClipRRect(
borderRadius: BorderRadius.circular(5),
child: widget.imagePath != null
? Transform.scale(
scale: 1.15,
child: Image.asset(
widget.imagePath!,
fit: BoxFit.fill,
width: double.infinity,
height: double.infinity,
),
)
: const Center(
child: Icon(Icons.grid_on_rounded, color: Colors.white70, size: 22),
),
),
);
}
}