import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_drivers.dart';
import 'admin_shop_money.dart';
import 'colors.dart';
import 'map_base.dart';
import 'ride_data.dart';

// দোকান: আবেদন যাচাই, অনুমোদন বা ফেরত, আর দোকানের পণ্য দেখা।

/// অ্যাপের shopKinds-এর সাথে একই নাম
const shopKindNames = {'food': 'রেস্টুরেন্ট', 'grocery': 'মুদি দোকান', 'pharmacy': 'ফার্মেসি'};

Map<String, String> shopDocNames(Data s) => {
  'shop': 'দোকানের ছবি',
  'trade': 'ট্রেড লাইসেন্\u200Cস',
  if (s['kind'] == 'pharmacy') 'drug': 'ড্রাগ লাইসেন্\u200Cস',
};

(String, Color) shopStatusText(Data s) => switch (s['status']) {
  'approved' => s['open'] == true ? ('চালু, এখন খোলা', kAccent) : ('চালু, এখন বন্ধ', kAccent),
  'returned' => ('ফেরত দেওয়া', kRed),
  _ => ('যাচাই করুন', kAmberInk),
};

/// রাত ১২টা থেকে মিনিট → "১০:০০ AM"
String clockText(Object? minutes) {
  final n = (minutes as num? ?? 0).toInt(), h = n ~/ 60;
  return '${bn(h % 12 == 0 ? 12 : h % 12)}:${bn((n % 60).toString().padLeft(2, '0'))} ${h < 12 ? 'AM' : 'PM'}';
}

/// দোকানের তালিকা: আগে যাচাইয়ের অপেক্ষায় থাকাগুলো
class ShopList extends StatefulWidget {
  const ShopList({super.key});

  @override
  State<ShopList> createState() => _ShopListState();
}

class _ShopListState extends State<ShopList> {
  String status = 'pending';

  @override
  Widget build(BuildContext context) {
    final all = FirebaseFirestore.instance.collection('shops');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (k, name) in const [
              ('pending', 'যাচাইয়ের অপেক্ষায়'),
              ('approved', 'চালু'),
              ('returned', 'ফেরত'),
              ('all', 'সব'),
            ])
              ChoiceChip(
                label: Text(name),
                selected: k == status,
                showCheckmark: false,
                selectedColor: kGreenLight,
                onSelected: (_) => setState(() => status = k),
              ),
          ],
        ),
        const SizedBox(height: 12),
        LiveList(
          key: ValueKey(status),
          query: status == 'all' ? all.limit(500) : all.where('status', isEqualTo: status).limit(500),
          empty: status == 'pending' ? 'যাচাইয়ের অপেক্ষায় কোনো দোকান নেই' : 'কোনো দোকান নেই',
          unit: 'টা দোকান',
          row: (d) => ShopRow(
            d.data(),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ShopDetailPage(d.reference)),
            ),
          ),
        ),
      ],
    );
  }
}

class ShopRow extends StatelessWidget {
  const ShopRow(this.s, {super.key, required this.onTap});
  final Data s;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (text, color) = shopStatusText(s);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            CircleAvatar(backgroundColor: kGreenLight, child: Icon(Icons.storefront_outlined, color: kAccent)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s['name']}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                  Text('${shopKindNames[s['kind']] ?? ''} · ${s['place'] ?? ''}',
                      style: TextStyle(fontSize: 14, color: kMuted)),
                  Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: kMuted),
          ],
        ),
      ),
    );
  }
}

class ShopDetailPage extends StatelessWidget {
  const ShopDetailPage(this.doc, {super.key});
  final DocumentReference<Data> doc;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kGround,
    appBar: AppBar(backgroundColor: kCard, foregroundColor: kInk, title: const Text('দোকান')),
    body: StreamBuilder<DocumentSnapshot<Data>>(
      stream: doc.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('পড়া যায়নি: ${snap.error}', style: TextStyle(color: kRed)));
        final s = snap.data?.data();
        if (s == null) return Center(child: CircularProgressIndicator(color: kAccent));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
                    ShopFacts(s),
                    const SizedBox(height: 12),
                    DriverDocs(doc, key: ValueKey('${s['appliedAt']}'), folder: 'shopDocs', names: shopDocNames(s)),
                    const SizedBox(height: 12),
                    ShopActions(
                      s,
                      onApprove: () => doc.update({
                        'status': 'approved',
                        'returnReason': FieldValue.delete(),
                        'approvedAt': FieldValue.serverTimestamp(),
                      }),
                      onReturn: (reason) => doc.update({'status': 'returned', 'returnReason': reason, 'open': false}),
                    ),
                    if (s['status'] == 'approved') ...[
                      const SizedBox(height: 12),
                      ShopMoney(doc.id, '${s['name']}'),
                      const SizedBox(height: 12),
                      _Items(doc),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// নাম, মালিক, সময় আর ম্যাপে জায়গা
class ShopFacts extends StatelessWidget {
  const ShopFacts(this.s, {super.key, this.tiles = true});
  final Data s;

  /// পরীক্ষায় false, যাতে ম্যাপ ইন্টারনেট থেকে না আনে
  final bool tiles;

  @override
  Widget build(BuildContext context) {
    final (text, color) = shopStatusText(s);
    final at = s['at'], reason = '${s['returnReason'] ?? ''}';
    Widget line(String a, String b) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('$a: ${b.isEmpty ? '—' : b}', style: TextStyle(fontSize: 15, color: kInk)),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${s['name']}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk)),
          Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          line('ধরন', shopKindNames[s['kind']] ?? ''),
          line('মালিক', '${s['ownerName'] ?? ''}'),
          line('ফোন', phoneText(s['phone'])),
          line('সময়', '${clockText(s['opens'])} – ${clockText(s['closes'])}'),
          line('জায়গা', '${s['place'] ?? ''}'),
          line('জমার তারিখ', dateText(s['appliedAt'])),
          if (s['status'] == 'returned' && reason.isNotEmpty) line('ফেরতের কারণ', reason),
          if (at is GeoPoint) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 220,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(at.latitude, at.longitude),
                    initialZoom: 16,
                    minZoom: 6,
                    maxZoom: 19,
                    backgroundColor: kMapGround,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                  ),
                  children: [
                    if (tiles) const MapBase(),
                    MarkerLayer(markers: [
                      Marker(
                        point: LatLng(at.latitude, at.longitude),
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: Icon(Icons.location_on, color: kRed, size: 44),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// অনুমোদন বা কারণ লিখে ফেরত
class ShopActions extends StatefulWidget {
  const ShopActions(this.s, {super.key, required this.onApprove, required this.onReturn});
  final Data s;
  final Future<void> Function() onApprove;
  final Future<void> Function(String reason) onReturn;

  @override
  State<ShopActions> createState() => _ShopActionsState();
}

class _ShopActionsState extends State<ShopActions> {
  bool busy = false;
  String? note;

  Future<void> _run(String done, Future<void> Function() job) async {
    setState(() {
      busy = true;
      note = null;
    });
    String text;
    try {
      await job().timeout(const Duration(seconds: 30));
      text = done;
    } catch (e) {
      text = 'হয়নি, আবার চেষ্টা করুন: $e';
    }
    if (mounted) {
      setState(() {
        busy = false;
        note = text;
      });
    }
  }

  Future<void> _return() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const ReasonDialog(who: 'দোকানদার', hint: 'যেমন: ট্রেড লাইসেন্\u200Cসের ছবি ঝাপসা, আবার তুলুন'),
    );
    if (reason != null) await _run('ফেরত দেওয়া হয়েছে', () => widget.onReturn(reason));
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.s['status'];
    if (status == 'returned' && note == null) {
      return Panel(
        child: Text('দোকানদার ঠিক করে আবার জমা দিলে এখানে অনুমোদনের বাটন আসবে।',
            style: TextStyle(fontSize: 15, color: kMuted)),
      );
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status == 'pending') ...[
            Text(
              'মেলান: দোকানের ছবিতে সাইনবোর্ডের নাম, লাইসেন্\u200Cসের নাম আর ওপরের নাম এক কি না, লাইসেন্\u200Cসের মেয়াদ আছে কি না।',
              style: TextStyle(fontSize: 15, color: kInk),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 50)),
              onPressed: busy ? null : () => _run('অনুমোদন দেওয়া হয়েছে ✓', widget.onApprove),
              child: const Text('অনুমোদন দিন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
          ],
          if (status != 'returned')
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: kRed,
                side: BorderSide(color: kRed),
                minimumSize: const Size(0, 50),
              ),
              onPressed: busy ? null : _return,
              child: Text(status == 'approved' ? 'অনুমোদন তুলে নিন (কারণ লিখে)' : 'কারণ লিখে ফেরত দিন',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note!, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// দোকানদারের বসানো পণ্য আর দাম (শুধু দেখা)
class _Items extends StatelessWidget {
  const _Items(this.shop);
  final DocumentReference<Data> shop;

  @override
  Widget build(BuildContext context) => LiveList(
    query: shop.collection('items').limit(500),
    empty: 'দোকানদার এখনো কোনো পণ্য বসাননি',
    unit: 'টা পণ্য',
    row: (d) {
      final i = d.data();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: Text('${i['name']}', style: TextStyle(fontSize: 16, color: kInk))),
            if (i['on'] != true) Text('শেষ   ', style: TextStyle(fontWeight: FontWeight.w700, color: kRed)),
            Text(taka(i['price'] as num? ?? 0), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
          ],
        ),
      );
    },
  );
}
