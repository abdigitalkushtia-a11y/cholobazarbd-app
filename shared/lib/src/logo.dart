import 'package:flutter/material.dart';

import 'ui.dart';

/// Jatriqo-র লোগো চিহ্ন: সবুজ গোল-কোনা বর্গের ভেতরে সাদা "J"।
/// "J"-টা আসলে একটা রাস্তা: নিচের বিন্দু থেকে যাত্রা শুরু, ওপরের পিনে গন্তব্য।
class JatriqoMark extends StatelessWidget {
  const JatriqoMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Jatriqo',
      child: SizedBox.square(dimension: size, child: const CustomPaint(painter: _MarkPainter())),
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

    // J-এর দণ্ড আর নিচের বাঁক (রাস্তা)
    final road = Path()
      ..moveTo(s * 0.61, s * 0.40)
      ..lineTo(s * 0.61, s * 0.58)
      ..arcToPoint(p(0.35, 0.58), radius: Radius.circular(s * 0.13), clockwise: true);
    canvas.drawPath(
      road,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.105
        ..strokeCap = StrokeCap.round,
    );

    // যাত্রা শুরুর বিন্দু
    canvas.drawCircle(p(0.35, 0.43), s * 0.052, white);

    // গন্তব্যের পিন (J-এর মাথা)
    final head = p(0.61, 0.29);
    final pin = Path()
      ..addOval(Rect.fromCircle(center: head, radius: s * 0.135))
      ..moveTo(s * 0.505, s * 0.35)
      ..lineTo(s * 0.61, s * 0.47)
      ..lineTo(s * 0.715, s * 0.35)
      ..close();
    canvas.drawPath(pin, white);
    canvas.drawCircle(head, s * 0.05, Paint()..color = kGreen);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// লোগো চিহ্ন + "Jatriqo" লেখা পাশাপাশি
class JatriqoWordmark extends StatelessWidget {
  const JatriqoWordmark({super.key, this.size = 32, this.dark = false});
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        JatriqoMark(size: size),
        SizedBox(width: size * 0.3),
        Text(
          'Jatriqo',
          style: TextStyle(
            fontFamily: kFont,
            fontSize: size * 0.72,
            fontWeight: FontWeight.w700,
            height: 1.1,
            letterSpacing: -0.3,
            color: dark ? Colors.white : kInk,
          ),
        ),
      ],
    );
  }
}
