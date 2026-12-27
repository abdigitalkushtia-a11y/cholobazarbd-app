import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'booking_screens.dart';
import 'errand_screens.dart';
import 'market_screens.dart';
import 'medicine_screens.dart';
import 'notices_screen.dart';
import 'rider_screens.dart';
import 'services_screens.dart';
import 'shop_screens.dart';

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
  // আগে লগইন করা থাকলে সোজা হোমে, না থাকলে লগইনের পাতায়
  final auth = AuthService.auto();
  final profile = await auth.restore();
  runApp(
    CholoBazarBDApp(
      AppState(
        prefs,
        auth: auth,
        profile: profile,
        geo: LiveGeoService(),
        rides: RideStore.auto(),
        shops: ShopStore.auto(),
      ),
    ),
  );
}

class CholoBazarBDApp extends StatefulWidget {
  const CholoBazarBDApp(this.app, {super.key});
  final AppState app;

  @override
  State<CholoBazarBDApp> createState() => _CholoBazarBDAppState();
}

class _CholoBazarBDAppState extends State<CholoBazarBDApp> with WidgetsBindingObserver {
  AppState get app => widget.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangePlatformBrightness() => app.phoneLookChanged();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.dispose();
    super.dispose();
  }

  Widget _screen() {
    switch (app.screen) {
      case Screen.language:
        return LanguageScreen(appName: S.appName, onChoose: app.setLanguage);
      case Screen.login:
        return LoginFlow(auth: app.auth, anyCountry: true, onDone: app.onLogin, onCreated: app.onNewAccount);
      case Screen.home:
        return HomeScreen(app);
      case Screen.destination:
        return DestinationScreen(app);
      case Screen.pickOnMap:
        return PickOnMapScreen(app);
      case Screen.fare:
        return FareScreen(app);
      case Screen.search:
        return SearchScreen(app);
      case Screen.track:
        return TrackScreen(app);
      case Screen.ride:
        return RideScreen(app);
      case Screen.done:
        return DoneScreen(app);
      case Screen.parcel:
        return ParcelScreen(app);
      case Screen.market:
        return MarketScreen(app);
      case Screen.store:
        return StoreScreen(app);
      case Screen.medicine:
        return MedicineScreen(app);
      case Screen.cart:
        return CartScreen(app);
      case Screen.order:
        return OrderScreen(app);
      case Screen.errand:
        return ErrandScreen(app);
      case Screen.errandSend:
        return ErrandSendScreen(app);
      case Screen.errandTrip:
        return ErrandTripScreen(app);
      case Screen.notices:
        return NoticesScreen(app);
      case Screen.services:
        return ServicesScreen(app);
      case Screen.orders:
        return OrdersScreen(app);
      case Screen.accountType:
        return AccountTypeScreen(app);
      case Screen.shop:
        return ShopScreen(app);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        return MaterialApp(
          title: S.appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          // ফোনের নিজস্ব লেখাগুলোও (যেমন কপি/পেস্ট মেনু) বেছে নেওয়া ভাষায় দেখাবে
          locale: Locale(app.bangla ? 'bn' : 'en'),
          supportedLocales: const [Locale('bn'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: PopScope(
            // ফোনের ব্যাক বাটন চাপলে হোমে ফিরবে
            canPop: const [
              Screen.home,
              Screen.language,
              Screen.login,
              Screen.accountType,
              Screen.shop,
            ].contains(app.screen),
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) app.back();
            },
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              // ফোনের ওপরের ঘড়ি আর ব্যাটারি যেন দুই মোডেই পড়া যায়
              value: Look.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
              child: Scaffold(
              backgroundColor: kGround,
              bottomNavigationBar: app.screen == Screen.home || app.screen == Screen.services ? HomeTabs(app)
                  : app.screen == Screen.shop && app.shop?.status == ShopStatus.approved
                  ? ShopTabs(app)
                  : null,
              body: SafeArea(
                // কম্পিউটারের ব্রাউজারে খুললেও ফোনের মাপে দেখাবে
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(key: ValueKey('${app.screen}-${app.bangla}-${Look.dark}'), child: _screen()),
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
