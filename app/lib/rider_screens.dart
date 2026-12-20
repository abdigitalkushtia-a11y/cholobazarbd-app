import 'package:flutter/material.dart';
import 'package:jatriqo_shared/jatriqo_shared.dart';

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
            children: [
              _FloatingPill(
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: JatriqoWordmark(size: 28),
                ),
              ),
              const Spacer(),
              _FloatingPill(
                onTap: () => app.go(Screen.language),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.translate, size: 18, color: kGreen, semanticLabel: S.changeLanguage),
                    const SizedBox(width: 6),
                    Text(S.otherLanguageName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
                  ]),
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
                              child: Text(S.enterDestination,
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: kMuted)),
                            ),
                            const Icon(Icons.arrow_forward_rounded, color: kGreen),
                            const SizedBox(width: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    const Icon(Icons.two_wheeler, size: 18, color: kGreen),
                    const SizedBox(width: 6),
                    Expanded(child: Text(S.bikeNearby, style: const TextStyle(fontSize: 13, color: kGreen))),
                  ]),
                  const SizedBox(height: 20),

                  // সেবাসমূহ
                  Text(S.services, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Service(S.vehicleName('bike'), Icons.two_wheeler, const Color(0xFFDDF1E8), true,
                          () => app.chooseVehicle('bike', openFare: true)),
                      _Service(S.vehicleName('auto'), Icons.electric_rickshaw, const Color(0xFFFFF1D6), false,
                          () => app.chooseVehicle('auto', openFare: true)),
                      _Service(S.vehicleName('car'), Icons.directions_car_rounded, const Color(0xFFE3ECFA), false,
                          () => app.chooseVehicle('car', openFare: true)),
                      _Service(S.food, Icons.restaurant_rounded, const Color(0xFFFDE5E1), false,
                          () => app.go(Screen.food)),
                      _Service(S.parcel, Icons.inventory_2_rounded, const Color(0xFFEDE6F8), false,
                          () => app.go(Screen.parcel)),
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
                              Text(S.promoTitle,
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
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
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13, fontWeight: main ? FontWeight.w700 : FontWeight.w600, color: kInk)),
            ],
          ),
        ),
      ),
    );
  }
}

/// ম্যাপের ওপর নিচের শিটওয়ালা স্ক্রিনের কাঠামো
class _MapLayout extends StatelessWidget {
  const _MapLayout({required this.map, required this.sheet, this.onBack});
  final Widget map;
  final List<Widget> sheet;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: map),
        if (onBack != null) Positioned(top: 16, left: 16, child: BackCircle(onTap: onBack!)),
        Align(
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(child: BottomSheetBox(children: sheet)),
        ),
      ],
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
    return _MapLayout(
      onBack: () => app.go(Screen.home),
      map: const DemoMap(showRoute: true),
      sheet: [
        Row(children: [
          const Icon(Icons.circle, size: 12, color: kGreen),
          const SizedBox(width: 10),
          Text(S.pickupPlace, style: const TextStyle(fontSize: 15, color: kInk)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.square, size: 12, color: kInk),
          const SizedBox(width: 10),
          Expanded(
            child: Text(S.dropPlace,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk)),
          ),
          Text(S.tripInfo, style: const TextStyle(fontSize: 13, color: kMuted)),
        ]),
        const SizedBox(height: 14),
        for (final item in vehicles) ...[
          _VehicleTile(item, item.id == app.vehicleId, () => app.chooseVehicle(item.id)),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 4),
        Row(
          children: [
            for (final id in payMethodIds)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: app.pay == id ? kInk : kLine, width: app.pay == id ? 2 : 1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => app.choosePay(id),
                      child: Text(S.payName(id),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        PrimaryButton(S.bookButton(v.name, v.fare), onTap: app.findDriver),
      ],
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
    final icon = {'bike': Icons.two_wheeler, 'auto': Icons.electric_rickshaw, 'car': Icons.directions_car}[v.id]!;
    return Material(
      color: selected ? kGreenLight : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? kGreen : kLine, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: kGreen, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                    Text(v.eta, style: const TextStyle(fontSize: 13, color: kMuted)),
                  ],
                ),
              ),
              Text(taka(v.fare), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 90, height: 90, child: CircularProgressIndicator(strokeWidth: 6, color: kGreen)),
            const SizedBox(height: 28),
            Text(S.searchingDriver, style: _title, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('${app.vehicle.name} · ${taka(app.vehicle.fare)} · ${app.payName}', style: _muted),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => app.go(Screen.home),
              child: Text(S.cancel, style: const TextStyle(fontSize: 15, color: kRed, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

/// ৪. চালক আসছেন
class TrackScreen extends StatelessWidget {
  const TrackScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return _MapLayout(
      map: DemoMap(showRoute: true, bike: const Offset(0.6, 0.41), label: S.driverComing),
      sheet: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFFD2E2D6),
              child: Text(S.driverInitial,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGreen)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.driverName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
                  Text(S.driverInfo, style: _muted),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kGreen, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.ridePin, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                    Text(S.tellDriverPin, style: const TextStyle(fontSize: 13, color: kMuted)),
                  ],
                ),
              ),
              Text(digits(demoPin),
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kGreen, letterSpacing: 6)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _SoftButton(Icons.call, S.call, () => showDemoNote(context, S.callNote))),
            const SizedBox(width: 10),
            Expanded(
                child: _SoftButton(Icons.chat_bubble_outline, S.message, () => showDemoNote(context, S.messageNote))),
          ],
        ),
        const SizedBox(height: 14),
        PrimaryButton(S.driverArrived, onTap: () => app.go(Screen.ride)),
        Center(
          child: TextButton(
            onPressed: () => app.go(Screen.home),
            child: Text(S.cancelRide, style: const TextStyle(fontSize: 15, color: kRed, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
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
    return _MapLayout(
      map: DemoMap(showRoute: true, bike: const Offset(0.4, 0.4), label: S.onTheWay),
      sheet: [
        Text(S.rideInProgress, style: _title),
        Text(S.rideEta, style: _muted),
        const SizedBox(height: 14),
        CardBox(
          color: kGround,
          child: Row(
            children: [
              Expanded(child: Text('${app.vehicle.name} · ${app.payName}', style: const TextStyle(fontSize: 16))),
              Text(taka(app.vehicle.fare), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(S.arrived, onTap: () => app.go(Screen.done)),
      ],
    );
  }
}

/// ৬. রাইড শেষ ও রেটিং
class DoneScreen extends StatelessWidget {
  const DoneScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        children: [
          const CircleAvatar(radius: 42, backgroundColor: kGreen, child: Icon(Icons.check, color: Colors.white, size: 44)),
          const SizedBox(height: 16),
          Text(S.rideFinished, style: _title),
          Text(taka(app.vehicle.fare), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: kInk)),
          Text('${app.payName} · ${S.tripInfo}', style: _muted),
          const SizedBox(height: 28),
          Text(S.rateDriver, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: S.stars(i),
                  iconSize: 40,
                  onPressed: () => app.rate(i),
                  icon: Icon(Icons.star_rounded, color: i <= app.rating ? const Color(0xFFE0A100) : const Color(0xFFC9D2CD)),
                ),
            ],
          ),
          const Spacer(),
          PrimaryButton(S.done, onTap: () => app.go(Screen.home)),
        ],
      ),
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
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
          enabledBorder:
              OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
        );
    const label = TextStyle(fontWeight: FontWeight.w600);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Align(alignment: Alignment.centerLeft, child: BackCircle(onTap: () => app.go(Screen.home))),
        const SizedBox(height: 12),
        Text(S.sendParcel, style: _title),
        const SizedBox(height: 16),
        Text(S.from, style: label),
        const SizedBox(height: 6),
        TextFormField(initialValue: S.myArea, decoration: deco('')),
        const SizedBox(height: 14),
        Text(S.to, style: label),
        const SizedBox(height: 6),
        TextField(decoration: deco(S.receiverAddress)),
        const SizedBox(height: 14),
        Text(S.receiverPhone, style: label),
        const SizedBox(height: 6),
        TextField(keyboardType: TextInputType.phone, decoration: deco(S.phoneHint)),
        const SizedBox(height: 16),
        CardBox(
          child: Row(children: [
            Expanded(child: Text(S.estimatedCharge, style: const TextStyle(fontSize: 16))),
            Text(taka(60), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 24),
        PrimaryButton(S.findRider, onTap: () {
          app.chooseVehicle('bike');
          app.findDriver();
        }),
      ],
    );
  }
}
