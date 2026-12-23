import 'package:latlong2/latlong.dart';

import 'geo.dart';

// রাইডের আসল পথ ছোট একটা লেখায় রাখা (Google-এর "encoded polyline" নিয়ম)।
// একই লেখা অ্যাডমিন প্যানেল (admin/lib/admin_ride_page.dart) পড়ে ম্যাপে আঁকে।

String encodeLine(List<LatLng> points) {
  final out = StringBuffer();
  var lastLat = 0, lastLng = 0;
  void put(int v) {
    v = v < 0 ? -2 * v - 1 : 2 * v;
    while (v >= 32) {
      out.writeCharCode(32 + v % 32 + 63);
      v ~/= 32;
    }
    out.writeCharCode(v + 63);
  }

  for (final p in points) {
    final lat = (p.latitude * 1e5).round(), lng = (p.longitude * 1e5).round();
    put(lat - lastLat);
    put(lng - lastLng);
    lastLat = lat;
    lastLng = lng;
  }
  return out.toString();
}

List<LatLng> decodeLine(String line) {
  final out = <LatLng>[];
  var i = 0, lat = 0, lng = 0;
  int? next() {
    var v = 0, unit = 1;
    while (i < line.length) {
      final b = line.codeUnitAt(i++) - 63;
      v += (b % 32) * unit;
      unit *= 32;
      if (b < 32) return v.isOdd ? -(v + 1) ~/ 2 : v ~/ 2;
    }
    return null;
  }

  while (i < line.length) {
    final a = next(), b = next();
    if (a == null || b == null) break;
    out.add(LatLng((lat += a) / 1e5, (lng += b) / 1e5));
  }
  return out;
}

/// চলতে থাকা রাইডের পথ
class RideTrack {
  final points = <LatLng>[];

  /// কম নড়াচড়া GPS-এর কাঁপুনি হতে পারে, তাই ২০ মিটার পর পর একটা বিন্দু।
  /// ৬০০০ বিন্দু = ১২০ কিমি, তার বেশি রাখা হয় না।
  void add(LatLng p) {
    if (points.length >= 6000) return;
    if (points.isEmpty || metersBetween(points.last, p) >= 20) points.add(p);
  }
}
