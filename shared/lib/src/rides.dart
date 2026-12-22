import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:latlong2/latlong.dart';

import 'auth.dart';
import 'geo.dart';

/// বাইকের ভাড়ার রেট। অ্যাডমিন প্যানেল থেকে বদলানো যায় (settings/fare)।
/// অ্যাডমিন কিছু না বসালে নিচের শুরুর রেট। এই সংখ্যাগুলো firestore.rules আর অ্যাডমিন প্যানেলেও একই রাখতে হবে।
class FareRates {
  const FareRates({this.base = 22, this.perKm = 10, this.perMin = 1});
  final num base;
  final num perKm;
  final num perMin;

  FareQuote quote(RouteInfo r) =>
      FareQuote(base.round(), (perKm * r.km).round(), (perMin * r.minutes).round(), this);
}

/// ভাড়া = বেস + কিমির অংশ + মিনিটের অংশ
class FareQuote {
  const FareQuote(this.base, this.kmPart, this.minPart, this.rates);
  final int base;
  final int kmPart;
  final int minPart;
  final FareRates rates;
  int get total => base + kmPart + minPart;
}

/// জমা দেওয়া একটা রাইড
class BookedRide {
  const BookedRide({
    required this.id,
    required this.pickup,
    required this.drop,
    required this.km,
    required this.minutes,
    required this.fare,
  });
  final String id;
  final Place pickup;
  final Place drop;
  final num km;
  final int minutes;
  final int fare;
}

/// ভাড়ার রেট বদলে গেছে, তাই সার্ভার পুরোনো ভাড়া নেয়নি
class FareChanged implements Exception {}

abstract class RideStore {
  factory RideStore.auto() => Firebase.apps.isNotEmpty ? FirebaseRideStore() : DemoRideStore();

  /// true = আসল বুকিং Firebase-এ জমা হয়
  bool get live;
  Future<FareRates> rates();

  /// চালক খোঁজা চলছে এমন রাইড (অ্যাপ বন্ধ করে খুললে ফিরিয়ে আনতে)
  Future<BookedRide?> active(Profile rider);
  Future<BookedRide> book(Profile rider, Place pickup, Place drop, RouteInfo route, FareQuote quote);
  Future<void> cancel(String id);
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
  Future<BookedRide?> active(Profile rider) async {
    final q = await _db
        .collection('rides')
        .where('riderId', isEqualTo: rider.uid)
        .where('status', isEqualTo: 'searching')
        .limit(1)
        .get(_server)
        .timeout(_wait);
    if (q.docs.isEmpty) return null;
    final doc = q.docs.first, d = doc.data();
    Place place(String k) {
      final g = d[k] as GeoPoint;
      return Place(LatLng(g.latitude, g.longitude), '${d['${k}Name']}');
    }

    return BookedRide(
      id: doc.id,
      pickup: place('pickup'),
      drop: place('drop'),
      km: d['km'] as num,
      minutes: (d['minutes'] as num).toInt(),
      fare: (d['fare'] as num).toInt(),
    );
  }

  String _short(String s) => s.length <= 120 ? s : s.substring(0, 120);

  @override
  Future<BookedRide> book(Profile rider, Place pickup, Place drop, RouteInfo route, FareQuote quote) async {
    final ref = _db.collection('rides').doc();
    try {
      // transaction ইন্টারনেট ছাড়া জমা থাকে না, তাই পরে হঠাৎ "ভূতুড়ে" রাইড তৈরি হবে না
      await _db.runTransaction((tx) async {
        tx.set(ref, {
          'riderId': rider.uid,
          'riderName': rider.name,
          'riderPhone': rider.phone,
          'vehicle': 'bike',
          'pay': 'cash',
          'status': 'searching',
          'pickup': GeoPoint(pickup.point.latitude, pickup.point.longitude),
          'pickupName': _short(pickup.title),
          'drop': GeoPoint(drop.point.latitude, drop.point.longitude),
          'dropName': _short(drop.title),
          'km': route.km,
          'minutes': route.minutes,
          'fare': quote.total,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }, timeout: _wait);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw FareChanged();
      rethrow;
    }
    return BookedRide(
      id: ref.id,
      pickup: pickup,
      drop: drop,
      km: route.km,
      minutes: route.minutes,
      fare: quote.total,
    );
  }

  @override
  Future<void> cancel(String id) => _db.runTransaction((tx) async {
    tx.update(_db.doc('rides/$id'), {'status': 'cancelled', 'cancelledAt': FieldValue.serverTimestamp()});
  }, timeout: _wait);
}

/// Firebase ছাড়া ডেমো আর পরীক্ষার জন্য
class DemoRideStore implements RideStore {
  DemoRideStore({this.live = false, this.current});
  @override
  final bool live;
  BookedRide? current;

  @override
  Future<FareRates> rates() async => const FareRates();

  @override
  Future<BookedRide?> active(Profile rider) async => current;

  @override
  Future<BookedRide> book(Profile rider, Place pickup, Place drop, RouteInfo route, FareQuote quote) async =>
      current = BookedRide(
        id: 'demo',
        pickup: pickup,
        drop: drop,
        km: route.km,
        minutes: route.minutes,
        fare: quote.total,
      );

  @override
  Future<void> cancel(String id) async => current = null;
}
