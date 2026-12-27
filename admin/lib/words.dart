import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// প্যানেলের ভাষা। শুরুতে বাংলা, মেনুর নিচে বদলানো যায় আর এই ব্রাউজারে মনে থাকে।

/// true = English
final english = ValueNotifier(false);

/// দুই ভাষার লেখা একসাথে রাখা, যাতে একটা বদলালে অন্যটা চোখে পড়ে
String t(String bangla, String inEnglish) => english.value ? inEnglish : bangla;

Future<void> loadLanguage() async {
  try {
    english.value = (await SharedPreferences.getInstance()).getString('language') == 'en';
  } catch (_) {
    // মনে রাখা না গেলে বাংলা
  }
}

Future<void> chooseLanguage(bool en) async {
  english.value = en;
  await (await SharedPreferences.getInstance()).setString('language', en ? 'en' : 'bn');
}
