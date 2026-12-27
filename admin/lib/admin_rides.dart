import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_ride_page.dart';
import 'colors.dart';
import 'ride_data.dart';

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
    if (loading) return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
    if (loadFailed) {
      return Panel(
        child: Row(children: [
          Expanded(child: Text('রেট পড়া যায়নি', style: TextStyle(color: kRed))),
          TextButton(onPressed: _load, child: const Text('আবার চেষ্টা করুন')),
        ]),
      );
    }
    final b = parseRate(_base.text), k = parseRate(_km.text), m = parseRate(_min.text);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('বাইকের ভাড়া', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          Text('ভাড়া = বেস + (কিলোমিটার × রেট) + (মিনিট × রেট)', style: TextStyle(fontSize: 14, color: kMuted)),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 12, children: [
            _field(_base, 'বেস ভাড়া'),
            _field(_km, 'প্রতি কিলোমিটার'),
            _field(_min, 'প্রতি মিনিট'),
          ]),
          const SizedBox(height: 14),
          if (b != null && k != null && m != null)
            Text('উদাহরণ: ৫ কিমি, ১৫ মিনিটের রাইডে ভাড়া ৳${sampleFare(b, k, m, 5, 15)}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kAccent)),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
            onPressed: busy ? null : _save,
            child: const Text('রেট রাখুন', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// রাইডের তালিকা: নাম, ফোন, তারিখ আর অবস্থা দিয়ে খোঁজা যায়।
/// শুরুতে শেষ ১০০টা রাইড। তারিখ বাছলে সেই দিনের সব, পুরো ফোন নম্বর লিখলে সেই নম্বরের সব।
class RideList extends StatefulWidget {
  const RideList({super.key});

  @override
  State<RideList> createState() => _RideListState();
}

class _RideListState extends State<RideList> {
  final _text = TextEditingController();
  DateTime? day;
  String phone = '';

  /// 'all', 'active', 'done' বা 'cancelled'
  String status = 'all';

  /// null = সব, নইলে serviceOf-এর নাম
  String? service;
  late Stream<QuerySnapshot<Data>> _rides = _query();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot<Data>> _query() {
    final all = FirebaseFirestore.instance.collection('rides');
    if (phone.isNotEmpty) {
      return all
          .where(Filter.or(Filter('riderPhone', isEqualTo: phone), Filter('driverPhone', isEqualTo: phone)))
          .limit(500)
          .snapshots();
    }
    final sorted = all.orderBy('createdAt', descending: true);
    final d = day;
    if (d == null) return sorted.limit(100).snapshots();
    return sorted
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart(d)))
        .where('createdAt', isLessThan: Timestamp.fromDate(dayStart(d, -1)))
        .limit(1000)
        .snapshots();
  }

  void _typed(String s) {
    final n = ascii(s).replaceAll(RegExp(r'[\s-]'), '');
    final full = RegExp(r'^(01\d{9}|\+\d{8,15})$').hasMatch(n) ? n : '';
    setState(() {
      if (full != phone) {
        phone = full;
        _rides = _query();
      }
    });
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: day ?? now,
      firstDate: DateTime(2026),
      lastDate: now,
      helpText: 'কোন দিনের রাইড?',
      cancelText: 'না',
      confirmText: 'দেখুন',
    );
    if (d == null || !mounted) return;
    setState(() {
      day = d;
      _rides = _query();
    });
  }

  bool _shown(Data r) {
    final t = timeOf(r['createdAt']);
    return rideMatches(r, _text.text)
        && (service == null || serviceOf(r) == service)
        && (day == null || (t != null && dayStart(t) == dayStart(day!)))
        && switch (status) {
          'active' => isActive(r),
          'all' => true,
          _ => r['status'] == status,
        };
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _text,
            onChanged: _typed,
            decoration: InputDecoration(
              hintText: 'নাম, ফোন, বাইকের নম্বর, জায়গা বা জিনিস',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: kGround,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (v, name) in const [
                (null, 'সব সেবা'),
                ('ride', 'রাইড'),
                ('parcel', 'পার্সেল'),
                ('shop', 'দোকান'),
              ])
                ChoiceChip(
                  label: Text(name),
                  selected: v == service,
                  showCheckmark: false,
                  selectedColor: kGreenLight,
                  onSelected: (_) => setState(() => service = v),
                ),
              for (final (k, name) in const [
                ('all', 'সব অবস্থা'),
                ('active', 'চলছে'),
                ('done', 'শেষ'),
                ('cancelled', 'বাতিল'),
              ])
                ChoiceChip(
                  label: Text(name),
                  selected: k == status,
                  showCheckmark: false,
                  selectedColor: kGreenLight,
                  onSelected: (_) => setState(() => status = k),
                ),
              InputChip(
                avatar: const Icon(Icons.calendar_today, size: 16),
                label: Text(day == null ? 'তারিখ' : bn('${day!.day}/${day!.month}/${day!.year}')),
                onPressed: _pickDay,
                onDeleted: day == null
                    ? null
                    : () => setState(() {
                        day = null;
                        _rides = _query();
                      }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Data>>(
            stream: _rides,
            builder: (context, snap) {
              if (snap.hasError) return Text('পড়া যায়নি: ${snap.error}', style: TextStyle(color: kRed));
              if (snap.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: kAccent));
              }
              final docs = [...snap.data!.docs.where((d) => _shown(d.data()))]
                ..sort((a, b) => (timeOf(b.data()['createdAt']) ?? DateTime.now())
                    .compareTo(timeOf(a.data()['createdAt']) ?? DateTime.now()));
              final recent = day == null && phone.isEmpty;
              final sums = orderSums(docs.map((d) => d.data()));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OrderSumsBar(sums),
                  const SizedBox(height: 8),
                  Text(
                    '${bn(docs.length)}টা অর্ডার${recent ? ' (শেষ ১০০টার মধ্যে। পুরোনো খুঁজতে তারিখ বা পুরো ফোন নম্বর দিন)' : ''}',
                    style: TextStyle(fontSize: 14, color: kMuted),
                  ),
                  for (final d in docs) RideRow(d.data(), onTap: () => openRide(context, d.reference)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// নিচের তালিকার যোগফল (শুধু শেষ হওয়া অর্ডার)
class OrderSumsBar extends StatelessWidget {
  const OrderSumsBar(this.s, {super.key});
  final ({int done, int money, int commission}) s;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(12)),
    child: Wrap(
      spacing: 28,
      runSpacing: 8,
      children: [
        for (final (label, value) in [
          ('শেষ হয়েছে', '${bn(s.done)}টা'),
          ('মোট লেনদেন', taka(s.money)),
          ('আপনার কমিশন', taka(s.commission)),
        ])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 14, color: kMuted)),
              Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk)),
            ],
          ),
      ],
    ),
  );
}

/// রাইডের অবস্থা বাংলায়
(String, Color) rideStatus(Map<String, dynamic> r) => switch (r['status']) {
  'placed' => ('দোকানের উত্তরের অপেক্ষা', kAccent),
  'cooking' => ('দোকানে তৈরি হচ্ছে', kAccent),
  'searching' => ('চালক খোঁজা হচ্ছে', kAccent),
  'accepted' => (r['shopId'] != null ? 'চালক দোকানে যাচ্ছেন' : 'চালক আসছেন', kAccent),
  'arrived' => (r['shopId'] != null ? 'চালক দোকানে' : 'চালক পৌঁছেছেন', kAccent),
  'riding' => (r['shopId'] != null ? 'জিনিস যাচ্ছে' : 'রাইড চলছে', kAccent),
  'done' => ('শেষ হয়েছে', kInk),
  'cancelled' => (
    switch (r['cancelledBy']) {
      'noShow' when r['shopId'] != null => 'বাতিল: দোকান জিনিস দিতে পারেনি',
      'shop' => 'দোকান বাদ দিয়েছে',
      'returned' => 'ক্রেতাকে পাওয়া যায়নি, ফেরত',
      'noShow' => 'বাতিল: যাত্রী আসেননি',
      'admin' => 'অ্যাডমিন বন্ধ করেছেন',
      _ => r['shopId'] != null ? 'ক্রেতা বাতিল করেছেন' : 'যাত্রী বাতিল করেছেন',
    },
    kRed,
  ),
  final other => ('$other', kMuted),
};

/// ফোন হারানো বা নষ্ট হওয়ায় আটকে থাকা রাইড: বন্ধ না করলে যাত্রী নতুন বুকিং করতে পারেন না
Future<void> closeRide(BuildContext context, DocumentReference<Data> ref, Data r) async {
  final messenger = ScaffoldMessenger.of(context);
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('রাইডটা বন্ধ করবেন?'),
      content: Text('${r['riderName']}-এর রাইড বাতিল হয়ে যাবে। চলতে থাকা রাইড হলে আগে ফোনে কথা বলে নিন।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kDanger),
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

/// তালিকার একটা সারি, চাপলে পুরো বিবরণ আর পথ
class RideRow extends StatelessWidget {
  const RideRow(this.r, {super.key, required this.onTap});
  final Data r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (status, color) = rideStatus(r);
    final parcel = parcelOf(r), order = orderOf(r);
    final muted = TextStyle(fontSize: 14, color: kMuted);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${r['pickupName']} → ${r['dropName']}',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                  if (parcel != null)
                    Text('পার্সেল: ${parcel['what']}, ${bn(parcel['kg'])} কেজি পর্যন্ত',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kAccent)),
                  if (order != null)
                    Text('দোকান: ${orderItems(r).map((i) => '${i['name']} × ${bn(i['n'])}').join(', ')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kAccent)),
                  Text('${order != null ? 'ক্রেতা' : parcel == null ? 'যাত্রী' : 'প্রেরক'}: ${r['riderName']} · ${phoneText(r['riderPhone'])}', style: muted),
                  if (r['driverName'] != null)
                    Text('চালক: ${r['driverName']} · ${phoneText(r['driverPhone'])}', style: muted),
                  Text(dayClock(timeOf(r['createdAt'])), style: muted),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(taka(paidOf(r)),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
                Text(status, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
                if (isStuck(r, DateTime.now()))
                  Text('আটকে আছে', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kRed)),
              ],
            ),
            Icon(Icons.chevron_right, color: kMuted),
          ],
        ),
      ),
    );
  }
}
