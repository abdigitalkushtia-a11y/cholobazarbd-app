import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd/app_state.dart';
import 'package:cholobazarbd/main.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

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

  testWidgets('কার্টে খাবার বাড়ানো-কমানো যায়, অর্ডারে মোট ঠিক থাকে', (tester) async {
    final app = await _start(tester, {'language': 'en'});
    app.go(Screen.food);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.addToCart(foods[0].name)));
    await tester.pump();
    await tester.tap(find.byTooltip(S.addToCart(foods[0].name)));
    await tester.pump();
    expect(app.countOf(foods[0]), 2);
    await tester.tap(find.byTooltip(S.removeFromCart(foods[0].name)));
    await tester.pump();
    expect(app.cartItems, 1);
    expect(app.cartTotal, foods[0].price);

    app.go(Screen.cart);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(S.placeOrder(foods[0].price + 30)));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.ordered);
    expect(app.lastOrderTotal, foods[0].price + 30);
    expect(app.cartItems, 0);
  });

  testWidgets('কার্টের শেষ খাবার কমালে তালিকায় ফেরে', (tester) async {
    final app = await _start(tester, {'language': 'en'});
    app.addFood(foods[1]);
    app.go(Screen.cart);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.removeFromCart(foods[1].name)));
    await tester.pumpAndSettle();
    expect(app.screen, Screen.food);
  });

  testWidgets('রাইড শেষে তারা দিলে শব্দ দেখায়, পার্সেল পাতা ঠিক খোলে', (tester) async {
    final app = await _start(tester, {'language': 'en'});
    app.go(Screen.done);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(S.stars(4)));
    await tester.pump();
    expect(app.rating, 4);
    expect(find.text(S.ratingLabel(4)), findsOneWidget);

    app.go(Screen.parcel);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(S.chargeCash), findsOneWidget);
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
}
