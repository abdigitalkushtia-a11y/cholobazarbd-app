import 'package:flutter/foundation.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// চালকের অ্যাপের স্ক্রিন
enum DriverScreenId { language, home, trip }

/// ডেমোর রাইড-শুরুর পিন। আসল অ্যাপে প্রতি রাইডে নতুন পিন তৈরি হবে।
const demoPin = '4827';

/// চালক রিকোয়েস্ট গ্রহণের জন্য কত সেকেন্ড পাবেন
const requestSeconds = 15;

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
  int earnings = 840;
  int ridesToday = 9;
  int tripStep = 0; // ০ = যাত্রীর কাছে যাচ্ছেন, ১ = রাইড চলছে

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
    notifyListeners();
  }

  /// ১৫ সেকেন্ড শেষ, রিকোয়েস্ট পরের কাছের চালকের কাছে চলে গেল
  void missRequest() {
    hasRequest = false;
    requestMissed = true;
    notifyListeners();
  }

  void showNewRequest() {
    hasRequest = true;
    requestMissed = false;
    online = true;
    notifyListeners();
  }

  void acceptRequest() {
    tripStep = 0;
    go(DriverScreenId.trip);
  }

  void tripNext() {
    if (tripStep == 0) {
      tripStep = 1;
      notifyListeners();
    } else {
      earnings += 95;
      ridesToday++;
      hasRequest = false;
      tripStep = 0;
      go(DriverScreenId.home);
    }
  }
}
