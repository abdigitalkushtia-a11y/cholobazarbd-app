import 'package:flutter/material.dart';

import 'strings.dart';

/// লাইট, না ডার্ক। বদলালে পুরো স্ক্রিন নতুন করে আঁকতে হয় (main.dart-এ key দিয়ে করা)।
class Look {
  static bool dark = false;
}

Color _pick(int light, int dark) => Color(Look.dark ? dark : light);

/// রং। kGreen আর kDanger শুধু সাদা লেখার বাটনের ভরাট, দুই মোডেই এক। লেখা বা আইকনে kAccent আর kRed।
const kGreen = Color(0xFF0B7A5E);
const kDanger = Color(0xFFB3261E);
Color get kAccent => _pick(0xFF0B7A5E, 0xFF7FD3B5);
Color get kRed => _pick(0xFFB3261E, 0xFFF09595);
Color get kGreenLight => _pick(0xFFE6F3EE, 0xFF23423A);
Color get kInk => _pick(0xFF1D2B26, 0xFFF1F6F3);
Color get kMuted => _pick(0xFF5B6B65, 0xFFA9B8B2);
Color get kGround => _pick(0xFFF4F6F3, 0xFF0F1F1A);
Color get kCard => _pick(0xFFFFFFFF, 0xFF1A2E28);
Color get kLine => _pick(0xFFD5DED8, 0xFF2F4B42);
Color get kMapGround => _pick(0xFFE8EDE6, 0xFF17302A);
Color get kAmberInk => _pick(0xFF8A5A00, 0xFFFFD98A);
Color get kAmberBack => _pick(0xFFFFF4D6, 0xFF3A3315);
Color get kRedBack => _pick(0xFFFDECEA, 0xFF40211E);

/// ছোট আইকনের রঙিন পেছন: ডার্কে একই রঙের হালকা আভা
Color tint(int light) => Look.dark ? Color.alphaBlend(Color(light).withValues(alpha: 0.16), kCard) : Color(light);

/// ফন্টটা shared অংশে রাখা, তাই নামের আগে package-এর ঠিকানা লাগে
const kFont = 'packages/cholobazarbd_shared/HindSiliguri';

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: kFont,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kGreen,
    brightness: Look.dark ? Brightness.dark : Brightness.light,
    primary: kAccent,
    surface: Look.dark ? kCard : kGround,
  ),
  scaffoldBackgroundColor: kGround,
  // সবুজ ভরাট বাটনে দুই মোডেই সাদা লেখা
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(backgroundColor: kGreen, foregroundColor: Colors.white),
  ),
);

/// নিচে ছোট একটা বার্তা দেখায় (ডেমোতে যেসব কাজ আসলে হয় না, তার জন্য)
void showDemoNote(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: const TextStyle(fontFamily: kFont, fontSize: 15)),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
}

/// বড় সবুজ বাটন
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onTap, this.color = kGreen});
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, fontFamily: kFont),
        ),
        onPressed: onTap,
        child: Text(label),
      ),
    );
  }
}

/// সাদা কার্ড
class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.color, this.padding = 16});
  final Widget child;

  /// না দিলে কার্ডের রং
  final Color? color;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(color: color ?? kCard, borderRadius: BorderRadius.circular(16)),
      child: child,
    );
  }
}

/// নিচের সাদা শিট (ম্যাপের ওপর)
class BottomSheetBox extends StatelessWidget {
  const BottomSheetBox({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// ছোট গোল পেছনে যাওয়ার বাটন
class BackCircle extends StatelessWidget {
  const BackCircle({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kCard,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: S.back,
        icon: Icon(Icons.arrow_back, color: kInk),
        onPressed: onTap,
      ),
    );
  }
}

/// আঁকা ম্যাপ। ডেমোতে আসল ম্যাপের বদলে এটা দেখানো হয়।
class DemoMap extends StatelessWidget {
  const DemoMap(
      {super.key, this.showRoute = false, this.bike, this.label, this.nearbyBikes = false});
  final bool showRoute;
  final Offset? bike; // 0–1 অনুপাতে বাইকের অবস্থান
  final String? label;

  /// হোমে আশেপাশের কয়েকটা বাইক দেখানো
  final bool nearbyBikes;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _MapPainter(showRoute, bike, Look.dark, nearbyBikes, [S.mapRiver, S.mapArea1, S.mapArea2, S.mapArea3]),
          ),
        ),
        if (label != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 28,
            child: CardBox(
              padding: 12,
              child: Text(label!, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk)),
            ),
          ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.showRoute, this.bike, this.dark, this.nearbyBikes, this.labels);
  final bool showRoute;
  final Offset? bike;
  final bool dark;
  final bool nearbyBikes;
  final List<String> labels; // নদী, তারপর তিনটা এলাকার নাম

  void _label(Canvas canvas, String text, Offset at, {Color? color, double size = 11, bool italic = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: kFont,
          fontSize: size,
          fontWeight: FontWeight.w600,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          color: color ?? (dark ? const Color(0xFF6F8F85) : const Color(0xFF8A9A93)),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = dark ? const Color(0xFF17302A) : const Color(0xFFEEF1EC));

    // ছোট গলি
    final lane = Paint()
      ..color = dark ? const Color(0xFF1F3B33) : const Color(0xFFFAFBF9)
      ..strokeWidth = 4;
    for (var i = 1; i < 9; i++) {
      canvas.drawLine(Offset(w * i / 9, -10), Offset(w * i / 9 + w * 0.06, h * 0.7), lane);
    }
    for (var i = 1; i < 7; i++) {
      canvas.drawLine(Offset(-10, h * i / 9), Offset(w + 10, h * i / 9 + h * 0.03), lane);
    }

    // পার্ক ও মাঠ (গলির ওপরে, যাতে দাগ না দেখা যায়)
    final park = Paint()..color = dark ? const Color(0xFF1B3A31) : const Color(0xFFD8EBDD);
    canvas.drawRRect(RRect.fromLTRBR(w * 0.30, h * 0.08, w * 0.55, h * 0.25, const Radius.circular(10)), park);
    canvas.drawRRect(RRect.fromLTRBR(w * 0.76, h * 0.47, w * 0.97, h * 0.60, const Radius.circular(10)), park);

    // নদী (গড়াই)
    final river = Path()
      ..moveTo(-10, h * 0.80)
      ..cubicTo(w * 0.25, h * 0.70, w * 0.4, h * 0.92, w * 0.65, h * 0.77)
      ..cubicTo(w * 0.8, h * 0.68, w * 0.95, h * 0.72, w + 10, h * 0.69);
    canvas.drawPath(
      river,
      Paint()
        ..color = dark ? const Color(0xFF1F4A55) : const Color(0xFFB7D9EA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30,
    );
    canvas.drawRect(
      Rect.fromLTRB(-10, h * 0.86, w + 10, h + 10),
      Paint()..color = dark ? const Color(0xFF17302A) : const Color(0xFFEEF1EC),
    );

    // বড় রাস্তা: আগে হালকা কিনারা, তারপর সাদা রাস্তা
    void mainRoad(Offset a, Offset b, double width, {Color? fill}) {
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = dark ? const Color(0xFF12261F) : const Color(0xFFDCE3DD)
          ..strokeWidth = width + 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = fill ?? (dark ? const Color(0xFF24433A) : Colors.white)
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    mainRoad(Offset(w * 0.13, -10), Offset(w * 0.26, h + 10), 11);
    mainRoad(Offset(w * 0.62, -10), Offset(w * 0.72, h + 10), 9);
    mainRoad(Offset(-10, h * 0.58), Offset(w + 10, h * 0.54), 7);
    // প্রধান সড়ক, হালকা হলুদ
    mainRoad(Offset(-10, h * 0.34), Offset(w + 10, h * 0.43), 14,
        fill: dark ? const Color(0xFF2E4A3E) : const Color(0xFFFBE8B0));

    // জায়গার নাম
    if (labels.length >= 4) {
      _label(canvas, labels[0], Offset(w * 0.80, h * 0.635),
          color: dark ? const Color(0xFF4F8296) : const Color(0xFF5E93AD), italic: true);
      _label(canvas, labels[1], Offset(w * 0.43, h * 0.18));
      _label(canvas, labels[2], Offset(w * 0.86, h * 0.23));
      _label(canvas, labels[3], Offset(w * 0.45, h * 0.50));
    }

    // আশেপাশের বাইক
    if (nearbyBikes) {
      for (final b in const [Offset(0.40, 0.385), Offset(0.66, 0.28), Offset(0.19, 0.20), Offset(0.70, 0.55)]) {
        final c = Offset(w * b.dx, h * b.dy);
        canvas.drawCircle(c + const Offset(0, 2), 15, Paint()..color = const Color(0x22000000));
        canvas.drawCircle(c, 15, Paint()..color = Colors.white);
        final icon = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(Icons.two_wheeler.codePoint),
            style: TextStyle(fontFamily: Icons.two_wheeler.fontFamily, fontSize: 18, color: kGreen),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        icon.paint(canvas, c - Offset(icon.width / 2, icon.height / 2));
      }
    }

    final start = Offset(w * 0.23, h * 0.62);
    final end = Offset(w * 0.67, h * 0.22);

    if (showRoute) {
      final route = Path()
        ..moveTo(start.dx, start.dy)
        ..lineTo(w * 0.2, h * 0.38)
        ..lineTo(w * 0.655, h * 0.415)
        ..lineTo(end.dx, end.dy);
      canvas.drawPath(
        route,
        Paint()
          ..color = kGreen
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      final rect = Rect.fromCenter(center: end, width: 20, height: 20);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)), Paint()..color = kInk);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // আমার অবস্থান
    // হোমে নিচের প্যানেল ম্যাপের অর্ধেক ঢাকে, তাই নিজের অবস্থান একটু ওপরে
    final me = dark ? Offset(w * 0.5, h * 0.4) : (nearbyBikes ? Offset(w * 0.45, h * 0.30) : start);
    final meColor = dark ? const Color(0xFF7FD3B5) : kGreen;
    canvas.drawCircle(me, 26, Paint()..color = meColor.withValues(alpha: 0.18));
    canvas.drawCircle(me, 9, Paint()..color = meColor);
    canvas.drawCircle(
      me,
      9,
      Paint()
        ..color = dark ? kGround : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // চালকের বাইক
    if (bike != null) {
      final b = Offset(w * bike!.dx, h * bike!.dy);
      canvas.drawCircle(b, 15, Paint()..color = kInk);
      canvas.drawCircle(
        b,
        15,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(b, 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) =>
      old.showRoute != showRoute ||
      old.bike != bike ||
      old.dark != dark ||
      old.nearbyBikes != nearbyBikes ||
      old.labels.join() != labels.join();
}
