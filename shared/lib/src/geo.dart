import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'strings.dart';

// ম্যাপের কাজ (ধাপ ৩): নিজের লোকেশন, ঠিকানা খোঁজা, রুট।
//
// ঠিকানা খোঁজা, জায়গার নাম, রুট আর ম্যাপ: Barikoi। key না থাকলে, সীমা শেষ হলে বা উত্তর না এলে
// OpenStreetMap-এর ফ্রি সার্ভার (Photon, OSRM)। ফ্রি সার্ভারগুলো শুধু টেস্টের জন্য।
// পরে Google Maps-এ গেলে শুধু এই ফাইল আর map_view.dart বদলাতে হবে।

/// কুষ্টিয়া শহরের মাঝখান: লোকেশন না পেলে ম্যাপ এখানে খোলে
const kushtiaCenter = LatLng(23.9013, 89.1205);

/// ম্যাপের একটা জায়গা
class Place {
  const Place(this.point, this.title, [this.subtitle = '']);
  final LatLng point;
  final String title;
  final String subtitle;
}

/// দুই জায়গার মাঝের রাস্তা
class RouteInfo {
  const RouteInfo(this.points, this.meters, this.seconds);
  final List<LatLng> points;
  final double meters;
  final double seconds;

  /// এক দশমিক পর্যন্ত কিলোমিটার, যেমন 3.2
  double get km => max(0.1, (meters / 100).round() / 10);
  int get minutes => max(1, (seconds / 60).ceil());
}

enum GeoProblem { locationOff, denied, deniedForever, failed }

class GeoError implements Exception {
  const GeoError(this.problem);
  final GeoProblem problem;
}

double metersBetween(LatLng a, LatLng b) => const Distance().as(LengthUnit.Meter, a, b).toDouble();

abstract class GeoService {
  /// আসল ম্যাপের ছবি দেখাবে কি না (পরীক্ষায় না)
  bool get live;

  Future<LatLng> currentLocation();

  /// লোকেশন বন্ধ বা অনুমতি আটকানো থাকলে ফোনের সেটিং খোলে
  Future<void> openSettings(GeoProblem p);

  Future<List<Place>> search(String text, LatLng near);

  /// ম্যাপের বিন্দু থেকে জায়গার নাম
  Future<Place> placeAt(LatLng p);

  Future<RouteInfo> route(LatLng from, LatLng to);
}

class LiveGeoService implements GeoService {
  LiveGeoService({http.Client? client, String? barikoiKey})
      : _http = client ?? http.Client(),
        _barikoiKey = barikoiKey ?? const String.fromEnvironment('BARIKOI_API_KEY');

  final http.Client _http;

  /// কোডে থাকে না: GitHub Actions বানানোর সময় BARIKOI_API_KEY Secret থেকে ঢোকায়
  final String _barikoiKey;
  final _cache = <String, List<Place>>{};

  @override
  bool get live => true;

  Future<dynamic> _get(Uri url) async {
    final r = await _http
        .get(url, headers: kIsWeb ? null : const {'User-Agent': 'com.cholobazarbd.app'})
        .timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw const GeoError(GeoProblem.failed);
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  @override
  Future<LatLng> currentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw const GeoError(GeoProblem.locationOff);
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied) throw const GeoError(GeoProblem.denied);
    if (p == LocationPermission.deniedForever) throw const GeoError(GeoProblem.deniedForever);
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      throw const GeoError(GeoProblem.failed);
    }
  }

  @override
  Future<void> openSettings(GeoProblem p) async {
    if (p == GeoProblem.locationOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  @override
  Future<List<Place>> search(String text, LatLng near) async {
    final q = text.trim();
    final key = '${S.bangla}|$q';
    final saved = _cache[key];
    if (saved != null) return saved;
    var found = <Place>[];
    if (_barikoiKey.isNotEmpty) {
      try {
        found = await _barikoi(q, near);
      } catch (_) {
        // সীমা শেষ বা সংযোগ নেই: নিচে OpenStreetMap দিয়ে চেষ্টা
      }
    }
    if (found.isEmpty) found = await _photon(q, near);
    return _cache[key] = found;
  }

  /// Barikoi-র ঠিকানা: প্রথম অংশ নাম, বাকিটা এলাকা
  Place? _address(dynamic p, LatLng at) {
    if (p is! Map) return null;
    final bn = '${p['address_bn'] ?? ''}', en = '${p['address'] ?? ''}';
    final address = S.bangla && bn.isNotEmpty ? bn : (en.isNotEmpty ? en : bn);
    final parts = <String>{for (final s in address.split(',')) if (s.trim().isNotEmpty) s.trim()}.toList();
    return parts.isEmpty ? null : Place(at, parts.first, parts.skip(1).join(', '));
  }

  Future<List<Place>> _barikoi(String q, LatLng near) async {
    final data = await _get(Uri.https('barikoi.xyz', '/v2/api/search/autocomplete/place', {
      'api_key': _barikoiKey,
      'q': q,
      'bangla': 'true',
    }));
    final out = <Place>[];
    for (final p in (data['places'] as List? ?? const [])) {
      final lat = double.tryParse('${p['latitude']}'), lon = double.tryParse('${p['longitude']}');
      if (lat == null || lon == null) continue;
      final place = _address(p, LatLng(lat, lon));
      if (place != null) out.add(place);
    }
    // নামের ভেতরেই সব শব্দ মিললে সেটা আগে (কলেজ খুঁজলে পাশের বাড়ির আগে কলেজটাই আসে)
    final words = q.toLowerCase().split(RegExp(r'\s+'));
    bool named(Place p) => words.every(p.title.toLowerCase().contains);
    return _nearFirst([...out.where(named), ...out.where((p) => !named(p))], near);
  }

  /// Barikoi সারা দেশের ঠিকানা দেয়, তাই ৪০ কিমির ভেতরেরগুলো আগে
  List<Place> _nearFirst(List<Place> all, LatLng near) {
    bool close(Place p) => metersBetween(p.point, near) <= 40000;
    return [...all.where(close), ...all.where((p) => !close(p))];
  }

  Place? _fromPhoton(dynamic f) {
    final c = f['geometry']?['coordinates'];
    final p = f['properties'];
    if (c is! List || p is! Map) return null;
    final names = <String>{
      for (final k in ['name', 'street', 'district', 'city', 'county'])
        if ('${p[k] ?? ''}'.isNotEmpty) '${p[k]}',
    }.toList();
    if (names.isEmpty) return null;
    return Place(
      LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      names.first,
      names.skip(1).take(2).join(', '),
    );
  }

  Future<List<Place>> _photon(String q, LatLng near) async {
    final data = await _get(Uri.https('photon.komoot.io', '/api/', {
      'q': q,
      'lat': '${near.latitude}',
      'lon': '${near.longitude}',
      'limit': '10',
      // শুধু বাংলাদেশের এলাকা
      'bbox': '88.0,20.5,92.7,26.7',
    }));
    return [
      for (final f in (data['features'] as List? ?? const []))
        if (f['properties']?['countrycode'] == 'BD') ?_fromPhoton(f),
    ];
  }

  @override
  Future<Place> placeAt(LatLng p) async {
    if (_barikoiKey.isNotEmpty) {
      try {
        final data = await _get(Uri.https('barikoi.xyz', '/v2/api/search/reverse/geocode', {
          'api_key': _barikoiKey,
          'longitude': '${p.longitude}',
          'latitude': '${p.latitude}',
          'bangla': 'true',
        }));
        final near = _address(data['place'], p);
        if (near != null) return Place(p, S.nearPlace(near.title), near.subtitle);
      } catch (_) {
        // সীমা শেষ বা সংযোগ নেই: নিচে OpenStreetMap দিয়ে চেষ্টা
      }
    }
    try {
      final data = await _get(
        Uri.https('photon.komoot.io', '/reverse', {'lat': '${p.latitude}', 'lon': '${p.longitude}'}),
      );
      final list = data['features'] as List? ?? const [];
      final near = list.isEmpty ? null : _fromPhoton(list.first);
      if (near != null) return Place(p, S.nearPlace(near.title), near.subtitle);
    } catch (_) {
      // নাম না পেলেও জায়গাটা ঠিকই থাকে
    }
    return Place(p, S.pointOnMap);
  }

  @override
  Future<RouteInfo> route(LatLng from, LatLng to) async {
    final ends = '${from.longitude},${from.latitude};${to.longitude},${to.latitude}';
    if (_barikoiKey.isNotEmpty) {
      try {
        return _routeFrom(
          await _get(Uri.https('barikoi.xyz', '/v2/api/route/$ends', {'api_key': _barikoiKey, 'geometries': 'geojson'})),
          from,
          to,
        );
      } catch (_) {
        // সীমা শেষ বা সংযোগ নেই: নিচে OSRM দিয়ে চেষ্টা
      }
    }
    return _routeFrom(
      await _get(Uri.https('router.project-osrm.org', '/route/v1/driving/$ends', {'overview': 'full', 'geometries': 'geojson'})),
      from,
      to,
    );
  }

  RouteInfo _routeFrom(dynamic data, LatLng from, LatLng to) {
    final routes = data['routes'] as List? ?? const [];
    if (data['code'] != 'Ok' || routes.isEmpty) throw const GeoError(GeoProblem.failed);
    final r = routes.first;
    return RouteInfo(
      [
        for (final c in r['geometry']['coordinates'] as List)
          LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      ],
      // রাস্তা কখনো সোজা দূরত্বের চেয়ে ছোট না (ম্যাপের বিন্দু রাস্তা থেকে দূরে হলে হতে পারে)
      max((r['distance'] as num).toDouble(), metersBetween(from, to)),
      (r['duration'] as num).toDouble(),
    );
  }
}

/// পরীক্ষার জন্য: ইন্টারনেট বা GPS লাগে না
class DemoGeoService implements GeoService {
  DemoGeoService({this.problem});

  /// লোকেশনের সমস্যা পরীক্ষা করতে
  GeoProblem? problem;

  @override
  bool get live => false;

  @override
  Future<LatLng> currentLocation() async {
    if (problem != null) throw GeoError(problem!);
    return kushtiaCenter;
  }

  @override
  Future<void> openSettings(GeoProblem p) async {}

  @override
  Future<List<Place>> search(String text, LatLng near) async => [
    Place(const LatLng(23.9100, 89.1370), S.dropPlace, S.myArea),
  ];

  @override
  Future<Place> placeAt(LatLng p) async => Place(p, S.pickupPlace);

  @override
  Future<RouteInfo> route(LatLng from, LatLng to) async => RouteInfo([from, to], 3200, 640);
}
