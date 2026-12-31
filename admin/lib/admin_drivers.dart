import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'colors.dart';
import 'ride_data.dart' show vehicleName, vehicleOf;
import 'words.dart';

// ধাপ ৪: চালকের তালিকা, কাগজ যাচাই, অনুমোদন বা ফেরত, কাগজের ছবি মোছা।

typedef DriverDoc = DocumentReference<Map<String, dynamic>>;

/// চালকের অ্যাপের docKinds-এর সাথে একই নাম
Map<String, String> get docNames => docNamesOf('bike');

/// গাড়ির ছবি আর কাগজের নাম গাড়ি অনুযায়ী, ভেতরের নাম একই
Map<String, String> docNamesOf(String v) => {
  'photo': t('নিজের ছবি', 'Own photo'),
  'nidFront': t('NID সামনের পাশ', 'NID front'),
  'nidBack': t('NID পেছনের পাশ', 'NID back'),
  'license': t('ড্রাইভিং লাইসেন্\u200Cস', 'Driving licence'),
  'bike': switch (v) {
    'auto' => t('অটোর পেছন (নম্বরসহ)', 'Back of the auto (with number)'),
    'car' => t('কার ও নম্বর প্লেট', 'Car and number plate'),
    _ => t('বাইক ও নম্বর প্লেট', 'Bike and number plate'),
  },
  'bikePaper': v == 'auto' ? t('রেজিস্ট্রেশন বা পৌরসভার কাগজ', 'Registration or municipality paper') : t('রেজিস্ট্রেশনের কাগজ', 'Registration paper'),
};

/// যে ছবিগুলো এখনো জমা নেই (যেমন আগের অ্যাপ থেকে শুধু চারটা দেওয়া)
List<String> missingDocs(Map<String, dynamic> d) {
  final have = (d['docs'] as List? ?? const []).toSet();
  return [
    for (final e in docNamesOf(vehicleOf(d['vehicle'])).entries)
      if (!have.contains(e.key)) e.value,
  ];
}

IconData vehicleIcon(String v) => switch (v) {
  'auto' => Icons.electric_rickshaw,
  'car' => Icons.directions_car,
  _ => Icons.two_wheeler,
};

/// অবস্থার নাম আর রং
(String, Color) driverStatusText(Map<String, dynamic> d) {
  if ('${d['bikePlate'] ?? ''}'.isEmpty) return (t('কাগজ জমা দেননি', 'No papers sent yet'), kMuted);
  return switch (d['status']) {
    'approved' => (t('অনুমোদিত', 'Approved'), kAccent),
    'returned' => (t('ফেরত দেওয়া', 'Sent back'), kRed),
    _ => (t('যাচাই করুন', 'Needs checking'), kAmberInk),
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
      empty: pendingOnly ? t('অনুমোদনের অপেক্ষায় কেউ নেই', 'Nobody is waiting for approval') : t('এখনো কোনো চালক নেই', 'No drivers yet'),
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
                if (vehicleOf(d.data()['vehicle']) != 'bike') ...[
                  Icon(vehicleIcon(vehicleOf(d.data()['vehicle'])), size: 20, color: kMuted),
                  const SizedBox(width: 6),
                ],
                Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
                Icon(Icons.chevron_right, color: kMuted),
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
      appBar: AppBar(backgroundColor: kCard, foregroundColor: kInk, title: Text(t('চালক যাচাই', 'Check driver'))),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: doc.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(t('পড়া যায়নি: ${snap.error}', 'Could not load: ${snap.error}'), style: TextStyle(color: kRed)));
          final data = snap.data?.data();
          if (data == null) return Center(child: CircularProgressIndicator(color: kAccent));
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
                      DriverDocs(doc, names: docNamesOf(vehicleOf(data['vehicle'])), key: ValueKey('${data['appliedAt']}${data['docs']}')),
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
      child: Text('$a: ${b.isEmpty ? '—' : b}', style: TextStyle(fontSize: 15, color: kInk)),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${d['name'] ?? ''}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk)),
          Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          line(t('ফোন', 'Phone'), phoneText(d['phone'])),
          line(t('কী চালান', 'Drives'), vehicleName(vehicleOf(d['vehicle']))),
          line(t('গাড়ির নম্বর', 'Vehicle number'), '${d['bikePlate'] ?? ''}'),
          line(t('মডেল ও রং', 'Model and colour'), '${d['bikeModel'] ?? ''}'),
          line(t('জমার তারিখ', 'Applied on'), dateText(d['appliedAt'])),
          if (d['status'] == 'returned' && reason.isNotEmpty) line(t('ফেরতের কারণ', 'Reason sent back'), reason),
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
          Text(
            t('অনুমোদনের আগে মেলান', 'Check before approving'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk),
          ),
          for (final line in [
            t('লেখা নম্বর (${d['bikePlate']}), প্লেটের নম্বর আর কাগজের নম্বর এক', 'The number typed (${d['bikePlate']}), the plate and the paper all match'),
            if (d['vehicle'] == 'auto')
              t('রেজিস্ট্রেশন বা পৌরসভার কাগজের নাম আর NID-র নাম এক', 'The name on the registration or municipality paper matches the NID name')
            else
              t('রেজিস্ট্রেশনের কাগজে মালিকের নাম আর NID-র নাম এক', 'The owner on the registration paper matches the NID name'),
            t('লাইসেন্\u200Cসের নাম আর NID-র নাম এক', 'The licence name matches the NID name'),
            t('নিজের ছবি আর NID-র ছবি একই মানুষের', 'The own photo and the NID photo are the same person'),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.compare_arrows, size: 20, color: kAccent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(line, style: TextStyle(fontSize: 15, color: kInk))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(t('না মিললে কারণ লিখে ফেরত দিন।', 'If something does not match, write the reason and send it back.'), style: TextStyle(fontSize: 14, color: kMuted)),
        ],
      ),
    );
  }
}

/// কাগজের ছবি (চালকের, আর [folder] ও [names] দিলে দোকানের)। চাপলে বড় হয়।
class DriverDocs extends StatefulWidget {
  const DriverDocs(this.doc, {super.key, this.folder = 'driverDocs', Map<String, String>? names}) : _names = names;
  final DriverDoc doc;
  final String folder;
  final Map<String, String>? _names;
  Map<String, String> get names => _names ?? docNames;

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
              style: FilledButton.styleFrom(backgroundColor: kCard, foregroundColor: kInk),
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
              Expanded(child: Text(t('ছবি আনা যায়নি', 'Could not load the photos'), style: TextStyle(color: kRed))),
              TextButton(onPressed: () => setState(() => _files = _load()), child: Text(t('আবার চেষ্টা করুন', 'Try again'))),
            ]);
          }
          final files = snap.data;
          if (files == null) return Center(child: CircularProgressIndicator(color: kAccent));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('কাগজপত্র', 'Papers'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              Text(t('ছবিতে চাপলে বড় হবে', 'Tap a photo to make it bigger'), style: TextStyle(fontSize: 14, color: kMuted)),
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
                                      ? Text(t('ছবি নেই', 'No photo'), style: TextStyle(color: kMuted))
                                      : Image.memory(files[e.key]!, fit: BoxFit.contain),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(e.value, style: TextStyle(fontSize: 14, color: kInk)),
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
      result = t('হয়নি, আবার চেষ্টা করুন: $e', 'That did not work, try again: $e');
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
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('না', 'No'))),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: danger ? kDanger : kGreen),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _approve() async {
    if (!await _sure(t('অনুমোদন দেবেন?', 'Approve?'), t('${widget.data['name']} চালক হিসেবে অনলাইন হতে পারবেন।', '${widget.data['name']} will be able to go online as a driver.'), t('হ্যাঁ, অনুমোদন দিন', 'Yes, approve'))) return;
    await _run(t('অনুমোদন দেওয়া হয়েছে ✓', 'Approved ✓'), () async {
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
    final reason = await showDialog<String>(context: context, builder: (_) => ReasonDialog());
    if (reason == null) return;
    await _run(t('ফেরত দেওয়া হয়েছে', 'Sent back'), () async {
      // আগে লোকেশন পাঠানো বন্ধ, তারপর ফেরত
      await _live.ref('approvedDrivers/${widget.doc.id}').remove();
      await _live.ref('driverLocations/${widget.doc.id}').remove();
      await _live.ref('nearDrivers/${widget.doc.id}').remove();
      await widget.doc.update({'status': 'returned', 'returnReason': reason});
    });
  }

  Future<void> _deleteDocs() async {
    if (!await _sure(
      t('সত্যিই মুছবেন?', 'Really delete?'),
      t('${widget.data['name']}-এর সব ছবি মুছে যাবে, আর ফেরত আনা যাবে না।', 'All photos of ${widget.data['name']} will be deleted and cannot be brought back.'),
      t('হ্যাঁ, মুছুন', 'Yes, delete'),
      danger: true,
    )) {
      return;
    }
    await _run(t('ছবি মোছা হয়েছে', 'Photos deleted'), () async {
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
            Text(
              t('এই চালক এখনো বাইকের তথ্য আর কাগজ জমা দেননি। নতুন অ্যাপে ঢুকলে তাঁকে জমা দিতে বলবে।', 'This driver has not sent the bike details and papers yet. The new app will ask for them at login.'),
              style: TextStyle(fontSize: 15, color: kMuted),
            ),
          // আগের অ্যাপ থেকে চারটা ছবি দেওয়া চালক: বাকিগুলো ছাড়া অনুমোদন নয়
          if (applied && missing.isNotEmpty && (d['status'] == 'pending' || (approved && hasDocs))) ...[
            Text(
              t('বাকি ছবি: ${missing.join(', ')}। কারণ লিখে ফেরত দিলে চালক নতুন অ্যাপ থেকে দিতে পারবেন।', 'Missing photos: ${missing.join(', ')}. Write the reason and send it back, then the driver can add them from the new app.'),
              style: TextStyle(fontSize: 15, color: kRed),
            ),
            const SizedBox(height: 10),
          ],
          if (applied && d['status'] == 'pending' && missing.isEmpty) ...[
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 50)),
              onPressed: busy ? null : _approve,
              child: Text(t('অনুমোদন দিন', 'Approve'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
          ],
          if (applied && d['status'] != 'returned')
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: kRed,
                side: BorderSide(color: kRed),
                minimumSize: const Size(0, 50),
              ),
              onPressed: busy ? null : _return,
              child: Text(approved ? t('অনুমোদন তুলে নিন (কারণ লিখে)', 'Take back approval (write why)') : t('কারণ লিখে ফেরত দিন', 'Write the reason and send back'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          if (hasDocs) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kRed, minimumSize: const Size(0, 48)),
              onPressed: busy ? null : _deleteDocs,
              icon: const Icon(Icons.delete_outline),
              label: Text(t('কাগজের ছবি মুছুন', 'Delete the paper photos')),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note!, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
          ],
        ],
      ),
    );
  }
}

/// ফেরত দেওয়ার কারণ লেখা (চালক বা দোকানদার এটা অ্যাপে দেখবেন)
class ReasonDialog extends StatefulWidget {
  const ReasonDialog({super.key, String? who, String? hint}) : _who = who, _hint = hint;
  final String? _who, _hint;
  String get who => _who ?? t('চালক', 'The driver');
  String get hint => _hint ?? t('যেমন: NID-র ছবি ঝাপসা, আবার তুলুন', 'e.g. The NID photo is blurry, take it again');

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
      title: Text(t('কেন ফেরত দিচ্ছেন?', 'Why are you sending it back?')),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 200,
        maxLines: 3,
        minLines: 2,
        decoration: InputDecoration(
          hintText: widget.hint,
          helperText: t('${widget.who} এই লেখাটা দেখবেন', '${widget.who} will see this text'),
          errorText: missing ? t('কারণটা লিখুন', 'Write the reason') : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t('না', 'No'))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kDanger),
          onPressed: () {
            final t = _text.text.trim();
            if (t.isEmpty) return setState(() => missing = true);
            Navigator.pop(context, t);
          },
          child: Text(t('ফেরত দিন', 'Send back')),
        ),
      ],
    );
  }
}
