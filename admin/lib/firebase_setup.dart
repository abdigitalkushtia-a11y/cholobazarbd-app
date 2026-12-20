import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

// অ্যাডমিন প্যানেলের Firebase সেটিং।
// এগুলো কোডে বা GitHub-এ লেখা থাকে না। GitHub Actions বানানোর সময়
// FIREBASE_WEB_CONFIG Secret থেকে --dart-define দিয়ে ঢুকিয়ে দেয়।

const _apiKey = String.fromEnvironment('apiKey');
const _appId = String.fromEnvironment('appId');
const _senderId = String.fromEnvironment('messagingSenderId');
const _projectId = String.fromEnvironment('projectId');
const _authDomain = String.fromEnvironment('authDomain');
const _storageBucket = String.fromEnvironment('storageBucket');
const _databaseURL = String.fromEnvironment('databaseURL');

/// Firebase সংযোগের অবস্থা
enum FirebaseStatus { notConfigured, connected, failed }

/// Firebase চালু করে সংযোগ পরীক্ষা করে।
Future<FirebaseStatus> connectFirebase() async {
  if (_apiKey.isEmpty || _projectId.isEmpty) return FirebaseStatus.notConfigured;
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        authDomain: _authDomain == '' ? null : _authDomain,
        storageBucket: _storageBucket == '' ? null : _storageBucket,
        databaseURL: _databaseURL == '' ? null : _databaseURL,
      ),
    );
    // সার্ভারে একটা পড়ার অনুরোধ পাঠাই। এখনো লগইন নেই, তাই কড়া নিয়ম অনুযায়ী
    // সার্ভার "অনুমতি নেই" বলবে। এই উত্তর আসা মানেই সার্ভারের সাথে সংযোগ ঠিক আছে।
    await FirebaseFirestore.instance
        .doc('settings/fare')
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return FirebaseStatus.connected;
  } on FirebaseException catch (e) {
    return e.code == 'permission-denied' ? FirebaseStatus.connected : FirebaseStatus.failed;
  } catch (_) {
    return FirebaseStatus.failed;
  }
}
