import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

/// অ্যাপের সব স্ক্রিন
enum Screen { language, home, fare, search, track, ride, done, parcel, food, cart, ordered }

class Vehicle {
  const Vehicle(this.id, this.fare, this.etaMinutes, this.seats);
  final String id;
  final int fare;
  final int etaMinutes;
  final int seats;

  String get name => S.vehicleName(id);
  String get eta => S.vehicleEta(etaMinutes, seats);
}

class FoodItem {
  const FoodItem(this.nameBn, this.nameEn, this.shopBn, this.shopEn, this.price, this.tint);
  final String nameBn;
  final String nameEn;
  final String shopBn;
  final String shopEn;
  final int price;
  final int tint;

  String get name => S.bangla ? nameBn : nameEn;
  String get shop => S.bangla ? shopBn : shopEn;
}

const vehicles = [
  Vehicle('bike', 95, 3, 1),
  Vehicle('auto', 120, 5, 3),
  Vehicle('car', 220, 8, 4),
];

const payMethodIds = ['cash', 'bkash', 'nagad'];

const foods = [
  FoodItem('কাচ্চি বিরিয়ানি', 'Kacchi Biryani', '[রেস্টুরেন্ট ১]', '[Restaurant 1]', 280, 0xFFF6D9B8),
  FoodItem('চিকেন বার্গার', 'Chicken Burger', '[রেস্টুরেন্ট ২]', '[Restaurant 2]', 180, 0xFFD6E6F2),
  FoodItem('তিলের খাজা (২৫০ গ্রাম)', 'Tiler Khaja (250 g)', '[মিষ্টির দোকান]', '[Sweet shop]', 120, 0xFFF3D7DE),
  FoodItem('মোরগ পোলাও', 'Morog Polao', '[রেস্টুরেন্ট ১]', '[Restaurant 1]', 220, 0xFFE4E9C9),
];

/// ডেমোর রাইড-শুরুর পিন। আসল অ্যাপে প্রতি রাইডে নতুন পিন তৈরি হবে।
const demoPin = '4827';

/// যাত্রীর অ্যাপের অবস্থা। আসল অ্যাপে তথ্যগুলো সার্ভার থেকে আসবে।
class AppState extends ChangeNotifier {
  AppState(this._prefs) {
    final saved = _prefs.getString(_langKey);
    if (saved == null) {
      // প্রথমবার: ভাষা বাছাইয়ের স্ক্রিন দেখাও
      screen = Screen.language;
    } else {
      S.bangla = saved == 'bn';
    }
  }

  static const _langKey = 'language';
  final SharedPreferences _prefs;

  Screen screen = Screen.home;
  String vehicleId = 'bike';
  String pay = 'cash';
  int rating = 0;
  int cartItems = 0;
  int cartTotal = 0;
  Timer? _timer;

  bool get bangla => S.bangla;
  Vehicle get vehicle => vehicles.firstWhere((v) => v.id == vehicleId);
  String get payName => S.payName(pay);

  /// ভাষা বেছে নেওয়া আর মনে রাখা
  void setLanguage(bool bangla) {
    S.bangla = bangla;
    _prefs.setString(_langKey, bangla ? 'bn' : 'en');
    go(Screen.home);
  }

  void go(Screen s) {
    _timer?.cancel();
    screen = s;
    notifyListeners();
  }

  void chooseVehicle(String id, {bool openFare = false}) {
    vehicleId = id;
    if (openFare) screen = Screen.fare;
    notifyListeners();
  }

  void choosePay(String id) {
    pay = id;
    notifyListeners();
  }

  /// বুক করার পর চালক খোঁজা, ডেমোতে ২.৫ সেকেন্ড পর চালক পাওয়া যায়
  void findDriver() {
    rating = 0;
    go(Screen.search);
    _timer = Timer(const Duration(milliseconds: 2500), () {
      if (screen == Screen.search) go(Screen.track);
    });
  }

  void rate(int stars) {
    rating = stars;
    notifyListeners();
  }

  void addFood(FoodItem f) {
    cartItems++;
    cartTotal += f.price;
    notifyListeners();
  }

  void placeOrder() {
    cartItems = 0;
    cartTotal = 0;
    go(Screen.ordered);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
