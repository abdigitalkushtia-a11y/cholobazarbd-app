import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'words.dart';

// অ্যাডমিন প্যানেলের আসল তথ্যের অংশ (ধাপ ২): টেস্ট কোড, যাত্রীর তালিকা, আর তালিকার সাধারণ অংশ।
// Firestore-এর কড়া নিয়মে এগুলো শুধু "admin" চিহ্নওয়ালা অ্যাকাউন্ট পড়তে-লিখতে পারে।

final _db = FirebaseFirestore.instance;

/// সাদা কার্ড
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Material(
      color: kCard,
      borderRadius: BorderRadius.circular(16),
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    ),
  );
}

/// ১১ অঙ্কের নম্বর সুন্দর করে: 01712-345678
String phoneText(Object? p) {
  final s = '${p ?? ''}';
  return s.length == 11 ? '${s.substring(0, 5)}-${s.substring(5)}' : s;
}

String dateText(Object? t) {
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
      setState(() => note = t('ঠিক ৬টা ইংরেজি সংখ্যা দিন', 'Enter exactly 6 digits'));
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
      setState(() => note = t('নতুন কোড চালু হয়েছে ✓', 'New code is on ✓'));
    } catch (e) {
      setState(() => note = t('রাখা যায়নি: $e', 'Could not save: $e'));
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
              Text(t('টেস্ট লগইন কোড', 'Test login code'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 4),
              Text(
                t('SMS চালু না হওয়া পর্যন্ত যাত্রী আর চালক ফোন নম্বরের পর এই কোড দিয়ে ঢুকবেন। '
                'শুধু যাদের দিয়ে টেস্ট করাবেন, তাদেরই কোডটা দিন।', 'Until SMS is turned on, riders and drivers log in with this code after their phone number. Give the code only to the people who test for you.'),
                style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
              ),
              const SizedBox(height: 14),
              if (snap.hasError)
                Text(t('পড়া যায়নি: ${snap.error}', 'Could not load: ${snap.error}'), style: TextStyle(color: kRed))
              else
                Text(
                  current == null ? t('এখনো কোনো কোড নেই, তাই কেউ ঢুকতে পারবে না', 'No code yet, so nobody can log in') : t('এখনকার কোড: $current', 'Current code: $current'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: current == null ? kRed : kAccent,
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
                        labelText: t('নতুন ৬ অঙ্কের কোড', 'New 6-digit code'),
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
                    child: Text(t('এলোমেলো কোড', 'Random code')),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 48)),
                    onPressed: busy ? null : () => _save(docs),
                    child: Text(t('কোড রাখুন', 'Save code'), style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 10),
                Text(note!, style: TextStyle(fontWeight: FontWeight.w600, color: kMuted)),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// একজনের সারি: নাম, নম্বর, তারিখ, ডানে ঐচ্ছিক বাটন
class PersonRow extends StatelessWidget {
  const PersonRow(this.data, {super.key, this.trailing});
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
                style: TextStyle(color: kAccent, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                Text('${phoneText(data['phone'])}   ${dateText(data['createdAt'])}',
                    style: TextStyle(fontSize: 14, color: kMuted)),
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
class LiveList extends StatelessWidget {
  const LiveList({super.key, required this.query, required this.empty, required this.row, String? unit}) : _unit = unit;
  final Query<Map<String, dynamic>> query;
  final String empty;
  final String? _unit;
  String get unit => _unit ?? t(' জন', ' people');
  final Widget Function(QueryDocumentSnapshot<Map<String, dynamic>>) row;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Text(t('পড়া যায়নি: ${snap.error}', 'Could not load: ${snap.error}'), style: TextStyle(color: kRed));
          if (!snap.hasData) return Center(child: CircularProgressIndicator(color: kAccent));
          final docs = [...snap.data!.docs];
          // নতুনরা ওপরে
          docs.sort((a, b) {
            final ta = a.data()['createdAt'], tb = b.data()['createdAt'];
            if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
            return 0;
          });
          if (docs.isEmpty) return Text(empty, style: TextStyle(fontSize: 16, color: kMuted));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('মোট ${docs.length}$unit', 'Total ${docs.length}$unit'), style: TextStyle(fontSize: 14, color: kMuted)),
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
  Widget build(BuildContext context) => LiveList(
    query: _db.collection('users').limit(500),
    empty: t('এখনো কেউ অ্যাকাউন্ট খোলেননি', 'Nobody has opened an account yet'),
    row: (d) => PersonRow(d.data()),
  );
}
