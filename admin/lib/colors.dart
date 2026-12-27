import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// অ্যাডমিন প্যানেলের রং (CLAUDE.md-এর নকশা অনুযায়ী)
/// লাইট, না ডার্ক। বদলালে পুরো স্ক্রিন নতুন করে আঁকতে হয় (main.dart দেখুন)।
class Look {
  static bool dark = false;
}

Color _pick(int light, int dark) => Color(Look.dark ? dark : light);

/// রং। kGreen আর kDanger শুধু সাদা লেখার বাটনের ভরাট, দুই মোডেই এক। লেখা বা আইকনে kAccent আর kRed।
const kGreen = Color(0xFF0B7A5E);
const kDanger = Color(0xFFB3261E);
Color get kAccent => _pick(0xFF0B7A5E, 0xFF7FD3B5);
Color get kRed => _pick(0xFFB3261E, 0xFFF09595);
Color get kGreenLight => _pick(0xFFE6F3EE, 0xFF23423A);
Color get kInk => _pick(0xFF1D2B26, 0xFFF1F6F3);
Color get kMuted => _pick(0xFF5B6B65, 0xFFA9B8B2);
Color get kGround => _pick(0xFFF4F6F3, 0xFF0F1F1A);
Color get kCard => _pick(0xFFFFFFFF, 0xFF1A2E28);
Color get kLine => _pick(0xFFD5DED8, 0xFF2F4B42);
Color get kMapGround => _pick(0xFFE8EDE6, 0xFF17302A);
Color get kAmberInk => _pick(0xFF8A5A00, 0xFFFFD98A);
Color get kAmberBack => _pick(0xFFFFF4D6, 0xFF3A3315);
Color get kRedBack => _pick(0xFFFDECEA, 0xFF40211E);


/// প্যানেলের বাছাই: লাইট, ডার্ক, বা ফোন/কম্পিউটারের মতো
enum LookMode { light, dark, phone }

/// বাছাই বদলালে পুরো প্যানেল নতুন রঙে আঁকা হয়
final look = ValueNotifier(LookMode.light);

void applyLook() => Look.dark = switch (look.value) {
  LookMode.light => false,
  LookMode.dark => true,
  LookMode.phone => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
};

Future<void> loadLook() async {
  try {
    final saved = (await SharedPreferences.getInstance()).getString('look');
    look.value = LookMode.values.asNameMap()[saved] ?? LookMode.light;
  } catch (_) {
    // মনে রাখা না গেলে লাইট
  }
  applyLook();
}

Future<void> chooseLook(LookMode m) async {
  look.value = m;
  await (await SharedPreferences.getInstance()).setString('look', m.name);
}

ThemeData adminTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'HindSiliguri',
  colorScheme: ColorScheme.fromSeed(
    seedColor: kGreen,
    brightness: Look.dark ? Brightness.dark : Brightness.light,
    primary: kAccent,
    surface: Look.dark ? kCard : kGround,
  ),
  scaffoldBackgroundColor: kGround,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(backgroundColor: kGreen, foregroundColor: Colors.white),
  ),
);
