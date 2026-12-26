import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_money.dart' show boxDecoration, cardTitle, wholeNumber;
import 'colors.dart';
import 'ride_data.dart';

// ধাপ ৭: ঘোষণা আর প্রোমো কোড। যাত্রী আর চালক অ্যাপ খুললে দেখেন।

const noticeTo = {'all': 'সবাই', 'riders': 'যাত্রী', 'drivers': 'চালক'};

/// কোড: ৩ থেকে ২০টা ইংরেজি বড় হাতের অক্ষর বা সংখ্যা। ভুল হলে null।
String? cleanCode(String s) {
  final c = ascii(s).replaceAll(RegExp(r'\s'), '').toUpperCase();
  return RegExp(r'^[A-Z0-9]{3,20}$').hasMatch(c) ? c : null;
}

/// আগে থেকেই আছে এমন কোড
class CodeTaken implements Exception {}

class PromoPage extends StatelessWidget {
  const PromoPage({super.key});

  Future<void> _send(Data d) => FirebaseFirestore.instance
      .collection('notices')
      .add({...d, 'at': FieldValue.serverTimestamp()})
      .timeout(const Duration(seconds: 20));

  Future<void> _create(String code, int percent, int max, DateTime last) {
    final db = FirebaseFirestore.instance, ref = db.doc('promos/$code');
    return db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) throw CodeTaken();
      tx.set(ref, {
        'percent': percent,
        'max': max,
        // শেষ দিনের রাত ১১:৫৯ পর্যন্ত
        'until': Timestamp.fromDate(DateTime(last.year, last.month, last.day, 23, 59, 59)),
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      NoticeForm(send: _send),
      const SizedBox(height: 12),
      const _NoticeList(),
      const SizedBox(height: 12),
      PromoForm(create: _create),
      const SizedBox(height: 12),
      const _PromoList(),
    ],
  );
}

/// একটা কাজ করে ফলাফল লেখা: দুই ফর্মেই লাগে
mixin _FormNote<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? note;

  Future<void> run(String done, Future<void> Function() work) async {
    setState(() {
      busy = true;
      note = null;
    });
    String result;
    try {
      await work();
      result = done;
    } on CodeTaken {
      result = 'এই কোড আগে থেকেই আছে, অন্য নাম দিন';
    } catch (_) {
      result = 'হয়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন';
    }
    if (mounted) {
      setState(() {
        busy = false;
        note = result;
      });
    }
  }

  Widget button(String text, VoidCallback onPressed) => FilledButton(
    style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
    onPressed: busy ? null : onPressed,
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  Widget noteText() => note == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(note!, style: const TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
        );
}

class NoticeForm extends StatefulWidget {
  const NoticeForm({super.key, required this.send});
  final Future<void> Function(Data) send;

  @override
  State<NoticeForm> createState() => _NoticeFormState();
}

class _NoticeFormState extends State<NoticeForm> with _FormNote {
  String to = 'all';
  final _title = TextEditingController(), _body = TextEditingController();
  final _titleEn = TextEditingController(), _bodyEn = TextEditingController();

  @override
  void dispose() {
    for (final c in [_title, _body, _titleEn, _bodyEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    String t(TextEditingController c) => c.text.trim();
    if (t(_title).isEmpty || t(_body).isEmpty) {
      setState(() => note = 'বাংলা শিরোনাম আর লেখা, দুটোই দিন');
      return;
    }
    await run('পাঠানো হয়েছে ✓ (${noticeTo[to]})', () async {
      await widget.send({
        'to': to,
        'title': t(_title),
        'body': t(_body),
        if (t(_titleEn).isNotEmpty) 'titleEn': t(_titleEn),
        if (t(_bodyEn).isNotEmpty) 'bodyEn': t(_bodyEn),
      });
      for (final c in [_title, _body, _titleEn, _bodyEn]) {
        c.clear();
      }
    });
  }

  Widget _field(TextEditingController c, String label, {bool long = false}) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: c,
      maxLength: long ? 500 : 80,
      minLines: long ? 2 : 1,
      maxLines: long ? 5 : 1,
      decoration: boxDecoration(label).copyWith(counterText: ''),
    ),
  );

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('নতুন ঘোষণা', style: cardTitle),
        const SizedBox(height: 12),
        const Text('কাদের কাছে', style: TextStyle(fontSize: 14, color: kMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final e in noticeTo.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: to == e.key,
                showCheckmark: false,
                selectedColor: kGreenLight,
                onSelected: (_) => setState(() => to = e.key),
              ),
          ],
        ),
        _field(_title, 'শিরোনাম (বাংলা)'),
        _field(_body, 'লেখা (বাংলা)', long: true),
        _field(_titleEn, 'শিরোনাম (English, না দিলেও চলে)'),
        _field(_bodyEn, 'লেখা (English, না দিলেও চলে)', long: true),
        const SizedBox(height: 14),
        button('পাঠান', _send),
        noteText(),
        const SizedBox(height: 8),
        const Text('অ্যাপ খুলে ঘোষণার পাতায় গেলে দেখা যাবে।', style: TextStyle(fontSize: 14, color: kMuted)),
      ],
    ),
  );
}

class PromoForm extends StatefulWidget {
  const PromoForm({super.key, required this.create});
  final Future<void> Function(String code, int percent, int max, DateTime last) create;

  @override
  State<PromoForm> createState() => _PromoFormState();
}

class _PromoFormState extends State<PromoForm> with _FormNote {
  final _code = TextEditingController(), _percent = TextEditingController(), _max = TextEditingController();
  DateTime? last;

  @override
  void dispose() {
    for (final c in [_code, _percent, _max]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: last ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'শেষ তারিখ',
      cancelText: 'না',
      confirmText: 'ঠিক আছে',
    );
    if (d != null) setState(() => last = d);
  }

  Future<void> _create() async {
    final code = cleanCode(_code.text);
    final percent = wholeNumber(_percent.text, 1, 100), max = wholeNumber(_max.text, 1, 10000), day = last;
    final problem = code == null
        ? 'কোডে ৩ থেকে ২০টা ইংরেজি অক্ষর বা সংখ্যা দিন, যেমন CHOLO50'
        : percent == null
        ? 'ছাড় ১ থেকে ১০০-এর মধ্যে দিন'
        : max == null
        ? 'সর্বোচ্চ কত টাকা ছাড়, সেটা দিন'
        : day == null
        ? 'শেষ তারিখ বাছুন'
        : null;
    if (problem != null) return setState(() => note = problem);
    await run('$code চালু হয়েছে ✓', () async {
      await widget.create(code!, percent!, max!, day!);
      _code.clear();
      _percent.clear();
      _max.clear();
      last = null;
    });
  }

  Widget _field(TextEditingController c, String label, {String? prefix, String? suffix}) => SizedBox(
    width: 170,
    child: TextField(
      controller: c,
      onChanged: (_) => setState(() => note = null),
      decoration: boxDecoration(label, prefix: prefix, suffix: suffix),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = last;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('নতুন প্রোমো কোড', style: cardTitle),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _field(_code, 'কোড (CHOLO50)'),
              _field(_percent, 'ছাড়', suffix: '%'),
              _field(_max, 'সর্বোচ্চ ছাড়', prefix: '৳ '),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: kInk, minimumSize: const Size(170, 56)),
                onPressed: _pick,
                icon: const Icon(Icons.event, size: 20),
                label: Text(d == null ? 'শেষ তারিখ' : bn('${d.day}/${d.month}/${d.year}')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'একজন যাত্রী একটা কোড একবারই ব্যবহার করতে পারবেন। ছাড়ের টাকা আপনার: চালকের পাওনা থেকে ততটা কমবে।',
            style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
          ),
          const SizedBox(height: 12),
          button('চালু করুন', _create),
          noteText(),
        ],
      ),
    );
  }
}

/// তালিকার সাধারণ অংশ। খালি হলে কিছুই দেখায় না।
class _Rows extends StatelessWidget {
  const _Rows(this.title, this.query, this.row);
  final String title;
  final Query<Data> query;
  final Widget Function(QueryDocumentSnapshot<Data>) row;

  @override
  Widget build(BuildContext context) => Panel(
    child: StreamBuilder<QuerySnapshot<Data>>(
      stream: query.snapshots(),
      builder: (context, snap) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: cardTitle),
          const SizedBox(height: 4),
          if (snap.hasError)
            const Text('পড়া যায়নি', style: TextStyle(color: kRed))
          else if (!snap.hasData)
            const Center(child: CircularProgressIndicator(color: kGreen))
          else if (snap.data!.docs.isEmpty)
            const Text('এখনো কিছু নেই', style: TextStyle(fontSize: 16, color: kMuted)),
          for (final d in snap.data?.docs ?? const <QueryDocumentSnapshot<Data>>[]) row(d),
        ],
      ),
    ),
  );
}

class _NoticeList extends StatefulWidget {
  const _NoticeList();

  @override
  State<_NoticeList> createState() => _NoticeListState();
}

class _NoticeListState extends State<_NoticeList> {
  final _query = FirebaseFirestore.instance.collection('notices').orderBy('at', descending: true).limit(30);

  Future<void> _delete(QueryDocumentSnapshot<Data> d) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ঘোষণাটা মুছবেন?'),
        content: Text('"${d.data()['title']}" আর কেউ দেখতে পাবেন না।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ, মুছুন'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await d.reference.delete().timeout(const Duration(seconds: 20));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('মোছা যায়নি')));
    }
  }

  @override
  Widget build(BuildContext context) => _Rows('পাঠানো ঘোষণা', _query, (d) {
    final n = d.data();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${n['title']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk)),
      subtitle: Text(
        '${n['body']}\n${noticeTo[n['to']] ?? ''} · ${dayClock(timeOf(n['at']))}',
        style: const TextStyle(fontSize: 14, height: 1.5, color: kMuted),
      ),
      trailing: IconButton(
        tooltip: 'মুছুন',
        onPressed: () => _delete(d),
        icon: const Icon(Icons.delete_outline, color: kRed),
      ),
    );
  });
}

class _PromoList extends StatefulWidget {
  const _PromoList();

  @override
  State<_PromoList> createState() => _PromoListState();
}

class _PromoListState extends State<_PromoList> {
  final _query = FirebaseFirestore.instance.collection('promos').orderBy('createdAt', descending: true).limit(50);

  Future<void> _turn(QueryDocumentSnapshot<Data> d, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await d.reference.update({'active': on}).timeout(const Duration(seconds: 20));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('হয়নি, আবার চেষ্টা করুন')));
    }
  }

  @override
  Widget build(BuildContext context) => _Rows('প্রোমো কোডের তালিকা', _query, (d) {
    final p = d.data();
    final until = timeOf(p['until']) ?? DateTime(2000);
    final over = until.isBefore(DateTime.now()), on = p['active'] == true;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(d.id, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
      subtitle: Text(
        '${bn(p['percent'])}% ছাড়, সর্বোচ্চ ${taka(p['max'] as num)} · '
        '${over ? 'মেয়াদ শেষ' : '${bn('${until.day}/${until.month}/${until.year}')} পর্যন্ত'}',
        style: const TextStyle(fontSize: 14, color: kMuted),
      ),
      trailing: over
          ? null
          : Switch(value: on, activeTrackColor: kGreen, onChanged: (v) => _turn(d, v)),
    );
  });
}
