import 'package:material_ui/material_ui.dart';

import 'firebase_setup.dart';

// অ্যাডমিন প্যানেলের কাঠামো (ধাপ ১)। আসল কাজ ধাপ ৬-এ যোগ হবে।

const kGreen = Color(0xFF0B7A5E);
const kGreenLight = Color(0xFFE6F3EE);
const kInk = Color(0xFF1D2B26);
const kMuted = Color(0xFF5B6B65);
const kGround = Color(0xFFF4F6F3);

/// অ্যাডমিন প্যানেলের অংশগুলো (CLAUDE.md অনুযায়ী)
const sections = <(String, IconData)>[
  ('ড্যাশবোর্ড', Icons.space_dashboard_outlined),
  ('লাইভ ম্যাপ', Icons.map_outlined),
  ('চালক অনুমোদন', Icons.verified_user_outlined),
  ('চালকের তালিকা', Icons.two_wheeler),
  ('যাত্রীর তালিকা', Icons.people_outline),
  ('রাইডের তালিকা', Icons.route_outlined),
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
      home: AdminHome(firebase: firebase),
    );
  }
}

class AdminHome extends StatefulWidget {
  const AdminHome({super.key, this.firebase});
  final Future<FirebaseStatus>? firebase;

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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // চওড়া পর্দায় পাশে মেনু, মোবাইলে ড্রয়ার মেনু
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sections[selected].$1,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 16),
          if (selected == 0) ...[
            FirebaseBadge(widget.firebase),
            const SizedBox(height: 12),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: const Text('এই অংশটা ধাপ ৬-এ বানানো হবে। এখন শুধু প্যানেলের কাঠামো তৈরি।',
                style: TextStyle(fontSize: 16, color: kMuted)),
          ),
        ],
      ),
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
