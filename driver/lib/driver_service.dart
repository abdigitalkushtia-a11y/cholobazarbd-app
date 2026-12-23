import 'dart:async';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

// চালকের আবেদন, কাগজ জমা আর অনলাইন থাকার সময় লোকেশন পাঠানো (ধাপ ৪)।
//
// আবেদন:   Firestore  drivers/{uid}
// কাগজ:    Firestore  driverDocs/{uid}/files/{ধরন}  (শুধু অ্যাডমিন দেখতে পারে, চালক নিজেও না)
// লোকেশন:  Realtime Database  driverLocations/{uid}  (শুধু অনুমোদিত চালক লিখতে পারে)

/// অনুমোদনের অবস্থা। none = এখনো আবেদন করেননি, returned = অ্যাডমিন কারণ লিখে ফেরত দিয়েছেন
enum DriverStatus { loading, none, pending, returned, approved }

/// যে ছয়টা ছবি লাগে (firestore.rules-এও একই নাম)
const docKinds = ['photo', 'nidFront', 'nidBack', 'license', 'bike', 'bikePaper'];

String docName(String kind) => switch (kind) {
  'photo' => S.docPhoto,
  'nidFront' => S.docNidFront,
  'nidBack' => S.docNidBack,
  'license' => S.docLicense,
  'bike' => S.docBikePlate,
  _ => S.docBikeReg,
};

/// ডাটাবেসের একটা ডকুমেন্ট ১ MB পর্যন্ত, তাই ছবি এর চেয়ে ছোট রাখতে হয়
const maxPhotoBytes = 700000;

/// চালকের জমা দেওয়া তথ্য
class DriverRecord {
  const DriverRecord({required this.status, this.plate = '', this.model = '', this.reason = '', this.docs = const {}});
  final DriverStatus status;
  final String plate;
  final String model;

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
  Future<void> apply(Profile p, {required String plate, required String model});

  /// প্রথম লোকেশন পাঠিয়ে অনলাইন হওয়া। না পারলে [OnlineError]।
  Future<void> goOnline(LatLng at);

  /// অনলাইন থাকার সময় ফোনের লোকেশন, অ্যাপ পেছনে গেলেও চলে
  Stream<LatLng> positions();

  Future<void> sendLocation(LatLng at);

  Future<void> goOffline();
}

class FirebaseDriverService implements DriverService {
  final _db = FirebaseFirestore.instance;
  late final _live = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://${Firebase.app().options.projectId}-default-rtdb.asia-southeast1.firebasedatabase.app',
  );
  StreamSubscription<DatabaseEvent>? _connection;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  DatabaseReference get _spot => _live.ref('driverLocations/$_uid');

  @override
  bool get live => true;

  @override
  Stream<DriverRecord> watch() => _db.doc('drivers/$_uid').snapshots().map((s) {
    final d = s.data();
    final plate = '${d?['bikePlate'] ?? ''}';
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
  Future<void> apply(Profile p, {required String plate, required String model}) async {
    final ref = _db.doc('drivers/$_uid');
    final data = {
      'name': p.name,
      'bikePlate': plate,
      'bikeModel': model,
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
    final spot = _spot;
    _connection = _live.ref('.info/connected').onValue.listen((e) {
      if (e.snapshot.value == true) spot.onDisconnect().remove().catchError((_) {});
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
      _spot.set({'lat': at.latitude, 'lng': at.longitude, 'at': ServerValue.timestamp});

  @override
  Future<void> goOffline() async {
    await _connection?.cancel();
    _connection = null;
    if (FirebaseAuth.instance.currentUser == null) return;
    try {
      await _spot.remove().timeout(const Duration(seconds: 5));
    } catch (_) {
      // নেট না থাকলে onDisconnect আগেই মুছে দিয়েছে
    }
  }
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
  Future<void> apply(Profile p, {required String plate, required String model}) async => setRecord(
    DriverRecord(
      status: autoApprove ? DriverStatus.approved : DriverStatus.pending,
      plate: plate,
      model: model,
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
  Future<void> goOffline() async => spots.clear();
}
