import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

/// অ্যাপের সব স্ক্রিন
enum Screen { language, login, home, fare, search, track, ride, done, parcel, food, cart, ordered }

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

const vehicles = [Vehicle('bike', 95, 3, 1), Vehicle('auto', 120, 5, 3), Vehicle('car', 220, 8, 4)];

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
  /// [auth] না দিলে (পরীক্ষায়) ডেমো লগইন, আগে থেকেই লগইন করা অবস্থায়।
  AppState(this._prefs, {AuthService? auth, Profile? profile})
      : auth = auth ?? DemoAuthService(signedInAs: demoProfile),
        profile = auth == null ? demoProfile : profile {
    final saved = _prefs.getString(_langKey);
    if (saved == null) {
      // প্রথমবার: ভাষা বাছাইয়ের স্ক্রিন দেখাও
      screen = Screen.language;
    } else {
      S.bangla = saved == 'bn';
      screen = this.profile == null ? Screen.login : Screen.home;
    }
  }

  static const demoProfile = Profile(uid: 'demo', name: '[যাত্রী]', phone: '01700000000');

  /// লগইনের কাজ (Firebase বা ডেমো)
  final AuthService auth;

  /// লগইন করা যাত্রী। null = লগইন হয়নি।
  Profile? profile;

  static const _langKey = 'language';
  final SharedPreferences _prefs;

  Screen screen = Screen.home;
  String vehicleId = 'bike';
  String pay = 'cash';
  int rating = 0;

  /// কার্ট: কোন খাবার (foods তালিকার ক্রম) কয়টা
  final Map<int, int> cart = {};

  /// শেষ অর্ডারের তথ্য (অর্ডারের অবস্থার পাতায় দেখানোর জন্য)
  int lastOrderTotal = 0;
  String lastOrderShop = '';
  int lastOrderItems = 0;

  Timer? _timer;

  int get cartItems => cart.values.fold(0, (a, b) => a + b);
  int get cartTotal => cart.entries.fold(0, (a, e) => a + foods[e.key].price * e.value);
  int countOf(FoodItem f) => cart[foods.indexOf(f)] ?? 0;

  bool get bangla => S.bangla;
  Vehicle get vehicle => vehicles.firstWhere((v) => v.id == vehicleId);
  String get payName => S.payName(pay);

  /// ভাষা বেছে নেওয়া আর মনে রাখা
  void setLanguage(bool bangla) {
    S.bangla = bangla;
    _prefs.setString(_langKey, bangla ? 'bn' : 'en');
    go(profile == null ? Screen.login : Screen.home);
  }

  /// লগইন শেষ (পুরোনো নম্বর বা নতুন নাম দেওয়া)
  void onLogin(Profile p) {
    profile = p;
    go(Screen.home);
  }

  Future<void> logout() async {
    await auth.signOut();
    profile = null;
    cart.clear();
    go(Screen.login);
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
    final i = foods.indexOf(f);
    cart[i] = (cart[i] ?? 0) + 1;
    notifyListeners();
  }

  void removeFood(FoodItem f) {
    final i = foods.indexOf(f);
    final n = (cart[i] ?? 0) - 1;
    if (n <= 0) {
      cart.remove(i);
    } else {
      cart[i] = n;
    }
    // কার্ট খালি হলে কার্টের পাতা থেকে খাবারের তালিকায় ফেরো
    if (cart.isEmpty && screen == Screen.cart) screen = Screen.food;
    notifyListeners();
  }

  void placeOrder(int total) {
    lastOrderTotal = total;
    lastOrderItems = cartItems;
    lastOrderShop = cart.isEmpty ? '' : foods[cart.keys.first].shop;
    cart.clear();
    go(Screen.ordered);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
