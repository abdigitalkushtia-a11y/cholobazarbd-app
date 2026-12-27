import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'driver_screens.dart';
import 'driver_service.dart';
import 'driver_state.dart';

/// সব পাতার একই কাঠামো: ওপরে শিরোনাম, নিচে স্ক্রল করা অংশ
class _Page extends StatelessWidget {
  const _Page(this.d, this.title, this.children);
  final DriverState d;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DarkHeader(title, onBack: () => d.go(DriverScreenId.home)),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }
}

/// আসল অ্যাপে এখনো রাইড নেই, তাই নমুনা সংখ্যার বদলে সেটাই বলা
Widget _empty(DriverState d, String title, String text) => _Page(d, title, [
  DarkCard(padding: 20, child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: kSoftWhite))),
]);

const _label = TextStyle(fontSize: 13, color: kDarkMuted);
const _section = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white);

/// নমুনা রাইডের ভাড়া আর যাত্রীর রেটিং (ইতিহাস আর কমিশনের পাতায়)
const _tripFares = [95, 120, 70, 85, 110];
const _tripStars = [5, 5, 4, 5, 4];

/// ৪. আয়ের হিসাব: আজ / এই সপ্তাহ / এই মাস
class EarningsPage extends StatefulWidget {
  const EarningsPage(this.d, {super.key});
  final DriverState d;

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage> {
  int period = 0; // ০ = আজ, ১ = সপ্তাহ, ২ = মাস

  // গত ৭ দিনের নমুনা আয় (শনি থেকে শুক্র), শেষেরটা আজ
  static const _week = [520, 780, 610, 900, 450, 700];

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    if (d.live && d.trips.isEmpty) return _empty(d, S.menuEarnings, S.noRidesYet);
    // আসল অ্যাপে শেষ হওয়া রাইড থেকে হিসাব। সপ্তাহ শুরু শনিবার।
    final now = DateTime.now(), today = DateTime(now.year, now.month, now.day);
    List<BookedRide> since(DateTime from, [DateTime? to]) => [
      for (final r in d.trips)
        if (!(r.endedAt ?? now).isBefore(from) && (to == null || (r.endedAt ?? now).isBefore(to))) r,
    ];
    DateTime day(int back) => DateTime(today.year, today.month, today.day - back);
    int sum(List<BookedRide> l) => l.fold(0, (a, r) => a + r.fare);
    int cut(List<BookedRide> l) => l.fold(0, (a, r) => a + (r.commission ?? 0));
    final mine = switch (period) {
      0 => since(today),
      1 => since(day((today.weekday + 1) % 7)),
      _ => since(DateTime(now.year, now.month)),
    };
    final week = d.live
        ? [for (var i = 6; i >= 0; i--) sum(since(day(i), day(i - 1))) - cut(since(day(i), day(i - 1)))]
        : [..._week, d.earnings];
    final fare = d.live ? sum(mine) : switch (period) {
      0 => d.earnings,
      1 => week.reduce((a, b) => a + b),
      _ => 15420 + d.earnings,
    };
    final rides = d.live ? mine.length : switch (period) {
      0 => d.ridesToday,
      1 => 52 + d.ridesToday,
      _ => 196 + d.ridesToday,
    };
    // ডেমোতে নমুনা হিসাব: ভাড়ার ১৫%
    final commission = d.live ? cut(mine) : (fare * 0.15).round();
    final top = [1, ...week].reduce((a, b) => a > b ? a : b);

    return _Page(d, S.menuEarnings, [
      // সময় বাছাই
      Row(
        children: [
          for (final (i, label) in [S.periodToday, S.periodWeek, S.periodMonth].indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: period == i ? kGo : kDarkCard,
                      foregroundColor: period == i ? Colors.white : kSoftWhite,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => setState(() => period = i),
                    child: Text(label, maxLines: 1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),

      // মোট আয়
      DarkCard(
        padding: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.yourIncome, style: _label),
            Text(
              taka(fare - commission),
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: kMint),
            ),
            const SizedBox(height: 12),
            _Row(S.totalFare, taka(fare)),
            _Row(S.commissionWord, '− ${taka(commission)}'),
            _Row(S.ridesWord, digits(rides)),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // গত ৭ দিনের দাগ
      DarkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.last7Days, style: _section),
            const SizedBox(height: 12),
            SizedBox(
              height: 130,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(digits(week[i]), style: TextStyle(fontSize: 10, color: i == 6 ? kMint : kDarkMuted)),
                          const SizedBox(height: 3),
                          Container(
                            height: 80 * week[i] / top,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: i == 6 ? kMint : kDarkLine,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(S.weekDays[d.live ? (day(6 - i).weekday + 1) % 7 : i], style: const TextStyle(fontSize: 11, color: kDarkMuted)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 14, color: kSoftWhite)),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// ৫. রাইডের ইতিহাস
class HistoryPage extends StatelessWidget {
  const HistoryPage(this.d, {super.key});
  final DriverState d;

  @override
  Widget build(BuildContext context) {
    final trips = S.demoTrips;
    if (d.live && d.trips.isEmpty) return _empty(d, S.historyTitle, S.noRidesYet);
    final rows = d.live
        ? [
            for (final r in d.trips)
              ('${r.parcel == null ? '' : '${S.parcel}: ${r.parcel!.what} · '}${S.dayTime(r.endedAt ?? DateTime.now())}', r.pickup.title, r.drop.title, r.fare, r.driverStars ?? 0),
          ]
        : [for (final (i, (time, from, to)) in trips.indexed) (time, from, to, _tripFares[i], _tripStars[i])];
    return _Page(d, S.historyTitle, [
      for (final (time, from, to, fare, stars) in rows) ...[
        DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(time, style: _label)),
                  Text(
                    taka(fare),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              PlaceLine(kMint, from, round: true),
              const SizedBox(height: 4),
              PlaceLine(Colors.white, to, round: false),
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${S.ratingFromPassenger}: ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _label,
                    ),
                  ),
                  for (var s = 1; s <= 5; s++)
                    Icon(
                      s <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 16,
                      color: s <= stars ? kAmber : kDarkMuted,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }
}

/// ৬. প্রোফাইল ও কাগজপত্র
class ProfilePage extends StatelessWidget {
  const ProfilePage(this.d, {super.key});
  final DriverState d;

  @override
  Widget build(BuildContext context) {
    final docs = d.live
        ? [for (final k in docKinds) if (d.record.docs.contains(k)) docName(k)]
        : [S.docNid, S.docLicense, S.docBikePaper, S.docPhoto];
    return _Page(d, S.menuProfile, [
      DarkCard(
        padding: 18,
        child: Column(
          children: [
            Initial(d.displayName.characters.first, radius: 36),
            const SizedBox(height: 8),
            Text(
              d.displayName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: kDarkLine, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_rounded, size: 16, color: kMint),
                  const SizedBox(width: 4),
                  Text(S.approvedByAdmin, style: const TextStyle(fontSize: 13, color: kMint)),
                ],
              ),
            ),
            if (!d.live) const SizedBox(height: 14),
            if (!d.live) Row(
              children: [
                Expanded(child: _Fact(S.ratingWord, '★ ${S.driverRating}')),
                Expanded(child: _Fact(S.totalRides, digits(204 + d.ridesToday))),
                Expanded(child: _Fact(S.memberSince, S.memberSinceValue)),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // বাইক
      DarkCard(
        child: Row(
          children: [
            const Icon(Icons.two_wheeler, color: kMint, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.bikeWord, style: _label),
                  Text(d.live ? d.record.model : S.bikeModel, style: const TextStyle(fontSize: 15, color: Colors.white)),
                  Text(
                    d.live ? d.record.plate : S.bikePlate,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),

      // কাগজপত্র
      Text(S.documents, style: _section),
      const SizedBox(height: 8),
      for (final doc in docs) ...[
        DarkCard(
          child: Row(
            children: [
              const Icon(Icons.description_rounded, color: kDarkMuted, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(doc, style: const TextStyle(fontSize: 15, color: Colors.white)),
              ),
              const Icon(Icons.check_circle_rounded, color: kMint, size: 18),
              const SizedBox(width: 4),
              Text(S.docApproved, style: const TextStyle(fontSize: 13, color: kMint)),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
      Text(S.docsPrivateNote, style: _label),
      const SizedBox(height: 16),
      SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: kSoftWhite,
            side: const BorderSide(color: kDarkLine, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () => d.go(DriverScreenId.language),
          icon: const Icon(Icons.translate),
          label: Text(S.changeLanguage, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFFF8A80),
            side: const BorderSide(color: kDarkLine, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: d.logout,
          icon: const Icon(Icons.logout),
          label: Text(S.logout, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      ),
    ]);
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: kDarkMuted),
        ),
      ],
    );
  }
}

/// ৭. কমিশন পরিশোধ
class CommissionPage extends StatelessWidget {
  const CommissionPage(this.d, {super.key});
  final DriverState d;

  @override
  Widget build(BuildContext context) {
    // সময়, গন্তব্য, ভাড়া, কমিশন
    final rows = d.live
        ? [
            for (final r in d.trips.where((r) => r.commission != null).take(20))
              (S.dayTime(r.endedAt ?? DateTime.now()), r.drop.title, r.fare, r.commission!),
          ]
        : [
            for (final (i, (time, _, to)) in S.demoTrips.indexed)
              (time, to, _tripFares[i], partOf(_tripFares[i], 15)),
          ];
    final left = (d.commissionLimit - d.commissionDue).clamp(0, d.commissionLimit);
    return _Page(d, S.commissionWord, [
      CommissionCard(d),
      const SizedBox(height: 6),
      Text(
        d.blocked ? '${S.blockedTitle}: ${S.blockedText}' : S.beforeLimit(left),
        style: d.blocked ? const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kSoftRed) : _label,
      ),
      const SizedBox(height: 14),
      DarkCard(
        child: Text(S.commissionExplain, style: const TextStyle(fontSize: 14, color: kSoftWhite, height: 1.5)),
      ),
      const SizedBox(height: 18),

      Text(S.howToPay, style: _section),
      const SizedBox(height: 8),
      DarkCard(
        child: Row(
          children: [
            const Icon(Icons.storefront_rounded, color: kMint),
            const SizedBox(width: 12),
            Expanded(
              child: Text(S.payAtOffice, style: const TextStyle(fontSize: 15, color: Colors.white)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      DarkCard(
        child: Row(
          children: [
            const Icon(Icons.phone_android_rounded, color: kDarkMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(S.payBkashSoon, style: const TextStyle(fontSize: 14, color: kDarkMuted)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),

      if (rows.isNotEmpty) ...[
        Text(S.recentCommission, style: _section),
        const SizedBox(height: 8),
      ],
      for (final (time, to, fare, commission) in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: DarkCard(
            padding: 12,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        to,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                      Text('$time · ${S.fareToCommission(fare)}', style: _label),
                    ],
                  ),
                ),
                Text(
                  '+ ${taka(commission)}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kAmber),
                ),
              ],
            ),
          ),
        ),
    ]);
  }
}

/// ৮. অ্যাডমিনের ঘোষণা
class NoticesPage extends StatefulWidget {
  const NoticesPage(this.d, {super.key});
  final DriverState d;

  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  DriverState get d => widget.d;
  late final _news = d.service.notices();

  @override
  Widget build(BuildContext context) {
    if (!d.live) return _list(S.demoNotices);
    return StreamBuilder(
      stream: _news,
      builder: (context, snap) {
        if (snap.hasError) return _empty(d, S.noticesTitle, S.newsFailed);
        final all = snap.data;
        if (all == null) {
          return _Page(d, S.noticesTitle, const [Center(child: CircularProgressIndicator(color: kMint))]);
        }
        if (all.isEmpty) return _empty(d, S.noticesTitle, S.noNoticesYet);
        return _list([for (final n in all) (S.dayTime(n.at ?? DateTime.now()), n.shownTitle, n.shownBody)]);
      },
    );
  }

  Widget _list(List<(String, String, String)> notices) {
    return _Page(d, S.noticesTitle, [
      for (final (date, title, body) in notices) ...[
        DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.campaign_rounded, color: kMint, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(body, style: const TextStyle(fontSize: 14, color: kSoftWhite, height: 1.5)),
              const SizedBox(height: 4),
              Text(date, style: _label),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }
}
