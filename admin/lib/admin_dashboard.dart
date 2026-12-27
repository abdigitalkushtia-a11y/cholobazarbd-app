import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_drivers.dart';
import 'admin_map.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// ধাপ ৬: ড্যাশবোর্ড আর রিপোর্ট

class NumberCard extends StatelessWidget {
  const NumberCard(this.label, this.value, {super.key, this.onTap});
  final String label, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 170,
    child: Material(
      color: kCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 14, color: kMuted)),
              FittedBox(
                child: Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kInk)),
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
      title: Text(label, style: TextStyle(fontSize: 16, color: kInk)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            n == null ? '—' : waiting ? '${bn(n)}$unit' : t('নেই', 'None'),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: waiting ? kRed : kMuted),
          ),
          Icon(Icons.chevron_right, color: kMuted),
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
            NumberCard(t('আজকের রাইড', 'Rides today'), n(d.today?.total), onTap: () => open(t('অর্ডারের ইতিহাস', 'Order history'))),
            NumberCard(t('আজ শেষ হয়েছে', 'Completed today'), n(d.today?.done), onTap: () => open(t('অর্ডারের ইতিহাস', 'Order history'))),
            NumberCard(t('আজকের মোট ভাড়া', 'Total fare today'), d.today == null ? '—' : taka(d.today!.fare), onTap: () => open(t('রিপোর্ট', 'Reports'))),
            NumberCard(t('অনলাইন চালক', 'Drivers online'), n(d.online), onTap: () => open(t('লাইভ ম্যাপ', 'Live map'))),
            NumberCard(t('এখন চলছে', 'Running now'), n(d.running), onTap: () => open(t('লাইভ ম্যাপ', 'Live map'))),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('আপনার অপেক্ষায়', 'Waiting for you'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              _todo(t('নতুন চালকের আবেদন', 'New driver applications'), d.pending, t('টা', ''), t('চালক অনুমোদন', 'Driver approval')),
              _todo(t('নতুন দোকানের আবেদন', 'New shop applications'), d.shops, t('টা', ''), t('দোকান', 'Shops')),
              _todo(t('নতুন অভিযোগ', 'New complaints'), d.complaints, t('টা', ''), t('অভিযোগ', 'Complaints')),
              _todo(t('অনেকক্ষণ আটকে থাকা রাইড', 'Rides stuck for a long time'), d.stuck, t('টা', ''), t('অর্ডারের ইতিহাস', 'Order history')),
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
            for (final (n, name) in [(1, t('আজ', 'Today')), (7, t('৭ দিন', '7 days')), (30, t('৩০ দিন', '30 days'))])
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
              return Center(child: CircularProgressIndicator(color: kAccent));
            }
            if (snap.hasError) return Panel(child: Text(t('রিপোর্ট আনা যায়নি', 'Could not load the report'), style: TextStyle(color: kRed)));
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
    final names = [t('সোম', 'Mon'), t('মঙ্গল', 'Tue'), t('বুধ', 'Wed'), t('বৃহ', 'Thu'), t('শুক্র', 'Fri'), t('শনি', 'Sat'), t('রবি', 'Sun')];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!full)
          Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(t('রাইড অনেক বেশি, তাই শুধু শেষ ৫,০০০টার হিসাব দেখানো হচ্ছে', 'There are too many rides, so only the last 5,000 are counted'), style: TextStyle(color: kRed)),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            NumberCard(t('মোট বুকিং', 'Total bookings'), bn(s.total)),
            NumberCard(t('শেষ হওয়া রাইড', 'Completed rides'), bn(s.done)),
            NumberCard(t('বাতিল', 'Cancelled'), bn(s.cancelled)),
            NumberCard(t('মোট ভাড়া', 'Total fare'), taka(s.fare)),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          child: Text(
            s.best == null ? t('এই সময়ে কোনো রাইড শেষ হয়নি', 'No ride was completed in this period') : t('সেরা চালক: ${s.best!.$1} · ${bn(s.best!.$2)}টা রাইড', 'Best driver: ${s.best!.$1} · ${bn(s.best!.$2)} rides'),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
          ),
        ),
        if (days > 1) ...[
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('কোন দিন কত রাইড শেষ হয়েছে', 'Rides completed each day'),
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
                            message: t('${bn('${day.day}/${day.month}')}: ${bn(n)}টা', '${bn('${day.day}/${day.month}')}: ${bn(n)}'),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (days <= 7) Text(bn(n), style: TextStyle(fontSize: 13, color: kInk)),
                                Container(
                                  height: 135.0 * n / top + 1,
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  constraints: const BoxConstraints(maxWidth: 48),
                                  decoration: BoxDecoration(
                                    color: kAccent,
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
                                      style: TextStyle(fontSize: 12, color: kMuted),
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
