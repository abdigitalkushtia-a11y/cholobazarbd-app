import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:latlong2/latlong.dart';

import 'auth.dart';
import 'complaint.dart';
import 'errand.dart';
import 'geo.dart';
import 'medicine.dart';
import 'money.dart';
import 'orders.dart';
import 'app_rules.dart';
import 'parcel.dart';
import 'vehicles.dart';

/// ভাড়ার রেট। অ্যাডমিন প্যানেল থেকে বদলানো যায় (বাইক settings/fare, অটো settings/auto, কার settings/car)।
/// অটো আর কার অ্যাডমিন চালু না করা পর্যন্ত বন্ধ। বাইকে অ্যাডমিন কিছু না বসালে নিচের শুরুর রেট। এই সংখ্যাগুলো firestore.rules আর অ্যাডমিন প্যানেলেও একই রাখতে হবে।
class FareRates {
  const FareRates({this.base = 22, this.perKm = 10, this.perMin = 1});
  final num base;
  final num perKm;
  final num perMin;

  /// [extra] = পার্সেলের ওজনের বাড়তি টাকা
  FareQuote quote(RouteInfo r, {int extra = 0}) =>
      FareQuote(base.round(), (perKm * r.km).round(), (perMin * r.minutes).round(), this, extra: extra);
}

/// ভাড়া = বেস + কিমির অংশ + মিনিটের অংশ
class FareQuote {
  const FareQuote(this.base, this.kmPart, this.minPart, this.rates, {this.extra = 0});
  final int base;
  final int kmPart;
  final int minPart;
  final FareRates rates;
  final int extra;
  int get total => base + kmPart + minPart + extra;
}

/// রাইডের অবস্থা (firestore.rules-এও একই নাম)।
/// placed (দোকানের উত্তরের অপেক্ষা) আর cooking (দোকান তৈরি করছে) শুধু দোকানের অর্ডারে,
/// আর priced (ফার্মেসি দাম জানিয়েছে, ক্রেতার উত্তরের অপেক্ষা) শুধু ওষুধের অর্ডারে।
enum RideStatus { placed, priced, cooking, searching, accepted, arrived, riding, done, cancelled }

/// শেষ হওয়া রাইডের মাস, যেমন 2026-12
String monthKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

const activeRideStatuses = ['placed', 'priced', 'cooking', 'searching', 'accepted', 'arrived', 'riding'];

/// জমা দেওয়া একটা রাইড
class BookedRide {
  const BookedRide({
    required this.id,
    required this.pickup,
    required this.drop,
    required this.km,
    required this.minutes,
    required this.fare,
    this.status = RideStatus.searching,
    this.riderId = '',
    this.riderName = '',
    this.riderPhone = '',
    this.driverId = '',
    this.driverName = '',
    this.driverPhone = '',
    this.driverPlate = '',
    this.driverModel = '',
    this.vehicle = 'bike',
    this.offerTo = '',
    this.tried = const [],
    this.cancelledBy = '',
    this.cancelWhy = '',
    this.createdAt,
    this.offerAt,
    this.arrivedAt,
    this.endedAt,
    this.driverStars,
    this.riderStars,
    this.promo = '',
    this.discount = 0,
    this.commission,
    this.parcel,
    this.order,
    this.errand,
  });
  final String id;
  final Place pickup;
  final Place drop;
  final num km;
  final int minutes;
  final int fare;
  final RideStatus status;
  final String riderId, riderName, riderPhone;
  final String driverId, driverName, driverPhone, driverPlate;

  /// গাড়ির মডেল ও রং, আগের রাইডে খালি
  final String driverModel;

  /// [vehicleIds]-এর একটা
  final String vehicle;

  /// এখন যে চালককে জিজ্ঞেস করা হচ্ছে। খালি = কেউ না, বা চালক বাদ দিয়েছেন
  final String offerTo;

  /// যাদের জিজ্ঞেস করা হয়েছে
  final List<String> tried;

  /// 'rider', 'noShow' (যাত্রী আসেননি), 'admin', 'shop' (দোকান বাদ দিয়েছে) বা 'returned' (ক্রেতাকে পাওয়া যায়নি, জিনিস দোকানে ফেরত)
  final String cancelledBy;

  /// ফার্মেসি কেন দিতে পারেনি ([medicineReasons]), না বললে খালি
  final String cancelWhy;
  final DateTime? createdAt, offerAt, arrivedAt, endedAt;

  /// চালক যে তারা পেয়েছেন, আর যাত্রী যে তারা পেয়েছেন
  final int? driverStars, riderStars;

  /// প্রোমো কোড আর ছাড়ের টাকা
  final String promo;
  final int discount;

  /// রাইড শেষে বসা কমিশন। null = রাইড শেষ হয়নি, বা কমিশন চালুর আগের রাইড।
  final int? commission;

  /// null = সাধারণ রাইড
  final Parcel? parcel;

  /// null = দোকানের অর্ডার নয়
  final ShopOrder? order;

  /// null = লিস্ট দিয়ে বাজার নয়
  final Errand? errand;

  /// জিনিসের দাম (দোকানের অর্ডার বা কেনা বাজার), রাইডে ০
  int get goods => order?.goods ?? errand?.goods ?? 0;

  /// যাত্রী হাতে যত দেবেন, জিনিসের দামসহ
  int get toPay => fare - discount + goods;

  /// পিন লাগে শেষে, ক্রেতার হাতে জিনিস দেওয়ার সময় (রাইড আর পার্সেলে শুরুতে)
  bool get pinAtEnd => order != null || errand != null;

  /// দোকানের অর্ডার ক্রেতা এখন বাতিল করতে পারেন কি না: দোকান নেওয়ার আগে, বা [orderPatience] পার হলেও চালক না পেলে
  /// লিস্টের বাজার বাতিল করা যায় চালক বাজারে পৌঁছানোর আগে পর্যন্ত, তারপর তিনি নিজের টাকায় কেনা শুরু করেন
  bool get buyerCanCancel => switch (status) {
    RideStatus.searching || RideStatus.accepted when errand != null => true,
    RideStatus.placed || RideStatus.priced => true,
    RideStatus.cooking || RideStatus.searching =>
      createdAt != null && DateTime.now().difference(createdAt!) > orderPatience,
    _ => false,
  };

  factory BookedRide.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    Place place(String k) {
      final g = d[k] as GeoPoint;
      return Place(LatLng(g.latitude, g.longitude), '${d['${k}Name']}');
    }

    String text(String k) => '${d[k] ?? ''}';
    DateTime? time(String k) => (d[k] as Timestamp?)?.toDate();
    return BookedRide(
      id: doc.id,
      pickup: place('pickup'),
      drop: place('drop'),
      km: d['km'] as num,
      minutes: (d['minutes'] as num).toInt(),
      fare: (d['fare'] as num).toInt(),
      status: RideStatus.values.asNameMap()[d['status']] ?? RideStatus.cancelled,
      riderId: text('riderId'),
      riderName: text('riderName'),
      riderPhone: text('riderPhone'),
      driverId: text('driverId'),
      driverName: text('driverName'),
      driverPhone: text('driverPhone'),
      driverPlate: text('driverPlate'),
      driverModel: text('driverModel'),
      vehicle: vehicleFrom(d['vehicle']),
      offerTo: text('offerTo'),
      tried: [for (final t in (d['tried'] as List? ?? const [])) '$t'],
      cancelledBy: text('cancelledBy'),
      cancelWhy: text('cancelWhy'),
      createdAt: time('createdAt'),
      offerAt: time('offerAt'),
      arrivedAt: time('arrivedAt'),
      endedAt: time('endedAt'),
      driverStars: (d['driverStars'] as num?)?.toInt(),
      riderStars: (d['riderStars'] as num?)?.toInt(),
      promo: text('promo'),
      discount: (d['discount'] as num? ?? 0).toInt(),
      commission: (d['commission'] as num?)?.toInt(),
      parcel: Parcel.from(d['parcel']),
      order: ShopOrder.from(d),
      errand: Errand.from(d),
    );
  }

  /// পরীক্ষা আর ডেমোর জন্য
  BookedRide copyWith({
    RideStatus? status,
    String? driverId,
    String? driverName,
    String? driverPhone,
    String? driverPlate,
    String? driverModel,
    String? offerTo,
    List<String>? tried,
    String? cancelledBy,
    DateTime? offerAt,
    DateTime? arrivedAt,
    DateTime? endedAt,
    int? discount,
    int? commission,
    Errand? errand,
    ShopOrder? order,
    String? cancelWhy,
  }) => BookedRide(
    id: id,
    pickup: pickup,
    drop: drop,
    km: km,
    minutes: minutes,
    fare: fare,
    riderId: riderId,
    riderName: riderName,
    riderPhone: riderPhone,
    createdAt: createdAt,
    offerAt: offerAt ?? this.offerAt,
    driverStars: driverStars,
    riderStars: riderStars,
    promo: promo,
    discount: discount ?? this.discount,
    commission: commission ?? this.commission,
    parcel: parcel,
    order: order ?? this.order,
    cancelWhy: cancelWhy ?? this.cancelWhy,
    errand: errand ?? this.errand,
    status: status ?? this.status,
    driverId: driverId ?? this.driverId,
    driverName: driverName ?? this.driverName,
    driverPhone: driverPhone ?? this.driverPhone,
    driverPlate: driverPlate ?? this.driverPlate,
    driverModel: driverModel ?? this.driverModel,
    vehicle: vehicle,
    offerTo: offerTo ?? this.offerTo,
    tried: tried ?? this.tried,
    cancelledBy: cancelledBy ?? this.cancelledBy,
    arrivedAt: arrivedAt ?? this.arrivedAt,
    endedAt: endedAt ?? this.endedAt,
  );
}

/// চালক রিকোয়েস্ট গ্রহণের জন্য কত সেকেন্ড পাবেন
int get requestSeconds => AppRules.now.seconds;

/// যাত্রীর অ্যাপ এর পর পরের চালকের কাছে যায় (নেটের দেরির জন্য ৩ সেকেন্ড বেশি)
Duration get offerWait => Duration(seconds: requestSeconds + 3);

/// কত দূরের চালককে জিজ্ঞেস করা হবে (মিটার, সোজা পথে)
double get searchRadius => AppRules.now.radius * 1000.0;

/// সোজা পথের মিটার থেকে আনুমানিক মিনিট: রাস্তা ১.৩ গুণ, শহরে ঘণ্টায় ২০ কিমি।
/// প্রতিবার রুটের সার্ভারে না গিয়ে হিসাব, যাতে ফ্রি সীমা শেষ না হয়।
int etaMinutes(double meters) => max(1, (meters * 1.3 / 333).ceil());
double etaKm(double meters) => max(0.1, (meters * 1.3 / 100).round() / 10);

/// রাইডের কতটা বাকি: ০ (পৌঁছে গেছে) থেকে ১ (শুরু)
double partLeft(BookedRide r, LatLng? at) {
  if (at == null) return 1;
  final all = metersBetween(r.pickup.point, r.drop.point);
  return all < 1 ? 0 : (metersBetween(at, r.drop.point) / all).clamp(0.0, 1.0);
}

/// তারার গড়, যেমন 4.8। এখনো কেউ রেটিং না দিলে null।
double? ratingOf(Map<String, dynamic>? d) {
  final n = (d?['count'] as num?) ?? 0;
  return n == 0 ? null : ((d!['sum'] as num) / n * 10).round() / 10;
}

/// রেটিং জমা: রাইডে তারা আর মানুষটার যোগফল, দুটো একসাথে
Future<void> saveStars(FirebaseFirestore db, String rideId, String field, String toUid, int stars) =>
    db.runTransaction((tx) async {
      final sum = db.doc('ratings/$toUid');
      final old = (await tx.get(sum)).data();
      tx.update(db.doc('rides/$rideId'), {field: stars});
      tx.set(sum, {
        'sum': ((old?['sum'] as num?) ?? 0) + stars,
        'count': ((old?['count'] as num?) ?? 0) + 1,
        'rideId': rideId,
      });
    }, timeout: const Duration(seconds: 15));

/// লাইভ লোকেশনের ডাটাবেস
FirebaseDatabase liveDatabase() => FirebaseDatabase.instanceFor(
  app: Firebase.app(),
  databaseURL: 'https://${Firebase.app().options.projectId}-default-rtdb.asia-southeast1.firebasedatabase.app',
);

LatLng? spotFrom(Object? v) =>
    v is Map && v['lat'] is num && v['lng'] is num
        ? LatLng((v['lat'] as num).toDouble(), (v['lng'] as num).toDouble())
        : null;

/// ভাড়ার রেট বদলে গেছে, তাই সার্ভার পুরোনো ভাড়া নেয়নি
class FareChanged implements Exception {}

abstract class RideStore {
  factory RideStore.auto() => Firebase.apps.isNotEmpty ? FirebaseRideStore() : DemoRideStore();

  /// true = আসল বুকিং Firebase-এ জমা হয়
  bool get live;
  Future<FareRates> rates();

  /// যেসব গাড়ি এখন চালু, আর তাদের রেট
  Future<Map<String, FareRates>> vehicleRates();

  /// অ্যাডমিনের বসানো নিয়ম, বদলালে সাথে সাথে নতুনটা
  Stream<AppRules> appRules();

  /// চালক খোঁজা চলছে এমন রাইড (অ্যাপ বন্ধ করে খুললে ফিরিয়ে আনতে)
  Future<BookedRide?> active(Profile rider);
  Future<BookedRide> book(
    Profile rider,
    Place pickup,
    Place drop,
    RouteInfo route,
    FareQuote quote, {
    Promo? promo,
    Parcel? parcel,
    ShopOrder? order,
    Errand? errand,
    MedicineAsk? medicine,
    String vehicle = 'bike',
  });

  // ---------- ওষুধ ----------
  Future<ShopRules> medicineRules();

  /// ওষুধের নাম আর ফার্মেসির বসানো দাম
  Future<MedicineList> medicineList(String id);

  /// প্রেসক্রিপশনের ছবি, না থাকলে null
  Future<Uint8List?> prescription(String id);

  /// ফার্মেসি দাম জানাল
  Future<void> priceMedicine(String id, List<MedicineItem> items);

  /// ক্রেতা দাম মেনে নিলেন
  Future<void> confirmMedicine(String id);

  /// লিস্ট দিয়ে বাজার চালু কি না, সীমা আর চার্জ
  Future<ErrandRules> errandRules();

  /// চালকের তোলা জিনিসের ছবি, না থাকলে null
  Future<Uint8List?> billPhoto(String id);

  // ---------- দোকানের অর্ডার ----------
  Future<ShopRules> shopRules();

  /// এই দোকানের চলতি সব অর্ডার, পুরোনোটা আগে
  Stream<List<BookedRide>> shopOrders(String uid);

  /// দোকান অর্ডার নিল, তৈরি শুরু
  Future<void> shopAccept(BookedRide r);

  /// তৈরি শেষ, এবার চালক খোঁজা হবে
  Future<void> shopReady(String id);

  /// দোকান বাদ দিল। [returned] = চালক ক্রেতাকে না পেয়ে জিনিস ফেরত দিয়েছেন
  /// [why] = ওষুধ না দেওয়ার কারণ
  Future<void> shopCancel(String id, {bool returned = false, String? why});

  /// এই দোকানের এক মাসের শেষ হওয়া অর্ডার, [month] যেমন 2026-12
  Stream<List<BookedRide>> shopSales(String uid, String month);

  /// পার্সেল চালু কি না, আর ওজনের বাড়তি টাকা
  Future<ParcelRules> parcelRules();

  /// এই যাত্রীর সব রাইড আর পার্সেল, নতুনগুলো আগে
  Future<List<BookedRide>> history(String uid);

  /// কোডটা এই যাত্রী এখন লাগাতে পারেন কি না। না পারলে [PromoError]।
  Future<Promo> promo(String uid, String code);

  /// হোমে দেখানোর মতো একটা চালু কোড, যেটা এই যাত্রী এখনো ব্যবহার করেননি
  Future<Promo?> offerFor(String uid);
  Stream<List<Notice>> notices();
  Future<void> cancel(String id);

  /// রাইডের অবস্থা বদলালেই জানায়
  Stream<BookedRide> watch(String id);

  /// রাইডের পিন (শুধু যাত্রী জানেন)
  Future<String> pin(String id);

  /// খালি অনলাইন চালক: uid আর মোটামুটি জায়গা
  Future<Map<String, LatLng>> nearby(String vehicle);

  /// একজন চালককে জিজ্ঞেস করা। [to] খালি = কাউকে না (নতুন করে খোঁজা শুরু)
  Future<void> offer(String id, String to, List<String> tried);

  /// রাইডের সময় চালকের জায়গা
  Stream<LatLng> driverSpot(BookedRide r);

  Future<double?> rating(String uid);
  Future<void> rateDriver(BookedRide r, int stars);

  /// আগেই করা থাকলে [AlreadyComplained]
  Future<void> complain(BookedRide r, String kind, String text);
}

class FirebaseRideStore implements RideStore {
  FirebaseRideStore({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  static const _wait = Duration(seconds: 15);
  static const _server = GetOptions(source: Source.server);

  @override
  bool get live => true;

  @override
  Future<FareRates> rates() async {
    final d = (await _db.doc('settings/fare').get(_server).timeout(_wait)).data();
    if (d == null) return const FareRates();
    return FareRates(base: d['bikeBase'] as num, perKm: d['bikePerKm'] as num, perMin: d['bikePerMin'] as num);
  }

  @override
  Future<Map<String, FareRates>> vehicleRates() async {
    final bike = rates();
    final app = _db.doc('settings/app').get(_server).timeout(_wait);
    final others = await Future.wait([
      for (final id in const ['auto', 'car']) _db.doc('settings/$id').get(_server).timeout(_wait),
    ]);
    final now = AppRules.from((await app).data());
    final bikeRates = await bike;
    return {
      if (now.bike) 'bike': bikeRates,
      for (final s in others)
        if (s.data() case {'on': true, 'base': final num base, 'perKm': final num perKm, 'perMin': final num perMin})
          s.id: FareRates(base: base, perKm: perKm, perMin: perMin),
    };
  }

  @override
  Stream<AppRules> appRules() => _db.doc('settings/app').snapshots().map((d) => AppRules.from(d.data()));

  @override
  Future<BookedRide?> active(Profile rider) async {
    final q = await _db
        .collection('rides')
        .where('riderId', isEqualTo: rider.uid)
        .where('status', whereIn: activeRideStatuses)
        .limit(1)
        .get(_server)
        .timeout(_wait);
    return q.docs.isEmpty ? null : BookedRide.fromDoc(q.docs.first);
  }

  static String _newPin() => Random.secure().nextInt(10000).toString().padLeft(4, '0');

  String _short(String s) => s.length <= 120 ? s : s.substring(0, 120);

  @override
  Future<Promo> promo(String uid, String code) async {
    final doc = await _db.doc('promos/$code').get(_server).timeout(_wait);
    if (doc.data()?['active'] != true) throw const PromoError(PromoProblem.unknown);
    final p = Promo.fromDoc(doc);
    if (!p.until.isAfter(DateTime.now())) throw const PromoError(PromoProblem.unknown);
    final use = (await _db.doc('promoUses/${uid}_$code').get(_server).timeout(_wait)).data();
    if (use != null) {
      // যে রাইডে লাগিয়েছিলেন সেটা বাতিল হলে কোড ফেরত পান
      final ride = await _db.doc('rides/${use['rideId']}').get(_server).timeout(_wait);
      if (ride.data()?['status'] != 'cancelled') throw const PromoError(PromoProblem.used);
    }
    return p;
  }

  @override
  Future<Promo?> offerFor(String uid) async {
    final q = await _db.collection('promos').where('active', isEqualTo: true).limit(10).get(_server).timeout(_wait);
    for (final d in q.docs) {
      try {
        return await promo(uid, d.id);
      } on PromoError {
        continue;
      }
    }
    return null;
  }

  @override
  Stream<List<Notice>> notices() => watchNotices(_db, 'riders');

  @override
  Future<BookedRide> book(
    Profile rider,
    Place pickup,
    Place drop,
    RouteInfo route,
    FareQuote quote, {
    Promo? promo,
    Parcel? parcel,
    ShopOrder? order,
    Errand? errand,
    MedicineAsk? medicine,
    String vehicle = 'bike',
  }) async {
    final off = promo?.discount(quote.total) ?? 0;
    final ref = _db.collection('rides').doc();
    try {
      // transaction ইন্টারনেট ছাড়া জমা থাকে না, তাই পরে হঠাৎ "ভূতুড়ে" রাইড তৈরি হবে না
      await _db.runTransaction((tx) async {
        tx.set(ref, {
          'riderId': rider.uid,
          'riderName': rider.name,
          'riderPhone': rider.phone,
          'vehicle': vehicle,
          'pay': 'cash',
          'status': order == null ? 'searching' : 'placed',
          'pickup': GeoPoint(pickup.point.latitude, pickup.point.longitude),
          'pickupName': _short(pickup.title),
          'drop': GeoPoint(drop.point.latitude, drop.point.longitude),
          'dropName': _short(drop.title),
          'km': route.km,
          'minutes': route.minutes,
          'fare': quote.total,
          'createdAt': FieldValue.serverTimestamp(),
          if (off > 0) 'promo': promo!.code,
          if (off > 0) 'discount': off,
          if (parcel != null) 'parcel': parcel.toMap(),
          if (order != null) 'shopId': order.shopId,
          if (order != null) 'order': order.toMap(),
          if (errand != null) 'errand': errand.toMap(),
          if (medicine != null) 'med': true,
        });
        if (medicine != null) {
          tx.set(_medicine(ref.id, 'list'), {
            'items': [for (final i in medicine.items) i.toMap()],
            'rx': medicine.photo != null,
          });
          if (medicine.photo case final photo?) {
            tx.set(_medicine(ref.id, 'rx'), {'data': Blob(photo), 'at': FieldValue.serverTimestamp()});
          }
        }
        if (off > 0) {
          tx.set(_db.doc('promoUses/${rider.uid}_${promo!.code}'), {
            'uid': rider.uid,
            'code': promo.code,
            'rideId': ref.id,
            'at': FieldValue.serverTimestamp(),
          });
        }
        tx.set(_pinDoc(ref.id), {'pin': _newPin()});
        // প্রেসক্রিপশনের ছবি ধীর নেটে যেতে বেশি সময় লাগে
      }, timeout: medicine?.photo == null ? _wait : const Duration(seconds: 60));
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw FareChanged();
      rethrow;
    }
    return BookedRide(
      id: ref.id,
      vehicle: vehicle,
      pickup: pickup,
      drop: drop,
      km: route.km,
      minutes: route.minutes,
      fare: quote.total,
      riderId: rider.uid,
      riderName: rider.name,
      riderPhone: rider.phone,
      promo: off > 0 ? promo!.code : '',
      discount: off,
      parcel: parcel,
      order: order,
      errand: errand,
      status: order == null ? RideStatus.searching : RideStatus.placed,
      createdAt: DateTime.now(),
    );
  }

  DocumentReference<Map<String, dynamic>> _medicine(String id, String part) => _db.doc('rides/$id/medicine/$part');

  @override
  Future<ShopRules> medicineRules() async =>
      medicineRulesFrom((await _db.doc('settings/medicine').get(_server).timeout(_wait)).data());

  @override
  Future<MedicineList> medicineList(String id) async =>
      MedicineList.from((await _medicine(id, 'list').get(_server).timeout(_wait)).data());

  @override
  Future<Uint8List?> prescription(String id) async =>
      ((await _medicine(id, 'rx').get().timeout(const Duration(seconds: 40))).data()?['data'] as Blob?)?.bytes;

  @override
  Future<void> priceMedicine(String id, List<MedicineItem> items) async {
    final goods = items.fold(0, (a, i) => a + (i.price ?? 0)), cut = (await medicineRules()).cut(goods);
    await _db.runTransaction((tx) async {
      tx.update(_db.doc('rides/$id'), {
        'status': 'priced',
        'pricedAt': FieldValue.serverTimestamp(),
        'order.goods': goods,
        'shopCut': cut,
      });
      tx.update(_medicine(id, 'list'), {
        'items': [for (final i in items) i.toMap()],
        'priced': true,
      });
    }, timeout: _wait);
  }

  @override
  Future<void> confirmMedicine(String id) =>
      _set(id, {'status': 'cooking', 'cookingAt': FieldValue.serverTimestamp()});

  @override
  Future<ErrandRules> errandRules() async =>
      ErrandRules.from((await _db.doc('settings/errand').get(_server).timeout(_wait)).data());

  @override
  Future<Uint8List?> billPhoto(String id) async =>
      ((await _db.doc('rides/$id/bill/photo').get().timeout(_wait)).data()?['data'] as Blob?)?.bytes;

  @override
  Future<ShopRules> shopRules() async =>
      ShopRules.from((await _db.doc('settings/shop').get(_server).timeout(_wait)).data());

  static List<BookedRide> _oldFirst(QuerySnapshot<Map<String, dynamic>> q) {
    final now = DateTime.now();
    return [for (final d in q.docs) BookedRide.fromDoc(d)]
      ..sort((a, b) => (a.createdAt ?? now).compareTo(b.createdAt ?? now));
  }

  @override
  Stream<List<BookedRide>> shopOrders(String uid) => _db
      .collection('rides')
      .where('shopId', isEqualTo: uid)
      .where('status', whereIn: activeRideStatuses)
      .snapshots()
      .map(_oldFirst);

  @override
  Stream<List<BookedRide>> shopSales(String uid, String month) => _db
      .collection('rides')
      .where('shopId', isEqualTo: uid)
      .where('endMonth', isEqualTo: month)
      .snapshots()
      .map(_oldFirst);

  // transaction, তাই নেট ছাড়া চাপলে সাথে সাথে "হয়নি" জানা যায়
  Future<void> _set(String id, Map<String, Object> data) =>
      _db.runTransaction((tx) async => tx.update(_db.doc('rides/$id'), data), timeout: _wait);

  @override
  Future<void> shopAccept(BookedRide r) async => _set(r.id, {
    'status': 'cooking',
    'cookingAt': FieldValue.serverTimestamp(),
    'shopCut': (await shopRules()).cut(r.order!.goods),
  });

  @override
  Future<void> shopReady(String id) => _set(id, {'status': 'searching', 'readyAt': FieldValue.serverTimestamp()});

  @override
  Future<void> shopCancel(String id, {bool returned = false, String? why}) => _set(id, {
    'cancelWhy': ?why,
    'status': 'cancelled',
    'cancelledAt': FieldValue.serverTimestamp(),
    'cancelledBy': returned ? 'returned' : 'shop',
  });

  @override
  Future<ParcelRules> parcelRules() async =>
      ParcelRules.from((await _db.doc('settings/parcel').get(_server).timeout(_wait)).data());

  @override
  Future<List<BookedRide>> history(String uid) async {
    // সাজানো হয় ফোনে, তাই সার্ভারে আলাদা index লাগে না। একজনের ৩০০-র বেশি অর্ডার হলে index বসিয়ে পাতা ভাগ করতে হবে।
    final q = await _db.collection('rides').where('riderId', isEqualTo: uid).limit(300).get(_server).timeout(_wait);
    final now = DateTime.now();
    return [for (final d in q.docs) BookedRide.fromDoc(d)]
      ..sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
  }

  @override
  Future<void> cancel(String id) => _db.runTransaction((tx) async {
    tx.update(_db.doc('rides/$id'), {
      'status': 'cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
      'cancelledBy': 'rider',
    });
  }, timeout: _wait);

  DocumentReference<Map<String, dynamic>> _pinDoc(String id) => _db.doc('rides/$id/secret/pin');

  @override
  Stream<BookedRide> watch(String id) =>
      _db.doc('rides/$id').snapshots().where((d) => d.exists).map(BookedRide.fromDoc);

  @override
  Future<String> pin(String id) async {
    final saved = (await _pinDoc(id).get().timeout(_wait)).data();
    if (saved != null) return '${saved['pin']}';
    // আগের সংস্করণে করা বুকিংয়ে পিন নেই
    final pin = _newPin();
    await _pinDoc(id).set({'pin': pin}).timeout(_wait);
    return pin;
  }

  late final _live = liveDatabase();

  @override
  Future<Map<String, LatLng>> nearby(String vehicle) async {
    // ফোনের ঘড়ি ভুল থাকলেও যেন হিসাব ঠিক থাকে
    final shift = await _live.ref('.info/serverTimeOffset').onValue.first.timeout(_wait);
    final now = DateTime.now().millisecondsSinceEpoch + ((shift.snapshot.value as num?) ?? 0);
    final all = (await _live.ref('nearDrivers').get().timeout(_wait)).value;
    final found = <String, LatLng>{};
    if (all is Map) {
      all.forEach((uid, v) {
        final at = spotFrom(v);
        // ৩ মিনিট ধরে খবর নেই এমন চালক বাদ
        if (at != null && vehicleFrom(v['v']) == vehicle && now - (v['at'] as num) < 180000) found['$uid'] = at;
      });
    }
    return found;
  }

  @override
  Future<void> offer(String id, String to, List<String> tried) => _db.runTransaction((tx) async {
    tx.update(_db.doc('rides/$id'), {'offerTo': to, 'offerAt': FieldValue.serverTimestamp(), 'tried': tried});
  }, timeout: _wait);

  @override
  Stream<LatLng> driverSpot(BookedRide r) => _live
      .ref('tripSpots/${r.driverId}/${r.riderId}')
      .onValue
      .map((e) => spotFrom(e.snapshot.value))
      .where((p) => p != null)
      .cast<LatLng>();

  @override
  Future<double?> rating(String uid) async => ratingOf((await _db.doc('ratings/$uid').get().timeout(_wait)).data());

  @override
  Future<void> rateDriver(BookedRide r, int stars) => saveStars(_db, r.id, 'driverStars', r.driverId, stars);

  @override
  Future<void> complain(BookedRide r, String kind, String text) =>
      saveComplaint(_db, rideId: r.id, byDriver: false, uid: r.riderId, kind: kind, text: text);
}

/// Firebase ছাড়া ডেমো আর পরীক্ষার জন্য
class DemoRideStore implements RideStore {
  DemoRideStore({this.live = false, this.current});
  @override
  final bool live;
  BookedRide? current;

  /// পরীক্ষায় কোন চালক কোথায় আছেন
  Map<String, LatLng> drivers = {};

  /// কে কী চালান, না থাকলে বাইক
  Map<String, String> drives = {};
  Map<String, FareRates> open = const {'bike': FareRates()};
  final offers = <String>[];
  int? stars;
  Map<String, Promo> promos = {};
  final usedPromos = <String>{};
  ParcelRules parcels = const ParcelRules();
  List<BookedRide> past = const [];

  // ওষুধ
  ShopRules medicines = const ShopRules();
  MedicineList asked = const MedicineList();
  Uint8List? rxPhoto;
  String? refusedWhy;

  @override
  Future<ShopRules> medicineRules() async => medicines;

  @override
  Future<MedicineList> medicineList(String id) async => asked;

  @override
  Future<Uint8List?> prescription(String id) async => rxPhoto;

  @override
  Future<void> priceMedicine(String id, List<MedicineItem> items) async {
    asked = MedicineList(items: items, rx: asked.rx);
    BookedRide next(BookedRide r) => r.copyWith(status: RideStatus.priced, order: r.order!.priced(asked.goods));
    orders.any((r) => r.id == id) ? _move(id, next) : change(next(current!));
  }

  @override
  Future<void> confirmMedicine(String id) async => change(current!.copyWith(status: RideStatus.cooking));

  ErrandRules errands = const ErrandRules();
  Uint8List? photo;

  @override
  Future<ErrandRules> errandRules() async => errands;

  @override
  Future<Uint8List?> billPhoto(String id) async => photo;

  // দোকানের দিক
  ShopRules shopping = const ShopRules();
  List<BookedRide> orders = const [];
  final _orders = StreamController<List<BookedRide>>.broadcast();
  void putOrders(List<BookedRide> l) => _orders.add(orders = l);

  void _move(String id, BookedRide Function(BookedRide) f) =>
      putOrders([for (final r in orders) r.id == id ? f(r) : r]);

  @override
  Future<ShopRules> shopRules() async => shopping;

  @override
  Stream<List<BookedRide>> shopOrders(String uid) async* {
    yield orders;
    yield* _orders.stream;
  }

  @override
  Stream<List<BookedRide>> shopSales(String uid, String month) =>
      Stream.value([for (final r in past) if (r.order != null) r]);

  @override
  Future<void> shopAccept(BookedRide r) async => _move(r.id, (r) => r.copyWith(status: RideStatus.cooking));

  @override
  Future<void> shopReady(String id) async => _move(id, (r) => r.copyWith(status: RideStatus.searching));

  @override
  Future<void> shopCancel(String id, {bool returned = false, String? why}) async {
    refusedWhy = why;
    putOrders([for (final r in orders) if (r.id != id) r]);
  }

  @override
  Future<ParcelRules> parcelRules() async => parcels;

  @override
  Future<List<BookedRide>> history(String uid) async => past;

  List<Notice> news = const [];
  final _changes = StreamController<BookedRide>.broadcast();
  final spots = StreamController<LatLng>.broadcast();

  /// সার্ভারে রাইড বদলানোর মতো
  void change(BookedRide r) => _changes.add(current = r);

  @override
  Future<FareRates> rates() async => const FareRates();

  @override
  Future<Map<String, FareRates>> vehicleRates() async => open;

  /// অ্যাডমিনের প্যানেলের মতো
  final rules = StreamController<AppRules>.broadcast();

  @override
  Stream<AppRules> appRules() => rules.stream;

  @override
  Future<BookedRide?> active(Profile rider) async =>
      current != null && activeRideStatuses.contains(current!.status.name) ? current : null;

  @override
  Future<Promo> promo(String uid, String code) async {
    if (usedPromos.contains(code)) throw const PromoError(PromoProblem.used);
    return promos[code] ?? (throw const PromoError(PromoProblem.unknown));
  }

  @override
  Future<Promo?> offerFor(String uid) async =>
      promos.values.where((p) => !usedPromos.contains(p.code)).firstOrNull;

  @override
  Stream<List<Notice>> notices() => Stream.value(news);

  @override
  Future<BookedRide> book(
    Profile rider,
    Place pickup,
    Place drop,
    RouteInfo route,
    FareQuote quote, {
    Promo? promo,
    Parcel? parcel,
    ShopOrder? order,
    Errand? errand,
    MedicineAsk? medicine,
    String vehicle = 'bike',
  }) async {
    if (medicine != null) {
      asked = MedicineList(items: medicine.items, rx: medicine.photo != null);
      rxPhoto = medicine.photo;
    }
    return current = BookedRide(
        vehicle: vehicle,
        errand: errand,
        parcel: parcel,
        order: order,
        status: order == null ? RideStatus.searching : RideStatus.placed,
        createdAt: DateTime.now(),
        promo: promo?.code ?? '',
        discount: promo?.discount(quote.total) ?? 0,
        id: 'demo',
        pickup: pickup,
        drop: drop,
        km: route.km,
        minutes: route.minutes,
        fare: quote.total,
        riderId: rider.uid,
        riderName: rider.name,
        riderPhone: rider.phone,
      );
  }

  @override
  Future<void> cancel(String id) async {
    final r = current;
    if (r != null && live) change(r.copyWith(status: RideStatus.cancelled, cancelledBy: 'rider'));
    current = null;
  }

  @override
  Stream<BookedRide> watch(String id) => _changes.stream;

  @override
  Future<String> pin(String id) async => '4827';

  @override
  Future<Map<String, LatLng>> nearby(String vehicle) async => {
    for (final e in drivers.entries)
      if ((drives[e.key] ?? 'bike') == vehicle) e.key: e.value,
  };

  @override
  Future<void> offer(String id, String to, List<String> tried) async {
    offers.add(to);
    if (orders.any((r) => r.id == id)) return _move(id, (r) => r.copyWith(offerTo: to, tried: tried));
    change(current!.copyWith(offerTo: to, tried: tried));
  }

  @override
  Stream<LatLng> driverSpot(BookedRide r) => spots.stream;

  @override
  Future<double?> rating(String uid) async => null;

  @override
  Future<void> rateDriver(BookedRide r, int stars) async => this.stars = stars;

  (String, String)? complaint;

  @override
  Future<void> complain(BookedRide r, String kind, String text) async {
    if (complaint != null) throw AlreadyComplained();
    complaint = (kind, text);
  }
}
