import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'strings.dart';
import 'ui.dart';

/// লাইট, ডার্ক, বা ফোনের সেটিং যেমন
enum LookMode { light, dark, phone }

/// বাছাইটা এই ফোনে মনে রাখে। [start] = কিছু না বাছা পর্যন্ত যেমন দেখাবে।
class LookStore {
  LookStore(this._prefs, this.start) {
    apply();
  }
  final SharedPreferences _prefs;
  final LookMode start;

  LookMode get mode => LookMode.values.asNameMap()[_prefs.getString('look')] ?? start;

  void choose(LookMode m) {
    _prefs.setString('look', m.name);
    apply();
  }

  /// ফোনের সেটিং বদলালেও আবার ডাকতে হয়
  void apply() => Look.dark = switch (mode) {
    LookMode.light => false,
    LookMode.dark => true,
    LookMode.phone => WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark,
  };
}

/// লাইট / ডার্ক / ফোনের মতো: তিনটার একটা বাছা
class LookPicker extends StatelessWidget {
  const LookPicker({super.key, required this.mode, required this.onChoose});
  final LookMode mode;
  final ValueChanged<LookMode> onChoose;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(S.lookTitle, style: TextStyle(fontSize: 14, color: kMuted)),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        children: [
          for (final (m, icon, name) in [
            (LookMode.light, Icons.light_mode_rounded, S.lookLight),
            (LookMode.dark, Icons.dark_mode_rounded, S.lookDark),
            (LookMode.phone, Icons.phone_android_rounded, S.lookPhone),
          ])
            ChoiceChip(
              avatar: Icon(icon, size: 18, color: m == mode ? kAccent : kMuted),
              label: Text(name),
              selected: m == mode,
              showCheckmark: false,
              backgroundColor: kGround,
              selectedColor: kGreenLight,
              labelStyle: TextStyle(
                fontFamily: kFont,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: m == mode ? kAccent : kInk,
              ),
              side: BorderSide(color: m == mode ? kAccent : kLine),
              onSelected: (_) => onChoose(m),
            ),
        ],
      ),
    ],
  );
}
