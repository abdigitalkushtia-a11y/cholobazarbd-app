import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cholobazarbd/app_state.dart';
import 'package:cholobazarbd/main.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

Future<AppState> _start(WidgetTester tester, Map<String, Object> saved) async {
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
}
