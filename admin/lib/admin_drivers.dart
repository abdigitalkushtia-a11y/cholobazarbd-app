import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'colors.dart';

// ধাপ ৪: চালকের তালিকা, কাগজ যাচাই, অনুমোদন বা ফেরত, কাগজের ছবি মোছা।

typedef DriverDoc = DocumentReference<Map<String, dynamic>>;

/// চালকের অ্যাপের docKinds-এর সাথে একই নাম
const docNames = {
  'photo': 'নিজের ছবি',
  'nidFront': 'NID সামনের পাশ',
  'nidBack': 'NID পেছনের পাশ',
  'license': 'ড্রাইভিং লাইসেন্\u200Cস',
  'bike': 'বাইক ও নম্বর প্লেট',
  'bikePaper': 'রেজিস্ট্রেশনের কাগজ',
};

/// যে ছবিগুলো এখনো জমা নেই (যেমন আগের অ্যাপ থেকে শুধু চারটা দেওয়া)
List<String> missingDocs(Map<String, dynamic> d) {
  final have = (d['docs'] as List? ?? const []).toSet();
  return [
    for (final e in docNames.entries)
      if (!have.contains(e.key)) e.value,
  ];
}

/// অবস্থার নাম আর রং
(String, Color) driverStatusText(Map<String, dynamic> d) {
  if ('${d['bikePlate'] ?? ''}'.isEmpty) return ('কাগজ জমা দেননি', kMuted);
  return switch (d['status']) {
    'approved' => ('অনুমোদিত', kGreen),
    'returned' => ('ফেরত দেওয়া', kRed),
    _ => ('যাচাই করুন', const Color(0xFF8A5A00)),
  };
}

/// লাইভ লোকেশনের ডাটাবেস
FirebaseDatabase adminLive() => FirebaseDatabase.instanceFor(
  app: Firebase.app(),
  databaseURL: 'https://${Firebase.app().options.projectId}-default-rtdb.asia-southeast1.firebasedatabase.app',
);

/// চালকের তালিকা। [pendingOnly] = শুধু অনুমোদনের অপেক্ষায় থাকা চালক
class DriverList extends StatelessWidget {
  const DriverList({super.key, this.pendingOnly = false});
  final bool pendingOnly;

  @override
  Widget build(BuildContext context) {
    final all = FirebaseFirestore.instance.collection('drivers');
    return LiveList(
      query: pendingOnly ? all.where('status', isEqualTo: 'pending') : all.limit(500),
      empty: pendingOnly ? 'অনুমোদনের অপেক্ষায় কেউ নেই' : 'এখনো কোনো চালক নেই',
      row: (d) {
        final (text, color) = driverStatusText(d.data());
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => DriverDetailPage(d.reference)),
          ),
          child: PersonRow(
            d.data(),
            trailing: Row(
              children: [
                Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
                const Icon(Icons.chevron_right, color: kMuted),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// একজন চালকের তথ্য আর কাগজ
class DriverDetailPage extends StatelessWidget {
  const DriverDetailPage(this.doc, {super.key});
  final DriverDoc doc;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kGround,
      appBar: AppBar(backgroundColor: Colors.white, foregroundColor: kInk, title: const Text('চালক যাচাই')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: doc.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('পড়া যায়নি: ${snap.error}', style: const TextStyle(color: kRed)));
          final data = snap.data?.data();
          if (data == null) return const Center(child: CircularProgressIndicator(color: kGreen));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    children: [
                      DriverFacts(data),
                      const SizedBox(height: 12),
                      // আবার জমা দিলে বা ছবি মুছলে নতুন করে পড়ার জন্য key
                      DriverDocs(doc, key: ValueKey('${data['appliedAt']}${data['docs']}')),
                      const SizedBox(height: 12),
                      if (data['status'] == 'pending' && '${data['bikePlate'] ?? ''}'.isNotEmpty) ...[
                        DriverChecklist(data),
                        const SizedBox(height: 12),
                      ],
                      DriverActions(doc, data),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// নাম, নম্বর, বাইক আর অবস্থা
class DriverFacts extends StatelessWidget {
  const DriverFacts(this.d, {super.key});
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final (text, color) = driverStatusText(d);
    final reason = '${d['returnReason'] ?? ''}';
    Widget line(String a, String b) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('$a: ${b.isEmpty ? '—' : b}', style: const TextStyle(fontSize: 15, color: kInk)),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${d['name'] ?? ''}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk)),
          Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          line('ফোন', phoneText(d['phone'])),
          line('বাইকের নম্বর', '${d['bikePlate'] ?? ''}'),
          line('মডেল ও রং', '${d['bikeModel'] ?? ''}'),
          line('জমার তারিখ', dateText(d['appliedAt'])),
          if (d['status'] == 'returned' && reason.isNotEmpty) line('ফেরতের কারণ', reason),
        ],
      ),
    );
  }
}

/// অনুমোদনের আগে কী কী মেলাতে হবে (শুধু মনে করানোর তালিকা)
class DriverChecklist extends StatelessWidget {
  const DriverChecklist(this.d, {super.key});
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'অনুমোদনের আগে মেলান',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
          ),
          for (final t in [
            'লেখা নম্বর (${d['bikePlate']}), প্লেটের নম্বর আর কাগজের নম্বর এক',
            'রেজিস্ট্রেশনের কাগজে মালিকের নাম আর NID-র নাম এক',
            'লাইসেন্\u200Cসের নাম আর NID-র নাম এক',
            'নিজের ছবি আর NID-র ছবি একই মানুষের',
          ])
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.compare_arrows, size: 20, color: kGreen),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t, style: const TextStyle(fontSize: 15, color: kInk))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text('না মিললে কারণ লিখে ফেরত দিন।', style: TextStyle(fontSize: 14, color: kMuted)),
        ],
      ),
    );
  }
}

/// কাগজের ছবি (চালকের, আর [folder] ও [names] দিলে দোকানের)। চাপলে বড় হয়।
class DriverDocs extends StatefulWidget {
  const DriverDocs(this.doc, {super.key, this.folder = 'driverDocs', this.names = docNames});
  final DriverDoc doc;
  final String folder;
  final Map<String, String> names;

  @override
  State<DriverDocs> createState() => _DriverDocsState();
}

class _DriverDocsState extends State<DriverDocs> {
  late Future<Map<String, Uint8List>> _files = _load();

  Future<Map<String, Uint8List>> _load() async {
    final q = await FirebaseFirestore.instance.collection('${widget.folder}/${widget.doc.id}/files').get();
    return {
      for (final f in q.docs)
        if (f.data()['data'] case final Blob b) f.id: b.bytes,
    };
  }

  void _zoom(String name, Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(child: InteractiveViewer(maxScale: 6, child: Image.memory(bytes, fit: BoxFit.contain))),
          Positioned(
            top: 8,
            left: 8,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: kInk),
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close),
              label: Text(name),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: FutureBuilder(
        future: _files,
        builder: (context, snap) {
          if (snap.hasError) {
            return Row(children: [
              const Expanded(child: Text('ছবি আনা যায়নি', style: TextStyle(color: kRed))),
              TextButton(onPressed: () => setState(() => _files = _load()), child: const Text('আবার চেষ্টা করুন')),
            ]);
          }
          final files = snap.data;
          if (files == null) return const Center(child: CircularProgressIndicator(color: kGreen));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('কাগজপত্র', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              const Text('ছবিতে চাপলে বড় হবে', style: TextStyle(fontSize: 14, color: kMuted)),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, box) {
                  final width = (box.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final e in widget.names.entries)
                        SizedBox(
                          width: width,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: files[e.key] == null ? null : () => _zoom(e.value, files[e.key]!),
                                child: Container(
                                  height: width * 0.65,
                                  width: width,
                                  clipBehavior: Clip.antiAlias,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(12)),
                                  child: files[e.key] == null
                                      ? const Text('ছবি নেই', style: TextStyle(color: kMuted))
                                      : Image.memory(files[e.key]!, fit: BoxFit.contain),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(e.value, style: const TextStyle(fontSize: 14, color: kInk)),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// অনুমোদন, ফেরত আর ছবি মোছার বাটন
class DriverActions extends StatefulWidget {
  const DriverActions(this.doc, this.data, {super.key});
  final DriverDoc doc;
  final Map<String, dynamic> data;

  @override
  State<DriverActions> createState() => _DriverActionsState();
}

class _DriverActionsState extends State<DriverActions> {
  bool busy = false;
  String? note;

  FirebaseDatabase get _live => adminLive();

  Future<void> _run(String done, Future<void> Function() work) async {
    setState(() {
      busy = true;
      note = null;
    });
    String result;
    try {
      await work().timeout(const Duration(seconds: 30));
      result = done;
    } catch (e) {
      result = 'হয়নি, আবার চেষ্টা করুন: $e';
    }
    if (mounted) {
      setState(() {
        busy = false;
        note = result;
      });
    }
  }

  Future<bool> _sure(String title, String text, String yes, {bool danger = false}) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: danger ? kRed : kGreen),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _approve() async {
    if (!await _sure('অনুমোদন দেবেন?', '${widget.data['name']} চালক হিসেবে অনলাইন হতে পারবেন।', 'হ্যাঁ, অনুমোদন দিন')) return;
    await _run('অনুমোদন দেওয়া হয়েছে ✓', () async {
      // আগে লোকেশন পাঠানোর অনুমতি, তারপর অনুমোদন: চালকের অ্যাপ খুললেই যেন অনলাইন হতে পারে
      await _live.ref('approvedDrivers/${widget.doc.id}').set(true);
      await widget.doc.update({
        'status': 'approved',
        'returnReason': FieldValue.delete(),
        'approvedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> _return() async {
    final reason = await showDialog<String>(context: context, builder: (_) => const ReasonDialog());
    if (reason == null) return;
    await _run('ফেরত দেওয়া হয়েছে', () async {
      // আগে লোকেশন পাঠানো বন্ধ, তারপর ফেরত
      await _live.ref('approvedDrivers/${widget.doc.id}').remove();
      await _live.ref('driverLocations/${widget.doc.id}').remove();
      await _live.ref('nearDrivers/${widget.doc.id}').remove();
      await widget.doc.update({'status': 'returned', 'returnReason': reason});
    });
  }

  Future<void> _deleteDocs() async {
    if (!await _sure(
      'সত্যিই মুছবেন?',
      '${widget.data['name']}-এর সব ছবি মুছে যাবে, আর ফেরত আনা যাবে না।',
      'হ্যাঁ, মুছুন',
      danger: true,
    )) {
      return;
    }
    await _run('ছবি মোছা হয়েছে', () async {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      for (final k in docNames.keys) {
        batch.delete(db.doc('driverDocs/${widget.doc.id}/files/$k'));
      }
      batch.update(widget.doc, {'docs': <String>[]});
      await batch.commit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final applied = '${d['bikePlate'] ?? ''}'.isNotEmpty;
    final approved = d['status'] == 'approved';
    final hasDocs = (d['docs'] as List? ?? const []).isNotEmpty;
    final missing = missingDocs(d);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!applied)
            const Text(
              'এই চালক এখনো বাইকের তথ্য আর কাগজ জমা দেননি। নতুন অ্যাপে ঢুকলে তাঁকে জমা দিতে বলবে।',
              style: TextStyle(fontSize: 15, color: kMuted),
            ),
          // আগের অ্যাপ থেকে চারটা ছবি দেওয়া চালক: বাকিগুলো ছাড়া অনুমোদন নয়
          if (applied && missing.isNotEmpty && (d['status'] == 'pending' || (approved && hasDocs))) ...[
            Text(
              'বাকি ছবি: ${missing.join(', ')}। কারণ লিখে ফেরত দিলে চালক নতুন অ্যাপ থেকে দিতে পারবেন।',
              style: const TextStyle(fontSize: 15, color: kRed),
            ),
            const SizedBox(height: 10),
          ],
          if (applied && d['status'] == 'pending' && missing.isEmpty) ...[
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 50)),
              onPressed: busy ? null : _approve,
              child: const Text('অনুমোদন দিন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
          ],
          if (applied && d['status'] != 'returned')
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: kRed,
                side: const BorderSide(color: kRed),
                minimumSize: const Size(0, 50),
              ),
              onPressed: busy ? null : _return,
              child: Text(approved ? 'অনুমোদন তুলে নিন (কারণ লিখে)' : 'কারণ লিখে ফেরত দিন',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          if (hasDocs) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 48)),
              onPressed: busy ? null : _deleteDocs,
              icon: const Icon(Icons.delete_outline),
              label: const Text('কাগজের ছবি মুছুন'),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// ফেরত দেওয়ার কারণ লেখা (চালক বা দোকানদার এটা অ্যাপে দেখবেন)
class ReasonDialog extends StatefulWidget {
  const ReasonDialog({super.key, this.who = 'চালক', this.hint = 'যেমন: NID-র ছবি ঝাপসা, আবার তুলুন'});
  final String who, hint;

  @override
  State<ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<ReasonDialog> {
  final _text = TextEditingController();
  bool missing = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('কেন ফেরত দিচ্ছেন?'),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 200,
        maxLines: 3,
        minLines: 2,
        decoration: InputDecoration(
          hintText: widget.hint,
          helperText: '${widget.who} এই লেখাটা দেখবেন',
          errorText: missing ? 'কারণটা লিখুন' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('না')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kRed),
          onPressed: () {
            final t = _text.text.trim();
            if (t.isEmpty) return setState(() => missing = true);
            Navigator.pop(context, t);
          },
          child: const Text('ফেরত দিন'),
        ),
      ],
    );
  }
}
