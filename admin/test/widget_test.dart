import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cholobazarbd_admin/firebase_setup.dart';
import 'package:cholobazarbd_admin/main.dart';

void main() {
  testWidgets('অ্যাডমিন প্যানেল খোলে আর ড্যাশবোর্ড দেখায়', (tester) async {
    await tester.pumpWidget(const AdminApp());
    expect(find.text('ড্যাশবোর্ড'), findsWidgets);
  });

  testWidgets('সেটিং না থাকলে Firebase-এর অবস্থা সেটাই বলে', (tester) async {
    await tester.pumpWidget(const AdminApp());
    await tester.pump();
    expect(find.textContaining('Firebase সেটিং নেই'), findsOneWidget);
  });

  testWidgets('সংযোগ হলে "Firebase সংযুক্ত ✓" দেখায়', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: FirebaseBadge(Future.value(FirebaseStatus.connected)))));
    await tester.pump();
    expect(find.text('Firebase সংযুক্ত ✓'), findsOneWidget);
  });

  test('সেটিং ছাড়া বানালে সংযোগের চেষ্টা করে না', () async {
    expect(await connectFirebase(), FirebaseStatus.notConfigured);
  });
}
