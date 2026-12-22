import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'geo.dart';
import 'ui.dart';

/// আসল ম্যাপ (OpenStreetMap)
class LiveMap extends StatefulWidget {
  const LiveMap({
    super.key,
    required this.tiles,
    this.center,
    this.me,
    this.pickup,
    this.drop,
    this.route = const [],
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
        border: Border.all(color: Colors.white, width: 3),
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
        backgroundColor: const Color(0xFFE8EDE6),
        // দুই আঙুলে ঘোরানো বন্ধ: উত্তর দিক সব সময় ওপরে
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onMapReady: () => _ready = true,
        onPositionChanged: (camera, _) => widget.onMoved?.call(camera.center),
      ),
      children: [
        if (widget.tiles)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            // OpenStreetMap-এর নিয়ম: কোন অ্যাপ ম্যাপ নিচ্ছে তা জানাতে হয়
            userAgentPackageName: 'com.cholobazarbd.app',
            maxNativeZoom: 19,
          ),
        if (widget.route.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(points: widget.route, color: kGreen, strokeWidth: 5, borderColor: Colors.white, borderStrokeWidth: 2),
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
                child: const Icon(Icons.location_on, color: kRed, size: 40),
              ),
          ],
        ),
        // OpenStreetMap-এর শর্ত: ম্যাপে তাদের নাম দেখাতে হয়
        const Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: EdgeInsets.fromLTRB(6, 0, 0, 38),
            child: ColoredBox(
              color: Color(0xB3FFFFFF),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text('© OpenStreetMap', style: TextStyle(fontSize: 11, color: kInk)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
