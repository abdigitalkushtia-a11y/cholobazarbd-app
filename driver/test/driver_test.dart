import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd_driver/driver_state.dart';
import 'package:cholobazarbd_driver/main.dart';

Future<DriverState> _start(WidgetTester tester, Map<String, Object> saved) async {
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
    await tester.enterText(find.byType(TextField), '1111');
    await tester.tap(find.text(S.startWithPin));
    await tester.pump();
    expect(d.tripStep, 0);
    await tester.enterText(find.byType(TextField), '4827');
    await tester.tap(find.text(S.startWithPin));
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.tripStep, 1);
  });
}

