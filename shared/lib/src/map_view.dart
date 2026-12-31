import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_maplibre/flutter_map_maplibre.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart' show MapStyle;

import 'geo.dart';
import 'ui.dart';
import 'vehicles.dart';

/// Barikoi ম্যাপের নকশা, লাইট বা ডার্ক। অ্যাপ খোলার পর একেকটা একবারই নামায়, যাতে ফ্রি সীমা কম খরচ হয়।
/// key না থাকলে বা না পেলে null, তখন OpenStreetMap দেখায়।
Future<String?> _barikoiStyle() => _styles[Look.dark] ??= _loadStyle(Look.dark);
final _styles = <bool, Future<String?>>{};

Future<String?> _loadStyle(bool dark) async {
  const key = String.fromEnvironment('BARIKOI_API_KEY');
  if (key.isEmpty) return null;
  try {
    final r = await http
        .get(Uri.https('map.barikoi.com', '/styles/barikoi-${dark ? 'dark' : 'light'}/style.json', {'key': key}))
        .timeout(const Duration(seconds: 10));
    if (r.statusCode == 200) return lightStyle(utf8.decode(r.bodyBytes));
  } catch (_) {
    // সংযোগ নেই
  }
  _styles.remove(dark); // পরের বার আবার চেষ্টা
  return null;
}

/// কম দামি ফোনে মসৃণ চলার জন্য ত্রিমাত্রিক দালান বাদ
String lightStyle(String json) {
  final s = jsonDecode(json) as Map<String, dynamic>;
  (s['layers'] as List).removeWhere((l) => l['type'] == 'fill-extrusion');
  return jsonEncode(s);
}

/// আসল ম্যাপ (Barikoi, না পেলে OpenStreetMap)
class LiveMap extends StatefulWidget {
  const LiveMap({
    super.key,
    required this.tiles,
    this.center,
    this.me,
    this.pickup,
    this.drop,
    this.route = const [],
    this.bike,
    this.vehicle = 'bike',
    this.onMoved,
    this.padding = const EdgeInsets.fromLTRB(48, 72, 48, 56),
  });

  /// false = ম্যাপের ছবি নামাবে না (পরীক্ষায়)
  final bool tiles;
  final LatLng? center;

  /// নিজের অবস্থান: নীল বিন্দু
  final LatLng? me;
  final LatLng? pickup;
  final LatLng? drop;
  final List<LatLng> route;

  /// চালকের গাড়ি কোথায়, আর কী গাড়ি
  final LatLng? bike;
  final String vehicle;

  /// ম্যাপ সরালে মাঝখানের জায়গা জানায়
  final ValueChanged<LatLng>? onMoved;

  /// রুট দেখানোর সময় চারপাশের ফাঁকা জায়গা
  final EdgeInsets padding;

  @override
  State<LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<LiveMap> {
  final _map = MapController();
  bool _ready = false;
  String? _barikoi;
  bool _styleKnown = false;

  @override
  void initState() {
    super.initState();
    if (!widget.tiles) return;
    _barikoiStyle().then((s) {
      if (mounted) {
        setState(() {
          _barikoi = s;
          _styleKnown = true;
        });
      }
    });
  }

  CameraFit? get _fit {
    if (widget.route.length < 2) return null;
    return CameraFit.coordinates(coordinates: widget.route, padding: widget.padding, maxZoom: 16);
  }

  @override
  void didUpdateWidget(covariant LiveMap old) {
    super.didUpdateWidget(old);
    if (!_ready) return;
    final fit = _fit;
    if (fit != null && old.route != widget.route) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.fitCamera(fit);
      });
    } else if (widget.center != null && widget.center != old.center) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.move(widget.center!, 15.5);
      });
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Marker _dot(LatLng p, Color color, {double size = 22}) => Marker(
    point: p,
    width: size,
    height: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: kCard, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 5)],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: widget.center ?? kushtiaCenter,
        initialZoom: widget.center == null ? 14 : 15.5,
        initialCameraFit: _fit,
        minZoom: 6,
        maxZoom: 19,
        backgroundColor: kMapGround,
        // দুই আঙুলে ঘোরানো বন্ধ: উত্তর দিক সব সময় ওপরে
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onMapReady: () => _ready = true,
        onPositionChanged: (camera, _) => widget.onMoved?.call(camera.center),
      ),
      children: [
        if (_barikoi != null)
          MapLibreLayer(style: MapStyle.json(_barikoi!))
        else if (_styleKnown)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            // OpenStreetMap-এর নিয়ম: কোন অ্যাপ ম্যাপ নিচ্ছে তা জানাতে হয়
            userAgentPackageName: 'com.cholobazarbd.app',
            maxNativeZoom: 19,
            tileBuilder: Look.dark ? darkModeTileBuilder : null,
          ),
        if (widget.route.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(points: widget.route, color: kAccent, strokeWidth: 5, borderColor: Colors.white, borderStrokeWidth: 2),
            ],
          ),
        MarkerLayer(
          markers: [
            if (widget.me != null) ...[
              Marker(
                point: widget.me!,
                width: 60,
                height: 60,
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Color(0x33378ADD), shape: BoxShape.circle),
                ),
              ),
              _dot(widget.me!, const Color(0xFF378ADD)),
            ],
            if (widget.pickup != null) _dot(widget.pickup!, kGreen),
            if (widget.drop != null)
              Marker(
                point: widget.drop!,
                width: 40,
                height: 40,
                alignment: Alignment.topCenter,
                child: Icon(Icons.location_on, color: kRed, size: 40),
              ),
            if (widget.bike != null)
              Marker(
                point: widget.bike!,
                width: 44,
                height: 44,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: kAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: kCard, width: 3),
                  ),
                  child: Icon(vehicleIcon(widget.vehicle), size: 24, color: Colors.white),
                ),
              ),
          ],
        ),
        // শর্ত: ম্যাপে তাদের নাম দেখাতে হয় (Barikoi-র ম্যাপেও OpenStreetMap-এর তথ্য আছে)
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 0, 38),
            child: ColoredBox(
              color: kCard.withValues(alpha: 0.7),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  _barikoi != null ? '© Barikoi © OpenStreetMap' : '© OpenStreetMap',
                  style: TextStyle(fontSize: 11, color: kInk),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
