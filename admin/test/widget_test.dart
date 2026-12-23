import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cholobazarbd_admin/admin_drivers.dart';
import 'package:cholobazarbd_admin/admin_rides.dart';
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

  test('ভাড়ার উদাহরণ আর রেট যাচাই', () {
    expect(sampleFare(22, 10, 1, 3.2, 11), 65);
    expect(parseRate('1.5'), 1.5);
    expect(parseRate('-1'), isNull);
    expect(parseRate('abc'), isNull);
  });

  testWidgets('চালকের বাকি ছবি আর মেলানোর তালিকা', (tester) async {
    expect(missingDocs({'docs': docNames.keys.toList()}), isEmpty);
    expect(missingDocs({'docs': ['photo', 'nidFront', 'nidBack', 'license']}), ['বাইক ও নম্বর প্লেট', 'রেজিস্ট্রেশনের কাগজ']);
    expect(missingDocs({}).length, 6);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DriverChecklist({'bikePlate': 'কুষ্টিয়া-হ ১২-৩৪৫৬'}))));
    expect(find.textContaining('কুষ্টিয়া-হ ১২-৩৪৫৬'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
