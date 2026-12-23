import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'colors.dart';

// ধাপ ৩: বাইকের ভাড়ার রেট আর রাইডের তালিকা।

/// লেখা থেকে রেট: ০ বা তার বেশি সংখ্যা, নইলে null
double? parseRate(String s) {
  final v = double.tryParse(s.trim());
  return v == null || !v.isFinite || v < 0 || v > 1000 ? null : v;
}

/// ভাড়া = বেস + কিমি × রেট + মিনিট × রেট (প্রতিটা অংশ পূর্ণ টাকায়, যাত্রীর অ্যাপের মতোই)
int sampleFare(double base, double perKm, double perMin, double km, int minutes) =>
    base.round() + (perKm * km).round() + (perMin * minutes).round();

/// বাইকের ভাড়ার রেট বদলানো
class FareRateCard extends StatefulWidget {
  const FareRateCard({super.key});

  @override
  State<FareRateCard> createState() => _FareRateCardState();
}

class _FareRateCardState extends State<FareRateCard> {
  final _doc = FirebaseFirestore.instance.doc('settings/fare');
  // শুরুর রেট: যাত্রীর অ্যাপ (FareRates) আর firestore.rules-এও একই
  final _base = TextEditingController(text: '22');
  final _km = TextEditingController(text: '10');
  final _min = TextEditingController(text: '1');
  bool loading = true;
  bool busy = false;
  bool loadFailed = false;
  String? note;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      loadFailed = false;
    });
    try {
      final d = (await _doc.get(const GetOptions(source: Source.server))).data();
      if (d != null) {
        _base.text = '${d['bikeBase']}';
        _km.text = '${d['bikePerKm']}';
        _min.text = '${d['bikePerMin']}';
      } else {
        note = 'এখন শুরুর রেট চলছে। বদলাতে চাইলে লিখে "রেট রাখুন" চাপুন।';
      }
    } catch (_) {
      loadFailed = true;
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    _base.dispose();
    _km.dispose();
    _min.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final b = parseRate(_base.text), k = parseRate(_km.text), m = parseRate(_min.text);
    if (b == null || k == null || m == null) {
      setState(() => note = 'তিনটা ঘরেই ০ থেকে ১০০০-এর মধ্যে ইংরেজি সংখ্যা দিন');
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await _doc.set({
        'bikeBase': b,
        'bikePerKm': k,
        'bikePerMin': m,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      note = 'নতুন রেট চালু হয়েছে ✓';
    } catch (e) {
      note = 'রাখা যায়নি: $e';
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _field(TextEditingController c, String label) => SizedBox(
    width: 170,
    child: TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() => note = null),
      decoration: InputDecoration(
        labelText: label,
        prefixText: '৳ ',
        filled: true,
        fillColor: kGround,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (loading) return const Panel(child: Center(child: CircularProgressIndicator(color: kGreen)));
    if (loadFailed) {
      return Panel(
        child: Row(children: [
          const Expanded(child: Text('রেট পড়া যায়নি', style: TextStyle(color: kRed))),
          TextButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
        ]),
      );
    }
    final b = parseRate(_base.text), k = parseRate(_km.text), m = parseRate(_min.text);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('বাইকের ভাড়া', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          const Text('ভাড়া = বেস + (কিলোমিটার × রেট) + (মিনিট × রেট)', style: TextStyle(fontSize: 14, color: kMuted)),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 12, children: [
            _field(_base, 'বেস ভাড়া'),
            _field(_km, 'প্রতি কিলোমিটার'),
            _field(_min, 'প্রতি মিনিট'),
          ]),
          const SizedBox(height: 14),
          if (b != null && k != null && m != null)
            Text('উদাহরণ: ৫ কিমি, ১৫ মিনিটের রাইডে ভাড়া ৳${sampleFare(b, k, m, 5, 15)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kGreen)),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
            onPressed: busy ? null : _save,
            child: const Text('রেট রাখুন', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note!, style: const TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// শেষ ১০০টা রাইড, নতুনগুলো ওপরে
class RideList extends StatelessWidget {
  const RideList({super.key});

  static String _time(Object? t) {
    if (t is! Timestamp) return '';
    final d = t.toDate();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year}, ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('rides')
            .orderBy('createdAt', descending: true)
            .limit(100)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Text('পড়া যায়নি: ${snap.error}', style: const TextStyle(color: kRed));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: kGreen));
          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return const Text('এখনো কোনো রাইড বুক হয়নি', style: TextStyle(fontSize: 16, color: kMuted));
          }
          return Column(children: [for (final d in docs) _RideRow(d.reference, d.data(), _time(d.data()['createdAt']))]);
        },
      ),
    );
  }
}

/// রাইডের অবস্থা বাংলায়
(String, Color) rideStatus(Map<String, dynamic> r) => switch (r['status']) {
  'searching' => ('চালক খোঁজা হচ্ছে', kGreen),
  'accepted' => ('চালক আসছেন', kGreen),
  'arrived' => ('চালক পৌঁছেছেন', kGreen),
  'riding' => ('রাইড চলছে', kGreen),
  'done' => ('শেষ হয়েছে', kInk),
  'cancelled' => (
    switch (r['cancelledBy']) {
      'noShow' => 'বাতিল: যাত্রী আসেননি',
      'admin' => 'অ্যাডমিন বন্ধ করেছেন',
      _ => 'যাত্রী বাতিল করেছেন',
    },
    kRed,
  ),
  final other => ('$other', kMuted),
};

class _RideRow extends StatelessWidget {
  const _RideRow(this.ref, this.r, this.time);
  final DocumentReference<Map<String, dynamic>> ref;
  final Map<String, dynamic> r;
  final String time;

  /// ফোন হারানো বা নষ্ট হওয়ায় আটকে থাকা রাইড: বন্ধ না করলে যাত্রী নতুন বুকিং করতে পারেন না
  Future<void> _close(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('রাইডটা বন্ধ করবেন?'),
        content: Text('${r['riderName']}-এর রাইড বাতিল হয়ে যাবে। চলতে থাকা রাইড হলে আগে ফোনে কথা বলে নিন।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ, বন্ধ করুন'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    try {
      await ref.update({'status': 'cancelled', 'cancelledBy': 'admin', 'cancelledAt': FieldValue.serverTimestamp()});
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('বন্ধ করা যায়নি, আবার চেষ্টা করুন')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (status, color) = rideStatus(r);
    final open = const ['searching', 'accepted', 'arrived', 'riding'].contains(r['status']);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r['pickupName']} → ${r['dropName']}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                Text('${r['riderName']} · ${r['riderPhone']}', style: const TextStyle(fontSize: 14, color: kMuted)),
                if (r['driverName'] != null)
                  Text('চালক: ${r['driverName']} · ${r['driverPhone']} · ${r['driverPlate']}',
                      style: const TextStyle(fontSize: 14, color: kMuted)),
                Text('${r['km']} কিমি · ${r['minutes']} মিনিট · $time',
                    style: const TextStyle(fontSize: 14, color: kMuted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('৳${r['fare']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              Text(status, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
              if (r['driverStars'] != null)
                Text('চালক পেয়েছেন ★ ${r['driverStars']}', style: const TextStyle(fontSize: 13, color: kMuted)),
              if (r['riderStars'] != null)
                Text('যাত্রী পেয়েছেন ★ ${r['riderStars']}', style: const TextStyle(fontSize: 13, color: kMuted)),
              if (open)
                TextButton(
                  onPressed: () => _close(context),
                  child: const Text('আটকে গেলে বন্ধ করুন', style: TextStyle(color: kRed)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
