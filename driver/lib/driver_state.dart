import 'package:flutter/foundation.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// চালকের অ্যাপের স্ক্রিন
enum DriverScreenId { language, home, trip, rate, earnings, history, profile, commission, notices }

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
  DriverState(this._prefs) {
    final saved = _prefs.getString(_langKey);
    if (saved == null) {
      // প্রথমবার: ভাষা বাছাইয়ের স্ক্রিন দেখাও
      screen = DriverScreenId.language;
    } else {
      S.bangla = saved == 'bn';
    }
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
    go(DriverScreenId.home);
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
