import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'medicine_screens.dart';

// ক্রেতার দিক: দোকানের তালিকা, দোকানের পণ্য, অর্ডার করার পাতা, আর চলতি অর্ডার

TextStyle get _title => TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
TextStyle get _strong => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);
TextStyle get _error => TextStyle(fontSize: 14, color: kRed);

class _Header extends StatelessWidget {
  const _Header(this.title, this.app, {this.subtitle});
  final String title;
  final String? subtitle;
  final AppState app;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      BackCircle(onTap: app.back),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: _title),
            if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: _muted),
          ],
        ),
      ),
    ],
  );
}

/// নাম বাঁয়ে, টাকা ডানে
class MoneyRow extends StatelessWidget {
  const MoneyRow(this.label, this.amount, {super.key, this.big = false});
  final String label;
  final int amount;
  final bool big;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: big ? _strong : _muted)),
        const SizedBox(width: 12),
        Text(
          taka(amount),
          style: big
              ? TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk)
              : TextStyle(fontSize: 15, color: kInk),
        ),
      ],
    ),
  );
}

/// অর্ডারের জিনিস, একটা করে লাইন
class OrderLines extends StatelessWidget {
  const OrderLines(this.items, {super.key});
  final List<OrderItem> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [for (final i in items) MoneyRow('${i.name} × ${digits(i.n)}', i.total)],
  );
}

/// তালিকা আনা যায়নি, আসছে, বা খালি
List<Widget> _waiting({required bool failed, required bool loading, required VoidCallback again}) => [
  if (failed) ...[
    Text(S.shopsFailed, style: _error),
    const SizedBox(height: 12),
    PrimaryButton(S.tryAgain, onTap: again),
  ] else if (loading)
    Padding(
      padding: const EdgeInsets.all(40),
      child: Center(child: CircularProgressIndicator(color: kAccent)),
    ),
];

/// ১. দোকানের তালিকা: খোলা দোকান আগে, তারপর কাছেরটা আগে
class MarketScreen extends StatefulWidget {
  const MarketScreen(this.app, {super.key});
  final AppState app;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  String find = '';

  @override
  Widget build(BuildContext context) {
    final app = widget.app, now = DateTime.now(), pharmacy = app.marketKind == 'pharmacy', all = app.market;
    // ওষুধ চালু কি না জানা পর্যন্ত অপেক্ষা
    final off = pharmacy && app.medicineRules?.on == false, loading = all == null || (pharmacy && app.medicineRules == null);
    final near = [
      for (final s in all ?? const <Shop>[])
        if ((app.metersToShop(s) ?? 0) <= marketRadius) s,
    ];
    final shown = [
      for (final s in near)
        if (s.name.toLowerCase().contains(find.trim().toLowerCase())) s,
    ];
    int by(Shop s) => s.openAt(now) ? 0 : 1;
    shown.sort((a, b) {
      final open = by(a) - by(b);
      return open != 0 ? open : (app.metersToShop(a) ?? 0).compareTo(app.metersToShop(b) ?? 0);
    });
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _Header(pharmacy ? S.pharmacies : app.marketKind == 'food' ? S.foodShops : S.groceryShops, app, subtitle: app.deliverTo?.title),
        const SizedBox(height: 14),
        if (app.marketKind == 'grocery') ...[
          Material(
            color: kGreenLight,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: app.openErrand,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.edit_note_rounded, color: kAccent, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Text(S.listBazar, style: _strong), Text(S.listBazarSub, style: _muted)],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: kAccent),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (off)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Text(S.medicineOff, textAlign: TextAlign.center, style: _strong),
          )
        else ...[
        TextField(
          onChanged: (t) => setState(() => find = t),
          style: TextStyle(fontSize: 16, color: kInk),
          decoration: InputDecoration(
            hintText: pharmacy ? S.searchPharmacy : S.searchShop,
            hintStyle: TextStyle(color: kMuted),
            prefixIcon: Icon(Icons.search_rounded, color: kMuted),
            filled: true,
            fillColor: kCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 14),
        ..._waiting(failed: app.marketFailed, loading: loading, again: app.watchMarket),
        if (!loading && !app.marketFailed && shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Text(near.isEmpty ? (pharmacy ? S.noPharmacies : S.noShops) : S.noShopFound, textAlign: TextAlign.center, style: _muted),
          ),
        if (!loading && !app.marketFailed)
          for (final s in shown) ...[_ShopCard(app, s, now), const SizedBox(height: 10)],
        ],
      ],
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard(this.app, this.s, this.now);
  final AppState app;
  final Shop s;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final open = s.openAt(now), meters = app.metersToShop(s);
    return Material(
      color: kCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => app.openStore(s),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tint(s.kind == 'food' ? 0xFFFDE5E1 : s.kind == 'pharmacy' ? 0xFFE3ECFA : 0xFFDDF1E8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(s.kind == 'food' ? Icons.restaurant_rounded : s.kind == 'pharmacy' ? Icons.medication_rounded : Icons.storefront_rounded, color: kInk),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: _strong),
                    Text(
                      [s.place.title, if (meters != null) S.kmAway(etaKm(meters))].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _muted,
                    ),
                    // সময়ের বাইরে হলে কখন খুলবে; সময়ের ভেতরে বন্ধ মানে দোকানদার নিজে বন্ধ রেখেছেন
                    if (!s.inHours(now)) Text(S.opensAtTime(s.opens), style: _muted),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                open ? S.openWord : S.closedWord,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: open ? kAccent : kRed),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ২. এক দোকানের পণ্য, নিচে কার্ট
class StoreScreen extends StatelessWidget {
  const StoreScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final s = app.store!, items = app.storeItems;
    final open = s.openAt(DateTime.now());
    // যা আছে তা আগে, শেষ হওয়াগুলো নিচে
    final sorted = [for (final i in items ?? const <ShopItem>[]) if (i.on) i, for (final i in items ?? const <ShopItem>[]) if (!i.on) i];
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Header(s.name, app, subtitle: s.place.title),
              const SizedBox(height: 14),
              if (!open) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: kAmberBack, borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    s.inHours(DateTime.now()) ? S.shopNowClosed : '${S.shopNowClosed} · ${S.opensAtTime(s.opens)}',
                    style: TextStyle(fontSize: 14, color: kAmberInk),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ..._waiting(failed: app.marketFailed, loading: items == null, again: app.watchStore),
              if (items != null && items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(S.storeEmpty, textAlign: TextAlign.center, style: _muted),
                ),
              for (final i in sorted) ...[
                CardBox(
                  padding: 12,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(i.name, style: i.on ? _strong : _strong.copyWith(color: kMuted)),
                            Text(taka(i.price), style: TextStyle(fontSize: 15, color: i.on ? kInk : kMuted)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (!i.on)
                        Text(S.itemOff, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kRed))
                      else if (app.countOf(i.id) > 0)
                        CountStepper(app, i)
                      else if (open)
                        IconButton.filled(
                          tooltip: S.addToCart(i.name),
                          style: IconButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(48, 48)),
                          onPressed: () => _add(context, app, i),
                          icon: const Icon(Icons.add_rounded, color: Colors.white),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        if (app.cartHere)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: PrimaryButton(S.viewCart(app.cartCount, app.cartTotal), onTap: app.openCart),
          ),
      ],
    );
  }
}

void _add(BuildContext context, AppState app, ShopItem i) {
  final note = app.addItem(i);
  if (note != null) showDemoNote(context, note);
}

/// − ১ + : কয়টা নেবেন তা কমানো-বাড়ানো
class CountStepper extends StatelessWidget {
  const CountStepper(this.app, this.item, {super.key});
  final AppState app;
  final ShopItem item;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback onTap) => IconButton(
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      onPressed: onTap,
      icon: Icon(icon, size: 20, color: kAccent),
    );
    return Container(
      decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, S.removeFromCart(item.name), () => app.removeItem(item.id)),
          Text(
            digits(app.countOf(item.id)),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kAccent),
          ),
          btn(Icons.add_rounded, S.addToCart(item.name), () => _add(context, app, item)),
        ],
      ),
    );
  }
}

/// ৩. অর্ডার করার পাতা: কোথায় যাবে, কী কী, মোট কত
class CartScreen extends StatelessWidget {
  const CartScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final q = app.orderQuote, stop = app.orderQuoting ? null : app.orderStop;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Header(S.yourCart, app, subtitle: app.store?.name),
              const SizedBox(height: 14),
              CardBox(
                child: InkWell(
                  onTap: app.pickDelivery,
                  child: Row(
                    children: [
                      Icon(Icons.location_on_rounded, color: kRed),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(S.deliverHere, style: _muted),
                            Text(
                              app.deliverTo?.title ?? S.choosePlace,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _strong,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.edit_location_alt_rounded, color: kAccent),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  children: [
                    for (final o in app.cart.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(o.name, style: _strong),
                                  Text(taka(o.total), style: _muted),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            CountStepper(app, ShopItem(id: o.id, name: o.name, price: o.price)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MoneyRow(S.goodsPrice, app.cartTotal),
                    if (q != null) ...[
                      MoneyRow(S.deliveryCharge, q.total),
                      Divider(height: 16, color: kLine),
                      MoneyRow('${S.total} · ${S.payName('cash')}', app.cartTotal + q.total, big: true),
                    ] else if (app.orderQuoting)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: LinearProgressIndicator(color: kAccent, backgroundColor: kGreenLight),
                      ),
                    const SizedBox(height: 4),
                    Text(S.payOnHand, style: _muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        // বাধা থাকলে কারণটা সবসময় চোখের সামনে, তালিকার নিচে লুকিয়ে নয়
        if (stop ?? app.bookError case final why?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Expanded(child: Text(why, style: _error)),
                if (why == S.routeFailed) TextButton(onPressed: app.quoteOrder, child: Text(S.tryAgain)),
              ],
            ),
          ),
        if (q != null && stop == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: app.booking
                ? SizedBox(height: 56, child: Center(child: CircularProgressIndicator(color: kAccent)))
                : PrimaryButton(S.placeOrder(app.cartTotal + q.total), onTap: app.placeOrder),
          ),
      ],
    );
  }
}

/// ৬. চলতি অর্ডার: ধাপ, চালক, পিন আর কত দেবেন
class OrderScreen extends StatelessWidget {
  const OrderScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final r = app.ride!, o = r.order!, med = o.med, priced = r.status == RideStatus.priced;
    final riding = r.status == RideStatus.riding, away = app.metersToGo;
    final driver = riding || r.status == RideStatus.accepted || r.status == RideStatus.arrived;
    // কত নম্বর ধাপ পর্যন্ত শেষ
    final reached = switch (r.status) {
      RideStatus.placed || RideStatus.priced => 0,
      RideStatus.cooking => 1,
      RideStatus.searching || RideStatus.accepted || RideStatus.arrived => 2,
      _ => 3,
    };
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          switch (r.status) {
            RideStatus.placed => med ? S.medWaiting : S.orderWaiting,
            RideStatus.priced => S.medPriced,
            RideStatus.cooking => med ? S.medPacking : S.orderCooking,
            RideStatus.searching => S.orderSearching,
            RideStatus.accepted => S.orderToShop,
            RideStatus.arrived => S.orderAtShop,
            _ => away == null ? S.orderComing : S.driverInMinutes(etaMinutes(away)),
          },
          style: _title,
        ),
        Text(r.status == RideStatus.placed ? (med ? S.medWaitingHint : S.orderWaitingHint) : o.name, style: _muted),
        const SizedBox(height: 14),
        if (riding && app.waitingLive) ...[
          SizedBox(
            height: 170,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LiveMap(tiles: app.geo.live, center: app.driverAt ?? r.drop.point, drop: r.drop.point, bike: app.driverAt),
            ),
          ),
          const SizedBox(height: 12),
        ],
        // দাম জানানোর পর হিসাবটাই আগে, ধাপ পরে
        if (!priced) ...[
          StepList([med ? S.stepMedPrice : S.stepTaken, med ? S.stepMedPacked : S.stepReady, S.stepComing, S.stepGot], reached),
          const SizedBox(height: 12),
        ],
        if (driver) ...[
          DriverPinCard(app),
          const SizedBox(height: 12),
        ],
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(o.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: _strong)),
                  _call(context, med ? S.callPharmacy : S.callShop, o.phone),
                ],
              ),
              if (med) MedicineSummary(app) else OrderLines(o.items),
              if (med && o.goods > 0) MoneyRow(S.medPrice, o.goods),
              MoneyRow(S.deliveryCharge, r.fare),
              if (med && o.goods == 0)
                Text(S.medPriceLater, style: _muted)
              else ...[
                Divider(height: 16, color: kLine),
                MoneyRow('${S.total} · ${S.payName('cash')}', r.toPay, big: true),
                Text(S.payOnHand, style: _muted),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (priced) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(12)),
            child: Text(S.medPriceFinal, style: TextStyle(fontSize: 15, color: kAccent)),
          ),
          const SizedBox(height: 12),
          if (app.confirming)
            SizedBox(height: 56, child: Center(child: CircularProgressIndicator(color: kAccent)))
          // তালিকা না দেখে যেন কেউ মেনে না নেন
          else if (app.medList?.items.any((i) => i.price != null) ?? false)
            PrimaryButton(
              S.medConfirm,
              onTap: () async {
                final problem = await app.confirmMedicine();
                if (problem != null && context.mounted) showDemoNote(context, problem);
              },
            ),
        ],
        if (r.buyerCanCancel)
          Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () async {
                final problem = await app.cancelRide();
                if (problem != null && context.mounted) showDemoNote(context, problem);
              },
              child: Text(S.cancelOrder, style: TextStyle(fontSize: 15, color: kRed, fontWeight: FontWeight.w600)),
            ),
          )
        else if (r.status == RideStatus.cooking || r.status == RideStatus.searching)
          Text(S.orderLateNote, textAlign: TextAlign.center, style: _muted),
      ],
    );
  }
}

/// কোন ধাপ পর্যন্ত হয়েছে, টিক চিহ্নসহ
class StepList extends StatelessWidget {
  const StepList(this.steps, this.reached, {super.key});
  final List<String> steps;
  final int reached;

  @override
  Widget build(BuildContext context) => CardBox(
          child: Column(
            children: [
              for (final (i, name) in steps.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(
                        i < reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: i < reached ? kAccent : kMuted,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: i < reached ? FontWeight.w700 : FontWeight.w400,
                            color: i < reached ? kInk : kMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
}

/// চালকের নাম, কল, আর জিনিস হাতে পাওয়ার পিন
class DriverPinCard extends StatelessWidget {
  const DriverPinCard(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) => CardBox(
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: tint(0xFFD2E2D6),
                      child: Icon(Icons.two_wheeler, color: kAccent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Text(app.driverName, style: _strong), Text(app.driverPlate, style: _muted)],
                      ),
                    ),
                    _call(context, S.call, app.ride!.driverPhone),
                  ],
                ),
                Divider(height: 24, color: kLine),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Text(S.orderPin, style: _strong), Text(S.tellOrderPin, style: _muted)],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        digits(app.pin),
                        style: const TextStyle(
                          fontSize: 24,
                          letterSpacing: 4,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
}

Widget _call(BuildContext context, String tip, String phone) => IconButton.filledTonal(
  tooltip: tip,
  style: IconButton.styleFrom(
    backgroundColor: kGreenLight,
    foregroundColor: kAccent,
    minimumSize: const Size(48, 48),
  ),
  onPressed: () => openPhone(context, phone),
  icon: const Icon(Icons.call_rounded),
);
