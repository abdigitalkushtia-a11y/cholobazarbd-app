import 'package:flutter/material.dart';

import 'ui.dart';

/// Cholo Bazar BD-র লোগো চিহ্ন: সবুজ গোল-কোনা বর্গের ভেতরে সাদা "C"।
/// "C"-টা আসলে একটা রাস্তা: নিচের বিন্দু থেকে যাত্রা শুরু, ওপরের পিনে গন্তব্য।
class CholoBazarBDMark extends StatelessWidget {
  const CholoBazarBDMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cholo Bazar BD',
      child: SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _MarkPainter()),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;

    // সবুজ পটভূমি, ওপর থেকে নিচে হালকা ঢাল
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(s * 0.28)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF12A07B), kGreen],
        ).createShader(rect),
    );

    final white = Paint()..color = Colors.white;
    Offset p(double x, double y) => Offset(s * x, s * y);

    // C-এর বাঁক (রাস্তা): নিচের ডান দিক থেকে শুরু, বাঁ দিক ঘুরে ওপরের ডানে শেষ
    canvas.drawArc(
      Rect.fromCircle(center: p(0.48, 0.54), radius: s * 0.24),
      0.25 * 3.14159, // ৪৫°
      1.5 * 3.14159, // ২৭০° ঘোরা
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.10
        ..strokeCap = StrokeCap.round,
    );

    // যাত্রা শুরুর বিন্দু (রাস্তার নিচের মাথার পাশে)
    canvas.drawCircle(p(0.77, 0.71), s * 0.05, white);

    // গন্তব্যের পিন (রাস্তার ওপরের মাথায়)
    final head = p(0.67, 0.25);
    final pin = Path()
      ..addOval(Rect.fromCircle(center: head, radius: s * 0.12))
      ..moveTo(s * 0.575, s * 0.31)
      ..lineTo(s * 0.67, s * 0.43)
      ..lineTo(s * 0.765, s * 0.31)
      ..close();
    canvas.drawPath(pin, white);
    canvas.drawCircle(head, s * 0.05, Paint()..color = kGreen);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// লোগো চিহ্ন + "Cholo Bazar BD" লেখা পাশাপাশি
class CholoBazarBDWordmark extends StatelessWidget {
  const CholoBazarBDWordmark({super.key, this.size = 32, this.dark = false});
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CholoBazarBDMark(size: size),
        SizedBox(width: size * 0.3),
        Flexible(
          child: Text(
            'Cholo Bazar BD',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: kFont,
              fontSize: size * 0.72,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.3,
              color: dark ? Colors.white : kInk,
            ),
          ),
        ),
      ],
    );
  }
}
