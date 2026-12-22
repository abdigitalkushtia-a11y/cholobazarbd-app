import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

/// অ্যাপের সব স্ক্রিন
enum Screen {
  language,
  login,
  home,
  destination,
  pickOnMap,
  fare,
  search,
  track,
  ride,
  done,
  parcel,
  food,
  cart,
  ordered,
}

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
  AppState(this._prefs, {AuthService? auth, Profile? profile, GeoService? geo, RideStore? rides})
    : geo = geo ?? DemoGeoService(),
      rides = rides ?? DemoRideStore(),
      auth = auth ?? DemoAuthService(signedInAs: demoProfile),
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
    _clearTrip();
    go(Screen.login);
  }

  void go(Screen s) {
    _timer?.cancel();
    screen = s;
    notifyListeners();
  }

  void chooseVehicle(String id) {
    vehicleId = id;
    notifyListeners();
  }

  void choosePay(String id) {
    pay = id;
    notifyListeners();
  }

  /// বুক করার পর চালক খোঁজা, ডেমোতে ২.৫ সেকেন্ড পর চালক পাওয়া যায়
  void findDriver() {
    rating = 0;
    ride = null;
    go(Screen.search);
    _timer = Timer(const Duration(milliseconds: 2500), () {
      if (screen == Screen.search) go(Screen.track);
    });
  }

  // ---------- বুকিং (ধাপ ৩) ----------
  /// ম্যাপ, খোঁজা, রুট
  final GeoService geo;

  /// বুকিং জমা রাখা
  final RideStore rides;

  LatLng? me;
  bool locating = false;
  GeoProblem? geoProblem;

  /// ওঠার জায়গা। null = এখনো জানা নেই (লোকেশন পাওয়া যায়নি)
  Place? pickup;
  Place? drop;

  /// গন্তব্যের পাতায় এখন কোনটা বাছা হচ্ছে: true = ওঠার জায়গা
  bool choosingPickup = false;

  RouteInfo? route;
  FareQuote? quote;
  bool quoting = false;
  String? quoteError;

  bool booking = false;
  String? bookError;

  /// জমা হওয়া রাইড
  BookedRide? ride;
  bool _disposed = false;
  int _quoteNo = 0;

  /// ম্যাপ আর খোঁজা কোন জায়গার আশেপাশে হবে
  LatLng get around => pickup?.point ?? me ?? kushtiaCenter;

  /// চালক খোঁজার পর থেকে যে ভাড়া দেখায় (পার্সেলের ডেমোতে নমুনা ভাড়া)
  int get shownFare => ride?.fare ?? vehicle.fare;

  /// আসল বুকিং জমা আছে, চালক খোঁজা চলছে
  bool get waitingLive => rides.live && ride != null;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// হোম খুললে: নিজের লোকেশন, আর আগের কোনো বুকিং চলছে কি না
  void enterHome() {
    if (me == null) locate();
    _resumeRide();
  }

  Future<void> _resumeRide() async {
    final p = profile;
    if (p == null || !rides.live) return;
    try {
      final r = await rides.active(p);
      if (r == null || profile != p || screen != Screen.home) return;
      _showRide(r);
    } catch (_) {
      // ইন্টারনেট নেই: বুক করার সময় আবার দেখা হবে
    }
  }

  void _showRide(BookedRide r) {
    ride = r;
    pickup = r.pickup;
    drop = r.drop;
    go(Screen.search);
  }

  Future<void> locate() async {
    if (locating) return;
    locating = true;
    geoProblem = null;
    notifyListeners();
    try {
      final p = await geo.currentLocation();
      me = p;
      final named = await geo.placeAt(p);
      // এর মধ্যে নিজে অন্য জায়গা বেছে নিলে সেটাই থাকবে
      pickup ??= named;
    } on GeoError catch (e) {
      geoProblem = e.problem;
    } catch (_) {
      geoProblem = GeoProblem.failed;
    }
    locating = false;
    notifyListeners();
  }

  /// লোকেশনের বার্তায় চাপলে: আটকানো থাকলে সেটিং খোলে, নইলে আবার চেষ্টা
  Future<void> fixLocation() async {
    final p = geoProblem;
    if (p == GeoProblem.locationOff || p == GeoProblem.deniedForever) await geo.openSettings(p!);
    await locate();
  }

  void openDestination({bool forPickup = false}) {
    vehicleId = 'bike';
    choosingPickup = forPickup || pickup == null;
    go(Screen.destination);
  }

  void choosePickup(bool v) {
    choosingPickup = v;
    notifyListeners();
  }

  /// ওঠার জায়গায় আবার নিজের বর্তমান লোকেশন
  Future<void> useMyLocation() async {
    pickup = null;
    await locate();
    if (pickup != null && screen == Screen.destination) placeChosen(pickup!);
  }

  /// তালিকা বা ম্যাপ থেকে একটা জায়গা বাছা হলো
  void placeChosen(Place p) {
    if (choosingPickup) {
      pickup = p;
    } else {
      drop = p;
    }
    if (pickup != null && drop != null) {
      loadQuote();
      go(Screen.fare);
    } else {
      choosingPickup = pickup == null;
      go(Screen.destination);
    }
  }

  /// রুট আর ভাড়া বের করা
  Future<void> loadQuote() async {
    final a = pickup, b = drop;
    if (a == null || b == null) return;
    final no = ++_quoteNo;
    route = null;
    quote = null;
    quoteError = null;
    bookError = null;
    final far = metersBetween(a.point, b.point);
    if (far < 100 || far > 50000) {
      quoting = false;
      quoteError = far < 100 ? S.tooNear : S.tooFar;
      notifyListeners();
      return;
    }
    quoting = true;
    notifyListeners();
    RouteInfo? r;
    FareQuote? q;
    try {
      final rates = rides.rates();
      r = await geo.route(a.point, b.point);
      q = (await rates).quote(r);
    } catch (_) {}
    if (no != _quoteNo) return; // এর মধ্যে অন্য জায়গা বাছা হয়েছে
    quoting = false;
    if (q == null) {
      quoteError = S.routeFailed;
    } else {
      route = r;
      quote = q;
    }
    notifyListeners();
  }

  Future<void> book() async {
    final p = profile, a = pickup, b = drop, r = route, q = quote;
    if (booking || p == null || a == null || b == null || r == null || q == null) return;
    booking = true;
    bookError = null;
    notifyListeners();
    try {
      // আগের বুকিং চলতে থাকলে দ্বিতীয়টা না বানিয়ে সেটাই দেখাও
      final old = await rides.active(p);
      if (old != null) {
        _showRide(old);
        return;
      }
      // আগেরবার ইন্টারনেট ছাড়া ঢুকলে নাম খালি থাকে
      final rider = p.name.isEmpty ? (await auth.restore() ?? p) : p;
      profile = rider;
      final booked = await rides.book(rider, a, b, r, q);
      pay = 'cash';
      if (rides.live) {
        _showRide(booked);
      } else {
        findDriver();
        ride = booked;
      }
    } on FareChanged {
      await loadQuote();
      bookError = S.fareChanged;
    } catch (_) {
      bookError = S.bookFailed;
    } finally {
      booking = false;
      notifyListeners();
    }
  }

  /// বাতিল। না হলে বার্তা ফেরত দেয়।
  Future<String?> cancelRide() async {
    final r = ride;
    if (r != null) {
      try {
        await rides.cancel(r.id);
      } catch (_) {
        return S.cancelFailed;
      }
    }
    ride = null;
    drop = null;
    go(Screen.home);
    return null;
  }

  /// ফোনের ব্যাক বাটন
  void back() {
    if (screen == Screen.search && waitingLive) return; // আগে বাতিল করতে হবে
    if (screen == Screen.pickOnMap || screen == Screen.fare) {
      go(Screen.destination);
    } else {
      go(Screen.home);
    }
  }

  void _clearTrip() {
    ride = null;
    pickup = null;
    drop = null;
    route = null;
    quote = null;
    me = null;
    geoProblem = null;
    _quoteNo++;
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
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
