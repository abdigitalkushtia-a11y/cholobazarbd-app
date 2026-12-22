import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// চালকের অ্যাপের স্ক্রিন
enum DriverScreenId { language, login, waiting, home, trip, rate, earnings, history, profile, commission, notices }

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
  DriverState(this._prefs, {AuthService? auth, Profile? profile})
      : auth = auth ?? DemoAuthService(signedInAs: demoProfile),
        profile = auth == null ? demoProfile : profile,
        status = auth == null ? DriverStatus.approved : DriverStatus.loading {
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

  /// অ্যাডমিনের অনুমোদনের অবস্থা
  DriverStatus status;
  StreamSubscription<DriverStatus>? _statusSub;

  /// ভাষা বাছাইয়ের পর কোথায় যাবে
  DriverScreenId get _afterLanguage {
    if (profile == null) return DriverScreenId.login;
    return status == DriverStatus.approved ? DriverScreenId.home : DriverScreenId.waiting;
  }

  /// অনুমোদনের অবস্থা দেখতে থাকা: অ্যাডমিন অনুমোদন দিলেই হোমে চলে যাবে
  void _watchStatus() {
    _statusSub?.cancel();
    _statusSub = auth.driverStatus().listen((s) {
      status = s;
      if (s == DriverStatus.none && profile != null) {
        // নতুন চালক: আবেদন জমা (অনুমোদনের অপেক্ষায়)
        auth.registerDriver(profile!).catchError((_) {});
      }
      if (s == DriverStatus.approved && screen == DriverScreenId.waiting) {
        screen = DriverScreenId.home;
      } else if (s != DriverStatus.approved && screen != DriverScreenId.language && screen != DriverScreenId.login) {
        screen = DriverScreenId.waiting;
      }
      notifyListeners();
    }, onError: (_) {});
  }

  /// লগইন শেষ
  void onLogin(Profile p) {
    profile = p;
    status = DriverStatus.loading;
    screen = DriverScreenId.waiting;
    _watchStatus();
    notifyListeners();
  }

  Future<void> logout() async {
    await _statusSub?.cancel();
    _statusSub = null;
    await auth.signOut();
    profile = null;
    status = DriverStatus.loading;
    go(DriverScreenId.login);
  }

  /// প্রোফাইলে দেখানোর নাম (ডেমোতে নমুনা নাম)
  String get displayName => (profile?.name ?? '').isEmpty ? S.driverName : profile!.name;

  @override
  void dispose() {
    _statusSub?.cancel();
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

  void toggleOnline() {
    online = !online;
    notifyListeners();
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
