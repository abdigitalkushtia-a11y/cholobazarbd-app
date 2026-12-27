import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'driver_screens.dart';
import 'driver_state.dart';

Widget _money(String label, String value, {bool big = false}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 2),
  child: Row(
    children: [
      Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: kMuted))),
      const SizedBox(width: 8),
      Text(value, style: TextStyle(fontSize: big ? 22 : 16, fontWeight: FontWeight.w700, color: kInk)),
    ],
  ),
);

/// কেনার আগে: নিজের কাছে কত টাকা লাগবে আর নিজের চার্জ। কেনার পর: ক্রেতার কাছ থেকে কত নেবেন।
class ErrandMoney extends StatelessWidget {
  const ErrandMoney(this.e, this.d, {super.key});
  final Errand e;
  final DriverState d;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: e.bought
        ? [
            _money(S.takeFromBuyer, taka(d.cash), big: true),
            _money(S.totalBill, taka(e.goods)),
            _money(S.yourCharge, taka(d.fare)),
          ]
        : [
            _money(S.ownMoney, S.upToTaka(e.limit)),
            _money(S.yourCharge, taka(d.fare), big: true),
            Text(S.goodsPaidBack, style: TextStyle(fontSize: 13, color: kMuted)),
          ],
  );
}

/// লিস্ট আর টাকার হিসাব (বাজারে যাওয়ার সময়, আর ক্রেতার কাছে যাওয়ার সময়)
class ErrandCard extends StatelessWidget {
  const ErrandCard(this.e, this.d, {super.key});
  final Errand e;
  final DriverState d;

  @override
  Widget build(BuildContext context) => DarkCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, item) in e.items.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(child: Text(item.line, style: TextStyle(fontSize: 15, color: kSoft))),
                if (e.bought) ...[
                  const SizedBox(width: 8),
                  Text(
                    e.priceOf(i) > 0 ? taka(e.priceOf(i)) : S.notFoundMe,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: e.priceOf(i) > 0 ? kInk : kMuted),
                  ),
                ],
              ],
            ),
          ),
        Divider(height: 18, color: kLine),
        ErrandMoney(e, d),
      ],
    ),
  );
}

/// বাজারে: প্রতিটা জিনিসের আসল দাম বা "পাইনি", মোট, ছবি, আর রওনা।
/// দাম আর ছবি ফোনে মনে রাখে, কারণ ক্যামেরা খুললে কম মেমোরির ফোনে অ্যাপ বন্ধ হয়ে যেতে পারে।
class ErrandBuy extends StatefulWidget {
  const ErrandBuy(this.d, this.e, {super.key});
  final DriverState d;
  final Errand e;

  @override
  State<ErrandBuy> createState() => _ErrandBuyState();
}

class _ErrandBuyState extends State<ErrandBuy> {
  DriverState get d => widget.d;
  Errand get e => widget.e;
  late final String _id = d.trip!.id;
  String get _kind => 'bill_$_id';
  late final List<TextEditingController> _price;
  late final List<bool> _missing;
  Uint8List? _photo;
  String? error;

  @override
  void initState() {
    super.initState();
    // খসড়া: কমা দিয়ে আলাদা দাম, "x" মানে পাওয়া যায়নি
    final saved = d.picker.draft('prices_$_id').split(',');
    final ok = saved.length == e.items.length;
    _missing = [for (var i = 0; i < e.items.length; i++) ok && saved[i] == 'x'];
    _price = [
      for (var i = 0; i < e.items.length; i++) TextEditingController(text: ok && saved[i] != 'x' ? saved[i] : ''),
    ];
    d.picker.restore([_kind]).then((found) {
      if (mounted && _photo == null) setState(() => _photo = found[_kind]);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    for (final c in _price) {
      c.dispose();
    }
    super.dispose();
  }

  int _of(int i) => _missing[i] ? 0 : int.tryParse(toAsciiDigits(_price[i].text.trim())) ?? 0;
  List<int> get _bill => [for (var i = 0; i < e.items.length; i++) _of(i)];
  int get _total => _bill.fold(0, (a, n) => a + n);

  void _changed() {
    d.picker.saveDraft('prices_$_id', [for (var i = 0; i < e.items.length; i++) _missing[i] ? 'x' : '${_of(i) == 0 ? '' : _of(i)}'].join(','));
    setState(() => error = null);
  }

  Future<void> _takePhoto() async {
    String? problem;
    try {
      final bytes = await d.picker.pick(_kind, camera: true);
      if (bytes != null && bytes.length > maxPhotoBytes) {
        problem = S.photoTooBig;
      } else if (bytes != null) {
        _photo = bytes;
      }
    } catch (_) {
      problem = S.photoFailed;
    }
    if (mounted) setState(() => error = problem);
  }

  Future<void> _done() async {
    FocusScope.of(context).unfocus();
    final photo = _photo;
    final all = [for (var i = 0; i < e.items.length; i++) _missing[i] || _of(i) > 0].every((ok) => ok);
    final stop = !all
        ? S.fillEveryItem
        : _total == 0
        ? S.nothingBought
        : _total > e.limit
        ? S.overCustomerLimit(e.limit)
        : photo == null
        ? S.needPhoto
        : null;
    if (stop != null) return setState(() => error = stop);
    final problem = await d.finishBuying(_bill, photo!);
    if (mounted && problem != null) setState(() => error = problem);
  }

  Widget _item(int i) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            e.items[i].line,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _missing[i] ? kMuted : kInk,
              decoration: _missing[i] ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: TextField(
            key: Key('price$i'),
            controller: _price[i],
            enabled: !_missing[i],
            onChanged: (_) => _changed(),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(5)],
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
            decoration: InputDecoration(
              isDense: true,
              hintText: S.realPrice,
              hintStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: kMuted),
              prefixText: '৳ ',
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
              filled: true,
              fillColor: kGround,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        const SizedBox(width: 4),
        TextButton(
          key: Key('missing$i'),
          style: TextButton.styleFrom(
            minimumSize: const Size(52, 48),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            foregroundColor: _missing[i] ? kRed : kMuted,
          ),
          onPressed: () {
            _missing[i] = !_missing[i];
            _changed();
          },
          child: Text(S.notFoundMe, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final over = _total > e.limit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < e.items.length; i++) _item(i),
              Divider(height: 18, color: kLine),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.totalBill, style: TextStyle(fontSize: 14, color: kMuted)),
                        Text(S.customerLimit(e.limit), style: TextStyle(fontSize: 13, color: over ? kRed : kMuted)),
                      ],
                    ),
                  ),
                  Text(
                    taka(_total),
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: over ? kRed : kInk),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_photo case final photo?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(photo, height: 120, fit: BoxFit.cover, cacheWidth: 700),
            ),
          ),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: kAccent,
              side: BorderSide(color: kLine, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _takePhoto,
            icon: const Icon(Icons.photo_camera_rounded),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_photo == null ? S.takeGoodsPhoto : S.retakePhoto, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        if (error case final why?)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(why, style: TextStyle(fontSize: 14, color: kRed)),
          ),
        const SizedBox(height: 12),
        d.busy
            ? const SizedBox(height: 56, child: Center(child: CircularProgressIndicator()))
            : PrimaryButton(S.boughtAndGo, color: kGo, onTap: _done),
      ],
    );
  }
}
