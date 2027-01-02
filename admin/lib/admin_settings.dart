import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_money.dart';
import 'admin_vehicles.dart' show startRates;
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// "অ্যাপের সেটিং" পাতা: রাইডের নিয়ম (settings/app), আর সব সেবার চালু-বন্ধ এক জায়গায়।

/// একটা নিয়ম: নাম, শুরুর মান আর সীমা। shared/lib/src/app_rules.dart আর firestore.rules-এও একই শুরুর মান।
typedef AppRule = ({String key, int start, int from, int to});

const appRules = <AppRule>[
  (key: 'radius', start: 5, from: 1, to: 20),
  (key: 'seconds', start: 15, from: 10, to: 60),
  (key: 'noShow', start: 5, from: 1, to: 30),
  (key: 'maxKm', start: 50, from: 5, to: 100),
  (key: 'patience', start: 45, from: 15, to: 180),
];

(String, String, String) _ruleText(String key) => switch (key) {
  'radius' => (t('চালক খোঁজার দূরত্ব', 'Driver search distance'), t('এর বাইরের চালককে জিজ্ঞেস করা হয় না', 'Drivers farther than this are not asked'), t('কিমি', 'km')),
  'seconds' => (t('চালক কত সময় পাবেন', 'Time to accept a request'), t('না নিলে পরের চালকের কাছে যায়', 'After this it goes to the next driver'), t('সেকেন্ড', 'sec')),
  'noShow' => (t('যাত্রী না এলে অপেক্ষা', 'Wait for a missing rider'), t('এরপর চালক বাতিল করতে পারেন', 'After this the driver can cancel'), t('মিনিট', 'min')),
  'maxKm' => (t('সবচেয়ে দূরের রাইড', 'Longest ride'), t('সোজা পথে মাপা', 'Measured in a straight line'), t('কিমি', 'km')),
  _ => (t('দোকানের অর্ডার বাতিলের সময়', 'Shop order cancel time'), t('এতক্ষণেও চালক না পেলে ক্রেতা বাতিল করতে পারেন', 'If no driver is found by then, the customer can cancel'), t('মিনিট', 'min')),
};

/// একটা সেবার সুইচ: কোন ডকুমেন্টের কোন ঘর, আর ডকুমেন্ট না থাকলে শুরুর মান
typedef Service = ({String id, String doc, String field, bool start, Data first});

/// প্রথমবার সুইচ চাপলে বাকি ঘরগুলো শুরুর মানে বসে, নইলে অ্যাপ সেটিংটা পড়তে পারে না
final services = <Service>[
  (id: 'bike', doc: 'app', field: 'bike', start: true, first: const {}),
  for (final v in const ['auto', 'car'])
    (id: v, doc: v, field: 'on', start: false, first: {'base': startRates[v]!.$1, 'perKm': startRates[v]!.$2, 'perMin': startRates[v]!.$3}),
  (id: 'parcel', doc: 'parcel', field: 'on', start: true, first: const {'extra5': 20, 'extra10': 50}),
  (id: 'shop', doc: 'shop', field: 'on', start: true, first: const {'limit': 1000, 'percent': 0}),
  (id: 'errand', doc: 'errand', field: 'on', start: true, first: const {'limit': 1000, 'fee': 30}),
  (id: 'medicine', doc: 'medicine', field: 'on', start: false, first: const {'limit': 1000, 'percent': 0}),
];

(String, IconData) _serviceText(String id) => switch (id) {
  'bike' => (t('বাইক', 'Bike'), Icons.two_wheeler),
  'auto' => (t('অটো', 'Auto'), Icons.electric_rickshaw),
  'car' => (t('কার', 'Car'), Icons.directions_car),
  'parcel' => (t('পার্সেল', 'Parcel'), Icons.inventory_2_outlined),
  'shop' => (t('খাবার ও মুদি দোকান', 'Food and grocery shops'), Icons.storefront_outlined),
  'errand' => (t('লিস্ট দিয়ে বাজার', 'Bazar by list'), Icons.shopping_basket_outlined),
  _ => (t('ওষুধ', 'Medicine'), Icons.medication_outlined),
};

class AppSettingsPage extends StatefulWidget {
  const AppSettingsPage({super.key});

  @override
  State<AppSettingsPage> createState() => _AppSettingsPageState();
}

class _AppSettingsPageState extends State<AppSettingsPage> {
  static DocumentReference<Data> _doc(String id) => FirebaseFirestore.instance.doc('settings/$id');
  late Future<Map<String, Data?>> _saved = _load();

  Future<Map<String, Data?>> _load() async {
    final ids = {for (final s in services) s.doc}.toList();
    final all = await Future.wait([for (final id in ids) _doc(id).get(const GetOptions(source: Source.server))]);
    return {for (final (i, id) in ids.indexed) id: all[i].data()};
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, Data?>>(
    future: _saved,
    builder: (context, snap) {
      if (snap.hasError) {
        return Panel(
          child: Row(children: [
            Expanded(child: Text(t('সেটিং পড়া যায়নি', 'Could not load the settings'), style: TextStyle(color: kRed))),
            TextButton(onPressed: () => setState(() => _saved = _load()), child: Text(t('আবার চেষ্টা করুন', 'Try again'))),
          ]),
        );
      }
      final saved = snap.data;
      if (saved == null) return Panel(child: Center(child: CircularProgressIndicator(color: kAccent)));
      return Column(
        children: [
          AppRulesForm(saved['app'], onSave: (d) => _doc('app').set(d, SetOptions(merge: true))),
          const SizedBox(height: 12),
          ServiceSwitches(saved, onSave: (id, d) => _doc(id).set(d, SetOptions(merge: true))),
        ],
      );
    },
  );
}

class AppRulesForm extends StatefulWidget {
  const AppRulesForm(this.saved, {super.key, required this.onSave});

  /// null = এখনো কিছু বসানো হয়নি, শুরুর মান চলছে
  final Data? saved;
  final Future<void> Function(Data) onSave;

  @override
  State<AppRulesForm> createState() => _AppRulesFormState();
}

class _AppRulesFormState extends State<AppRulesForm> {
  late final _fields = {for (final r in appRules) r.key: TextEditingController(text: bn(widget.saved?[r.key] ?? r.start))};
  Set<String> wrong = const {};
  bool busy = false;
  String? note;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final now = {for (final r in appRules) r.key: wholeNumber(_fields[r.key]!.text, r.from, r.to)};
    final bad = {for (final e in now.entries) if (e.value == null) e.key};
    setState(() {
      wrong = bad;
      note = bad.isEmpty ? null : t('লাল ঘরের সংখ্যা ঠিক করে আবার চাপুন', 'Fix the numbers in red and press again');
      busy = bad.isEmpty;
    });
    if (bad.isNotEmpty) return;
    try {
      await widget.onSave({for (final e in now.entries) e.key: e.value!});
      note = t('রাখা হয়েছে ✓ অ্যাপে সাথে সাথে চালু', 'Saved ✓ Live in the apps now');
    } catch (_) {
      note = t('রাখা যায়নি। ইন্টারনেট দেখে আবার চাপুন।', 'Could not save. Check the internet and press again.');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _row(AppRule r) {
    final (name, hint, unit) = _ruleText(r.key);
    final bad = wrong.contains(r.key);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk)),
                Text(hint, style: TextStyle(fontSize: 13, color: kMuted)),
                Text(t('${bn(r.from)} থেকে ${bn(r.to)}-এর মধ্যে', 'From ${r.from} to ${r.to}'), style: TextStyle(fontSize: 13, color: bad ? kRed : kMuted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 128,
            child: TextField(
              key: Key(r.key),
              controller: _fields[r.key],
              keyboardType: TextInputType.number,
              style: TextStyle(color: bad ? kRed : kInk),
              onChanged: (_) => setState(() {
                note = null;
                wrong = {...wrong}..remove(r.key);
              }),
              decoration: boxDecoration(unit, suffix: unit).copyWith(labelText: '', suffixStyle: TextStyle(color: kMuted), floatingLabelBehavior: FloatingLabelBehavior.never),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t('রাইডের নিয়ম', 'Ride rules'), style: cardTitle),
        for (final r in appRules) _row(r),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
          onPressed: busy ? null : _save,
          child: Text(t('রাখুন', 'Save'), style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        if (note != null) ...[
          const SizedBox(height: 10),
          Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: wrong.isEmpty ? kMuted : kRed)),
        ],
      ],
    ),
  );
}

/// চাপলেই বদলায়, আলাদা করে "রাখুন" লাগে না
class ServiceSwitches extends StatefulWidget {
  const ServiceSwitches(this.saved, {super.key, required this.onSave});

  /// ডকুমেন্টের নাম → ভেতরের তথ্য
  final Map<String, Data?> saved;
  final Future<void> Function(String doc, Data) onSave;

  @override
  State<ServiceSwitches> createState() => _ServiceSwitchesState();
}

class _ServiceSwitchesState extends State<ServiceSwitches> {
  late final on = {for (final s in services) s.id: widget.saved[s.doc]?[s.field] as bool? ?? s.start};
  late final _exists = {for (final e in widget.saved.entries) if (e.value != null) e.key};
  String? busy;
  String? note;
  bool failed = false;

  Future<void> _set(Service s, bool v) async {
    setState(() {
      busy = s.id;
      note = null;
    });
    final name = _serviceText(s.id).$1;
    try {
      await widget.onSave(s.doc, {if (!_exists.contains(s.doc)) ...s.first, s.field: v});
      _exists.add(s.doc);
      on[s.id] = v;
      failed = false;
      note = v ? t('$name চালু হয়েছে ✓', '$name is on ✓') : t('$name বন্ধ হয়েছে ✓ চলতি কাজগুলো শেষ করা যাবে', '$name is off ✓ Running jobs can still finish');
    } catch (_) {
      failed = true;
      note = t('বদলানো যায়নি। ইন্টারনেট দেখে আবার চাপুন।', 'Could not change it. Check the internet and press again.');
    }
    if (mounted) setState(() => busy = null);
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t('সেবা চালু-বন্ধ', 'Services on and off'), style: cardTitle),
        Text(
          t('চাপলেই বদলে যায়। ভাড়া, চার্জ আর দরকারি সতর্কতা "ভাড়ার রেট" পাতায়।', 'Changes as soon as you press. Fares, charges and the important notes are on the "Fare rates" page.'),
          style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
        ),
        const SizedBox(height: 8),
        for (final s in services)
          SwitchListTile(
            key: Key('on-${s.id}'),
            contentPadding: EdgeInsets.zero,
            activeTrackColor: kGreen,
            secondary: Icon(_serviceText(s.id).$2, color: on[s.id]! ? kAccent : kMuted),
            title: Text(_serviceText(s.id).$1, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk)),
            subtitle: Text(on[s.id]! ? t('চালু', 'On') : t('বন্ধ', 'Off'), style: TextStyle(color: on[s.id]! ? kAccent : kRed)),
            value: on[s.id]!,
            onChanged: busy != null ? null : (v) => _set(s, v),
          ),
        if (note != null) Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: failed ? kRed : kMuted)),
      ],
    ),
  );
}
