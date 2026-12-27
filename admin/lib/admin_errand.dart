import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_money.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// লিস্ট দিয়ে বাজার (settings/errand) আর চালকের তোলা জিনিসের ছবি।
// শুরুর মান shared/lib/src/errand.dart আর firestore.rules-এও একই।

class ErrandRateCard extends StatefulWidget {
  const ErrandRateCard({super.key});

  @override
  State<ErrandRateCard> createState() => _ErrandRateCardState();
}

class _ErrandRateCardState extends State<ErrandRateCard> {
  final _doc = FirebaseFirestore.instance.doc('settings/errand');
  late Future<DocumentSnapshot<Data>> _saved = _load();

  Future<DocumentSnapshot<Data>> _load() => _doc.get(const GetOptions(source: Source.server));

  @override
  Widget build(BuildContext context) => FutureBuilder<DocumentSnapshot<Data>>(
    future: _saved,
    builder: (context, snap) {
      if (snap.hasError) {
        return Panel(
          child: Row(children: [
            Expanded(child: Text(t('বাজারের সেটিং পড়া যায়নি', 'Could not load the bazar settings'), style: TextStyle(color: kRed))),
            TextButton(onPressed: () => setState(() => _saved = _load()), child: Text(t('আবার চেষ্টা করুন', 'Try again'))),
          ]),
        );
      }
      if (!snap.hasData) return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
      return ErrandRulesForm(snap.data!.data(), onSave: _doc.set);
    },
  );
}

class ErrandRulesForm extends StatefulWidget {
  const ErrandRulesForm(this.saved, {super.key, required this.onSave});

  /// null = এখনো কিছু বসানো হয়নি, শুরুর মান চলছে
  final Data? saved;
  final Future<void> Function(Data) onSave;

  @override
  State<ErrandRulesForm> createState() => _ErrandRulesFormState();
}

class _ErrandRulesFormState extends State<ErrandRulesForm> {
  late bool on = widget.saved?['on'] as bool? ?? true;
  late final _limit = TextEditingController(text: '${widget.saved?['limit'] ?? 1000}');
  late final _fee = TextEditingController(text: '${widget.saved?['fee'] ?? 30}');
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _limit.dispose();
    _fee.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = wholeNumber(_limit.text, 1, 100000), p = wholeNumber(_fee.text, 0, 1000);
    if (l == null || p == null) {
      setState(() => note = t('সীমা ১ থেকে ১,০০,০০০, আর চার্জ ০ থেকে ১,০০০-এর মধ্যে পূর্ণ সংখ্যা দিন', 'Enter whole numbers: limit 1 to 1,00,000, charge 0 to 1,000'));
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await widget.onSave({'on': on, 'limit': l, 'fee': p});
      note = on ? t('রাখা হয়েছে ✓ লিস্ট দিয়ে বাজার চালু আছে', 'Saved ✓ Bazar by list is on') : t('রাখা হয়েছে ✓ লিস্ট দিয়ে বাজার এখন বন্ধ', 'Saved ✓ Bazar by list is off now');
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
            Expanded(child: Text(t('লিস্ট দিয়ে বাজার', 'Bazar by list'), style: cardTitle)),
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
          t('চার্জ = বাইকের ভাড়া + বাজার করার চার্জ। জিনিসের টাকা চালক আগে নিজের পকেট থেকে দেন, তাই এক লিস্টে একটা সীমা থাকে। আপনার কমিশন বসে শুধু চার্জের ওপর, জিনিসের দামে না।', 'Charge = bike fare + shopping charge. The driver first pays for the goods from their own pocket, so each list has a limit. Your commission is taken only on the charge, not on the goods.'),
          style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _field(_limit, t('এক লিস্টে সর্বোচ্চ দাম', 'Highest price per list'), prefix: '৳ '),
          _field(_fee, t('বাজার করার চার্জ', 'Shopping charge'), prefix: '৳ '),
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

/// কেনা জিনিসের ছবি। চাপলে তবেই আনে, তালিকা খুললেই যেন ডাটা খরচ না হয়।
class BillPhoto extends StatefulWidget {
  const BillPhoto(this.load, {super.key, this.label});
  final Future<Uint8List?> Function() load;

  /// না দিলে "জিনিসের ছবি দেখুন"
  final String? label;

  @override
  State<BillPhoto> createState() => _BillPhotoState();
}

class _BillPhotoState extends State<BillPhoto> {
  Future<Uint8List?>? photo;

  @override
  Widget build(BuildContext context) => photo == null
      ? TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => setState(() {
            photo = widget.load();
          }),
          icon: const Icon(Icons.photo_outlined),
          label: Text(widget.label ?? t('জিনিসের ছবি দেখুন', 'See the photo of the goods')),
        )
      : FutureBuilder<Uint8List?>(
          future: photo,
          builder: (context, s) => s.connectionState != ConnectionState.done
              ? Padding(padding: const EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: kAccent)))
              : s.data == null
              ? Text(t('ছবি আনা যায়নি', 'Could not load the photo'), style: TextStyle(color: kRed))
              : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(s.data!)),
        );
}

/// চালকের জমা দেওয়া ছবি, না থাকলে null
Future<Uint8List?> loadBillPhoto(DocumentReference<Data> ride) async =>
    ((await ride.collection('bill').doc('photo').get()).data()?['data'] as Blob?)?.bytes;
