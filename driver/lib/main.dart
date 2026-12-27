import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apply_screen.dart';
import 'driver_pages.dart';
import 'driver_screens.dart';
import 'driver_service.dart';
import 'driver_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase-এর সাথে সংযোগ (google-services.json থেকে)। সেটিং না থাকলেও অ্যাপ ডেমো হিসেবে চলবে।
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase সংযোগ হয়নি: $e');
  }
  // আগে বেছে নেওয়া ভাষা মনে রাখার জন্য
  final prefs = await SharedPreferences.getInstance();
  // আগে লগইন করা থাকলে সোজা ঢুকবে, না থাকলে লগইনের পাতায়
  final auth = AuthService.auto();
  final profile = await auth.restore();
  runApp(DriverApp(DriverState(
    prefs,
    auth: auth,
    profile: profile,
    service: DriverService.auto(),
    geo: LiveGeoService(),
  )));
}

class DriverApp extends StatefulWidget {
  const DriverApp(this.d, {super.key});
  final DriverState d;

  @override
  State<DriverApp> createState() => _DriverAppState();
}

class _DriverAppState extends State<DriverApp> with WidgetsBindingObserver {
  DriverState get d => widget.d;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangePlatformBrightness() => d.phoneLookChanged();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    d.dispose();
    super.dispose();
  }

  Widget _screen() {
    switch (d.screen) {
      case DriverScreenId.language:
        return LanguageScreen(appName: S.driverAppName, onChoose: d.setLanguage);
      case DriverScreenId.login:
        return LoginFlow(auth: d.auth, onDone: d.onLogin);
      case DriverScreenId.apply:
        return ApplyScreen(d);
      case DriverScreenId.waiting:
        // অবস্থা জানার আগে শুধু ঘোরা চাকা, তারপর অপেক্ষার পাতা
        if (d.status == DriverStatus.loading) {
          return Center(child: CircularProgressIndicator(color: kAccent));
        }
        return WaitingApprovalScreen(profile: d.profile, onLogout: d.logout);
      case DriverScreenId.home:
        return DriverHomeScreen(d);
      case DriverScreenId.trip:
        return DriverTripScreen(d);
      case DriverScreenId.rate:
        return DriverRateScreen(d);
      case DriverScreenId.earnings:
        return EarningsPage(d);
      case DriverScreenId.history:
        return HistoryPage(d);
      case DriverScreenId.profile:
        return ProfilePage(d);
      case DriverScreenId.commission:
        return CommissionPage(d);
      case DriverScreenId.notices:
        return NoticesPage(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        return MaterialApp(
          title: S.driverAppName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          // ফোনের নিজস্ব লেখাগুলোও (যেমন কপি/পেস্ট মেনু) বেছে নেওয়া ভাষায় দেখাবে
          locale: Locale(d.bangla ? 'bn' : 'en'),
          supportedLocales: const [Locale('bn'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: PopScope(
            // ফোনের ব্যাক বাটন চাপলে হোমে ফিরবে। রাইড চলার সময় ব্যাক কাজ করবে না।
            canPop: d.screen == DriverScreenId.home ||
                d.screen == DriverScreenId.language ||
                d.screen == DriverScreenId.login ||
                d.screen == DriverScreenId.apply ||
                d.screen == DriverScreenId.waiting,
            onPopInvokedWithResult: (didPop, _) {
              final inRide = d.screen == DriverScreenId.trip || d.screen == DriverScreenId.rate;
              if (!didPop && !inRide) d.go(DriverScreenId.home);
            },
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              // ফোনের ওপরের ঘড়ি আর ব্যাটারি যেন দুই মোডেই পড়া যায়
              value: Look.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
              child: Scaffold(
              backgroundColor: kGround,
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(key: ValueKey('${d.screen}-${d.bangla}-${Look.dark}'), child: _screen()),
                    ),
                  ),
                ),
              ),
              ),
            ),
          ),
        );
      },
    );
  }
}
