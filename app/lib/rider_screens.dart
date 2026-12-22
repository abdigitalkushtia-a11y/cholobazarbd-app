import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';

const _title = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
const _muted = TextStyle(fontSize: 14, color: kMuted);

/// ১. হোম স্ক্রিন
class HomeScreen extends StatelessWidget {
  const HomeScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // পুরো পর্দা জুড়ে ম্যাপ
        const Positioned.fill(child: DemoMap(nearbyBikes: true)),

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
                onTap: () => showAccountSheet(context, profile: app.profile, onLogout: app.logout),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.person_rounded, size: 22, color: kGreen, semanticLabel: S.account),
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
                      Icon(Icons.translate, size: 18, color: kGreen, semanticLabel: S.changeLanguage),
                      const SizedBox(width: 6),
                      Text(
                        S.otherLanguageName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk),
                      ),
                    ],
                  ),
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
              decoration: const BoxDecoration(
                color: Colors.white,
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
                      onTap: () => app.go(Screen.fare),
                      child: SizedBox(
                        height: 56,
                        child: Row(
                          children: [
                            const SizedBox(width: 16),
                            const Icon(Icons.search_rounded, color: kInk, size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                S.enterDestination,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: kMuted),
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded, color: kGreen),
                            const SizedBox(width: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.two_wheeler, size: 18, color: kGreen),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(S.bikeNearby, style: const TextStyle(fontSize: 13, color: kGreen)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // সেবাসমূহ
                  Text(
                    S.services,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Service(
                        S.vehicleName('bike'),
                        Icons.two_wheeler,
                        const Color(0xFFDDF1E8),
                        true,
                        () => app.chooseVehicle('bike', openFare: true),
                      ),
                      _Service(
                        S.vehicleName('auto'),
                        Icons.electric_rickshaw,
                        const Color(0xFFFFF1D6),
                        false,
                        () => app.chooseVehicle('auto', openFare: true),
                      ),
                      _Service(
                        S.vehicleName('car'),
                        Icons.directions_car_rounded,
                        const Color(0xFFE3ECFA),
                        false,
                        () => app.chooseVehicle('car', openFare: true),
                      ),
                      _Service(
                        S.food,
                        Icons.restaurant_rounded,
                        const Color(0xFFFDE5E1),
                        false,
                        () => app.go(Screen.food),
                      ),
                      _Service(
                        S.parcel,
                        Icons.inventory_2_rounded,
                        const Color(0xFFEDE6F8),
                        false,
                        () => app.go(Screen.parcel),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // প্রোমো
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
                                S.promoTitle,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                              const SizedBox(height: 2),
                              Text(S.promoCode, style: const TextStyle(fontSize: 13, color: Color(0xFFD5F0E6))),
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
                          child: const Icon(Icons.local_offer_rounded, color: Colors.white, size: 26),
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
      color: Colors.white,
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

class _Service extends StatelessWidget {
  const _Service(this.label, this.icon, this.tint, this.main, this.onTap);
  final String label;
  final IconData icon;
  final Color tint;
  final bool main;
  final VoidCallback onTap;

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
                  border: main ? Border.all(color: kGreen, width: 2) : null,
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
            ],
          ),
        ),
      ),
    );
  }
}

/// ২. ভাড়া দেখা ও বুকিং
class FareScreen extends StatelessWidget {
  const FareScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final v = app.vehicle;
    // ম্যাপের নিচের অংশের রং, যাতে শিটের গোল কোনার পেছনে ফাঁক না দেখা যায়
    return LayoutBuilder(
      builder: (context, box) => ColoredBox(
        color: const Color(0xFFEEF1EC),
        child: Column(
          children: [
            // ওপরে রাস্তাসহ ম্যাপ
            Expanded(
              child: Stack(
                children: [
                  const Positioned.fill(child: DemoMap(showRoute: true)),
                  Positioned(top: 12, left: 12, child: BackCircle(onTap: () => app.go(Screen.home))),
                ],
              ),
            ),

            // নিচের শিট। ছোট পর্দায় পর্দার ৭৮%-এর বেশি নেবে না, ভেতরটা স্ক্রল হবে
            Container(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.78),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, -4))],
              ),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _RouteSummary(),
                          const SizedBox(height: 16),
                          Text(
                            S.chooseRide,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
                          ),
                          const SizedBox(height: 10),
                          for (final item in vehicles) ...[
                            _VehicleTile(item, item.id == app.vehicleId, () => app.chooseVehicle(item.id)),
                            const SizedBox(height: 8),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            S.paymentTitle,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kMuted),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final id in payMethodIds)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: PayChip(id, app.pay == id, () => app.choosePay(id)),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(S.bookButton(v.name, v.fare), onTap: app.findDriver),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// কোথা থেকে কোথায়: সবুজ বিন্দু → কালো বর্গ, মাঝে দাগ
class _RouteSummary extends StatelessWidget {
  const _RouteSummary();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: kGround, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          // বাঁ পাশের চিহ্ন আর সংযোগের দাগ
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: kGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: kGreenLight, width: 2),
                ),
              ),
              Container(width: 2, height: 22, color: kLine),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(2)),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.pickupPlace,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: kMuted),
                ),
                const SizedBox(height: 12),
                Text(
                  S.dropPlace,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            child: Text(
              S.tripInfo,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleTile extends StatelessWidget {
  const _VehicleTile(this.v, this.selected, this.onTap);
  final Vehicle v;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = {
      'bike': Icons.two_wheeler,
      'auto': Icons.electric_rickshaw,
      'car': Icons.directions_car_rounded,
    }[v.id]!;
    final tint = {
      'bike': const Color(0xFFDDF1E8),
      'auto': const Color(0xFFFFF1D6),
      'car': const Color(0xFFE3ECFA),
    }[v.id]!;
    return Material(
      color: selected ? kGreenLight : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? kGreen : kLine, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: kInk, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.name,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    Text(
                      v.eta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: kMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    taka(v.fare),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
                  ),
                  if (selected) const Icon(Icons.check_circle_rounded, color: kGreen, size: 20),
                ],
              ),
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
      color: selected ? kInk : Colors.white,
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
              Icon(icon, size: 18, color: selected ? Colors.white : kInk),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  S.payName(id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: selected ? Colors.white : kInk),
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
    final icon = {
      'bike': Icons.two_wheeler,
      'auto': Icons.electric_rickshaw,
      'car': Icons.directions_car_rounded,
    }[v.id]!;
    return Stack(
      children: [
        // ম্যাপ আর আপনার অবস্থান ঘিরে ঢেউ
        const Positioned.fill(child: DemoMap(nearbyBikes: true)),
        const Positioned.fill(child: _SearchPulse()),

        // নিচের শিট
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, -4))],
            ),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.searchingDriver,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: kInk, height: 1.3),
                ),
                const SizedBox(height: 2),
                Text(S.searchingHint, style: _muted),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(minHeight: 5, color: kGreen, backgroundColor: kGreenLight),
                ),
                const SizedBox(height: 18),
                const _RouteSummary(),
                const SizedBox(height: 12),

                // কোন গাড়ি, ভাড়া আর পেমেন্ট
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDF1E8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: kInk, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                          ),
                          Text(app.payName, style: const TextStyle(fontSize: 13, color: kMuted)),
                        ],
                      ),
                    ),
                    Text(
                      taka(v.fare),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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
                    onPressed: () => app.go(Screen.home),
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
    // DemoMap(nearbyBikes: true)-তে আপনার অবস্থান এখানেই আঁকা হয়
    final center = Offset(size.width * 0.45, size.height * 0.30);
    // তিনটা ঢেউ, একটার পর একটা
    for (var i = 0; i < 3; i++) {
      final t = (anim.value + i / 3) % 1.0;
      final radius = 20 + t * 130;
      final alpha = (1 - t) * 0.35;
      canvas.drawCircle(center, radius, Paint()..color = kGreen.withValues(alpha: alpha * 0.5));
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = kGreen.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) => false;
}

/// ৪. চালক আসছেন
class TrackScreen extends StatelessWidget {
  const TrackScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final pin = digits(demoPin).split('');
    return _SheetOverMap(
      map: const DemoMap(showRoute: true, bike: Offset(0.6, 0.41)),
      content: [
        // কত মিনিটে আসছেন
        Row(
          children: [
            Expanded(
              child: Text(
                S.driverComing,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: kInk, height: 1.3),
              ),
            ),
            const Icon(Icons.access_time_rounded, color: kGreen),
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
                      backgroundColor: const Color(0xFFD2E2D6),
                      child: Text(
                        S.driverInitial,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kGreen),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 4)],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, size: 14, color: Color(0xFFE0A100)),
                            const SizedBox(width: 2),
                            Text(
                              S.driverRating,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk),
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
                      S.driverName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    const SizedBox(height: 4),
                    // বাইকের নম্বর প্লেট
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: kInk, width: 1.2),
                      ),
                      child: Text(
                        S.bikePlate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: const Color(0xFFDDF1E8), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.two_wheeler, color: kInk, size: 28),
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
                    S.ridePin,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                  ),
                  Text(S.tellDriverPin, style: const TextStyle(fontSize: 12, color: kMuted)),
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
            Expanded(child: _SoftButton(Icons.call_rounded, S.call, () => showDemoNote(context, S.callNote))),
            const SizedBox(width: 10),
            Expanded(
              child: _SoftButton(Icons.chat_bubble_rounded, S.message, () => showDemoNote(context, S.messageNote)),
            ),
          ],
        ),
      ],
      footer: [
        PrimaryButton(S.driverArrived, onTap: () => app.go(Screen.ride)),
        Center(
          child: TextButton(
            onPressed: () => app.go(Screen.home),
            child: Text(
              S.cancelRide,
              style: const TextStyle(fontSize: 15, color: kRed, fontWeight: FontWeight.w600),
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
        color: const Color(0xFFEEF1EC),
        child: Column(
          children: [
            Expanded(child: map),
            Container(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.8),
              decoration: const BoxDecoration(
                color: Colors.white,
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
          foregroundColor: kGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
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
    return _SheetOverMap(
      map: DemoMap(showRoute: true, bike: const Offset(0.4, 0.4), label: S.onTheWay),
      content: [
        // শিরোনাম আর "লাইভ" চিহ্ন
        Row(
          children: [
            Expanded(
              child: Text(
                S.rideInProgress,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: kInk),
              ),
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: kGreen,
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
                  const Icon(Icons.access_time_rounded, color: kGreen, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    S.minutesLeft,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kGreen, height: 1.1),
                  ),
                  const Spacer(),
                  Text(
                    S.distanceLeft,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kInk),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(S.rideEta, style: const TextStyle(fontSize: 13, color: kMuted)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: const LinearProgressIndicator(
                  value: 0.4,
                  minHeight: 8,
                  color: kGreen,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      S.pickupPlace,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      S.dropPlace,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kInk),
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
                backgroundColor: const Color(0xFFD2E2D6),
                child: Text(
                  S.driverInitial,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kGreen),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.driverName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    Text(
                      S.bikePlate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: kMuted),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: kGreenLight,
                  foregroundColor: kGreen,
                  minimumSize: const Size(48, 48),
                ),
                tooltip: S.call,
                onPressed: () => showDemoNote(context, S.callNote),
                icon: const Icon(Icons.call_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // গাড়ি, পেমেন্ট আর ভাড়া
        Row(
          children: [
            const Icon(Icons.two_wheeler, color: kInk, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text('${app.vehicle.name} · ${app.payName}', style: const TextStyle(fontSize: 15, color: kInk)),
            ),
            Text(
              taka(app.vehicle.fare),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
            ),
          ],
        ),
      ],
      footer: [PrimaryButton(S.arrived, onTap: () => app.go(Screen.done))],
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
              const Center(
                child: CircleAvatar(
                  radius: 34,
                  backgroundColor: kGreen,
                  child: Icon(Icons.check_rounded, color: Colors.white, size: 40),
                ),
              ),
              const SizedBox(height: 10),
              Text(S.rideFinished, textAlign: TextAlign.center, style: _title),
              const SizedBox(height: 16),

              // মোট ভাড়া
              CardBox(
                child: Column(
                  children: [
                    Text(S.totalFareWith(app.payName), style: _muted),
                    Text(
                      taka(app.vehicle.fare),
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: kInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // কোথা থেকে কোথায়
              const _RouteSummary(),
              const SizedBox(height: 12),

              // চালক আর রেটিং
              CardBox(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFFD2E2D6),
                      child: Text(
                        S.driverInitial,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGreen),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      S.driverName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                    ),
                    Text(S.bikePlate, style: _muted),
                    const SizedBox(height: 10),
                    Text(
                      S.rateDriver,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            tooltip: S.stars(i),
                            iconSize: 40,
                            onPressed: () => app.rate(i),
                            icon: Icon(
                              Icons.star_rounded,
                              color: i <= app.rating ? const Color(0xFFE0A100) : const Color(0xFFC9D2CD),
                            ),
                          ),
                      ],
                    ),
                    // তারা বাছলে একটা শব্দ দেখায়, যেমন "ভালো"
                    SizedBox(
                      height: 22,
                      child: Text(
                        S.ratingLabel(app.rating),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kGreen),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(S.done, onTap: () => app.go(Screen.home)),
        ),
      ],
    );
  }
}

/// ৭. পার্সেল পাঠানো
class ParcelScreen extends StatelessWidget {
  const ParcelScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String hint) => InputDecoration(
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kGreen, width: 1.5),
      ),
    );
    const label = TextStyle(fontSize: 13, color: kMuted);
    const value = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  BackCircle(onTap: () => app.go(Screen.home)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(S.sendParcel, style: _title)),
                ],
              ),
              const SizedBox(height: 16),

              // কোথা থেকে → কোথায় (রাইডের মতো রুট-দাগ)
              CardBox(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: kGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: kGreenLight, width: 2),
                            ),
                          ),
                          Container(width: 2, height: 52, color: kLine),
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(2)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.from, style: label),
                          Text(S.myArea, style: value),
                          const SizedBox(height: 14),
                          Text(S.to, style: label),
                          const SizedBox(height: 4),
                          TextField(decoration: deco(S.receiverAddress)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // প্রাপকের ফোন
              CardBox(
                child: Row(
                  children: [
                    const Icon(Icons.call_rounded, color: kGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.receiverPhone, style: label),
                          const SizedBox(height: 4),
                          TextField(keyboardType: TextInputType.phone, decoration: deco(S.phoneHint)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // চার্জ
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_rounded, color: kGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(S.chargeCash, style: const TextStyle(fontSize: 15, color: kInk)),
                    ),
                    Text(
                      taka(60),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(
            S.findRider,
            onTap: () {
              app.chooseVehicle('bike');
              app.findDriver();
            },
          ),
        ),
      ],
    );
  }
}
