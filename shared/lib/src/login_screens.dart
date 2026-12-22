import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth.dart';
import 'logo.dart';
import 'strings.dart';
import 'ui.dart';

/// লগইনের তিন ধাপ: ফোন নম্বর → টেস্ট কোড → নাম (নতুন হলে)।
/// Sign in আর Sign up একই পথে: পুরোনো নম্বর হলে নাম না চেয়ে সোজা ঢুকে যায়।
/// যাত্রী আর চালক দুই অ্যাপই এটা ব্যবহার করে, [dark] = চালকের গাঢ় থিম।
class LoginFlow extends StatefulWidget {
  const LoginFlow({super.key, required this.auth, required this.onDone, this.dark = false});

  final AuthService auth;
  final ValueChanged<Profile> onDone;
  final bool dark;

  @override
  State<LoginFlow> createState() => _LoginFlowState();
}

enum _Step { phone, code, name }

class _LoginFlowState extends State<LoginFlow> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();

  late _Step step;
  String phone = '';
  String? error;
  bool busy = false;

  bool get dark => widget.dark;
  Color get ink => dark ? Colors.white : kInk;
  Color get muted => dark ? const Color(0xFFA9B8B2) : kMuted;
  Color get fieldBg => dark ? kDarkCard : Colors.white;

  @override
  void initState() {
    super.initState();
    // লগইন আছে কিন্তু আগেরবার নাম দেওয়া হয়নি: সোজা নামের ধাপে
    if (widget.auth.uid != null && widget.auth.phone != null) {
      phone = widget.auth.phone!;
      step = _Step.name;
    } else {
      step = _Step.phone;
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  void _go(_Step s) => setState(() {
    step = s;
    error = null;
  });

  Future<void> _run(Future<void> Function() job) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await job();
    } on LoginError catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = S.loginFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _submitPhone() {
    final p = normalizePhone(_phone.text);
    if (p == null) {
      setState(() => error = S.phoneInvalid);
      return;
    }
    phone = p;
    _code.clear();
    _go(_Step.code);
  }

  void _submitCode() {
    final c = normalizeCode(_code.text);
    if (c == null) {
      setState(() => error = S.codeInvalid);
      return;
    }
    _run(() async {
      final profile = await widget.auth.signIn(phone, c);
      if (!mounted) return;
      if (profile != null) {
        widget.onDone(profile); // পুরোনো নম্বর: Sign in
      } else {
        _go(_Step.name); // নতুন নম্বর: Sign up
      }
    });
  }

  void _submitName() {
    final n = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (n.length < 2 || n.length > 40) {
      setState(() => error = S.nameInvalid);
      return;
    }
    _run(() async {
      final profile = await widget.auth.createProfile(n);
      if (mounted) widget.onDone(profile);
    });
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required VoidCallback onSubmit,
    TextInputType keyboard = TextInputType.text,
    int? maxLength,
    String? prefix,
    bool center = false,
    Key? key,
  }) {
    return TextField(
      key: key,
      controller: controller,
      autofocus: true,
      keyboardType: keyboard,
      maxLength: maxLength,
      textAlign: center ? TextAlign.center : TextAlign.start,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmit(),
      inputFormatters: keyboard == TextInputType.phone || keyboard == TextInputType.number
          ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]'))]
          : null,
      style: TextStyle(
        fontSize: center ? 26 : 19,
        letterSpacing: center ? 8 : 0.5,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: muted),
        counterText: '',
        filled: true,
        fillColor: fieldBg,
        prefixIcon: prefix == null
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                child: Text(prefix, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: muted)),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kGreen, width: 2),
        ),
      ),
    );
  }

  Widget _button(String label, VoidCallback onTap) {
    if (!busy) return PrimaryButton(label, onTap: onTap);
    return const SizedBox(
      height: 56,
      child: Center(child: CircularProgressIndicator(color: kGreen)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, sub, body) = switch (step) {
      _Step.phone => (
        S.phoneTitle,
        S.phoneSub,
        <Widget>[
          _field(
            key: const Key('phoneField'),
            controller: _phone,
            label: S.phoneLabel,
            keyboard: TextInputType.phone,
            maxLength: 11,
            prefix: '+880',
            onSubmit: _submitPhone,
          ),
          const SizedBox(height: 16),
          _button(S.next, _submitPhone),
        ],
      ),
      _Step.code => (
        S.codeTitle,
        S.codeSub(digits(phone)),
        <Widget>[
          _field(
            key: const Key('codeField'),
            controller: _code,
            label: S.codeLabel,
            keyboard: TextInputType.number,
            maxLength: 6,
            center: true,
            onSubmit: _submitCode,
          ),
          const SizedBox(height: 16),
          _button(S.verify, _submitCode),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: busy ? null : () => _go(_Step.phone),
              child: Text(S.changeNumber, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      _Step.name => (
        S.nameTitle,
        S.nameSub,
        <Widget>[
          _field(
            key: const Key('nameField'),
            controller: _name,
            label: S.nameLabel,
            keyboard: TextInputType.name,
            maxLength: 40,
            onSubmit: _submitName,
          ),
          const SizedBox(height: 16),
          _button(S.startUsing, _submitName),
        ],
      ),
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(child: CholoBazarBDWordmark(size: 30, dark: dark)),
            const SizedBox(height: 32),
            Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: ink)),
            const SizedBox(height: 6),
            Text(sub, style: TextStyle(fontSize: 15, height: 1.4, color: muted)),
            const SizedBox(height: 22),
            ...body,
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error!,
                key: const Key('loginError'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: dark ? const Color(0xFFFF8A80) : kRed),
              ),
            ],
            const SizedBox(height: 28),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF3A3315) : const Color(0xFFFFF4D6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  S.testModeNote,
                  style: TextStyle(fontSize: 13, color: dark ? const Color(0xFFFFD98A) : const Color(0xFF8A5A00)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// চালক: অ্যাডমিনের অনুমোদনের অপেক্ষার পাতা
class WaitingApprovalScreen extends StatelessWidget {
  const WaitingApprovalScreen({super.key, required this.profile, required this.onLogout});
  final Profile? profile;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    const muted = Color(0xFFA9B8B2);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(color: kDarkCard, shape: BoxShape.circle),
              child: const Icon(Icons.hourglass_top_rounded, size: 48, color: Color(0xFFFFD98A)),
            ),
            const SizedBox(height: 20),
            Text(
              S.waitingTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(S.waitingBody, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.5, color: muted)),
            if (profile != null) ...[
              const SizedBox(height: 20),
              CardBox(
                color: kDarkCard,
                child: Column(
                  children: [
                    Text(
                      profile!.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    Text(digits(profile!.phoneShown), style: const TextStyle(fontSize: 15, color: muted)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout, color: muted),
              label: Text(S.logout, style: const TextStyle(fontSize: 16, color: muted)),
            ),
          ],
        ),
      ),
    );
  }
}

/// যাত্রী: নিজের নাম-নম্বর আর লগআউট (নিচ থেকে ওঠা শিটে)
void showAccountSheet(BuildContext context, {required Profile? profile, required VoidCallback onLogout}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.account, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 14),
            if (profile != null)
              CardBox(
                color: kGreenLight,
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded, color: kGreen, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk),
                          ),
                          Text(digits(profile.phoneShown), style: const TextStyle(fontSize: 15, color: kMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            PrimaryButton(
              S.logout,
              color: kRed,
              onTap: () {
                Navigator.of(ctx).pop();
                onLogout();
              },
            ),
          ],
        ),
      ),
    ),
  );
}
