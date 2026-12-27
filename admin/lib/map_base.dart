import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_maplibre/flutter_map_maplibre.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart' show MapStyle;
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'colors.dart';
import 'words.dart';

// ম্যাপের ছবি আর জায়গা খোঁজা, দুই মোবাইল অ্যাপের মতোই: আগে Barikoi, না পেলে OpenStreetMap।
// Barikoi-র key ওয়েবসাইটের কোডে থাকে না (থাকলে যে কেউ বের করতে পারত)। থাকে Firestore-এর
// private/barikoi-তে, যা শুধু অ্যাডমিন পড়তে পারে।

DocumentReference<Map<String, dynamic>> get _keyDoc => FirebaseFirestore.instance.doc('private/barikoi');

/// null = এখনো পড়া হয়নি, '' = key নেই
final barikoiKey = ValueNotifier<String?>(null);

/// Barikoi ম্যাপের নকশা, না পেলে null
final barikoiStyle = ValueNotifier<String?>(null);

Future<void>? _loading;
Future<void> loadBarikoi() => _loading ??= _load();

Future<void> _load() async {
  try {
    final d = (await _keyDoc.get()).data();
    await _useKey('${d?['key'] ?? ''}');
  } catch (_) {
    barikoiKey.value = ''; // পড়া যায়নি: OpenStreetMap দিয়ে চলবে
  }
}

Future<void> _useKey(String key) async {
  // নকশা একবারই নামে, যাতে ফ্রি সীমা কম খরচ হয়
  if (key.isNotEmpty) barikoiStyle.value = await fetchStyle(key);
  barikoiKey.value = key;
}

/// লাইট-ডার্ক বদলালে ম্যাপের নকশাও বদলায়
Future<void> reloadStyle() async {
  final key = barikoiKey.value ?? '';
  if (key.isNotEmpty) barikoiStyle.value = await fetchStyle(key) ?? barikoiStyle.value;
}

/// ভুল key হলে null
Future<String?> fetchStyle(String key, {http.Client? client}) async {
  final url = Uri.https('map.barikoi.com', '/styles/barikoi-${Look.dark ? 'dark' : 'light'}/style.json', {'key': key});
  try {
    final r = await (client?.get(url) ?? http.get(url)).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) return null;
    final s = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    (s['layers'] as List).removeWhere((l) => l['type'] == 'fill-extrusion');
    return jsonEncode(s);
  } catch (_) {
    return null;
  }
}

/// ম্যাপের ছবি আর নিচে কার ম্যাপ সেই নাম (দেখানো বাধ্যতামূলক)
class MapBase extends StatefulWidget {
  const MapBase({super.key});

  @override
  State<MapBase> createState() => _MapBaseState();
}

class _MapBaseState extends State<MapBase> {
  @override
  void initState() {
    super.initState();
    if (barikoiKey.value == null) loadBarikoi();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([barikoiKey, barikoiStyle]),
    builder: (context, _) {
      if (barikoiKey.value == null) return const SizedBox.shrink();
      final style = barikoiStyle.value;
      return Stack(
        children: [
          if (style != null)
            MapLibreLayer(style: MapStyle.json(style))
          else
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.cholobazarbd.admin',
              maxNativeZoom: 19,
              tileBuilder: Look.dark ? darkModeTileBuilder : null,
            ),
          Align(
            alignment: Alignment.bottomLeft,
            child: ColoredBox(
              color: kCard.withValues(alpha: 0.7),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(style != null ? '© Barikoi © OpenStreetMap' : '© OpenStreetMap',
                    style: TextStyle(fontSize: 11, color: kInk)),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class FoundPlace {
  const FoundPlace(this.at, this.title, this.area);
  final LatLng at;
  final String title, area;
}

const _center = LatLng(23.9013, 89.1205);

/// আগে Barikoi, কিছু না পেলে OpenStreetMap (Photon)। কুষ্টিয়ার ৪০ কিমির ভেতরের জায়গা আগে।
Future<List<FoundPlace>> findPlaces(String text, {String? key, http.Client? client}) async {
  final q = text.trim();
  final k = key ?? barikoiKey.value ?? '';
  Future<dynamic> get(Uri url) async {
    final r = await (client?.get(url) ?? http.get(url)).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw Exception('${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  final out = <FoundPlace>[];
  if (k.isNotEmpty) {
    try {
      final data = await get(Uri.https('barikoi.xyz', '/v2/api/search/autocomplete/place', {
        'api_key': k,
        'q': q,
        'bangla': 'true',
      }));
      for (final p in (data['places'] as List? ?? const [])) {
        final lat = double.tryParse('${p['latitude']}'), lng = double.tryParse('${p['longitude']}');
        final bangla = '${p['address_bn'] ?? ''}';
        final parts = (bangla.isNotEmpty ? bangla : '${p['address'] ?? ''}')
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
        if (lat == null || lng == null || parts.isEmpty) continue;
        out.add(FoundPlace(LatLng(lat, lng), parts.first, parts.skip(1).join(', ')));
      }
    } catch (_) {
      // সীমা শেষ বা সংযোগ নেই: নিচে OpenStreetMap দিয়ে চেষ্টা
    }
  }
  if (out.isEmpty) {
    final data = await get(Uri.https('photon.komoot.io', '/api/', {
      'q': q,
      'lat': '${_center.latitude}',
      'lon': '${_center.longitude}',
      'limit': '10',
      'bbox': '88.0,20.5,92.7,26.7',
    }));
    for (final f in (data['features'] as List? ?? const [])) {
      final p = f['properties'], c = f['geometry']?['coordinates'];
      if (p is! Map || c is! List || p['countrycode'] != 'BD') continue;
      final names = {
        for (final n in ['name', 'street', 'district', 'city', 'county'])
          if ('${p[n] ?? ''}'.isNotEmpty) '${p[n]}',
      }.toList();
      if (names.isEmpty) continue;
      out.add(FoundPlace(
          LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()), names.first, names.skip(1).take(2).join(', ')));
    }
  }
  bool near(FoundPlace p) => const Distance().as(LengthUnit.Kilometer, p.at, _center) <= 40;
  return [...out.where(near), ...out.where((p) => !near(p))];
}

/// জায়গা খোঁজার ঘর। শুধু "খুঁজুন" চাপলে বা Enter দিলে খোঁজে, যাতে Barikoi-র সীমা কম খরচ হয়।
class PlaceSearch extends StatefulWidget {
  const PlaceSearch({super.key, required this.onPick, this.find = findPlaces});
  final ValueChanged<FoundPlace> onPick;
  final Future<List<FoundPlace>> Function(String text) find;

  @override
  State<PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState extends State<PlaceSearch> {
  final _input = TextEditingController();
  List<FoundPlace> found = const [];
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (busy) return;
    if (_input.text.trim().length < 2) {
      setState(() => note = t('জায়গার নাম লিখুন', 'Type a place name'));
      return;
    }
    setState(() {
      busy = true;
      note = null;
      found = const [];
    });
    try {
      final list = await widget.find(_input.text);
      if (!mounted) return;
      setState(() {
        found = list.take(6).toList();
        note = list.isEmpty ? t('এই নামে কিছু পাওয়া যায়নি', 'Nothing found with this name') : null;
      });
    } catch (_) {
      if (mounted) setState(() => note = t('খোঁজা যায়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন', 'Search failed. Check the internet and try again.'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: t('জায়গা খুঁজুন, যেমন মজমপুর', 'Search a place, e.g. Mojompur'),
                  prefixIcon: Icon(Icons.search, color: kMuted),
                  filled: true,
                  fillColor: kGround,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
              onPressed: busy ? null : _search,
              child: Text(busy ? t('খুঁজছি...', 'Searching...') : t('খুঁজুন', 'Search'), style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(note!, style: TextStyle(fontSize: 14, color: kMuted)),
          ),
        for (final p in found)
          ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 48,
            leading: Icon(Icons.place_outlined, color: kAccent),
            title: Text(p.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
            subtitle: p.area.isEmpty ? null : Text(p.area, style: TextStyle(fontSize: 13, color: kMuted)),
            onTap: () {
              setState(() => found = const []);
              widget.onPick(p);
            },
          ),
      ],
    ),
  );
}

/// Barikoi-র key না থাকলে (বা আর কাজ না করলে) বসানোর ঘর। ঠিকমতো চললে দেখায় না।
class BarikoiKeyCard extends StatefulWidget {
  const BarikoiKeyCard({super.key});

  @override
  State<BarikoiKeyCard> createState() => _BarikoiKeyCardState();
}

class _BarikoiKeyCardState extends State<BarikoiKeyCard> {
  final _input = TextEditingController();
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _input.text.trim();
    if (key.isEmpty) return;
    setState(() {
      busy = true;
      note = null;
    });
    try {
      // আগে দেখে নেওয়া key কাজ করে কি না, ভুল key জমা হয় না
      if (await fetchStyle(key) == null) {
        note = t('এই key দিয়ে Barikoi সাড়া দেয়নি। পুরোটা কপি হয়েছে কি না দেখুন।', 'Barikoi did not answer with this key. Check that you copied all of it.');
      } else {
        await _keyDoc.set({'key': key, 'at': FieldValue.serverTimestamp()});
        await _useKey(key);
      }
    } catch (_) {
      note = t('রাখা যায়নি। আবার চেষ্টা করুন।', 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([barikoiKey, barikoiStyle]),
    builder: (context, _) {
      if (barikoiKey.value == null || barikoiStyle.value != null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('Barikoi ম্যাপ চালু করুন', 'Turn on the Barikoi map'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 4),
              Text(
                t('আপনার Barikoi API key একবার এখানে বসান। এটা শুধু অ্যাডমিন লগইনে পড়া যায়, ওয়েবসাইটের কোডে থাকে না। '
                'না বসালে OpenStreetMap দিয়েই চলবে।', 'Paste your Barikoi API key here once. Only an admin login can read it, it is not in the website code. Without it the map uses OpenStreetMap.'),
                style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Barikoi API key',
                        filled: true,
                        fillColor: kGround,
                        border:
                            OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
                    onPressed: busy ? null : _save,
                    child: Text(busy ? t('দেখছি...', 'Checking...') : t('রাখুন', 'Save'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(note!, style: TextStyle(fontSize: 14, color: kRed)),
                ),
            ],
          ),
        ),
      );
    },
  );
}
