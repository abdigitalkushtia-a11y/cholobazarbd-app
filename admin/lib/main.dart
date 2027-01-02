import 'package:material_ui/material_ui.dart';

import 'admin_auth.dart';
import 'admin_complaints.dart';
import 'admin_dashboard.dart';
import 'admin_data.dart';
import 'admin_drivers.dart';
import 'admin_errand.dart';
import 'admin_map.dart';
import 'admin_money.dart';
import 'admin_parcel.dart';
import 'admin_promo.dart';
import 'admin_rides.dart';
import 'admin_settings.dart';
import 'admin_shop_money.dart';
import 'admin_vehicles.dart';
import 'admin_shops.dart';
import 'colors.dart';
import 'firebase_setup.dart';
import 'map_base.dart';
import 'words.dart';

// অ্যাডমিন প্যানেল। ধাপ ২: লগইন, টেস্ট কোড, যাত্রী-চালকের তালিকা আর চালক অনুমোদন।
// ধাপ ৬: ড্যাশবোর্ড, লাইভ ম্যাপ, রাইডের পথ, অভিযোগ, রিপোর্ট। ধাপ ৭: টাকার হিসাব, প্রোমো, ঘোষণা।

/// অ্যাডমিন প্যানেলের অংশগুলো (CLAUDE.md অনুযায়ী)
List<(String, IconData)> get sections => [
  (t('ড্যাশবোর্ড', 'Dashboard'), Icons.space_dashboard_outlined),
  (t('লাইভ ম্যাপ', 'Live map'), Icons.map_outlined),
  (t('চালক অনুমোদন', 'Driver approval'), Icons.verified_user_outlined),
  (t('চালকের তালিকা', 'Drivers'), Icons.two_wheeler),
  (t('দোকান', 'Shops'), Icons.storefront_outlined),
  (t('যাত্রীর তালিকা', 'Riders'), Icons.people_outline),
  (t('অর্ডারের ইতিহাস', 'Order history'), Icons.receipt_long_outlined),
  (t('ভাড়ার রেট', 'Fare rates'), Icons.price_change_outlined),
  (t('টাকার হিসাব', 'Accounts'), Icons.account_balance_wallet_outlined),
  (t('অভিযোগ', 'Complaints'), Icons.report_outlined),
  (t('প্রোমো ও নোটিফিকেশন', 'Promos and notices'), Icons.campaign_outlined),
  (t('রিপোর্ট', 'Reports'), Icons.bar_chart),
  (t('অ্যাপের সেটিং', 'App settings'), Icons.tune),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLook();
  await loadLanguage();
  runApp(AdminApp(firebase: connectFirebase()));
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key, this.firebase});

  /// Firebase সংযোগ পরীক্ষার ফল (পরীক্ষার সময় null)
  final Future<FirebaseStatus>? firebase;

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> with WidgetsBindingObserver {
  Future<FirebaseStatus>? get firebase => widget.firebase;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    look.addListener(_repaint);
    english.addListener(_repaint);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    look.removeListener(_repaint);
    english.removeListener(_repaint);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _repaint();

  void _repaint() {
    final before = Look.dark;
    setState(applyLook);
    if (before != Look.dark) reloadStyle();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cholo Bazar BD Admin',
      debugShowCheckedModeBanner: false,
      theme: adminTheme(),
      home: firebase == null
          ? AdminHome()
          : FutureBuilder<FirebaseStatus>(
              future: firebase,
              builder: (context, snap) {
                final status = snap.data;
                if (status == null) {
                  return Scaffold(body: Center(child: CircularProgressIndicator(color: kAccent)));
                }
                // Firebase চালু থাকলে আগে লগইন, তারপর প্যানেল
                if (status == FirebaseStatus.connected) {
                  return AdminGate(
                    panel: (logout) => AdminHome(firebase: firebase, live: true, onLogout: logout),
                  );
                }
                return AdminHome(firebase: firebase);
              },
            ),
    );
  }
}

class AdminHome extends StatefulWidget {
  // ইচ্ছা করেই const নয়: লাইট-ডার্ক বদলালে আবার আঁকতে হয়
  // ignore: prefer_const_constructors_in_immutables
  AdminHome({super.key, this.firebase, this.live = false, this.onLogout});
  final Future<FirebaseStatus>? firebase;

  /// true = Firebase-এর আসল তথ্য দেখাবে (লগইন করা অ্যাডমিন)
  final bool live;
  final VoidCallback? onLogout;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int selected = 0;

  Widget _menu({bool closeDrawer = false}) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Text('Cholo Bazar BD Admin',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk)),
        ),
        for (var i = 0; i < sections.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: ListTile(
              minTileHeight: 48,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              selected: i == selected,
              selectedTileColor: kGreenLight,
              selectedColor: kAccent,
              leading: Icon(sections[i].$2),
              title: Text(sections[i].$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              onTap: () {
                setState(() => selected = i);
                if (closeDrawer) Navigator.of(context).pop();
              },
            ),
          ),
        const Divider(height: 24),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Text(t('স্ক্রিনের রং', 'Screen colour'), style: TextStyle(fontSize: 14, color: kMuted)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 6,
            children: [
              for (final (m, name) in [
                (LookMode.light, t('লাইট', 'Light')),
                (LookMode.dark, t('ডার্ক', 'Dark')),
                (LookMode.phone, t('ফোনের মতো', 'Same as phone')),
              ])
                ChoiceChip(
                  label: Text(name),
                  selected: m == look.value,
                  showCheckmark: false,
                  selectedColor: kGreenLight,
                  onSelected: (_) {
                    if (closeDrawer) Navigator.of(context).pop();
                    chooseLook(m);
                  },
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Text('ভাষা · Language', style: TextStyle(fontSize: 14, color: kMuted)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 6,
            children: [
              for (final (en, name) in const [(false, 'বাংলা'), (true, 'English')])
                ChoiceChip(
                  label: Text(name),
                  selected: en == english.value,
                  showCheckmark: false,
                  selectedColor: kGreenLight,
                  onSelected: (_) {
                    if (closeDrawer) Navigator.of(context).pop();
                    chooseLanguage(en);
                  },
                ),
            ],
          ),
        ),
        if (widget.onLogout != null) ...[
          const SizedBox(height: 8),
          ListTile(
            minTileHeight: 48,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: Icon(Icons.logout, color: kRed),
            title: Text(t('লগআউট', 'Log out'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kRed)),
            onTap: widget.onLogout,
          ),
        ],
      ],
    );
  }

  /// বেছে নেওয়া অংশের ভেতরের তথ্য
  List<Widget> _content() {
    if (!widget.live) {
      return [
        if (selected == 0) ...[FirebaseBadge(widget.firebase), const SizedBox(height: 12)],
        Panel(
          child: Text(t('Firebase সংযোগ হলে এখানে তথ্য আসবে।', 'Data will show here once Firebase is connected.'), style: TextStyle(fontSize: 16, color: kMuted)),
        ),
      ];
    }
    return switch (selected) {
      0 => [
        Dashboard(open: (name) => setState(() => selected = sections.indexWhere((s) => s.$1 == name))),
        const SizedBox(height: 12),
        const TestCodeCard(),
        const SizedBox(height: 12),
        FirebaseBadge(widget.firebase),
      ],
      1 => const [LiveMapPage()],
      2 => const [DriverList(pendingOnly: true)],
      3 => const [DriverList()],
      4 => const [ShopList()],
      5 => const [RiderList()],
      6 => const [RideList()],
      7 => const [
        FareRateCard(),
        SizedBox(height: 12),
        VehicleRateCard('auto'),
        SizedBox(height: 12),
        VehicleRateCard('car'),
        SizedBox(height: 12),
        ParcelRateCard(),
        SizedBox(height: 12),
        ShopRateCard(),
        SizedBox(height: 12),
        ErrandRateCard(),
        SizedBox(height: 12),
        ShopRateCard(med: true),
      ],
      8 => const [MoneyPage()],
      9 => const [ComplaintList()],
      10 => const [PromoPage()],
      11 => const [ReportPage()],
      _ => const [AppSettingsPage()],
    };
  }

  @override
  Widget build(BuildContext context) {
    // চওড়া পর্দায় পাশে মেনু, মোবাইলে ড্রয়ার মেনু
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = ListView(
      // অন্য অংশে গেলে আবার ওপর থেকে শুরু
      key: ValueKey('$selected-${Look.dark}-${english.value}'),
      padding: const EdgeInsets.all(24),
      children: [
        Text(sections[selected].$1,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(height: 16),
        ..._content(),
      ],
    );

    if (wide) {
      return Scaffold(
        body: Row(children: [
          SizedBox(width: 280, child: Material(color: kCard, child: SafeArea(child: _menu()))),
          Expanded(child: SafeArea(child: body)),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kCard,
        title: const Text('Cholo Bazar BD Admin', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      drawer: Drawer(backgroundColor: kCard, child: SafeArea(child: _menu(closeDrawer: true))),
      body: body,
    );
  }
}

/// ড্যাশবোর্ডে Firebase সংযোগের অবস্থা
class FirebaseBadge extends StatelessWidget {
  const FirebaseBadge(this.firebase, {super.key});
  final Future<FirebaseStatus>? firebase;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirebaseStatus>(
      future: firebase ?? Future.value(FirebaseStatus.notConfigured),
      builder: (context, snap) {
        final (text, color, bg, icon) = switch (snap.data) {
          null => (t('Firebase পরীক্ষা চলছে...', 'Checking Firebase...'), kMuted, Colors.white, Icons.hourglass_top),
          FirebaseStatus.connected => (t('Firebase সংযুক্ত ✓', 'Firebase connected ✓'), kAccent, kGreenLight, Icons.cloud_done_outlined),
          FirebaseStatus.notConfigured => (
            t('Firebase সেটিং নেই (FIREBASE_WEB_CONFIG Secret দেখুন)', 'Firebase settings are missing (check the FIREBASE_WEB_CONFIG secret)'),
            kAmberInk,
            kAmberBack,
            Icons.info_outline,
          ),
          FirebaseStatus.failed => (
            t('Firebase সংযোগ হয়নি', 'Could not connect to Firebase'),
            kRed,
            kRedBack,
            Icons.cloud_off_outlined,
          ),
        };
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
        );
      },
    );
  }
}
