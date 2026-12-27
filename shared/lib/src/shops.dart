import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:latlong2/latlong.dart';

import 'auth.dart';
import 'geo.dart';
import 'strings.dart';

// দোকানদার অ্যাকাউন্ট: আবেদন, অ্যাডমিনের অনুমোদন, তারপর পণ্য ও দাম।
//
// দোকান:  Firestore  shops/{uid}                  (অনুমোদনের পর লগইন করা সবাই দেখে)
// কাগজ:   Firestore  shopDocs/{uid}/files/{ধরন}   (শুধু অ্যাডমিন দেখে)
// পণ্য:   Firestore  shops/{uid}/items/{id}       (অনুমোদনের পর দোকানদার লেখে, সবাই দেখে)

/// firestore.rules আর অ্যাডমিন প্যানেলেও একই নাম
const shopKinds = ['food', 'grocery', 'pharmacy'];

String shopKindName(String kind) => switch (kind) {
  'food' => S.shopFood,
  'pharmacy' => S.shopPharmacy,
  _ => S.shopGrocery,
};

/// কোন দোকানের কী ছবি লাগে
List<String> shopDocKinds(String kind) => ['shop', 'trade', if (kind == 'pharmacy') 'drug'];

String shopDocName(String doc) => switch (doc) {
  'shop' => S.docShop,
  'trade' => S.docTrade,
  _ => S.docDrug,
};

enum ShopStatus { pending, returned, approved }

class Shop {
  const Shop({
    this.id = '',
    this.phone = '',
    required this.name,
    required this.kind,
    required this.place,
    required this.opens,
    required this.closes,
    this.status = ShopStatus.pending,
    this.open = false,
    this.reason = '',
    this.docs = const {},
  });

  factory Shop.from(Map<String, dynamic> d, [String id = '']) {
    final at = d['at'] as GeoPoint;
    return Shop(
      id: id,
      phone: '${d['phone'] ?? ''}',
      name: '${d['name']}',
      kind: '${d['kind']}',
      place: Place(LatLng(at.latitude, at.longitude), '${d['place']}'),
      opens: (d['opens'] as num).toInt(),
      closes: (d['closes'] as num).toInt(),
      status: switch (d['status']) {
        'approved' => ShopStatus.approved,
        'returned' => ShopStatus.returned,
        _ => ShopStatus.pending,
      },
      open: d['open'] == true,
      reason: '${d['returnReason'] ?? ''}',
      docs: {for (final k in (d['docs'] as List? ?? const [])) '$k'},
    );
  }

  /// দোকানদারের অ্যাকাউন্ট
  final String id;
  final String phone, name, kind;
  final Place place;

  /// রাত ১২টা থেকে কত মিনিট পর
  final int opens, closes;
  final ShopStatus status;

  /// দোকানদার এখন অর্ডার নিচ্ছেন কি না
  final bool open;

  /// ফেরত দেওয়ার কারণ
  final String reason;

  /// সার্ভারে যেসব ছবি জমা আছে
  final Set<String> docs;

  /// এই সময়টা দোকানের খোলার সময়ের ভেতরে কি না। রাত পেরিয়ে খোলা থাকলেও (যেমন সন্ধ্যা ৬টা–রাত ২টা) ঠিক হিসাব।
  bool inHours(DateTime t) {
    final m = t.hour * 60 + t.minute;
    return opens < closes ? m >= opens && m < closes : m >= opens || m < closes;
  }

  /// ক্রেতা এখন অর্ডার করতে পারেন
  bool openAt(DateTime t) => open && inHours(t);
}

class ShopItem {
  const ShopItem({this.id = '', required this.name, required this.price, this.on = true});

  /// খালি = নতুন
  final String id;
  final String name;
  final int price;

  /// false = আজ শেষ
  final bool on;
}

const maxItemPrice = 100000;

abstract class ShopStore {
  factory ShopStore.auto() => Firebase.apps.isNotEmpty ? FirebaseShopStore() : DemoShopStore();

  /// null = এখনো আবেদন করেননি
  Stream<Shop?> watch(String uid);
  Future<void> sendDoc(String uid, String kind, Uint8List bytes);

  /// সব ছবি যাওয়ার পর আবেদন জমা
  Future<void> apply(Profile p, Shop s);
  Future<void> setOpen(String uid, bool open);

  /// অনুমোদিত সব দোকান, এই ধরনের
  Stream<List<Shop>> list(String kind);
  Stream<List<ShopItem>> items(String uid);
  Future<void> saveItem(String uid, ShopItem i);
  Future<void> deleteItem(String uid, String id);
}

class FirebaseShopStore implements ShopStore {
  final _db = FirebaseFirestore.instance;
  static const _wait = Duration(seconds: 20);

  DocumentReference<Map<String, dynamic>> _shop(String uid) => _db.doc('shops/$uid');
  CollectionReference<Map<String, dynamic>> _items(String uid) => _db.collection('shops/$uid/items');

  @override
  Stream<Shop?> watch(String uid) => _shop(uid)
      .snapshots(includeMetadataChanges: true)
      // নেট ছাড়া "নেই" বললে সেটা আসল উত্তর নয়, সার্ভারের উত্তরের অপেক্ষা
      .where((s) => s.exists || !s.metadata.isFromCache)
      .map((s) => s.data() == null ? null : Shop.from(s.data()!, s.id));

  @override
  Future<void> sendDoc(String uid, String kind, Uint8List bytes) => _db
      .doc('shopDocs/$uid/files/$kind')
      .set({'data': Blob(bytes), 'at': FieldValue.serverTimestamp()})
      .timeout(const Duration(seconds: 60));

  @override
  Future<void> apply(Profile p, Shop s) async {
    final ref = _shop(p.uid);
    final data = {
      'name': s.name,
      'kind': s.kind,
      'at': GeoPoint(s.place.point.latitude, s.place.point.longitude),
      'place': s.place.title.length > 120 ? s.place.title.substring(0, 120) : s.place.title,
      'opens': s.opens,
      'closes': s.closes,
      'docs': shopDocKinds(s.kind),
      'open': false,
      'status': 'pending',
      'appliedAt': FieldValue.serverTimestamp(),
    };
    final old = await ref.get(const GetOptions(source: Source.server)).timeout(_wait);
    final write = old.exists
        ? ref.update(data)
        : ref.set({...data, 'ownerName': p.name, 'phone': p.phone, 'createdAt': FieldValue.serverTimestamp()});
    await write.timeout(_wait);
  }

  @override
  Future<void> setOpen(String uid, bool open) => _shop(uid).update({'open': open}).timeout(_wait);

  @override
  Stream<List<Shop>> list(String kind) => _db
      .collection('shops')
      .where('status', isEqualTo: 'approved')
      .where('kind', isEqualTo: kind)
      .limit(300)
      .snapshots()
      .map((q) => [for (final d in q.docs) Shop.from(d.data(), d.id)]);

  @override
  Stream<List<ShopItem>> items(String uid) => _items(uid).snapshots().map(
    (q) => [
      for (final d in q.docs)
        ShopItem(id: d.id, name: '${d['name']}', price: (d['price'] as num).toInt(), on: d['on'] == true),
    ]..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<void> saveItem(String uid, ShopItem i) {
    final data = {'name': i.name, 'price': i.price, 'on': i.on};
    return (i.id.isEmpty
            ? _items(uid).doc().set({...data, 'createdAt': FieldValue.serverTimestamp()})
            : _items(uid).doc(i.id).update(data))
        .timeout(_wait);
  }

  @override
  Future<void> deleteItem(String uid, String id) => _items(uid).doc(id).delete().timeout(_wait);
}

/// Firebase ছাড়া ডেমো আর পরীক্ষার জন্য
class DemoShopStore implements ShopStore {
  DemoShopStore({this.shop});
  Shop? shop;
  final sent = <String>[];

  /// true = ইন্টারনেট নেই এমন ভাব
  bool fail = false;
  final _list = <ShopItem>[];

  /// ক্রেতা যেসব দোকান দেখেন, আর তাদের পণ্য
  Map<Shop, List<ShopItem>> market = {};
  final _market = StreamController<void>.broadcast();
  void marketChanged() => _market.add(null);
  final _shops = StreamController<Shop?>.broadcast();
  final _changes = StreamController<List<ShopItem>>.broadcast();

  void put(Shop? s) {
    shop = s;
    _shops.add(s);
  }

  void _check() {
    if (fail) throw TimeoutException('demo');
  }

  @override
  Stream<Shop?> watch(String uid) async* {
    yield shop;
    yield* _shops.stream;
  }

  @override
  Future<void> sendDoc(String uid, String kind, Uint8List bytes) async {
    _check();
    sent.add(kind);
  }

  @override
  Future<void> apply(Profile p, Shop s) async {
    _check();
    put(s);
  }

  @override
  Future<void> setOpen(String uid, bool open) async {
    _check();
    final s = shop!;
    put(
      Shop(
        id: s.id,
        phone: s.phone,
        name: s.name,
        kind: s.kind,
        place: s.place,
        opens: s.opens,
        closes: s.closes,
        status: s.status,
        docs: s.docs,
        open: open,
      ),
    );
  }

  @override
  Stream<List<Shop>> list(String kind) async* {
    List<Shop> now() => [for (final s in market.keys) if (s.kind == kind) s];
    yield now();
    yield* _market.stream.map((_) => now());
  }

  @override
  Stream<List<ShopItem>> items(String uid) async* {
    List<ShopItem>? sold() => market.entries.where((e) => e.key.id == uid).firstOrNull?.value;
    if (sold() != null) {
      yield sold()!;
      yield* _market.stream.map((_) => sold()!);
      return;
    }
    yield [..._list];
    yield* _changes.stream;
  }

  @override
  Future<void> saveItem(String uid, ShopItem i) async {
    _check();
    final at = _list.indexWhere((x) => x.id == i.id);
    if (at >= 0) {
      _list[at] = i;
    } else {
      _list.add(ShopItem(id: '${_list.length + 1}', name: i.name, price: i.price, on: i.on));
    }
    _changes.add([..._list]);
  }

  @override
  Future<void> deleteItem(String uid, String id) async {
    _check();
    _list.removeWhere((x) => x.id == id);
    _changes.add([..._list]);
  }
}
