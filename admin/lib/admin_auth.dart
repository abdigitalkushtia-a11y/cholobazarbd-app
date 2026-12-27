import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'words.dart';

// অ্যাডমিনের লগইন: ইমেইল আর পাসওয়ার্ড (Firebase-এর ফ্রি প্ল্যানে চলে)।
// শুধু লগইন যথেষ্ট না: অ্যাকাউন্টে "admin" চিহ্ন (custom claim) থাকতে হবে।
// চিহ্নটা বসায় GitHub-এর "Set admin" workflow, তাই অন্য কেউ অ্যাকাউন্ট খুললেও প্যানেলে ঢুকতে পারবে না।

/// লগইন থেকে প্যানেল পর্যন্ত পাহারা
class AdminGate extends StatelessWidget {
  const AdminGate({super.key, required this.panel});

  /// অ্যাডমিন নিশ্চিত হলে যে প্যানেল দেখাবে
  final Widget Function(VoidCallback logout) panel;

  @override
  Widget build(BuildContext context) {
    final auth = FirebaseAuth.instance;
    return StreamBuilder<User?>(
      stream: auth.idTokenChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const _Loading();
        final user = snap.data;
        if (user == null) return const AdminLoginScreen();
        return FutureBuilder<IdTokenResult>(
          key: ValueKey(user.uid),
          future: user.getIdTokenResult(),
          builder: (context, token) {
            if (!token.hasData) return const _Loading();
            if (token.data!.claims?['admin'] == true) return panel(auth.signOut);
            return _NotAdmin(user);
          },
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: CircularProgressIndicator(color: kAccent)));
}

/// মাঝখানে সাদা কার্ডে বসানো ছোট পাতা
class _CardPage extends StatelessWidget {
  const _CardPage({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool busy = false;
  bool hide = true;
  String? error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => error = t('ইমেইল আর পাসওয়ার্ড দুটোই দিন', 'Enter both email and password'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: _password.text);
    } on FirebaseAuthException catch (e) {
      setState(() => error = switch (e.code) {
        'network-request-failed' => t('ইন্টারনেট সংযোগ নেই', 'No internet connection'),
        'operation-not-allowed' => t('Firebase-এ Email/Password লগইন চালু করা হয়নি', 'Email/Password login is not turned on in Firebase'),
        'too-many-requests' => t('অনেকবার ভুল হয়েছে। কিছুক্ষণ পর চেষ্টা করুন।', 'Too many wrong tries. Try again in a little while.'),
        _ => t('ইমেইল বা পাসওয়ার্ড মেলেনি', 'Wrong email or password'),
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  InputDecoration _deco(String label, {Widget? suffix}) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: kGround,
    suffixIcon: suffix,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) {
    return _CardPage(children: [
      Text('Cholo Bazar BD Admin',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kAccent)),
      const SizedBox(height: 6),
      Text(t('অ্যাডমিন লগইন', 'Admin login'), textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: kMuted)),
      const SizedBox(height: 24),
      TextField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: _deco(t('ইমেইল', 'Email')),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _password,
        obscureText: hide,
        autofillHints: const [AutofillHints.password],
        onSubmitted: (_) => _login(),
        decoration: _deco(
          t('পাসওয়ার্ড', 'Password'),
          suffix: IconButton(
            tooltip: hide ? t('পাসওয়ার্ড দেখুন', 'Show password') : t('পাসওয়ার্ড লুকান', 'Hide password'),
            icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => hide = !hide),
          ),
        ),
      ),
      const SizedBox(height: 18),
      SizedBox(
        height: 52,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: kGreen,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: busy ? null : _login,
          child: busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
              : Text(t('লগইন', 'Log in'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
      ),
      if (error != null) ...[
        const SizedBox(height: 12),
        Text(error!, textAlign: TextAlign.center, style: TextStyle(color: kRed, fontWeight: FontWeight.w600)),
      ],
    ]);
  }
}

/// লগইন হয়েছে কিন্তু অ্যাকাউন্টটা অ্যাডমিন না
class _NotAdmin extends StatelessWidget {
  const _NotAdmin(this.user);
  final User user;

  @override
  Widget build(BuildContext context) {
    return _CardPage(children: [
      Icon(Icons.lock_outline, size: 48, color: kRed),
      const SizedBox(height: 12),
      Text(t('এই অ্যাকাউন্টে অ্যাডমিনের অনুমতি নেই', 'This account does not have admin permission'),
          textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 8),
      Text(
        t('${user.email ?? ''}\n\nআপনি যদি মালিক হন: GitHub-এর Actions থেকে "Set admin" চালিয়ে এই ইমেইলটা দিন, তারপর নিচের বাটন চাপুন।', '${user.email ?? ''}\n\nIf you are the owner: run "Set admin" from GitHub Actions with this email, then press the button below.'),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, height: 1.5, color: kMuted),
      ),
      const SizedBox(height: 20),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size.fromHeight(48)),
        // নতুন টোকেন আনলে নতুন বসানো "admin" চিহ্নটা দেখা যায়
        onPressed: () => user.getIdToken(true),
        child: Text(t('আবার দেখুন', 'Check again'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: FirebaseAuth.instance.signOut, child: Text(t('লগআউট', 'Log out'))),
    ]);
  }
}
