// লিস্ট দিয়ে বাজার। এটাও রাইডের মতোই চলে (rides-এর একটা ডকুমেন্ট): ওঠার জায়গা বাজার, গন্তব্য ক্রেতা,
// "ভাড়া" হলো বাইকের ভাড়া + বাজার করার চার্জ। সাথে থাকে errand (লিস্ট আর সীমা), কেনার পর bill আর goods।
//
// দাম কেউ আগে বসায় না: চালক সেদিনের দামে কেনেন আর যত দিলেন তত লেখেন, ক্রেতার দেওয়া সীমার মধ্যে।

class ErrandItem {
  const ErrandItem(this.name, this.qty);

  /// কী জিনিস, আর কতটুকু (যেমন "২ কেজি")। পরিমাণ খালি থাকতে পারে।
  final String name, qty;
  String get line => qty.isEmpty ? name : '$name, $qty';
}

class Errand {
  const Errand({required this.items, required this.limit, this.fee = 0, this.bill = const [], this.goods = 0});
  final List<ErrandItem> items;

  /// ক্রেতা সব মিলিয়ে সর্বোচ্চ যত টাকার জিনিস চান
  final int limit;

  /// বাজার করার চার্জ, ভাড়ার ভেতরেই ধরা আছে
  final int fee;

  /// [items]-এর ক্রমে আসল দাম, ০ = পাওয়া যায়নি। খালি = এখনো কেনা হয়নি।
  final List<int> bill;

  /// কেনা জিনিসের মোট দাম
  final int goods;
  bool get bought => bill.isNotEmpty;

  /// কেনার পর [i] নম্বর জিনিসের দাম, না পেলে ০
  int priceOf(int i) => i < bill.length ? bill[i] : 0;

  Errand withBill(List<int> prices) =>
      Errand(items: items, limit: limit, fee: fee, bill: prices, goods: prices.fold(0, (a, n) => a + n));

  Map<String, Object> toMap() => {
    'items': [for (final i in items) {'name': i.name, 'qty': i.qty}],
    'limit': limit,
    'fee': fee,
  };

  /// উল্টোপাল্টা তথ্য এলেও যেন অ্যাপ আটকে না যায়
  static Errand? from(Map<String, dynamic> d) {
    final e = d['errand'];
    if (e is! Map) return null;
    int whole(Object? v) => v is num ? v.toInt() : 0;
    return Errand(
      items: [
        for (final i in (e['items'] is List ? e['items'] as List : const []))
          i is Map ? ErrandItem('${i['name'] ?? '?'}', '${i['qty'] ?? ''}') : const ErrandItem('?', ''),
      ],
      limit: whole(e['limit']),
      fee: whole(e['fee']),
      bill: [for (final n in (d['bill'] is List ? d['bill'] as List : const [])) whole(n)],
      goods: whole(d['goods']),
    );
  }
}

/// এক লিস্টে সর্বোচ্চ কয়টা জিনিস (firestore.rules-এও একই)
const maxErrandItems = 20;

/// লিস্ট দিয়ে বাজারের নিয়ম (settings/errand)। শুরুর মান firestore.rules আর অ্যাডমিন প্যানেলেও একই রাখতে হবে।
class ErrandRules {
  const ErrandRules({this.on = true, this.limit = 1000, this.fee = 30});
  factory ErrandRules.from(Map<String, dynamic>? d) => d == null
      ? const ErrandRules()
      : ErrandRules(on: d['on'] == true, limit: (d['limit'] as num).toInt(), fee: (d['fee'] as num).toInt());
  final bool on;

  /// এক লিস্টে সর্বোচ্চ কত টাকার জিনিস, কারণ টাকাটা চালক আগে নিজের পকেট থেকে দেন
  final int limit;

  /// বাজার করার চার্জ, বাইকের ভাড়ার সাথে যোগ হয়
  final int fee;
}
