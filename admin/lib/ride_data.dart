import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import 'words.dart';

// ধাপ ৬: রাইডের তথ্য থেকে হিসাব। এখানে সার্ভারের কাজ নেই, তাই সহজে পরীক্ষা করা যায়।

typedef Data = Map<String, dynamic>;

/// সংখ্যা প্যানেলের ভাষায়: বাংলা হলে 24 → ২৪, English হলে 24
String bn(Object? n) => english.value ? '$n' : '$n'.replaceAllMapped(RegExp('[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

/// বাংলা সংখ্যা ইংরেজিতে (ফোন নম্বর খোঁজার জন্য)
String ascii(String s) => s.replaceAllMapped(RegExp('[০-৯]'), (m) => '${'০১২৩৪৫৬৭৮৯'.indexOf(m[0]!)}');

/// ৳১২,৩৪,৫৬৭ (বাংলাদেশি নিয়মে কমা)
String taka(num n) {
  final s = n.round().toString();
  if (s.length <= 3) return '৳${bn(s)}';
  final head = s.substring(0, s.length - 3).replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
  return '৳${bn('$head,${s.substring(s.length - 3)}')}';
}

DateTime? timeOf(Object? t) => t is Timestamp ? t.toDate() : null;

String clock(DateTime? d) => d == null ? '—' : bn('${d.hour}:${d.minute.toString().padLeft(2, '0')}');

String dayClock(DateTime? d) => d == null ? '' : '${bn('${d.day}/${d.month}/${d.year}')}, ${clock(d)}';

DateTime dayStart(DateTime d, [int back = 0]) => DateTime(d.year, d.month, d.day - back);

LatLng? pointOf(Object? g) => g is GeoPoint ? LatLng(g.latitude, g.longitude) : null;

// placed আর cooking শুধু দোকানের অর্ডারে: দোকানের উত্তরের অপেক্ষা, আর তৈরি হচ্ছে।
// priced শুধু ওষুধে: ফার্মেসি দাম জানিয়েছে, ক্রেতার উত্তরের অপেক্ষা।
const activeStatuses = ['placed', 'priced', 'cooking', 'searching', 'accepted', 'arrived', 'riding'];
bool isActive(Data r) => activeStatuses.contains(r['status']);

/// অস্বাভাবিক দেরি: ১০ মিনিটের বেশি চালক খোঁজা বা দোকানের উত্তর নেই, বা ৩ ঘণ্টার বেশি শেষ না হওয়া
bool isStuck(Data r, DateTime now) {
  // দোকানের অর্ডারে চালক খোঁজা শুরু হয় তৈরি হওয়ার পর
  final made = r['status'] == 'searching' ? timeOf(r['readyAt']) ?? timeOf(r['createdAt']) : timeOf(r['createdAt']);
  if (made == null || !isActive(r)) return false;
  return now.difference(made) > (const ['searching', 'placed', 'priced'].contains(r['status']) ? const Duration(minutes: 10) : const Duration(hours: 3));
}

/// কোন গাড়ি: 'bike', 'auto' বা 'car'। আগের তথ্যে না থাকলে বাইক।
String vehicleOf(Object? v) => v == 'auto' || v == 'car' ? '$v' : 'bike';

String vehicleName(String v) => switch (v) {
  'auto' => t('অটো', 'Auto'),
  'car' => t('কার', 'Car'),
  _ => t('বাইক', 'Bike'),
};

/// নাম, ফোন, বাইকের নম্বর বা জায়গার নামে খোঁজা
bool rideMatches(Data r, String text) {
  final q = ascii(text.trim().toLowerCase()).replaceAll('-', '');
  if (q.isEmpty) return true;
  final p = parcelOf(r);
  return [for (final k in const ['riderName', 'riderPhone', 'driverName', 'driverPhone', 'driverPlate', 'pickupName', 'dropName']) r[k],
    ...?p?.values,
    for (final i in [...orderItems(r), ...errandItems(r)]) i['name'],
  ]
      .any((v) => ascii('${v ?? ''}'.toLowerCase()).replaceAll('-', '').contains(q));
}

/// পার্সেলের তথ্য: what, kg, toName, toPhone। সাধারণ রাইডে null।
Map<String, dynamic>? parcelOf(Data r) => r['parcel'] is Map ? Map<String, dynamic>.from(r['parcel'] as Map) : null;

/// দোকানের অর্ডার: name, phone, items, goods। অন্য রাইডে null।
Data? orderOf(Data r) => r['shopId'] != null && r['order'] is Map ? Data.from(r['order'] as Map) : null;

List<Data> orderItems(Data r) {
  final items = orderOf(r)?['items'];
  return [for (final i in (items is List ? items : const [])) if (i is Map) Data.from(i)];
}

/// লিস্ট দিয়ে বাজার: items, limit, fee। কেনার পর রাইডে bill (০ = পাওয়া যায়নি) আর goods থাকে।
Data? errandOf(Data r) => r['errand'] is Map ? Data.from(r['errand'] as Map) : null;

/// name, qty আর price (কেনার আগে null)
List<Data> errandItems(Data r) {
  final items = errandOf(r)?['items'], bill = r['bill'];
  return [
    for (final (n, i) in (items is List ? items : const []).indexed)
      if (i is Map) {...Data.from(i), 'price': bill is List && n < bill.length ? bill[n] : null},
  ];
}

String errandLine(Data i) => '${i['qty'] ?? ''}'.isEmpty ? '${i['name']}' : '${i['name']}, ${i['qty']}';

/// জিনিসের দাম (দোকানের অর্ডার বা কেনা বাজার), অন্য রাইডে ০
int goodsOf(Data r) => ((orderOf(r) ?? (errandOf(r) == null ? null : r))?['goods'] as num? ?? 0).toInt();

/// যাত্রী হাতে যত দেন (প্রোমোর ছাড় বাদে, দোকানের অর্ডারে জিনিসের দামসহ)
int paidOf(Data r) => (r['fare'] as num? ?? 0).toInt() - (r['discount'] as num? ?? 0).toInt() + goodsOf(r);

/// একটা দোকানের শেষ হওয়া অর্ডার, বিক্রি আর কমিশন
({int done, int goods, int cut}) shopSums(Iterable<Data> all) {
  final done = all.where((r) => r['status'] == 'done');
  return (
    done: done.length,
    goods: done.fold(0, (a, r) => a + goodsOf(r)),
    cut: done.fold(0, (a, r) => a + (r['shopCut'] as num? ?? 0).toInt()),
  );
}

/// ওষুধের অর্ডার। নাম আর প্রেসক্রিপশন থাকে আলাদা জায়গায় (rides/{id}/medicine)।
bool isMedicine(Data r) => r['med'] == true;

/// 'medicine', 'errand', 'shop', 'parcel' বা 'ride'
String serviceOf(Data r) => isMedicine(r) ? 'medicine' : errandOf(r) != null ? 'errand' : orderOf(r) != null ? 'shop' : (parcelOf(r) != null ? 'parcel' : 'ride');

/// শেষ হওয়া অর্ডারের সংখ্যা, লেনদেন আর কমিশনের যোগফল
({int done, int money, int commission}) orderSums(Iterable<Data> all) {
  final done = all.where((r) => r['status'] == 'done');
  return (
    done: done.length,
    money: done.fold(0, (a, r) => a + paidOf(r)),
    commission: done.fold(0, (a, r) => a + (r['commission'] as num? ?? 0).toInt()),
  );
}

/// কয়েক দিনের রাইডের যোগফল
class RideSums {
  RideSums(Iterable<Data> rides) {
    final perDriver = <String, (String, int)>{};
    for (final r in rides) {
      total++;
      if (r['status'] == 'cancelled') cancelled++;
      if (r['status'] != 'done') continue;
      done++;
      fare += (r['fare'] as num? ?? 0).toInt();
      final id = '${r['driverId']}';
      perDriver[id] = ('${r['driverName'] ?? ''}', (perDriver[id]?.$2 ?? 0) + 1);
    }
    for (final d in perDriver.values) {
      if (d.$2 > (best?.$2 ?? 0)) best = d;
    }
  }
  int total = 0, done = 0, cancelled = 0, fare = 0;

  /// সবচেয়ে বেশি রাইড শেষ করা চালক: নাম আর সংখ্যা
  (String, int)? best;
}

/// শেষ [days] দিনে কত রাইড শেষ হয়েছে, পুরোনো দিন আগে
List<(DateTime, int)> donePerDay(Iterable<Data> rides, int days, DateTime now) => [
  for (var i = days - 1; i >= 0; i--)
    (
      dayStart(now, i),
      rides.where((r) {
        final t = timeOf(r['createdAt']);
        return r['status'] == 'done' && t != null && dayStart(t) == dayStart(now, i);
      }).length,
    ),
];

/// চালকের অ্যাপের জমা রাখা পথ পড়া। লেখার নিয়ম: shared/lib/src/track.dart
List<LatLng> decodeLine(String line) {
  final out = <LatLng>[];
  var i = 0, lat = 0, lng = 0;
  int? next() {
    var v = 0, unit = 1;
    while (i < line.length) {
      final b = line.codeUnitAt(i++) - 63;
      v += (b % 32) * unit;
      unit *= 32;
      if (b < 32) return v.isOdd ? -(v + 1) ~/ 2 : v ~/ 2;
    }
    return null;
  }

  while (i < line.length) {
    final a = next(), b = next();
    if (a == null || b == null) break;
    out.add(LatLng((lat += a) / 1e5, (lng += b) / 1e5));
  }
  return out;
}

double lineKm(List<LatLng> p) {
  var m = 0.0;
  for (var i = 1; i < p.length; i++) {
    m += const Distance().as(LengthUnit.Meter, p[i - 1], p[i]);
  }
  return m / 1000;
}
