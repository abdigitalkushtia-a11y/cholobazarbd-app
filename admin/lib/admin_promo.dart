import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_money.dart' show boxDecoration, cardTitle, wholeNumber;
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// ধাপ ৭: ঘোষণা আর প্রোমো কোড। যাত্রী আর চালক অ্যাপ খুললে দেখেন।

Map<String, String> get noticeTo => {'all': t('সবাই', 'Everyone'), 'riders': t('যাত্রী', 'Riders'), 'drivers': t('চালক', 'Drivers')};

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
      result = t('এই কোড আগে থেকেই আছে, অন্য নাম দিন', 'This code already exists, choose another name');
    } catch (_) {
      result = t('হয়নি, ইন্টারনেট দেখে আবার চেষ্টা করুন', 'That did not work. Check the internet and try again.');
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
          child: Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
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
    String typed(TextEditingController c) => c.text.trim();
    if (typed(_title).isEmpty || typed(_body).isEmpty) {
      setState(() => note = t('বাংলা শিরোনাম আর লেখা, দুটোই দিন', 'Enter both the Bangla title and text'));
      return;
    }
    await run(t('পাঠানো হয়েছে ✓ (${noticeTo[to]})', 'Sent ✓ (${noticeTo[to]})'), () async {
      await widget.send({
        'to': to,
        'title': typed(_title),
        'body': typed(_body),
        if (typed(_titleEn).isNotEmpty) 'titleEn': typed(_titleEn),
        if (typed(_bodyEn).isNotEmpty) 'bodyEn': typed(_bodyEn),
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
        Text(t('নতুন ঘোষণা', 'New notice'), style: cardTitle),
        const SizedBox(height: 12),
        Text(t('কাদের কাছে', 'Send to'), style: TextStyle(fontSize: 14, color: kMuted)),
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
        _field(_title, t('শিরোনাম (বাংলা)', 'Title (Bangla)')),
        _field(_body, t('লেখা (বাংলা)', 'Text (Bangla)'), long: true),
        _field(_titleEn, t('শিরোনাম (English, না দিলেও চলে)', 'Title (English, optional)')),
        _field(_bodyEn, t('লেখা (English, না দিলেও চলে)', 'Text (English, optional)'), long: true),
        const SizedBox(height: 14),
        button(t('পাঠান', 'Send'), _send),
        noteText(),
        const SizedBox(height: 8),
        Text(t('অ্যাপ খুলে ঘোষণার পাতায় গেলে দেখা যাবে।', 'People see it on the notices page when they open the app.'), style: TextStyle(fontSize: 14, color: kMuted)),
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
      helpText: t('শেষ তারিখ', 'Last date'),
      cancelText: t('না', 'No'),
      confirmText: t('ঠিক আছে', 'OK'),
    );
    if (d != null) setState(() => last = d);
  }

  Future<void> _create() async {
    final code = cleanCode(_code.text);
    final percent = wholeNumber(_percent.text, 1, 100), max = wholeNumber(_max.text, 1, 10000), day = last;
    final problem = code == null
        ? t('কোডে ৩ থেকে ২০টা ইংরেজি অক্ষর বা সংখ্যা দিন, যেমন CHOLO50', 'Use 3 to 20 English letters or numbers in the code, e.g. CHOLO50')
        : percent == null
        ? t('ছাড় ১ থেকে ১০০-এর মধ্যে দিন', 'Enter a discount from 1 to 100')
        : max == null
        ? t('সর্বোচ্চ কত টাকা ছাড়, সেটা দিন', 'Enter the highest discount in taka')
        : day == null
        ? t('শেষ তারিখ বাছুন', 'Choose the last date')
        : null;
    if (problem != null) return setState(() => note = problem);
    await run(t('$code চালু হয়েছে ✓', '$code is on ✓'), () async {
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
          Text(t('নতুন প্রোমো কোড', 'New promo code'), style: cardTitle),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _field(_code, t('কোড (CHOLO50)', 'Code (CHOLO50)')),
              _field(_percent, t('ছাড়', 'Discount'), suffix: '%'),
              _field(_max, t('সর্বোচ্চ ছাড়', 'Highest discount'), prefix: '৳ '),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: kInk, minimumSize: const Size(170, 56)),
                onPressed: _pick,
                icon: const Icon(Icons.event, size: 20),
                label: Text(d == null ? t('শেষ তারিখ', 'Last date') : bn('${d.day}/${d.month}/${d.year}')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            t('একজন যাত্রী একটা কোড একবারই ব্যবহার করতে পারবেন। ছাড়ের টাকা আপনার: চালকের পাওনা থেকে ততটা কমবে।', 'A rider can use each code only once. You pay for the discount: that much is taken off what the driver owes.'),
            style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
          ),
          const SizedBox(height: 12),
          button(t('চালু করুন', 'Turn on'), _create),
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
            Text(t('পড়া যায়নি', 'Could not load'), style: TextStyle(color: kRed))
          else if (!snap.hasData)
            Center(child: CircularProgressIndicator(color: kAccent))
          else if (snap.data!.docs.isEmpty)
            Text(t('এখনো কিছু নেই', 'Nothing yet'), style: TextStyle(fontSize: 16, color: kMuted)),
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
        title: Text(t('ঘোষণাটা মুছবেন?', 'Delete the notice?')),
        content: Text(t('"${d.data()['title']}" আর কেউ দেখতে পাবেন না।', 'Nobody will see "${d.data()['title']}" any more.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('না', 'No'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('হ্যাঁ, মুছুন', 'Yes, delete')),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await d.reference.delete().timeout(const Duration(seconds: 20));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t('মোছা যায়নি', 'Could not delete'))));
    }
  }

  @override
  Widget build(BuildContext context) => _Rows(t('পাঠানো ঘোষণা', 'Sent notices'), _query, (d) {
    final n = d.data();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${n['title']}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kInk)),
      subtitle: Text(
        '${n['body']}\n${noticeTo[n['to']] ?? ''} · ${dayClock(timeOf(n['at']))}',
        style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
      ),
      trailing: IconButton(
        tooltip: t('মুছুন', 'Delete'),
        onPressed: () => _delete(d),
        icon: Icon(Icons.delete_outline, color: kRed),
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
      messenger.showSnackBar(SnackBar(content: Text(t('হয়নি, আবার চেষ্টা করুন', 'That did not work, try again'))));
    }
  }

  @override
  Widget build(BuildContext context) => _Rows(t('প্রোমো কোডের তালিকা', 'Promo codes'), _query, (d) {
    final p = d.data();
    final until = timeOf(p['until']) ?? DateTime(2000);
    final over = until.isBefore(DateTime.now()), on = p['active'] == true;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(d.id, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
      subtitle: Text(
        t('${bn(p['percent'])}% ছাড়, সর্বোচ্চ ${taka(p['max'] as num)} · '
        '${over ? 'মেয়াদ শেষ' : '${bn('${until.day}/${until.month}/${until.year}')} পর্যন্ত'}', '${bn(p['percent'])}% off, up to ${taka(p['max'] as num)} · ${over ? 'expired' : 'until ${bn('${until.day}/${until.month}/${until.year}')}'}'),
        style: TextStyle(fontSize: 14, color: kMuted),
      ),
      trailing: over
          ? null
          : Switch(value: on, activeTrackColor: kGreen, onChanged: (v) => _turn(d, v)),
    );
  });
}
