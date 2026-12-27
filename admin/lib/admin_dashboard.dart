import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_drivers.dart';
import 'admin_map.dart';
import 'colors.dart';
import 'ride_data.dart';

// ধাপ ৬: ড্যাশবোর্ড আর রিপোর্ট

class NumberCard extends StatelessWidget {
  const NumberCard(this.label, this.value, {super.key, this.onTap});
  final String label, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 170,
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 14, color: kMuted)),
              FittedBox(
                child: Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kInk)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// null = এখনো আসেনি বা পড়া যায়নি, তখন "—"
class DashboardData {
  const DashboardData({this.today, this.online, this.running, this.stuck, this.pending, this.shops, this.complaints});
  final RideSums? today;
  final int? online, running, stuck, pending, shops, complaints;
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key, required this.open});

  /// মেনুর একটা অংশ খোলা, নাম দিয়ে
  final ValueChanged<String> open;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final _db = FirebaseFirestore.instance;
  final _subs = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _todaySub;
  Timer? _tick;
  late DateTime _day;
  List<Data>? _today, _active;
  int? _online, _pending, _shops, _complaints;

  @override
  void initState() {
    super.initState();
    _watchToday();
    _listen(activeRides(), (q) => _active = [for (final d in q.docs) d.data()], () => _active = null);
    _listen(onlineDrivers(adminLive()), (v) => _online = v.length, () => _online = null);
    _listen(
      _db.collection('drivers').where('status', isEqualTo: 'pending').limit(100).snapshots(),
      (q) => _pending = q.docs.length,
      () => _pending = null,
    );
    _listen(
      _db.collection('shops').where('status', isEqualTo: 'pending').limit(100).snapshots(),
      (q) => _shops = q.docs.length,
      () => _shops = null,
    );
    _listen(
      _db.collection('complaints').where('status', isEqualTo: 'new').limit(100).snapshots(),
      (q) => _complaints = q.docs.length,
      () => _complaints = null,
    );
    // আটকে থাকা রাইড আর রাত ১২টার পর নতুন দিন
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (dayStart(DateTime.now()) != _day) _watchToday();
      setState(() {});
    });
  }

  StreamSubscription<T> _listen<T>(Stream<T> s, void Function(T) take, VoidCallback fail) {
    final sub = s.listen((v) => setState(() => take(v)), onError: (Object _) => setState(fail));
    _subs.add(sub);
    return sub;
  }

  void _watchToday() {
    _todaySub?.cancel();
    _today = null;
    _day = dayStart(DateTime.now());
    _todaySub = _listen<QuerySnapshot<Data>>(
      _db
          .collection('rides')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(_day))
          .limit(2000)
          .snapshots(),
      (q) => _today = [for (final d in q.docs) d.data()],
      () => _today = null,
    );
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now(), active = _active;
    return DashboardView(
      DashboardData(
        today: _today == null ? null : RideSums(_today!),
        online: _online,
        running: active?.length,
        stuck: active?.where((r) => isStuck(r, now)).length,
        pending: _pending,
        shops: _shops,
        complaints: _complaints,
      ),
      open: widget.open,
    );
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView(this.d, {super.key, required this.open});
  final DashboardData d;
  final ValueChanged<String> open;

  Widget _todo(String label, int? n, String unit, String section) {
    final waiting = (n ?? 0) > 0;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 52,
      onTap: () => open(section),
      title: Text(label, style: const TextStyle(fontSize: 16, color: kInk)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            n == null ? '—' : waiting ? '${bn(n)}$unit' : 'নেই',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: waiting ? kRed : kMuted),
          ),
          const Icon(Icons.chevron_right, color: kMuted),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String n(int? v) => v == null ? '—' : bn(v);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            NumberCard('আজকের রাইড', n(d.today?.total), onTap: () => open('অর্ডারের ইতিহাস')),
            NumberCard('আজ শেষ হয়েছে', n(d.today?.done), onTap: () => open('অর্ডারের ইতিহাস')),
            NumberCard('আজকের মোট ভাড়া', d.today == null ? '—' : taka(d.today!.fare), onTap: () => open('রিপোর্ট')),
            NumberCard('অনলাইন চালক', n(d.online), onTap: () => open('লাইভ ম্যাপ')),
            NumberCard('এখন চলছে', n(d.running), onTap: () => open('লাইভ ম্যাপ')),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('আপনার অপেক্ষায়', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              _todo('নতুন চালকের আবেদন', d.pending, 'টা', 'চালক অনুমোদন'),
              _todo('নতুন দোকানের আবেদন', d.shops, 'টা', 'দোকান'),
              _todo('নতুন অভিযোগ', d.complaints, 'টা', 'অভিযোগ'),
              _todo('অনেকক্ষণ আটকে থাকা রাইড', d.stuck, 'টা', 'অর্ডারের ইতিহাস'),
            ],
          ),
        ),
      ],
    );
  }
}

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  int days = 7;
  late Future<List<Data>> _rides = _load();

  /// একবারে সবচেয়ে বেশি এত রাইড পড়া হয়, ফ্রি সীমা (দিনে ৫০ হাজার) বাঁচাতে
  static const most = 5000;

  Future<List<Data>> _load() async {
    final q = await FirebaseFirestore.instance
        .collection('rides')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart(DateTime.now(), days - 1)))
        .orderBy('createdAt', descending: true)
        .limit(most)
        .get();
    return [for (final d in q.docs) d.data()];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final (n, name) in const [(1, 'আজ'), (7, '৭ দিন'), (30, '৩০ দিন')])
              ChoiceChip(
                label: Text(name),
                selected: n == days,
                showCheckmark: false,
                selectedColor: kGreenLight,
                onSelected: (_) => setState(() {
                  days = n;
                  _rides = _load();
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Data>>(
          future: _rides,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: kGreen));
            }
            if (snap.hasError) return const Panel(child: Text('রিপোর্ট আনা যায়নি', style: TextStyle(color: kRed)));
            return ReportView(snap.data!, days: days, full: snap.data!.length < most);
          },
        ),
      ],
    );
  }
}

class ReportView extends StatelessWidget {
  const ReportView(this.rides, {super.key, required this.days, this.full = true});
  final List<Data> rides;
  final int days;

  /// false = সীমার বেশি রাইড ছিল, সব পড়া হয়নি
  final bool full;

  @override
  Widget build(BuildContext context) {
    final s = RideSums(rides);
    final bars = donePerDay(rides, days, DateTime.now());
    final top = bars.fold(1, (a, b) => b.$2 > a ? b.$2 : a);
    const names = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহ', 'শুক্র', 'শনি', 'রবি'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!full)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('রাইড অনেক বেশি, তাই শুধু শেষ ৫,০০০টার হিসাব দেখানো হচ্ছে', style: TextStyle(color: kRed)),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            NumberCard('মোট বুকিং', bn(s.total)),
            NumberCard('শেষ হওয়া রাইড', bn(s.done)),
            NumberCard('বাতিল', bn(s.cancelled)),
            NumberCard('মোট ভাড়া', taka(s.fare)),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          child: Text(
            s.best == null ? 'এই সময়ে কোনো রাইড শেষ হয়নি' : 'সেরা চালক: ${s.best!.$1} · ${bn(s.best!.$2)}টা রাইড',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
          ),
        ),
        if (days > 1) ...[
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('কোন দিন কত রাইড শেষ হয়েছে',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 190,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (i, (day, n)) in bars.indexed)
                        Expanded(
                          child: Tooltip(
                            message: '${bn('${day.day}/${day.month}')}: ${bn(n)}টা',
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (days <= 7) Text(bn(n), style: const TextStyle(fontSize: 13, color: kInk)),
                                Container(
                                  height: 135.0 * n / top + 1,
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  constraints: const BoxConstraints(maxWidth: 48),
                                  decoration: const BoxDecoration(
                                    color: kGreen,
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                                  ),
                                ),
                                SizedBox(
                                  height: 22,
                                  child: OverflowBox(
                                    maxWidth: 60,
                                    child: Text(
                                      days <= 7
                                          ? names[day.weekday - 1]
                                          : (days - 1 - i) % 7 == 0
                                          ? bn('${day.day}/${day.month}')
                                          : '',
                                      style: const TextStyle(fontSize: 12, color: kMuted),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
