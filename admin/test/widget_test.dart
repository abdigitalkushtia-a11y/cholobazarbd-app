import 'dart:convert';

import 'package:flutter_map/flutter_map.dart' show MapCamera, MarkerLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cholobazarbd_admin/colors.dart';
import 'package:cholobazarbd_admin/admin_errand.dart';
import 'package:cholobazarbd_admin/admin_medicine.dart';
import 'package:cholobazarbd_admin/words.dart';
import 'package:cholobazarbd_admin/admin_settings.dart';
import 'package:cholobazarbd_admin/admin_vehicles.dart';
import 'package:cholobazarbd_admin/admin_shop_money.dart';
import 'package:cholobazarbd_admin/admin_complaints.dart';
import 'package:cholobazarbd_admin/admin_dashboard.dart';
import 'package:cholobazarbd_admin/admin_drivers.dart';
import 'package:cholobazarbd_admin/admin_map.dart';
import 'package:cholobazarbd_admin/admin_money.dart';
import 'package:cholobazarbd_admin/admin_parcel.dart';
import 'package:cholobazarbd_admin/admin_promo.dart';
import 'package:cholobazarbd_admin/admin_ride_page.dart';
import 'package:cholobazarbd_admin/admin_shops.dart';
import 'package:cholobazarbd_admin/ride_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint, Timestamp;
import 'package:latlong2/latlong.dart';
import 'package:cholobazarbd_admin/admin_rides.dart';
import 'package:cholobazarbd_admin/firebase_setup.dart';
import 'package:cholobazarbd_admin/main.dart';
import 'package:cholobazarbd_admin/map_base.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('জায়গা খোঁজা: আগে Barikoi, কাছেরটা আগে, না পেলে OpenStreetMap', () async {
    http.Response json(String s) => http.Response.bytes(utf8.encode(s), 200);
    final asked = <String>[];
    var barikoiDown = false;
    final client = MockClient((r) async {
      asked.add(r.url.host);
      if (r.url.host == 'barikoi.xyz') {
        if (barikoiDown) return http.Response('limit', 429);
        return json('{"places":['
            '{"latitude":"23.75","longitude":"90.39","address":"Mojompur, Dhaka"},'
            '{"latitude":"23.905","longitude":"89.12","address":"Mojompur","address_bn":"মজমপুর গেট, কুষ্টিয়া"},'
            '{"latitude":"x","longitude":"89.12","address":"bad"}]}');
      }
      return json('{"features":[{"geometry":{"coordinates":[89.12,23.9]},"properties":{"countrycode":"BD","name":"Mojompur","city":"Kushtia"}}]}');
    });
    final list = await findPlaces('মজমপুর', key: 'k', client: client);
    expect(list.map((p) => p.title), ['মজমপুর গেট', 'Mojompur']);
    expect(list.first.area, 'কুষ্টিয়া');
    expect(asked, ['barikoi.xyz']);

    barikoiDown = true;
    expect((await findPlaces('মজমপুর', key: 'k', client: client)).single.area, 'Kushtia');
    asked.clear();
    await findPlaces('মজমপুর', key: '', client: client);
    expect(asked, ['photon.komoot.io']); // key না থাকলে Barikoi-কে ডাকে না
  });

  testWidgets('খোঁজার ঘর: শুধু চাপলে খোঁজে, বাছলে জানায়', (tester) async {
    var calls = 0;
    FoundPlace? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PlaceSearch(
          onPick: (p) => picked = p,
          find: (t) async {
            calls++;
            return t == 'নেই' ? [] : const [FoundPlace(LatLng(23.905, 89.12), 'মজমপুর গেট', 'কুষ্টিয়া')];
          },
        ),
      ),
    ));
    await tester.enterText(find.byType(TextField), 'মজমপুর');
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 0);
    await tester.tap(find.text('খুঁজুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('মজমপুর গেট'));
    await tester.pump();
    expect((calls, picked?.title), (1, 'মজমপুর গেট'));
    expect(find.text('মজমপুর গেট'), findsNothing);
    await tester.enterText(find.byType(TextField), 'নেই');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('এই নামে কিছু পাওয়া যায়নি'), findsOneWidget);
  });

  Future<void> show(WidgetTester tester, Widget w, {double width = 390}) async {
    tester.view.physicalSize = Size(width, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w))));
    await tester.pumpAndSettle();
  }

  testWidgets('টাকার হিসাব: যোগফল, আটকে থাকা চালক, জমা নেওয়া, ভুল জমা, হার বদল', (tester) async {
    (String, int)? took;
    (int, int)? rules;
    String? undone;
    await show(
      tester,
      MoneyView(
        commission: 1234,
        percent: 15,
        limit: 500,
        dues: const [
          DriverDue('a', 'রফিক', '01812345678', 120),
          DriverDue('b', 'জামাল', '01812345679', 520),
          DriverDue('c', 'কামাল', '01812345670', -18),
          DriverDue('d', 'শূন্য', '01812345671', 0),
        ],
        payments: [
          Payment('p1', 'a', 'রফিক', 300, DateTime(2026, 12, 20, 10, 5)),
          Payment('p2', 'a', 'রফিক', 999, DateTime(2026, 12, 19), undone: true),
        ],
        saveRules: (p, l) async => rules = (p, l),
        take: (d, n) async => took = (d.uid, n),
        undo: (p) async => undone = p.id,
      ),
    );
    expect(find.text('৳১,২৩৪'), findsOneWidget);
    expect(find.text('৳৩০০'), findsOneWidget);
    expect(find.text('৳৬৪০'), findsOneWidget); // ঋণাত্মক পাওনা বাদ
    expect(find.text('আটকে আছে'), findsOneWidget);
    expect(find.text('চালক পাবেন ৳১৮'), findsOneWidget);
    expect(find.text('শূন্য'), findsNothing);
    await tester.tap(find.text('টাকা জমা নিন').first); // বেশি পাওনা আগে
    await tester.pumpAndSettle();
    final box = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(box, '600');
    await tester.tap(find.text('জমা নিলাম'));
    await tester.pumpAndSettle();
    expect((took, find.byType(AlertDialog).evaluate().length), (null, 1));
    await tester.enterText(box, '৫০০');
    await tester.tap(find.text('জমা নিলাম'));
    await tester.pumpAndSettle();
    expect(took, ('b', 500));
    await tester.tap(find.text('ভুল হয়েছে'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('হ্যাঁ, বাতিল'));
    await tester.pumpAndSettle();
    expect(undone, 'p1');
    await tester.enterText(find.byType(TextField).first, '90');
    await tester.tap(find.text('রাখুন'));
    await tester.pumpAndSettle();
    expect(rules, isNull);
    await tester.enterText(find.byType(TextField).first, '10');
    await tester.tap(find.text('রাখুন'));
    await tester.pumpAndSettle();
    expect(rules, (10, 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ঘোষণা আর প্রোমোর ফর্ম: খালি আটকায়, ঠিক হলে পাঠায়', (tester) async {
    expect((cleanCode(' cholo ৫০'), cleanCode('ab'), cleanCode('ছাড়৫০')), ('CHOLO50', null, null));
    Data? sent;
    await show(tester, NoticeForm(send: (d) async => sent = d));
    await tester.tap(find.text('পাঠান'));
    await tester.pumpAndSettle();
    expect(sent, isNull);
    await tester.tap(find.text('চালক'));
    await tester.enterText(find.byType(TextField).at(0), 'ঈদ');
    await tester.enterText(find.byType(TextField).at(1), 'শুভেচ্ছা');
    await tester.tap(find.text('পাঠান'));
    await tester.pumpAndSettle();
    expect(sent, {'to': 'drivers', 'title': 'ঈদ', 'body': 'শুভেচ্ছা'});

    (String, int, int)? made;
    var taken = true;
    await show(tester, PromoForm(create: (c, p, m, d) async {
      if (taken) throw CodeTaken();
      made = (c, p, m);
    }));
    await tester.enterText(find.byType(TextField).at(0), 'cholo50');
    await tester.enterText(find.byType(TextField).at(1), '50');
    await tester.enterText(find.byType(TextField).at(2), '30');
    await tester.tap(find.text('চালু করুন'));
    await tester.pumpAndSettle();
    expect(find.text('শেষ তারিখ বাছুন'), findsOneWidget);
    await tester.tap(find.text('শেষ তারিখ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঠিক আছে'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('চালু করুন'));
    await tester.pumpAndSettle();
    expect(find.textContaining('আগে থেকেই আছে'), findsOneWidget);
    taken = false;
    await tester.tap(find.text('চালু করুন'));
    await tester.pumpAndSettle();
    expect(made, ('CHOLO50', 50, 30));
    expect(tester.takeException(), isNull);
  });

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
        DashboardData(today: RideSums([ride('done')]), online: 7, running: 3, stuck: 0, pending: 2, shops: 3),
        open: (s) => opened = s,
      ));
      expect(find.text('২টা'), findsOneWidget);
      expect(find.text('—'), findsOneWidget); // অভিযোগের সংখ্যা এখনো আসেনি
      await tester.tap(find.text('নতুন চালকের আবেদন'));
      expect(opened, 'চালক অনুমোদন');
      await tester.tap(find.text('নতুন দোকানের আবেদন'));
      expect(opened, 'দোকান');
      expect(sections.map((s) => s.$1), containsAll(['দোকান', 'চালক অনুমোদন', 'অভিযোগ', 'অর্ডারের ইতিহাস']));

      final shop = {
        'name': 'রহিম ফার্মেসি',
        'kind': 'pharmacy',
        'ownerName': 'রহিম উদ্দিন',
        'phone': '01712345678',
        'at': const GeoPoint(23.905, 89.12),
        'place': 'মজমপুর গেট, কুষ্টিয়া',
        'opens': 600,
        'closes': 1320,
        'status': 'pending',
      };
      expect(shopDocNames(shop).keys, ['shop', 'trade', 'drug']);
      expect(shopDocNames({'kind': 'food'}).keys, ['shop', 'trade']);
      await show(ShopRow(shop, onTap: () => opened = 'row'));
      await tester.tap(find.text('রহিম ফার্মেসি'));
      expect(opened, 'row');
      await show(ShopFacts(shop, tiles: false));
      expect(find.text('সময়: ১০:০০ AM – ১০:০০ PM'), findsOneWidget);
      var approved = false;
      String? why;
      Widget actions(String status) => ShopActions({...shop, 'status': status},
          key: ValueKey(status), onApprove: () async => approved = true, onReturn: (r) async => why = r);
      await show(actions('pending'));
      await tester.tap(find.text('অনুমোদন দিন'));
      await tester.pump();
      expect(approved, isTrue);
      await show(actions('approved'));
      expect(find.text('অনুমোদন দিন'), findsNothing);
      await tester.tap(find.text('অনুমোদন তুলে নিন (কারণ লিখে)'));
      await tester.pumpAndSettle();
      expect(find.text('দোকানদার এই লেখাটা দেখবেন'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'লাইসেন্সের মেয়াদ শেষ');
      await tester.tap(find.text('ফেরত দিন'));
      await tester.pumpAndSettle();
      expect(why, 'লাইসেন্সের মেয়াদ শেষ');

      await show(LiveMapView(
        tiles: false,
        drivers: [
          DriverSpot(id: 'a', name: 'জামাল', at: kushtia, seen: now),
          DriverSpot(id: 'b', name: 'রফিক', at: kushtia, seen: now, vehicle: 'auto', ride: ride('riding')),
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

      final parcel = {
        ...ride('done'),
        'fare': 85,
        'discount': 10,
        'promo': 'TEN',
        'commission': 13,
        'parcel': {'what': 'কাপড়', 'kg': 5, 'toName': 'রহিম', 'toPhone': '01912345678'},
      };
      expect(rideMatches(parcel, '01912345678') && rideMatches(parcel, 'রহিম') && !rideMatches(parcel, 'করিম'), isTrue);
      expect(orderSums([parcel, ride('cancelled'), parcel]), (done: 2, money: 150, commission: 26));
      await show(RideRow(parcel, onTap: () {}));
      expect(find.text('পার্সেল: কাপড়, ৫ কেজি পর্যন্ত'), findsOneWidget);
      expect(find.text('৳৭৫'), findsOneWidget);
      await show(RideDetailView(parcel, line: path, tiles: false));
      expect(find.textContaining('রহিম'), findsOneWidget);
      expect(find.text('৳১৩'), findsOneWidget);
      await show(OrderSumsBar(orderSums([parcel])));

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

  testWidgets('পার্সেলের সেটিং: ভুল সংখ্যা আটকায়, বন্ধ করা যায়', (tester) async {
    Map<String, dynamic>? sent;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ParcelRulesForm(null, onSave: (d) async => sent = d)),
    ));
    await tester.enterText(find.byType(TextField).first, 'abc');
    await tester.tap(find.text('রাখুন'));
    await tester.pump();
    expect(sent, isNull);
    await tester.enterText(find.byType(TextField).first, '৩০');
    await tester.tap(find.byType(Switch));
    await tester.tap(find.text('রাখুন'));
    await tester.pump();
    expect(sent, {'on': false, 'extra5': 30, 'extra10': 50});
    expect(find.textContaining('এখন বন্ধ'), findsOneWidget);
  });

  for (final en in [false, true]) {
    testWidgets('ওষুধ: সেটিং শুরুতে বন্ধ, তালিকা, বিবরণ (${en ? 'English, ডার্ক, মোবাইল' : 'বাংলা'})', (tester) async {
      english.value = en;
      Look.dark = en;
      addTearDown(() {
        english.value = false;
        Look.dark = false;
      });
      tester.view.physicalSize = Size(en ? 360 : 1280, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final r = <String, dynamic>{
        'status': 'priced', 'riderName': 'Salma', 'riderPhone': '01712345678', 'pickupName': 'Seba Pharmacy', 'dropName': 'Thanapara',
        'km': 3.2, 'fare': 45, 'shopId': 's', 'med': true, 'pricedAt': Timestamp.now(),
        'order': {'name': 'Seba Pharmacy', 'phone': '01812345678', 'goods': 152, 'items': <dynamic>[]},
      };
      expect((serviceOf(r), isActive(r), goodsOf(r), paidOf(r)), ('medicine', true, 152, 197));
      final old = Timestamp.fromDate(DateTime.now().subtract(const Duration(hours: 5)));
      expect(isStuck({...r, 'createdAt': old}, DateTime.now()), isTrue);
      Map<String, dynamic>? sent;
      var photos = 0;
      await tester.pumpWidget(MaterialApp(
        theme: adminTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              ShopRulesForm(null, med: true, onSave: (d) async => sent = d),
              RideRow(r, onTap: () {}),
              RideDetailView(r, line: const [], tiles: false, medicine: MedicineFacts(
                list: () async => {'rx': true, 'items': [{'name': 'Napa 500', 'qty': '10 pcs', 'price': 12}, {'name': 'Antacid', 'qty': '', 'price': 0}]},
                photo: () async {
                  photos++;
                  return null;
                },
              )),
            ]),
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(en ? 'Medicine order' : 'ওষুধের অর্ডার'), findsOneWidget);
      expect(find.textContaining('Napa 500, 10 pcs = '), findsOneWidget);
      expect(find.text(en ? 'Antacid (not available)' : 'Antacid (নেই)'), findsOneWidget);
      if (en) {
        for (final w in tester.widgetList<Text>(find.byType(Text))) {
          expect(RegExp('[ঀ-৲৴-৿]').hasMatch(w.data ?? ''), isFalse, reason: w.data);
        }
      }
      await tester.tap(find.text(en ? 'See the prescription' : 'প্রেসক্রিপশন দেখুন'));
      await tester.pumpAndSettle();
      expect(photos, 1);
      await tester.tap(find.text(en ? 'Save' : 'রাখুন'));
      await tester.pump();
      expect(sent, {'on': false, 'limit': 1000, 'percent': 0});
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final en in [false, true]) {
    testWidgets('অটো আর কার: রেট, চালু-বন্ধ, চালকের তথ্য (${en ? 'English' : 'বাংলা'})', (tester) async {
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      english.value = en;
      addTearDown(() => english.value = false);
      Map<String, dynamic>? sent;
      Future<void> show(Widget w) => tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w))));
      // শুরুতে বন্ধ
      await show(VehicleRateForm('auto', null, onSave: (d) async => sent = d));
      expect(find.text(en ? 'Off' : 'বন্ধ'), findsOneWidget);
      expect(find.textContaining(en ? '৳123' : '৳১২৩'), findsOneWidget); // ৩০ + ৭০ + ২২.৫ → ২৩
      await tester.enterText(find.byType(TextField).first, 'x');
      await tester.tap(find.text(en ? 'Save' : 'রাখুন'));
      await tester.pump();
      expect(sent, isNull);
      await tester.enterText(find.byType(TextField).first, '৩৫');
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text(en ? 'Save' : 'রাখুন'));
      await tester.pump();
      expect(sent, {'on': true, 'base': 35, 'perKm': 14, 'perMin': 1.5});
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await show(VehicleRateForm('car', const {'on': true, 'base': 90, 'perKm': 30, 'perMin': 3}, onSave: (_) async {}));
      expect(find.text(en ? 'On' : 'চালু'), findsOneWidget);
      expect(find.text('90'), findsOneWidget);
      expect(tester.takeException(), isNull);

      const d = {'name': 'কামাল', 'vehicle': 'auto', 'bikePlate': 'পৌর ১২৩৪', 'bikeModel': 'সবুজ', 'status': 'pending', 'docs': ['photo']};
      await show(const Column(children: [DriverFacts(d), DriverChecklist(d)]));
      expect(find.textContaining(en ? 'Drives: Auto' : 'কী চালান: অটো'), findsOneWidget);
      expect(find.textContaining(en ? 'municipality' : 'পৌরসভার'), findsOneWidget);
      expect(missingDocs(d), contains(en ? 'Registration or municipality paper' : 'রেজিস্ট্রেশন বা পৌরসভার কাগজ'));
      await show(RideRow({...ride('done'), 'vehicle': 'car'}, onTap: () {}));
      expect(find.text(en ? 'Car' : 'কার'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (en, dark) in [(false, false), (true, true)]) {
    testWidgets('অ্যাপের সেটিং: নিয়ম আর সেবার সুইচ (${en ? 'English' : 'বাংলা'})', (tester) async {
      tester.view.physicalSize = const Size(360, 1700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      english.value = en;
      Look.dark = dark;
      addTearDown(() {
        english.value = false;
        Look.dark = false;
      });
      Map<String, dynamic>? rules;
      final sent = <(String, Map<String, dynamic>)>[];
      var fail = false;
      await tester.pumpWidget(MaterialApp(home: Scaffold(backgroundColor: kGround, body: SingleChildScrollView(child: Column(children: [
        AppRulesForm(const {'seconds': 20, 'bike': true}, onSave: (d) async => rules = d),
        ServiceSwitches(const {'app': {'seconds': 20}, 'shop': {'on': false, 'limit': 700, 'percent': 5}}, onSave: (id, d) async {
          if (fail) throw 'x';
          sent.add((id, d));
        }),
      ])))));
      expect(find.text(en ? '20' : '২০'), findsOneWidget); // আগে বসানোটা, বাকিগুলো শুরুর মান
      await tester.enterText(find.byKey(const Key('seconds')), '৫');
      await tester.tap(find.text(en ? 'Save' : 'রাখুন'));
      await tester.pump();
      expect(rules, isNull);
      await tester.enterText(find.byKey(const Key('seconds')), '৩০');
      await tester.tap(find.text(en ? 'Save' : 'রাখুন'));
      await tester.pumpAndSettle();
      expect(rules, {'radius': 5, 'seconds': 30, 'noShow': 5, 'maxKm': 50, 'patience': 45});
      bool on(String id) => tester.widget<SwitchListTile>(find.byKey(Key('on-$id'))).value;
      expect([for (final s in services) on(s.id)], [true, false, false, true, false, true, false]);
      for (final id in ['bike', 'auto', 'shop']) {
        await tester.tap(find.byKey(Key('on-$id')));
        await tester.pumpAndSettle();
      }
      expect([for (final (id, _) in sent) id], ['app', 'auto', 'shop']);
      expect(sent[0].$2, {'bike': false});
      expect(sent[1].$2, {'base': 30, 'perKm': 14, 'perMin': 1.5, 'on': true}); // প্রথমবার রেটও বসে
      expect(sent[2].$2, {'on': true});
      fail = true;
      await tester.tap(find.byKey(const Key('on-car')));
      await tester.pumpAndSettle();
      expect(on('car'), isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('দোকানের সেটিং আর হিসাব', (tester) async {
    Map<String, dynamic>? sent;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ShopRulesForm(null, onSave: (d) async => sent = d))));
    await tester.enterText(find.byType(TextField).last, '৬০');
    await tester.tap(find.text('রাখুন'));
    await tester.pump();
    expect(sent, isNull);
    await tester.enterText(find.byType(TextField).last, '৫');
    await tester.tap(find.text('রাখুন'));
    await tester.pump();
    expect(sent, {'on': true, 'limit': 1000, 'percent': 5});

    Map<String, dynamic> order(String status) => {
      ...ride(status, fare: 45),
      'shopId': 's',
      'shopCut': 20,
      'order': {'name': 'রহিম স্টোর', 'phone': '01812345678', 'goods': 400, 'items': [
        {'id': 'a', 'name': 'চাল', 'price': 200, 'n': 2},
      ]},
    };
    expect((paidOf(order('done')), serviceOf(order('done')), serviceOf(ride('done'))), (445, 'shop', 'ride'));
    expect(rideMatches(order('done'), 'চাল'), isTrue);
    expect(isActive(order('placed')), isTrue);
    final sums = shopSums([order('done'), order('done'), order('cancelled')]);
    expect(sums, (done: 2, goods: 800, cut: 40));
    int? took;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            RideRow(order('riding'), onTap: () {}),
            ShopMoneyView(
              name: 'রহিম স্টোর',
              sums: sums,
              payments: [
                Payment('p', 's', 'রহিম স্টোর', 15, DateTime(2026, 12, 20)),
                Payment('q', 's', 'রহিম স্টোর', 5, DateTime(2026, 12, 19), undone: true),
              ],
              take: (n) async => took = n,
              undo: (_) async {},
            ),
          ]),
        ),
      ),
    ));
    expect(find.text('৳৪৪৫'), findsOneWidget);
    expect(find.text('জিনিস যাচ্ছে'), findsOneWidget);
    expect(find.text('৳৮০০'), findsOneWidget);
    expect(find.text('৳২৫'), findsOneWidget); // ৪০ − ১৫
    await tester.tap(find.text('টাকা জমা নিন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('জমা নিলাম'));
    await tester.pumpAndSettle();
    expect(took, 25);
    expect(tester.takeException(), isNull);
  });

  testWidgets('স্ক্রিনের রং: ডার্ক বাছলে পুরো প্যানেল বদলায় আর মনে থাকে', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() {
      look.value = LookMode.light;
      applyLook();
    });
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('ডার্ক'));
    await tester.tap(find.text('ডার্ক'));
    await tester.pumpAndSettle();
    expect(Look.dark, isTrue);
    expect(Theme.of(tester.element(find.text('ডার্ক'))).brightness, Brightness.dark);
    expect((await SharedPreferences.getInstance()).getString('look'), 'dark');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ভাষা: English বাছলে পুরো প্যানেল বদলায়, মনে থাকে, আবার বাংলা', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => english.value = false);
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AdminApp());
    await tester.pumpAndSettle();
    expect(bn(24), '২৪');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('ড্যাশবোর্ড'), findsNothing);
    expect((bn(24), taka(123456)), ('24', '৳1,23,456'));
    // মেনুর প্রতিটা অংশের শিরোনাম ইংরেজিতে
    for (final (name, _) in sections) {
      expect(RegExp('[ঀ-৿]').hasMatch(name), isFalse, reason: name);
    }
    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();
    expect(find.text('Accounts'), findsNWidgets(2));
    english.value = false;
    await loadLanguage();
    expect(english.value, isTrue);
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('টাকার হিসাব'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  for (final en in [false, true]) {
    testWidgets('বাজারের লিস্ট: সেটিং, তালিকা, বিবরণ, ছবি (${en ? 'English, ডার্ক, মোবাইল' : 'বাংলা'})', (tester) async {
      english.value = en;
      Look.dark = en;
      addTearDown(() {
        english.value = false;
        Look.dark = false;
      });
      tester.view.physicalSize = Size(en ? 360 : 1280, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final r = <String, dynamic>{
        'status': 'arrived', 'riderName': 'Salma', 'riderPhone': '01712345678', 'driverName': 'Jamal', 'driverPhone': '01812345678',
        'driverPlate': 'KHA 12', 'pickupName': 'Boro Bazar', 'dropName': 'Thanapara', 'km': 3.2, 'fare': 95, 'commission': 14,
        'errand': {'limit': 700, 'fee': 30, 'items': [{'name': 'Potato', 'qty': '2 kg'}, {'name': 'Fish', 'qty': ''}]},
      };
      expect((serviceOf(r), goodsOf(r), paidOf(r), rideMatches(r, 'fish')), ('errand', 0, 95, true));
      final done = {...r, 'status': 'done', 'bill': [60, 0], 'goods': 60, 'startedAt': Timestamp.now(), 'endedAt': Timestamp.now()};
      expect((goodsOf(done), paidOf(done)), (60, 155));
      final saved = <Map<String, dynamic>>[];
      var asked = 0;
      await tester.pumpWidget(MaterialApp(
        theme: adminTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              ErrandRulesForm(null, onSave: (d) async => saved.add(d)),
              RideRow(r, onTap: () {}),
              RideRow({...r, 'status': 'cancelled', 'cancelledBy': 'noShow'}, onTap: () {}),
              RideDetailView(done, line: const [], tiles: false, billPhoto: () async {
                asked++;
                return null;
              }),
            ]),
          ),
        ),
      ));
      await tester.pump();
      if (en) {
        for (final w in tester.widgetList<Text>(find.byType(Text))) {
          expect(RegExp('[ঀ-৲৴-৿]').hasMatch(w.data ?? ''), isFalse, reason: w.data);
        }
      }
      expect(find.text(t('চালক বাজার করছেন', 'Driver is shopping')), findsOneWidget);
      expect(find.text(t('বাতিল: জিনিস পাওয়া যায়নি', 'Cancelled: goods not found')), findsOneWidget);
      expect(find.text(en ? 'Potato, 2 kg = ৳60\nFish (not found)' : 'Potato, 2 kg = ৳৬০\nFish (পাওয়া যায়নি)'), findsOneWidget);
      expect(find.text(taka(65)), findsOneWidget);
      await tester.tap(find.text(t('জিনিসের ছবি দেখুন', 'See the photo of the goods')));
      await tester.pump();
      await tester.pump();
      expect(asked, 1);
      expect(find.text(t('ছবি আনা যায়নি', 'Could not load the photo')), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'x');
      await tester.tap(find.text(t('রাখুন', 'Save')));
      await tester.pump();
      expect(saved, isEmpty);
      await tester.enterText(find.byType(TextField).first, '১৫০০');
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text(t('রাখুন', 'Save')));
      await tester.pump();
      expect(saved.single, {'on': false, 'limit': 1500, 'fee': 30});
      expect(tester.takeException(), isNull);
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
