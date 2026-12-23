import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_ride_page.dart';
import 'colors.dart';
import 'ride_data.dart';

// ধাপ ৬: রাইড শেষে যাত্রী বা চালকের অভিযোগ। কারণের নামগুলো দুই অ্যাপের মতোই (shared/lib/src/complaint.dart)।

String complaintKind(Object? k) => switch (k) {
  'overcharge' => 'বেশি ভাড়া চেয়েছেন',
  'behaviour' => 'খারাপ ব্যবহার',
  'unsafe' => 'বিপজ্জনক চালানো',
  'lostItem' => 'জিনিস ফেলে গেছে',
  'notPaid' => 'ভাড়া দেননি',
  'wrongPlace' => 'ভুল জায়গা দেওয়া',
  _ => 'অন্য কিছু',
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
      messenger.showSnackBar(const SnackBar(content: Text('রাখা যায়নি, আবার চেষ্টা করুন')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Data>>(
      stream: _all,
      builder: (context, snap) {
        if (snap.hasError) return const Panel(child: Text('অভিযোগ পড়া যায়নি', style: TextStyle(color: kRed)));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: kGreen));
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Panel(child: Text('এখনো কোনো অভিযোগ আসেনি', style: TextStyle(fontSize: 16, color: kMuted)));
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
    final rider = 'যাত্রী ${ride?['riderName'] ?? ''} (${phoneText(ride?['riderPhone'])})';
    final driver = 'চালক ${ride?['driverName'] ?? ''} (${phoneText(ride?['driverPhone'])})';
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(complaintKind(c['kind']),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
              ),
              Text(solved ? 'মিটেছে' : 'নতুন',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: solved ? kGreen : kRed)),
            ],
          ),
          Text(dayClock(timeOf(c['createdAt'])), style: const TextStyle(fontSize: 13, color: kMuted)),
          if ('${c['text'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 8),
            SelectableText('${c['text']}', style: const TextStyle(fontSize: 16, height: 1.5, color: kInk)),
          ],
          const SizedBox(height: 8),
          if (ride != null)
            SelectableText(
              'জানিয়েছেন: ${byDriver ? driver : rider}\nযার বিরুদ্ধে: ${byDriver ? rider : driver}',
              style: const TextStyle(fontSize: 14, height: 1.5, color: kMuted),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), foregroundColor: kGreen),
                onPressed: onRide,
                icon: const Icon(Icons.route_outlined, size: 20),
                label: const Text('রাইড ও পথ দেখুন'),
              ),
              if (solved)
                TextButton(onPressed: () => onSolved(false), child: const Text('আবার খুলুন'))
              else
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(0, 44)),
                  onPressed: () => onSolved(true),
                  child: const Text('মিটে গেছে'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
