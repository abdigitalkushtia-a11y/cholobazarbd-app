import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_driver/driver_service.dart';
import 'package:cholobazarbd_driver/driver_state.dart';
import 'package:cholobazarbd_driver/main.dart';
import 'package:cholobazarbd_driver/photo_picker.dart';

/// ক্যামেরা ছাড়া: ছবিগুলো আগে তোলা আছে ধরে নেয়
class _FakePicker extends PhotoPicker {
  _FakePicker(super.prefs, super.uid);
  Map<String, Uint8List> photos = {for (final k in docKinds) k: base64Decode(_png)};

  @override
  Future<Map<String, Uint8List>> restore(List<String> kinds) async => photos;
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
    await tester.pump(const Duration(seconds: requestSeconds + 1));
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
    d.startRide();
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
