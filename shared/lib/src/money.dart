import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'strings.dart';

// ধাপ ৭: কমিশন, প্রোমো আর ঘোষণা। হিসাবগুলো firestore.rules-এও হুবহু একই, এক জায়গায় বদলালে দুই জায়গায় বদলাতে হবে।

/// শতকরা অংশ, পূর্ণ টাকায়
int partOf(int fare, int percent) => (fare * percent + 50) ~/ 100;

/// কমিশনের হার আর পাওনার সীমা (settings/money), অ্যাডমিন না বসালে শুরুর মান
class MoneyRules {
  const MoneyRules({this.percent = 15, this.limit = 500});
  final int percent;
  final int limit;

  factory MoneyRules.from(Map<String, dynamic>? d) =>
      d == null ? const MoneyRules() : MoneyRules(percent: d['percent'] as int, limit: d['limit'] as int);

  int commission(int fare) => partOf(fare, percent);
}

/// একটা প্রোমো কোড: শতকরা ছাড়, সর্বোচ্চ এত টাকা
class Promo {
  const Promo({required this.code, required this.percent, required this.max, required this.until});
  final String code;
  final int percent;
  final int max;
  final DateTime until;

  factory Promo.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return Promo(
      code: doc.id,
      percent: d['percent'] as int,
      max: d['max'] as int,
      until: (d['until'] as Timestamp).toDate(),
    );
  }

  int discount(int fare) => min(partOf(fare, percent), max);
}

enum PromoProblem { unknown, used }

class PromoError implements Exception {
  const PromoError(this.problem);
  final PromoProblem problem;
}

/// অ্যাডমিনের একটা ঘোষণা। ইংরেজি না লেখা থাকলে ইংরেজি অ্যাপেও বাংলাটাই দেখায়।
class Notice {
  const Notice({required this.title, required this.body, this.titleEn = '', this.bodyEn = '', this.at});
  final String title, body, titleEn, bodyEn;
  final DateTime? at;

  String get shownTitle => S.bangla || titleEn.isEmpty ? title : titleEn;
  String get shownBody => S.bangla || bodyEn.isEmpty ? body : bodyEn;
}

/// সবার জন্য, আর [group] ('riders' বা 'drivers')-এর জন্য লেখা ঘোষণা, নতুনটা আগে
Stream<List<Notice>> watchNotices(FirebaseFirestore db, String group) => db
    .collection('notices')
    .orderBy('at', descending: true)
    .limit(30)
    .snapshots()
    .map((q) => [
      for (final d in q.docs.map((e) => e.data()))
        if (d['to'] == 'all' || d['to'] == group)
          Notice(
            title: '${d['title'] ?? ''}',
            body: '${d['body'] ?? ''}',
            titleEn: '${d['titleEn'] ?? ''}',
            bodyEn: '${d['bodyEn'] ?? ''}',
            at: (d['at'] as Timestamp?)?.toDate(),
          ),
    ]);
