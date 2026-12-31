import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_drivers.dart';
import 'admin_ride_page.dart';
import 'colors.dart';
import 'map_base.dart';
import 'ride_data.dart';
import 'words.dart';

// ধাপ ৬: লাইভ ম্যাপ। চালকের জায়গা driverLocations থেকে (শুধু অ্যাডমিন দেখে), যাত্রীর নাম চলতি রাইড থেকে।

const kBusy = Color(0xFFB86E00);
const kushtia = LatLng(23.9013, 89.1205);

/// এই দূরত্বে পুরো শহর একসাথে দেখা যায়
const cityZoom = 14.0;

/// ম্যাপে একজন চালক
class DriverSpot {
  const DriverSpot({required this.id, required this.name, required this.at, required this.seen, this.vehicle = 'bike', this.ride});
  final String id, name;
  final LatLng at;
  final DateTime seen;
  final String vehicle;

  /// চলতি রাইড, না থাকলে খালি
  final Data? ride;
}

/// অনলাইন চালকেরা: uid → লেখা তথ্য
Stream<Map<String, Map<Object?, Object?>>> onlineDrivers(FirebaseDatabase live) =>
    live.ref('driverLocations').onValue.map((e) {
      final v = e.snapshot.value;
      return {
        if (v is Map)
          for (final m in v.entries)
            if (m.value is Map) '${m.key}': m.value as Map<Object?, Object?>,
      };
    });

Stream<QuerySnapshot<Data>> activeRides() => FirebaseFirestore.instance
    .collection('rides')
    .where('status', whereIn: activeStatuses)
    .limit(300)
    .snapshots();

class LiveMapPage extends StatefulWidget {
  const LiveMapPage({super.key});

  @override
  State<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<LiveMapPage> {
  final _subs = <StreamSubscription<Object?>>[];
  Timer? _tick;
  Map<String, Map<Object?, Object?>>? _spots;
  List<QueryDocumentSnapshot<Data>> _rides = const [];
  final _names = <String, String>{};
  bool failed = false;

  @override
  void initState() {
    super.initState();
    void fail(Object _) => setState(() => failed = true);
    _subs.add(onlineDrivers(adminLive()).listen((v) {
      setState(() {
        _spots = v;
        failed = false;
      });
      v.keys.forEach(_loadName);
    }, onError: fail));
    _subs.add(activeRides().listen((q) => setState(() => _rides = q.docs), onError: fail));
    _tick = Timer.periodic(const Duration(seconds: 10), (_) => setState(() {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _tick?.cancel();
    super.dispose();
  }

  /// নাম একবারই পড়া হয়, যাতে ফ্রি সীমা কম খরচ হয়
  Future<void> _loadName(String id) async {
    if (_names.containsKey(id)) return;
    _names[id] = '';
    try {
      final d = (await FirebaseFirestore.instance.doc('drivers/$id').get()).data();
      if (mounted) setState(() => _names[id] = '${d?['name'] ?? ''}');
    } catch (_) {
      _names.remove(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spots = _spots;
    if (failed) return Panel(child: Text(t('ম্যাপের তথ্য পড়া যায়নি। পাতাটা আবার খুলুন।', 'Could not load the map data. Open the page again.'), style: TextStyle(color: kRed)));
    if (spots == null) return Center(child: CircularProgressIndicator(color: kAccent));
    final byDriver = {
      for (final d in _rides)
        if ('${d.data()['driverId'] ?? ''}'.isNotEmpty) '${d.data()['driverId']}': d,
    };
    final view = LiveMapView(
      drivers: [
        for (final e in spots.entries)
          if (e.value case {'lat': final num lat, 'lng': final num lng, 'at': final num at})
            DriverSpot(
              id: e.key,
              name: _names[e.key] ?? '',
              at: LatLng(lat.toDouble(), lng.toDouble()),
              seen: DateTime.fromMillisecondsSinceEpoch(at.toInt()),
              vehicle: vehicleOf((e.value as Map)['v']),
              ride: byDriver[e.key]?.data(),
            ),
      ],
      onRide: (driverId) {
        final d = byDriver[driverId];
        if (d != null) openRide(context, d.reference);
      },
    );
    return Column(children: [const BarikoiKeyCard(), view]);
  }
}

/// ম্যাপ আর পাশে চালকের তালিকা
class LiveMapView extends StatefulWidget {
  const LiveMapView({super.key, required this.drivers, this.onRide, this.tiles = true});
  final List<DriverSpot> drivers;

  /// চলতি রাইডের পাতা খোলা
  final ValueChanged<String>? onRide;
  final bool tiles;

  @override
  State<LiveMapView> createState() => _LiveMapViewState();
}

class _LiveMapViewState extends State<LiveMapView> {
  final _map = MapController();

  /// খুঁজে পাওয়া জায়গা, লাল চিহ্ন
  FoundPlace? _found;
  static const _minZoom = 6.0, _maxZoom = 19.0;

  void _zoom(double by) {
    final c = _map.camera;
    _map.move(c.center, (c.zoom + by).clamp(_minZoom, _maxZoom));
  }

  /// ম্যাপের ওপরের সাদা বাটন
  Widget _button(String tip, VoidCallback onTap, {required IconData icon, String? text}) => Tooltip(
    message: tip,
    child: Material(
      color: kCard,
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: EdgeInsets.symmetric(horizontal: text == null ? 0 : 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: kAccent),
              if (text != null) ...[
                const SizedBox(width: 6),
                Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  static String ago(DateTime seen) {
    final s = DateTime.now().difference(seen).inSeconds;
    if (s < 60) return t('${bn(s < 0 ? 0 : s)} সেকেন্ড আগে', '${bn(s < 0 ? 0 : s)} seconds ago');
    return t('${bn(s ~/ 60)} মিনিট আগে', '${bn(s ~/ 60)} minutes ago');
  }

  (String, Color) _state(DriverSpot d) {
    if (d.ride != null) return (t('রাইডে', 'On a ride'), kBusy);
    // ৩ মিনিট খবর নেই: নেট বা ফোন বন্ধ, যাত্রীর অ্যাপও তখন তাকে বাদ দেয়
    if (DateTime.now().difference(d.seen) > const Duration(minutes: 3)) return (t('সাড়া নেই', 'No signal'), kMuted);
    return (t('খালি', 'Free'), kAccent);
  }

  Widget _row(DriverSpot d) {
    final (text, color) = _state(d);
    final r = d.ride;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 56,
      onTap: () => _map.move(d.at, 16),
      title: Text(d.name.isEmpty ? t('চালক', 'Driver') : d.name,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
      subtitle: Text(
        r == null ? ago(d.seen) : t('যাত্রী: ${r['riderName']} · ${r['pickupName']} → ${r['dropName']}\n${ago(d.seen)}', 'Rider: ${r['riderName']} · ${r['pickupName']} → ${r['dropName']}\n${ago(d.seen)}'),
        style: TextStyle(fontSize: 14, color: kMuted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
          if (r != null)
            IconButton(
              tooltip: t('রাইডটা খুলুন', 'Open the ride'),
              onPressed: () => widget.onRide?.call(d.id),
              icon: Icon(Icons.route_outlined, color: kAccent),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drivers = [...widget.drivers]..sort((a, b) => (a.ride == null ? 1 : 0) - (b.ride == null ? 1 : 0));
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final map = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: wide ? 560 : 380,
        child: FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: drivers.isEmpty ? kushtia : drivers.first.at,
            initialZoom: cityZoom,
            minZoom: _minZoom,
            maxZoom: _maxZoom,
            backgroundColor: kMapGround,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            if (widget.tiles) const MapBase(),
            MarkerLayer(
              markers: [
                if (_found case final p?)
                  Marker(
                    point: p.at,
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: IgnorePointer(child: Icon(Icons.location_on, color: kRed, size: 40)),
                  ),
                for (final d in drivers)
                  Marker(
                    point: d.at,
                    width: 150,
                    height: 62,
                    // গাড়ির গোল চিহ্নের মাঝখানটাই আসল জায়গা
                    alignment: const Alignment(0, -0.22),
                    child: IgnorePointer(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              d.ride == null ? d.name : '${d.name} + ${d.ride!['riderName']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _state(d).$2,
                              shape: BoxShape.circle,
                              border: Border.all(color: kCard, width: 3),
                            ),
                            child: Icon(vehicleIcon(d.vehicle), size: 18, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _button(t('কাছে আনুন', 'Zoom in'), () => _zoom(1), icon: Icons.add),
                    const SizedBox(height: 8),
                    _button(t('দূরে নিন', 'Zoom out'), () => _zoom(-1), icon: Icons.remove),
                    const SizedBox(height: 8),
                    _button(t('পুরো শহর দেখুন', 'See the whole city'), () => _map.move(kushtia, cityZoom), icon: Icons.location_city, text: t('পুরো শহর', 'Whole city')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final list = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('অনলাইন চালক: ${bn(drivers.length)} জন', 'Drivers online: ${bn(drivers.length)}'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
          Text(t('সবুজ = খালি, কমলা = রাইডে, ধূসর = সাড়া নেই', 'Green = free, orange = on a ride, grey = no signal'), style: TextStyle(fontSize: 13, color: kMuted)),
          const SizedBox(height: 8),
          if (drivers.isEmpty) Text(t('এখন কেউ অনলাইনে নেই', 'Nobody is online now'), style: TextStyle(fontSize: 16, color: kMuted)),
          for (final d in drivers) _row(d),
        ],
      ),
    );
    final body = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Expanded(flex: 3, child: map), const SizedBox(width: 16), Expanded(flex: 2, child: list)],
          )
        : Column(children: [map, const SizedBox(height: 12), list]);
    return Column(
      children: [
        PlaceSearch(
          onPick: (p) {
            setState(() => _found = p);
            _map.move(p.at, 16);
          },
        ),
        const SizedBox(height: 12),
        body,
      ],
    );
  }
}
