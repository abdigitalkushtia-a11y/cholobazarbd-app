import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_dashboard.dart';
import 'admin_data.dart';
import 'admin_money.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// দোকান থেকে অর্ডার (settings/shop) আর ওষুধের (settings/medicine) নিয়ম, আর একটা দোকানের বিক্রি ও কমিশনের হিসাব।
// শুরুর মান shared/lib/src/orders.dart আর firestore.rules-এও একই।

class ShopRateCard extends StatefulWidget {
  const ShopRateCard({super.key, this.med = false});

  /// true = ওষুধের নিয়ম
  final bool med;

  @override
  State<ShopRateCard> createState() => _ShopRateCardState();
}

class _ShopRateCardState extends State<ShopRateCard> {
  late final _doc = FirebaseFirestore.instance.doc(widget.med ? 'settings/medicine' : 'settings/shop');
  late Future<DocumentSnapshot<Data>> _saved = _load();

  Future<DocumentSnapshot<Data>> _load() => _doc.get(const GetOptions(source: Source.server));

  @override
  Widget build(BuildContext context) => FutureBuilder<DocumentSnapshot<Data>>(
    future: _saved,
    builder: (context, snap) {
      if (snap.hasError) {
        return Panel(
          child: Row(children: [
            Expanded(child: Text(widget.med ? t('ওষুধের সেটিং পড়া যায়নি', 'Could not load the medicine settings') : t('দোকানের সেটিং পড়া যায়নি', 'Could not load the shop settings'), style: TextStyle(color: kRed))),
            TextButton(onPressed: () => setState(() => _saved = _load()), child: Text(t('আবার চেষ্টা করুন', 'Try again'))),
          ]),
        );
      }
      if (!snap.hasData) return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
      return ShopRulesForm(snap.data!.data(), med: widget.med, onSave: _doc.set);
    },
  );
}

class ShopRulesForm extends StatefulWidget {
  const ShopRulesForm(this.saved, {super.key, this.med = false, required this.onSave});
  final bool med;

  /// null = এখনো কিছু বসানো হয়নি, শুরুর মান চলছে
  final Data? saved;
  final Future<void> Function(Data) onSave;

  @override
  State<ShopRulesForm> createState() => _ShopRulesFormState();
}

class _ShopRulesFormState extends State<ShopRulesForm> {
  // ওষুধ শুরুতে বন্ধ, অ্যাডমিন নিজে চালু করবেন
  late bool on = widget.saved?['on'] as bool? ?? !widget.med;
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
      setState(() => note = t('সীমা ১ থেকে ১,০০,০০০, আর কমিশন ০ থেকে ৫০-এর মধ্যে পূর্ণ সংখ্যা দিন', 'Enter whole numbers: limit 1 to 1,00,000, commission 0 to 50'));
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await widget.onSave({'on': on, 'limit': l, 'percent': p});
      note = widget.med
          ? on ? t('রাখা হয়েছে ✓ ওষুধ ডেলিভারি চালু আছে', 'Saved ✓ Medicine delivery is on') : t('রাখা হয়েছে ✓ ওষুধ ডেলিভারি এখন বন্ধ', 'Saved ✓ Medicine delivery is off now')
          : on ? t('রাখা হয়েছে ✓ দোকানের অর্ডার চালু আছে', 'Saved ✓ Shop orders are on') : t('রাখা হয়েছে ✓ দোকানের অর্ডার এখন বন্ধ', 'Saved ✓ Shop orders are off now');
    } catch (_) {
      note = t('রাখা যায়নি। ইন্টারনেট দেখে আবার চাপুন।', 'Could not save. Check the internet and press again.');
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
            Expanded(child: Text(widget.med ? t('ওষুধ ডেলিভারি', 'Medicine delivery') : t('দোকান থেকে অর্ডার', 'Orders from shops'), style: cardTitle)),
            Text(on ? t('চালু', 'On') : t('বন্ধ', 'Off'), style: TextStyle(fontWeight: FontWeight.w700, color: on ? kAccent : kRed)),
            const SizedBox(width: 8),
            Switch(
              value: on,
              activeTrackColor: kGreen,
              onChanged: (v) => setState(() {
                on = v;
                note = t('বদলটা চালু করতে "রাখুন" চাপুন', 'Press "Save" to apply the change');
              }),
            ),
          ],
        ),
        Text(
          widget.med ? t('শুধু অনুমোদিত ফার্মেসি ওষুধ দিতে পারে, দাম বসায় ফার্মেসি। দামটা চালক আগে নিজের পকেট থেকে দেন, তাই এক অর্ডারে একটা সীমা থাকে। '
          'আসল গ্রাহকের জন্য চালুর আগে ওষুধ প্রশাসন অফিসে নিয়ম জেনে নিন।', 'Only approved pharmacies can supply medicine, and they set the price. The driver first pays from their own pocket, so each order has a limit. Check the rules with the drug administration office before opening this to real customers.')
          : t('ডেলিভারি চার্জ = বাইকের ভাড়া। জিনিসের দাম চালক আগে নিজের পকেট থেকে দোকানে দেন, তাই এক অর্ডারে একটা সীমা থাকে। '
          'দোকানের কমিশন বসে জিনিসের দামের ওপর, দোকান অর্ডার নেওয়ার সময়।', 'Delivery charge = bike fare. The driver first pays the shop from their own pocket, so each order has a limit. The shop commission is taken on the price of the goods when the shop accepts the order.'),
          style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _field(_limit, t('এক অর্ডারে সর্বোচ্চ দাম', 'Highest price per order'), prefix: '৳ '),
          _field(_percent, widget.med ? t('ফার্মেসির কমিশন', 'Pharmacy commission') : t('দোকানের কমিশন', 'Shop commission'), suffix: '%'),
        ]),
        const SizedBox(height: 14),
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

/// একটা দোকানের এ পর্যন্ত বিক্রি, কমিশন আর জমা
class ShopMoney extends StatelessWidget {
  const ShopMoney(this.shopId, this.name, {super.key});
  final String shopId, name;

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    Widget failed(Object? e) => Panel(child: Text(t('হিসাব পড়া যায়নি: $e', 'Could not load the accounts: $e'), style: TextStyle(color: kRed)));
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
      text = t('হয়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন', 'That did not work. Check the internet and try again.');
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
          Text(t('দোকানের হিসাব', 'Shop accounts'), style: cardTitle),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              NumberCard(t('শেষ হওয়া অর্ডার', 'Completed orders'), t('${bn(sums.done)}টা', '${bn(sums.done)}')),
              NumberCard(t('মোট বিক্রি', 'Total sales'), taka(sums.goods)),
              NumberCard(t('কমিশন পাওনা', 'Commission owed'), taka(owed)),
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
                if (n != null && context.mounted) await _run(context, t('${taka(n)} জমা হয়েছে ✓', '${taka(n)} received ✓'), () => take(n));
              },
              child: Text(t('টাকা জমা নিন', 'Receive payment'), style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
          for (final p in payments.take(30))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                t('জমা ${taka(p.amount)}', 'Received ${taka(p.amount)}'),
                style: TextStyle(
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
                      onPressed: () async {
                        final yes = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(t('এই জমা বাতিল করবেন?', 'Cancel this payment?')),
                            content: Text(t('$name-এর পাওনায় ${taka(p.amount)} আবার যোগ হবে।', '${taka(p.amount)} will be added back to what $name owes.')),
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
                        if (yes == true && context.mounted) await _run(context, t('জমা বাতিল হয়েছে', 'Payment cancelled'), () => undo(p));
                      },
                      child: Text(t('ভুল হয়েছে', 'By mistake')),
                    ),
            ),
        ],
      ),
    );
  }
}
