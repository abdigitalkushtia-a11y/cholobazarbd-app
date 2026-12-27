import 'package:flutter/services.dart';

/// দোকানে নতুন অর্ডার এলে ফোনের নোটিফিকেশনের শব্দ আর কাঁপুনি, আর দোকান খোলা থাকলে পর্দা জ্বালিয়ে রাখা।
/// Android-এর দিকটা MainActivity.kt-এ। অ্যাপ বন্ধ থাকলে কাজ করে না।
const _channel = MethodChannel('cholobazarbd/shop');

Future<void> ringShop() async {
  try {
    HapticFeedback.vibrate();
    await _channel.invokeMethod<void>('ring');
  } catch (_) {
    // শব্দ না হলেও অর্ডারটা পর্দায় থাকে
  }
}

Future<void> keepAwake(bool on) async {
  try {
    await _channel.invokeMethod<void>('awake', on);
  } catch (_) {}
}
