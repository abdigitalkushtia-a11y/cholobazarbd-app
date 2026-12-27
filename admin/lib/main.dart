import 'package:material_ui/material_ui.dart';

import 'admin_auth.dart';
import 'admin_complaints.dart';
import 'admin_dashboard.dart';
import 'admin_data.dart';
import 'admin_drivers.dart';
import 'admin_map.dart';
import 'admin_money.dart';
import 'admin_parcel.dart';
import 'admin_promo.dart';
import 'admin_rides.dart';
import 'admin_shops.dart';
import 'colors.dart';
import 'firebase_setup.dart';

// অ্যাডমিন প্যানেল। ধাপ ২: লগইন, টেস্ট কোড, যাত্রী-চালকের তালিকা আর চালক অনুমোদন।
// ধাপ ৬: ড্যাশবোর্ড, লাইভ ম্যাপ, রাইডের পথ, অভিযোগ, রিপোর্ট। ধাপ ৭: টাকার হিসাব, প্রোমো, ঘোষণা।

/// অ্যাডমিন প্যানেলের অংশগুলো (CLAUDE.md অনুযায়ী)
const sections = <(String, IconData)>[
  ('ড্যাশবোর্ড', Icons.space_dashboard_outlined),
  ('লাইভ ম্যাপ', Icons.map_outlined),
  ('চালক অনুমোদন', Icons.verified_user_outlined),
  ('চালকের তালিকা', Icons.two_wheeler),
  ('দোকান', Icons.storefront_outlined),
  ('যাত্রীর তালিকা', Icons.people_outline),
  ('অর্ডারের ইতিহাস', Icons.receipt_long_outlined),
  ('ভাড়ার রেট', Icons.price_change_outlined),
  ('টাকার হিসাব', Icons.account_balance_wallet_outlined),
  ('অভিযোগ', Icons.report_outlined),
  ('প্রোমো ও নোটিফিকেশন', Icons.campaign_outlined),
  ('রিপোর্ট', Icons.bar_chart),
];

void main() => runApp(AdminApp(firebase: connectFirebase()));

class AdminApp extends StatelessWidget {
  const AdminApp({super.key, this.firebase});

  /// Firebase সংযোগ পরীক্ষার ফল (পরীক্ষার সময় null)
  final Future<FirebaseStatus>? firebase;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cholo Bazar BD Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'HindSiliguri',
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen, primary: kGreen, surface: kGround),
        scaffoldBackgroundColor: kGround,
      ),
      home: firebase == null
          ? const AdminHome()
          : FutureBuilder<FirebaseStatus>(
              future: firebase,
              builder: (context, snap) {
                final status = snap.data;
                if (status == null) {
                  return const Scaffold(body: Center(child: CircularProgressIndicator(color: kGreen)));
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
  const AdminHome({super.key, this.firebase, this.live = false, this.onLogout});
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
        const Padding(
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
              selectedColor: kGreen,
              leading: Icon(sections[i].$2),
              title: Text(sections[i].$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              onTap: () {
                setState(() => selected = i);
                if (closeDrawer) Navigator.of(context).pop();
              },
            ),
          ),
        if (widget.onLogout != null) ...[
          const Divider(height: 24),
          ListTile(
            minTileHeight: 48,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: const Icon(Icons.logout, color: kRed),
            title: const Text('লগআউট', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kRed)),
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
        const Panel(
          child: Text('Firebase সংযোগ হলে এখানে তথ্য আসবে।', style: TextStyle(fontSize: 16, color: kMuted)),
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
      7 => const [FareRateCard(), SizedBox(height: 12), ParcelRateCard()],
      8 => const [MoneyPage()],
      9 => const [ComplaintList()],
      10 => const [PromoPage()],
      _ => const [ReportPage()],
    };
  }

  @override
  Widget build(BuildContext context) {
    // চওড়া পর্দায় পাশে মেনু, মোবাইলে ড্রয়ার মেনু
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = ListView(
      // অন্য অংশে গেলে আবার ওপর থেকে শুরু
      key: ValueKey(selected),
      padding: const EdgeInsets.all(24),
      children: [
        Text(sections[selected].$1,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(height: 16),
        ..._content(),
      ],
    );

    if (wide) {
      return Scaffold(
        body: Row(children: [
          Container(width: 280, color: Colors.white, child: SafeArea(child: _menu())),
          Expanded(child: SafeArea(child: body)),
        ]),
      );
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Cholo Bazar BD Admin', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      drawer: Drawer(backgroundColor: Colors.white, child: SafeArea(child: _menu(closeDrawer: true))),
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
          null => ('Firebase পরীক্ষা চলছে...', kMuted, Colors.white, Icons.hourglass_top),
          FirebaseStatus.connected => ('Firebase সংযুক্ত ✓', kGreen, kGreenLight, Icons.cloud_done_outlined),
          FirebaseStatus.notConfigured => (
            'Firebase সেটিং নেই (FIREBASE_WEB_CONFIG Secret দেখুন)',
            const Color(0xFF8A5A00),
            const Color(0xFFFFF4D6),
            Icons.info_outline,
          ),
          FirebaseStatus.failed => (
            'Firebase সংযোগ হয়নি',
            const Color(0xFFB3261E),
            const Color(0xFFFDECEA),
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
