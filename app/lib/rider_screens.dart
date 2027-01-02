import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'shop_screens.dart';
import 'booking_screens.dart';

TextStyle get _title => TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);

/// ১. হোম স্ক্রিন
class HomeScreen extends StatefulWidget {
  const HomeScreen(this.app, {super.key});
  final AppState app;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    // প্রথম ছবি আঁকার পর: লোকেশন আর আগের বুকিং দেখা
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      app.enterHome();
      final note = app.takeHomeNote();
      if (note != null) showDemoNote(context, note);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // নিচের প্যানেলের ওপরের অংশে আসল ম্যাপ
        Positioned.fill(
          child: FractionallySizedBox(
            alignment: Alignment.topCenter,
            heightFactor: 0.48,
            child: LiveMap(tiles: app.geo.live, center: app.me, me: app.me),
          ),
        ),

        // ওপরে লোগো আর ভাষা বাটন
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ছোট পর্দায় নাম জায়গা না পেলে শেষে "…" দেখাবে, ভেঙে যাবে না
              Flexible(
                child: _FloatingPill(
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: CholoBazarBDWordmark(size: 28),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // আমার অ্যাকাউন্ট: নাম, নম্বর আর লগআউট
              _FloatingPill(
                onTap: () => showMyAccount(context, app),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.person_rounded, size: 22, color: kAccent, semanticLabel: S.account),
                ),
              ),
              const SizedBox(width: 8),
              _FloatingPill(
                onTap: () => app.go(Screen.language),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.translate, size: 18, color: kAccent, semanticLabel: S.changeLanguage),
                      const SizedBox(width: 6),
                      Text(
                        S.otherLanguageName,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // অ্যাডমিনের ঘোষণা: ওপরের সারিতে জায়গা কম, তাই ঠিক নিচে
        Positioned(
          top: 66,
          right: 12,
          child: Row(
            children: [
              // আমার অর্ডার: আগের সব রাইড আর পার্সেল
              _FloatingPill(
                onTap: () => app.go(Screen.orders),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.receipt_long_rounded, size: 22, color: kAccent, semanticLabel: S.myOrders),
                ),
              ),
              const SizedBox(width: 8),
              _FloatingPill(
                onTap: () => app.go(Screen.notices),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.notifications_rounded, size: 22, color: kAccent, semanticLabel: S.newsTitle),
                ),
              ),
            ],
          ),
        ),

        // নিচ থেকে টেনে তোলা যায় এমন প্যানেল
        DraggableScrollableSheet(
          initialChildSize: 0.56,
          minChildSize: 0.56,
          maxChildSize: 0.92,
          snap: true,
          builder: (context, scroll) {
            return Container(
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, -4))],
              ),
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                children: [
                  // টেনে তোলার হাতল
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(S.greeting, style: _muted),
                  Text(S.whereTo, style: _title),
                  const SizedBox(height: 14),

                  // গন্তব্য খোঁজা
                  Material(
                    color: kGround,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: app.openDestination,
                      child: SizedBox(
                        height: 56,
                        child: Row(
                          children: [
                            const SizedBox(width: 16),
                            Icon(Icons.search_rounded, color: kInk, size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                S.enterDestination,
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: kMuted),
                              ),
                            ),
                            Icon(Icons.arrow_forward_rounded, color: kAccent),
                            const SizedBox(width: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // নিজের জায়গা। সমস্যা থাকলে চাপলে ঠিক করার চেষ্টা
                  InkWell(
                    onTap: app.geoProblem != null ? app.fixLocation : () => app.openDestination(forPickup: true),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        children: [
                          Icon(Icons.my_location, size: 18, color: app.geoProblem == null ? kAccent : kRed),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              locationText(app),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, color: app.geoProblem == null ? kAccent : kRed),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // সেবাসমূহ
                  Text(
                    S.services,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ServiceTile(
                        S.vehicleName('bike'),
                        Icons.two_wheeler,
                        tint(0xFFDDF1E8),
                        true,
                        () => app.openVehicles.contains('bike')
                            ? app.openDestination()
                            : showDemoNote(context, S.vehicleOff('bike')),
                      ),
                      ServiceTile(
                        S.vehicleName('auto'),
                        vehicleIcon('auto'),
                        tint(0xFFFFF1D6),
                        false,
                        () => app.openVehicles.contains('auto')
                            ? app.openDestination(vehicle: 'auto')
                            : showDemoNote(context, S.vehicleOff('auto')),
                      ),
                      ServiceTile(
                        S.vehicleName('car'),
                        vehicleIcon('car'),
                        tint(0xFFE3ECFA),
                        false,
                        () => app.openVehicles.contains('car')
                            ? app.openDestination(vehicle: 'car')
                            : showDemoNote(context, S.vehicleOff('car')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // প্রোমো: অ্যাডমিন কোনো কোড চালু রাখলে তবেই
                  if (app.offer case final offer?)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(colors: [kGreen, Color(0xFF12A07B)]),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  S.promoOffer(offer.percent, offer.max),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: kCard,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  S.promoLine(offer.code, offer.until),
                                  style: const TextStyle(fontSize: 13, color: Color(0xFFD5F0E6)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.local_offer_rounded, color: kCard, size: 26),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// ম্যাপের ওপর ভাসমান সাদা বোতাম/চিপ
class _FloatingPill extends StatelessWidget {
  const _FloatingPill({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kCard,
      elevation: 3,
      shadowColor: const Color(0x40000000),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(height: 46, child: Center(widthFactor: 1, child: child)),
      ),
    );
  }
}

class ServiceTile extends StatelessWidget {
  const ServiceTile(this.label, this.icon, this.tint, this.main, this.onTap, {super.key, this.note});
  final String label;
  final IconData icon;
  final Color tint;
  final bool main;
  final VoidCallback onTap;

  /// নামের নিচে ছোট লেখা, যেমন "শিগগির"
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(16),
                  border: main ? Border.all(color: kAccent, width: 2) : null,
                ),
                child: Icon(icon, color: kInk, size: 30),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: main ? FontWeight.w700 : FontWeight.w600, color: kInk),
              ),
              if (note != null) Text(note!, style: TextStyle(fontSize: 12, color: kMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// পেমেন্টের ছোট বোতাম: নগদ / bKash / Nagad
class PayChip extends StatelessWidget {
  const PayChip(this.id, this.selected, this.onTap, {super.key});
  final String id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = id == 'cash' ? Icons.payments_outlined : Icons.account_balance_wallet_outlined;
    return Material(
      color: selected ? kInk : kCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? kInk : kLine),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? kCard : kInk),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  S.payName(id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: selected ? kCard : kInk),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ৩. চালক খোঁজা
class SearchScreen extends StatelessWidget {
  const SearchScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final v = app.vehicle;
    final icon = vehicleIcon(v.id);
    return Stack(
      children: [
        // ম্যাপ আর আপনার অবস্থান ঘিরে ঢেউ
        Positioned.fill(
          child: FractionallySizedBox(
            alignment: Alignment.topCenter,
            heightFactor: 0.6,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: LiveMap(
                      tiles: app.geo.live,
                      center: app.ride?.pickup.point,
                      pickup: app.ride?.pickup.point ?? kushtiaCenter,
                    ),
                  ),
                ),
                if (!app.noDriver) const Positioned.fill(child: _SearchPulse()),
              ],
            ),
          ),
        ),

        // নিচের শিট
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, -4))],
            ),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.noDriver ? S.noDriverTitle : S.searchLive,
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: kInk, height: 1.3),
                ),
                const SizedBox(height: 2),
                Text(
                  !app.waitingLive
                      ? S.searchingHint
                      : app.noDriver
                      ? S.noDriverHint
                      : app.searchTrouble
                      ? S.searchTrouble
                      : app.asked > 0
                      ? S.askingDriver(app.asked)
                      : S.searchLiveHint,
                  style: _muted,
                ),
                const SizedBox(height: 14),
                if (!app.noDriver) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(minHeight: 5, color: kAccent, backgroundColor: kGreenLight),
                  ),
                  const SizedBox(height: 18),
                ],
                _routeSummary(app),
                const SizedBox(height: 12),

                // কোন গাড়ি, ভাড়া আর পেমেন্ট
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: tint(0xFFDDF1E8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(app.isErrand ? Icons.shopping_basket_rounded : app.isParcel ? Icons.inventory_2_rounded : icon, color: kInk, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.isErrand ? S.listBazar : app.isParcel ? S.parcel : v.name,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                          ),
                          Text(
                            app.isErrand ? '${S.goodsPrice}: ${S.upToTaka(app.ride!.errand!.limit)}' : app.payName,
                            style: TextStyle(fontSize: 13, color: kMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      taka(app.shownFare),
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (app.noDriver) ...[
                  PrimaryButton(
                    S.searchAgain,
                    onTap: () async {
                      final problem = await app.searchAgain();
                      if (problem != null && context.mounted) showDemoNote(context, problem);
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kRed,
                      side: const BorderSide(color: Color(0xFFE8C4C1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(fontFamily: kFont, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    onPressed: () async {
                      final problem = await app.cancelRide();
                      if (problem != null && context.mounted) showDemoNote(context, problem);
                    },
                    child: Text(S.cancel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// আপনার অবস্থান থেকে বাইরের দিকে ছড়িয়ে পড়া সবুজ ঢেউ (রাডারের মতো)
class _SearchPulse extends StatefulWidget {
  const _SearchPulse();

  @override
  State<_SearchPulse> createState() => _SearchPulseState();
}

class _SearchPulseState extends State<_SearchPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(child: CustomPaint(painter: _PulsePainter(_c))),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  @override
  void paint(Canvas canvas, Size size) {
    // ওঠার জায়গা ম্যাপের ঠিক মাঝখানে
    final center = size.center(Offset.zero);
    // তিনটা ঢেউ, একটার পর একটা
    for (var i = 0; i < 3; i++) {
      final t = (anim.value + i / 3) % 1.0;
      final radius = 20 + t * 130;
      final alpha = (1 - t) * 0.35;
      canvas.drawCircle(center, radius, Paint()..color = kAccent.withValues(alpha: alpha * 0.5));
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = kAccent.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) => false;
}

/// রাইডের আসল ম্যাপ: চালকের বাইক, ওঠার জায়গা আর গন্তব্য
Widget _tripMap(AppState app) {
  final r = app.ride!;
  final riding = r.status == RideStatus.riding;
  return LiveMap(
    tiles: app.geo.live,
    center: app.driverAt ?? r.pickup.point,
    pickup: riding ? null : r.pickup.point,
    drop: riding ? r.drop.point : null,
    bike: app.driverAt,
    vehicle: r.vehicle,
  );
}

void _callDriver(BuildContext context, AppState app, {bool sms = false}) => app.waitingLive
    ? openPhone(context, app.ride!.driverPhone, sms: sms)
    : showDemoNote(context, sms ? S.messageNote : S.callNote);

/// ৪. চালক আসছেন
class TrackScreen extends StatelessWidget {
  const TrackScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final pin = digits(app.pin).split('');
    final live = app.waitingLive;
    final here = app.ride?.status == RideStatus.arrived;
    final away = app.metersToGo;
    return _SheetOverMap(
      map: live ? _tripMap(app) : const DemoMap(showRoute: true, bike: Offset(0.6, 0.41)),
      content: [
        // কত মিনিটে আসছেন
        Row(
          children: [
            Expanded(
              child: Text(
                !live
                    ? S.driverComing
                    : here
                    ? S.driverHere
                    : away == null
                    ? S.driverOnWay
                    : S.driverInMinutes(etaMinutes(away)),
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: kInk, height: 1.3),
              ),
            ),
            Icon(Icons.access_time_rounded, color: kAccent),
          ],
        ),
        const SizedBox(height: 14),

        // চালকের কার্ড
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: kGround, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              // ছবি আর রেটিং
              SizedBox(
                width: 60,
                height: 66,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: tint(0xFFD2E2D6),
                      child: Text(
                        app.driverName.characters.first,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kAccent),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: kCard,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 4)],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, size: 14, color: Color(0xFFE0A100)),
                            const SizedBox(width: 2),
                            Text(
                              app.driverRating,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.driverName,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    Text(
                      app.driverCar,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: kMuted),
                    ),
                    const SizedBox(height: 4),
                    // গাড়ির নম্বর প্লেট
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: kInk, width: 1.2),
                      ),
                      child: Text(
                        app.driverPlate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: tint(0xFFDDF1E8), borderRadius: BorderRadius.circular(14)),
                child: Icon(vehicleIcon(app.vehicleId), color: kInk, size: 28),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // পিন: চারটা আলাদা ঘর
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.isParcel ? S.handoverPin : S.ridePin,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                  ),
                  Text(app.isParcel ? S.tellParcelPin : S.tellDriverPin, style: TextStyle(fontSize: 12, color: kMuted)),
                ],
              ),
            ),
            for (final d in pin)
              Container(
                width: 38,
                height: 46,
                margin: const EdgeInsets.only(left: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  d,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // কল আর মেসেজ
        Row(
          children: [
            Expanded(child: _SoftButton(Icons.call_rounded, S.call, () => _callDriver(context, app))),
            const SizedBox(width: 10),
            Expanded(
              child: _SoftButton(Icons.chat_bubble_rounded, S.message, () => _callDriver(context, app, sms: true)),
            ),
          ],
        ),
      ],
      footer: [
        if (!live) PrimaryButton(S.driverArrived, onTap: () => app.go(Screen.ride)),
        Center(
          child: TextButton(
            onPressed: () async {
              final problem = await app.cancelRide();
              if (problem != null && context.mounted) showDemoNote(context, problem);
            },
            child: Text(
              app.isParcel ? S.cancel : S.cancelRide,
              style: TextStyle(fontSize: 15, color: kRed, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/// ওপরে ম্যাপ, নিচে সাদা শিট। ছোট পর্দায় শিটের মাঝের অংশ স্ক্রল হয়,
/// আর [footer]-এর বাটনগুলো সবসময় দেখা যায়।
class _SheetOverMap extends StatelessWidget {
  const _SheetOverMap({required this.map, required this.content, this.footer = const []});
  final Widget map;
  final List<Widget> content;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => ColoredBox(
        color: kMapGround,
        child: Column(
          children: [
            Expanded(child: map),
            Container(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.8),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, -4))],
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: content),
                    ),
                  ),
                  if (footer.isNotEmpty) const SizedBox(height: 16),
                  ...footer,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          backgroundColor: kGreenLight,
          foregroundColor: kAccent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// ৫. রাইড চলছে
class RideScreen extends StatelessWidget {
  const RideScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final live = app.waitingLive;
    final r = app.ride;
    // চালকের লোকেশন আসার আগে পুরো পথের হিসাব
    final left = app.metersToGo;
    final min = left == null ? r?.minutes ?? 0 : etaMinutes(left);
    return _SheetOverMap(
      map: live ? _tripMap(app) : DemoMap(showRoute: true, bike: const Offset(0.4, 0.4), label: S.onTheWay),
      content: [
        // শিরোনাম আর "লাইভ" চিহ্ন
        Row(
          children: [
            Expanded(
              child: Text(
                app.isParcel ? S.parcelGoing : S.rideInProgress,
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: kInk),
              ),
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: kAccent,
                shape: BoxShape.circle,
                border: Border.all(color: kGreenLight, width: 3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // কত সময় আর কত পথ বাকি, সাথে অগ্রগতির দাগ
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Icon(Icons.access_time_rounded, color: kAccent, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        live ? S.minutes(min) : S.minutesLeft,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kAccent, height: 1.1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        live ? S.kmLeft(left == null ? r!.km : etaKm(left)) : S.distanceLeft,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kInk),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(live ? S.etaTo(r!.drop.title, min) : S.rideEta, style: TextStyle(fontSize: 13, color: kMuted)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: live ? 1 - partLeft(r!, app.driverAt) : 0.4,
                  minHeight: 8,
                  color: kAccent,
                  backgroundColor: kCard,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      live ? r!.pickup.title : S.pickupPlace,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      live ? r!.drop.title : S.dropPlace,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // চালক (ছোট করে) আর কল বাটন
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(color: kGround, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: tint(0xFFD2E2D6),
                child: Text(
                  app.driverName.characters.first,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kAccent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.driverName,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    Text(
                      app.driverPlate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: kMuted),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: kGreenLight,
                  foregroundColor: kAccent,
                  minimumSize: const Size(48, 48),
                ),
                tooltip: S.call,
                onPressed: () => _callDriver(context, app),
                icon: const Icon(Icons.call_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // গাড়ি, পেমেন্ট আর ভাড়া
        Row(
          children: [
            Icon(vehicleIcon(app.vehicleId), color: kInk, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                app.ride?.parcel != null
                    ? S.receiverLine(app.ride!.parcel!.toName, app.ride!.parcel!.toPhone)
                    : '${app.vehicle.name} · ${app.payName}',
                style: TextStyle(fontSize: 15, color: kInk),
              ),
            ),
            Text(
              taka(app.shownFare),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
            ),
          ],
        ),
      ],
      footer: [if (!live) PrimaryButton(S.arrived, onTap: () => app.go(Screen.done))],
    );
  }
}

/// ৬. রাইড শেষ ও রেটিং
class DoneScreen extends StatelessWidget {
  const DoneScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 34,
                  backgroundColor: kGreen,
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
                ),
              ),
              const SizedBox(height: 10),
              Text(app.isErrand ? S.listArrived : app.isOrder ? S.orderArrived : app.isParcel ? S.parcelDone : S.rideFinished, textAlign: TextAlign.center, style: _title),
              const SizedBox(height: 16),

              // মোট ভাড়া
              CardBox(
                child: Column(
                  children: [
                    Text(app.isOrder || app.isErrand ? S.orderPaid : app.isParcel ? S.totalChargeCash : S.totalFareWith(app.payName), style: _muted),
                    Text(
                      taka(app.shownFare),
                      style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    if (app.ride case final r? when r.discount > 0)
                      Text(
                        '${S.fareWord} ${taka(r.fare)} − ${S.discountWord} ${taka(r.discount)}',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kAccent),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // কোথা থেকে কোথায়
              _routeSummary(app),
              const SizedBox(height: 12),

              // চালক আর রেটিং
              CardBox(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: tint(0xFFD2E2D6),
                      child: Text(
                        app.driverName.characters.first,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kAccent),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.driverName,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    Text(app.driverPlate, style: _muted),
                    const SizedBox(height: 10),
                    Text(
                      S.rateDriver,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk),
                    ),
                    // ছোট ফোনে পাঁচটা তারা ছোট হয়ে এঁটে যায়
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            tooltip: S.stars(i),
                            iconSize: 40,
                            onPressed: () => app.rate(i),
                            icon: Icon(
                              Icons.star_rounded,
                              color: i <= app.rating ? const Color(0xFFE0A100) : kLine,
                            ),
                          ),
                      ],
                    )),
                    // তারা বাছলে একটা শব্দ দেখায়, যেমন "ভালো"
                    SizedBox(
                      height: 22,
                      child: Text(
                        S.ratingLabel(app.rating),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kAccent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              ComplaintButton(
                byDriver: false,
                send: (kind, text) async {
                  final r = app.ride;
                  if (r != null) await app.rides.complain(r, kind, text);
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(
            S.done,
            onTap: () async {
              final note = await app.finishRide();
              if (note != null && context.mounted) showDemoNote(context, note);
            },
          ),
        ),
      ],
    );
  }
}

/// এখনকার রাইডের কোথা থেকে কোথায় (পার্সেলের ডেমোতে নমুনা জায়গা)
Widget _routeSummary(AppState app) {
  final r = app.ride;
  if (r == null) return RouteSummary(from: S.pickupPlace, to: S.dropPlace, info: S.tripInfo);
  return RouteSummary(from: r.pickup.title, to: r.drop.title, info: S.tripLine(r.km, r.minutes));
}
