import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'errand_screens.dart';
import 'market_screens.dart';
import 'shop_screens.dart';

// ওষুধ: ক্রেতার অর্ডারের পাতা, ওষুধের তালিকা, আর ফার্মেসির দাম বসানো

TextStyle get _title => TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
TextStyle get _strong => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk);
TextStyle get _muted => TextStyle(fontSize: 14, color: kMuted);
TextStyle get _error => TextStyle(fontSize: 14, color: kRed);

Widget _field(
  String id,
  TextEditingController c,
  String hint,
  int max,
  VoidCallback changed, {
  bool number = false,
  bool enabled = true,
}) => TextField(
  key: Key(id),
  controller: c,
  enabled: enabled,
  onChanged: (_) => changed(),
  keyboardType: number ? TextInputType.number : TextInputType.text,
  textInputAction: TextInputAction.next,
  inputFormatters: [LengthLimitingTextInputFormatter(max)],
  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk),
  decoration: InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: kMuted, fontWeight: FontWeight.w400),
    prefixText: number ? '৳ ' : null,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
    filled: true,
    fillColor: kGround,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  ),
);

Widget _amber(String text) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(color: kAmberBack, borderRadius: BorderRadius.circular(12)),
  child: Text(text, style: TextStyle(fontSize: 14, color: kAmberInk)),
);

Widget _addButton(String label, VoidCallback onTap) => TextButton.icon(
  style: TextButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: kAccent),
  onPressed: onTap,
  icon: const Icon(Icons.add_rounded),
  label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
);

/// ১. ক্রেতা: প্রেসক্রিপশনের ছবি, ওষুধের নাম, কোথায় যাবে
class MedicineScreen extends StatefulWidget {
  const MedicineScreen(this.app, {super.key});
  final AppState app;

  @override
  State<MedicineScreen> createState() => _MedicineScreenState();
}

class _MedicineScreenState extends State<MedicineScreen> {
  AppState get app => widget.app;
  late final rows = [
    for (final (name, qty) in app.medRows) (TextEditingController(text: name), TextEditingController(text: qty)),
  ];

  /// বোতাম চাপার পর থেকে কী বাকি সেটা দেখায়
  bool checked = false;
  String? photoNote;

  @override
  void dispose() {
    for (final (a, b) in rows) {
      a.dispose();
      b.dispose();
    }
    super.dispose();
  }

  void _save() => setState(() => app.medRows = [for (final (a, b) in rows) (a.text, b.text)]);

  void _remove(int i) {
    final (a, b) = rows.removeAt(i);
    _save();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      a.dispose();
      b.dispose();
    });
  }

  Future<void> _photo() async {
    FocusScope.of(context).unfocus();
    final camera = await askCamera(context);
    if (camera == null) return;
    final note = await app.pickRx(camera: camera);
    if (mounted) setState(() => photoNote = note);
  }

  void _send() {
    FocusScope.of(context).unfocus();
    if (!app.medReady) return setState(() => checked = true);
    app.placeOrder();
  }

  Widget _rx() {
    final photo = app.medPhoto;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.rxTitle, style: _strong),
          const SizedBox(height: 8),
          if (photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(photo, height: 150, width: double.infinity, fit: BoxFit.cover, gaplessPlayback: true),
            ),
            Wrap(
              children: [
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: kAccent),
                  onPressed: _photo,
                  child: Text(S.rxChange),
                ),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 48), foregroundColor: kRed),
                  onPressed: app.removeRx,
                  child: Text(S.rxRemove),
                ),
              ],
            ),
          ] else
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                foregroundColor: kAccent,
                side: BorderSide(color: kAccent),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _photo,
              icon: const Icon(Icons.photo_camera_rounded),
              label: Text(S.rxAdd, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          if (photoNote != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(photoNote!, style: _error),
            ),
          const SizedBox(height: 6),
          Text(S.rxPrivate, style: _muted),
        ],
      ),
    );
  }

  Widget _names() => CardBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.medNames, style: _strong),
        Text(S.medNamesHint, style: _muted),
        const SizedBox(height: 8),
        for (final (i, (name, qty)) in rows.indexed)
          Padding(
            key: ObjectKey(name),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: _field('med$i', name, i == 0 ? S.medItemHint : S.medItem, 60, _save)),
                const SizedBox(width: 8),
                SizedBox(width: 88, child: _field('medQty$i', qty, i == 0 ? S.medQtyHint : S.itemQty, 20, _save)),
                if (rows.length > 1)
                  IconButton(
                    tooltip: S.removeItem,
                    onPressed: () => _remove(i),
                    icon: Icon(Icons.close_rounded, color: kMuted),
                  ),
              ],
            ),
          ),
        if (rows.length < maxMedicineAsk)
          _addButton(S.medAnother, () {
            rows.add((TextEditingController(), TextEditingController()));
            _save();
          }),
      ],
    ),
  );

  Widget _place() => CardBox(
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
  );

  @override
  Widget build(BuildContext context) {
    final q = app.orderQuote, stop = app.orderQuoting ? null : app.orderStop;
    final why = stop ?? (checked && !app.medReady ? S.medEmpty : app.bookError);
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.medicine, style: _title),
                        Text(app.store?.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: _muted),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _rx(),
              const SizedBox(height: 12),
              _names(),
              const SizedBox(height: 12),
              _amber(S.medNeedsRx),
              const SizedBox(height: 12),
              _place(),
              const SizedBox(height: 12),
              CardBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (q != null)
                      MoneyRow(S.deliveryCharge, q.total)
                    else if (app.orderQuoting)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: LinearProgressIndicator(color: kAccent, backgroundColor: kGreenLight),
                      ),
                    Text(S.medPriceLater, style: _muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (why != null)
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
                ? SizedBox(
                    height: 56,
                    child: Center(child: CircularProgressIndicator(color: kAccent)),
                  )
                : PrimaryButton(S.medSend, onTap: _send),
          ),
      ],
    );
  }
}

/// ওষুধের নাম, দাম বসলে দাম বা "নেই"
class MedicineLines extends StatelessWidget {
  const MedicineLines(this.items, {super.key});
  final List<MedicineItem> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final i in items)
        if ((i.price ?? 0) > 0)
          MoneyRow(i.line, i.price!)
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(child: Text(i.line, style: _muted)),
                if (i.price == 0) Text(S.medNone, style: TextStyle(fontSize: 15, color: kRed)),
              ],
            ),
          ),
    ],
  );
}

/// ক্রেতার চলতি অর্ডারের ওষুধ আর প্রেসক্রিপশন
class MedicineSummary extends StatelessWidget {
  const MedicineSummary(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final l = app.medList;
    if (app.medListFailed) return _ListFailed(() => app.loadMedList(again: true));
    if (l == null) return const _ListLoading();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [MedicineLines(l.items), if (l.rx) PhotoButton(S.rxSee, () => app.rides.prescription(app.ride!.id))],
    );
  }
}

class _ListLoading extends StatelessWidget {
  const _ListLoading();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: LinearProgressIndicator(color: kAccent, backgroundColor: kGreenLight),
  );
}

class _ListFailed extends StatelessWidget {
  const _ListFailed(this.again);
  final VoidCallback again;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(S.medListFailed, style: _error)),
      TextButton(onPressed: again, child: Text(S.tryAgain)),
    ],
  );
}

/// একটা অর্ডারের ওষুধ সার্ভার থেকে এনে দেখানো (ইতিহাস আর ফার্মেসির চলতি অর্ডারে)
class MedicineFold extends StatefulWidget {
  const MedicineFold(this.rides, this.r, {super.key, this.builder});
  final RideStore rides;
  final BookedRide r;

  /// না দিলে শুধু তালিকা
  final Widget Function(MedicineList list)? builder;

  @override
  State<MedicineFold> createState() => _MedicineFoldState();
}

class _MedicineFoldState extends State<MedicineFold> {
  late var list = widget.rides.medicineList(widget.r.id);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: list,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) return const _ListLoading();
      if (s.hasError) {
        return _ListFailed(
          () => setState(() {
            list = widget.rides.medicineList(widget.r.id);
          }),
        );
      }
      final l = s.data!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (l.rx) PhotoButton(S.rxSee, () => widget.rides.prescription(widget.r.id)),
          widget.builder?.call(l) ?? MedicineLines(l.items),
        ],
      );
    },
  );
}

/// একটা ওষুধের সারি, ফার্মেসি লেখার সময়
class _PriceRow {
  _PriceRow(this.asked);

  /// null = ফার্মেসি নিজে যোগ করেছে
  final MedicineItem? asked;
  final name = TextEditingController(), qty = TextEditingController(), price = TextEditingController();
  bool none = false;

  int? get taka {
    final n = int.tryParse(toAsciiDigits(price.text.trim()));
    return n == null || n < 1 || n > maxItemPrice ? null : n;
  }

  /// null = কিছু বাকি
  MedicineItem? get done {
    final title = asked?.name ?? name.text.trim(), p = none ? 0 : taka;
    return title.isEmpty || p == null ? null : MedicineItem(title, asked?.qty ?? qty.text.trim(), p);
  }

  void dispose() {
    name.dispose();
    qty.dispose();
    price.dispose();
  }
}

/// ২. ফার্মেসি: প্রতিটার দাম বা "নেই", প্রেসক্রিপশন দেখে আরো যোগ
class MedicinePricing extends StatefulWidget {
  const MedicinePricing(
    this.items, {
    super.key,
    required this.limit,
    required this.busy,
    required this.onSend,
    required this.onRefuse,
  });
  final List<MedicineItem> items;
  final int limit;
  final bool busy;
  final void Function(List<MedicineItem>) onSend;
  final void Function(String why) onRefuse;

  @override
  State<MedicinePricing> createState() => _MedicinePricingState();
}

class _MedicinePricingState extends State<MedicinePricing> with AutomaticKeepAliveClientMixin {
  /// অনেক অর্ডারের মাঝে সরে গেলেও লেখা দাম যেন না হারায়
  @override
  bool get wantKeepAlive => true;

  late final rows = [for (final i in widget.items) _PriceRow(i), if (widget.items.isEmpty) _PriceRow(null)];
  String? note;

  @override
  void dispose() {
    for (final r in rows) {
      r.dispose();
    }
    super.dispose();
  }

  int get total => rows.fold(0, (a, r) => a + (r.none ? 0 : r.taka ?? 0));
  void _changed() => setState(() => note = null);

  void _remove(_PriceRow r) {
    rows.remove(r);
    _changed();
    WidgetsBinding.instance.addPostFrameCallback((_) => r.dispose());
  }

  void _send() {
    FocusScope.of(context).unfocus();
    final done = [for (final r in rows) r.done];
    final problem = done.contains(null)
        ? S.medPriceMissing
        : total == 0
        ? S.medAllNone
        : total > widget.limit
        ? S.overLimit(widget.limit)
        : null;
    if (problem != null) return setState(() => note = problem);
    widget.onSend([for (final i in done) i!]);
  }

  Future<void> _refuse() async {
    final why = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kCard,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(S.medWhy, style: _strong),
            ),
            for (final w in medicineReasons)
              ListTile(
                minTileHeight: 56,
                title: Text(S.medReason(w), style: TextStyle(fontSize: 16, color: kInk)),
                onTap: () => Navigator.pop(ctx, w),
              ),
          ],
        ),
      ),
    );
    if (why != null) widget.onRefuse(why);
  }

  Widget _row(int i, _PriceRow r) => Padding(
    key: ObjectKey(r),
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (r.asked != null)
          Text(r.asked!.line, style: _strong)
        else
          Row(
            children: [
              Expanded(child: _field('addMed$i', r.name, S.medItem, 60, _changed)),
              const SizedBox(width: 8),
              SizedBox(width: 96, child: _field('addQty$i', r.qty, S.itemQty, 20, _changed)),
              if (rows.length > 1)
                IconButton(
                  tooltip: S.removeItem,
                  onPressed: () => _remove(r),
                  icon: Icon(Icons.close_rounded, color: kMuted),
                ),
            ],
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: _field('medPrice$i', r.price, S.medPriceBox, 6, _changed, number: true, enabled: !r.none)),
            if (r.asked != null) ...[
              const SizedBox(width: 8),
              FilterChip(
                key: Key('none$i'),
                label: Text(S.medNone),
                selected: r.none,
                backgroundColor: kGround,
                selectedColor: kRedBack,
                showCheckmark: false,
                labelStyle: TextStyle(fontFamily: kFont, fontSize: 14, color: r.none ? kRed : kInk),
                onSelected: (v) {
                  r.none = v;
                  _changed();
                },
              ),
            ],
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.medSetPrices, style: _muted),
        const SizedBox(height: 10),
        for (final (i, r) in rows.indexed) _row(i, r),
        if (rows.length < maxMedicineItems)
          _addButton(S.medAddRow, () {
            rows.add(_PriceRow(null));
            _changed();
          }),
        Divider(height: 16, color: kLine),
        MoneyRow(S.total, total, big: true),
        if (note != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(note!, style: _error),
          ),
        const SizedBox(height: 8),
        if (widget.busy)
          SizedBox(
            height: 56,
            child: Center(child: CircularProgressIndicator(color: kAccent)),
          )
        else ...[
          PrimaryButton(S.medSendPrice, onTap: _send),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 48)),
              onPressed: _refuse,
              child: Text(S.medCannot, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ],
    );
  }
}
