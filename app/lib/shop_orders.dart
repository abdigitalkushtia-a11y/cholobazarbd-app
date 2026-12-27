import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'market_screens.dart';
import 'medicine_screens.dart';

// দোকানদারের দিক: চলতি অর্ডার আর মাসের হিসাব

TextStyle get _strong => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);

/// "হ্যাঁ" চাপলে তবেই true
Future<bool> _sure(BuildContext context, String ask, String yes) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ask, style: TextStyle(fontSize: 17, color: kInk)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(S.no)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// একটা চলতি অর্ডার, অবস্থা অনুযায়ী বাটনসহ
class ShopOrderCard extends StatefulWidget {
  const ShopOrderCard(this.app, this.r, {super.key});
  final AppState app;
  final BookedRide r;

  @override
  State<ShopOrderCard> createState() => _ShopOrderCardState();
}

class _ShopOrderCardState extends State<ShopOrderCard> {
  bool busy = false;
  AppState get app => widget.app;
  BookedRide get r => widget.r;

  Future<void> _do(Future<void> Function() job) async {
    if (busy) return;
    setState(() => busy = true);
    final note = await app.shopWork(job);
    if (!mounted) return;
    setState(() => busy = false);
    if (note != null) showDemoNote(context, note);
  }

  Future<void> _refuse() async {
    if (await _sure(context, S.refuseAsk, S.yesRefuse) && mounted) _do(() => app.rides.shopCancel(r.id));
  }

  /// দোকানের এখনকার দামে মোট কত। কোনো জিনিস তালিকায় না থাকলে null
  int? get _myTotal {
    final now = {for (final i in app.shopItems ?? const <ShopItem>[]) i.id: i.price};
    var sum = 0;
    for (final i in r.order!.items) {
      final price = now[i.id];
      if (price == null) return null;
      sum += price * i.n;
    }
    return sum;
  }

  Widget _person(IconData icon, String name, String sub, String phone) => Row(
    children: [
      Icon(icon, color: kAccent),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: _strong),
            Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: _muted),
          ],
        ),
      ),
      IconButton(
        tooltip: '${S.call}: $name',
        color: kAccent,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        onPressed: () => openPhone(context, phone),
        icon: const Icon(Icons.call_rounded),
      ),
    ],
  );

  Widget _text(String label, VoidCallback onTap) => TextButton(
    style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 48)),
    onPressed: onTap,
    child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
  );

  @override
  Widget build(BuildContext context) {
    final o = r.order!, st = r.status, finder = app.finderOf(r.id);
    final hasDriver = st == RideStatus.accepted || st == RideStatus.arrived || st == RideStatus.riding;
    final fresh = st == RideStatus.placed, med = o.med;
    final mine = _myTotal;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: fresh ? Border.all(color: kAccent, width: 2) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  switch (st) {
                    RideStatus.placed => med ? S.medNewOrder : S.newOrder,
                    RideStatus.priced => S.medBuyerWait,
                    RideStatus.cooking => med ? S.medPack : S.preparing,
                    RideStatus.searching => finder?.noDriver ?? false ? S.noDriverTitle : S.orderSearching,
                    RideStatus.accepted => S.orderToShop,
                    RideStatus.arrived => S.orderAtShop,
                    _ => S.stepComing,
                  },
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: fresh ? kAccent : kInk),
                ),
              ),
              if (r.createdAt != null)
                Text(S.clock(r.createdAt!.hour * 60 + r.createdAt!.minute), style: _muted),
            ],
          ),
          if (st == RideStatus.searching && !(finder?.noDriver ?? false))
            Text(
              finder?.trouble ?? false
                  ? S.searchTrouble
                  : (finder?.asked ?? 0) > 0
                  ? S.askingDriver(finder!.asked)
                  : S.searchLiveHint,
              style: _muted,
            ),
          const SizedBox(height: 8),
          if (med)
            // দাম বসানোর পর তালিকা বদলায়, তাই তখন নতুন করে আনা
            MedicineFold(
              app.rides,
              r,
              key: ValueKey(fresh),
              builder: fresh
                  ? (l) => MedicinePricing(
                      l.items,
                      limit: app.medicineRules?.limit ?? const ShopRules().limit,
                      busy: busy,
                      onSend: (items) => _do(() => app.rides.priceMedicine(r.id, items)),
                      onRefuse: (why) => _do(() => app.rides.shopCancel(r.id, why: why)),
                    )
                  : null,
            )
          else
            OrderLines(o.items),
          if (!med || !fresh) ...[
            Divider(height: 14, color: kLine),
            MoneyRow(med ? S.medPrice : S.goodsPrice, o.goods, big: true),
          ],
          if (med && (st == RideStatus.cooking || st == RideStatus.searching)) Text(S.medSealNote, style: _muted),
          // দাম সার্ভার মেলাতে পারে না, তাই এখানে সতর্ক করা
          if (fresh && !med && app.shopItems != null && mine != o.goods)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: kAmberBack, borderRadius: BorderRadius.circular(10)),
              child: Text(S.priceDiffers(mine ?? 0), style: TextStyle(fontSize: 14, color: kAmberInk)),
            ),
          const SizedBox(height: 6),
          _person(Icons.person_rounded, r.riderName, r.drop.title, r.riderPhone),
          if (hasDriver) _person(Icons.two_wheeler, r.driverName, r.driverPlate, r.driverPhone),
          if (st == RideStatus.accepted || st == RideStatus.arrived)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(12)),
              child: Text(S.takeFromDriver(o.goods), style: _strong),
            ),
          const SizedBox(height: 8),
          // দাম বসানোর ঘরের নিজের বোতাম আছে
          if (med && fresh)
            const SizedBox.shrink()
          else if (busy)
            SizedBox(height: 56, child: Center(child: CircularProgressIndicator(color: kAccent)))
          else
            ...switch (st) {
              RideStatus.placed => [
                Row(
                  children: [
                    Expanded(child: _text(S.refuse, _refuse)),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: PrimaryButton(S.takeOrder, onTap: () => _do(() => app.rides.shopAccept(r))),
                    ),
                  ],
                ),
              ],
              RideStatus.priced => [Center(child: _text(S.refuse, _refuse))],
              RideStatus.cooking => [
                PrimaryButton(S.readyCall, onTap: () => _do(() => app.rides.shopReady(r.id))),
                Center(child: _text(S.refuse, _refuse)),
              ],
              RideStatus.searching => [
                if (finder?.noDriver ?? false)
                  PrimaryButton(
                    S.searchAgain,
                    onTap: () async {
                      final note = await finder!.again();
                      if (note != null && context.mounted) showDemoNote(context, note);
                    },
                  ),
                Center(child: _text(S.refuse, _refuse)),
              ],
              RideStatus.accepted || RideStatus.arrived => [Center(child: _text(S.refuse, _refuse))],
              RideStatus.riding => [
                Center(
                  child: _text(S.goodsReturned, () async {
                    if (await _sure(context, S.returnedAsk(o.goods), S.yesReturned) && mounted) {
                      _do(() => app.rides.shopCancel(r.id, returned: true));
                    }
                  }),
                ),
              ],
              _ => const <Widget>[],
            },
        ],
      ),
    );
  }
}

/// হিসাব: এই মাসে কয়টা অর্ডার, কত টাকার, কমিশন কত
class ShopSales extends StatefulWidget {
  const ShopSales(this.app, {super.key});
  final AppState app;

  @override
  State<ShopSales> createState() => _ShopSalesState();
}

class _ShopSalesState extends State<ShopSales> {
  late var _sales = _load();
  Stream<List<BookedRide>> _load() => widget.app.rides.shopSales(widget.app.profile!.uid, monthKey(DateTime.now()));

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _sales,
    builder: (context, snap) {
      if (snap.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(S.ordersFailed, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: kRed)),
                const SizedBox(height: 12),
                PrimaryButton(S.tryAgain, onTap: () => setState(() => _sales = _load())),
              ],
            ),
          ),
        );
      }
      final all = snap.data;
      if (all == null) return Center(child: CircularProgressIndicator(color: kAccent));
      final done = [for (final r in all.reversed) if (r.status == RideStatus.done && r.order != null) r];
      final cut = done.fold(0, (a, r) => a + r.order!.cut);
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.salesTitle, style: _muted),
                Text(
                  taka(done.fold(0, (a, r) => a + r.order!.goods)),
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: kInk),
                ),
                Text('${S.orderCount}: ${digits(done.length)}', style: _strong),
                if (cut > 0) MoneyRow(S.commissionWord, cut),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (done.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(S.noSales, textAlign: TextAlign.center, style: _muted),
            ),
          for (final r in done) ...[
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(r.riderName, style: _strong)),
                      Text(taka(r.order!.goods), style: _strong),
                    ],
                  ),
                  if (r.endedAt != null) Text(S.dayTime(r.endedAt!), style: _muted),
                  if (!r.order!.med) Text(r.order!.items.map((i) => '${i.name} × ${digits(i.n)}').join(', '), style: _muted),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      );
    },
  );
}
