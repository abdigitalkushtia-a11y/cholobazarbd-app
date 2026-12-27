import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_errand.dart';
import 'colors.dart';
import 'ride_data.dart';
import 'words.dart';

// একটা ওষুধের অর্ডারের নাম, দাম আর প্রেসক্রিপশন (rides/{id}/medicine/list আর …/rx)

Future<Data?> loadMedicine(DocumentReference<Data> ride) async =>
    (await ride.collection('medicine').doc('list').get()).data();

Future<Uint8List?> loadPrescription(DocumentReference<Data> ride) async =>
    ((await ride.collection('medicine').doc('rx').get()).data()?['data'] as Blob?)?.bytes;

class MedicineFacts extends StatefulWidget {
  const MedicineFacts({super.key, required this.list, required this.photo});
  final Future<Data?> Function() list;
  final Future<Uint8List?> Function() photo;

  @override
  State<MedicineFacts> createState() => _MedicineFactsState();
}

class _MedicineFactsState extends State<MedicineFacts> {
  late Future<Data?> list = widget.list();

  String _line(Data i) {
    final n = i['price'] as num?;
    return '${errandLine(i)}${n == null ? '' : n > 0 ? ' = ${taka(n)}' : t(' (নেই)', ' (not available)')}';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Data?>(
    future: list,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) {
        return Padding(padding: const EdgeInsets.all(12), child: LinearProgressIndicator(color: kAccent));
      }
      if (s.data == null) {
        return Row(children: [
          Expanded(child: Text(t('ওষুধের তালিকা আনা যায়নি', 'Could not load the medicine list'), style: TextStyle(color: kRed))),
          TextButton(
            onPressed: () => setState(() {
              list = widget.list();
            }),
            child: Text(t('আবার চেষ্টা করুন', 'Try again')),
          ),
        ]);
      }
      final items = s.data!['items'];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('ওষুধ', 'Medicines'), style: TextStyle(fontSize: 14, color: kMuted)),
          for (final i in (items is List ? items : const []))
            if (i is Map)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(_line(Data.from(i)), style: TextStyle(fontSize: 15, color: kInk)),
              ),
          if (s.data!['rx'] == true)
            BillPhoto(widget.photo, label: t('প্রেসক্রিপশন দেখুন', 'See the prescription')),
        ],
      );
    },
  );
}
