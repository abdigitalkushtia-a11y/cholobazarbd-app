import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_drivers.dart' show vehicleIcon;
import 'admin_money.dart';
import 'admin_rides.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// অটো আর কারের ভাড়া, আর চালু-বন্ধ। settings/auto আর settings/car; না থাকলে বন্ধ (firestore.rules-এও তাই)।

/// প্যানেলে প্রথমবার যে রেট লেখা থাকে: বেস, প্রতি কিমি, প্রতি মিনিট
const startRates = {
  'auto': (30, 14, 1.5),
  'car': (80, 28, 3),
};

class VehicleRateCard extends StatefulWidget {
  const VehicleRateCard(this.vehicle, {super.key});
  final String vehicle;

  @override
  State<VehicleRateCard> createState() => _VehicleRateCardState();
}

class _VehicleRateCardState extends State<VehicleRateCard> {
  late final _doc = FirebaseFirestore.instance.doc('settings/${widget.vehicle}');
  late Future<DocumentSnapshot<Data>> _saved = _load();

  Future<DocumentSnapshot<Data>> _load() => _doc.get(const GetOptions(source: Source.server));

  @override
  Widget build(BuildContext context) => FutureBuilder<DocumentSnapshot<Data>>(
    future: _saved,
    builder: (context, snap) {
      if (snap.hasError) {
        return Panel(
          child: Row(children: [
            Expanded(child: Text(t('রেট পড়া যায়নি', 'Could not load the rates'), style: TextStyle(color: kRed))),
            TextButton(onPressed: () => setState(() => _saved = _load()), child: Text(t('আবার চেষ্টা করুন', 'Try again'))),
          ]),
        );
      }
      if (!snap.hasData) return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
      return VehicleRateForm(widget.vehicle, snap.data!.data(), onSave: _doc.set);
    },
  );
}

class VehicleRateForm extends StatefulWidget {
  const VehicleRateForm(this.vehicle, this.saved, {super.key, required this.onSave});
  final String vehicle;

  /// null = এখনো কিছু বসানো হয়নি, গাড়িটা বন্ধ
  final Data? saved;
  final Future<void> Function(Data) onSave;

  @override
  State<VehicleRateForm> createState() => _VehicleRateFormState();
}

class _VehicleRateFormState extends State<VehicleRateForm> {
  late final _start = startRates[widget.vehicle]!;
  late bool on = widget.saved?['on'] == true;
  late final _base = TextEditingController(text: '${widget.saved?['base'] ?? _start.$1}');
  late final _km = TextEditingController(text: '${widget.saved?['perKm'] ?? _start.$2}');
  late final _min = TextEditingController(text: '${widget.saved?['perMin'] ?? _start.$3}');
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _base.dispose();
    _km.dispose();
    _min.dispose();
    super.dispose();
  }

  // বাংলা সংখ্যাও চলে
  (double, double, double)? get _rates {
    final b = parseRate(ascii(_base.text)), k = parseRate(ascii(_km.text)), m = parseRate(ascii(_min.text));
    return b == null || k == null || m == null ? null : (b, k, m);
  }

  Future<void> _save() async {
    final r = _rates;
    if (r == null) {
      setState(() => note = t('তিনটা ঘরেই ০ থেকে ১০০০-এর মধ্যে সংখ্যা দিন', 'Enter numbers from 0 to 1000 in all three boxes'));
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    final name = vehicleName(widget.vehicle);
    try {
      await widget.onSave({'on': on, 'base': r.$1, 'perKm': r.$2, 'perMin': r.$3});
      note = on ? t('রাখা হয়েছে ✓ $name চালু আছে', 'Saved ✓ $name is on') : t('রাখা হয়েছে ✓ $name এখন বন্ধ', 'Saved ✓ $name is off now');
    } catch (_) {
      note = t('রাখা যায়নি। ইন্টারনেট দেখে আবার চাপুন।', 'Could not save. Check the internet and press again.');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _field(TextEditingController c, String label) => SizedBox(
    width: 170,
    child: TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() => note = null),
      decoration: boxDecoration(label, prefix: '৳ '),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = _rates;
    final auto = widget.vehicle == 'auto';
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(vehicleIcon(widget.vehicle), color: kAccent),
              const SizedBox(width: 8),
              Expanded(child: Text(auto ? t('অটোর ভাড়া', 'Auto fare') : t('কারের ভাড়া', 'Car fare'), style: cardTitle)),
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
            auto
                ? t('পুরো অটোর ভাড়া, একজন করে নয়। অন্তত একজন অটোচালক অনুমোদনের পর চালু করুন। আসল যাত্রীর জন্য চালুর আগে পৌরসভা আর BRTA-তে অনুমতির নিয়ম জেনে নিন।',
                    'The fare is for the whole auto, not per seat. Turn it on after approving at least one auto driver. Ask the municipality and BRTA about permission before opening it to real riders.')
                : t('অন্তত একজন কারচালক অনুমোদনের পর চালু করুন। আসল যাত্রীর জন্য চালুর আগে BRTA-তে অনুমতির নিয়ম জেনে নিন।',
                    'Turn it on after approving at least one car driver. Ask BRTA about permission before opening it to real riders.'),
            style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 12, children: [
            _field(_base, t('বেস ভাড়া', 'Base fare')),
            _field(_km, t('প্রতি কিলোমিটার', 'Per kilometre')),
            _field(_min, t('প্রতি মিনিট', 'Per minute')),
          ]),
          const SizedBox(height: 14),
          if (r != null)
            Text(t('উদাহরণ: ৫ কিমি, ১৫ মিনিটের রাইডে ভাড়া ${taka(sampleFare(r.$1, r.$2, r.$3, 5, 15))}', 'Example: a 5 km, 15 minute ride costs ${taka(sampleFare(r.$1, r.$2, r.$3, 5, 15))}'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kAccent)),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
            onPressed: busy ? null : _save,
            child: Text(t('রাখুন', 'Save'), style: const TextStyle(fontWeight: FontWeight.w700)),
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
