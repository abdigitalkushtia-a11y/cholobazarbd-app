import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'colors.dart';
import 'ride_data.dart';

// পার্সেল সেবা চালু/বন্ধ আর ওজনের বাড়তি টাকা (settings/parcel)।
// চার্জ = বাইকের ভাড়া + বাড়তি। শুরুর মান shared/lib/src/parcel.dart আর firestore.rules-এও একই।

class ParcelRateCard extends StatefulWidget {
  const ParcelRateCard({super.key});

  @override
  State<ParcelRateCard> createState() => _ParcelRateCardState();
}

class _ParcelRateCardState extends State<ParcelRateCard> {
  final _doc = FirebaseFirestore.instance.doc('settings/parcel');
  late Future<DocumentSnapshot<Data>> _saved = _load();

  Future<DocumentSnapshot<Data>> _load() => _doc.get(const GetOptions(source: Source.server));

  @override
  Widget build(BuildContext context) => FutureBuilder<DocumentSnapshot<Data>>(
    future: _saved,
    builder: (context, snap) {
      if (snap.hasError) {
        return Panel(
          child: Row(children: [
            const Expanded(child: Text('পার্সেলের সেটিং পড়া যায়নি', style: TextStyle(color: kRed))),
            TextButton(onPressed: () => setState(() => _saved = _load()), child: const Text('আবার চেষ্টা করুন')),
          ]),
        );
      }
      if (!snap.hasData) return const Panel(child: Center(child: CircularProgressIndicator(color: kGreen)));
      return ParcelRulesForm(snap.data!.data(), onSave: _doc.set);
    },
  );
}

class ParcelRulesForm extends StatefulWidget {
  const ParcelRulesForm(this.saved, {super.key, required this.onSave});

  /// null = এখনো কিছু বসানো হয়নি, শুরুর মান চলছে
  final Data? saved;
  final Future<void> Function(Data) onSave;

  @override
  State<ParcelRulesForm> createState() => _ParcelRulesFormState();
}

class _ParcelRulesFormState extends State<ParcelRulesForm> {
  late bool on = widget.saved?['on'] as bool? ?? true;
  late final _five = TextEditingController(text: '${widget.saved?['extra5'] ?? 20}');
  late final _ten = TextEditingController(text: '${widget.saved?['extra10'] ?? 50}');
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _five.dispose();
    _ten.dispose();
    super.dispose();
  }

  static int? _taka(String s) {
    final n = int.tryParse(ascii(s.trim()));
    return n == null || n < 0 || n > 1000 ? null : n;
  }

  Future<void> _save() async {
    final a = _taka(_five.text), b = _taka(_ten.text);
    if (a == null || b == null) {
      setState(() => note = 'দুই ঘরেই ০ থেকে ১০০০-এর মধ্যে পূর্ণ সংখ্যা দিন');
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      await widget.onSave({'on': on, 'extra5': a, 'extra10': b});
      note = on ? 'রাখা হয়েছে ✓ পার্সেল চালু আছে' : 'রাখা হয়েছে ✓ পার্সেল এখন বন্ধ';
    } catch (_) {
      note = 'রাখা যায়নি। ইন্টারনেট দেখে আবার চাপুন।';
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _field(TextEditingController c, String label) => SizedBox(
    width: 220,
    child: TextField(
      controller: c,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() => note = null),
      decoration: InputDecoration(
        labelText: label,
        prefixText: '৳ ',
        filled: true,
        fillColor: kGround,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('পার্সেল', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
            ),
            Text(on ? 'চালু' : 'বন্ধ', style: TextStyle(fontWeight: FontWeight.w700, color: on ? kGreen : kRed)),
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
        const Text('চার্জ = বাইকের ভাড়া + ওজনের বাড়তি টাকা। ১ কেজি পর্যন্ত বাড়তি নেই।',
            style: TextStyle(fontSize: 14, color: kMuted)),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _field(_five, '৫ কেজি পর্যন্ত বাড়তি'),
          _field(_ten, '১০ কেজি পর্যন্ত বাড়তি'),
        ]),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
          onPressed: busy ? null : _save,
          child: const Text('রাখুন', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        if (note != null) ...[
          const SizedBox(height: 10),
          Text(note!, style: const TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
        ],
      ],
    ),
  );
}
