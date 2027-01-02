import 'dart:async';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart' hide Transaction;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

// চালকের আবেদন, কাগজ জমা আর অনলাইন থাকার সময় লোকেশন পাঠানো (ধাপ ৪)।
//
// আবেদন:   Firestore  drivers/{uid}
// কাগজ:    Firestore  driverDocs/{uid}/files/{ধরন}  (শুধু অ্যাডমিন দেখতে পারে, চালক নিজেও না)
// লোকেশন:  Realtime Database  driverLocations/{uid}  (শুধু অনুমোদিত চালক লিখতে পারে, শুধু অ্যাডমিন দেখে)
// খালি চালক: Realtime Database  nearDrivers/{uid}      (মোটামুটি জায়গা, যাত্রীর অ্যাপ কাছের চালক খোঁজে)
// রাইডে:    Realtime Database  tripSpots/{uid}/{যাত্রী} (শুধু সেই রাইডের যাত্রী দেখে)

/// অনুমোদনের অবস্থা। none = এখনো আবেদন করেননি, returned = অ্যাডমিন কারণ লিখে ফেরত দিয়েছেন
enum DriverStatus { loading, none, pending, returned, approved }

/// যে ছয়টা ছবি লাগে (firestore.rules-এও একই নাম)। 'bike' আর 'bikePaper' মানে নিজের গাড়ি, অটো বা কার হলেও।
const docKinds = ['photo', 'nidFront', 'nidBack', 'license', 'bike', 'bikePaper'];

String docName(String kind, String vehicle) => switch (kind) {
  'photo' => S.docPhoto,
  'nidFront' => S.docNidFront,
  'nidBack' => S.docNidBack,
  'license' => S.docLicense,
  'bike' => S.docPlateOf(vehicle),
  _ => S.docPaperOf(vehicle),
};

/// চালকের জমা দেওয়া তথ্য
class DriverRecord {
  const DriverRecord({required this.status, this.plate = '', this.model = '', this.vehicle = 'bike', this.reason = '', this.docs = const {}});
  final DriverStatus status;
  final String plate;
  final String model;

  /// কী চালান ([vehicleIds])
  final String vehicle;

  /// ফেরত দেওয়ার কারণ
  final String reason;

  /// সার্ভারে যেসব ছবি জমা আছে
  final Set<String> docs;
}

/// অনলাইন হওয়ার সময় সমস্যা
enum OnlineProblem { network, notAllowed }

class OnlineError implements Exception {
  const OnlineError(this.problem);
  final OnlineProblem problem;
}

abstract class DriverService {
  factory DriverService.auto() => Firebase.apps.isNotEmpty ? FirebaseDriverService() : DemoDriverService(approved: false);

  /// false = ডেমো (নমুনা আয় আর রিকোয়েস্ট দেখায়)
  bool get live;

  Stream<DriverRecord> watch();

  Future<void> sendDoc(String kind, Uint8List bytes);

  /// সব ছবি যাওয়ার পর আবেদন জমা
  Future<void> apply(Profile p, {required String vehicle, required String plate, required String model});

  /// প্রথম লোকেশন পাঠিয়ে অনলাইন হওয়া। না পারলে [OnlineError]।
  Future<void> goOnline(LatLng at);

  /// অনলাইন থাকার সময় ফোনের লোকেশন, অ্যাপ পেছনে গেলেও চলে
  Stream<LatLng> positions();

  Future<void> sendLocation(LatLng at);

  Future<void> goOffline();

  // ---------- রাইড (ধাপ ৫) ----------
  /// এখন আমাকে জিজ্ঞেস করা হচ্ছে এমন রাইড, না থাকলে null
  Stream<BookedRide?> offers();

  /// চলতে থাকা রাইড (অ্যাপ বন্ধ করে খুললে ফিরিয়ে আনতে)
  Future<BookedRide?> activeTrip();
  Stream<BookedRide> watchRide(String id);

  /// না পারলে [RideDenied]: সময় শেষ বা রিকোয়েস্ট আর নেই
  Future<BookedRide> accept(BookedRide r);
  Future<void> reject(String id);
  Future<void> arrive(String id);

  /// পিন না মিললে [RideDenied]। মেলানো হয় সার্ভারে, এই অ্যাপ পিন জানে না।
  Future<void> start(String id, String pin);

  /// বাজার কেনা শেষ: ছবি জমা, তারপর প্রতিটা জিনিসের দাম (০ = পাওয়া যায়নি) লিখে রওনা
  Future<void> bought(BookedRide r, List<int> bill, Uint8List photo);

  /// রাইড শেষ, আর কমিশন সাথে সাথে পাওনায় যোগ
  Future<void> end(String id, {String? pin});

  /// আমার পাওনা, আর কমিশনের হার ও সীমা
  Stream<int> due();
  Stream<MoneyRules> moneyRules();

  /// অ্যাডমিনের বসানো নিয়ম, বদলালে সাথে সাথে নতুনটা
  Stream<AppRules> appRules();
  Stream<List<Notice>> notices();

  /// অপেক্ষার সময় পার না হলে [RideDenied]
  Future<void> noShow(String id);
  Future<void> ratePassenger(BookedRide r, int stars);
  Future<double?> rating(String uid);

  /// এই মাস আর গত মাসের শেষ হওয়া রাইড, নতুনগুলো আগে
  Future<List<BookedRide>> finishedRides();

  /// খালি আছি জানানো। null = রাইডে আছি বা অফলাইন।
  Future<void> setFree(LatLng? at);

  /// রাইডের যাত্রীকে নিজের জায়গা দেখানো। null = আর দেখাবে না।
  Future<void> sendTripSpot(BookedRide r, LatLng? at);

  /// রাইডের আসল পথ (ধাপ ৬): আগে জমা অংশ আনা, আর পুরোটা আবার রাখা
  Future<String> savedLine(String rideId);
  Future<void> saveLine(String rideId, String line);

  /// আগেই করা থাকলে [AlreadyComplained]
  Future<void> complain(BookedRide r, String kind, String text);
}

/// সার্ভারের নিয়মে আটকেছে
class RideDenied implements Exception {}

class FirebaseDriverService implements DriverService {
  final _db = FirebaseFirestore.instance;
  late final _live = liveDatabase();
  StreamSubscription<DatabaseEvent>? _connection;

  /// অনুমোদন করা তথ্য থেকে; লোকেশনের সাথে যায়, যাতে অটোর রিকোয়েস্ট শুধু অটোচালক পান
  String _vehicle = 'bike';

  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  DatabaseReference get _spot => _live.ref('driverLocations/$_uid');
  DatabaseReference get _free => _live.ref('nearDrivers/$_uid');

  @override
  bool get live => true;

  @override
  Stream<DriverRecord> watch() => _db.doc('drivers/$_uid').snapshots().map((s) {
    final d = s.data();
    final plate = '${d?['bikePlate'] ?? ''}';
    _vehicle = vehicleFrom(d?['vehicle']);
    return DriverRecord(
      // ধাপ ২-এ শুধু নাম দিয়ে যারা চালক হয়েছিলেন, তাদেরও এখন তথ্য আর কাগজ দিতে হবে
      status: plate.isEmpty
          ? DriverStatus.none
          : switch (d?['status']) {
              'approved' => DriverStatus.approved,
              'returned' => DriverStatus.returned,
              _ => DriverStatus.pending,
            },
      plate: plate,
      model: '${d?['bikeModel'] ?? ''}',
      vehicle: _vehicle,
      reason: '${d?['returnReason'] ?? ''}',
      docs: {for (final k in (d?['docs'] as List? ?? const [])) '$k'},
    );
  });

  @override
  Future<void> sendDoc(String kind, Uint8List bytes) => _db
      .doc('driverDocs/$_uid/files/$kind')
      .set({'data': Blob(bytes), 'at': FieldValue.serverTimestamp()})
      .timeout(const Duration(seconds: 60));

  @override
  Future<void> apply(Profile p, {required String vehicle, required String plate, required String model}) async {
    final ref = _db.doc('drivers/$_uid');
    final data = {
      'name': p.name,
      'bikePlate': plate,
      'bikeModel': model,
      'vehicle': vehicle,
      'docs': docKinds,
      'status': 'pending',
      'appliedAt': FieldValue.serverTimestamp(),
    };
    final old = await ref.get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 20));
    final write = old.exists
        ? ref.update(data)
        : ref.set({...data, 'phone': p.phone, 'createdAt': FieldValue.serverTimestamp()});
    await write.timeout(const Duration(seconds: 20));
  }

  @override
  Future<void> goOnline(LatLng at) async {
    if (!kIsWeb) {
      try {
        // Android ১৩+: "আপনি অনলাইনে আছেন" নোটিফিকেশন দেখানোর অনুমতি। না দিলেও অনলাইন হওয়া যায়।
        await Permission.notification.request();
      } catch (_) {}
    }
    try {
      await sendLocation(at).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      unawaited(goOffline());
      throw const OnlineError(OnlineProblem.network);
    } on FirebaseException catch (e) {
      throw OnlineError(e.code == 'permission-denied' ? OnlineProblem.notAllowed : OnlineProblem.network);
    }
    // ইন্টারনেট চলে গেলে সার্ভার নিজেই লোকেশন মুছে দেবে, ফিরে এলে আবার বসবে
    await _connection?.cancel();
    final mine = [_spot, _free];
    _connection = _live.ref('.info/connected').onValue.listen((e) {
      if (e.snapshot.value != true) return;
      for (final m in mine) {
        m.onDisconnect().remove().catchError((_) {});
      }
    });
  }

  @override
  Stream<LatLng> positions() => Geolocator.getPositionStream(
    locationSettings: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            intervalDuration: const Duration(seconds: 10),
            foregroundNotificationConfig: ForegroundNotificationConfig(
              notificationTitle: S.onlineNoticeTitle,
              notificationText: S.onlineNoticeText,
              notificationChannelName: 'Online',
              enableWakeLock: true,
              setOngoing: true,
            ),
          )
        : const LocationSettings(accuracy: LocationAccuracy.high),
  ).map((p) => LatLng(p.latitude, p.longitude));

  @override
  Future<void> sendLocation(LatLng at) =>
      _spot.set({..._at(at.latitude, at.longitude), ..._mine});

  @override
  Future<void> goOffline() async {
    await _connection?.cancel();
    _connection = null;
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      await Future.wait([_spot.remove(), _free.remove()]).timeout(const Duration(seconds: 5));
    } catch (_) {
      // নেট না থাকলে onDisconnect আগেই মুছে দিয়েছে
    }
  }

  static const _wait = Duration(seconds: 15);
  static const _server = GetOptions(source: Source.server);
  DocumentReference<Map<String, dynamic>> _ride(String id) => _db.doc('rides/$id');

  /// transaction ইন্টারনেট ছাড়া জমা থাকে না, তাই পরে হঠাৎ পুরোনো কাজ চলে যায় না
  Future<void> _change(String id, Map<String, dynamic> data) => _run((tx) async => tx.update(_ride(id), data));

  Future<void> _run(Future<void> Function(Transaction) work) async {
    try {
      await _db.runTransaction(work, timeout: _wait);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw RideDenied();
      rethrow;
    }
  }

  @override
  Stream<BookedRide?> offers() => _db
      .collection('rides')
      .where('offerTo', isEqualTo: _uid)
      .where('status', isEqualTo: 'searching')
      .snapshots()
      .map((q) {
        final all = [for (final d in q.docs) BookedRide.fromDoc(d)]
          ..sort((a, b) => (b.offerAt ?? DateTime(0)).compareTo(a.offerAt ?? DateTime(0)));
        return all.isEmpty ? null : all.first;
      });

  @override
  Future<BookedRide?> activeTrip() async {
    final q = await _db
        .collection('rides')
        .where('driverId', isEqualTo: _uid)
        .where('status', whereIn: const ['accepted', 'arrived', 'riding'])
        .limit(1)
        .get(_server)
        .timeout(_wait);
    return q.docs.isEmpty ? null : BookedRide.fromDoc(q.docs.first);
  }

  @override
  Stream<BookedRide> watchRide(String id) => _ride(id).snapshots().where((d) => d.exists).map(BookedRide.fromDoc);

  @override
  Future<BookedRide> accept(BookedRide r) async {
    // নাম, ফোন, প্লেট আর মডেল অ্যাডমিনের অনুমোদন করা তথ্য থেকেই যায়
    final me = (await _db.doc('drivers/$_uid').get(_server).timeout(_wait)).data()!;
    await _change(r.id, {
      'status': 'accepted',
      'driverId': _uid,
      'driverName': me['name'],
      'driverPhone': me['phone'],
      'driverPlate': me['bikePlate'],
      'driverModel': me['bikeModel'],
      'acceptedAt': FieldValue.serverTimestamp(),
    });
    return r.copyWith(status: RideStatus.accepted, driverId: _uid);
  }

  @override
  Future<void> reject(String id) => _change(id, {'offerTo': ''});

  @override
  Future<void> arrive(String id) => _change(id, {'status': 'arrived', 'arrivedAt': FieldValue.serverTimestamp()});

  @override
  Future<void> start(String id, String pin) => _change(id, {
    'status': 'riding',
    'startedAt': FieldValue.serverTimestamp(),
    if (pin.isNotEmpty) 'pinTry': pin,
  });

  @override
  Future<void> bought(BookedRide r, List<int> bill, Uint8List photo) async {
    await _ride(r.id).collection('bill').doc('photo').set({
      'data': Blob(photo),
      'at': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds: 60));
    await _change(r.id, {
      'status': 'riding',
      'startedAt': FieldValue.serverTimestamp(),
      'bill': bill,
      'goods': bill.fold(0, (a, n) => a + n),
    });
  }

  @override
  Future<void> end(String id, {String? pin}) => _run((tx) async {
    final ride = BookedRide.fromDoc(await tx.get(_ride(id)));
    final rules = MoneyRules.from((await tx.get(_db.doc('settings/money'))).data());
    final before = (await tx.get(_due)).data()?['due'] as int? ?? 0;
    final commission = rules.commission(ride.fare);
    tx.update(_ride(id), {
      'status': 'done',
      'endedAt': FieldValue.serverTimestamp(),
      'endMonth': monthKey(DateTime.now()),
      'commission': commission,
      'pinTry': ?pin,
    });
    // যাত্রী প্রোমোর যত কম দিয়েছেন, চালকের পাওনা তত কমে
    tx.set(_due, {
      'due': before + commission - ride.discount,
      'rideId': id,
      'at': FieldValue.serverTimestamp(),
    });
  });

  DocumentReference<Map<String, dynamic>> get _due => _db.doc('dues/$_uid');

  @override
  Stream<int> due() => _due.snapshots().map((d) => d.data()?['due'] as int? ?? 0);

  @override
  Stream<MoneyRules> moneyRules() => _db.doc('settings/money').snapshots().map((d) => MoneyRules.from(d.data()));

  @override
  Stream<AppRules> appRules() => _db.doc('settings/app').snapshots().map((d) => AppRules.from(d.data()));

  @override
  Stream<List<Notice>> notices() => watchNotices(_db, 'drivers');

  @override
  Future<void> noShow(String id) => _change(id, {
    'status': 'cancelled',
    'cancelledBy': 'noShow',
    'cancelledAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> ratePassenger(BookedRide r, int stars) => saveStars(_db, r.id, 'riderStars', r.riderId, stars);

  @override
  Future<double?> rating(String uid) async => ratingOf((await _db.doc('ratings/$uid').get().timeout(_wait)).data());

  @override
  Future<List<BookedRide>> finishedRides() async {
    final now = DateTime.now();
    final q = await _db
        .collection('rides')
        .where('driverId', isEqualTo: _uid)
        .where('endMonth', whereIn: [monthKey(now), monthKey(DateTime(now.year, now.month - 1))])
        .get()
        .timeout(_wait);
    return [for (final d in q.docs) BookedRide.fromDoc(d)]
      ..sort((a, b) => (b.endedAt ?? now).compareTo(a.endedAt ?? now));
  }

  Map<String, Object> _at(double lat, double lng) => {'lat': lat, 'lng': lng, 'at': ServerValue.timestamp};

  /// বাইক হলে কিছু লেখা হয় না, আগের অ্যাপের মতোই
  Map<String, Object> get _mine => {if (_vehicle != 'bike') 'v': _vehicle};

  /// দশমিকের ৩ ঘর = প্রায় ১০০ মিটার, যাতে অচেনা কেউ চালকের ঠিক জায়গা না জানে
  static double _rough(double v) => (v * 1000).round() / 1000;

  @override
  Future<void> setFree(LatLng? at) =>
      at == null ? _free.remove() : _free.set({..._at(_rough(at.latitude), _rough(at.longitude)), ..._mine});

  @override
  Future<void> sendTripSpot(BookedRide r, LatLng? at) {
    final ref = _live.ref('tripSpots/$_uid/${r.riderId}');
    if (at == null) return ref.remove();
    ref.onDisconnect().remove().catchError((_) {});
    return ref.set(_at(at.latitude, at.longitude));
  }

  DocumentReference<Map<String, dynamic>> _track(String id) => _db.doc('rides/$id/track/line');

  @override
  Future<String> savedLine(String rideId) async =>
      '${(await _track(rideId).get(_server).timeout(_wait)).data()?['line'] ?? ''}';

  @override
  Future<void> saveLine(String rideId, String line) =>
      _track(rideId).set({'line': line, 'at': FieldValue.serverTimestamp()});

  @override
  Future<void> complain(BookedRide r, String kind, String text) =>
      saveComplaint(_db, rideId: r.id, byDriver: true, uid: _uid, kind: kind, text: text);
}

/// Firebase ছাড়া ডেমো আর পরীক্ষার জন্য
class DemoDriverService implements DriverService {
  DemoDriverService({bool approved = true, this.autoApprove = true, this.live = false})
      : _now = DriverRecord(status: approved ? DriverStatus.approved : DriverStatus.none);

  /// আবেদন জমা দিলেই অনুমোদন
  final bool autoApprove;
  @override
  final bool live;

  DriverRecord _now;
  final _changes = StreamController<DriverRecord>.broadcast();
  final sent = <String>[];
  final spots = <LatLng>[];
  final gps = StreamController<LatLng>.broadcast();

  /// পরীক্ষায় সমস্যা দেখানোর জন্য
  bool failSending = false;
  OnlineProblem? onlineProblem;

  /// অ্যাডমিনের কাজের মতো
  void setRecord(DriverRecord r) => _changes.add(_now = r);

  @override
  Stream<DriverRecord> watch() async* {
    yield _now;
    yield* _changes.stream;
  }

  @override
  Future<void> sendDoc(String kind, Uint8List bytes) async {
    if (failSending && sent.isNotEmpty) throw TimeoutException('demo');
    sent.add(kind);
  }

  @override
  Future<void> apply(Profile p, {required String vehicle, required String plate, required String model}) async => setRecord(
    DriverRecord(
      status: autoApprove ? DriverStatus.approved : DriverStatus.pending,
      plate: plate,
      model: model,
      vehicle: vehicle,
      docs: docKinds.toSet(),
    ),
  );

  @override
  Future<void> goOnline(LatLng at) async {
    if (onlineProblem != null) throw OnlineError(onlineProblem!);
    spots.add(at);
  }

  @override
  Stream<LatLng> positions() => gps.stream;

  @override
  Future<void> sendLocation(LatLng at) async => spots.add(at);

  @override
  Future<void> goOffline() async {
    spots.clear();
    free = null;
  }

  // ---------- রাইড: পরীক্ষায় সার্ভারের মতো ----------
  final offerStream = StreamController<BookedRide?>.broadcast();
  final _rides = StreamController<BookedRide>.broadcast();
  BookedRide? ride;
  String pin = '4729';
  List<BookedRide> finished = [];
  LatLng? free, tripSpot;
  int? stars;
  bool failRide = false, denyRide = false;

  void change(BookedRide r) => _rides.add(ride = r);

  Future<void> _to(BookedRide Function(BookedRide) f) async {
    if (failRide) throw TimeoutException('demo');
    if (denyRide) throw RideDenied();
    change(f(ride!));
  }

  @override
  Stream<BookedRide?> offers() => offerStream.stream;

  @override
  Future<BookedRide?> activeTrip() async => ride;

  @override
  Stream<BookedRide> watchRide(String id) => _rides.stream;

  @override
  Future<BookedRide> accept(BookedRide r) async {
    if (denyRide) throw RideDenied();
    return ride = r.copyWith(status: RideStatus.accepted);
  }

  @override
  Future<void> reject(String id) async => offerStream.add(null);

  @override
  Future<void> arrive(String id) => _to((r) => r.copyWith(status: RideStatus.arrived, arrivedAt: DateTime.now()));

  @override
  Future<void> start(String id, String pin) async {
    if (ride?.pinAtEnd != true && pin != this.pin) throw RideDenied();
    await _to((r) => r.copyWith(status: RideStatus.riding));
  }

  Uint8List? billPhoto;

  @override
  Future<void> bought(BookedRide r, List<int> bill, Uint8List photo) async {
    await _to((r) => r.copyWith(status: RideStatus.riding, errand: r.errand!.withBill(bill)));
    billPhoto = photo;
  }

  @override
  Future<void> end(String id, {String? pin}) => _to((r) {
    if (r.pinAtEnd && pin != this.pin) throw RideDenied();
    final done = r.copyWith(
      status: RideStatus.done,
      endedAt: DateTime.now(),
      commission: money.commission(r.fare),
    );
    finished = [done, ...finished];
    setDue(dueNow + done.commission! - done.discount);
    return done;
  });

  MoneyRules money = const MoneyRules();
  List<Notice> news = const [];
  int dueNow = 0;
  final _dues = StreamController<int>.broadcast();

  /// অ্যাডমিন টাকা জমা নেওয়ার মতো
  void setDue(int n) => _dues.add(dueNow = n);

  @override
  Stream<int> due() async* {
    yield dueNow;
    yield* _dues.stream;
  }

  @override
  Stream<MoneyRules> moneyRules() => Stream.value(money);

  final rules = StreamController<AppRules>.broadcast();

  @override
  Stream<AppRules> appRules() => rules.stream;

  @override
  Stream<List<Notice>> notices() => Stream.value(news);

  @override
  Future<void> noShow(String id) => _to((r) => r.copyWith(status: RideStatus.cancelled, cancelledBy: 'noShow'));

  @override
  Future<void> ratePassenger(BookedRide r, int stars) async => this.stars = stars;

  @override
  Future<double?> rating(String uid) async => null;

  @override
  Future<List<BookedRide>> finishedRides() async => finished;

  @override
  Future<void> setFree(LatLng? at) async => free = at;

  @override
  Future<void> sendTripSpot(BookedRide r, LatLng? at) async => tripSpot = at;

  String line = '';
  (String, String)? complaint;

  @override
  Future<String> savedLine(String rideId) async => line;

  @override
  Future<void> saveLine(String rideId, String line) async => this.line = line;

  @override
  Future<void> complain(BookedRide r, String kind, String text) async => complaint = (kind, text);
}
