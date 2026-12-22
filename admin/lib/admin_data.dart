import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';

// অ্যাডমিন প্যানেলের আসল তথ্যের অংশ (ধাপ ২): টেস্ট কোড, যাত্রী আর চালকের তালিকা, চালক অনুমোদন।
// Firestore-এর কড়া নিয়মে এগুলো শুধু "admin" চিহ্নওয়ালা অ্যাকাউন্ট পড়তে-লিখতে পারে।

final _db = FirebaseFirestore.instance;

/// সাদা কার্ড
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: child,
  );
}

/// ১১ অঙ্কের নম্বর সুন্দর করে: 01712-345678
String _phone(Object? p) {
  final s = '${p ?? ''}';
  return s.length == 11 ? '${s.substring(0, 5)}-${s.substring(5)}' : s;
}

String _date(Object? t) {
  if (t is! Timestamp) return '';
  final d = t.toDate();
  return '${d.day}/${d.month}/${d.year}';
}

/// টেস্ট লগইন কোড: যাত্রী আর চালক এই কোড দিয়ে ঢোকেন (SMS চালু না হওয়া পর্যন্ত)
class TestCodeCard extends StatefulWidget {
  const TestCodeCard({super.key});

  @override
  State<TestCodeCard> createState() => _TestCodeCardState();
}

class _TestCodeCardState extends State<TestCodeCard> {
  final _input = TextEditingController();
  bool busy = false;
  String? note;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _save(List<QueryDocumentSnapshot> old) async {
    final code = _input.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => note = 'ঠিক ৬টা ইংরেজি সংখ্যা দিন');
      return;
    }
    setState(() {
      busy = true;
      note = null;
    });
    try {
      // পুরোনো কোড মুছে নতুনটা রাখা: একসাথে, যাতে মাঝপথে দুটো কোড না থাকে
      final batch = _db.batch();
      for (final d in old) {
        batch.delete(d.reference);
      }
      batch.set(_db.doc('loginCodes/$code'), {'createdAt': FieldValue.serverTimestamp()});
      await batch.commit();
      _input.clear();
      setState(() => note = 'নতুন কোড চালু হয়েছে ✓');
    } catch (e) {
      setState(() => note = 'রাখা যায়নি: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('loginCodes').snapshots(),
        builder: (context, snap) {
          final docs = snap.data?.docs ?? const [];
          final current = docs.isEmpty ? null : docs.map((d) => d.id).join(', ');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('টেস্ট লগইন কোড',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 4),
              const Text(
                'SMS চালু না হওয়া পর্যন্ত যাত্রী আর চালক ফোন নম্বরের পর এই কোড দিয়ে ঢুকবেন। '
                'শুধু যাদের দিয়ে টেস্ট করাবেন, তাদেরই কোডটা দিন।',
                style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
              ),
              const SizedBox(height: 14),
              if (snap.hasError)
                Text('পড়া যায়নি: ${snap.error}', style: const TextStyle(color: kRed))
              else
                Text(
                  current == null ? 'এখনো কোনো কোড নেই, তাই কেউ ঢুকতে পারবে না' : 'এখনকার কোড: $current',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: current == null ? kRed : kGreen,
                    letterSpacing: current == null ? 0 : 1.5,
                  ),
                ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 180,
                    child: TextField(
                      controller: _input,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'নতুন ৬ অঙ্কের কোড',
                        counterText: '',
                        filled: true,
                        fillColor: kGround,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: () => _input.text = (100000 + Random.secure().nextInt(900000)).toString(),
                    child: const Text('এলোমেলো কোড'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
                    onPressed: busy ? null : () => _save(docs),
                    child: const Text('কোড রাখুন', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 10),
                Text(note!, style: const TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// একজনের সারি: নাম, নম্বর, তারিখ, ডানে ঐচ্ছিক বাটন
class _PersonRow extends StatelessWidget {
  const _PersonRow(this.data, {this.trailing});
  final Map<String, dynamic> data;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final name = '${data['name'] ?? ''}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: kGreenLight,
            child: Text(name.isEmpty ? '?' : name.characters.first,
                style: const TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                Text('${_phone(data['phone'])}   ${_date(data['createdAt'])}',
                    style: const TextStyle(fontSize: 14, color: kMuted)),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// তালিকা দেখানোর সাধারণ অংশ
class _LiveList extends StatelessWidget {
  const _LiveList({required this.query, required this.empty, required this.row});
  final Query<Map<String, dynamic>> query;
  final String empty;
  final Widget Function(QueryDocumentSnapshot<Map<String, dynamic>>) row;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Text('পড়া যায়নি: ${snap.error}', style: const TextStyle(color: kRed));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: kGreen));
          final docs = [...snap.data!.docs];
          // নতুনরা ওপরে
          docs.sort((a, b) {
            final ta = a.data()['createdAt'], tb = b.data()['createdAt'];
            if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
            return 0;
          });
          if (docs.isEmpty) return Text(empty, style: const TextStyle(fontSize: 16, color: kMuted));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('মোট ${docs.length} জন', style: const TextStyle(fontSize: 14, color: kMuted)),
              const SizedBox(height: 4),
              for (final d in docs) row(d),
            ],
          );
        },
      ),
    );
  }
}

/// যাত্রীর তালিকা (যারা অ্যাপে নাম দিয়ে অ্যাকাউন্ট খুলেছেন)
class RiderList extends StatelessWidget {
  const RiderList({super.key});

  @override
  Widget build(BuildContext context) => _LiveList(
    query: _db.collection('users').limit(500),
    empty: 'এখনো কেউ অ্যাকাউন্ট খোলেননি',
    row: (d) => _PersonRow(d.data()),
  );
}

/// চালকের তালিকা। [pendingOnly] = শুধু অনুমোদনের অপেক্ষায় থাকা চালক (অনুমোদন বাটনসহ)
class DriverList extends StatelessWidget {
  const DriverList({super.key, this.pendingOnly = false});
  final bool pendingOnly;

  @override
  Widget build(BuildContext context) {
    final all = _db.collection('drivers');
    return _LiveList(
      query: pendingOnly ? all.where('status', isEqualTo: 'pending') : all.limit(500),
      empty: pendingOnly ? 'অনুমোদনের অপেক্ষায় কেউ নেই' : 'এখনো কোনো চালক নেই',
      row: (d) {
        final approved = d.data()['status'] == 'approved';
        return _PersonRow(
          d.data(),
          trailing: approved
              ? const Chip(
                  label: Text('অনুমোদিত', style: TextStyle(color: kGreen)),
                  backgroundColor: kGreenLight,
                  side: BorderSide.none,
                )
              : FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 44)),
                  onPressed: () => _approve(context, d),
                  child: const Text('অনুমোদন দিন', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
        );
      },
    );
  }

  Future<void> _approve(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('অনুমোদন দেবেন?'),
        content: Text('${d.data()['name']} (${_phone(d.data()['phone'])}) চালক হিসেবে কাজ শুরু করতে পারবেন।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ, অনুমোদন দিন'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await d.reference.update({'status': 'approved', 'approvedAt': FieldValue.serverTimestamp()});
  }
}
