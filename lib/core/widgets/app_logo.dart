import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Wallet mark. Drawn, so it is sharp at any size; tool/icon.svg is the same
/// drawing for the launcher icon.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(context.colors),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.p);
  final AppPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    RRect r(double x, double y, double w, double h, double c) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(c));
    canvas
      ..drawRRect(r(0, 0, 100, 100, 28), Paint()..color = p.surface)
      ..drawRRect(r(28, 24, 44, 26, 7), Paint()..color = p.accent)
      ..drawRRect(r(20, 34, 60, 42, 11), Paint()..color = p.income)
      ..drawRRect(r(58, 47, 26, 16, 8), Paint()..color = p.background)
      ..drawCircle(const Offset(67, 55), 3.4, Paint()..color = p.accent);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.p != p;
}
