/// অ্যাডমিনের "অ্যাপের সেটিং" পাতার নিয়ম (settings/app)। কিছু বসানো না থাকলে নিচের শুরুর মান।
/// একই শুরুর মান firestore.rules আর admin/lib/admin_settings.dart-এও আছে।
class AppRules {
  const AppRules({
    this.radius = 5,
    this.seconds = 15,
    this.noShow = 5,
    this.maxKm = 50,
    this.patience = 45,
    this.bike = true,
  });

  /// ভুল বা বাদ পড়া সংখ্যায় অ্যাপ আটকায় না, শুরুর মান বা কাছের সীমা নেয়
  factory AppRules.from(Map<String, dynamic>? d) {
    int n(String k, int start, int from, int to) => ((d?[k] as num?)?.toInt() ?? start).clamp(from, to);
    return AppRules(
      radius: n('radius', 5, 1, 20),
      seconds: n('seconds', 15, 10, 60),
      noShow: n('noShow', 5, 1, 30),
      maxKm: n('maxKm', 50, 5, 100),
      patience: n('patience', 45, 15, 180),
      bike: d?['bike'] != false,
    );
  }

  /// এখন যে নিয়ম চলছে; লগইনের পর সার্ভার থেকে আসে, বদলালে সাথে সাথে বসে
  static AppRules now = const AppRules();

  /// কত কিলোমিটারের ভেতরের চালককে জিজ্ঞেস করা হবে (সোজা পথে)
  final int radius;

  /// চালক রিকোয়েস্ট গ্রহণের জন্য কত সেকেন্ড পাবেন
  final int seconds;

  /// চালক পৌঁছানোর কত মিনিট পর "যাত্রী আসেননি" বলে বাতিল করতে পারবেন
  final int noShow;

  /// সবচেয়ে দূরের গন্তব্য, কিলোমিটারে (সোজা পথে)
  final int maxKm;

  /// দোকান অর্ডার নিয়েও দেরি করলে কত মিনিট পর ক্রেতা বাতিল করতে পারবেন
  final int patience;

  /// বাইকে মানুষের রাইড চালু কি না (পার্সেল আর বাজারের আলাদা সুইচ)
  final bool bike;
}
