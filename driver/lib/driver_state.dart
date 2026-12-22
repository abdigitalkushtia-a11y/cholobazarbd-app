import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'driver_service.dart';
import 'photo_picker.dart';

/// চালকের অ্যাপের স্ক্রিন
enum DriverScreenId { language, login, apply, waiting, home, trip, rate, earnings, history, profile, commission, notices }

/// ডেমোর রাইড-শুরুর পিন। আসল অ্যাপে প্রতি রাইডে নতুন পিন তৈরি হবে।
const demoPin = '4827';

/// চালক রিকোয়েস্ট গ্রহণের জন্য কত সেকেন্ড পাবেন
const requestSeconds = 15;

/// যাত্রী না এলে কতক্ষণ পর বাতিল করা যাবে
const noShowWait = Duration(minutes: 5);

/// ডেমো রাইডের ভাড়া আর কমিশন। আসল অ্যাপে রেট আসবে অ্যাডমিন প্যানেল থেকে।
const demoFare = 95;
const demoCommission = 14;

/// রাইডের ধাপ
enum TripStep { toPickup, waiting, riding }

/// চালকের অ্যাপের অবস্থা। আসল অ্যাপে তথ্যগুলো সার্ভার থেকে আসবে।
class DriverState extends ChangeNotifier {
  /// [auth] না দিলে (পরীক্ষায়) ডেমো লগইন, আগে থেকেই লগইন করা আর অনুমোদিত অবস্থায়।
  DriverState(this._prefs, {AuthService? auth, Profile? profile, DriverService? service, GeoService? geo})
      : auth = auth ?? DemoAuthService(signedInAs: demoProfile),
        profile = auth == null ? demoProfile : profile,
        service = service ?? DemoDriverService(),
        geo = geo ?? DemoGeoService(),
        record = DriverRecord(status: auth == null ? DriverStatus.approved : DriverStatus.loading) {
    if (live) {
      // আসল হিসাব ধাপ ৫ আর ৭-এ আসবে, নমুনা সংখ্যা দেখানো হবে না
      online = hasRequest = false;
      earnings = ridesToday = commissionDue = 0;
    }
    final saved = _prefs.getString(_langKey);
    if (saved == null) {
      // প্রথমবার: ভাষা বাছাইয়ের স্ক্রিন দেখাও
      screen = DriverScreenId.language;
    } else {
      S.bangla = saved == 'bn';
      screen = _afterLanguage;
    }
    if (this.profile != null) _watchStatus();
  }

  static const demoProfile = Profile(uid: 'demo', name: '', phone: '01700000000');

  /// লগইনের কাজ (Firebase বা ডেমো)
  final AuthService auth;

  /// লগইন করা চালক। null = লগইন হয়নি।
  Profile? profile;

  /// আবেদন, কাগজ আর লোকেশনের কাজ (Firebase বা ডেমো)
  final DriverService service;
  final GeoService geo;
  bool get live => service.live;

  /// জমা দেওয়া তথ্য আর অনুমোদনের অবস্থা
  DriverRecord record;
  DriverStatus get status => record.status;
  StreamSubscription<DriverRecord>? _statusSub;

  late PhotoPicker picker = PhotoPicker(_prefs, profile?.uid ?? '');

  /// ভাষা বাছাইয়ের পর কোথায় যাবে
  DriverScreenId get _afterLanguage {
    if (profile == null) return DriverScreenId.login;
    return switch (status) {
      DriverStatus.approved => DriverScreenId.home,
      DriverStatus.none || DriverStatus.returned => DriverScreenId.apply,
      DriverStatus.loading || DriverStatus.pending => DriverScreenId.waiting,
    };
  }

  /// অনুমোদনের অবস্থা দেখতে থাকা: অ্যাডমিন অনুমোদন দিলেই হোমে, ফেরত দিলে আবেদনের পাতায়
  void _watchStatus() {
    _statusSub?.cancel();
    _statusSub = service.watch().listen((r) {
      final changed = r.status != status;
      record = r;
      if (r.status != DriverStatus.approved && live) _stopOnline();
      if (changed && screen != DriverScreenId.language && screen != DriverScreenId.login) screen = _afterLanguage;
      notifyListeners();
    }, onError: (_) {});
  }

  /// লগইন শেষ
  void onLogin(Profile p) {
    profile = p;
    picker = PhotoPicker(_prefs, p.uid);
    record = const DriverRecord(status: DriverStatus.loading);
    screen = DriverScreenId.waiting;
    _watchStatus();
    notifyListeners();
  }

  Future<void> logout() async {
    if (live) await _stopOnline();
    await _statusSub?.cancel();
    _statusSub = null;
    await auth.signOut();
    profile = null;
    record = const DriverRecord(status: DriverStatus.loading);
    go(DriverScreenId.login);
  }

  /// প্রোফাইলে দেখানোর নাম (ডেমোতে নমুনা নাম)
  String get displayName => (profile?.name ?? '').isEmpty ? S.driverName : profile!.name;

  @override
  void dispose() {
    _statusSub?.cancel();
    _gpsSub?.cancel();
    super.dispose();
  }

  static const _langKey = 'language';
  final SharedPreferences _prefs;

  DriverScreenId screen = DriverScreenId.home;
  bool online = true;
  bool hasRequest = true;
  bool requestMissed = false; // ১৫ সেকেন্ডে না নিলে true
  bool lastRideCancelled = false; // যাত্রী না আসায় বাতিল হলে true
  int earnings = 640;
  int ridesToday = 8;
  int commissionDue = 96;
  final int commissionLimit = 500;

  TripStep tripStep = TripStep.toPickup;

  /// যাত্রীর কাছে পৌঁছানোর সময় (অপেক্ষা গোনার জন্য)
  DateTime? arrivedAt;

  bool get bangla => S.bangla;

  void setLanguage(bool bangla) {
    S.bangla = bangla;
    _prefs.setString(_langKey, bangla ? 'bn' : 'en');
    go(_afterLanguage);
  }

  void go(DriverScreenId s) {
    screen = s;
    notifyListeners();
  }

  /// ম্যাপে চালকের নিজের জায়গা
  LatLng? me;
  bool goingOnline = false;

  /// অনলাইন না হতে পারলে কারণ
  GeoProblem? geoProblem;
  String? onlineNote;
  StreamSubscription<LatLng>? _gpsSub;
  DateTime _lastSent = DateTime(0);

  Future<void> toggleOnline() async {
    if (!live) {
      online = !online;
      notifyListeners();
      return;
    }
    if (goingOnline) return;
    onlineNote = null;
    if (online) {
      final stopping = _stopOnline();
      notifyListeners();
      return stopping;
    }
    goingOnline = true;
    geoProblem = null;
    notifyListeners();
    try {
      final at = await geo.currentLocation();
      await service.goOnline(at);
      if (status != DriverStatus.approved) {
        await _stopOnline();
        return;
      }
      me = at;
      online = true;
      _lastSent = DateTime.now();
      _gpsSub = service.positions().listen(_moved, onError: (_) => _lost(S.wentOffline));
    } on GeoError catch (e) {
      geoProblem = e.problem;
      onlineNote = switch (e.problem) {
        GeoProblem.locationOff => S.locationOff,
        GeoProblem.denied || GeoProblem.deniedForever => S.locationDenied,
        GeoProblem.failed => S.locationFailed,
      };
    } on OnlineError catch (e) {
      onlineNote = e.problem == OnlineProblem.network ? S.onlineNoNetwork : S.onlineNotAllowed;
    } catch (_) {
      onlineNote = S.onlineNoNetwork;
    } finally {
      goingOnline = false;
      notifyListeners();
    }
  }

  /// লেখায় চাপলে: লোকেশন বন্ধ বা অনুমতি আটকানো থাকলে সেটিং খোলে, নইলে আবার চেষ্টা
  Future<void> fixOnline() async {
    final p = geoProblem;
    if (p == GeoProblem.locationOff || p == GeoProblem.deniedForever) {
      geoProblem = null;
      return geo.openSettings(p!);
    }
    return toggleOnline();
  }

  void _moved(LatLng at) {
    me = at;
    notifyListeners();
    // ফোন ঘন ঘন জানালেও সার্ভারে ৮ সেকেন্ডে একবারের বেশি না, যাতে ফ্রি সীমা আর ডেটা কম লাগে
    final now = DateTime.now();
    if (now.difference(_lastSent) < const Duration(seconds: 8)) return;
    _lastSent = now;
    service.sendLocation(at).catchError((_) => _lost(S.onlineNotAllowed));
  }

  void _lost(String why) {
    if (!online) return;
    _stopOnline();
    onlineNote = why;
    notifyListeners();
  }

  Future<void> _stopOnline() async {
    if (!online && !goingOnline) return;
    online = false;
    // GPS থামার অপেক্ষা না করেই লোকেশন মোছা, যাতে সার্ভারে পুরোনো জায়গা থেকে না যায়
    unawaited(_gpsSub?.cancel());
    _gpsSub = null;
    await service.goOffline();
  }

  void rejectRequest() {
    hasRequest = false;
    requestMissed = false;
    lastRideCancelled = false;
    notifyListeners();
  }

  /// ১৫ সেকেন্ড শেষ, রিকোয়েস্ট পরের কাছের চালকের কাছে চলে গেল
  void missRequest() {
    hasRequest = false;
    requestMissed = true;
    lastRideCancelled = false;
    notifyListeners();
  }

  void showNewRequest() {
    hasRequest = true;
    requestMissed = false;
    lastRideCancelled = false;
    online = true;
    notifyListeners();
  }

  void acceptRequest() {
    tripStep = TripStep.toPickup;
    arrivedAt = null;
    go(DriverScreenId.trip);
  }

  /// যাত্রীর কাছে পৌঁছেছেন: যাত্রীকে জানানো হয়, অপেক্ষা গোনা শুরু
  void arriveAtPickup() {
    tripStep = TripStep.waiting;
    arrivedAt = DateTime.now();
    notifyListeners();
  }

  /// ডেমোতে ৫ মিনিট অপেক্ষা না করে পরীক্ষা করার জন্য
  void skipWaitDemo() {
    arrivedAt = DateTime.now().subtract(noShowWait);
    notifyListeners();
  }

  /// পিন মিলেছে, রাইড শুরু
  void startRide() {
    tripStep = TripStep.riding;
    notifyListeners();
  }

  /// যাত্রী ৫ মিনিটেও আসেননি
  void cancelNoShow() {
    hasRequest = false;
    requestMissed = false;
    lastRideCancelled = true;
    go(DriverScreenId.home);
  }

  /// রাইড শেষ: যাত্রীকে রেটিং দেওয়ার পাতায় যাও
  void endRide() => go(DriverScreenId.rate);

  /// রেটিং জমা: আয়, রাইড আর কমিশন পাওনা বাড়ে
  void finishWithRating(int stars) {
    earnings += demoFare;
    ridesToday++;
    commissionDue += demoCommission;
    hasRequest = false;
    requestMissed = false;
    lastRideCancelled = false;
    go(DriverScreenId.home);
  }
}
