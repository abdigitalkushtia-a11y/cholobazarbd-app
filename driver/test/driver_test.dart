import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_driver/driver_state.dart';
import 'package:cholobazarbd_driver/main.dart';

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

  testWidgets('নতুন চালক লগইনের পর অপেক্ষায় থাকে, অনুমোদন পেলে হোমে যায়', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'bn'});
    final auth = DemoAuthService(driverApproved: false);
    final d = DriverState(await SharedPreferences.getInstance(), auth: auth);
    await tester.pumpWidget(DriverApp(d));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.login);

    await tester.enterText(find.byKey(const Key('phoneField')), '01812345678');
    await tester.tap(find.text(S.next));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('codeField')), DemoAuthService.demoCode);
    await tester.tap(find.text(S.verify));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('nameField')), 'করিম');
    await tester.tap(find.text(S.startUsing));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.waiting);
    expect(find.text(S.waitingTitle), findsOneWidget);

    // অ্যাডমিন অনুমোদন দিলেন: অ্যাপ নিজে থেকেই হোমে
    auth.approveDriver();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.screen, DriverScreenId.home);
    expect(find.text('করিম'), findsOneWidget);
  });
}
