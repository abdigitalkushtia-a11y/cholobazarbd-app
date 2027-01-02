import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_driver/driver_service.dart';
import 'package:cholobazarbd_driver/driver_state.dart';
import 'package:cholobazarbd_driver/main.dart';

/// ক্যামেরা ছাড়া: ছবিগুলো আগে তোলা আছে ধরে নেয়
class _FakePicker extends PhotoPicker {
  _FakePicker(super.prefs, super.uid);
  Map<String, Uint8List> photos = {for (final k in docKinds) k: base64Decode(_png)};

  @override
  Future<Map<String, Uint8List>> restore(List<String> kinds) async => photos;

  @override
  Future<Uint8List?> pick(String kind, {required bool camera}) async => base64Decode(_png);
}

Future<DriverState> _start(WidgetTester tester, Map<String, Object> saved) async {
  // সাধারণ ফোনের মাপ (৩৬০ x ৮০০), যাতে পুরো স্ক্রিন দেখা যায়
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(saved);
  final d = DriverState(await SharedPreferences.getInstance());
  await tester.pumpWidget(DriverApp(d));
  await tester.pump(const Duration(milliseconds: 300));
  return d;
}

void main() {
  testWidgets('প্রথমবার খুললে ভাষা বাছাইয়ের স্ক্রিন আসে', (tester) async {
    await _start(tester, {});
    expect(find.text('Cholo Bazar BD Driver'), findsOneWidget);
    expect(find.text('বাংলা'), findsOneWidget);
  });

  testWidgets('বাংলা হোমে আয় আর নতুন রিকোয়েস্ট দেখায়', (tester) async {
    await _start(tester, {'language': 'bn'});
    expect(find.text('আজকের আয়'), findsOneWidget);
    expect(find.text('নতুন রাইড রিকোয়েস্ট'), findsOneWidget);
  });

  testWidgets('১৫ সেকেন্ডে না নিলে রিকোয়েস্ট চলে যায়', (tester) async {
    final d = await _start(tester, {'language': 'en'});
    await tester.pump(Duration(seconds: requestSeconds + 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.requestMissed, isTrue);
    expect(find.text(S.missedNote), findsOneWidget);
  });

  testWidgets('ভুল পিনে রাইড শুরু হয় না, সঠিক পিনে হয়', (tester) async {
    final d = await _start(tester, {'language': 'en'});
    d.acceptRequest();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(S.arrivedAtPickup));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.tripStep, TripStep.waiting);
    await tester.enterText(find.byType(TextField), '1111');
    await tester.tap(find.text(S.startWithPin));
    await tester.pump();
    expect(d.tripStep, TripStep.waiting);
    await tester.enterText(find.byType(TextField), '4827');
    await tester.tap(find.text(S.startWithPin));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.tripStep, TripStep.riding);
  });

  testWidgets('যাত্রী ৫ মিনিটে না এলে বাতিল করা যায়', (tester) async {
    final d = await _start(tester, {'language': 'en'});
    d.acceptRequest();
    d.arriveAtPickup();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(S.noShowCancel), findsNothing);
    d.skipWaitDemo();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.noShowCancel));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.home);
    expect(d.lastRideCancelled, isTrue);
  });

  testWidgets('রাইড শেষে রেটিং দিলে আয় আর কমিশন বাড়ে', (tester) async {
    final d = await _start(tester, {'language': 'en'});
    final earned = d.earnings;
    final due = d.commissionDue;
    d.acceptRequest();
    d.arriveAtPickup();
    d.startRide('4827');
    d.endRide();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(S.submit));
    await tester.pump();
    expect(d.screen, DriverScreenId.rate); // তারা না বাছলে জমা হয় না
    await tester.tap(find.byTooltip('5'));
    await tester.tap(find.text(S.submit));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.home);
    expect(d.earnings, earned + demoFare);
    expect(d.commissionDue, due + demoCommission);
  });

  testWidgets('আয়, ইতিহাস, প্রোফাইল, কমিশন আর ঘোষণার পাতা খোলে', (tester) async {
    final d = await _start(tester, {'language': 'en'});
    for (final page in [
      DriverScreenId.earnings,
      DriverScreenId.history,
      DriverScreenId.profile,
      DriverScreenId.commission,
      DriverScreenId.notices,
    ]) {
      d.go(page);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byTooltip(S.back), findsWidgets);
    }
  });

  Future<(DriverState, DemoDriverService)> live(WidgetTester tester, {bool approved = true, GeoService? geo}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'bn'});
    final prefs = await SharedPreferences.getInstance();
    final service = DemoDriverService(approved: approved, autoApprove: false, live: true);
    const me = Profile(uid: 'demo-01812345678', name: 'করিম', phone: '01812345678');
    final d = DriverState(
      prefs,
      auth: DemoAuthService(signedInAs: me),
      profile: me,
      service: service,
      geo: geo,
    )..picker = _FakePicker(prefs, me.uid);
    await tester.pumpWidget(DriverApp(d));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    return (d, service);
  }

  testWidgets('আবেদন: তথ্য, কাগজ, অপেক্ষা, ফেরত, আবার জমা, অনুমোদন', (tester) async {
    final (d, service) = await live(tester, approved: false);
    expect(d.screen, DriverScreenId.apply);
    expect(find.text(S.ownBikeOnly), findsOneWidget);
    // তথ্য ছাড়া এগোয় না
    await tester.tap(find.text(S.nextStep));
    await tester.pump();
    expect(find.text(S.plateMissing), findsOneWidget);
    await tester.enterText(find.byKey(const Key('plateField')), 'কুষ্টিয়া-হ ১২-৩৪৫৬');
    await tester.enterText(find.byKey(const Key('modelField')), 'হিরো, কালো');
    await tester.tap(find.text(S.nextStep));
    await tester.pump();
    expect(docKinds.length, 6);
    expect(find.text(S.docGiven), findsNWidgets(6));
    expect(find.text(S.docBikePlate), findsOneWidget);
    expect(find.text(S.docBikeReg), findsOneWidget);
    // মাঝপথে নেট গেলে বার্তা দেখায়, পরেরবার শুধু বাকিগুলো যায়
    service.failSending = true;
    await tester.ensureVisible(find.text(S.submitApplication));
    await tester.pump();
    await tester.tap(find.text(S.submitApplication));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.submitFailed), findsOneWidget);
    service.failSending = false;
    await tester.ensureVisible(find.text(S.submitApplication));
    await tester.pump();
    await tester.tap(find.text(S.submitApplication));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(service.sent, docKinds);
    expect(d.screen, DriverScreenId.waiting);
    expect(tester.takeException(), isNull);

    service.setRecord(DriverRecord(
      status: DriverStatus.returned, plate: 'কুষ্টিয়া-হ ১২-৩৪৫৬', model: 'হিরো', reason: 'NID ঝাপসা', docs: docKinds.toSet()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.apply);
    expect(find.text('NID ঝাপসা'), findsOneWidget);
    expect(find.text('কুষ্টিয়া-হ ১২-৩৪৫৬'), findsOneWidget);

    service.setRecord(const DriverRecord(status: DriverStatus.approved, plate: 'ক', model: 'খ'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.home);
    expect(find.text('করিম'), findsOneWidget);
  });

  testWidgets('ছবি বাকি থাকলে আবেদন জমা হয় না', (tester) async {
    final (d, service) = await live(tester, approved: false);
    (d.picker as _FakePicker).photos = {};
    d.go(DriverScreenId.waiting);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    d.go(DriverScreenId.apply);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('plateField')).last, '12-3456');
    await tester.enterText(find.byKey(const Key('modelField')).last, 'Hero');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(S.nextStep));
    await tester.pump();
    await tester.ensureVisible(find.text(S.submitApplication));
    await tester.pump();
    await tester.tap(find.text(S.submitApplication));
    await tester.pump();
    expect(find.text(S.docsMissing), findsOneWidget);
    expect(service.sent, isEmpty);
  });

  testWidgets('আসল অ্যাপে অনলাইন হলে লোকেশন যায়, অফলাইনে মুছে যায়, নমুনা আয় নেই', (tester) async {
    final (d, service) = await live(tester);
    expect((d.online, d.earnings, d.hasRequest), (false, 0, false));
    expect(find.text(S.showRequestDemo), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump();
    expect(d.online, isTrue);
    expect(service.spots, [kushtiaCenter]);
    expect(find.text(S.liveOnlineHint), findsOneWidget);
    // ৮ সেকেন্ডের আগে আবার পাঠায় না, কিন্তু ম্যাপে নড়ে
    const next = LatLng(23.91, 89.13);
    service.gps.add(next);
    await tester.pump();
    expect((service.spots.length, d.me), (1, next));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump();
    expect((d.online, service.spots.length), (false, 0));
    // অনলাইনে থাকতে অনুমোদন তুলে নিলে সাথে সাথে অফলাইন
    await d.toggleOnline();
    expect(d.online, isTrue);
    service.setRecord(const DriverRecord(status: DriverStatus.returned, plate: 'ক'));
    await tester.pump(const Duration(milliseconds: 300));
    expect((d.online, service.spots.length, d.screen), (false, 0, DriverScreenId.apply));
    expect(tester.takeException(), isNull);
  });

  const booked = BookedRide(
    id: 'r1',
    pickup: Place(LatLng(23.905, 89.125), 'মজমপুর গেট'),
    drop: Place(LatLng(23.93, 89.15), 'রেলস্টেশন'),
    km: 4.2,
    minutes: 14,
    fare: 78,
    riderId: 'rider',
    riderName: 'সালমা',
    riderPhone: '01712345678',
    offerTo: 'demo-01812345678',
  );
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('অ্যাডমিনের নিয়ম: রিকোয়েস্টের সময় আর অপেক্ষার মিনিট', (tester) async {
    addTearDown(() => AppRules.now = const AppRules());
    final (d, service) = await live(tester);
    service.rules.add(const AppRules(seconds: 30, noShow: 2));
    await d.toggleOnline();
    await settle(tester);
    service.offerStream.add(booked);
    await settle(tester);
    expect(find.text(S.accept), findsOneWidget);
    await tester.pump(const Duration(seconds: 20));
    expect(find.text(S.accept), findsOneWidget); // ১৫ সেকেন্ডের পরেও আছে
    await tester.pump(const Duration(seconds: 12));
    await settle(tester);
    expect(find.text(S.accept), findsNothing);
    expect(find.textContaining('৩০ সেকেন্ডে'), findsOneWidget);
    expect((noShowWait, S.tooEarlyNoShow.contains('২ মিনিট')), (const Duration(minutes: 2), true));
    expect(tester.takeException(), isNull);
  });

  for (final (v, bangla) in [('auto', true), ('auto', false), ('car', true), ('car', false)]) {
    testWidgets('আবেদন: $v (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final (d, service) = await live(tester, approved: false);
      tester.view.physicalSize = const Size(960, 1704); // ছোট ফোন, ৩২০ চওড়া
      d.setLanguage(bangla);
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.vehicleName(v)));
      await tester.pump();
      expect(find.text(S.ownOnly(v)), findsOneWidget);
      expect(find.text(S.ownBikeOnly), findsNothing);
      Future<void> show(Finder f) => tester.scrollUntilVisible(f, 80, scrollable: find.byType(Scrollable).first);
      await show(find.byKey(const Key('plateField')));
      await tester.enterText(find.byKey(const Key('plateField')), 'পৌর ১২৩৪');
      await show(find.byKey(const Key('modelField')));
      await tester.enterText(find.byKey(const Key('modelField')), 'সবুজ ইজিবাইক');
      // বাইকের ছবি তোলা ছিল, গাড়ি বদলানোয় ওই দুটো আবার লাগবে
      await show(find.text(S.nextStep));
      await tester.tap(find.text(S.nextStep));
      await tester.pump();
      await show(find.text(S.docPlateOf(v)));
      await show(find.text(S.docPaperOf(v)));
      await show(find.text(S.submitApplication));
      await tester.pump();
      await tester.tap(find.text(S.submitApplication));
      await tester.pump();
      await show(find.text(S.docsMissing));
      expect(service.sent, isEmpty);
      expect(tester.takeException(), isNull);
      // অনুমোদনের পর রিকোয়েস্টে গাড়ির নাম, প্রোফাইলে গাড়ির তথ্য
      service.setRecord(DriverRecord(status: DriverStatus.approved, vehicle: v, plate: 'পৌর ১২৩৪', model: 'সবুজ ইজিবাইক', docs: docKinds.toSet()));
      await settle(tester);
      await d.toggleOnline();
      await settle(tester);
      service.offerStream.add(booked);
      await settle(tester);
      expect(find.text(S.newRequestOf(v)), findsOneWidget);
      expect(tester.takeException(), isNull);
      service.offerStream.add(null);
      await settle(tester);
      tester.view.physicalSize = const Size(1080, 2400);
      d.go(DriverScreenId.profile);
      await settle(tester);
      await show(find.text(S.vehicleName(v)));
      await show(find.text(S.docPaperOf(v)));
      expect(tester.takeException(), isNull);
    });
  }

  for (final bangla in [true, false]) {
    testWidgets('আসল রাইড: রিকোয়েস্ট থেকে রেটিং (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final (d, service) = await live(tester);
      S.bangla = bangla;
      addTearDown(() => S.bangla = true);
      await d.toggleOnline();
      await settle(tester);
      expect(service.free, isNotNull);
      service.offerStream.add(booked);
      await settle(tester);
      expect(find.text('মজমপুর গেট'), findsOneWidget);
      expect(find.text(taka(78)), findsOneWidget);
      await tester.ensureVisible(find.text(S.accept));
      await tester.pump();
      await tester.tap(find.text(S.accept));
      await settle(tester);
      expect((d.screen, d.tripStep), (DriverScreenId.trip, TripStep.toPickup));
      expect(service.free, isNull); // অন্য যাত্রী আর এই চালককে পাবেন না
      expect(service.tripSpot, isNotNull);
      expect(find.text('সালমা'), findsOneWidget);
      await tester.ensureVisible(find.text(S.arrivedAtPickup));
      await tester.tap(find.text(S.arrivedAtPickup));
      await settle(tester);
      expect(d.tripStep, TripStep.waiting);
      expect(find.text(S.skipWaitDemo), findsNothing);
      await tester.enterText(find.byType(TextField), '1111');
      await tester.ensureVisible(find.text(S.startWithPin));
      await tester.tap(find.text(S.startWithPin));
      await settle(tester);
      expect(d.tripStep, TripStep.waiting);
      expect(find.text(S.pinWrong), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(TextField))).clearSnackBars();
      await settle(tester);
      await tester.enterText(find.byType(TextField), '৪৭২৯');
      await tester.tap(find.text(S.startWithPin));
      await settle(tester);
      expect(d.tripStep, TripStep.riding);
      expect(tester.takeException(), isNull);
      expect(decodeLine(service.line), hasLength(1)); // পথ জমা শুরু
      // নেট না থাকলে রাইড শেষ হয় না, কারণ দেখায়
      service.failRide = true;
      await tester.tap(find.text(S.endRide));
      await settle(tester);
      expect(find.text(S.actionFailed), findsOneWidget);
      service.failRide = false;
      expect(await d.endRide(), isNull);
      await settle(tester);
      expect(d.screen, DriverScreenId.rate);
      expect(service.tripSpot, isNull);
      expect(find.text(taka(78)), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.text(S.complain))).clearSnackBars();
      await settle(tester);
      await tester.ensureVisible(find.text(S.complain));
      await tester.pump();
      await tester.tap(find.text(S.complain));
      await settle(tester);
      await tester.tap(find.text(S.complaintSend));
      await settle(tester);
      expect(find.text(S.complaintPick), findsOneWidget);
      await tester.tap(find.text(S.complaintKind('notPaid')));
      await tester.pump();
      await tester.tap(find.text(S.complaintSend));
      await settle(tester);
      expect(service.complaint, ('notPaid', ''));
      expect(find.text(S.complaintSent), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(await d.finishWithRating(4), isNull);
      await settle(tester);
      // ভাড়া ৭৮, ১৫% কমিশন ১২: আয় ৬৬, পাওনা ১২
      expect((d.screen, service.stars, d.earnings, d.ridesToday), (DriverScreenId.home, 4, 66, 1));
      expect((d.commissionDue, d.blocked), (12, false));
      d.go(DriverScreenId.commission);
      await settle(tester);
      expect(find.text('+ ${taka(12)}'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(service.free, isNotNull);
      for (final p in [DriverScreenId.earnings, DriverScreenId.history]) {
        d.go(p);
        await settle(tester);
        expect(find.text(taka(78)), findsWidgets);
        expect(tester.takeException(), isNull);
      }
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final (bangla, light) in [(true, false), (false, true)]) {
    testWidgets('বাজারের লিস্ট: রিকোয়েস্ট, দাম, পাইনি, সীমা, ছবি, পিন (${bangla ? 'বাংলা' : 'English, লাইট'})', (tester) async {
      final (d, service) = await live(tester);
      tester.view.physicalSize = const Size(640, 1136); // ৩২০ চওড়া
      tester.view.devicePixelRatio = 2;
      S.bangla = bangla;
      d.setLook(light ? LookMode.light : LookMode.dark);
      addTearDown(() => S.bangla = true);
      d.picker = _FakePicker(await SharedPreferences.getInstance(), 'e');
      await d.toggleOnline();
      await settle(tester);
      service.offerStream.add(BookedRide(
        id: 'e1',
        pickup: booked.pickup,
        drop: booked.drop,
        km: booked.km,
        minutes: booked.minutes,
        fare: 95,
        riderId: 'r',
        riderName: 'সালমা',
        riderPhone: '01712345678',
        errand: const Errand(limit: 700, fee: 30, items: [
          ErrandItem('আলু', '২ কেজি'),
          ErrandItem('দেশি পেঁয়াজ বড় সাইজের', '১ কেজি'),
          ErrandItem('রুই মাছ', ''),
        ]),
      ));
      await settle(tester);
      expect(find.text(S.newList(3)), findsOneWidget);
      expect(find.text(S.upToTaka(700)), findsOneWidget);
      expect(find.text(taka(95)), findsOneWidget);
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pump();
        await tester.tap(f);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      Future<void> price(int i, String n) async {
        await tester.ensureVisible(find.byKey(Key('price$i')));
        await tester.enterText(find.byKey(Key('price$i')), n);
        await settle(tester);
      }

      await tap(find.text(S.accept));
      expect(find.text(S.goingToMarket), findsOneWidget);
      await tap(find.text(S.reachedMarket));
      expect(find.text('সালমা'), findsOneWidget);
      await tap(find.text(S.boughtAndGo));
      expect(find.text(S.fillEveryItem), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tap(find.byKey(Key('missing$i')));
      }
      await tap(find.text(S.boughtAndGo));
      expect(find.text(S.nothingBought), findsOneWidget);
      await tap(find.byKey(const Key('missing0')));
      await tap(find.byKey(const Key('missing1')));
      await price(0, '৬০');
      await price(1, '650');
      expect(find.text(taka(710)), findsOneWidget);
      await tap(find.text(S.boughtAndGo));
      expect(find.text(S.overCustomerLimit(700)), findsOneWidget);
      await price(1, '110');
      await tap(find.text(S.boughtAndGo));
      expect(find.text(S.needPhoto), findsOneWidget);
      await tap(find.text(S.takeGoodsPhoto));
      expect(find.text(S.retakePhoto), findsOneWidget);

      // ক্যামেরা খুলে অ্যাপ বন্ধ হয়ে গেলেও দাম থাকে
      d.go(DriverScreenId.home);
      await settle(tester);
      d.go(DriverScreenId.trip);
      await settle(tester);
      expect(find.text(taka(170)), findsOneWidget);
      await tap(find.text(S.takeGoodsPhoto));

      service.failRide = true;
      await tap(find.text(S.boughtAndGo));
      expect(find.text(S.actionFailed), findsOneWidget);
      service.failRide = false;
      await tap(find.text(S.boughtAndGo));
      expect((service.ride!.status, service.ride!.errand!.goods), (RideStatus.riding, 170));
      expect(service.ride!.errand!.bill, [60, 110, 0]);
      expect(service.billPhoto, isNotNull);
      expect(d.picker.draft('prices_e1'), '');
      expect(find.text(S.goodsGoing), findsOneWidget);
      expect(find.text(taka(265)), findsOneWidget);
      await tester.enterText(find.byType(TextField), '0000');
      await tap(find.text(S.goodsGiven));
      expect(service.ride!.status, RideStatus.riding);
      await tester.enterText(find.byType(TextField), '4729');
      await settle(tester);
      await tap(find.text(S.goodsGiven));
      expect(service.ride!.status, RideStatus.done);
      expect(find.text(taka(265)), findsOneWidget);
      expect(await d.finishWithRating(5), isNull);
      await settle(tester);
      expect(d.commissionDue, 14); // শুধু চার্জের ওপর: ৯৫-এর ১৫%
      d.go(DriverScreenId.history);
      await settle(tester);
      expect(find.textContaining(S.bazar), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final (bangla, light) in [(true, false), (false, true)]) {
    testWidgets('দোকানের অর্ডার: দোকানে টাকা, জিনিস নেওয়া, ক্রেতার পিন (${bangla ? 'বাংলা' : 'English, লাইট'})', (tester) async {
      final (d, service) = await live(tester);
      tester.view.physicalSize = const Size(640, 1136); // ৩২০ চওড়া
      tester.view.devicePixelRatio = 2;
      S.bangla = bangla;
      d.setLook(light ? LookMode.light : LookMode.dark);
      addTearDown(() => S.bangla = true);
      await d.toggleOnline();
      await settle(tester);
      service.offerStream.add(BookedRide(
        id: 'o1',
        pickup: booked.pickup,
        drop: booked.drop,
        km: booked.km,
        minutes: booked.minutes,
        fare: 45,
        riderId: 'r',
        riderName: 'সালমা',
        riderPhone: '01712345678',
        order: const ShopOrder(
          shopId: 's',
          name: 'রহিম স্টোর',
          phone: '01912345678',
          goods: 400,
          items: [OrderItem(id: 'a', name: 'চাল মিনিকেট, ৫ কেজি', price: 200, n: 2)],
        ),
      ));
      await settle(tester);
      expect(find.text(S.newOrder), findsOneWidget);
      expect((d.fare, d.cash), (45, 445));
      expect(find.text(taka(445)), findsOneWidget);
      Future<void> tap(String text) async {
        await tester.ensureVisible(find.text(text));
        await tester.pump();
        await tester.tap(find.text(text));
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      await tap(S.accept);
      expect(find.text(S.goingToShop), findsOneWidget);
      await tap(S.reachedShop);
      expect(find.byType(TextField), findsNothing); // দোকানে পিন লাগে না
      expect(find.text(taka(400)), findsOneWidget);
      await tap(S.gotGoods);
      expect(find.text(S.goodsGoing), findsOneWidget);
      expect(find.text('সালমা'), findsOneWidget);
      await tap(S.goodsGiven);
      expect(service.ride!.status, RideStatus.riding); // পিন ছাড়া শেষ হয় না
      await tester.enterText(find.byType(TextField), '0000');
      await settle(tester);
      await tap(S.goodsGiven);
      expect(service.ride!.status, RideStatus.riding);
      await tester.enterText(find.byType(TextField), '4729');
      await settle(tester); // ভুল পিনের বার্তা সরে যাক
      await tap(S.goodsGiven);
      expect(service.ride!.status, RideStatus.done);
      expect(find.text(taka(445)), findsOneWidget);
      expect(await d.finishWithRating(5), isNull);
      await settle(tester);
      expect(d.commissionDue, 7); // কমিশন শুধু ডেলিভারি চার্জে: ৪৫-এর ১৫%
      d.go(DriverScreenId.history);
      await settle(tester);
      expect(find.textContaining(S.shopWord), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final (bangla, light) in [(true, false), (false, true)]) {
    testWidgets('ওষুধের প্যাকেট: নাম দেখায় না, টাকা ঠিক (${bangla ? 'বাংলা' : 'English, লাইট'})', (tester) async {
      final (d, service) = await live(tester);
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      S.bangla = bangla;
      d.setLook(light ? LookMode.light : LookMode.dark);
      addTearDown(() => S.bangla = true);
      await d.toggleOnline();
      await settle(tester);
      service.offerStream.add(BookedRide(
        id: 'm1', pickup: booked.pickup, drop: booked.drop, km: booked.km, minutes: booked.minutes, fare: 45,
        riderId: 'r', riderName: 'সালমা', riderPhone: '01712345678',
        order: const ShopOrder(shopId: 's', name: 'সেবা ফার্মেসি', phone: '01912345678', goods: 152, items: [], med: true),
      ));
      await settle(tester);
      expect(find.text(S.medPacket), findsOneWidget);
      expect(find.text(S.medPacketNote), findsOneWidget);
      expect(find.text(taka(197)), findsOneWidget);
      Future<void> tap(String text) async {
        await tester.ensureVisible(find.text(text));
        await tester.pump();
        await tester.tap(find.text(text));
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      await tap(S.accept);
      expect(find.text(S.goingToPharmacy), findsOneWidget);
      await tap(S.reachedPharmacy);
      expect(find.text(S.takePacket), findsOneWidget);
      expect(find.text(S.payPharmacy), findsOneWidget);
      await tap(S.gotPacket);
      await tester.enterText(find.byType(TextField), '4729');
      await settle(tester);
      await tap(S.packetGiven);
      expect(service.ride!.status, RideStatus.done);
      expect(await d.finishWithRating(5), isNull);
      await settle(tester);
      d.go(DriverScreenId.history);
      await settle(tester);
      expect(find.textContaining(S.medicine), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  }

  for (final bangla in [true, false]) {
    testWidgets('পার্সেল: রিকোয়েস্ট, টাকা নেওয়া, প্রাপককে দেওয়া (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final (d, service) = await live(tester);
      S.bangla = bangla;
      addTearDown(() => S.bangla = true);
      await d.toggleOnline();
      await settle(tester);
      service.offerStream.add(BookedRide(
        id: 'p1',
        pickup: booked.pickup,
        drop: booked.drop,
        km: booked.km,
        minutes: booked.minutes,
        fare: 98,
        riderId: 'r',
        riderName: 'সালমা',
        riderPhone: '01712345678',
        parcel: const Parcel(what: 'কাপড়', kg: 5, toName: 'রহিম', toPhone: '01912345678'),
      ));
      await settle(tester);
      expect(find.text(S.newParcel), findsOneWidget);
      expect(find.text(S.parcelLine('কাপড়', 5)), findsOneWidget);
      await tester.ensureVisible(find.text(S.accept));
      await tester.pump();
      await tester.tap(find.text(S.accept));
      await settle(tester);
      expect(find.text(S.goingToSender), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(S.reachedSender));
      await tester.tap(find.text(S.reachedSender));
      await settle(tester);
      expect(find.text(S.enterSenderPin), findsOneWidget);
      expect(find.text(S.cashFromSender), findsOneWidget);
      expect(find.text(taka(98)), findsOneWidget);
      await tester.enterText(find.byType(TextField), '4729');
      await tester.ensureVisible(find.text(S.startParcel));
      await tester.tap(find.text(S.startParcel));
      await settle(tester);
      expect(find.text(S.parcelGoing), findsOneWidget);
      expect(find.text(S.collectCash), findsNothing); // টাকা আগেই নেওয়া
      expect(find.byTooltip(S.call), findsOneWidget); // প্রাপককে কল
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(S.parcelGiven));
      await tester.tap(find.text(S.parcelGiven));
      await settle(tester);
      expect(find.text(S.cashTaken), findsOneWidget);
      expect(await d.finishWithRating(5), isNull);
      await settle(tester);
      expect(d.commissionDue, 15); // ৯৮-এর ১৫%
      d.go(DriverScreenId.history);
      await settle(tester);
      expect(find.textContaining('কাপড়'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('রিকোয়েস্ট: ১৫ সেকেন্ড, বাদ, দেরি, যাত্রীর বাতিল', (tester) async {
    final (d, service) = await live(tester);
    await d.toggleOnline();
    service.offerStream.add(booked);
    await settle(tester);
    expect(d.hasRequest, isTrue);
    await tester.pump(Duration(seconds: requestSeconds));
    expect((d.hasRequest, d.requestMissed), (false, true));
    service.offerStream.add(booked); // একই রিকোয়েস্ট আবার দেখায় না
    await settle(tester);
    expect(d.hasRequest, isFalse);
    service.offerStream.add(null);
    await settle(tester);
    // আবার জিজ্ঞেস করলে দেখায়; এবার গ্রহণের আগেই অন্য কারো হয়ে গেছে
    service.offerStream.add(booked);
    await settle(tester);
    expect(d.hasRequest, isTrue);
    service.denyRide = true;
    await d.acceptRequest();
    await settle(tester);
    expect((d.trip, d.screen), (null, DriverScreenId.home));
    expect(find.text(S.requestGone), findsOneWidget);
    service.denyRide = false;
    service.offerStream.add(null);
    await settle(tester);
    service.offerStream.add(booked);
    await settle(tester);
    await d.acceptRequest();
    await settle(tester);
    expect(d.screen, DriverScreenId.trip);
    service.change(service.ride!.copyWith(status: RideStatus.cancelled, cancelledBy: 'rider'));
    await settle(tester);
    expect((d.screen, d.trip), (DriverScreenId.home, null));
    expect(find.text(S.riderCancelled), findsOneWidget);
    expect(service.free, isNotNull);
  });

  testWidgets('পাওনা সীমায় পৌঁছালে: চলতি রাইড শেষ হয়, তারপর অফলাইন; জমা দিলে আবার খোলে', (tester) async {
    final (d, service) = await live(tester);
    service.setDue(490);
    await d.toggleOnline();
    service.offerStream.add(booked);
    await settle(tester);
    await d.acceptRequest();
    service.setDue(505); // রাইডের মাঝে সীমা পার
    await settle(tester);
    expect((d.blocked, d.online, d.screen), (true, true, DriverScreenId.trip));
    await d.arriveAtPickup();
    await d.startRide('4729');
    expect(await d.endRide(), isNull);
    await settle(tester);
    expect(d.commissionDue, 517);
    expect(find.text(S.commissionAdded(12)), findsOneWidget);
    await d.finishWithRating(5);
    await settle(tester);
    expect((d.online, service.free, d.screen), (false, null, DriverScreenId.home));
    expect(find.text(S.blockedTitle), findsOneWidget);
    await d.toggleOnline();
    await settle(tester);
    expect(d.online, isFalse);
    expect(tester.takeException(), isNull);
    service.setDue(17);
    await settle(tester);
    expect(find.text(S.blockedTitle), findsNothing);
    await d.toggleOnline();
    await settle(tester);
    expect(d.online, isTrue);
    await d.toggleOnline();
    await settle(tester);
  });

  for (final bangla in [true, false]) {
    testWidgets('প্রোমোর রাইড আর ঘোষণা (${bangla ? 'বাংলা' : 'English'})', (tester) async {
      final (d, service) = await live(tester);
      S.bangla = bangla;
      addTearDown(() => S.bangla = true);
      service.news = const [Notice(title: 'ঈদ', body: 'শুভেচ্ছা', titleEn: 'Eid')];
      await d.toggleOnline();
      service.offerStream.add(booked.copyWith(discount: 30));
      await settle(tester);
      expect(find.text(taka(78)), findsOneWidget);
      expect(find.text(S.promoForDriver(30, 48)), findsOneWidget);
      await d.acceptRequest();
      await d.arriveAtPickup();
      await d.startRide('4729');
      await settle(tester);
      expect(find.text(taka(48)), findsOneWidget);
      await d.endRide();
      await settle(tester);
      expect(find.text(taka(48)), findsOneWidget);
      expect(d.commissionDue, -18); // কমিশন ১২, ছাড় ৩০
      await d.finishWithRating(5);
      await settle(tester);
      expect(find.text(S.commissionCredit), findsOneWidget);
      expect(find.text(taka(18)), findsOneWidget);
      d.go(DriverScreenId.notices);
      await settle(tester);
      expect(find.text(bangla ? 'ঈদ' : 'Eid'), findsOneWidget);
      expect(find.text('শুভেচ্ছা'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await d.toggleOnline();
      await settle(tester);
    });
  }

  testWidgets('রাইডের মাঝে অ্যাপ খুললে সেই রাইডেই ফেরে', (tester) async {
    final (d, service) = await live(tester, approved: false);
    const before = [LatLng(23.80, 89.10), LatLng(23.81, 89.11)];
    service.line = encodeLine(before);
    service.ride = booked.copyWith(status: RideStatus.riding);
    service.setRecord(const DriverRecord(status: DriverStatus.approved, plate: 'ক', model: 'খ'));
    await settle(tester);
    expect((d.screen, d.tripStep, d.online), (DriverScreenId.trip, TripStep.riding, true));
    expect(service.free, isNull);
    // আগে জমা পথ মুছে যায় না, নতুন অংশ পেছনে জোড়ে
    await tester.pump(const Duration(minutes: 1));
    final line = decodeLine(service.line);
    expect(line.take(2), before);
    expect(line.length, greaterThan(2));
  });

  testWidgets('লোকেশন বা অনুমোদন না থাকলে অনলাইন হয় না, কারণ দেখায়', (tester) async {
    final geo = DemoGeoService(problem: GeoProblem.denied);
    final (d, service) = await live(tester, geo: geo);
    await d.toggleOnline();
    await tester.pump();
    expect(d.online, isFalse);
    expect(find.text(S.locationDenied), findsOneWidget);
    geo.problem = null;
    service.onlineProblem = OnlineProblem.notAllowed;
    await d.toggleOnline();
    await tester.pump();
    expect(d.online, isFalse);
    expect(find.text(S.onlineNotAllowed), findsOneWidget);
    for (final p in [DriverScreenId.earnings, DriverScreenId.history, DriverScreenId.commission, DriverScreenId.profile]) {
      d.go(p);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
  });
}

const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
