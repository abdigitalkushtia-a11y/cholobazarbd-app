import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';

TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);
TextStyle get _green => TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kAccent);
TextStyle get _strong => TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk);

/// লোকেশনের অবস্থার লেখা
String locationText(AppState app) {
  if (app.locating) return S.locating;
  return switch (app.geoProblem) {
    GeoProblem.locationOff => S.locationOff,
    GeoProblem.denied || GeoProblem.deniedForever => S.locationDenied,
    GeoProblem.failed => S.locationFailed,
    null => app.pickup == null ? S.locationFailed : S.yourPlace + app.pickup!.title,
  };
}

/// গন্তব্য খোঁজা (আর দরকার হলে ওঠার জায়গা বদলানো)
class DestinationScreen extends StatefulWidget {
  const DestinationScreen(this.app, {super.key});
  final AppState app;

  @override
  State<DestinationScreen> createState() => _DestinationScreenState();
}

class _DestinationScreenState extends State<DestinationScreen> {
  final _text = TextEditingController();
  Timer? _wait;
  int _no = 0;
  bool busy = false;
  String? note;
  List<Place> found = const [];

  AppState get app => widget.app;

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _clear() {
    _wait?.cancel();
    _no++;
    _text.clear();
    setState(() {
      busy = false;
      note = null;
      found = const [];
    });
  }

  /// প্রতি অক্ষরে না, লেখা একটু থামলে খোঁজে (ফ্রি সীমা বাঁচাতে)
  void _changed(String s) {
    _wait?.cancel();
    if (s.trim().length < 3) {
      _no++;
      setState(() {
        busy = false;
        note = null;
        found = const [];
      });
      return;
    }
    _wait = Timer(const Duration(milliseconds: 700), () => _search(s));
  }

  Future<void> _search(String s) async {
    _wait?.cancel();
    if (s.trim().length < 3) return;
    final no = ++_no;
    setState(() {
      busy = true;
      note = null;
    });
    var list = const <Place>[];
    String? problem;
    try {
      list = await app.geo.search(s, app.around);
      if (list.isEmpty) problem = S.noPlaceFound;
    } catch (_) {
      problem = S.searchFailed;
    }
    if (!mounted || no != _no) return;
    setState(() {
      busy = false;
      found = list;
      note = problem;
    });
  }

  Widget _row({required bool forPickup}) {
    // বাজারের লিস্টে একবারে একটাই জায়গা বাছা হয়
    final errand = app.errandPick != null;
    final active = errand || app.choosingPickup == forPickup;
    final icon = Icon(errand && forPickup ? Icons.shopping_basket_rounded : forPickup ? Icons.trip_origin : Icons.location_on, color: forPickup ? kAccent : kRed, size: 22);
    final place = errand ? (forPickup ? app.errandFrom : app.deliverTo) : forPickup ? app.pickup : app.drop;
    final hint = errand ? (forPickup ? S.whichMarket : S.whereDeliver) : forPickup ? S.whereFrom : S.enterDestination;
    return Material(
      color: kGround,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: active ? kAccent : Colors.transparent, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: active
            ? null
            : () {
                _clear();
                app.choosePickup(forPickup);
              },
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              const SizedBox(width: 14),
              icon,
              const SizedBox(width: 10),
              Expanded(
                child: active
                    ? TextField(
                        key: const Key('placeField'),
                        controller: _text,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        onChanged: _changed,
                        onSubmitted: _search,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
                        decoration: InputDecoration.collapsed(
                          hintText: place?.title ?? hint,
                          hintStyle: TextStyle(fontSize: 16, color: kMuted),
                        ),
                      )
                    : Text(
                        place?.title ?? hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, color: kInk),
                      ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(IconData icon, String title, String sub, VoidCallback onTap, {bool green = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      minTileHeight: 56,
      leading: Icon(icon, color: green ? kAccent : kMuted),
      title: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: green ? kAccent : kInk),
      ),
      subtitle: sub.isEmpty ? null : Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: _muted),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kCard,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BackCircle(onTap: app.back),
                const SizedBox(width: 4),
                Expanded(
                  child: app.errandPick != null
                      ? _row(forPickup: app.pickingMarket)
                      : Column(children: [_row(forPickup: true), const SizedBox(height: 8), _row(forPickup: false)]),
                ),
              ],
            ),
          ),
          SizedBox(height: 3, child: busy ? LinearProgressIndicator(color: kAccent) : null),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                if (app.choosingPickup && app.errandPick == null)
                  _tile(
                    Icons.my_location,
                    S.myCurrentPlace,
                    app.locating || app.geoProblem != null ? locationText(app) : '',
                    app.geoProblem != null ? app.fixLocation : app.useMyLocation,
                    green: true,
                  ),
                _tile(Icons.map_outlined, S.pickOnMap, '', () => app.go(Screen.pickOnMap), green: true),
                Divider(height: 8, color: kLine),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(note!, style: _muted),
                  ),
                for (final p in found) _tile(Icons.place_outlined, p.title, p.subtitle, () => app.placeChosen(p)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ম্যাপ সরিয়ে জায়গা দেখানো: পিন মাঝখানে স্থির থাকে
class PickOnMapScreen extends StatefulWidget {
  const PickOnMapScreen(this.app, {super.key});
  final AppState app;

  @override
  State<PickOnMapScreen> createState() => _PickOnMapScreenState();
}

class _PickOnMapScreenState extends State<PickOnMapScreen> {
  late final LatLng start = widget.app.around;
  late LatLng center = start;
  bool busy = false;

  Future<void> _confirm() async {
    if (busy) return;
    setState(() => busy = true);
    final place = await widget.app.geo.placeAt(center);
    if (mounted) widget.app.placeChosen(place);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: LiveMap(tiles: app.geo.live, center: start, me: app.me, onMoved: (c) => center = c),
              ),
              // পিনের নিচের মাথাটা ঠিক ম্যাপের মাঝখানে
              IgnorePointer(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 44),
                    child: Icon(Icons.location_on, color: kRed, size: 48),
                  ),
                ),
              ),
              Positioned(top: 12, left: 12, child: BackCircle(onTap: app.back)),
            ],
          ),
        ),
        Container(
          color: kCard,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            children: [
              Text(
                app.pickingShop
                    ? S.shopPlacePick
                    : app.pickingMarket
                    ? S.whichMarket
                    : app.errandPick == false
                    ? S.whereDeliver
                    : app.pickingDelivery
                    ? S.whereDeliver
                    : app.choosingPickup
                    ? S.whereFrom
                    : S.enterDestination,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
              ),
              Text(S.moveMapHint, style: _muted),
              const SizedBox(height: 12),
              busy
                  ? SizedBox(
                      height: 56,
                      child: Center(child: CircularProgressIndicator(color: kAccent)),
                    )
                  : PrimaryButton(S.confirmPlace, onTap: _confirm),
            ],
          ),
        ),
      ],
    );
  }
}

/// রুট, ভাড়া আর বুকিং
class FareScreen extends StatelessWidget {
  const FareScreen(this.app, {super.key});
  final AppState app;

  Widget _part(String label, int amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(child: Text(label, style: _muted)),
        Text(taka(amount), style: _muted),
      ],
    ),
  );

  /// একটা গাড়ি: ছবি, নাম, কতজন আর ভাড়া
  Widget _choice(String id, FareQuote q) {
    final chosen = app.vehicleId == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: chosen,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => app.chooseVehicle(id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: chosen ? kGreenLight : null,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: chosen ? kAccent : kLine, width: 2),
            ),
            child: Row(
              children: [
                Icon(vehicleIcon(id), color: chosen ? kAccent : kInk, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.vehicleName(id),
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                      ),
                      Text(S.seats(id, vehicleSeats(id)), style: TextStyle(fontSize: 13, color: kMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(taka(q.total), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fare(RouteInfo r, FareQuote q) => [
    // একাধিক গাড়ি চালু থাকলে বাছার তালিকা, নইলে শুধু বাইকের ভাড়া
    if (app.quotes.length > 1) ...[
      Row(
        children: [
          Expanded(
            child: Text(S.pickVehicle, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
          ),
          Text(S.tripLine(r.km, r.minutes), style: _muted),
        ],
      ),
      const SizedBox(height: 10),
      for (final e in app.quotes.entries) _choice(e.key, e.value),
    ] else Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: tint(0xFFDDF1E8), borderRadius: BorderRadius.circular(14)),
          child: Icon(app.parcelMode ? Icons.inventory_2_rounded : vehicleIcon(app.vehicleId), color: kInk, size: 30),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.parcelMode ? S.parcel : app.vehicle.name,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
              ),
              Text(S.tripLine(r.km, r.minutes), style: _muted),
            ],
          ),
        ),
        Text(
          taka(q.total),
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk),
        ),
      ],
    ),
    if (app.quotes.length > 1) const SizedBox(height: 6) else Divider(height: 24, color: kLine),
    _part(S.baseFare, q.base),
    _part(S.kmFare(r.km, q.rates.perKm), q.kmPart),
    _part(S.minFare(r.minutes, q.rates.perMin), q.minPart),
    if (q.extra > 0) _part(S.weightExtra, q.extra),
    const SizedBox(height: 10),
    PromoBox(app),
    if (app.discount > 0) ...[
      const SizedBox(height: 8),
      _part(S.fareWord, q.total),
      Row(
        children: [
          Expanded(child: Text(S.discountWord, style: _green)),
          Text('− ${taka(app.discount)}', style: _green),
        ],
      ),
      Row(
        children: [
          Expanded(child: Text(S.youPay, style: _strong)),
          Text(taka(app.toPay), style: _strong),
        ],
      ),
    ],
    const SizedBox(height: 10),
    Row(
      children: [
        Icon(Icons.payments_outlined, size: 20, color: kAccent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            app.parcelMode ? S.parcelPayNote : S.cashOnly,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk),
          ),
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final r = app.route, q = app.quote;
    final ready = r != null && q != null;
    // কিবোর্ড খুললে বা ছোট ফোনে নিচের অংশটা স্ক্রল হয়
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: LiveMap(
                    tiles: app.geo.live,
                    center: app.drop?.point,
                    pickup: app.pickup?.point,
                    drop: app.drop?.point,
                    route: r?.points ?? const [],
                  ),
                ),
                Positioned(top: 12, left: 12, child: BackCircle(onTap: app.back)),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: kCard,
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.82),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RouteSummary(from: app.pickup?.title ?? '', to: app.drop?.title ?? ''),
                  const SizedBox(height: 16),
                  if (ready) ..._fare(r, q),
                  if (app.quoting)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Row(
                        children: [
                          CircularProgressIndicator(color: kAccent),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(S.findingRoute, style: TextStyle(fontSize: 15, color: kInk)),
                          ),
                        ],
                      ),
                    ),
                  for (final e in [app.quoteError, app.bookError])
                    if (e != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          e,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kRed),
                        ),
                      ),
                  const SizedBox(height: 14),
                  if (app.booking)
                    SizedBox(
                      height: 56,
                      child: Center(child: CircularProgressIndicator(color: kAccent)),
                    )
                  else if (ready)
                    PrimaryButton(
                      app.parcelMode ? S.sendParcelFor(app.toPay) : S.bookButton(app.vehicle.name, app.toPay),
                      onTap: app.book,
                    )
                  else if (app.quoteError != null)
                    PrimaryButton(S.tryAgain, onTap: app.loadQuote),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// প্রোমো কোড লেখার ঘর, লাগানো থাকলে কোডের নাম আর সরানোর বাটন
class PromoBox extends StatefulWidget {
  const PromoBox(this.app, {super.key});
  final AppState app;

  @override
  State<PromoBox> createState() => _PromoBoxState();
}

class _PromoBoxState extends State<PromoBox> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _apply() {
    FocusScope.of(context).unfocus();
    widget.app.applyPromo(_text.text);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app, promo = app.promo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 48,
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            color: promo == null ? kGround : kGreenLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.local_offer_outlined, size: 20, color: kAccent),
              const SizedBox(width: 8),
              Expanded(
                child: promo != null
                    ? Text(S.promoApplied(promo.code), maxLines: 1, overflow: TextOverflow.ellipsis, style: _green)
                    : TextField(
                        key: const Key('promoField'),
                        controller: _text,
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _apply(),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk),
                        decoration: InputDecoration.collapsed(
                          hintText: S.promoHint,
                          hintStyle: TextStyle(fontSize: 15, color: kMuted),
                        ),
                      ),
              ),
              if (app.promoBusy)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: kAccent),
                  ),
                )
              else if (promo != null)
                IconButton(
                  tooltip: S.promoRemove,
                  onPressed: app.booking ? null : app.removePromo,
                  icon: Icon(Icons.close_rounded, color: kMuted),
                )
              else
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: kAccent, minimumSize: const Size(64, 48)),
                  onPressed: app.booking ? null : _apply,
                  child: Text(S.promoApply, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
        if (app.promoNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(app.promoNote!, style: TextStyle(fontSize: 14, color: kRed)),
          ),
      ],
    );
  }
}

/// কোথা থেকে কোথায়: সবুজ বিন্দু → কালো বর্গ, মাঝে দাগ
class RouteSummary extends StatelessWidget {
  const RouteSummary({super.key, required this.from, required this.to, this.info});
  final String from;
  final String to;
  final String? info;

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
                  color: kAccent,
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
                  from,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: kMuted),
                ),
                const SizedBox(height: 12),
                Text(
                  to,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                ),
              ],
            ),
          ),
          if (info != null) ...[
            const SizedBox(width: 8),
            Container(
              constraints: const BoxConstraints(maxWidth: 150),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(10)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  info!,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kInk),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
