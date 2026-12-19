import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:jatriqo_shared/jatriqo_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'food_screens.dart';
import 'rider_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // আগে বেছে নেওয়া ভাষা মনে রাখার জন্য
  final prefs = await SharedPreferences.getInstance();
  runApp(JatriqoApp(AppState(prefs)));
}

class JatriqoApp extends StatefulWidget {
  const JatriqoApp(this.app, {super.key});
  final AppState app;

  @override
  State<JatriqoApp> createState() => _JatriqoAppState();
}

class _JatriqoAppState extends State<JatriqoApp> {
  AppState get app => widget.app;

  @override
  void dispose() {
    app.dispose();
    super.dispose();
  }

  Widget _screen() {
    switch (app.screen) {
      case Screen.language:
        return LanguageScreen(appName: S.appName, onChoose: app.setLanguage);
      case Screen.home:
        return HomeScreen(app);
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
      case Screen.food:
        return FoodScreen(app);
      case Screen.cart:
        return CartScreen(app);
      case Screen.ordered:
        return OrderedScreen(app);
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
            canPop: app.screen == Screen.home || app.screen == Screen.language,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) app.go(Screen.home);
            },
            child: Scaffold(
              backgroundColor: kGround,
              body: SafeArea(
                // কম্পিউটারের ব্রাউজারে খুললেও ফোনের মাপে দেখাবে
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(
                        key: ValueKey('${app.screen}-${app.bangla}'),
                        child: _screen(),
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
