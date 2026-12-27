import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_ride_page.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// ধাপ ৬: রাইড শেষে যাত্রী বা চালকের অভিযোগ। কারণের নামগুলো দুই অ্যাপের মতোই (shared/lib/src/complaint.dart)।

String complaintKind(Object? k) => switch (k) {
  'overcharge' => t('বেশি ভাড়া চেয়েছেন', 'Asked for more fare'),
  'behaviour' => t('খারাপ ব্যবহার', 'Bad behaviour'),
  'unsafe' => t('বিপজ্জনক চালানো', 'Unsafe driving'),
  'lostItem' => t('জিনিস ফেলে গেছে', 'Left something behind'),
  'notPaid' => t('ভাড়া দেননি', 'Did not pay the fare'),
  'wrongPlace' => t('ভুল জায়গা দেওয়া', 'Wrong place given'),
  _ => t('অন্য কিছু', 'Something else'),
};

class ComplaintList extends StatefulWidget {
  const ComplaintList({super.key});

  @override
  State<ComplaintList> createState() => _ComplaintListState();
}

class _ComplaintListState extends State<ComplaintList> {
  final _db = FirebaseFirestore.instance;
  late final _all = _db.collection('complaints').orderBy('createdAt', descending: true).limit(200).snapshots();
  final _rides = <String, Future<DocumentSnapshot<Data>>>{};

  Future<void> _set(DocumentReference<Data> ref, bool solved) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.update({
        'status': solved ? 'solved' : 'new',
        'solvedAt': solved ? FieldValue.serverTimestamp() : FieldValue.delete(),
      });
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t('রাখা যায়নি, আবার চেষ্টা করুন', 'Could not save, try again'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Data>>(
      stream: _all,
      builder: (context, snap) {
        if (snap.hasError) return Panel(child: Text(t('অভিযোগ পড়া যায়নি', 'Could not load the complaints'), style: TextStyle(color: kRed)));
        if (!snap.hasData) return Center(child: CircularProgressIndicator(color: kAccent));
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return Panel(child: Text(t('এখনো কোনো অভিযোগ আসেনি', 'No complaints yet'), style: TextStyle(fontSize: 16, color: kMuted)));
        }
        // নতুনগুলো আগে, মেটানোগুলো পরে
        final sorted = [
          ...docs.where((d) => d.data()['status'] != 'solved'),
          ...docs.where((d) => d.data()['status'] == 'solved'),
        ];
        return Column(
          children: [
            for (final d in sorted)
              Padding(
                key: ValueKey(d.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: FutureBuilder<DocumentSnapshot<Data>>(
                  future: _rides['${d.data()['rideId']}'] ??= _db.doc('rides/${d.data()['rideId']}').get(),
                  builder: (context, ride) => ComplaintCard(
                    d.data(),
                    ride: ride.data?.data(),
                    onRide: () => openRide(context, _db.doc('rides/${d.data()['rideId']}')),
                    onSolved: (v) => _set(d.reference, v),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ComplaintCard extends StatelessWidget {
  const ComplaintCard(this.c, {super.key, this.ride, required this.onRide, required this.onSolved});
  final Data c;
  final Data? ride;
  final VoidCallback onRide;
  final ValueChanged<bool> onSolved;

  @override
  Widget build(BuildContext context) {
    final solved = c['status'] == 'solved', byDriver = c['by'] == 'driver';
    final rider = t('যাত্রী ${ride?['riderName'] ?? ''} (${phoneText(ride?['riderPhone'])})', 'Rider ${ride?['riderName'] ?? ''} (${phoneText(ride?['riderPhone'])})');
    final driver = t('চালক ${ride?['driverName'] ?? ''} (${phoneText(ride?['driverPhone'])})', 'Driver ${ride?['driverName'] ?? ''} (${phoneText(ride?['driverPhone'])})');
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(complaintKind(c['kind']),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              ),
              Text(solved ? t('মিটেছে', 'Solved') : t('নতুন', 'New'),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: solved ? kAccent : kRed)),
            ],
          ),
          Text(dayClock(timeOf(c['createdAt'])), style: TextStyle(fontSize: 13, color: kMuted)),
          if ('${c['text'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 8),
            SelectableText('${c['text']}', style: TextStyle(fontSize: 16, height: 1.5, color: kInk)),
          ],
          const SizedBox(height: 8),
          if (ride != null)
            SelectableText(
              t('জানিয়েছেন: ${byDriver ? driver : rider}\nযার বিরুদ্ধে: ${byDriver ? rider : driver}', 'Reported by: ${byDriver ? driver : rider}\nAgainst: ${byDriver ? rider : driver}'),
              style: TextStyle(fontSize: 14, height: 1.5, color: kMuted),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), foregroundColor: kAccent),
                onPressed: onRide,
                icon: const Icon(Icons.route_outlined, size: 20),
                label: Text(t('রাইড ও পথ দেখুন', 'See the ride and route')),
              ),
              if (solved)
                TextButton(onPressed: () => onSolved(false), child: Text(t('আবার খুলুন', 'Open again')))
              else
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 44)),
                  onPressed: () => onSolved(true),
                  child: Text(t('মিটে গেছে', 'Mark as solved')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
