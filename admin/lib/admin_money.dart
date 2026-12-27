import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_dashboard.dart';
import 'admin_data.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// ধাপ ৭: টাকার হিসাব। পাওনা বাড়ে শুধু রাইড শেষ হলে (চালকের অ্যাপ, firestore.rules মিলিয়ে দেখে),
// কমে শুধু এখানে টাকা জমা নিলে।

/// কমিশনের শুরুর হার আর সীমা: shared/lib/src/money.dart আর firestore.rules-এও একই
const startPercent = 15, startLimit = 500;

/// লেখা থেকে পূর্ণ সংখ্যা, বাংলা বা ইংরেজি। সীমার বাইরে বা ভুল হলে null।
int? wholeNumber(String s, int from, int to) {
  final n = int.tryParse(ascii(s.trim()));
  return n == null || n < from || n > to ? null : n;
}

/// সংখ্যা লেখার ঘর
InputDecoration boxDecoration(String label, {String? prefix, String? suffix, String? error}) => InputDecoration(
  labelText: label,
  prefixText: prefix,
  suffixText: suffix,
  errorText: error,
  filled: true,
  fillColor: kGround,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
);

TextStyle get cardTitle => TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk);

/// একজন চালকের পাওনা। ঋণাত্মক = প্রোমোর ছাড়ের জন্য চালকই পাবেন।
class DriverDue {
  const DriverDue(this.uid, this.name, this.phone, this.due);
  final String uid, name, phone;
  final int due;
}

/// একটা জমা
class Payment {
  const Payment(this.id, this.driverId, this.name, this.amount, this.at, {this.undone = false});
  final String id, driverId, name;
  final int amount;
  final DateTime? at;
  final bool undone;
}

class MoneyPage extends StatefulWidget {
  const MoneyPage({super.key});

  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
  final _db = FirebaseFirestore.instance;
  final _subs = <StreamSubscription<Object?>>[];
  final _names = <String, Data>{};
  Map<String, int>? _dues;
  List<Payment>? _payments;
  int? _commission, _percent, _limit;
  bool failed = false;
  late final DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _listen(_db.doc('settings/money').snapshots(), (d) {
      _percent = d.data()?['percent'] as int? ?? startPercent;
      _limit = d.data()?['limit'] as int? ?? startLimit;
    });
    _listen(_db.collection('dues').limit(1000).snapshots(), (q) {
      _dues = {for (final d in q.docs) d.id: (d.data()['due'] as num).toInt()};
    });
    _listen(_db.collection('drivers').limit(1000).snapshots(), (q) {
      for (final d in q.docs) {
        _names[d.id] = d.data();
      }
    });
    _listen(
      _db.collection('payments').where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(_month)).limit(2000).snapshots(),
      (q) => _payments = [
        for (final d in q.docs)
          Payment(
            d.id,
            '${d.data()['driverId']}',
            '${d.data()['driverName'] ?? ''}',
            (d.data()['amount'] as num).toInt(),
            timeOf(d.data()['at']),
            undone: d.data()['undone'] == true,
          ),
      ]..sort((a, b) => (b.at ?? DateTime.now()).compareTo(a.at ?? DateTime.now())),
    );
    _loadCommission();
  }

  void _listen<T>(Stream<T> s, void Function(T) take) => _subs.add(
    s.listen((v) => setState(() => take(v)), onError: (Object _) => setState(() => failed = true)),
  );

  Future<void> _loadCommission() async {
    try {
      final key = '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
      final q = await _db.collection('rides').where('endMonth', isEqualTo: key).limit(5000).get();
      final sum = q.docs.fold<int>(0, (a, d) => a + ((d.data()['commission'] as num?) ?? 0).toInt());
      if (mounted) setState(() => _commission = sum);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  /// জমা (বা ভুল জমা ফেরত) আর পাওনা একসাথে বদলায়, একটা হয়ে অন্যটা আটকে থাকে না
  Future<void> _move(String uid, int change, void Function(Transaction) write) => _db.runTransaction((tx) async {
    final ref = _db.doc('dues/$uid');
    final old = (await tx.get(ref)).data();
    write(tx);
    tx.set(ref, {
      'due': ((old?['due'] as num?) ?? 0).toInt() + change,
      'rideId': '${old?['rideId'] ?? ''}',
      'at': FieldValue.serverTimestamp(),
    });
  }, timeout: const Duration(seconds: 20));

  Future<void> _take(DriverDue d, int amount) => _move(
    d.uid,
    -amount,
    (tx) => tx.set(_db.collection('payments').doc(), {
      'driverId': d.uid,
      'driverName': d.name,
      'amount': amount,
      'method': 'cash',
      'at': FieldValue.serverTimestamp(),
    }),
  );

  Future<void> _undo(Payment p) =>
      _move(p.driverId, p.amount, (tx) => tx.update(_db.doc('payments/${p.id}'), {'undone': true}));

  @override
  Widget build(BuildContext context) {
    if (failed) return Panel(child: Text(t('হিসাব আনা যায়নি, পাতাটা আবার খুলুন', 'Could not load the accounts, open the page again'), style: TextStyle(color: kRed)));
    final dues = _dues, payments = _payments, percent = _percent, limit = _limit;
    if (dues == null || payments == null || percent == null || limit == null) {
      return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
    }
    return MoneyView(
      commission: _commission,
      percent: percent,
      limit: limit,
      dues: [
        for (final e in dues.entries)
          DriverDue(e.key, t('${_names[e.key]?['name'] ?? 'চালক'}', '${_names[e.key]?['name'] ?? 'Driver'}'), '${_names[e.key]?['phone'] ?? ''}', e.value),
      ],
      payments: payments,
      saveRules: (p, l) => _db
          .doc('settings/money')
          .set({'percent': p, 'limit': l})
          .timeout(const Duration(seconds: 20)),
      take: _take,
      undo: _undo,
    );
  }
}

class MoneyView extends StatelessWidget {
  const MoneyView({
    super.key,
    required this.commission,
    required this.percent,
    required this.limit,
    required this.dues,
    required this.payments,
    required this.saveRules,
    required this.take,
    required this.undo,
  });

  /// এই মাসের কমিশন, null = এখনো আসেনি
  final int? commission;
  final int percent, limit;
  final List<DriverDue> dues;
  final List<Payment> payments;
  final Future<void> Function(int percent, int limit) saveRules;
  final Future<void> Function(DriverDue, int amount) take;
  final Future<void> Function(Payment) undo;

  Future<void> _run(BuildContext context, String done, Future<void> Function() work) async {
    final messenger = ScaffoldMessenger.of(context);
    String text;
    try {
      await work();
      text = done;
    } catch (_) {
      text = t('হয়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন', 'That did not work. Check the internet and try again.');
    }
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _takeFrom(BuildContext context, DriverDue d) async {
    final amount = await showDialog<int>(context: context, builder: (_) => AmountDialog(d));
    if (amount == null || !context.mounted) return;
    await _run(context, t('${d.name}-এর ${taka(amount)} জমা হয়েছে ✓', '${taka(amount)} received from ${d.name} ✓'), () => take(d, amount));
  }

  Future<void> _undoIt(BuildContext context, Payment p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('এই জমা বাতিল করবেন?', 'Cancel this payment?')),
        content: Text(t('${p.name}-এর পাওনায় ${taka(p.amount)} আবার যোগ হবে। শুধু ভুল করে জমা লিখলে এটা করুন।', '${taka(p.amount)} will be added back to what ${p.name} owes. Do this only if the payment was entered by mistake.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('না', 'No'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('হ্যাঁ, বাতিল', 'Yes, cancel')),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    await _run(context, t('জমা বাতিল হয়েছে', 'Payment cancelled'), () => undo(p));
  }

  Widget _due(BuildContext context, DriverDue d) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 6,
      children: [
        SizedBox(
          width: 190,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
              Text(phoneText(d.phone), style: TextStyle(fontSize: 14, color: kMuted)),
              if (d.due >= limit)
                Text(t('আটকে আছে', 'Blocked'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kRed)),
            ],
          ),
        ),
        if (d.due < 0)
          Text(t('চালক পাবেন ${taka(-d.due)}', 'Driver gets ${taka(-d.due)}'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kAccent))
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(taka(d.due), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(width: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kAccent,
                  side: BorderSide(color: kAccent),
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () => _takeFrom(context, d),
                child: Text(t('টাকা জমা নিন', 'Receive payment'), style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final list = [for (final d in dues) if (d.due != 0) d]..sort((a, b) => b.due.compareTo(a.due));
    final got = payments.where((p) => !p.undone).fold(0, (a, p) => a + p.amount);
    final owed = dues.where((d) => d.due > 0).fold(0, (a, d) => a + d.due);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            NumberCard(t('এই মাসে কমিশন', 'Commission this month'), commission == null ? '—' : taka(commission!)),
            NumberCard(t('এই মাসে জমা', 'Received this month'), taka(got)),
            NumberCard(t('চালকদের কাছে পাওনা', 'Drivers owe'), taka(owed)),
          ],
        ),
        const SizedBox(height: 12),
        CommissionRulesCard(percent: percent, limit: limit, save: saveRules),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('চালকের পাওনা', 'What drivers owe'), style: cardTitle),
              const SizedBox(height: 4),
              if (list.isEmpty) Text(t('এখন কারো কাছে পাওনা নেই', 'Nobody owes anything now'), style: TextStyle(fontSize: 16, color: kMuted)),
              for (final d in list) _due(context, d),
            ],
          ),
        ),
        if (payments.isNotEmpty) ...[
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('এই মাসের জমা', 'Payments this month'), style: cardTitle),
                const SizedBox(height: 4),
                for (final p in payments.take(50))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${p.name} · ${taka(p.amount)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.undone ? kMuted : kInk,
                        decoration: p.undone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(dayClock(p.at), style: TextStyle(fontSize: 14, color: kMuted)),
                    trailing: p.undone
                        ? Text(t('বাতিল', 'Cancelled'), style: TextStyle(color: kMuted))
                        : TextButton(
                            style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 44)),
                            onPressed: () => _undoIt(context, p),
                            child: Text(t('ভুল হয়েছে', 'By mistake')),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// কমিশনের হার আর পাওনার সীমা
class CommissionRulesCard extends StatefulWidget {
  const CommissionRulesCard({super.key, required this.percent, required this.limit, required this.save});
  final int percent, limit;
  final Future<void> Function(int percent, int limit) save;

  @override
  State<CommissionRulesCard> createState() => _CommissionRulesCardState();
}

class _CommissionRulesCardState extends State<CommissionRulesCard> {
  late final _percent = TextEditingController(text: '${widget.percent}');
  late final _limit = TextEditingController(text: '${widget.limit}');
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _percent.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p = wholeNumber(_percent.text, 0, 50), l = wholeNumber(_limit.text, 1, 100000);
    if (p == null || l == null) {
      setState(() => note = t('হার ০ থেকে ৫০, আর সীমা ১ থেকে ১,০০,০০০-এর মধ্যে পূর্ণ সংখ্যা দিন', 'Enter whole numbers: rate 0 to 50, limit 1 to 1,00,000'));
      return;
    }
    setState(() => busy = true);
    String result;
    try {
      await widget.save(p, l);
      result = t('রাখা হয়েছে ✓ এরপর শেষ হওয়া রাইডে নতুন হার বসবে', 'Saved ✓ The new rate applies to rides completed from now on');
    } catch (_) {
      result = t('রাখা যায়নি, আবার চেষ্টা করুন', 'Could not save, try again');
    }
    if (mounted) {
      setState(() {
        busy = false;
        note = result;
      });
    }
  }

  Widget _field(TextEditingController c, String label, {String? prefix, String? suffix}) => SizedBox(
    width: 170,
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() => note = null),
      decoration: boxDecoration(label, prefix: prefix, suffix: suffix),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = wholeNumber(_percent.text, 0, 50);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('কমিশনের নিয়ম', 'Commission rules'), style: cardTitle),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _field(_percent, t('কমিশনের হার', 'Commission rate'), suffix: '%'),
              _field(_limit, t('পাওনার সীমা', 'Due limit'), prefix: '৳ '),
            ],
          ),
          const SizedBox(height: 12),
          if (p != null)
            Text(
              t('উদাহরণ: ${taka(100)} ভাড়ায় কমিশন ${taka(p)}। পাওনা সীমায় পৌঁছালে চালক নতুন রাইড পাবেন না।', 'Example: on a ${taka(100)} fare the commission is ${taka(p)}. A driver who reaches the due limit gets no new rides.'),
              style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
            ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
            onPressed: busy ? null : _save,
            child: Text(t('রাখুন', 'Save'), style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// কত টাকা জমা নিলেন
class AmountDialog extends StatefulWidget {
  const AmountDialog(this.d, {super.key});
  final DriverDue d;

  @override
  State<AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<AmountDialog> {
  late final _text = TextEditingController(text: '${widget.d.due}');
  String? error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return AlertDialog(
      title: Text(t('টাকা জমা নিন', 'Receive payment')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('${d.name} · পাওনা ${taka(d.due)}', '${d.name} · owes ${taka(d.due)}'), style: TextStyle(fontSize: 16, color: kInk)),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [LengthLimitingTextInputFormatter(6)],
            decoration: boxDecoration(t('কত টাকা হাতে পেলেন', 'How much did you receive'), prefix: '৳ ', error: error),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t('না', 'No'))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kGreen),
          onPressed: () {
            final n = wholeNumber(_text.text, 1, d.due);
            if (n == null) return setState(() => error = t('১ থেকে ${bn(d.due)}-এর মধ্যে লিখুন', 'Enter 1 to ${bn(d.due)}'));
            Navigator.pop(context, n);
          },
          child: Text(t('জমা নিলাম', 'Received')),
        ),
      ],
    );
  }
}
