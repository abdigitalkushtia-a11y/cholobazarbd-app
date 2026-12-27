import 'dart:typed_data';

import 'orders.dart';

// ওষুধের অর্ডার। দোকানের অর্ডারের মতোই চলে (rides-এর একটা ডকুমেন্ট, সাথে med: true), তবে দাম বসায় ফার্মেসি:
// placed (ফার্মেসি দেখবে) → priced (ক্রেতা দাম দেখবেন) → cooking (প্যাকেট তৈরি) → searching …
//
// ওষুধের নাম আর প্রেসক্রিপশন থাকে আলাদা ডকুমেন্টে (rides/{id}/medicine/list আর …/rx), রাইডের ভেতরে নয়,
// কারণ রাইডের ডকুমেন্ট চালকও পড়েন। ওগুলো দেখেন শুধু ক্রেতা, অর্ডার চলা পর্যন্ত ওই ফার্মেসি, আর অ্যাডমিন।

class MedicineItem {
  const MedicineItem(this.name, this.qty, [this.price]);
  final String name, qty;

  /// null = ফার্মেসি এখনো দাম বসায়নি, ০ = ফার্মেসিতে নেই
  final int? price;
  String get line => qty.isEmpty ? name : '$name, $qty';

  Map<String, Object> toMap() => {'name': name, 'qty': qty, 'price': ?price};
}

class MedicineList {
  const MedicineList({this.items = const [], this.rx = false});
  final List<MedicineItem> items;

  /// প্রেসক্রিপশনের ছবি আছে কি না
  final bool rx;
  int get goods => items.fold(0, (a, i) => a + (i.price ?? 0));

  /// উল্টোপাল্টা তথ্য এলেও যেন অ্যাপ আটকে না যায়
  factory MedicineList.from(Map<String, dynamic>? d) => MedicineList(
    rx: d?['rx'] == true,
    items: [
      for (final i in (d?['items'] is List ? d!['items'] as List : const []))
        if (i is Map)
          MedicineItem('${i['name'] ?? '?'}', '${i['qty'] ?? ''}', i['price'] is num ? (i['price'] as num).toInt() : null),
    ],
  );
}

/// ক্রেতা যা পাঠান: নাম লেখা, প্রেসক্রিপশনের ছবি, বা দুটোই
class MedicineAsk {
  const MedicineAsk({this.items = const [], this.photo});
  final List<MedicineItem> items;
  final Uint8List? photo;
}

/// ক্রেতা কয়টা নাম লিখতে পারেন, আর ফার্মেসি মিলিয়ে সর্বোচ্চ কয়টা (firestore.rules-এও একই)
const maxMedicineAsk = 20, maxMedicineItems = 30;

/// ফার্মেসি কেন দিতে পারছে না (firestore.rules-এও একই নাম)
const medicineReasons = ['needRx', 'unclear', 'noStock'];

/// ওষুধের নিয়ম (settings/medicine)। অ্যাডমিন চালু না করা পর্যন্ত বন্ধ।
/// শুরুর মান firestore.rules আর অ্যাডমিন প্যানেলেও একই রাখতে হবে।
ShopRules medicineRulesFrom(Map<String, dynamic>? d) => d == null ? const ShopRules(on: false) : ShopRules.from(d);
