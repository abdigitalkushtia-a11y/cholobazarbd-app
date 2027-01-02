import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd/app_state.dart';
import 'package:cholobazarbd/main.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

/// ক্যামেরা ছাড়া একটা ছোট্ট ছবি দেয়
class _FakePicker extends PhotoPicker {
  _FakePicker(super.prefs, super.uid);
  @override
  Future<Uint8List?> pick(String kind, {required bool camera}) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
  @override
  Future<Map<String, Uint8List>> restore(List<String> kinds) async => {};
}

Future<AppState> _start(WidgetTester tester, Map<String, Object> saved) async {
  // সাধারণ ফোনের মাপ (৩৬০ x ৮০০)
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(saved);
  final app = AppState(await SharedPreferences.getInstance());
  await tester.pumpWidget(CholoBazarBDApp(app));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('প্রথমবার খুললে ভাষা বাছাইয়ের স্ক্রিন আসে', (tester) async {
    await _start(tester, {});
    expect(find.text('বাংলা'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('English বাছলে হোম ইংরেজিতে দেখায় আর ভাষা মনে থাকে', (tester) async {
    await _start(tester, {});
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Where to today?'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('language'), 'en');
  });

  testWidgets('আগে বাংলা বাছা থাকলে সরাসরি বাংলা হোম আসে', (tester) async {
    await _start(tester, {'language': 'bn'});
    expect(find.text('কোথায় যাবেন আজ?'), findsOneWidget);
    expect(S.bangla, isTrue);
  });

  test('সংখ্যা ভাষা অনুযায়ী দেখায়', () {
    S.bangla = true;
    expect(taka(95), '৳৯৫');
    S.bangla = false;
    expect(taka(95), '৳95');
    expect(toAsciiDigits('৪৮২৭'), '4827');
    expect(S.tripLine(2.0, 8), '2 km · 8 min');
    expect(S.kmFare(3.2, 12.5), '3.2 km × ৳12.5');
  });

  testWidgets('রাইড শেষে তারা দিলে শব্দ দেখায়, পার্সেল পাতা ঠিক খোলে', (tester) async {
    final app = await _start(tester, {'language': 'en'});
    app.go(Screen.done);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.stars(4)));
    await tester.pump();
    expect(app.rating, 4);
    expect(find.text(S.ratingLabel(4)), findsOneWidget);

    app.openParcel();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(S.seeCharge), findsOneWidget);
  });

  testWidgets('লগইন: নতুন নম্বরে নাম চায়, পুরোনো নম্বরে সোজা ঢোকে', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'bn'});
    final auth = DemoAuthService();
    final app = AppState(await SharedPreferences.getInstance(), auth: auth);
    await tester.pumpWidget(CholoBazarBDApp(app));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.login);

    // ভুল নম্বর
    await tester.enterText(find.byKey(const Key('phoneField')), '12345');
    await tester.tap(find.text(S.next));
    await tester.pump();
    expect(find.text(S.phoneInvalid), findsOneWidget);

    // সঠিক নম্বর (বাংলা সংখ্যায়), ভুল কোড
    await tester.enterText(find.byKey(const Key('phoneField')), '০১৭১২৩৪৫৬৭৮');
    await tester.tap(find.text(S.next));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('codeField')), '111111');
    await tester.tap(find.text(S.verify));
    await tester.pumpAndSettle();
    expect(find.text(S.loginBadCode), findsOneWidget);

    // সঠিক কোড: নতুন নম্বর, তাই নাম চায় (Sign up)
    await tester.enterText(find.byKey(const Key('codeField')), DemoAuthService.demoCode);
    await tester.tap(find.text(S.verify));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nameField')), 'রহিম');
    await tester.tap(find.text(S.startUsing));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.accountType); // যাত্রী আগে থেকেই বাছা
    await tester.tap(find.text(S.next));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.home);
    expect(app.profile!.phone, '01712345678');

    // লগআউট, তারপর একই নম্বরে আবার: নাম না চেয়ে সোজা হোমে (Sign in)
    await app.logout();
    await tester.pumpAndSettle();
    expect(app.screen, Screen.login);
    await tester.enterText(find.byKey(const Key('phoneField')), '01712345678');
    await tester.tap(find.text(S.next));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('codeField')), DemoAuthService.demoCode);
    await tester.tap(find.text(S.verify));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.home);
    expect(app.profile!.name, 'রহিম');
  });

  for (final bangla in [true, false]) {
    testWidgets('দেশ বাছা আর বিদেশি নম্বরে লগইন (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      addTearDown(() => S.bangla = true);
      SharedPreferences.setMockInitialValues({'language': bangla ? 'bn' : 'en'});
      final app = AppState(await SharedPreferences.getInstance(), auth: DemoAuthService());
      await tester.pumpWidget(CholoBazarBDApp(app));
      await tester.pumpAndSettle();
      expect(find.text(bangla ? '+৮৮০' : '+880'), findsOneWidget);
      await tester.tap(find.byKey(const Key('countryButton')));
      await tester.pumpAndSettle();
      expect(find.text(bangla ? 'দেশ বেছে নিন' : 'Choose your country'), findsOneWidget);
      expect(find.text(bangla ? 'বাংলাদেশ' : 'Bangladesh'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('countrySearch')), 'zzzz');
      await tester.pump();
      expect(find.text(S.countryNotFound), findsOneWidget);
      await tester.enterText(find.byKey(const Key('countrySearch')), bangla ? 'ভারত' : 'india');
      await tester.pumpAndSettle();
      await tester.tap(find.text(bangla ? 'ভারত' : 'India').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('phoneField')), '98765');
      await tester.tap(find.text(S.next));
      await tester.pump();
      expect(find.text(S.phoneInvalidAbroad), findsOneWidget);
      await tester.enterText(find.byKey(const Key('phoneField')), '9876543210');
      await tester.tap(find.text(S.next));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('codeField')), DemoAuthService.demoCode);
      await tester.tap(find.text(S.verify));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('nameField')), 'Ravi');
      await tester.tap(find.text(S.startUsing));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.next));
      await tester.pumpAndSettle();
      expect(app.screen, Screen.home);
      expect(app.profile!.phone, '+919876543210');
      expect(app.profile!.phoneShown, '+91 9876543210');
      expect(tester.takeException(), isNull);
    });
  }

  test('বিদেশি নম্বর আর দেশের তালিকা', () {
    Country c(String iso) => countries.firstWhere((x) => x.iso == iso);
    expect(normalizePhone('01712345678', c('BD')), '01712345678');
    expect(normalizePhone('+8801712345678', c('IN')), '01712345678');
    expect(normalizePhone('+91 98765-43210', c('BD')), '+919876543210');
    expect(normalizePhone('০৯৮৭৬৫৪৩২১০', c('IN')), '+919876543210');
    expect(normalizePhone('919876543210', c('IN')), '+919876543210');
    expect(normalizePhone('0501234567', c('SA')), '+966501234567');
    expect(normalizePhone('0612345678', c('IT')), '+390612345678');
    expect(normalizePhone('98765', c('IN')), isNull);
    expect(normalizePhone('+91', c('IN')), isNull);
    // চালকের অ্যাপ: দেশ বাছা নেই, শুধু বাংলাদেশি নম্বর
    expect(normalizePhone('+919876543210'), isNull);
    expect(countryOf('+12425551234')!.iso, 'BS');
    expect(countries.map((x) => x.iso).toSet().length, countries.length);
    for (final x in countries) {
      expect(RegExp('[\u0980-\u09FF]').hasMatch(x.bn), isTrue, reason: x.iso);
      expect(RegExp('[\u0980-\u09FF]').hasMatch(x.en), isFalse, reason: x.iso);
    }
    expect(findCountries('').first.iso, 'BD');
    expect(findCountries('৯৬৬').single.iso, 'SA');
    expect(findCountries('মালয়\u09C7শিয়া').single.iso, 'MY');
  });

  test('ফোন নম্বর ঠিক করে নেয়', () {
    expect(normalizePhone('+880 1712-345678'), '01712345678');
    expect(normalizePhone('1712345678'), '01712345678');
    expect(normalizePhone('01212345678'), isNull);
    expect(normalizeCode('১২৩৪৫৬'), '123456');
  });

  Future<AppState> startWith(WidgetTester tester, {GeoService? geo, RideStore? rides}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'bn'});
    final app = AppState(
      await SharedPreferences.getInstance(),
      auth: DemoAuthService(signedInAs: AppState.demoProfile),
      profile: AppState.demoProfile,
      geo: geo,
      rides: rides,
    );
    await tester.pumpWidget(CholoBazarBDApp(app));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('গন্তব্য খুঁজে বাছলে রুট-ভাড়া আসে, বুক হয়, বাতিলও হয়', (tester) async {
    final rides = DemoRideStore(live: true);
    final app = await startWith(tester, rides: rides);
    expect(app.pickup, isNotNull);
    await tester.tap(find.text(S.enterDestination));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('placeField')), 'রেলস্টেশন');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.dropPlace));
    await tester.pumpAndSettle();
    // ২২ + ৩.২×১০ + ১১×১
    expect(app.screen, Screen.fare);
    expect(app.quote!.total, 65);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(S.bookButton(S.vehicleName('bike'), 65)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 4));
    expect(app.screen, Screen.search); // আসল বুকিংয়ে ডেমো চালক আসে না
    expect(rides.current!.fare, 65);
    app.back();
    expect(app.screen, Screen.search);
    await tester.tap(find.text(S.cancel));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.home);
    expect(rides.current, isNull);
  });

  testWidgets('অ্যাডমিনের নিয়ম: দূরত্ব, চালক খোঁজা, বাইক বন্ধ, সব বন্ধ', (tester) async {
    addTearDown(() => AppRules.now = const AppRules());
    const auto = {'auto': FareRates(base: 30, perKm: 14, perMin: 1.5)};
    final rides = DemoRideStore(live: true)
      ..open = auto
      ..drivers = {'far': const LatLng(23.94, 89.121)};
    final app = await startWith(tester, rides: rides);
    rides.rules.add(const AppRules(maxKm: 5, radius: 1, bike: false));
    await tester.pumpAndSettle();
    expect(app.openVehicles, {'auto'});
    await tester.ensureVisible(find.text(S.vehicleName('bike')));
    await tester.tap(find.text(S.vehicleName('bike')));
    await tester.pumpAndSettle();
    expect(find.text(S.vehicleOff('bike')), findsOneWidget);
    // গন্তব্যের ঘর থেকে এলে চালু গাড়ির ভাড়া দেখায়
    app.openDestination();
    app.drop = Place(const LatLng(23.99, 89.137), S.dropPlace);
    app.loadQuote();
    app.go(Screen.fare);
    await tester.pumpAndSettle();
    expect(find.textContaining('৫ কিমির ভেতরে'), findsOneWidget);
    app.drop = Place(const LatLng(23.91, 89.137), S.dropPlace);
    app.loadQuote();
    await tester.pumpAndSettle();
    expect((app.vehicleId, app.quote!.total), ('auto', 92));
    expect(find.text(S.vehicleGone('bike', 'auto')), findsOneWidget);
    expect(find.text(S.bookButton(S.vehicleName('auto'), 92)), findsOneWidget);
    expect(find.byIcon(Icons.two_wheeler), findsNothing);
    rides.open = const {};
    app.loadQuote();
    await tester.pumpAndSettle();
    expect(find.text(S.ridesOff), findsOneWidget);
    // ৪ কিমি দূরের চালক: ১ কিমির সীমায় বাদ, ৫ কিমিতে পাওয়া যায়
    rides.drives = {'far': 'auto'};
    rides.open = auto;
    app.loadQuote();
    await tester.pumpAndSettle();
    app.book();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(app.noDriver, isTrue);
    rides.rules.add(const AppRules());
    await tester.pump();
    app.searchAgain();
    await tester.pump(const Duration(milliseconds: 400));
    expect(rides.current!.offerTo, 'far');
    expect(tester.takeException(), isNull);
    await app.cancelRide();
    await tester.pumpAndSettle(const Duration(seconds: 20));
  });

  for (final (bangla, dark) in [(true, false), (false, true)]) {
    testWidgets('অটো আর কার: বাছা, বুক, চালক, বন্ধ হলে বাইক (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final rides = DemoRideStore(live: true)
        ..open = const {
          'bike': FareRates(),
          'auto': FareRates(base: 30, perKm: 14, perMin: 1.5),
          'car': FareRates(base: 80, perKm: 28, perMin: 3),
        }
        ..drivers = {'d1': const LatLng(23.905, 89.121), 'd2': const LatLng(23.9051, 89.1211)}
        ..drives = {'d2': 'auto'};
      final app = await startWith(tester, rides: rides);
      app.setLanguage(bangla);
      app.setLook(dark ? LookMode.dark : LookMode.light);
      addTearDown(() {
        app.setLanguage(true);
        app.setLook(LookMode.light);
      });
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(S.vehicleName('auto')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.vehicleName('auto')));
      await tester.pumpAndSettle();
      expect((app.screen, app.vehicleId), (Screen.destination, 'auto'));
      tester.view.physicalSize = const Size(640, 1136); // ছোট ফোন, ৩২০ চওড়া
      tester.view.devicePixelRatio = 2;
      app.drop = Place(const LatLng(23.91, 89.137), S.dropPlace);
      app.loadQuote();
      app.go(Screen.fare);
      await tester.pumpAndSettle();
      final auto = app.quotes['auto']!.total, car = app.quotes['car']!.total;
      expect((app.quotes['bike']!.total, auto, car), (65, 92, 203));
      expect(find.text(S.seats('auto', 4)), findsOneWidget);
      expect(find.text(S.bookButton(S.vehicleName('auto'), auto)), findsOneWidget);
      await tester.ensureVisible(find.text(S.vehicleName('car')));
      await tester.tap(find.text(S.vehicleName('car')));
      await tester.pumpAndSettle();
      expect(find.text(S.bookButton(S.vehicleName('car'), car)), findsOneWidget);
      expect(tester.takeException(), isNull);
      app.chooseVehicle('auto');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(S.bookButton(S.vehicleName('auto'), auto)));
      await tester.tap(find.text(S.bookButton(S.vehicleName('auto'), auto)));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect((rides.current!.vehicle, rides.current!.fare), ('auto', auto));
      // শুধু অটোচালককে জিজ্ঞেস করা হয়, কাছের বাইককে নয়
      expect(rides.current!.offerTo, 'd2');
      rides.change(rides.current!.copyWith(
        status: RideStatus.accepted, driverId: 'd2', driverName: 'কামাল', driverPhone: '01812345678', driverPlate: 'পৌর ১২৩৪', driverModel: 'সবুজ ইজিবাইক'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(app.screen, Screen.track);
      expect(find.text('${S.vehicleName('auto')} · সবুজ ইজিবাইক'), findsOneWidget);
      expect(find.byIcon(Icons.electric_rickshaw), findsWidgets);
      expect(find.byIcon(Icons.two_wheeler), findsNothing);
      expect(tester.takeException(), isNull);
      rides.change(rides.current!.copyWith(status: RideStatus.riding));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      rides.change(rides.current!.copyWith(status: RideStatus.cancelled, cancelledBy: 'admin'));
      await tester.pumpAndSettle();
      // অ্যাডমিন বন্ধ করে দিলে বাইকের ভাড়া আর কারণ দেখায়
      app.openDestination(vehicle: 'auto');
      rides.open = const {'bike': FareRates()};
      app.drop = Place(const LatLng(23.91, 89.137), S.dropPlace);
      app.loadQuote();
      app.go(Screen.fare);
      await tester.pumpAndSettle();
      expect(app.vehicleId, 'bike');
      expect(find.text(S.vehicleGone('auto', 'bike')), findsOneWidget);
      expect(find.text(S.pickVehicle), findsNothing);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      app.go(Screen.home);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5)); // "রাইড বন্ধ" বার্তাটা বাটনের ওপর থেকে সরা পর্যন্ত
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(S.vehicleName('car')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.vehicleName('car')));
      await tester.pumpAndSettle();
      expect(find.text(S.vehicleOff('car')), findsOneWidget);
      expect(app.screen, Screen.home);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  }

  for (final bangla in [true, false]) {
    testWidgets('পার্সেল: ট্যাব, ফর্ম, চার্জ, পাঠানো, পৌঁছানো (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final rides = DemoRideStore(live: true);
      final app = await startWith(tester, rides: rides);
      tester.view.physicalSize = const Size(640, 1136); // ছোট ফোন, ৩২০ চওড়া
      tester.view.devicePixelRatio = 2;
      app.setLanguage(bangla);
      addTearDown(() => S.bangla = true);
      await tester.pumpAndSettle();
      expect(find.text(S.parcel), findsNothing); // রাইডের ট্যাবে শুধু রাইড
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(S.tabServices));
      await tester.pumpAndSettle();
      expect(find.text(S.vehicleName('bike')), findsNothing);
      await tester.tap(find.text(S.parcel));
      await tester.pumpAndSettle();
      expect(app.screen, Screen.parcel);
      await tester.tap(find.text(S.seeCharge));
      await tester.pumpAndSettle();
      expect(app.screen, Screen.parcel); // খালি ফর্ম এগোয় না
      expect(find.text(S.needPlaces), findsOneWidget);

      final form = find.byType(Scrollable).first;
      Future<void> write(String id, String text) async {
        await tester.scrollUntilVisible(find.byKey(Key(id)), 80, scrollable: form);
        await tester.enterText(find.byKey(Key(id)), text);
        await tester.pump();
      }

      await write('parcelWhat', 'কাপড়');
      await tester.ensureVisible(find.text(S.upToKg(5)));
      await tester.tap(find.text(S.upToKg(5)));
      await write('parcelName', 'রহিম');
      await write('parcelPhone', '12345');
      expect(app.parcelReady, isFalse);
      await write('parcelPhone', '০১৯১২৩৪৫৬৭৮');
      app.pickParcelPlace(pickup: false);
      await tester.pumpAndSettle();
      app.placeChosen(const Place(LatLng(23.91, 89.137), 'থানাপাড়া'));
      await tester.pumpAndSettle();
      // জায়গা বেছে ফিরলে লেখা থাকে
      expect((app.screen, app.parcelWhat, app.parcelReady), (Screen.parcel, 'কাপড়', true));
      expect(find.text('থানাপাড়া'), findsOneWidget);
      await tester.tap(find.text(S.seeCharge));
      await tester.pumpAndSettle();
      expect(app.quote!.total, 85); // ৬৫ + ৫ কেজির ২০
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(S.sendParcelFor(85)));
      await tester.tap(find.text(S.sendParcelFor(85)));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      final p = rides.current!.parcel!;
      expect((p.what, p.kg, p.toName, p.toPhone), ('কাপড়', 5, 'রহিম', '01912345678'));
      expect(app.screen, Screen.search);
      for (final (s, screen, text) in [
        (RideStatus.accepted, Screen.track, S.handoverPin),
        (RideStatus.riding, Screen.ride, S.parcelGoing),
        (RideStatus.done, Screen.done, S.parcelDone),
      ]) {
        rides.change(rides.current!.copyWith(status: s, driverId: 'a', driverName: 'জামাল', driverPlate: 'ক-১২'));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(app.screen, screen);
        expect(find.text(text), findsOneWidget);
        expect(tester.takeException(), isNull, reason: text);
      }
      await tester.tap(find.text(S.done));
      await tester.pumpAndSettle();
      expect((app.screen, app.isParcel, app.parcelWhat), (Screen.home, false, ''));
    });
  }

  testWidgets('পার্সেল বন্ধ থাকলে জানায়; রাইডে গেলে পার্সেলের গন্তব্য থাকে না', (tester) async {
    final app = await startWith(tester, rides: DemoRideStore(live: true)..parcels = const ParcelRules(on: false));
    app.openParcel();
    app.parcelWhat = 'বই';
    app.parcelTo = 'রহিম';
    app.parcelPhone = '01912345678';
    app.placeChosen(const Place(LatLng(23.91, 89.137), 'থানাপাড়া'));
    if (app.drop == null) {
      app.choosePickup(false);
      app.placeChosen(const Place(LatLng(23.91, 89.137), 'থানাপাড়া'));
    }
    app.quoteParcel();
    await tester.pumpAndSettle();
    expect(find.text(S.parcelOff), findsOneWidget);
    app.back();
    app.back();
    expect(app.screen, Screen.services);
    app.openDestination();
    expect((app.parcelMode, app.drop), (false, null));
    app.go(Screen.home);
    await tester.pumpAndSettle();
  });

  testWidgets('আমার অর্ডার: যোগফল, বাছাই, পুরো হিসাব', (tester) async {
    const a = Place(kushtiaCenter, 'মজমপুর'), b = Place(LatLng(23.91, 89.137), 'থানাপাড়া');
    final at = DateTime(2026, 12, 26, 16, 5);
    final rides = DemoRideStore(live: true)
      ..past = [
        BookedRide(id: '1', pickup: a, drop: b, km: 3.2, minutes: 11, fare: 65, discount: 30, promo: 'CHOLO50',
            status: RideStatus.done, driverName: 'জামাল', driverPlate: 'ক-১২', createdAt: at),
        BookedRide(id: '2', pickup: a, drop: b, km: 3.2, minutes: 11, fare: 85, status: RideStatus.done, createdAt: at,
            parcel: const Parcel(what: 'কাপড়', kg: 5, toName: 'রহিম', toPhone: '01912345678')),
        BookedRide(id: '3', pickup: a, drop: b, km: 3.2, minutes: 11, fare: 65, status: RideStatus.cancelled, createdAt: at),
      ];
    final app = await startWith(tester, rides: rides);
    app.go(Screen.orders);
    await tester.pumpAndSettle();
    expect(find.text('৳১২০'), findsOneWidget); // ৩৫ + ৮৫, বাতিলটা বাদ
    await tester.tap(find.text(S.parcel));
    await tester.pumpAndSettle();
    expect(find.text('থানাপাড়া'), findsNothing);
    await tester.tap(find.text('কাপড় → রহিম'));
    await tester.pumpAndSettle();
    expect(find.text(S.parcelLine('কাপড়', 5)), findsOneWidget);
    expect(find.textContaining('০১৯১২৩৪৫৬৭৮'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final bangla in [true, false]) {
    testWidgets('দোকানদার: ধরন বাছা, আবেদন, ফেরত, অনুমোদন, পণ্য (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      tester.view.physicalSize = const Size(640, 1136); // ছোট ফোন, ৩২০ চওড়া
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      addTearDown(() => S.bangla = true);
      SharedPreferences.setMockInitialValues({'language': bangla ? 'bn' : 'en'});
      final prefs = await SharedPreferences.getInstance();
      final store = DemoShopStore();
      final app = AppState(prefs, auth: DemoAuthService(), shops: store);
      await tester.pumpWidget(CholoBazarBDApp(app));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // নতুন অ্যাকাউন্ট
      await tester.enterText(find.byKey(const Key('phoneField')), '01712345678');
      await tap(find.text(S.next));
      await tester.enterText(find.byKey(const Key('codeField')), DemoAuthService.demoCode);
      await tap(find.text(S.verify));
      await tester.enterText(find.byKey(const Key('nameField')), 'রহিম উদ্দিন');
      await tap(find.text(S.startUsing));
      expect(app.screen, Screen.accountType);
      await tap(find.text(S.shopType));
      app.picker = _FakePicker(prefs, app.profile!.uid);
      await tap(find.text(S.next));
      expect((app.screen, app.shopMode), (Screen.shop, true));

      // আবেদন: খালি আটকায়, ম্যাপ থেকে ফিরলে লেখা থাকে
      await tap(find.text(S.submitApplication));
      expect(find.text(S.shopNameMissing), findsOneWidget);
      await tester.enterText(find.byKey(const Key('shopName')), 'রহিম ফার্মেসি');
      await tap(find.text(S.shopPharmacy));
      expect(find.text(S.docDrug), findsOneWidget);
      await tap(find.text(S.submitApplication));
      expect(find.text(S.shopPlaceMissing), findsOneWidget);
      await tap(find.text(S.shopPlaceLabel));
      expect(app.screen, Screen.pickOnMap);
      expect(find.text(S.shopPlacePick), findsOneWidget);
      app.back();
      await tester.pumpAndSettle();
      expect(app.screen, Screen.shop);
      await tap(find.text(S.shopPlaceLabel));
      await tap(find.text(S.confirmPlace));
      expect((app.screen, app.draftName, app.draftPlace != null), (Screen.shop, 'রহিম ফার্মেসি', true));
      await tap(find.text(S.submitApplication));
      expect(find.text(S.shopDocsMissing), findsOneWidget);
      for (final d in shopDocKinds('pharmacy')) {
        await tap(find.text(shopDocName(d)));
        await tap(find.text(S.fromCamera));
      }
      store.fail = true;
      await tap(find.text(S.submitApplication));
      expect(find.text(S.submitFailed), findsOneWidget);
      store.fail = false;
      await tap(find.text(S.submitApplication));
      expect(store.sent, ['shop', 'trade', 'drug']);
      expect((store.shop!.kind, store.shop!.opens, store.shop!.closes), ('pharmacy', 600, 1320));
      expect(find.text(S.shopWaitingTitle), findsOneWidget);

      // অপেক্ষার সময় যাত্রী হিসেবে, আবার দোকান হিসেবে
      await tap(find.text(S.useAsCustomer));
      expect((app.screen, app.shopMode), (Screen.home, false));
      await tap(find.bySemanticsLabel(S.account));
      await tap(find.text(S.asShop));
      expect(find.text(S.shopWaitingTitle), findsOneWidget);

      Shop with_(ShopStatus s, [String reason = '', String kind = 'pharmacy']) => Shop(
        name: 'রহিম ফার্মেসি',
        kind: kind,
        place: store.shop!.place,
        opens: 600,
        closes: 1320,
        status: s,
        reason: reason,
        docs: const {'shop', 'trade', 'drug'},
      );
      store.put(with_(ShopStatus.returned, 'ছবি ঝাপসা'));
      await tester.pumpAndSettle();
      expect(find.text('ছবি ঝাপসা'), findsOneWidget);
      expect((app.draftName, app.draftKind), ('রহিম ফার্মেসি', 'pharmacy'));
      store.put(with_(ShopStatus.approved));
      await tester.pumpAndSettle();
      expect(find.text(S.shopClosedNow), findsOneWidget);
      await tap(find.byType(Switch));
      expect(find.text(S.shopOpenNow), findsOneWidget);

      // পণ্য: ভুল আটকায়, যোগ, বদল, শেষ, মোছা। ফার্মেসির পণ্য নেই, তাই মুদি দোকান দিয়ে।
      expect(find.text(S.tabItems), findsNothing);
      store.put(with_(ShopStatus.approved, '', 'grocery'));
      await tester.pumpAndSettle();
      await tap(find.text(S.tabItems));
      expect(find.text(S.noItems), findsOneWidget);
      await tap(find.text(S.addItem));
      await tap(find.text(S.save));
      expect(find.text(S.itemNameMissing), findsOneWidget);
      await tester.enterText(find.byKey(const Key('itemName')), 'নাপা, ১০টা');
      await tester.enterText(find.byKey(const Key('itemPrice')), '০');
      await tap(find.text(S.save));
      expect(find.text(S.itemPriceWrong), findsOneWidget);
      await tester.enterText(find.byKey(const Key('itemPrice')), '১২');
      await tap(find.text(S.save));
      expect(find.text(taka(12)), findsOneWidget);
      await tap(find.byType(Switch));
      expect(find.text(S.itemOff), findsOneWidget);
      await tap(find.text('নাপা, ১০টা'));
      await tester.enterText(find.byKey(const Key('itemPrice')), '15');
      await tap(find.text(S.save));
      expect(find.text(taka(15)), findsOneWidget);
      expect(find.text(S.itemOff), findsOneWidget); // দাম বদলালেও "শেষ" থাকে
      await tap(find.text('নাপা, ১০টা'));
      await tap(find.text(S.deleteItem));
      await tap(find.text(S.yesDelete));
      expect(find.text(S.noItems), findsOneWidget);

      // ভাষা বদলালে দোকানেই ফেরে, লগআউটে সব মোছে
      app.go(Screen.language);
      app.setLanguage(bangla);
      expect(app.screen, Screen.shop);
      await app.logout();
      await tester.pumpAndSettle();
      expect((app.screen, app.shop, app.shopMode), (Screen.login, null, false));
    });
  }

  testWidgets('দোকান হিসেবে চালানো অ্যাকাউন্ট খুললে দোকানেই ঢোকে; বিদেশি নম্বরে দোকান হয় না', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'bn', 'shop_mode_x': true});
    const p = Profile(uid: 'x', name: 'রহিম', phone: '+919876543210');
    final app = AppState(await SharedPreferences.getInstance(), auth: DemoAuthService(signedInAs: p), profile: p);
    await tester.pumpWidget(CholoBazarBDApp(app));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.shop);
    expect(find.text(S.shopBdOnly), findsOneWidget);
    expect((S.clock(600), S.clock(1320), S.clock(0)), ('সকাল ১০:০০', 'রাত ১০:০০', 'রাত ১২:০০'));
  });

  testWidgets('আগের বুকিং চললে অ্যাপ খুললে সেটাই দেখায়', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'bn'});
    const a = Place(kushtiaCenter, 'ক'), b = Place(LatLng(23.91, 89.137), 'খ');
    final app = AppState(
      await SharedPreferences.getInstance(),
      profile: AppState.demoProfile,
      rides: DemoRideStore(
        live: true,
        current: const BookedRide(id: '1', pickup: a, drop: b, km: 3.2, minutes: 11, fare: 65),
      ),
    );
    await tester.pumpWidget(CholoBazarBDApp(app));
    await tester.pump(const Duration(milliseconds: 400));
    expect(app.screen, Screen.search);
    expect(app.shownFare, 65);
  });

  Future<(AppState, DemoRideStore)> searching(WidgetTester tester, Map<String, LatLng> drivers) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'bn'});
    final rides = DemoRideStore(
      live: true,
      current: const BookedRide(
        id: '1',
        pickup: Place(kushtiaCenter, 'ক'),
        drop: Place(LatLng(23.91, 89.137), 'খ'),
        km: 3.2,
        minutes: 11,
        fare: 65,
        riderId: 'demo',
      ),
    )..drivers = drivers;
    final app = AppState(await SharedPreferences.getInstance(), profile: AppState.demoProfile, rides: rides);
    await tester.pumpWidget(CholoBazarBDApp(app));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return (app, rides);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('কাছের চালক আগে, দূরের বা নিজে বাদ; না নিলে পরের জন; কেউ না নিলে আবার খোঁজা', (tester) async {
    final (app, rides) = await searching(tester, {
      'b': const LatLng(23.92, 89.12),
      'a': const LatLng(23.903, 89.12),
      'far': const LatLng(24.2, 89.12),
      'demo': kushtiaCenter,
    });
    expect(rides.offers, ['a']);
    expect(find.text(S.askingDriver(1)), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(rides.offers, ['a']);
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(rides.offers, ['a', 'b']);
    // চালক বাদ দিলে ১৫ সেকেন্ড অপেক্ষা না করেই এগোয়
    rides.change(rides.current!.copyWith(offerTo: ''));
    await settle(tester);
    expect(app.noDriver, isTrue);
    expect(find.text(S.noDriverTitle), findsOneWidget);
    await tester.tap(find.text(S.searchAgain));
    await settle(tester);
    expect(rides.offers, ['a', 'b', '', 'a']);
    expect(app.noDriver, isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final bangla in [true, false]) {
    testWidgets('আসল রাইড: চালক নিলেন থেকে রেটিং (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final (app, rides) = await searching(tester, {'a': const LatLng(23.903, 89.12)});
      S.bangla = bangla;
      addTearDown(() => S.bangla = true);
      rides.change(rides.current!.copyWith(
        status: RideStatus.accepted,
        driverId: 'a',
        driverName: 'জামাল',
        driverPhone: '01812345678',
        driverPlate: 'কুষ্টিয়া-হ ১২-৩৪৫৬',
      ));
      await settle(tester);
      expect(app.screen, Screen.track);
      expect(find.text('জামাল'), findsOneWidget);
      expect(find.text('কুষ্টিয়া-হ ১২-৩৪৫৬'), findsOneWidget);
      expect(find.text(S.newPerson), findsOneWidget);
      for (final n in ['4', '8', '2', '7']) {
        expect(find.text(digits(n)), findsOneWidget);
      }
      expect(find.text(S.driverArrived), findsNothing); // ডেমোর বাটন নেই
      rides.spots.add(const LatLng(23.91, 89.12));
      await settle(tester);
      expect(find.text(S.driverInMinutes(etaMinutes(app.metersToGo!))), findsOneWidget);
      app.back();
      expect(app.screen, Screen.track);
      rides.change(rides.current!.copyWith(status: RideStatus.arrived));
      await settle(tester);
      expect(find.text(S.driverHere), findsOneWidget);
      rides.change(rides.current!.copyWith(status: RideStatus.riding));
      await settle(tester);
      expect(app.screen, Screen.ride);
      expect(find.text(S.arrived), findsNothing);
      expect(tester.takeException(), isNull);
      rides.change(rides.current!.copyWith(status: RideStatus.done));
      await settle(tester);
      expect(app.screen, Screen.done);
      expect(find.text(taka(65)), findsOneWidget);
      await tester.scrollUntilVisible(find.text(S.complain), 100, scrollable: find.byType(Scrollable).first);
      await tester.pump();
      await tester.tap(find.text(S.complain));
      await settle(tester);
      await tester.tap(find.text(S.complaintKind('other')));
      await tester.pump();
      await tester.tap(find.text(S.complaintSend));
      await settle(tester);
      expect(find.text(S.complaintWrite), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'পথ ঘুরিয়েছেন');
      await tester.ensureVisible(find.text(S.complaintSend));
      await tester.tap(find.text(S.complaintSend));
      await settle(tester);
      expect(rides.complaint, ('other', 'পথ ঘুরিয়েছেন'));
      expect(find.text(S.complaintSent), findsOneWidget);
      app.rate(5);
      await tester.pump();
      await tester.tap(find.text(S.done));
      await settle(tester);
      expect((app.screen, rides.stars), (Screen.home, 5));
      expect(tester.takeException(), isNull);
    });
  }

  for (final bangla in [true, false]) {
    testWidgets('প্রোমো: ভুল কোড, ঠিক কোড, ছাড়সহ বুকিং, ঘোষণা (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'language': bangla ? 'bn' : 'en'});
      addTearDown(() => S.bangla = true);
      final rides = DemoRideStore()
        ..news = const [Notice(title: 'ঈদ', body: 'শুভেচ্ছা', titleEn: 'Eid')];
      final app = AppState(await SharedPreferences.getInstance(), rides: rides);
      await tester.pumpWidget(CholoBazarBDApp(app));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.local_offer_rounded), findsNothing); // কোড না থাকলে ব্যানার নেই
      app.go(Screen.notices);
      await tester.pumpAndSettle();
      expect(find.text(bangla ? 'ঈদ' : 'Eid'), findsOneWidget);
      rides.promos = {'CHOLO50': Promo(code: 'CHOLO50', percent: 50, max: 30, until: DateTime(2027, 1, 5))};
      app.back();
      await tester.pumpAndSettle();
      expect(find.text(S.promoOffer(50, 30), skipOffstage: false), findsOneWidget);
      app.pickup = const Place(kushtiaCenter, 'ক');
      app.placeChosen(const Place(LatLng(23.93, 89.15), 'খ'));
      await tester.pumpAndSettle();
      final full = app.quote!.total;
      await tester.enterText(find.byKey(const Key('promoField')), 'ভুল');
      await tester.tap(find.text(S.promoApply));
      await tester.pumpAndSettle();
      expect(find.text(S.promoUnknown), findsOneWidget);
      await tester.enterText(find.byKey(const Key('promoField')), 'cholo৫০ ');
      await tester.tap(find.text(S.promoApply));
      await tester.pumpAndSettle();
      expect((app.discount, app.toPay), (30, full - 30));
      expect(find.text(S.promoApplied('CHOLO50')), findsOneWidget);
      expect(find.text(S.bookButton(S.vehicleName('bike'), full - 30)), findsOneWidget);
      expect(tester.takeException(), isNull);
      await app.book();
      await tester.pump();
      expect((app.ride!.promo, app.ride!.fare, app.shownFare), ('CHOLO50', full, full - 30));
      app.go(Screen.done);
      await tester.pumpAndSettle();
      expect(find.text(taka(full - 30)), findsOneWidget);
      expect(tester.takeException(), isNull);
      rides.usedPromos.add('CHOLO50');
      await app.applyPromo('CHOLO50');
      expect((app.promo, app.promoNote), (null, S.promoUsed));
    });
  }

  testWidgets('ছোট ফোনে কিবোর্ড খোলা থাকলেও ভাড়ার পাতা ভাঙে না', (tester) async {
    final app = await _start(tester, {'language': 'bn'});
    tester.view.physicalSize = const Size(960, 1710);
    app.pickup = const Place(kushtiaCenter, 'ক');
    app.placeChosen(const Place(LatLng(23.93, 89.15), 'খ'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 850);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('যাত্রী না আসায় বাতিল হলে হোমে কারণ দেখায়', (tester) async {
    final (app, rides) = await searching(tester, {'a': const LatLng(23.903, 89.12)});
    rides.change(rides.current!.copyWith(status: RideStatus.accepted, driverId: 'a', driverName: 'জামাল'));
    await settle(tester);
    final r = rides.current!;
    rides.current = null;
    app.ride = r;
    rides.change(r.copyWith(status: RideStatus.cancelled, cancelledBy: 'noShow'));
    rides.current = null;
    await settle(tester);
    expect(app.screen, Screen.home);
    expect(find.text(S.noShowForRider), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('লোকেশন না পেলে ম্যাপে দেখিয়ে ওঠার জায়গা বাছা যায়', (tester) async {
    final app = await startWith(tester, geo: DemoGeoService(problem: GeoProblem.denied));
    expect(find.text(S.locationDenied), findsOneWidget);
    await tester.tap(find.text(S.enterDestination));
    await tester.pumpAndSettle();
    expect(app.choosingPickup, isTrue);
    await tester.tap(find.text(S.pickOnMap));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirmPlace));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.destination);
    expect(app.pickup, isNotNull);
    expect(app.choosingPickup, isFalse);
  });

  test('Barikoi আটকালে OpenStreetMap দিয়ে খোঁজে', () async {
    final asked = <String>[];
    final geo = LiveGeoService(
      barikoiKey: 'k',
      client: MockClient((r) async {
        asked.add(r.url.host);
        if (r.url.host == 'barikoi.xyz') return http.Response('{}', 429);
        return http.Response(
          '{"features":[{"properties":{"name":"College","city":"Kushtia","countrycode":"BD"},'
          '"geometry":{"coordinates":[89.13,23.9]}}]}',
          200,
        );
      }),
    );
    final list = await geo.search('college', kushtiaCenter);
    expect(asked, ['barikoi.xyz', 'photon.komoot.io']);
    expect(list.single.title, 'College');
  });

  test('Barikoi-র উত্তর: কুষ্টিয়ার জায়গা আগে, বাংলা ঠিকানা', () async {
    S.bangla = true;
    final geo = LiveGeoService(
      barikoiKey: 'k',
      client: MockClient(
        (r) async => http.Response.bytes(
          utf8.encode(
            '{"places":[{"latitude":"23.7","longitude":"90.4","address":"College, Dhaka","address_bn":"কলেজ, ঢাকা"},'
            '{"latitude":23.9,"longitude":89.13,"address":"College, Kushtia","address_bn":"কলেজ, কুষ্টিয়া"}]}',
          ),
          200,
        ),
      ),
    );
    final list = await geo.search('কলেজ', kushtiaCenter);
    expect(list.map((p) => p.subtitle), ['কুষ্টিয়া', 'ঢাকা']);
  });

  test('Barikoi দিয়ে জায়গার নাম আর রুট, নামে মেলা জায়গা আগে', () async {
    S.bangla = true;
    final hosts = <String>{};
    final geo = LiveGeoService(
      barikoiKey: 'k',
      client: MockClient((r) async {
        hosts.add(r.url.host);
        final body = r.url.path.contains('/route/')
            ? '{"code":"Ok","routes":[{"distance":3809.5,"duration":686.1,"geometry":{"coordinates":[[89.1205,23.9013],[89.137,23.91]]}}]}'
            : r.url.path.contains('/reverse/')
            ? '{"place":{"address":"Sonali Bank, Kushtia","address_bn":"সোনালী ব্যাংক, কুষ্টিয়া, কুষ্টিয়া"},"status":200}'
            : '{"places":[{"latitude":"23.9","longitude":"89.12","address":"x","address_bn":"আমাদের বাড়ি, সরকারি কলেজ রোড"},'
                  '{"latitude":"23.9","longitude":"89.12","address":"y","address_bn":"কুষ্টিয়া সরকারি কলেজ, কুষ্টিয়া"}]}';
        return http.Response.bytes(utf8.encode(body), 200);
      }),
    );
    const to = LatLng(23.91, 89.137);
    final r = await geo.route(kushtiaCenter, to);
    expect((r.km, r.minutes, r.points.length), (3.8, 12, 2));
    final p = await geo.placeAt(kushtiaCenter);
    expect((p.title, p.subtitle), (S.nearPlace('সোনালী ব্যাংক'), 'কুষ্টিয়া'));
    expect((await geo.search('সরকারি কলেজ', kushtiaCenter)).first.title, 'কুষ্টিয়া সরকারি কলেজ');
    expect(hosts, {'barikoi.xyz'});
  });

  test('Barikoi-র রুট আটকালে ফ্রি সার্ভার দিয়ে চলে', () async {
    final geo = LiveGeoService(
      barikoiKey: 'k',
      client: MockClient(
        (r) async => r.url.host == 'barikoi.xyz'
            ? http.Response('{}', 402)
            : http.Response('{"code":"Ok","routes":[{"distance":3200,"duration":600,"geometry":{"coordinates":[[89.1205,23.9013],[89.137,23.91]]}}]}', 200),
      ),
    );
    expect((await geo.route(kushtiaCenter, const LatLng(23.91, 89.137))).km, 3.2);
  });

  // ---------- দোকান থেকে অর্ডার ----------
  Shop shopNamed(String id, String name, {bool open = true, String kind = 'food', LatLng at = const LatLng(23.905, 89.121)}) => Shop(
    id: id,
    name: name,
    kind: kind,
    phone: '01812345678',
    place: Place(at, 'মজমপুর গেট'),
    // সারা দিন খোলা, যাতে পরীক্ষা কখন চলল তাতে কিছু না বদলায়
    opens: 0,
    closes: 1439,
    status: ShopStatus.approved,
    open: open,
  );
  Future<void> small(WidgetTester tester) async {
    tester.view.physicalSize = const Size(640, 1136); // ছোট ফোন, ৩২০ চওড়া
    tester.view.devicePixelRatio = 2;
  }

  for (final (bangla, dark) in [(true, false), (false, true)]) {
    testWidgets('দোকান থেকে কেনা: তালিকা, কার্ট, অর্ডার, ধাপ, পিন, শেষ (${bangla ? 'বাংলা' : 'English, ডার্ক'})', (tester) async {
      final rides = DemoRideStore(live: true);
      final app = await startWith(tester, rides: rides);
      await small(tester);
      app.setLanguage(bangla);
      app.setLook(dark ? LookMode.dark : LookMode.light);
      addTearDown(() {
        S.bangla = true;
        Look.dark = false;
      });
      final store = app.shops as DemoShopStore;
      final a = shopNamed('s1', 'রহমান রেস্টুরেন্ট অ্যান্ড কাবাব ঘর'), other = shopNamed('s2', 'নিউ হোটেল');
      final closed = shopNamed('s3', 'আজ বন্ধ', open: false), far = shopNamed('s4', 'ঢাকার দোকান', at: const LatLng(23.8, 90.4));
      store.market = {
        closed: const [ShopItem(id: 'z', name: 'চা', price: 10)],
        far: const [],
        other: const [ShopItem(id: 'c', name: 'পরোটা', price: 15)],
        a: const [
          ShopItem(id: 'a', name: 'কাচ্চি বিরিয়ানি, ফুল প্লেট', price: 180),
          ShopItem(id: 'b', name: 'বোরহানি', price: 40),
          ShopItem(id: 'x', name: 'খাসির রেজালা', price: 250, on: false),
        ],
        shopNamed('g', 'মুদি', kind: 'grocery'): const [],
      };
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await settle(tester);
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      app.go(Screen.services);
      await settle(tester);
      await tap(find.text(S.food));
      expect(app.screen, Screen.market);
      expect(find.text('ঢাকার দোকান'), findsNothing); // ১০ কিমির বাইরে
      expect(find.text('মুদি'), findsNothing);
      expect(find.text(S.closedWord), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'হোটেল');
      await settle(tester);
      expect(find.text(a.name), findsNothing);
      await tap(find.text('নিউ হোটেল'));
      await tap(find.byTooltip(S.addToCart('পরোটা')));
      expect(app.cartTotal, 15);
      app.back();
      await settle(tester);
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      await tap(find.text(a.name));
      expect(find.text(S.itemOff), findsOneWidget);
      expect(find.byTooltip(S.addToCart('খাসির রেজালা')), findsNothing);
      await tap(find.byTooltip(S.addToCart('বোরহানি')));
      expect(find.text(S.cartReplaced), findsOneWidget); // এক অর্ডারে এক দোকান
      ScaffoldMessenger.of(tester.element(find.text('বোরহানি'))).clearSnackBars();
      await settle(tester);
      await tap(find.byTooltip(S.addToCart('কাচ্চি বিরিয়ানি, ফুল প্লেট')));
      await tap(find.byTooltip(S.addToCart('কাচ্চি বিরিয়ানি, ফুল প্লেট')));
      await tap(find.text(S.viewCart(3, 400)));
      expect(app.screen, Screen.cart);
      expect(find.text(taka(400 + 65)), findsOneWidget);

      // অন্য জায়গায় পাঠানো
      await tap(find.text(S.deliverHere));
      expect(find.text(S.whereDeliver), findsOneWidget);
      await tap(find.text(S.confirmPlace));
      expect(app.screen, Screen.cart);

      // সীমার বেশি হলে আটকায়
      rides.shopping = const ShopRules(limit: 300);
      await app.quoteOrder();
      await settle(tester);
      expect(find.text(S.overLimit(300)), findsOneWidget);
      expect(find.text(S.placeOrder(465)), findsNothing);
      rides.shopping = const ShopRules();
      await app.quoteOrder();
      await settle(tester);

      // অর্ডারের মাঝে দোকান বন্ধ হলে জানায়
      final open = {...store.market};
      store.market = {for (final e in open.entries) e.key.id == 's1' ? shopNamed('s1', a.name, open: false) : e.key: e.value};
      store.marketChanged();
      await settle(tester);
      expect(find.text(S.shopNowClosed), findsOneWidget);
      store.market = open;
      store.marketChanged();
      await settle(tester);

      await tap(find.text(S.placeOrder(465)));
      expect(app.screen, Screen.order);
      final o = rides.current!.order!;
      expect((o.shopId, o.goods, o.count, o.items.length, rides.current!.toPay), ('s1', 400, 3, 2, 465));
      expect(app.cart, isEmpty);
      expect(find.text(S.orderWaiting), findsOneWidget);
      await tester.scrollUntilVisible(find.text(S.cancelOrder), 200, scrollable: find.byType(Scrollable).last);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text(S.orderWaiting), -200, scrollable: find.byType(Scrollable).last);
      app.back();
      expect(app.screen, Screen.order);
      rides.change(rides.current!.copyWith(status: RideStatus.cooking));
      await settle(tester);
      expect(find.text(S.cancelOrder), findsNothing); // দোকান নেওয়ার পর ৪৫ মিনিট পর্যন্ত না
      expect(find.text(S.orderPin), findsNothing);
      rides.change(rides.current!.copyWith(status: RideStatus.searching));
      await settle(tester);
      expect(rides.offers, isEmpty); // চালক খোঁজে দোকানের অ্যাপ
      rides.change(rides.current!.copyWith(
        status: RideStatus.accepted, driverId: 'a', driverName: 'জামাল', driverPhone: '01812345678', driverPlate: 'কুষ্টিয়া-হ ১২-৩৪৫৬'));
      await settle(tester);
      expect(find.text('জামাল'), findsOneWidget);
      expect(find.text(digits('4827')), findsOneWidget);
      rides.change(rides.current!.copyWith(status: RideStatus.riding));
      await settle(tester);
      expect(find.text(S.orderComing), findsWidgets);
      expect(tester.takeException(), isNull);
      rides.change(rides.current!.copyWith(status: RideStatus.done));
      await settle(tester);
      expect(app.screen, Screen.done);
      expect(find.text(S.orderArrived), findsOneWidget);
      expect(find.text(taka(465)), findsOneWidget);
      rides.past = [rides.current!];
      app.go(Screen.orders);
      await settle(tester);
      expect(find.text('${a.name} · ${S.items(3)}'), findsOneWidget);
      await tap(find.text(S.shopWord));
      await tap(find.text('${a.name} · ${S.items(3)}'));
      expect(find.text('বোরহানি × ${digits(1)}'), findsOneWidget);
    });
  }

  for (final (bangla, dark) in [(true, false), (false, true)]) {
    testWidgets('লিস্ট দিয়ে বাজার: লিস্ট, জায়গা, চার্জ, কেনা, বিল, শেষ (${bangla ? 'বাংলা' : 'English, ডার্ক'})', (tester) async {
      final rides = DemoRideStore(live: true)..drivers = {'d1': const LatLng(23.905, 89.12)};
      final app = await startWith(tester, rides: rides);
      await small(tester);
      app.setLanguage(bangla);
      app.setLook(dark ? LookMode.dark : LookMode.light);
      addTearDown(() {
        S.bangla = true;
        Look.dark = false;
      });
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await settle(tester);
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      Future<void> write(String key, String text) async {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.enterText(find.byKey(Key(key)), text);
        await settle(tester);
      }

      app.go(Screen.services);
      await settle(tester);
      await tap(find.text(S.food));
      expect(find.text(S.listBazar), findsNothing); // শুধু বাজারের পাতায়
      app.back();
      await settle(tester);
      await tap(find.text(S.bazar));
      await tap(find.text(S.listBazar));
      expect(app.screen, Screen.errand);
      await tap(find.text(S.next));
      expect(find.text(S.needItems), findsOneWidget);
      await write('item0', 'আলু');
      await write('qty0', '২ কেজি');
      await tap(find.text(S.addAnother));
      await write('item1', 'ভুল জিনিস');
      await tap(find.text(S.addAnother));
      await write('item2', 'রুই মাছ');
      await tap(find.byTooltip(S.removeItem).at(1));
      expect(app.errandItems.map((i) => i.line), ['আলু, ২ কেজি', 'রুই মাছ']);
      await tap(find.text(S.next));
      expect(find.text(S.needLimit), findsOneWidget);
      await write('limit', '১৫০০');
      expect(find.text(S.limitTooHigh(1000)), findsOneWidget);
      await write('limit', '৭০০');
      await tap(find.text(S.next));
      expect(app.screen, Screen.errandSend);
      expect(find.text(S.needMarket), findsOneWidget);
      expect(find.text(S.sendToBazar), findsNothing);

      // ফিরে গেলে লিস্ট থাকে
      app.back();
      await settle(tester);
      expect(find.text('রুই মাছ'), findsOneWidget);
      await tap(find.text(S.next));

      await tap(find.text(S.whichMarket));
      expect(app.screen, Screen.destination);
      expect(find.byKey(const Key('placeField')), findsOneWidget);
      await tap(find.text(S.pickOnMap));
      expect(find.text(S.whichMarket), findsOneWidget);
      await tap(find.text(S.confirmPlace));
      expect(app.screen, Screen.errandSend);
      expect((app.errandFrom != null, app.drop), (true, null)); // রাইডের গন্তব্যে মেশে না
      await tap(find.text(S.deliverHere));
      app.back();
      await settle(tester);
      expect(app.screen, Screen.errandSend);
      expect(find.text(taka(65)), findsOneWidget);
      expect(find.text(taka(30)), findsOneWidget);
      expect(find.text(taka(700 + 95)), findsOneWidget);

      // পাঠানোর আগে অ্যাডমিন সেবা বন্ধ করলে
      rides.errands = const ErrandRules(on: false);
      await app.quoteErrand();
      await settle(tester);
      expect(find.text(S.listOff), findsOneWidget);
      expect(find.text(S.sendToBazar), findsNothing);
      rides.errands = const ErrandRules();
      await app.quoteErrand();
      await settle(tester);

      await tap(find.text(S.sendToBazar));
      expect(app.screen, Screen.search);
      expect(rides.offers, isNotEmpty); // যাত্রীর অ্যাপই চালক খোঁজে
      expect(find.text(S.listBazar), findsOneWidget);
      var r = rides.current!;
      expect((r.fare, r.toPay, r.errand!.limit, r.errand!.fee, r.buyerCanCancel), (95, 95, 700, 30, true));
      rides.change(r.copyWith(status: RideStatus.accepted, driverId: 'a', driverName: 'জামাল', driverPhone: '01812345678', driverPlate: 'কুষ্টিয়া-হ ১২-৩৪৫৬'));
      await settle(tester);
      expect(app.screen, Screen.errandTrip);
      expect(find.text(S.toMarket), findsOneWidget);
      expect(find.text(digits('4827')), findsOneWidget);
      await tester.scrollUntilVisible(find.text(S.cancelList), 200, scrollable: find.byType(Scrollable).last);
      rides.change(rides.current!.copyWith(status: RideStatus.arrived));
      await settle(tester);
      expect(find.text(S.cancelList), findsNothing); // কেনা শুরু, আর বাতিল নয়
      expect(find.text(S.listCannotCancel), findsOneWidget);
      app.back();
      expect(app.screen, Screen.errandTrip);
      r = rides.current!;
      rides.change(r.copyWith(status: RideStatus.riding, errand: r.errand!.withBill([60, 0])));
      await settle(tester);
      await tester.scrollUntilVisible(find.text(S.seePhoto), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text(S.notFound), findsOneWidget);
      expect(find.text(taka(60 + 95)), findsOneWidget);
      await tap(find.text(S.seePhoto));
      expect(find.text(S.noPhoto), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      rides.change(rides.current!.copyWith(status: RideStatus.done));
      await settle(tester);
      expect(app.screen, Screen.done);
      expect(find.text(S.listArrived), findsOneWidget);
      expect(find.text(taka(155)), findsOneWidget);
      rides.past = [rides.current!];
      expect(await app.finishRide(), isNull);
      expect((app.errandItems.length, app.errandLimit), (0, ''));
      app.go(Screen.orders);
      await settle(tester);
      await tap(find.text(S.bazar));
      await tap(find.text('আলু, রুই মাছ'));
      expect(find.text('আলু, ২ কেজি'), findsOneWidget);
      expect(find.text(S.errandFee), findsOneWidget);
    });
  }

  test('বাজারের লিস্ট: সার্ভারের তথ্য পড়া, উল্টোপাল্টা হলেও আটকায় না', () {
    const e = Errand(items: [ErrandItem('আলু', '২ কেজি'), ErrandItem('মাছ', '')], limit: 500, fee: 30);
    final back = Errand.from({'errand': e.toMap(), 'bill': [60, 0], 'goods': 60})!;
    expect((back.items.first.line, back.items.last.line, back.limit, back.fee, back.goods, back.priceOf(1)), ('আলু, ২ কেজি', 'মাছ', 500, 30, 60, 0));
    expect(Errand.from({}), isNull);
    final odd = Errand.from({'errand': {'items': ['x', {'name': 5}], 'limit': 'y'}, 'bill': 3})!;
    expect((odd.items.length, odd.limit, odd.bought, odd.priceOf(7)), (2, 0, false, 0));
  });

  for (final (bangla, dark) in [(true, false), (false, true)]) {
    testWidgets('ওষুধ কেনা: ফার্মেসি, ছবি, নাম, দাম, মানা, পিন, শেষ, ইতিহাস (${bangla ? 'বাংলা' : 'English, ডার্ক'})', (tester) async {
      final rides = DemoRideStore(live: true)..medicines = const ShopRules(on: false);
      final app = await startWith(tester, rides: rides);
      await small(tester);
      app.picker = _FakePicker(await SharedPreferences.getInstance(), app.profile!.uid);
      app.setLanguage(bangla);
      app.setLook(dark ? LookMode.dark : LookMode.light);
      addTearDown(() {
        S.bangla = true;
        Look.dark = false;
      });
      (app.shops as DemoShopStore).market = {
        shopNamed('p1', 'সেবা ফার্মেসি অ্যান্ড সার্জিক্যাল', kind: 'pharmacy'): const [],
        shopNamed('s1', 'হোটেল'): const [],
      };
      Future<void> tap(Finder f) async {
        await tester.scrollUntilVisible(f, 150, scrollable: find.byType(Scrollable).first);
        await settle(tester);
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }
      Future<void> press(Finder f) async {
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      app.go(Screen.services);
      await settle(tester);
      await tap(find.text(S.medicine));
      expect(find.text(S.medicineOff), findsOneWidget); // প্যানেলে চালু না করা পর্যন্ত বন্ধ
      expect(find.text('সেবা ফার্মেসি অ্যান্ড সার্জিক্যাল'), findsNothing);
      app.back();
      rides.medicines = const ShopRules(limit: 500);
      await settle(tester);
      await tap(find.text(S.medicine));
      expect(find.text('হোটেল'), findsNothing);
      await press(find.text('সেবা ফার্মেসি অ্যান্ড সার্জিক্যাল'));
      expect(app.screen, Screen.medicine);
      await press(find.text(S.medSend));
      expect(find.text(S.medEmpty), findsOneWidget); // ছবি বা নাম ছাড়া যায় না
      expect(rides.current, isNull);
      await press(find.text(S.rxAdd));
      await press(find.text(S.fromCamera));
      expect(app.medPhoto, isNotNull);
      expect(find.text(S.medEmpty), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const Key('med0')), 150, scrollable: find.byType(Scrollable).first);
      await tester.enterText(find.byKey(const Key('med0')), 'নাপা ৫০০');
      await tester.enterText(find.byKey(const Key('medQty0')), '১০টা');
      await tap(find.text(S.medAnother));
      await tester.enterText(find.byKey(const Key('med1')), 'এন্টাসিড');
      await settle(tester);
      // জায়গা বেছে ফিরলে লেখা আর ছবি থাকে
      await tap(find.text(S.deliverHere));
      await press(find.text(S.confirmPlace));
      expect(app.screen, Screen.medicine);
      expect((app.medItems.length, app.medPhoto != null), (2, true));
      await tester.scrollUntilVisible(find.text(S.deliveryCharge), 150, scrollable: find.byType(Scrollable).first);
      expect(find.text(taka(65)), findsOneWidget);
      await press(find.text(S.medSend));
      expect(app.screen, Screen.order);
      final o = rides.current!.order!;
      expect((o.shopId, o.med, o.goods, o.items.length), ('p1', true, 0, 0)); // অর্ডারের ভেতরে ওষুধের নাম নেই
      expect((app.medItems.length, app.medPhoto), (0, null));
      expect(find.text(S.medWaiting), findsOneWidget);
      await tap(find.text(S.rxSee));
      Navigator.of(tester.element(find.byType(Dialog)), rootNavigator: true).pop();
      await settle(tester);
      expect(find.text(S.medPriceLater), findsOneWidget);

      await rides.priceMedicine(rides.current!.id, const [MedicineItem('নাপা ৫০০', '১০টা', 12), MedicineItem('এন্টাসিড', '', 0)]);
      await settle(tester);
      expect(find.text(S.medPriced, skipOffstage: false), findsOneWidget);
      await tester.scrollUntilVisible(find.text(taka(77)), 150, scrollable: find.byType(Scrollable).first);
      expect(find.text(S.medNone), findsOneWidget);
      await tester.scrollUntilVisible(find.text(S.cancelOrder), 150, scrollable: find.byType(Scrollable).first);
      await press(find.text(S.medConfirm));
      expect(rides.current!.status, RideStatus.cooking);
      expect(find.text(S.cancelOrder), findsNothing);
      expect(find.text(S.medConfirm), findsNothing);
      rides.change(rides.current!.copyWith(
        status: RideStatus.riding, driverId: 'd', driverName: 'জামাল', driverPhone: '01812345678', driverPlate: 'হ-১২'));
      await settle(tester);
      expect(find.text(S.orderPin, skipOffstage: false), findsOneWidget);
      rides.change(rides.current!.copyWith(status: RideStatus.done));
      await settle(tester);
      expect(app.screen, Screen.done);
      expect(find.text(taka(77)), findsOneWidget);
      rides.past = [rides.current!];
      expect(await app.finishRide(), isNull);
      app.go(Screen.orders);
      await settle(tester);
      await tester.ensureVisible(find.text(S.medicine));
      await press(find.text(S.medicine));
      await press(find.textContaining('সেবা ফার্মেসি'));
      expect(find.text(MedicineItem('নাপা ৫০০', '১০টা').line), findsOneWidget);
      expect(find.text(S.rxSee), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('ফার্মেসি: দাম, নেই, যোগ, সীমা, না দেওয়ার কারণ (${bangla ? 'বাংলা' : 'English, ডার্ক'})', (tester) async {
      final rides = DemoRideStore(live: true)
        ..medicines = const ShopRules(limit: 500)
        ..asked = const MedicineList(rx: true, items: [MedicineItem('নাপা ৫০০', '১০টা'), MedicineItem('এন্টাসিড', '')]);
      final app = await startWith(tester, rides: rides);
      tester.view.physicalSize = const Size(640, 3000);
      tester.view.devicePixelRatio = 2;
      app.setLanguage(bangla);
      app.setLook(dark ? LookMode.dark : LookMode.light);
      addTearDown(() {
        S.bangla = true;
        Look.dark = false;
      });
      (app.shops as DemoShopStore).shop = shopNamed('demo', 'সেবা ফার্মেসি', kind: 'pharmacy');
      BookedRide order(String id) => BookedRide(
        id: id, pickup: Place(const LatLng(23.905, 89.121), 'সেবা ফার্মেসি'), drop: Place(kushtiaCenter, 'থানাপাড়া'), km: 1, minutes: 5, fare: 37,
        status: RideStatus.placed, riderId: 'r', riderName: 'সালমা', riderPhone: '01712345678', createdAt: DateTime.now(),
        order: const ShopOrder(shopId: 'demo', name: 'সেবা ফার্মেসি', phone: '01712345678', goods: 0, items: [], med: true),
      );
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await settle(tester);
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      app.setShopMode(true);
      await settle(tester);
      expect(find.text(S.tabItems), findsNothing); // ফার্মেসির পণ্যের তালিকা নেই
      rides.putOrders([order('A')]);
      await settle(tester);
      expect(find.text(S.medNewOrder), findsOneWidget);
      expect(find.text(S.takeOrder), findsNothing);
      expect(find.text(S.rxSee), findsOneWidget);
      await tap(find.text(S.medSendPrice));
      expect(find.text(S.medPriceMissing), findsOneWidget);
      await tap(find.byKey(const Key('none0')));
      await tap(find.byKey(const Key('none1')));
      await tap(find.text(S.medSendPrice));
      expect(find.text(S.medAllNone), findsOneWidget);
      await tap(find.byKey(const Key('none0')));
      await tester.enterText(find.byKey(const Key('medPrice0')), '১২');
      // নতুন অর্ডার এলে লেখা দাম আগের অর্ডারেই থাকে
      rides.putOrders([order('Z'), order('A')]);
      await settle(tester);
      expect(find.descendant(of: find.byKey(const ValueKey('A')), matching: find.text('১২')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('Z')), matching: find.text('১২')), findsNothing);
      rides.putOrders([order('A')]);
      await settle(tester);
      expect(find.text('১২'), findsOneWidget);
      await tap(find.text(S.medAddRow));
      await tester.enterText(find.byKey(const Key('addMed2')), 'সেকলো ২০');
      await tester.enterText(find.byKey(const Key('medPrice2')), '600');
      await tap(find.text(S.medSendPrice));
      expect(find.text(S.overLimit(500)), findsOneWidget);
      await tester.enterText(find.byKey(const Key('medPrice2')), '140');
      await tap(find.text(S.medSendPrice));
      expect([for (final i in rides.asked.items) (i.name, i.price)], [('নাপা ৫০০', 12), ('এন্টাসিড', 0), ('সেকলো ২০', 140)]);
      expect(rides.orders.single.order!.goods, 152);
      expect(find.text(S.medBuyerWait), findsOneWidget);
      expect(find.text(S.medSendPrice), findsNothing);
      rides.putOrders([order('A').copyWith(status: RideStatus.cooking, order: order('A').order!.priced(152))]);
      await settle(tester);
      expect(find.text(S.medPack), findsOneWidget);
      expect(find.text(S.medSealNote), findsOneWidget);
      expect(find.text(S.readyCall), findsOneWidget);
      rides.putOrders([order('B')]);
      await settle(tester);
      await tap(find.text(S.medCannot));
      await tap(find.text(S.medReason('needRx')));
      expect((rides.orders.length, rides.refusedWhy), (0, 'needRx'));
      await tap(find.text(S.tabSales));
      expect(find.text(S.medSetPrices), findsNothing);
      app.setShopMode(false);
      await tester.pump(const Duration(seconds: 30));
    });
  }

  testWidgets('ফার্মেসি না দিলে হোমে কারণ দেখায়', (tester) async {
    final rides = DemoRideStore(live: true);
    final app = await startWith(tester, rides: rides);
    rides.current = BookedRide(
      id: 'o', pickup: Place(kushtiaCenter, 'ফার্মেসি'), drop: Place(kushtiaCenter, 'বাড়ি'), km: 1, minutes: 5, fare: 37,
      status: RideStatus.placed, riderId: app.profile!.uid,
      order: const ShopOrder(shopId: 's', name: 'ফার্মেসি', phone: '01812345678', goods: 0, items: [], med: true),
    );
    app.enterHome();
    await settle(tester);
    expect(app.screen, Screen.order);
    rides.change(rides.current!.copyWith(status: RideStatus.cancelled, cancelledBy: 'shop', cancelWhy: 'needRx'));
    await settle(tester);
    expect(find.text(S.medRefused('needRx')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('দোকান অর্ডার বাদ দিলে হোমে কারণ দেখায়', (tester) async {
    final rides = DemoRideStore(live: true);
    final app = await startWith(tester, rides: rides);
    rides.current = BookedRide(
      id: 'o', pickup: Place(kushtiaCenter, 'দোকান'), drop: Place(kushtiaCenter, 'বাড়ি'), km: 1, minutes: 5, fare: 37,
      status: RideStatus.placed, riderId: app.profile!.uid,
      order: const ShopOrder(shopId: 's', name: 'দোকান', phone: '01812345678', goods: 50, items: [OrderItem(id: 'a', name: 'চাল', price: 50, n: 1)]),
    );
    app.go(Screen.services);
    app.go(Screen.home);
    await settle(tester);
    app.enterHome();
    await settle(tester);
    expect(app.screen, Screen.order);
    rides.change(rides.current!.copyWith(status: RideStatus.cancelled, cancelledBy: 'shop'));
    await settle(tester);
    expect(app.screen, Screen.home);
    expect(find.text(S.orderRefused), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  for (final bangla in [true, false]) {
    testWidgets('দোকানদার: অর্ডার নেওয়া, দুই অর্ডারে দুই চালক, ফেরত, হিসাব (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final rides = DemoRideStore(live: true)..drivers = {'d1': const LatLng(23.905, 89.12), 'd2': const LatLng(23.906, 89.12)};
      final app = await startWith(tester, rides: rides);
      tester.view.physicalSize = const Size(640, 4000); // ৩২০ চওড়া, লম্বা, যাতে সব কার্ড একসাথে দেখা যায়
      tester.view.devicePixelRatio = 2;
      S.bangla = bangla;
      addTearDown(() => S.bangla = true);
      final store = app.shops as DemoShopStore..shop = shopNamed('demo', 'রহিম স্টোর', kind: 'grocery');
      await store.saveItem('demo', const ShopItem(name: 'চাল', price: 70));
      BookedRide order(String id, {int goods = 140}) => BookedRide(
        id: id, pickup: Place(const LatLng(23.905, 89.121), 'রহিম স্টোর'), drop: Place(kushtiaCenter, 'থানাপাড়া'), km: 1, minutes: 5, fare: 37,
        status: RideStatus.placed, riderId: 'r', riderName: 'সালমা $id', riderPhone: '01712345678', createdAt: DateTime.now(),
        order: ShopOrder(shopId: 'demo', name: 'রহিম স্টোর', phone: '01712345678', goods: goods, items: const [OrderItem(id: '1', name: 'চাল', price: 70, n: 2)]),
      );
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await settle(tester);
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      app.setShopMode(true);
      await settle(tester);
      expect(find.text(S.noShopOrders), findsOneWidget);
      rides.putOrders([order('A'), order('B', goods: 20)]);
      await settle(tester);
      expect(find.text(S.newOrder), findsNWidgets(2));
      expect(find.text(S.priceDiffers(140)), findsOneWidget); // B-তে দাম কম দেখানো
      expect(app.newOrders, 2);
      await tap(find.text(S.refuse).last);
      await tap(find.text(S.yesRefuse));
      expect(rides.orders.length, 1);
      rides.putOrders([...rides.orders, order('C')]);
      await settle(tester);
      for (var i = 0; i < 2; i++) {
        await tap(find.text(S.takeOrder).first);
      }
      expect(app.newOrders, 0);
      await tap(find.text(S.readyCall).first);
      await tap(find.text(S.readyCall).first);
      expect(rides.offers.toSet(), {'d1', 'd2'}); // এক চালককে একসাথে দুটো নয়
      rides.putOrders([
        for (final r in rides.orders)
          r.id == 'A'
              ? r.copyWith(status: RideStatus.arrived, driverId: 'd1', driverName: 'জামাল', driverPhone: '01812345678', driverPlate: 'হ-১২')
              : r,
      ]);
      await settle(tester);
      expect(find.text(S.takeFromDriver(140)), findsOneWidget);
      expect(app.finderOf('A'), isNull);
      expect(app.finderOf('C'), isNotNull);
      rides.putOrders([for (final r in rides.orders) r.id == 'A' ? r.copyWith(status: RideStatus.riding) : r]);
      await settle(tester);
      await tap(find.text(S.goodsReturned));
      await tap(find.text(S.yesReturned));
      expect(rides.orders.map((r) => r.id), ['C']);
      rides.past = [order('D').copyWith(status: RideStatus.done, endedAt: DateTime.now())];
      await tap(find.text(S.tabSales));
      expect(find.text(taka(140)), findsWidgets);
      expect(find.text('সালমা D'), findsOneWidget);
      app.setShopMode(false);
      await settle(tester);
      expect((app.shopOrders, app.finderOf('C')), (null, null));
      await tester.pump(const Duration(seconds: 30));
    });
  }

  test('দোকানের সময়: রাত পেরোনো, আর উল্টোপাল্টা অর্ডার', () {
    Shop s(int a, int b) => Shop(name: 'ক', kind: 'food', place: Place(kushtiaCenter, 'ক'), opens: a, closes: b, open: true);
    DateTime at(int h) => DateTime(2026, 12, 27, h);
    expect([for (final h in [9, 10, 21, 22]) s(600, 1320).openAt(at(h))], [false, true, true, false]);
    expect([for (final h in [17, 18, 23, 1, 2]) s(1080, 120).openAt(at(h))], [false, true, true, true, false]);
    final bad = ShopOrder.from({'shopId': 's', 'order': {'items': [1, {'price': 'x'}], 'goods': 5}})!;
    expect((bad.items.length, bad.itemsTotal, bad.goods), (2, 0, 5));
    expect(ShopOrder.from({'status': 'done'}), isNull);
  });

  testWidgets('স্ক্রিনের রং: লাইট, ডার্ক, ফোনের মতো; মনে থাকে', (tester) async {
    addTearDown(() => Look.dark = false);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = await _start(tester, {'language': 'bn'});
    expect(Look.dark, isFalse);
    await tester.tap(find.bySemanticsLabel(S.account));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.lookDark));
    await tester.pumpAndSettle();
    expect((Look.dark, app.look.mode), (true, LookMode.dark));
    expect(Theme.of(tester.element(find.text('কোথায় যাবেন আজ?'))).brightness, Brightness.dark);
    app.setLook(LookMode.phone);
    expect(Look.dark, isFalse);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(Look.dark, isTrue);
    expect((await SharedPreferences.getInstance()).getString('look'), 'phone');
    expect(tester.takeException(), isNull);
  });
}
