/// পার্সেল (ধাপ ৮-এর আগে যোগ করা সেবা)। পার্সেলও রাইডের মতোই চলে, শুধু সাথে এই তথ্য থাকে।
class Parcel {
  const Parcel({required this.what, required this.kg, required this.toName, required this.toPhone});

  /// কী জিনিস, যেমন "কাগজপত্র"
  final String what;

  /// সর্বোচ্চ কত কেজি, [parcelWeights]-এর একটা
  final int kg;

  /// প্রাপক
  final String toName, toPhone;

  Map<String, Object> toMap() => {'what': what, 'kg': kg, 'toName': toName, 'toPhone': toPhone};

  static Parcel? from(Object? v) => v is Map
      ? Parcel(what: '${v['what']}', kg: (v['kg'] as num).toInt(), toName: '${v['toName']}', toPhone: '${v['toPhone']}')
      : null;
}

const parcelWeights = [1, 5, 10];

/// পার্সেলের চার্জ = বাইকের ভাড়া + ওজনের বাড়তি টাকা। অ্যাডমিন বদলাতে পারেন (settings/parcel)।
/// শুরুর মান firestore.rules আর অ্যাডমিন প্যানেলেও একই রাখতে হবে।
class ParcelRules {
  const ParcelRules({this.on = true, this.extra5 = 20, this.extra10 = 50});
  factory ParcelRules.from(Map<String, dynamic>? d) => d == null
      ? const ParcelRules()
      : ParcelRules(on: d['on'] == true, extra5: (d['extra5'] as num).toInt(), extra10: (d['extra10'] as num).toInt());

  /// অ্যাডমিন পার্সেল সেবা চালু রেখেছেন কি না
  final bool on;
  final int extra5, extra10;

  int extra(int kg) => switch (kg) {
    1 => 0,
    5 => extra5,
    _ => extra10,
  };
}
