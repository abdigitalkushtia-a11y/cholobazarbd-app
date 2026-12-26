import 'package:flutter_map/flutter_map.dart' show MapCamera, MarkerLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cholobazarbd_admin/admin_complaints.dart';
import 'package:cholobazarbd_admin/admin_dashboard.dart';
import 'package:cholobazarbd_admin/admin_drivers.dart';
import 'package:cholobazarbd_admin/admin_map.dart';
import 'package:cholobazarbd_admin/admin_ride_page.dart';
import 'package:cholobazarbd_admin/ride_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint, Timestamp;
import 'package:latlong2/latlong.dart';
import 'package:cholobazarbd_admin/admin_rides.dart';
import 'package:cholobazarbd_admin/firebase_setup.dart';
import 'package:cholobazarbd_admin/main.dart';

void main() {
  final now = DateTime.now();
  Data ride(String status, {String driver = 'রফিক', int fare = 65, Duration ago = Duration.zero}) => {
    'status': status,
    'riderName': 'সালমা',
    'riderPhone': '01712345678',
    'driverId': driver,
    'driverName': driver,
    'driverPhone': '01812345678',
    'driverPlate': 'কুষ্টিয়া-হ ১২-৩৪৫৬',
    'pickupName': 'মজমপুর গেট',
    'dropName': 'রেলস্টেশন',
    'pickup': const GeoPoint(23.905, 89.12),
    'drop': const GeoPoint(23.91, 89.137),
    'km': 3.2,
    'fare': fare,
    'createdAt': Timestamp.fromDate(now.subtract(ago)),
  };

  test('সংখ্যা, টাকা, যোগফল, আটকে থাকা, খোঁজা', () {
    expect([taka(65), taka(1860), taka(123456), taka(12345678)], ['৳৬৫', '৳১,৮৬০', '৳১,২৩,৪৫৬', '৳১,২৩,৪৫,৬৭৮']);
    final rides = [ride('done'), ride('done'), ride('done', driver: 'জামাল', fare: 40), ride('cancelled'), ride('riding')];
    final s = RideSums(rides);
    expect((s.total, s.done, s.cancelled, s.fare, s.best), (5, 3, 1, 170, ('রফিক', 2)));
    expect(donePerDay([...rides, ride('done', ago: const Duration(days: 40))], 7, now).map((d) => d.$2), [0, 0, 0, 0, 0, 0, 3]);
    expect(isStuck(ride('searching', ago: const Duration(minutes: 11)), now), isTrue);
    expect(isStuck(ride('riding', ago: const Duration(minutes: 60)), now), isFalse);
    expect(isStuck(ride('riding', ago: const Duration(hours: 4)), now), isTrue);
    expect(isStuck(ride('done', ago: const Duration(hours: 4)), now), isFalse);
    for (final q in ['সালমা', '০১৭১২', '01712-345', '১২-৩৪', 'রেল', '']) {
      expect(rideMatches(ride('done'), q), isTrue, reason: q);
    }
    expect(rideMatches(ride('done'), 'করিম'), isFalse);
  });

  test('জমা রাখা পথ পড়া (Google-এর নমুনা)', () {
    final p = decodeLine(r'_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(p, const [LatLng(38.5, -120.2), LatLng(40.7, -120.95), LatLng(43.252, -126.453)]);
    expect(decodeLine(''), isEmpty);
  });

  // মোবাইল আর কম্পিউটার দুই মাপেই
  for (final size in const [Size(360, 740), Size(1300, 900)]) {
    testWidgets('ধাপ ৬-এর স্ক্রিন, চওড়া ${size.width}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Future<void> show(Widget w) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: w)),
        ));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }

      String? opened;
      await show(DashboardView(
        DashboardData(today: RideSums([ride('done')]), online: 7, running: 3, stuck: 0, pending: 2),
        open: (s) => opened = s,
      ));
      expect(find.text('২টা'), findsOneWidget);
      expect(find.text('—'), findsOneWidget); // অভিযোগের সংখ্যা এখনো আসেনি
      await tester.tap(find.text('নতুন চালকের আবেদন'));
      expect(opened, 'চালক অনুমোদন');

      await show(LiveMapView(
        tiles: false,
        drivers: [
          DriverSpot(id: 'a', name: 'জামাল', at: kushtia, seen: now),
          DriverSpot(id: 'b', name: 'রফিক', at: kushtia, seen: now, ride: ride('riding')),
          DriverSpot(id: 'c', name: 'হাসান', at: kushtia, seen: now.subtract(const Duration(minutes: 5))),
        ],
        onRide: (id) => opened = id,
      ));
      for (final t in ['খালি', 'রাইডে', 'সাড়া নেই', 'রফিক + সালমা']) {
        expect(find.text(t), findsOneWidget);
      }
      double zoom() => MapCamera.of(tester.element(find.byType(MarkerLayer))).zoom;
      Future<void> press(String tip) async {
        await tester.ensureVisible(find.byTooltip(tip));
        await tester.tap(find.byTooltip(tip));
        await tester.pump();
      }

      await press('কাছে আনুন');
      expect(zoom(), cityZoom + 1);
      for (var i = 0; i < 6; i++) {
        await press('কাছে আনুন');
      }
      expect(zoom(), 19); // এর বেশি কাছে যায় না
      await press('দূরে নিন');
      expect(zoom(), 18);
      await press('পুরো শহর দেখুন');
      expect(zoom(), cityZoom);
      await tester.ensureVisible(find.byTooltip('রাইডটা খুলুন'));
      await tester.tap(find.byTooltip('রাইডটা খুলুন'));
      expect(opened, 'b');

      const path = [LatLng(23.905, 89.12), LatLng(23.905, 89.137), LatLng(23.91, 89.137)];
      await show(RideDetailView({...ride('done'), 'endedAt': Timestamp.fromDate(now)}, line: path, tiles: false));
      expect(find.text('২.৩ কিমি'), findsOneWidget);
      expect(find.text('রাইড শেষ'), findsOneWidget);
      expect(find.text('আটকে গেলে বন্ধ করুন'), findsNothing);
      await show(RideDetailView(ride('cancelled'), line: const [], tiles: false));
      expect(find.textContaining('পথ জমা নেই'), findsOneWidget);

      bool? solved;
      await show(ComplaintCard(
        {'kind': 'overcharge', 'by': 'rider', 'text': 'বেশি চেয়েছে', 'status': 'new'},
        ride: ride('done'),
        onRide: () {},
        onSolved: (v) => solved = v,
      ));
      expect(find.textContaining('জানিয়েছেন: যাত্রী সালমা'), findsOneWidget);
      await tester.tap(find.text('মিটে গেছে'));
      expect(solved, isTrue);

      await show(ReportView([ride('done'), ride('done')], days: 7));
      await show(ReportView([ride('done'), ride('done')], days: 30));
      expect(find.text('সেরা চালক: রফিক · ২টা রাইড'), findsOneWidget);
      await show(RideRow(ride('searching', ago: const Duration(minutes: 20)), onTap: () {}));
      expect(find.text('আটকে আছে'), findsOneWidget);
    });
  }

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
