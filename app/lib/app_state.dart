import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'driver_search.dart';
import 'shop_bell.dart';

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
  market,
  store,
  medicine,
  cart,
  order,
  errand,
  errandSend,
  errandTrip,
  notices,
  services,
  orders,
  accountType,
  shop,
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

const vehicles = [Vehicle('bike', 95, 3, 1), Vehicle('auto', 120, 5, 4), Vehicle('car', 220, 8, 4)];

const payMethodIds = ['cash', 'bkash', 'nagad'];

/// ডেমোর রাইড-শুরুর পিন। আসল অ্যাপে প্রতি রাইডে নতুন পিন তৈরি হবে।
const demoPin = '4827';

/// কত দূরের দোকান দেখাবে (মিটার, সোজা পথে)
const marketRadius = 10000.0;

/// যাত্রীর অ্যাপের অবস্থা। আসল অ্যাপে তথ্যগুলো সার্ভার থেকে আসবে।
class AppState extends ChangeNotifier {
  /// [auth] না দিলে (পরীক্ষায়) ডেমো লগইন, আগে থেকেই লগইন করা অবস্থায়।
  AppState(this._prefs, {AuthService? auth, Profile? profile, GeoService? geo, RideStore? rides, ShopStore? shops})
    : shops = shops ?? DemoShopStore(),
      geo = geo ?? DemoGeoService(),
      rides = rides ?? DemoRideStore(),
      auth = auth ?? DemoAuthService(signedInAs: demoProfile),
      profile = auth == null ? demoProfile : profile {
    look.apply();
    final saved = _prefs.getString(_langKey);
    if (saved == null) {
      // প্রথমবার: ভাষা বাছাইয়ের স্ক্রিন দেখাও
      screen = Screen.language;
    } else {
      S.bangla = saved == 'bn';
      screen = _root;
    }
    if (profile != null) _watchRules();
    if (shopMode) watchShop();
  }

  /// অ্যাডমিনের "অ্যাপের সেটিং" পাতার নিয়ম, বদলালে সাথে সাথে বসে
  StreamSubscription<AppRules>? _rulesSub;
  void _watchRules() {
    _rulesSub?.cancel();
    _rulesSub = rides.appRules().listen((r) {
      final bike = AppRules.now.bike;
      AppRules.now = r;
      if (r.bike != bike) _loadVehicles();
      notifyListeners();
    }, onError: (_) {});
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

  Timer? _timer;

  bool get bangla => S.bangla;

  /// লাইট, ডার্ক বা ফোনের মতো
  late final look = LookStore(_prefs, LookMode.light);
  void setLook(LookMode m) {
    look.choose(m);
    notifyListeners();
  }

  /// ফোনের নিজের সেটিং বদলেছে
  void phoneLookChanged() {
    look.apply();
    notifyListeners();
  }
  Vehicle get vehicle => vehicles.firstWhere((v) => v.id == vehicleId);
  String get payName => S.payName(pay);

  /// ভাষা বেছে নেওয়া আর মনে রাখা
  void setLanguage(bool bangla) {
    S.bangla = bangla;
    _prefs.setString(_langKey, bangla ? 'bn' : 'en');
    go(_root);
  }

  /// লগইন, যাত্রীর হোম, না দোকান
  Screen get _root => profile == null ? Screen.login : (shopMode ? Screen.shop : Screen.home);

  // ---------- দোকানদার অ্যাকাউন্ট ----------
  final ShopStore shops;
  late PhotoPicker picker = PhotoPicker(_prefs, profile?.uid ?? '');

  /// এই ফোনে এই অ্যাকাউন্ট দোকান হিসেবে চলছে
  bool get shopMode => profile != null && (_prefs.getBool('shop_mode_${profile!.uid}') ?? false);

  Shop? shop;

  /// সার্ভার থেকে দোকানের অবস্থা জানা গেছে (shop null হলে আবেদনই হয়নি)
  bool shopKnown = false;
  bool shopFailed = false;
  int shopTab = 0;

  /// null = এখনো আসেনি
  List<ShopItem>? shopItems;

  /// আবেদনের জন্য তোলা ছবি
  final Map<String, Uint8List> shopPhotos = {};
  bool _shopPicking = false;
  StreamSubscription<Shop?>? _shopSub;
  StreamSubscription<List<ShopItem>>? _itemSub;

  bool get pickingShop => _shopPicking;

  void setShopMode(bool on) {
    _prefs.setBool('shop_mode_${profile!.uid}', on);
    on ? watchShop() : _stopShop();
    go(on ? Screen.shop : Screen.home);
  }

  void openShopTab(int i) {
    shopTab = i;
    notifyListeners();
  }

  void watchShop() {
    _stopShop();
    final uid = profile!.uid;
    void fail(Object _) {
      shopFailed = true;
      notifyListeners();
    }

    _shopSub = shops.watch(uid).listen((s) {
      shop = s;
      shopKnown = true;
      if (s?.status == ShopStatus.approved) {
        _itemSub ??= shops.items(uid).listen((l) {
          shopItems = l;
          notifyListeners();
        }, onError: fail);
        if (s!.kind == 'pharmacy' && medicineRules == null) _loadMedicineRules();
        _orderSub ??= rides.shopOrders(uid).listen(_ordersChanged, onError: fail);
      }
      keepAwake(s?.status == ShopStatus.approved && s!.open);
      notifyListeners();
    }, onError: fail);
    notifyListeners();
  }

  void _stopShop() {
    _shopSub?.cancel();
    _itemSub?.cancel();
    _orderSub?.cancel();
    _bell?.cancel();
    for (final f in _finders.values) {
      f.stop();
    }
    _finders.clear();
    if (_shopSub != null) keepAwake(false);
    _shopSub = null;
    _itemSub = null;
    _orderSub = null;
    _bell = null;
    shopOrders = null;
    shop = null;
    shopItems = null;
    shopKnown = shopFailed = false;
    shopTab = 0;
  }

  // আবেদনের খসড়া: আগে ফোনের, তারপর ফেরত আসা আবেদনের, তারপর শুরুর মান
  String _draft(String field, Object? saved, String start) {
    final d = picker.draft(field);
    return d.isNotEmpty ? d : '${saved ?? start}';
  }

  void saveShopDraft(String field, String value) {
    picker.saveDraft(field, value);
  }

  String get draftName => _draft('name', shop?.name, '');
  String get draftKind => _draft('kind', shop?.kind, shopKinds.first);
  int get draftOpens => int.parse(_draft('opens', shop?.opens, '600'));
  int get draftCloses => int.parse(_draft('closes', shop?.closes, '1320'));
  Place? get draftPlace {
    final p = picker.draft('place').split('|');
    if (p.length < 3) return shop?.place;
    return Place(LatLng(double.parse(p[0]), double.parse(p[1])), p.sublist(2).join('|'));
  }

  /// ম্যাপে দোকানের জায়গা বাছা। লোকেশন জানা থাকলে সেখান থেকে শুরু।
  Future<void> pickShopPlace() async {
    if (draftPlace == null && me == null) await locate();
    if (_disposed || screen != Screen.shop) return;
    _shopPicking = true;
    go(Screen.pickOnMap);
  }

  Future<void> applyShop(Shop s) async {
    await shops.apply(profile!, s);
    shopPhotos.clear();
    await picker.clear();
  }

  /// দোকানের একটা কাজ। না হলে বার্তা ফেরত দেয়।
  Future<String?> shopWork(Future<void> Function() job) async {
    try {
      await job();
      return null;
    } catch (_) {
      return S.actionFailed;
    }
  }

  /// লগইন শেষ (পুরোনো নম্বর বা নতুন নাম দেওয়া)
  void onLogin(Profile p) {
    profile = p;
    picker = PhotoPicker(_prefs, p.uid);
    _watchRules();
    if (shopMode) watchShop();
    go(_root);
  }

  /// নতুন অ্যাকাউন্ট: আগে জানতে চাওয়া যাত্রী, না দোকানদার
  void onNewAccount(Profile p) {
    onLogin(p);
    go(Screen.accountType);
  }

  Future<void> logout() async {
    // আগে শোনা বন্ধ, নইলে লগআউটের পর সার্ভার "অনুমতি নেই" বলে
    _stopShop();
    _rulesSub?.cancel();
    shopPhotos.clear();
    await auth.signOut();
    profile = null;
    _stopMarket();
    _clearTrip();
    go(Screen.login);
  }

  void go(Screen s) {
    _timer?.cancel();
    screen = s;
    notifyListeners();
  }

  /// ভাড়ার পাতায় গাড়ি বাছা
  void chooseVehicle(String id) {
    if (booking || !quotes.containsKey(id)) return;
    vehicleId = id;
    quote = quotes[id];
    bookError = null;
    notifyListeners();
  }

  /// অ্যাডমিন যেসব গাড়ি চালু রেখেছেন
  Set<String> openVehicles = const {'bike'};

  Future<void> _loadVehicles() async {
    try {
      openVehicles = (await rides.vehicleRates()).keys.toSet();
      notifyListeners();
    } catch (_) {
      // নেট নেই: আগের তালিকাই থাকে
    }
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

  /// চালু সব গাড়ির ভাড়া, [quote] তার মধ্যে বাছাটা
  Map<String, FareQuote> quotes = const {};
  bool quoting = false;
  String? quoteError;

  bool booking = false;
  String? bookError;

  /// জমা হওয়া রাইড
  BookedRide? ride;
  bool _disposed = false;
  int _quoteNo = 0;

  /// ম্যাপ আর খোঁজা কোন জায়গার আশেপাশে হবে
  LatLng get around => _shopPicking
      ? draftPlace?.point ?? me ?? kushtiaCenter
      : pickingMarket
      ? errandFrom?.point ?? deliverTo?.point ?? me ?? kushtiaCenter
      : _deliverPicking || errandPick == false
      ? deliverTo?.point ?? me ?? store?.place.point ?? kushtiaCenter
      : pickup?.point ?? me ?? kushtiaCenter;

  // ---------- পার্সেল ----------
  /// এখনকার বুকিংটা পার্সেলের
  bool parcelMode = false;
  String parcelWhat = '', parcelTo = '', parcelPhone = '';
  int parcelKg = parcelWeights.first;

  /// চলতি অর্ডারটা পার্সেল কি না
  bool get isParcel => ride == null ? parcelMode : ride!.parcel != null;
  bool get isOrder => ride?.order != null;
  bool get isErrand => ride?.errand != null;

  bool get parcelReady =>
      pickup != null &&
      drop != null &&
      parcelWhat.trim().length >= 2 &&
      parcelTo.trim().length >= 2 &&
      normalizePhone(parcelPhone) != null;

  Parcel? get _parcel => !parcelMode
      ? null
      : Parcel(
          what: parcelWhat.trim(),
          kg: parcelKg,
          toName: parcelTo.trim(),
          toPhone: normalizePhone(parcelPhone) ?? '',
        );

  void openParcel() {
    // রাইডের জন্য বাছা গন্তব্য পার্সেলে আসবে না
    if (!parcelMode) drop = null;
    parcelMode = true;
    vehicleId = 'bike';
    go(Screen.parcel);
  }

  void pickParcelPlace({required bool pickup}) {
    choosingPickup = pickup;
    go(Screen.destination);
  }

  void quoteParcel() {
    loadQuote();
    go(Screen.fare);
  }

  /// চালক খোঁজার পর থেকে যে ভাড়া দেখায় (ডেমোতে নমুনা ভাড়া)
  int get shownFare => ride?.toPay ?? vehicle.fare;

  /// আসল রাইড চলছে (ডেমো নয়)
  bool get waitingLive => rides.live && ride != null;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// হোম খুললে: নিজের লোকেশন, আর আগের কোনো বুকিং চলছে কি না
  void enterHome() {
    if (me == null) locate();
    _resumeRide();
    _loadOffer();
    _loadVehicles();
  }

  // ---------- প্রোমো (ধাপ ৭) ----------
  /// হোমের ব্যানারে দেখানোর কোড। চালু কোড না থাকলে null, ব্যানারও নেই।
  Promo? offer;

  /// ভাড়ার পাতায় লাগানো কোড
  Promo? promo;
  String? promoNote;
  bool promoBusy = false;

  int get discount => quote == null ? 0 : promo?.discount(quote!.total) ?? 0;
  int get toPay => (quote?.total ?? 0) - discount;

  Future<void> _loadOffer() async {
    final p = profile;
    if (p == null) return;
    try {
      final found = await rides.offerFor(p.uid);
      if (profile != p) return;
      offer = found;
      notifyListeners();
    } catch (_) {
      // নেট নেই: ব্যানার ছাড়াই চলে
    }
  }

  Future<void> applyPromo(String text) async {
    final p = profile, code = toAsciiDigits(text).replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (promoBusy || p == null || code.isEmpty) return;
    promoBusy = true;
    promo = null;
    promoNote = null;
    notifyListeners();
    try {
      // অন্য কোনো চিহ্ন থাকলে সেটা কোডই না
      if (!RegExp(r'^[A-Z0-9]{3,20}$').hasMatch(code)) throw const PromoError(PromoProblem.unknown);
      promo = await rides.promo(p.uid, code);
    } on PromoError catch (e) {
      promoNote = e.problem == PromoProblem.used ? S.promoUsed : S.promoUnknown;
    } catch (_) {
      promoNote = S.actionFailed;
    }
    promoBusy = false;
    notifyListeners();
  }

  void removePromo() {
    promo = null;
    promoNote = null;
    notifyListeners();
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
    _endTrip();
    ride = r;
    pickup = r.pickup;
    drop = r.drop;
    vehicleId = r.vehicle;
    pay = 'cash';
    rating = 0;
    ridePin = '';
    driverStars = null;
    medList = null;
    _medListOf = '';
    _loadPin(r.id);
    _rideSub = rides.watch(r.id).listen(_rideChanged, onError: (_) {});
    _rideChanged(r);
    // দোকানের অর্ডারে চালক খোঁজে দোকানের অ্যাপ
    if (r.order == null && r.status == RideStatus.searching) _finder = DriverSearch(rides, r, notifyListeners);
  }

  // ---------- আসল রাইড (ধাপ ৫) ----------
  StreamSubscription<BookedRide>? _rideSub;
  StreamSubscription<LatLng>? _spotSub;

  /// ম্যাপে চালকের জায়গা
  LatLng? driverAt;
  String ridePin = '';

  /// চালকের গড় তারা, null = নতুন
  double? driverStars;

  DriverSearch? _finder;

  /// কাছে আর কোনো চালক বাকি নেই
  bool get noDriver => _finder?.noDriver ?? false;
  bool get searchTrouble => _finder?.trouble ?? false;

  /// কততম চালককে জিজ্ঞেস করা হচ্ছে
  int get asked => _finder?.asked ?? 0;

  /// রাইড হঠাৎ শেষ হলে হোমে একবার দেখানোর কথা
  String? _homeNote;
  String? takeHomeNote() {
    final n = _homeNote;
    _homeNote = null;
    return n;
  }

  bool finishing = false;

  Future<void> _loadPin(String id) async {
    while (!_disposed && ride?.id == id) {
      try {
        final p = await rides.pin(id);
        if (ride?.id == id) {
          ridePin = p;
          notifyListeners();
        }
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  /// সার্ভারে রাইডের অবস্থা বদলালে স্ক্রিনও বদলায়
  void _rideChanged(BookedRide r) {
    if (_disposed || ride?.id != r.id) return;
    ride = r;
    _finder?.update(r);
    final order = r.order != null, errand = r.errand != null;
    loadMedList();
    final Screen to;
    switch (r.status) {
      case RideStatus.placed || RideStatus.priced || RideStatus.cooking:
        to = Screen.order;
      case RideStatus.searching when order:
        to = Screen.order;
      case RideStatus.searching:
        to = Screen.search;
      case RideStatus.accepted || RideStatus.arrived:
        _followDriver(r);
        to = order ? Screen.order : errand ? Screen.errandTrip : Screen.track;
      case RideStatus.riding:
        _followDriver(r);
        to = order ? Screen.order : errand ? Screen.errandTrip : Screen.ride;
      case RideStatus.done:
        _endTrip();
        to = Screen.done;
      case RideStatus.cancelled:
        _homeNote = switch (r.cancelledBy) {
          'noShow' when order => S.orderNotReady,
          'noShow' when errand => S.listNotBought,
          'shop' when r.order?.med == true => S.medRefused(r.cancelWhy),
          'shop' => S.orderRefused,
          'returned' => S.orderReturned,
          'noShow' => S.noShowForRider,
          'admin' => S.closedByAdmin,
          _ => null,
        };
        _endTrip();
        ride = null;
        drop = null;
        to = Screen.home;
    }
    screen == to ? notifyListeners() : go(to);
  }

  void _followDriver(BookedRide r) {
    if (_spotSub != null) return;
    _spotSub = rides.driverSpot(r).listen((p) {
      driverAt = p;
      notifyListeners();
    }, onError: (_) {});
    rides.rating(r.driverId).then((n) {
      driverStars = n;
      notifyListeners();
    }, onError: (_) {});
  }

  /// শোনা আর খোঁজা বন্ধ
  void _endTrip() {
    _finder?.stop();
    _finder = null;
    _rideSub?.cancel();
    _spotSub?.cancel();
    _rideSub = null;
    _spotSub = null;
    driverAt = null;
  }

  /// "আবার খুঁজুন": সবাইকে নতুন করে জিজ্ঞেস
  Future<String?> searchAgain() async => _finder?.again();

  // ---------- দোকান থেকে কেনা ----------
  /// 'food', 'grocery' বা 'pharmacy'
  String marketKind = 'food';

  /// null = এখনো আসেনি
  List<Shop>? market;
  bool marketFailed = false;
  StreamSubscription<List<Shop>>? _marketSub;

  /// খোলা দোকান আর তার পণ্য
  Shop? store;
  List<ShopItem>? storeItems;
  StreamSubscription<List<ShopItem>>? _storeSub;

  /// কার্ট এক দোকানের, কারণ এক চালক এক দোকান থেকেই আনেন
  String cartShop = '';
  final Map<String, OrderItem> cart = {};
  int get cartCount => cart.values.fold(0, (a, i) => a + i.n);
  int get cartTotal => cart.values.fold(0, (a, i) => a + i.total);
  bool get cartHere => store != null && cartShop == store!.id && cart.isNotEmpty;
  int countOf(String item) => cartHere ? cart[item]?.n ?? 0 : 0;

  /// কোথায় পৌঁছাবে। নিজে না বাছলে এখনকার জায়গা।
  Place? _deliverTo;
  Place? get deliverTo => _deliverTo ?? pickup;
  bool _deliverPicking = false;
  bool get pickingDelivery => _deliverPicking;

  RouteInfo? orderRoute;
  FareQuote? orderQuote;
  ShopRules shopRules = const ShopRules();
  bool orderQuoting = false;
  String? orderProblem;
  int _orderQuoteNo = 0;

  double? metersToShop(Shop s) {
    final from = deliverTo?.point ?? me;
    return from == null ? null : metersBetween(from, s.place.point);
  }

  void openMarket(String kind) {
    marketKind = kind;
    market = null;
    watchMarket();
    go(Screen.market);
    if (pickup == null) locate();
  }

  void watchMarket() {
    _marketSub?.cancel();
    marketFailed = false;
    if (marketKind == 'pharmacy') _loadMedicineRules();
    _marketSub = shops.list(marketKind).listen((l) {
      market = [for (final s in l) if (s.id != profile?.uid) s];
      // খোলা দোকানটা এর মধ্যে বন্ধ হলে সেটাও দেখা যায়
      if (store != null) store = market!.where((s) => s.id == store!.id).firstOrNull ?? store;
      notifyListeners();
    }, onError: (Object _) {
      marketFailed = true;
      notifyListeners();
    });
    notifyListeners();
  }

  void openStore(Shop s) {
    if (s.kind == 'pharmacy') return openMedicine(s);
    store = s;
    storeItems = null;
    watchStore();
    go(Screen.store);
  }

  void watchStore() {
    _storeSub?.cancel();
    marketFailed = false;
    _storeSub = shops.items(store!.id).listen((l) {
      storeItems = l;
      if (cartShop == store?.id) {
        // দাম বদলালে কার্টেও বদলায়, শেষ হলে বা মুছলে কার্ট থেকে যায়
        final now = {for (final i in l) if (i.on) i.id: i};
        cart.removeWhere((id, _) => !now.containsKey(id));
        cart.updateAll((id, o) => OrderItem(id: id, name: now[id]!.name, price: now[id]!.price, n: o.n));
        if (cart.isEmpty && screen == Screen.cart) screen = Screen.store;
      }
      notifyListeners();
    }, onError: (Object _) {
      marketFailed = true;
      notifyListeners();
    });
    notifyListeners();
  }

  void _stopMarket() {
    _marketSub?.cancel();
    _storeSub?.cancel();
    _marketSub = null;
    _storeSub = null;
    market = null;
    store = null;
    storeItems = null;
    cart.clear();
    _deliverTo = null;
    _deliverPicking = false;
    orderRoute = null;
    orderQuote = null;
    orderProblem = null;
    _orderQuoteNo++;
  }

  /// কার্টে একটা বাড়ানো। কিছু জানানোর থাকলে বার্তা ফেরত দেয়।
  String? addItem(ShopItem i) {
    String? note;
    if (cartShop != store!.id) {
      if (cart.isNotEmpty) note = S.cartReplaced;
      cart.clear();
      cartShop = store!.id;
    }
    final n = cart[i.id]?.n ?? 0;
    if (n >= 99 || (n == 0 && cart.length >= 30)) return S.cartFull;
    cart[i.id] = OrderItem(id: i.id, name: i.name, price: i.price, n: n + 1);
    notifyListeners();
    return note;
  }

  void removeItem(String id) {
    final o = cart[id];
    if (o == null) return;
    o.n <= 1 ? cart.remove(id) : cart[id] = OrderItem(id: id, name: o.name, price: o.price, n: o.n - 1);
    // কার্ট খালি হলে কার্টের পাতা থেকে দোকানে ফেরো
    if (cart.isEmpty && screen == Screen.cart) return go(Screen.store);
    notifyListeners();
  }

  void openCart() {
    go(Screen.cart);
    quoteOrder();
  }

  void pickDelivery() {
    _deliverPicking = true;
    go(Screen.pickOnMap);
  }

  /// দোকান থেকে ক্রেতা পর্যন্ত রুট আর ডেলিভারি চার্জ
  Future<void> quoteOrder() async {
    final no = ++_orderQuoteNo;
    orderRoute = null;
    orderQuote = null;
    orderProblem = null;
    orderQuoting = true;
    notifyListeners();
    if (deliverTo == null) await locate();
    if (no != _orderQuoteNo || _disposed) return;
    final a = store?.place, b = deliverTo;
    if (a == null || b == null) {
      orderProblem = S.needDelivery;
    } else if (metersBetween(a.point, b.point) > marketRadius) {
      orderProblem = S.shopTooFar;
    } else {
      try {
        final med = store!.kind == 'pharmacy';
        final rules = await (med ? rides.medicineRules() : rides.shopRules()), rates = await rides.rates();
        final r = await geo.route(a.point, b.point);
        if (no != _orderQuoteNo) return;
        shopRules = rules;
        orderRoute = r;
        orderQuote = rates.quote(r);
        if (!rules.on) orderProblem = med ? S.medicineOff : S.ordersOff;
      } catch (_) {
        if (no != _orderQuoteNo) return;
        orderProblem = S.routeFailed;
      }
    }
    orderQuoting = false;
    notifyListeners();
  }

  /// অর্ডার করার আগে শেষ বাধা, না থাকলে null
  String? get orderStop {
    final s = store;
    if (s == null) return null;
    if (!s.openAt(DateTime.now())) return S.shopNowClosed;
    if (s.kind != 'pharmacy' && cartTotal > shopRules.limit) return S.overLimit(shopRules.limit);
    return orderProblem;
  }

  Future<void> placeOrder() async {
    final p = profile, s = store, b = deliverTo, r = orderRoute, q = orderQuote;
    if (booking || p == null || s == null || b == null || r == null || q == null || orderStop != null) return;
    final med = s.kind == 'pharmacy';
    if (med ? !medReady : !cartHere) return;
    booking = true;
    bookError = null;
    notifyListeners();
    try {
      final old = await rides.active(p);
      if (old != null) {
        _showRide(old);
        return;
      }
      final rider = p.name.isEmpty ? (await auth.restore() ?? p) : p;
      profile = rider;
      final booked = await rides.book(
        rider,
        Place(s.place.point, s.name),
        b,
        r,
        q,
        order: med
            ? ShopOrder(shopId: s.id, name: s.name, phone: s.phone, items: const [], goods: 0, med: true)
            : ShopOrder(shopId: s.id, name: s.name, phone: s.phone, items: [...cart.values], goods: cartTotal),
        medicine: med ? MedicineAsk(items: medItems, photo: medPhoto) : null,
      );
      med ? _clearMedicine() : cart.clear();
      pay = 'cash';
      rides.live ? _showRide(booked) : _demoOrder(booked);
    } on FareChanged {
      // দোকান এর মধ্যে বন্ধ, বা চার্জ, সীমা বদলেছে
      await quoteOrder();
      bookError = med ? S.medDenied : S.orderDenied;
    } catch (_) {
      bookError = S.bookFailed;
    } finally {
      booking = false;
      notifyListeners();
    }
  }

  /// সার্ভার ছাড়া ডেমোতে অর্ডারের ধাপগুলো নিজে থেকে এগোয়
  void _demoOrder(BookedRide r) {
    rating = 0;
    ride = r;
    medList = null;
    _medListOf = '';
    go(Screen.order);
    loadMedList();
    r.order!.med ? _demoPrice(r) : _demoSteps(r);
  }

  /// ফার্মেসি দাম জানাল, এরপর ক্রেতার উত্তরের অপেক্ষা
  void _demoPrice(BookedRide r) {
    _timer = Timer(const Duration(seconds: 4), () async {
      if (ride?.id != r.id || screen != Screen.order) return;
      final asked = (await rides.medicineList(r.id)).items;
      medList = MedicineList(
        rx: medList?.rx ?? false,
        items: [
          for (final i in asked.isEmpty ? [MedicineItem(S.medItemHint, S.medQtyHint)] : asked)
            MedicineItem(i.name, i.qty, 40),
        ],
      );
      ride = ride!.copyWith(status: RideStatus.priced, order: r.order!.priced(medList!.goods));
      notifyListeners();
    });
  }

  void _demoSteps(BookedRide r) {
    final steps = [RideStatus.cooking, RideStatus.searching, RideStatus.accepted, RideStatus.riding, RideStatus.done];
    _timer = Timer.periodic(const Duration(seconds: 4), (t) {
      if (ride?.id != r.id || screen != Screen.order) return t.cancel();
      final next = steps.removeAt(0);
      ride = ride!.copyWith(status: next);
      next == RideStatus.done ? go(Screen.done) : notifyListeners();
    });
  }

  // ---------- ওষুধ ----------
  /// null = এখনো জানা যায়নি
  ShopRules? medicineRules;

  /// ওষুধের নাম আর কয়টা, যেমন লেখা হয়েছে
  List<(String, String)> medRows = [('', '')];
  Uint8List? medPhoto;
  List<MedicineItem> get medItems => [
    for (final (name, qty) in medRows)
      if (name.trim().isNotEmpty) MedicineItem(name.trim(), qty.trim()),
  ];
  bool get medReady => medPhoto != null || medItems.isNotEmpty;

  /// চলতি অর্ডারের ওষুধ, দাম বসলে দামসহ
  MedicineList? medList;
  bool medListFailed = false, confirming = false;
  String _medListOf = '';

  void _loadMedicineRules() {
    rides.medicineRules().then((r) {
      medicineRules = r;
      notifyListeners();
    }, onError: (Object _) {
      marketFailed = true;
      notifyListeners();
    });
  }

  void openMedicine(Shop s) {
    store = s;
    bookError = null;
    go(Screen.medicine);
    quoteOrder();
    // ক্যামেরা খুললে Android অ্যাপ বন্ধ করে দিতে পারে, তাই তোলা ছবিটা ফিরিয়ে আনা
    if (medPhoto == null) {
      picker.restore(const ['rx']).then((found) {
        medPhoto ??= found['rx'];
        notifyListeners();
      }, onError: (Object _) {});
    }
  }

  /// ছবি নেওয়া। না হলে বার্তা ফেরত দেয়।
  Future<String?> pickRx({required bool camera}) async {
    try {
      final bytes = await picker.pick('rx', camera: camera);
      if (bytes == null) return null;
      if (bytes.length > maxPhotoBytes) return S.photoTooBig;
      medPhoto = bytes;
      notifyListeners();
      return null;
    } catch (_) {
      return S.photoFailed;
    }
  }

  void removeRx() {
    medPhoto = null;
    picker.forget('rx');
    notifyListeners();
  }

  void _clearMedicine() {
    medRows = [('', '')];
    medPhoto = null;
    picker.forget('rx');
  }

  /// ওষুধের তালিকা আনা: অর্ডার খুললে একবার, আর ফার্মেসি দাম বসালে আরেকবার
  Future<void> loadMedList({bool again = false}) async {
    final r = ride;
    if (r?.order?.med != true) return;
    final key = '${r!.id}${r.status == RideStatus.placed ? '' : '+'}';
    if (key == _medListOf && !again) return;
    _medListOf = key;
    medListFailed = false;
    if (again) notifyListeners();
    try {
      final l = await rides.medicineList(r.id);
      if (_medListOf != key) return;
      medList = l;
    } catch (_) {
      if (_medListOf != key) return;
      medListFailed = true;
    }
    if (!_disposed) notifyListeners();
  }

  /// ক্রেতা দাম মেনে নিলেন। না হলে বার্তা ফেরত দেয়।
  Future<String?> confirmMedicine() async {
    final r = ride;
    if (r == null || confirming) return null;
    if (!rides.live) {
      _demoSteps(r);
      return null;
    }
    confirming = true;
    notifyListeners();
    try {
      await rides.confirmMedicine(r.id);
      return null;
    } catch (_) {
      return S.medConfirmFailed;
    } finally {
      confirming = false;
      notifyListeners();
    }
  }

  // ---------- লিস্ট দিয়ে বাজার ----------
  /// লিস্টের সারি: জিনিস আর কতটুকু। জায়গা বাছতে গেলে যেন না হারায়, তাই এখানে থাকে।
  List<(String, String)> errandRows = [('', '')];
  String errandLimit = '';
  Place? errandFrom;

  /// এখন কোন জায়গা বাছা হচ্ছে: true = বাজার, false = কোথায় পৌঁছাবে, null = কোনোটা না
  bool? errandPick;
  bool get pickingMarket => errandPick == true;
  ErrandRules errandRules = const ErrandRules();
  RouteInfo? errandRoute;
  FareQuote? errandQuote;
  bool errandQuoting = false;
  String? errandProblem;
  int _errandNo = 0;

  List<ErrandItem> get errandItems => [
    for (final (name, qty) in errandRows)
      if (name.trim().isNotEmpty) ErrandItem(name.trim(), qty.trim()),
  ];
  int get errandMax => int.tryParse(toAsciiDigits(errandLimit.trim())) ?? 0;

  /// লিস্টে কী বাকি, না থাকলে null
  String? get errandListStop => !errandRules.on
      ? S.listOff
      : errandItems.isEmpty
      ? S.needItems
      : errandMax < 1
      ? S.needLimit
      : errandMax > errandRules.limit
      ? S.limitTooHigh(errandRules.limit)
      : null;

  void openErrand() {
    go(Screen.errand);
    if (pickup == null) locate();
    // সীমা আর চালু কি না আগেই জানা, নেট না থাকলে পরের পাতায় আবার দেখা হয়
    rides.errandRules().then((r) {
      errandRules = r;
      notifyListeners();
    }, onError: (_) {});
  }

  void openErrandSend() {
    go(Screen.errandSend);
    quoteErrand();
  }

  void pickErrandPlace({required bool market}) {
    errandPick = market;
    go(Screen.destination);
  }

  /// বাজার থেকে ক্রেতা পর্যন্ত রুট আর দুই চার্জ
  Future<void> quoteErrand() async {
    final no = ++_errandNo;
    errandRoute = null;
    errandQuote = null;
    errandProblem = null;
    bookError = null;
    final a = errandFrom;
    errandQuoting = a != null;
    notifyListeners();
    if (a == null) return;
    if (deliverTo == null) await locate();
    if (no != _errandNo || _disposed) return;
    final b = deliverTo;
    if (b == null) {
      errandProblem = S.needDelivery;
    } else if (metersBetween(a.point, b.point) > marketRadius) {
      errandProblem = S.marketTooFar;
    } else {
      try {
        final rules = await rides.errandRules(), rates = await rides.rates();
        final r = await geo.route(a.point, b.point);
        if (no != _errandNo) return;
        errandRules = rules;
        errandRoute = r;
        errandQuote = rates.quote(r, extra: rules.fee);
      } catch (_) {
        if (no != _errandNo) return;
        errandProblem = S.routeFailed;
      }
    }
    errandQuoting = false;
    notifyListeners();
  }

  /// পাঠানোর আগে শেষ বাধা, না থাকলে null
  String? get errandStop => errandFrom == null ? S.needMarket : errandProblem ?? errandListStop;

  Future<void> sendErrand() async {
    final p = profile, a = errandFrom, b = deliverTo, r = errandRoute, q = errandQuote;
    if (booking || p == null || a == null || b == null || r == null || q == null || errandStop != null) return;
    booking = true;
    bookError = null;
    notifyListeners();
    try {
      final old = await rides.active(p);
      if (old != null) {
        _showRide(old);
        return;
      }
      final rider = p.name.isEmpty ? (await auth.restore() ?? p) : p;
      profile = rider;
      final booked = await rides.book(
        rider,
        a,
        b,
        r,
        q,
        errand: Errand(items: errandItems, limit: errandMax, fee: errandRules.fee),
      );
      pay = 'cash';
      rides.live ? _showRide(booked) : _demoErrand(booked);
    } on FareChanged {
      await quoteErrand();
      bookError = S.listDenied;
    } catch (_) {
      bookError = S.bookFailed;
    } finally {
      booking = false;
      notifyListeners();
    }
  }

  void _demoErrand(BookedRide r) {
    rating = 0;
    ride = r;
    go(Screen.errandTrip);
    final steps = [RideStatus.accepted, RideStatus.arrived, RideStatus.riding, RideStatus.done];
    _timer = Timer.periodic(const Duration(seconds: 4), (t) {
      if (ride?.id != r.id || screen != Screen.errandTrip) return t.cancel();
      final next = steps.removeAt(0), e = ride!.errand!;
      ride = ride!.copyWith(
        status: next,
        errand: next == RideStatus.riding ? e.withBill([for (final _ in e.items) e.limit ~/ e.items.length]) : null,
      );
      next == RideStatus.done ? go(Screen.done) : notifyListeners();
    });
  }

  void _clearErrand() {
    errandRows = [('', '')];
    errandLimit = '';
    errandFrom = null;
    errandPick = null;
    errandRoute = null;
    errandQuote = null;
    errandProblem = null;
    _errandNo++;
  }

  // ---------- দোকানদারের কাছে অর্ডার ----------
  /// চলতি অর্ডার, null = এখনো আসেনি
  List<BookedRide>? shopOrders;
  StreamSubscription<List<BookedRide>>? _orderSub;
  final _finders = <String, DriverSearch>{};
  Timer? _bell;
  int get newOrders => shopOrders?.where((r) => r.status == RideStatus.placed).length ?? 0;
  DriverSearch? finderOf(String id) => _finders[id];

  void _ordersChanged(List<BookedRide> l) {
    if (_disposed) return;
    final before = newOrders;
    shopOrders = l;
    for (final r in l) {
      if (r.status == RideStatus.searching) {
        _finders[r.id]?.update(r);
        _finders[r.id] ??= DriverSearch(
          rides,
          r,
          notifyListeners,
          others: () => {for (final f in _finders.values) if (f.ride.id != r.id && f.asking.isNotEmpty) f.asking},
        );
      }
    }
    _finders.removeWhere((id, f) {
      if (l.any((r) => r.id == id && r.status == RideStatus.searching)) return false;
      f.stop();
      return true;
    });
    // উত্তর না দেওয়া পর্যন্ত ২০ সেকেন্ড পরপর বাজে
    if (newOrders > before) ringShop();
    if (newOrders == 0) {
      _bell?.cancel();
      _bell = null;
    } else {
      _bell ??= Timer.periodic(const Duration(seconds: 20), (_) => ringShop());
    }
    notifyListeners();
  }

  /// রাইড শেষের পাতা থেকে হোমে। তারা দিলে জমা হয়।
  Future<String?> finishRide() async {
    if (finishing) return null;
    final r = ride;
    String? note;
    if (waitingLive && rating > 0) {
      finishing = true;
      notifyListeners();
      try {
        await rides.rateDriver(r!, rating);
      } catch (_) {
        note = S.ratingNotSaved;
      }
      finishing = false;
    }
    _leaveRide();
    return note;
  }

  void _leaveRide() {
    if (ride?.status == RideStatus.done) {
      removePromo();
      if (isParcel) _clearParcel();
      if (isErrand) _clearErrand();
    }
    _endTrip();
    ride = null;
    parcelMode = false;
    drop = null;
    go(Screen.home);
  }

  // স্ক্রিনে দেখানোর তথ্য: আসল রাইডে সার্ভারের, ডেমোতে নমুনা
  String get driverName => waitingLive ? ride!.driverName : S.driverName;
  String get driverPlate => waitingLive ? ride!.driverPlate : S.bikePlate;

  /// যেমন "অটো · সবুজ ইজিবাইক"; আগের রাইডে মডেল নেই
  String get driverCar => [vehicle.name, if (waitingLive && ride!.driverModel.isNotEmpty) ride!.driverModel].join(' · ');
  String get driverRating => !waitingLive
      ? S.driverRating
      : driverStars == null
      ? S.newPerson
      : digits(driverStars!.toStringAsFixed(1));
  String get pin => waitingLive ? ridePin.padRight(4, '·') : demoPin;

  /// চালক থেকে ওঠার জায়গা বা গন্তব্য কত মিটার। এখনো জানা না গেলে null।
  double? get metersToGo => ride == null || driverAt == null
      ? null
      : metersBetween(driverAt!, ride!.status == RideStatus.riding ? ride!.drop.point : ride!.pickup.point);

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
    // কার্ট খোলার পর জায়গা জানা গেলে তখন চার্জ হিসাব
    if (screen == Screen.errandSend && !errandQuoting && errandQuote == null && deliverTo != null) quoteErrand();
    if ((screen == Screen.cart || screen == Screen.medicine) && !orderQuoting && orderQuote == null && deliverTo != null) quoteOrder();
  }

  /// লোকেশনের বার্তায় চাপলে: আটকানো থাকলে সেটিং খোলে, নইলে আবার চেষ্টা
  Future<void> fixLocation() async {
    final p = geoProblem;
    if (p == GeoProblem.locationOff || p == GeoProblem.deniedForever) await geo.openSettings(p!);
    await locate();
  }

  void openDestination({bool forPickup = false, String vehicle = 'bike'}) {
    if (parcelMode) drop = null;
    parcelMode = false;
    vehicleId = vehicle;
    errandPick = null;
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
    if (_shopPicking) {
      _shopPicking = false;
      saveShopDraft('place', '${p.point.latitude}|${p.point.longitude}|${p.title}');
      return go(Screen.shop);
    }
    if (_deliverPicking) {
      _deliverPicking = false;
      _deliverTo = p;
      if (store?.kind == 'pharmacy') return openMedicine(store!);
      return openCart();
    }
    if (errandPick case final market?) {
      errandPick = null;
      market ? errandFrom = p : _deliverTo = p;
      return openErrandSend();
    }
    if (choosingPickup) {
      pickup = p;
    } else {
      drop = p;
    }
    if (parcelMode) {
      go(Screen.parcel);
    } else if (pickup != null && drop != null) {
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
    quotes = const {};
    quoteError = null;
    bookError = null;
    final far = metersBetween(a.point, b.point);
    if (far < 100 || far > AppRules.now.maxKm * 1000) {
      quoting = false;
      quoteError = far < 100 ? S.tooNear : S.tooFar;
      notifyListeners();
      return;
    }
    quoting = true;
    notifyListeners();
    RouteInfo? r;
    var all = const <String, FareQuote>{};
    var off = false, noRides = false;
    try {
      final parcel = parcelMode ? await rides.parcelRules() : null;
      if (parcel?.on == false) {
        off = true;
      } else {
        // পার্সেল শুধু বাইকে যায়
        final rates = parcel == null ? rides.vehicleRates() : rides.rates().then((b) => {'bike': b});
        final (way, now) = await (geo.route(a.point, b.point), rates).wait;
        r = way;
        noRides = now.isEmpty; // অ্যাডমিন সব গাড়িই বন্ধ রেখেছেন
        all = {for (final e in now.entries) e.key: e.value.quote(way, extra: parcel?.extra(parcelKg) ?? 0)};
      }
    } catch (_) {}
    if (no != _quoteNo) return; // এর মধ্যে অন্য জায়গা বাছা হয়েছে
    quoting = false;
    if (off) {
      quoteError = S.parcelOff;
    } else if (noRides) {
      quoteError = S.ridesOff;
    } else if (all.isEmpty) {
      quoteError = S.routeFailed;
    } else {
      route = r;
      quotes = all;
      if (parcelMode) {
        vehicleId = 'bike';
      } else {
        openVehicles = all.keys.toSet();
        if (!all.containsKey(vehicleId)) {
          final other = all.keys.first;
          bookError = S.vehicleGone(vehicleId, other);
          vehicleId = other;
        }
      }
      quote = all[vehicleId];
    }
    notifyListeners();
  }

  Future<void> book() async {
    final p = profile, a = pickup, b = drop, r = route, q = quote;
    final car = vehicleId;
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
      final booked = await rides.book(rider, a, b, r, q, promo: promo, parcel: _parcel, vehicle: car);
      pay = 'cash';
      if (rides.live) {
        _showRide(booked);
      } else {
        findDriver();
        ride = booked;
      }
    } on FareChanged {
      // ভাড়ার রেট বদলেছে, অথবা এর মধ্যে কোডের মেয়াদ শেষ
      final code = promo?.code;
      if (code != null) await applyPromo(code);
      await loadQuote();
      if (quoteError == null && bookError == null && (code == null || promo != null)) bookError = S.fareChanged;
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
    _leaveRide();
    return null;
  }

  /// ফোনের ব্যাক বাটন
  void back() {
    // আসল রাইডের মাঝে ব্যাক কাজ করে না, আগে বাতিল করতে হবে
    if (waitingLive && const [Screen.search, Screen.track, Screen.ride, Screen.order, Screen.errandTrip].contains(screen)) return;
    if (screen == Screen.done) return _leaveRide();
    if (_shopPicking) {
      _shopPicking = false;
      return go(Screen.shop);
    }
    if (_deliverPicking) {
      _deliverPicking = false;
      return go(store?.kind == 'pharmacy' ? Screen.medicine : Screen.cart);
    }
    if (errandPick != null && screen == Screen.destination) {
      errandPick = null;
      return go(Screen.errandSend);
    }
    go(switch (screen) {
      Screen.market || Screen.orders => Screen.services,
      Screen.store || Screen.medicine => Screen.market,
      Screen.errand => Screen.market,
      Screen.errandSend => Screen.errand,
      Screen.cart => Screen.store,
      Screen.pickOnMap => Screen.destination,
      Screen.fare || Screen.destination when parcelMode => Screen.parcel,
      Screen.fare => Screen.destination,
      Screen.parcel => Screen.services,
      _ => _root,
    });
  }

  void _clearParcel() {
    parcelMode = false;
    parcelWhat = parcelTo = parcelPhone = '';
    parcelKg = parcelWeights.first;
  }

  void _clearTrip() {
    _endTrip();
    _clearParcel();
    _clearErrand();
    medRows = [('', '')];
    medPhoto = null;
    medList = null;
    _medListOf = '';
    ride = null;
    pickup = null;
    drop = null;
    route = null;
    quote = null;
    quotes = const {};
    vehicleId = 'bike';
    me = null;
    geoProblem = null;
    offer = promo = null;
    promoNote = null;
    _quoteNo++;
  }

  void rate(int stars) {
    rating = stars;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _endTrip();
    _stopShop();
    _stopMarket();
    _rulesSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}
