import 'app_rules.dart';
import 'money.dart';

// দোকান থেকে অর্ডার। অর্ডারও রাইডের মতোই চলে (rides-এর একটা ডকুমেন্ট): ওঠার জায়গা দোকান, গন্তব্য ক্রেতা,
// "ভাড়া" হলো ডেলিভারি চার্জ। সাথে থাকে shopId আর নিচের তথ্য।
//
// টাকা: চালক দোকানে জিনিসের দাম দিয়ে জিনিস নেন, ক্রেতার কাছ থেকে দাম + চার্জ নেন।

class OrderItem {
  const OrderItem({required this.id, required this.name, required this.price, required this.n});
  final String id, name;
  final int price, n;
  int get total => price * n;

  Map<String, Object> toMap() => {'id': id, 'name': name, 'price': price, 'n': n};

  /// উল্টোপাল্টা তথ্য এলেও যেন দোকানের পুরো তালিকা আটকে না যায়
  static OrderItem from(Object? v) {
    final m = v is Map ? v : const <String, Object?>{};
    int whole(String k) => m[k] is num ? (m[k] as num).toInt() : 0;
    return OrderItem(id: '${m['id'] ?? ''}', name: '${m['name'] ?? '?'}', price: whole('price'), n: whole('n'));
  }
}

class ShopOrder {
  const ShopOrder({
    required this.shopId,
    required this.name,
    required this.phone,
    required this.items,
    required this.goods,
    this.cut = 0,
    this.med = false,
  });
  final String shopId;

  /// ওষুধের অর্ডার: [items] খালি থাকে (নাম আলাদা জায়গায়), আর ফার্মেসি দাম বসানোর আগে [goods] ০
  final bool med;

  /// দোকানের নাম আর ফোন
  final String name, phone;
  final List<OrderItem> items;

  /// জিনিসের মোট দাম, ডেলিভারি চার্জ ছাড়া
  final int goods;

  /// দোকানের কমিশন, দোকান অর্ডার নেওয়ার সময় বসে
  final int cut;

  int get count => items.fold(0, (a, i) => a + i.n);
  int get itemsTotal => items.fold(0, (a, i) => a + i.total);

  Map<String, Object> toMap() => {
    'name': name,
    'phone': phone,
    'items': [for (final i in items) i.toMap()],
    'goods': goods,
  };

  static ShopOrder? from(Map<String, dynamic> d) {
    final o = d['order'];
    if (d['shopId'] == null || o is! Map) return null;
    return ShopOrder(
      shopId: '${d['shopId']}',
      name: '${o['name'] ?? ''}',
      phone: '${o['phone'] ?? ''}',
      items: [for (final i in (o['items'] is List ? o['items'] as List : const [])) OrderItem.from(i)],
      goods: o['goods'] is num ? (o['goods'] as num).toInt() : 0,
      cut: d['shopCut'] is num ? (d['shopCut'] as num).toInt() : 0,
      med: d['med'] == true,
    );
  }

  ShopOrder priced(int goods) =>
      ShopOrder(shopId: shopId, name: name, phone: phone, items: items, goods: goods, cut: cut, med: med);
}

/// দোকান থেকে অর্ডারের নিয়ম (settings/shop)। শুরুর মান firestore.rules আর অ্যাডমিন প্যানেলেও একই রাখতে হবে।
class ShopRules {
  const ShopRules({this.on = true, this.limit = 1000, this.percent = 0});
  factory ShopRules.from(Map<String, dynamic>? d) => d == null
      ? const ShopRules()
      : ShopRules(on: d['on'] == true, limit: (d['limit'] as num).toInt(), percent: (d['percent'] as num).toInt());

  /// অ্যাডমিন অর্ডার নেওয়া চালু রেখেছেন কি না
  final bool on;

  /// এক অর্ডারে সর্বোচ্চ কত টাকার জিনিস, কারণ দামটা চালক আগে নিজের পকেট থেকে দেন
  final int limit;

  /// দোকানের কমিশন, শতকরা
  final int percent;

  int cut(int goods) => partOf(goods, percent);
}

/// দোকান অর্ডার নিয়েও দেরি করলে কত মিনিট পর ক্রেতা বাতিল করতে পারবেন (firestore.rules-এও একই)
Duration get orderPatience => Duration(minutes: AppRules.now.patience);
