import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  test('ফোন নম্বর ঠিক করে নেয়', () {
    expect(normalizePhone('+880 1712-345678'), '01712345678');
    expect(normalizePhone('1712345678'), '01712345678');
    expect(normalizePhone('01212345678'), isNull);
    expect(normalizeCode('১২৩৪৫৬'), '123456');
  });
}
