import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'market_screens.dart';

TextStyle get _title => TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);
TextStyle get _strong => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _error => TextStyle(fontSize: 14, color: kRed);

Widget _head(AppState app, String title) => Row(
  children: [
    BackCircle(onTap: app.back),
    const SizedBox(width: 12),
    Expanded(child: Text(title, style: _title)),
  ],
);

/// ১. বাজারের লিস্ট: জিনিস, কতটুকু, আর সর্বোচ্চ কত টাকার
class ErrandScreen extends StatefulWidget {
  const ErrandScreen(this.app, {super.key});
  final AppState app;

  @override
  State<ErrandScreen> createState() => _ErrandScreenState();
}

class _ErrandScreenState extends State<ErrandScreen> {
  AppState get app => widget.app;
  late final rows = [
    for (final (name, qty) in app.errandRows) (TextEditingController(text: name), TextEditingController(text: qty)),
  ];
  late final limit = TextEditingController(text: app.errandLimit);
  final _scroll = ScrollController();

  /// বোতাম চাপার পর থেকে কী বাকি সেটা দেখায়
  bool checked = false;

  @override
  void dispose() {
    for (final (a, b) in rows) {
      a.dispose();
      b.dispose();
    }
    limit.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _save() => setState(() {
    app.errandRows = [for (final (a, b) in rows) (a.text, b.text)];
    app.errandLimit = limit.text;
  });

  void _remove(int i) {
    final (a, b) = rows.removeAt(i);
    _save();
    // মুছে ফেলা ঘর স্ক্রিন থেকে সরার পর বন্ধ করা
    WidgetsBinding.instance.addPostFrameCallback((_) {
      a.dispose();
      b.dispose();
    });
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (app.errandListStop != null) return setState(() => checked = true);
    app.openErrandSend();
  }

  Widget _field(String id, TextEditingController c, String hint, int max, {bool number = false, String? prefix}) =>
      TextField(
        key: Key(id),
        controller: c,
        onChanged: (_) => _save(),
        keyboardType: number ? TextInputType.number : TextInputType.text,
        textInputAction: TextInputAction.next,
        inputFormatters: [LengthLimitingTextInputFormatter(max)],
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: kMuted, fontWeight: FontWeight.w400),
          prefixText: prefix,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          filled: true,
          fillColor: kGround,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final stop = app.errandListStop;
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(20),
            children: [
              _head(app, S.listBazar),
              const SizedBox(height: 14),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.whatNeeded, style: _strong),
                    const SizedBox(height: 8),
                    for (final (i, (name, qty)) in rows.indexed)
                      Padding(
                        key: ObjectKey(name),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(child: _field('item$i', name, i == 0 ? S.listItemHint : S.listItem, 40)),
                            const SizedBox(width: 8),
                            SizedBox(width: 88, child: _field('qty$i', qty, i == 0 ? S.itemQtyHint : S.itemQty, 20)),
                            if (rows.length > 1)
                              IconButton(
                                tooltip: S.removeItem,
                                onPressed: () => _remove(i),
                                icon: Icon(Icons.close_rounded, color: kMuted),
                              ),
                          ],
                        ),
                      ),
                    if (rows.length < maxErrandItems)
                      TextButton.icon(
                        style: TextButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: kAccent),
                        onPressed: () {
                          rows.add((TextEditingController(), TextEditingController()));
                          _save();
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: Text(S.addAnother, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.maxGoods, style: _strong),
                    const SizedBox(height: 8),
                    _field('limit', limit, digits(500), 6, number: true, prefix: '৳ '),
                    const SizedBox(height: 6),
                    Text(S.maxGoodsHint, style: _muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (stop != null && (checked || stop == S.listOff))
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Align(alignment: Alignment.centerLeft, child: Text(stop, style: _error)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: PrimaryButton(S.next, onTap: _next),
        ),
      ],
    );
  }
}

/// ২. কোন বাজার থেকে, কোথায় যাবে, সর্বোচ্চ কত লাগবে
class ErrandSendScreen extends StatelessWidget {
  const ErrandSendScreen(this.app, {super.key});
  final AppState app;

  Widget _place(IconData icon, Color color, String label, Place? place, bool market) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => app.pickErrandPlace(market: market),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _muted),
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

  @override
  Widget build(BuildContext context) {
    final q = app.errandQuote, fee = app.errandRules.fee, stop = app.errandQuoting ? null : app.errandStop;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _head(app, S.listBazar),
              const SizedBox(height: 14),
              CardBox(
                child: Column(
                  children: [
                    _place(Icons.shopping_basket_rounded, kAccent, S.whichMarket, app.errandFrom, true),
                    Divider(height: 12, color: kLine),
                    _place(Icons.location_on_rounded, kRed, S.deliverHere, app.deliverTo, false),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.errandItems.map((i) => i.line).join(' · '), style: TextStyle(fontSize: 15, color: kInk)),
                    Divider(height: 18, color: kLine),
                    Row(
                      children: [
                        Expanded(child: Text(S.goodsPrice, style: _muted)),
                        Text(S.upToTaka(app.errandMax), style: TextStyle(fontSize: 15, color: kInk)),
                      ],
                    ),
                    if (q != null) ...[
                      MoneyRow(S.deliveryCharge, q.total - fee),
                      MoneyRow(S.errandFee, fee),
                      Divider(height: 16, color: kLine),
                      MoneyRow(S.mostYouPay, app.errandMax + q.total, big: true),
                    ] else if (app.errandQuoting)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: LinearProgressIndicator(color: kAccent, backgroundColor: kGreenLight),
                      ),
                    const SizedBox(height: 4),
                    Text(S.lessIfLess, style: _muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (stop ?? app.bookError case final why?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Expanded(child: Text(why, style: _error)),
                if (why == S.routeFailed) TextButton(onPressed: app.quoteErrand, child: Text(S.tryAgain)),
              ],
            ),
          ),
        if (q != null && stop == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: app.booking
                ? SizedBox(height: 56, child: Center(child: CircularProgressIndicator(color: kAccent)))
                : PrimaryButton(S.sendToBazar, onTap: app.sendErrand),
          ),
      ],
    );
  }
}

/// লিস্ট, কেনার পর আসল দাম বা "পাননি"
class ErrandLines extends StatelessWidget {
  const ErrandLines(this.e, {super.key});
  final Errand e;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, item) in e.items.indexed)
        if (e.priceOf(i) > 0)
          MoneyRow(item.line, e.priceOf(i))
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: Text(item.line, style: _muted)),
                if (e.bought) Text(S.notFound, style: TextStyle(fontSize: 15, color: kRed)),
              ],
            ),
          ),
    ],
  );
}

/// দুই চার্জ, আর কেনা না হলে জিনিসের সীমা
class ErrandCharges extends StatelessWidget {
  const ErrandCharges(this.r, {super.key});
  final BookedRide r;

  @override
  Widget build(BuildContext context) {
    final e = r.errand!;
    return Column(
      children: [
        Divider(height: 16, color: kLine),
        if (!e.bought)
          Row(
            children: [
              Expanded(child: Text(S.goodsPrice, style: _muted)),
              Text(S.upToTaka(e.limit), style: TextStyle(fontSize: 15, color: kInk)),
            ],
          )
        else
          MoneyRow(S.goodsPrice, e.goods),
        MoneyRow(S.deliveryCharge, r.fare - e.fee),
        MoneyRow(S.errandFee, e.fee),
      ],
    );
  }
}

/// সার্ভারে রাখা একটা ছবি (জিনিসের বা প্রেসক্রিপশনের), চাপলে তবেই আনে
class PhotoButton extends StatelessWidget {
  const PhotoButton(this.label, this.load, {super.key});
  final String label;
  final Future<Uint8List?> Function() load;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: kAccent),
    onPressed: () {
      final photo = load();
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: kCard,
          clipBehavior: Clip.antiAlias,
          child: FutureBuilder<Uint8List?>(
            future: photo,
            builder: (context, s) => s.connectionState != ConnectionState.done
                ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
                : s.data == null
                ? Padding(padding: const EdgeInsets.all(30), child: Text(S.noPhoto, textAlign: TextAlign.center, style: _muted))
                : InteractiveViewer(child: Image.memory(s.data!)),
          ),
        ),
      );
    },
    icon: const Icon(Icons.photo_rounded),
    label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
  );
}

/// ৩. বাজার চলছে: ধাপ, চালক, পিন, লিস্ট আর কেনার পর আসল বিল
class ErrandTripScreen extends StatelessWidget {
  const ErrandTripScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final r = app.ride!, e = r.errand!;
    final riding = r.status == RideStatus.riding, away = app.metersToGo;
    final reached = switch (r.status) {
      RideStatus.searching => 0,
      RideStatus.accepted || RideStatus.arrived => 1,
      _ => 2,
    };
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          switch (r.status) {
            RideStatus.searching => S.orderSearching,
            RideStatus.accepted => S.toMarket,
            RideStatus.arrived => S.buyingNow,
            _ => away == null ? S.orderComing : S.driverInMinutes(etaMinutes(away)),
          },
          style: _title,
        ),
        Text(r.status == RideStatus.arrived ? S.buyingHint : r.pickup.title, style: _muted),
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
        StepList([S.stepFound, S.stepBought, S.stepGot], reached),
        const SizedBox(height: 12),
        if (reached > 0) ...[DriverPinCard(app), const SizedBox(height: 12)],
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ErrandLines(e),
              ErrandCharges(r),
              Divider(height: 16, color: kLine),
              MoneyRow(
                e.bought ? '${S.total} · ${S.payName('cash')}' : S.mostYouPay,
                e.bought ? r.toPay : r.toPay + e.limit,
                big: true,
              ),
              Text(e.bought ? S.payOnHand : S.lessIfLess, style: _muted),
              if (e.bought) PhotoButton(S.seePhoto, () => app.rides.billPhoto(r.id)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (r.buyerCanCancel)
          Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () async {
                final problem = await app.cancelRide();
                if (problem != null && context.mounted) showDemoNote(context, problem);
              },
              child: Text(S.cancelList, style: TextStyle(fontSize: 15, color: kRed, fontWeight: FontWeight.w600)),
            ),
          )
        else if (r.status == RideStatus.arrived)
          Text(S.listCannotCancel, textAlign: TextAlign.center, style: _muted),
      ],
    );
  }
}
