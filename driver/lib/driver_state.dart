import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart' show ChangeNotifier, DateUtils;
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'driver_service.dart';

/// চালকের অ্যাপের স্ক্রিন
enum DriverScreenId { language, login, apply, waiting, home, trip, rate, earnings, history, profile, commission, notices }

/// ডেমোর রাইড-শুরুর পিন। আসল অ্যাপে প্রতি রাইডে নতুন পিন তৈরি হবে।
const demoPin = '4827';

/// যাত্রী না এলে কতক্ষণ পর বাতিল করা যাবে
Duration get noShowWait => Duration(minutes: AppRules.now.noShow);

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
      // আসল আয় আর কমিশন সার্ভার থেকে আসে। নমুনা সংখ্যা দেখানো হবে না।
      online = hasRequest = false;
      earnings = ridesToday = commissionDue = 0;
    }
    look.apply();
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
      if (r.status != DriverStatus.approved && live) {
        _forgetTrip();
        _stopOnline();
      }
      if (changed && screen != DriverScreenId.language && screen != DriverScreenId.login) screen = _afterLanguage;
      notifyListeners();
      if (r.status == DriverStatus.approved && live && !_restored) {
        _restored = true;
        loadTrips();
        _watchMoney();
        _restoreTrip();
      }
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
    _forgetTrip();
    _restored = false;
    _stopMoney();
    trips = [];
    earnings = live ? 0 : earnings;
    ridesToday = live ? 0 : ridesToday;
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
    _disposed = true;
    _statusSub?.cancel();
    _stopMoney();
    _gpsSub?.cancel();
    _offersSub?.cancel();
    _tripSub?.cancel();
    _beat?.cancel();
    _trackTimer?.cancel();
    super.dispose();
  }

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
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
  MoneyRules money = const MoneyRules();
  int get commissionLimit => money.limit;

  /// পাওনা সীমায় পৌঁছেছে: নতুন রাইড বন্ধ, চলতে থাকা রাইড শেষ করা যায়
  bool get blocked => live && commissionDue >= commissionLimit;
  StreamSubscription<int>? _dueSub;
  StreamSubscription<MoneyRules>? _rulesSub;
  StreamSubscription<AppRules>? _appRulesSub;

  void _watchMoney() {
    _stopMoney();
    _dueSub = service.due().listen((n) {
      commissionDue = n;
      _checkBlocked();
    }, onError: (_) {});
    _rulesSub = service.moneyRules().listen((m) {
      money = m;
      _checkBlocked();
    }, onError: (_) {});
    // অ্যাডমিনের "অ্যাপের সেটিং": রিকোয়েস্টের সময় আর অপেক্ষার মিনিট
    _appRulesSub = service.appRules().listen((r) {
      AppRules.now = r;
      notifyListeners();
    }, onError: (_) {});
  }

  void _stopMoney() {
    _dueSub?.cancel();
    _rulesSub?.cancel();
    _appRulesSub?.cancel();
    if (live) commissionDue = 0;
  }

  void _checkBlocked() {
    if (blocked && trip == null) _stopOnline();
    notifyListeners();
  }

  /// রাইড থেকে বেরিয়ে: আবার খালি, বা পাওনা সীমায় থাকলে অফলাইন
  void _afterTrip() {
    if (blocked) {
      _stopOnline();
    } else {
      _share(me);
    }
  }

  TripStep tripStep = TripStep.toPickup;

  /// যাত্রীর কাছে পৌঁছানোর সময় (অপেক্ষা গোনার জন্য)
  DateTime? arrivedAt;

  bool get bangla => S.bangla;

  /// লাইট, ডার্ক বা ফোনের মতো। না বাছলে আগের মতোই ডার্ক।
  late final look = LookStore(_prefs, LookMode.dark);
  void setLook(LookMode m) {
    look.choose(m);
    notifyListeners();
  }

  /// ফোনের নিজের সেটিং বদলেছে
  void phoneLookChanged() {
    look.apply();
    notifyListeners();
  }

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
    if (blocked && !online && trip == null) return; // কারণটা হোমে লেখা থাকে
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
      // থেমে থাকলে কিছু ফোন নতুন লোকেশন দেয় না, তাই মিনিটে একবার "আছি" জানানো
      _beat = Timer.periodic(const Duration(minutes: 1), (_) => _send(me!));
      homeNote = null;
      _seenOffer = '';
      _offersSub = service.offers().listen(_offerChanged, onError: (_) {});
      _share(at);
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
    if (trip?.status == RideStatus.riding) _track?.add(at);
    notifyListeners();
    // ফোন ঘন ঘন জানালেও সার্ভারে ৮ সেকেন্ডে একবারের বেশি না, যাতে ফ্রি সীমা আর ডেটা কম লাগে
    final now = DateTime.now();
    if (now.difference(_lastSent) < const Duration(seconds: 8)) return;
    _lastSent = now;
    _send(at);
  }

  void _send(LatLng at) {
    service.sendLocation(at).catchError((_) => _lost(S.onlineNotAllowed));
    _share(at);
  }

  /// রাইডে থাকলে শুধু সেই যাত্রীকে জায়গা দেখানো, নইলে "খালি আছি" জানানো
  void _share(LatLng? at) {
    if (!live) return;
    final t = trip;
    final sending = t == null
        ? service.setFree(online ? at : null)
        : t.status == RideStatus.done
        ? service.setFree(null)
        : service.sendTripSpot(t, at);
    sending.catchError((_) {});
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
    _beat?.cancel();
    unawaited(_offersSub?.cancel());
    _offersSub = null;
    offer = null;
    hasRequest = false;
    await service.goOffline();
  }

  // ---------- আসল রাইড (ধাপ ৫) ----------
  StreamSubscription<BookedRide?>? _offersSub;
  StreamSubscription<BookedRide>? _tripSub;
  Timer? _beat;
  bool _restored = false;

  /// এখন যে রিকোয়েস্ট দেখানো হচ্ছে, আর যে রাইড চলছে
  BookedRide? offer, trip;
  String _seenOffer = '';

  /// সার্ভারে কাজ চলছে, বাটন আবার চাপা যাবে না
  bool busy = false;

  /// রিকোয়েস্ট বা রাইড হঠাৎ শেষ হলে হোমে দেখানোর কথা
  String? homeNote;

  /// যাত্রীর গড় তারা, null = নতুন
  double? passengerStars;

  /// এই মাস আর গত মাসের শেষ হওয়া রাইড
  List<BookedRide> trips = [];

  BookedRide? get _shown => trip ?? offer;
  int get fare => live ? _shown?.fare ?? 0 : demoFare;
  int get discount => live ? _shown?.discount ?? 0 : 0;

  /// যাত্রীর কাছ থেকে হাতে যত নিতে হবে
  int get cash => fare - discount + (live ? _shown?.goods ?? 0 : 0);

  /// দোকানের অর্ডার হলে কোন দোকান, কী জিনিস
  ShopOrder? get order => live ? _shown?.order : null;

  /// লিস্ট দিয়ে বাজার হলে কী কী কিনতে হবে
  Errand? get errand => live ? _shown?.errand : null;

  /// ক্রেতার পিন শেষে লাগে (দোকানের অর্ডার, বাজারের লিস্ট)
  bool get pinAtEnd => live && (_shown?.pinAtEnd ?? false);

  /// পার্সেল হলে জিনিস আর প্রাপক, সাধারণ রাইডে null
  Parcel? get parcel => live ? _shown?.parcel : null;
  String get passengerName => live ? _shown?.riderName ?? '' : S.passengerName;
  String get passengerRating => !live
      ? S.passengerRatingValue
      : passengerStars == null
      ? S.newPerson
      : digits(passengerStars!.toStringAsFixed(1));
  String get pickupName => live ? _shown?.pickup.title ?? '' : S.pickupPlace;
  String get dropName => live ? _shown?.drop.title ?? '' : S.dropPlace;

  /// ওঠার জায়গা (রাইড চললে গন্তব্য) কত মিটার দূরে
  double get metersToGo {
    final r = _shown;
    if (r == null || me == null) return 0;
    return metersBetween(me!, r.status == RideStatus.riding ? r.drop.point : r.pickup.point);
  }

  Future<void> loadTrips() async {
    try {
      final all = await service.finishedRides();
      trips = all;
      final now = DateTime.now();
      final today = all.where((r) => r.endedAt == null || DateUtils.isSameDay(r.endedAt, now));
      ridesToday = today.length;
      earnings = today.fold(0, (a, r) => a + r.fare - (r.commission ?? 0));
      notifyListeners();
    } catch (_) {
      // নেট নেই: পরের রাইড শেষে আবার আনা হবে
    }
  }

  /// রাইডের মাঝে অ্যাপ বন্ধ হয়ে গেলে, খুললে সেই রাইডেই ফেরা
  Future<void> _restoreTrip() async {
    for (var i = 0; i < 5 && !_disposed && trip == null && status == DriverStatus.approved; i++) {
      try {
        final r = await service.activeTrip();
        if (r == null || trip != null) return;
        _takeTrip(r);
        if (!online) await toggleOnline(); // যাত্রী যেন আবার চালককে ম্যাপে দেখেন
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  void _offerChanged(BookedRide? r) {
    if (trip != null || busy) return;
    if (r == null) {
      _seenOffer = '';
      if (hasRequest) {
        hasRequest = false;
        homeNote = S.requestGone;
      }
      offer = null;
      notifyListeners();
      return;
    }
    // একই রিকোয়েস্ট ১৫ সেকেন্ড পার হওয়ার পর আবার দেখানো হবে না
    final key = '${r.id} ${r.offerAt}';
    if (key == _seenOffer) return;
    _seenOffer = key;
    // অনেক আগের, যাত্রীর অ্যাপ বন্ধ হয়ে পড়ে থাকা রিকোয়েস্ট
    if (r.offerAt != null && DateTime.now().difference(r.offerAt!) > const Duration(minutes: 2)) return;
    offer = r;
    hasRequest = true;
    requestMissed = lastRideCancelled = false;
    homeNote = null;
    _loadPassenger(r);
    screen = DriverScreenId.home;
    notifyListeners();
  }

  void _loadPassenger(BookedRide r) {
    passengerStars = null;
    service.rating(r.riderId).then((n) {
      passengerStars = n;
      notifyListeners();
    }, onError: (_) {});
  }

  void _takeTrip(BookedRide r) {
    if (offer == null) _loadPassenger(r);
    trip = r;
    offer = null;
    hasRequest = false;
    requestMissed = lastRideCancelled = false;
    homeNote = null;
    service.setFree(null).catchError((_) {});
    _tripSub?.cancel();
    _tripSub = service.watchRide(r.id).listen(_tripChanged, onError: (_) {});
    _tripChanged(r);
    if (me != null) _share(me);
  }

  void _tripChanged(BookedRide r) {
    if (trip?.id != r.id) return;
    trip = r;
    switch (r.status) {
      case RideStatus.placed || RideStatus.priced || RideStatus.cooking || RideStatus.searching:
        return;
      case RideStatus.accepted:
        tripStep = TripStep.toPickup;
        screen = DriverScreenId.trip;
      case RideStatus.arrived:
        tripStep = TripStep.waiting;
        arrivedAt = r.arrivedAt ?? DateTime.now();
        screen = DriverScreenId.trip;
      case RideStatus.riding:
        tripStep = TripStep.riding;
        screen = DriverScreenId.trip;
        _startTrack(r);
      case RideStatus.done:
        _stopTrack();
        if (screen == DriverScreenId.rate) return;
        service.sendTripSpot(r, null).catchError((_) {});
        screen = DriverScreenId.rate;
        loadTrips();
      case RideStatus.cancelled:
        lastRideCancelled = r.cancelledBy == 'noShow';
        homeNote = switch (r.cancelledBy) {
          'noShow' => null,
          'admin' => S.closedByAdmin,
          'returned' => S.goodsReturnedDriver,
          _ when r.order != null => S.orderCancelledDriver,
          _ when r.errand != null => S.listCancelledDriver,
          _ => r.parcel == null ? S.riderCancelled : S.parcelCancelled,
        };
        _forgetTrip();
        screen = DriverScreenId.home;
        _afterTrip();
    }
    notifyListeners();
  }

  // ---------- রাইডের পথ (ধাপ ৬): শুধু রাইড চলার সময় ----------
  RideTrack? _track;
  Timer? _trackTimer;

  /// আগে জমা অংশ আনা হয়েছে কি না (রাইডের মাঝে অ্যাপ বন্ধ হয়ে থাকলে)
  bool _lineLoaded = false;

  void _startTrack(BookedRide r) {
    if (_track != null) return;
    _track = RideTrack();
    _lineLoaded = false;
    _saveTrack(r.id);
    _trackTimer = Timer.periodic(const Duration(minutes: 1), (_) => _saveTrack(r.id));
  }

  void _stopTrack() {
    _trackTimer?.cancel();
    _trackTimer = null;
    _track = null;
  }

  /// পথ জমা না হলেও রাইড আটকায় না, পরের মিনিটে আবার চেষ্টা হয়
  Future<void> _saveTrack(String id) async {
    final track = _track;
    if (track == null) return;
    try {
      if (!_lineLoaded) {
        final before = decodeLine(await service.savedLine(id));
        if (_lineLoaded || track != _track) return;
        track.points.insertAll(0, before);
        _lineLoaded = true;
      }
      if (me != null) track.add(me!);
      if (track.points.isNotEmpty) await service.saveLine(id, encodeLine(track.points));
    } catch (_) {}
  }

  void _forgetTrip() {
    _stopTrack();
    final t = trip;
    if (t != null) service.sendTripSpot(t, null).catchError((_) {});
    _tripSub?.cancel();
    _tripSub = null;
    trip = null;
  }

  /// সার্ভারে একটা কাজ। না হলে বার্তা ফেরত দেয়।
  Future<String?> _do(Future<void> Function() work, String denied) async {
    if (busy) return null;
    busy = true;
    notifyListeners();
    try {
      await work();
      return null;
    } on RideDenied {
      return denied;
    } catch (_) {
      return S.actionFailed;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void rejectRequest() {
    final o = offer;
    offer = null;
    if (o != null) service.reject(o.id).catchError((_) {});
    hasRequest = false;
    requestMissed = false;
    lastRideCancelled = false;
    notifyListeners();
  }

  /// ১৫ সেকেন্ড শেষ, রিকোয়েস্ট পরের কাছের চালকের কাছে চলে গেল
  void missRequest() {
    if (busy) return; // গ্রহণের উত্তর আসছে
    offer = null;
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

  Future<String?> acceptRequest() async {
    if (live) {
      final o = offer;
      if (o == null) return null;
      final problem = await _do(() async => _takeTrip(await service.accept(o)), S.requestGone);
      if (trip == null) {
        offer = null;
        hasRequest = false;
        requestMissed = false;
        homeNote = problem;
        notifyListeners();
        // উত্তর আসার আগে নেট গেলে সার্ভারে গ্রহণ হয়ে থাকতেও পারে, তাই মিলিয়ে দেখা
        if (problem == S.actionFailed) _restoreTrip();
      }
      return null;
    }
    tripStep = TripStep.toPickup;
    arrivedAt = null;
    go(DriverScreenId.trip);
    return null;
  }

  /// যাত্রীর কাছে পৌঁছেছেন: যাত্রীকে জানানো হয়, অপেক্ষা গোনা শুরু
  Future<String?> arriveAtPickup() async {
    if (live) return _do(() => service.arrive(trip!.id), S.actionFailed);
    tripStep = TripStep.waiting;
    arrivedAt = DateTime.now();
    notifyListeners();
    return null;
  }

  /// ডেমোতে ৫ মিনিট অপেক্ষা না করে পরীক্ষা করার জন্য
  void skipWaitDemo() {
    arrivedAt = DateTime.now().subtract(noShowWait);
    notifyListeners();
  }

  /// দোকানে টাকা দিয়ে জিনিস নিয়েছেন। এখানে পিন লাগে না, লাগে ক্রেতার হাতে দেওয়ার সময়।
  Future<String?> takeGoods() => _do(() => service.start(trip!.id, ''), S.actionFailed);

  /// বাজার কেনা শেষ। খসড়া (দাম, ছবি) তখন আর লাগে না।
  Future<String?> finishBuying(List<int> bill, Uint8List photo) => _do(() async {
    await service.bought(trip!, bill, photo);
    await picker.clear();
  }, S.actionFailed);

  /// যাত্রীর পিন না মিললে রাইড শুরু হয় না
  Future<String?> startRide(String pin) async {
    if (live) {
      return pin.length != 4 ? S.pinWrong : _do(() => service.start(trip!.id, pin), S.pinWrong);
    }
    if (pin != demoPin) return S.pinMismatch(demoPin);
    tripStep = TripStep.riding;
    notifyListeners();
    return null;
  }

  /// যাত্রী ৫ মিনিটেও আসেননি
  Future<String?> cancelNoShow() async {
    if (live) return _do(() => service.noShow(trip!.id), S.tooEarlyNoShow);
    hasRequest = false;
    requestMissed = false;
    lastRideCancelled = true;
    go(DriverScreenId.home);
    return null;
  }

  /// রাইড শেষ: যাত্রীকে রেটিং দেওয়ার পাতায় যাও
  /// [pin] শুধু দোকানের অর্ডারে লাগে: ক্রেতা জিনিস হাতে পেয়ে বলেন
  Future<String?> endRide([String pin = '']) async {
    if (live) {
      final forShop = pinAtEnd;
      if (forShop && pin.length != 4) return S.pinWrong;
      final id = trip!.id;
      return _do(() async {
        // শেষ অংশটা রাইড শেষ হওয়ার আগেই রাখতে হয়, পরে আর লেখা যায় না
        await _saveTrack(id).timeout(const Duration(seconds: 5), onTimeout: () {});
        await service.end(id, pin: forShop ? pin : null);
      }, forShop ? S.pinWrong : S.actionFailed);
    }
    go(DriverScreenId.rate);
    return null;
  }

  /// রেটিং জমা: আয়, রাইড আর কমিশন পাওনা বাড়ে
  Future<String?> finishWithRating(int stars) async {
    if (live) {
      final t = trip;
      final problem = t == null ? null : await _do(() => service.ratePassenger(t, stars), S.ratingNotSaved);
      _forgetTrip();
      _afterTrip();
      go(DriverScreenId.home);
      // রেটিং না গেলেও রাইড শেষ, চালককে আটকে রাখা হয় না
      return problem == null ? null : S.ratingNotSaved;
    }
    earnings += demoFare;
    ridesToday++;
    commissionDue += demoCommission;
    hasRequest = false;
    requestMissed = false;
    lastRideCancelled = false;
    go(DriverScreenId.home);
    return null;
  }
}
