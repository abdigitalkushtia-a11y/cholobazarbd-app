import 'package:flutter/material.dart';

import 'logo.dart';
import 'ui.dart';

/// ভাষা বাছাই: প্রথমবার অ্যাপ খুললে, আর ভাষা বাটন চাপলে আসে।
/// এখানকার লেখা ইচ্ছা করেই দুই ভাষায় একসাথে, কারণ ব্যবহারকারী এখনো ভাষা বাছেননি।
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key, required this.appName, required this.onChoose, this.dark = false});

  /// ওপরে বড় করে যে নাম দেখাবে, যেমন "Cholo Bazar BD" বা "Cholo Bazar BD Driver"
  final String appName;

  /// true = বাংলা, false = English
  final ValueChanged<bool> onChoose;

  /// চালকের অ্যাপের গাঢ় থিম
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : kInk;
    final muted = dark ? const Color(0xFFA9B8B2) : kMuted;
    // ছোট পর্দায় জায়গা না পেলে ওপর-নিচে স্ক্রল হবে
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: CholoBazarBDMark(size: 96)),
            const SizedBox(height: 16),
            Text(
              appName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: dark ? const Color(0xFF7FD3B5) : kGreen,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'ভাষা বেছে নিন',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink),
            ),
            Text(
              'Choose your language',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, color: muted),
            ),
            const SizedBox(height: 28),
            PrimaryButton('বাংলা', onTap: () => onChoose(true)),
            const SizedBox(height: 12),
            PrimaryButton('English', color: dark ? const Color(0xFF2A4A40) : kInk, onTap: () => onChoose(false)),
            const SizedBox(height: 20),
            Text(
              'পরে মেনু থেকে বদলানো যাবে · You can change it later',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
