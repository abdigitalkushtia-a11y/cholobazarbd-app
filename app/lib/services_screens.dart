import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'booking_screens.dart';
import 'errand_screens.dart';
import 'market_screens.dart';
import 'medicine_screens.dart';
import 'rider_screens.dart';

TextStyle get _title => TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
TextStyle get _group => TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);
TextStyle get _strong => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _error => TextStyle(fontSize: 14, color: kRed);

/// নিচের দুই ট্যাব: রাইড, আর বাজার ও সেবা
class HomeTabs extends StatelessWidget {
  const HomeTabs(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) => NavigationBarTheme(
    data: NavigationBarThemeData(
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: kFont,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: s.contains(WidgetState.selected) ? kAccent : kMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(size: 26, color: s.contains(WidgetState.selected) ? kAccent : kMuted),
      ),
    ),
    child: NavigationBar(
      height: 68,
      backgroundColor: kCard,
      indicatorColor: kGreenLight,
      selectedIndex: app.screen == Screen.services ? 1 : 0,
      onDestinationSelected: (i) => app.go(i == 0 ? Screen.home : Screen.services),
      destinations: [
        NavigationDestination(icon: const Icon(Icons.two_wheeler), label: S.tabRide),
        NavigationDestination(icon: const Icon(Icons.shopping_basket_rounded), label: S.tabServices),
      ],
    ),
  );
}

/// বাজার ও সেবা: রাইড ছাড়া বাকি সব
class ServicesScreen extends StatelessWidget {
  const ServicesScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(child: Text(S.tabServices, style: _title)),
            IconButton.filledTonal(
              tooltip: S.myOrders,
              style: IconButton.styleFrom(
                backgroundColor: kGreenLight,
                foregroundColor: kAccent,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => app.go(Screen.orders),
              icon: const Icon(Icons.receipt_long_rounded),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.groupSend, style: _group),
              const SizedBox(height: 10),
              Row(
                children: [
                  ServiceTile(S.parcel, Icons.inventory_2_rounded, tint(0xFFEDE6F8), true, app.openParcel),
                  const Spacer(flex: 2),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.groupFood, style: _group),
              const SizedBox(height: 10),
              Row(
                children: [
                  ServiceTile(S.bazar, Icons.shopping_basket_rounded, tint(0xFFDDF1E8), true, () => app.openMarket('grocery')),
                  ServiceTile(S.food, Icons.restaurant_rounded, tint(0xFFFDE5E1), true, () => app.openMarket('food')),
                  ServiceTile(S.medicine, Icons.medication_rounded, tint(0xFFE3ECFA), true, () => app.openMarket('pharmacy')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// পার্সেল পাঠানোর ফর্ম। লেখাগুলো AppState-এ থাকে, তাই জায়গা বাছতে গেলে হারায় না।
class ParcelScreen extends StatefulWidget {
  const ParcelScreen(this.app, {super.key});
  final AppState app;

  @override
  State<ParcelScreen> createState() => _ParcelScreenState();
}

class _ParcelScreenState extends State<ParcelScreen> {
  AppState get app => widget.app;
  late final _what = TextEditingController(text: app.parcelWhat);
  late final _name = TextEditingController(text: app.parcelTo);
  late final _phone = TextEditingController(text: app.parcelPhone);

  /// বোতাম চাপার পর থেকে ভুল ঘরের নিচে কারণ দেখায়
  bool checked = false;

  @override
  void dispose() {
    _what.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (!app.parcelReady) {
      setState(() => checked = true);
      return;
    }
    app.quoteParcel();
  }

  Widget _place(IconData icon, Color color, String label, Place? place, bool pickup) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => app.pickParcelPlace(pickup: pickup),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 13, color: kMuted)),
                Text(
                  place?.title ?? S.choosePlace,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: place == null ? TextStyle(fontSize: 16, color: kAccent) : _strong,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: kMuted),
        ],
      ),
    ),
  );

  Widget _field(String id, String label, TextEditingController c, void Function(String) save, String? problem,
      {String? hint, bool phone = false, int max = 40}) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        key: Key(id),
        controller: c,
        maxLength: max,
        keyboardType: phone ? TextInputType.phone : TextInputType.text,
        textInputAction: TextInputAction.next,
        onChanged: (s) => setState(() => save(s)),
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          errorText: checked ? problem : null,
          errorMaxLines: 2,
          filled: true,
          fillColor: kGround,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  BackCircle(onTap: app.back),
                  const SizedBox(width: 12),
                  Expanded(child: Text(S.sendParcel, style: _title)),
                ],
              ),
              const SizedBox(height: 16),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _place(Icons.trip_origin, kAccent, S.from, app.pickup, true),
                    Divider(height: 12, color: kLine),
                    _place(Icons.location_on, kRed, S.to, app.drop, false),
                    if (checked && (app.pickup == null || app.drop == null)) Text(S.needPlaces, style: _error),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field('parcelWhat', S.parcelWhat, _what, (s) => app.parcelWhat = s,
                        app.parcelWhat.trim().length < 2 ? S.needWhat : null, hint: S.parcelWhatHint, max: 60),
                    const SizedBox(height: 12),
                    Text(S.parcelWeight, style: _muted),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final kg in parcelWeights)
                          ChoiceChip(
                            label: Text(S.upToKg(kg)),
                            selected: kg == app.parcelKg,
                            showCheckmark: false,
                            backgroundColor: kGround,
                            selectedColor: kGreenLight,
                            labelStyle: TextStyle(
                              fontFamily: kFont,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: kg == app.parcelKg ? kAccent : kInk,
                            ),
                            side: BorderSide(color: kg == app.parcelKg ? kAccent : kLine),
                            onSelected: (_) => setState(() => app.parcelKg = kg),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  children: [
                    _field('parcelName', S.receiverName, _name, (s) => app.parcelTo = s,
                        app.parcelTo.trim().length < 2 ? S.needName : null),
                    _field('parcelPhone', S.receiverPhone, _phone, (s) => app.parcelPhone = s,
                        normalizePhone(app.parcelPhone) == null ? S.needBdPhone : null, hint: S.phoneHint, phone: true),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(S.parcelPayNote, style: _muted),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: PrimaryButton(S.seeCharge, onTap: _next),
        ),
      ],
    );
  }
}

/// আমার অর্ডার: নিজের সব রাইড, পার্সেল আর দোকানের অর্ডার
class OrdersScreen extends StatefulWidget {
  const OrdersScreen(this.app, {super.key});
  final AppState app;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<BookedRide>? all;
  bool failed = false;

  /// null = সব
  _Kind? only;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      all = null;
      failed = false;
    });
    try {
      final list = await widget.app.rides.history(widget.app.profile!.uid);
      if (mounted) setState(() => all = list);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Widget _sum(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _muted),
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk)),
      ],
    ),
  );

  List<Widget> _list(List<BookedRide> all) {
    final shown = [for (final r in all) if (only == null || _kindOf(r) == only) r];
    final done = shown.where((r) => r.status == RideStatus.done);
    return [
      CardBox(
        child: Row(
          children: [
            _sum(S.orderCount, digits(done.length)),
            _sum(S.spentTotal, taka(done.fold(0, (a, r) => a + r.toPay))),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          for (final (v, name) in [
            (null, S.allWord),
            (_Kind.ride, S.tabRide),
            (_Kind.parcel, S.parcel),
            (_Kind.shop, S.shopWord),
            (_Kind.errand, S.bazar),
            (_Kind.medicine, S.medicine),
          ])
            ChoiceChip(
              label: Text(name),
              selected: v == only,
              showCheckmark: false,
              backgroundColor: kCard,
              selectedColor: kGreenLight,
              onSelected: (_) => setState(() => only = v),
            ),
        ],
      ),
      const SizedBox(height: 6),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(S.noOrders, textAlign: TextAlign.center, style: _muted),
        ),
      for (final r in shown) ...[_OrderCard(r, widget.app.rides), const SizedBox(height: 10)],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            BackCircle(onTap: widget.app.back),
            const SizedBox(width: 12),
            Expanded(child: Text(S.myOrders, style: _title)),
          ],
        ),
        const SizedBox(height: 16),
        if (failed) ...[
          Text(S.ordersFailed, style: _error),
          const SizedBox(height: 12),
          PrimaryButton(S.tryAgain, onTap: _load),
        ] else if (all == null)
          Center(child: CircularProgressIndicator(color: kAccent))
        else
          ..._list(all!),
      ],
    );
  }
}

enum _Kind { ride, parcel, shop, errand, medicine }

_Kind _kindOf(BookedRide r) => r.errand != null
    ? _Kind.errand
    : r.order?.med == true
    ? _Kind.medicine
    : r.order != null
    ? _Kind.shop
    : r.parcel != null
    ? _Kind.parcel
    : _Kind.ride;

(String, Color) _status(BookedRide r) => switch (r.status) {
  RideStatus.done => (S.statusDone, kAccent),
  RideStatus.cancelled => (S.statusCancelled, kRed),
  _ => (S.statusRunning, kInk),
};

/// একটা অর্ডার, চাপলে পুরো হিসাব
class _OrderCard extends StatelessWidget {
  const _OrderCard(this.r, this.rides);
  final BookedRide r;
  final RideStore rides;

  @override
  Widget build(BuildContext context) {
    final (status, color) = _status(r);
    return Material(
      color: kCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: kCard,
          builder: (_) => _OrderDetail(r, rides),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                switch (_kindOf(r)) {
                  _Kind.ride => vehicleIcon(r.vehicle),
                  _Kind.parcel => Icons.inventory_2_rounded,
                  _Kind.shop => Icons.storefront_rounded,
                  _Kind.errand => Icons.shopping_basket_rounded,
                  _Kind.medicine => Icons.medication_rounded,
                },
                color: kInk,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.errand != null
                          ? r.errand!.items.map((i) => i.name).join(', ')
                          : r.order?.med == true
                          ? '${S.medicine} · ${r.order!.name}'
                          : r.order != null
                          ? '${r.order!.name} · ${S.items(r.order!.count)}'
                          : r.parcel == null
                          ? r.drop.title
                          : '${r.parcel!.what} → ${r.parcel!.toName}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _strong,
                    ),
                    if (r.createdAt != null) Text(S.dayTime(r.createdAt!), style: _muted),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(taka(r.toPay), style: _strong),
                  Text(status, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderDetail extends StatelessWidget {
  const _OrderDetail(this.r, this.rides);
  final BookedRide r;
  final RideStore rides;

  Widget _row(String a, String b, {bool strong = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: Text(a, style: strong ? _strong : _muted)),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(b, textAlign: TextAlign.end, style: strong ? _strong : TextStyle(fontSize: 15, color: kInk)),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final (status, color) = _status(r);
    final p = r.parcel, o = r.order;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(r.errand != null ? S.listBazar : o != null ? o.name : p == null ? S.tabRide : S.parcel, style: _title)),
              Text(status, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          if (r.createdAt != null) Text(S.dayTime(r.createdAt!), style: _muted),
          const SizedBox(height: 12),
          RouteSummary(from: r.pickup.title, to: r.drop.title, info: S.tripLine(r.km, r.minutes)),
          const SizedBox(height: 10),
          if (p != null) ...[
            _row(S.parcelWhat, S.parcelLine(p.what, p.kg)),
            _row(S.receiverWord, '${p.toName}\n${digits(p.toPhone)}'),
          ],
          if (r.driverName.isNotEmpty) _row(S.driverWord, '${r.driverName}\n${S.vehicleName(r.vehicle)} · ${r.driverPlate}'),
          Divider(height: 20, color: kLine),
          if (r.errand case final e?) ...[
            ErrandLines(e),
            ErrandCharges(r),
            if (e.bought) PhotoButton(S.seePhoto, () => rides.billPhoto(r.id)),
          ],
          if (o != null) ...[if (o.med) MedicineFold(rides, r) else OrderLines(o.items), MoneyRow(S.deliveryCharge, r.fare)],
          if (r.discount > 0) ...[
            _row(S.fareWord, taka(r.fare)),
            _row('${S.discountWord} (${r.promo})', '− ${taka(r.discount)}'),
          ],
          _row('${S.total} · ${S.payName('cash')}', taka(r.toPay), strong: true),
        ],
      ),
    );
  }
}
