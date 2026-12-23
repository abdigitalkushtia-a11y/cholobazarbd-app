import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'strings.dart';
import 'ui.dart';

/// ফোনের কল বা মেসেজের অ্যাপ খোলে ([sms] = মেসেজ)
Future<void> openPhone(BuildContext context, String phone, {bool sms = false}) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri(scheme: sms ? 'sms' : 'tel', path: phone), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) showDemoNote(context, S.callFailed);
}
