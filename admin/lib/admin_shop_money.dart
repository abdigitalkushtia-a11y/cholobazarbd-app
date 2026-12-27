import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_dashboard.dart';
import 'admin_data.dart';
import 'admin_money.dart';
import 'colors.dart';
import 'ride_data.dart';

// দোকান থেকে অর্ডারের নিয়ম (settings/shop) আর একটা দোকানের বিক্রি ও কমিশনের হিসাব।
// শুরুর মান shared/lib/src/orders.dart আর firestore.rules-এও একই।

class ShopRateCard extends StatefulWidget {
  const ShopRateCard({super.key});

  @override
  State<ShopRateCard> createState() => _ShopRateCardState();
}

class _ShopRateCardState extends State<ShopRateCard> {
  final _doc = FirebaseFirestore.instance.doc('settings/shop');
  late Future<DocumentSnapshot<Data>> _saved = _load();

  Future<DocumentSnapshot<Data>> _load() => _doc.get(const GetOptions(source: Source.server));

  @override
  Widget build(BuildContext context) => FutureBuilder<DocumentSnapshot<Data>>(
    future: _saved,
    builder: (context, snap) {
      if (snap.hasError) {
        return Panel(
          child: Row(children: [
            Expanded(child: Text('দোকানের সেটিং পড়া যায়নি', style: TextStyle(color: kRed))),
            TextButton(onPressed: () => setState(() => _saved = _load()), child: const Text('আবার চেষ্টা করুন')),
          ]),
        );
      }
      if (!snap.hasData) return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
      return ShopRulesForm(snap.data!.data(), onSave: _doc.set);
    },
  );
}

class ShopRulesForm extends StatefulWidget {
  const ShopRulesForm(this.saved, {super.key, required this.onSave});

  /// null = এখনো কিছু বসানো হয়নি, শুরুর মান চলছে
  final Data? saved;
  final Future<void> Function(Data) onSave;

  @override
  State<ShopRulesForm> createState() => _ShopRulesFormState();
}

class _ShopRulesFormState extends State<ShopRulesForm> {
  late bool on = widget.saved?['on'] as bool? ?? true;
  late final _limit = TextEditingController(text: '${widget.saved?['limit'] ?? 1000}');
  late final _percent = TextEditingController(text: '${widget.saved?['percent'] ?? 0}');
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _limit.dispose();
    _percent.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = wholeNumber(_limit.text, 1, 100000), p = wholeNumber(_percent.text, 0, 50);
    if (l == null || p == null) {
      setState(() => note = 'সীমা ১ থেকে ১,০০,০০০, আর কমিশন ০ থেকে ৫০-এর মধ্যে পূর্ণ সংখ্যা দিন');
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await widget.onSave({'on': on, 'limit': l, 'percent': p});
      note = on ? 'রাখা হয়েছে ✓ দোকানের অর্ডার চালু আছে' : 'রাখা হয়েছে ✓ দোকানের অর্ডার এখন বন্ধ';
    } catch (_) {
      note = 'রাখা যায়নি। ইন্টারনেট দেখে আবার চাপুন।';
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _field(TextEditingController c, String label, {String? prefix, String? suffix}) => SizedBox(
    width: 220,
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() => note = null),
      decoration: boxDecoration(label, prefix: prefix, suffix: suffix),
    ),
  );

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('দোকান থেকে অর্ডার', style: cardTitle)),
            Text(on ? 'চালু' : 'বন্ধ', style: TextStyle(fontWeight: FontWeight.w700, color: on ? kAccent : kRed)),
            const SizedBox(width: 8),
            Switch(
              value: on,
              activeTrackColor: kGreen,
              onChanged: (v) => setState(() {
                on = v;
                note = 'বদলটা চালু করতে "রাখুন" চাপুন';
              }),
            ),
          ],
        ),
        Text(
          'ডেলিভারি চার্জ = বাইকের ভাড়া। জিনিসের দাম চালক আগে নিজের পকেট থেকে দোকানে দেন, তাই এক অর্ডারে একটা সীমা থাকে। '
          'দোকানের কমিশন বসে জিনিসের দামের ওপর, দোকান অর্ডার নেওয়ার সময়।',
          style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _field(_limit, 'এক অর্ডারে সর্বোচ্চ দাম', prefix: '৳ '),
          _field(_percent, 'দোকানের কমিশন', suffix: '%'),
        ]),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
          onPressed: busy ? null : _save,
          child: const Text('রাখুন', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        if (note != null) ...[
          const SizedBox(height: 10),
          Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
        ],
      ],
    ),
  );
}

/// একটা দোকানের এ পর্যন্ত বিক্রি, কমিশন আর জমা
class ShopMoney extends StatelessWidget {
  const ShopMoney(this.shopId, this.name, {super.key});
  final String shopId, name;

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    Widget failed(Object? e) => Panel(child: Text('হিসাব পড়া যায়নি: $e', style: TextStyle(color: kRed)));
    return StreamBuilder<QuerySnapshot<Data>>(
      stream: db.collection('rides').where('shopId', isEqualTo: shopId).limit(5000).snapshots(),
      builder: (context, rides) => StreamBuilder<QuerySnapshot<Data>>(
        stream: db.collection('shopPayments').where('shopId', isEqualTo: shopId).limit(1000).snapshots(),
        builder: (context, paid) {
          if (rides.hasError || paid.hasError) return failed(rides.error ?? paid.error);
          if (!rides.hasData || !paid.hasData) {
            return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
          }
          return ShopMoneyView(
            name: name,
            sums: shopSums(rides.data!.docs.map((d) => d.data())),
            payments: [
              for (final d in paid.data!.docs)
                Payment(
                  d.id,
                  shopId,
                  name,
                  (d.data()['amount'] as num).toInt(),
                  timeOf(d.data()['at']),
                  undone: d.data()['undone'] == true,
                ),
            ]..sort((a, b) => (b.at ?? DateTime.now()).compareTo(a.at ?? DateTime.now())),
            take: (n) => db.collection('shopPayments').doc().set({
              'shopId': shopId,
              'shopName': name,
              'amount': n,
              'method': 'cash',
              'at': FieldValue.serverTimestamp(),
            }).timeout(const Duration(seconds: 20)),
            undo: (p) => db.doc('shopPayments/${p.id}').update({'undone': true}).timeout(const Duration(seconds: 20)),
          );
        },
      ),
    );
  }
}

class ShopMoneyView extends StatelessWidget {
  const ShopMoneyView({
    super.key,
    required this.name,
    required this.sums,
    required this.payments,
    required this.take,
    required this.undo,
  });
  final String name;
  final ({int done, int goods, int cut}) sums;
  final List<Payment> payments;
  final Future<void> Function(int amount) take;
  final Future<void> Function(Payment) undo;

  Future<void> _run(BuildContext context, String done, Future<void> Function() work) async {
    final messenger = ScaffoldMessenger.of(context);
    String text;
    try {
      await work();
      text = done;
    } catch (_) {
      text = 'হয়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন';
    }
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final owed = sums.cut - payments.where((p) => !p.undone).fold<int>(0, (a, p) => a + p.amount);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('দোকানের হিসাব', style: cardTitle),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              NumberCard('শেষ হওয়া অর্ডার', '${bn(sums.done)}টা'),
              NumberCard('মোট বিক্রি', taka(sums.goods)),
              NumberCard('কমিশন পাওনা', taka(owed)),
            ],
          ),
          if (owed > 0) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: kAccent,
                side: BorderSide(color: kAccent),
                minimumSize: const Size(0, 48),
              ),
              onPressed: () async {
                final n = await showDialog<int>(
                  context: context,
                  builder: (_) => AmountDialog(DriverDue('', name, '', owed)),
                );
                if (n != null && context.mounted) await _run(context, '${taka(n)} জমা হয়েছে ✓', () => take(n));
              },
              child: const Text('টাকা জমা নিন', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
          for (final p in payments.take(30))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'জমা ${taka(p.amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: p.undone ? kMuted : kInk,
                  decoration: p.undone ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text(dayClock(p.at), style: TextStyle(fontSize: 14, color: kMuted)),
              trailing: p.undone
                  ? Text('বাতিল', style: TextStyle(color: kMuted))
                  : TextButton(
                      style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 44)),
                      onPressed: () async {
                        final yes = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('এই জমা বাতিল করবেন?'),
                            content: Text('$name-এর পাওনায় ${taka(p.amount)} আবার যোগ হবে।'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: kDanger),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('হ্যাঁ, বাতিল'),
                              ),
                            ],
                          ),
                        );
                        if (yes == true && context.mounted) await _run(context, 'জমা বাতিল হয়েছে', () => undo(p));
                      },
                      child: const Text('ভুল হয়েছে'),
                    ),
            ),
        ],
      ),
    );
  }
}
