import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'strings.dart';

// লগইন (ধাপ ২, টেস্ট মোড)।
//
// এখন Firebase-এর ফ্রি প্ল্যান, তাই SMS যায় না। যাত্রী বা চালক ফোন নম্বর আর
// অ্যাডমিনের ঠিক করা ৬ অঙ্কের "টেস্ট কোড" দিয়ে ঢোকেন।
// ভেতরে ফোন নম্বর থেকে একটা লুকানো অ্যাকাউন্ট (Firebase Email/Password) তৈরি হয়,
// তাই একই নম্বরে পরে বা অন্য ফোনে ঢুকলেও আগের অ্যাকাউন্টই খোলে।
//
// সীমাবদ্ধতা: নম্বরটা সত্যিই সেই মানুষের কি না SMS ছাড়া যাচাই হয় না।
// তাই এটা শুধু পরিচিতদের নিয়ে টেস্টের জন্য। সবার জন্য খোলার আগে আসল OTP বসবে।

/// প্রোফাইল: নাম আর ফোন নম্বর
class Profile {
  const Profile({required this.uid, required this.name, required this.phone});
  final String uid;
  final String name;

  /// ১১ অঙ্কের নম্বর, যেমন 01712345678
  final String phone;

  /// দেখানোর জন্য: +880 1712-345678
  String get phoneShown => phone.length == 11 ? '+880 ${phone.substring(1, 5)}-${phone.substring(5)}' : phone;
}

/// চালকের অনুমোদনের অবস্থা
enum DriverStatus { loading, none, pending, approved }

/// লগইনের সময় কী সমস্যা হলো
enum LoginProblem { badCode, network, notEnabled, failed }

class LoginError implements Exception {
  const LoginError(this.problem);
  final LoginProblem problem;

  String get message => switch (problem) {
    LoginProblem.badCode => S.loginBadCode,
    LoginProblem.network => S.loginNoNetwork,
    LoginProblem.notEnabled => S.loginNotEnabled,
    LoginProblem.failed => S.loginFailed,
  };
}

/// ব্যবহারকারীর লেখা নম্বর থেকে ১১ অঙ্কের নম্বর বানায় (বাংলা সংখ্যাও চলে)।
/// ঠিক না হলে null।
String? normalizePhone(String input) {
  var s = toAsciiDigits(input).replaceAll(RegExp(r'[\s\-()]'), '');
  if (s.startsWith('+')) s = s.substring(1);
  if (s.startsWith('880')) s = s.substring(2);
  if (!s.startsWith('0')) s = '0$s';
  return RegExp(r'^01[3-9]\d{8}$').hasMatch(s) ? s : null;
}

/// টেস্ট কোড ঠিক আকারের কি না (৬ অঙ্ক)
String? normalizeCode(String input) {
  final s = toAsciiDigits(input).trim();
  return RegExp(r'^\d{6}$').hasMatch(s) ? s : null;
}

/// লগইনের কাজ। আসল অ্যাপে Firebase, পরীক্ষায় আর Firebase ছাড়া ডেমোতে [DemoAuthService]।
abstract class AuthService {
  /// Firebase থাকলে আসলটা, না থাকলে ডেমো
  factory AuthService.auto() => Firebase.apps.isNotEmpty ? FirebaseAuthService() : DemoAuthService();

  /// লগইন করা থাকলে তার আইডি
  String? get uid;

  /// লগইন করা থাকলে তার ফোন নম্বর
  String? get phone;

  /// অ্যাপ খোলার সময়: আগে লগইন করা থাকলে প্রোফাইল ফেরত দেয়।
  /// লগইন আছে কিন্তু নাম দেওয়া হয়নি, বা লগইন নেই: null।
  Future<Profile?> restore();

  /// নম্বর আর টেস্ট কোড দিয়ে ঢোকা। পুরোনো নম্বর হলে প্রোফাইল, নতুন হলে null (নাম চাইতে হবে)।
  Future<Profile?> signIn(String phone, String code);

  /// নতুন অ্যাকাউন্টের নাম জমা
  Future<Profile> createProfile(String name);

  /// চালক হিসেবে আবেদন (অ্যাডমিনের অনুমোদনের অপেক্ষায় থাকবে)
  Future<void> registerDriver(Profile p);

  /// চালকের অনুমোদনের অবস্থা, বদলালে সাথে সাথে জানায়
  Stream<DriverStatus> driverStatus();

  Future<void> signOut();
}

/// আসল লগইন: Firebase Auth + Firestore
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  static const _emailDomain = 'phone.cholobazarbd.app';

  /// লুকানো পাসওয়ার্ডের গোপন অংশ। কোডে থাকে না: GitHub Actions বানানোর সময়
  /// LOGIN_PEPPER Secret থেকে ঢোকায়। (টেস্ট মোডের জন্য, আসল OTP এলে বাদ যাবে)
  static const _pepper = String.fromEnvironment('LOGIN_PEPPER', defaultValue: 'cholobazarbd-dev');

  String _email(String phone) => '$phone@$_emailDomain';
  String _password(String phone) => 'cb:$_pepper:$phone';

  @override
  String? get uid => _auth.currentUser?.uid;

  @override
  String? get phone {
    final email = _auth.currentUser?.email;
    if (email == null || !email.endsWith('@$_emailDomain')) return null;
    return email.split('@').first;
  }

  Future<Profile?> _loadProfile(String uid) async {
    final doc = await _db.doc('users/$uid').get().timeout(const Duration(seconds: 12));
    final data = doc.data();
    if (data == null) return null;
    return Profile(uid: uid, name: (data['name'] as String?) ?? '', phone: (data['phone'] as String?) ?? phone ?? '');
  }

  @override
  Future<Profile?> restore() async {
    final user = await _auth.authStateChanges().first;
    if (user == null) return null;
    try {
      return await _loadProfile(user.uid);
    } catch (_) {
      // ইন্টারনেট নেই: লগইন তো আছে, তাই আগের মতোই ঢুকতে দাও
      return Profile(uid: user.uid, name: '', phone: phone ?? '');
    }
  }

  @override
  Future<Profile?> signIn(String phone, String code) async {
    try {
      // ১. টেস্ট কোড ঠিক কি না: অ্যাডমিন যে কোড রেখেছেন, শুধু সেই নামের ডকুমেন্ট আছে
      final codeDoc = await _db
          .doc('loginCodes/$code')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      if (!codeDoc.exists) throw const LoginError(LoginProblem.badCode);

      // ২. নতুন নম্বর হলে অ্যাকাউন্ট তৈরি, পুরোনো হলে ঢোকা
      UserCredential cred;
      try {
        cred = await _auth.createUserWithEmailAndPassword(email: _email(phone), password: _password(phone));
      } on FirebaseAuthException catch (e) {
        if (e.code != 'email-already-in-use') rethrow;
        cred = await _auth.signInWithEmailAndPassword(email: _email(phone), password: _password(phone));
      }

      // ৩. আগে নাম দেওয়া থাকলে সোজা ঢুকবে
      return await _loadProfile(cred.user!.uid);
    } on LoginError {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw LoginError(switch (e.code) {
        'network-request-failed' => LoginProblem.network,
        'operation-not-allowed' => LoginProblem.notEnabled,
        _ => LoginProblem.failed,
      });
    } on FirebaseException catch (e) {
      throw LoginError(e.code == 'unavailable' ? LoginProblem.network : LoginProblem.failed);
    } on TimeoutException {
      throw const LoginError(LoginProblem.network);
    }
  }

  @override
  Future<Profile> createProfile(String name) async {
    final id = uid, ph = phone;
    if (id == null || ph == null) throw const LoginError(LoginProblem.failed);
    try {
      await _db.doc('users/$id').set({
        'name': name,
        'phone': ph,
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const LoginError(LoginProblem.failed);
    }
    return Profile(uid: id, name: name, phone: ph);
  }

  @override
  Future<void> registerDriver(Profile p) async {
    final id = uid;
    if (id == null) return;
    final ref = _db.doc('drivers/$id');
    if ((await ref.get()).exists) return;
    await ref.set({
      'name': p.name,
      'phone': p.phone,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<DriverStatus> driverStatus() {
    final id = uid;
    if (id == null) return Stream.value(DriverStatus.none);
    return _db.doc('drivers/$id').snapshots().map((s) {
      final status = s.data()?['status'];
      if (!s.exists) return DriverStatus.none;
      return status == 'approved' ? DriverStatus.approved : DriverStatus.pending;
    });
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

/// Firebase ছাড়া ডেমো আর পরীক্ষার জন্য: সব তথ্য ফোনের মেমোরিতে। টেস্ট কোড 123456।
class DemoAuthService implements AuthService {
  DemoAuthService({Profile? signedInAs, this.driverApproved = true}) : _me = signedInAs {
    if (signedInAs != null) _profiles[signedInAs.phone] = signedInAs;
  }

  static const demoCode = '123456';

  /// ডেমোতে চালক নিজে থেকেই অনুমোদিত কি না
  bool driverApproved;

  final Map<String, Profile> _profiles = {};
  final _status = StreamController<DriverStatus>.broadcast();
  Profile? _me;
  String? _pendingPhone;
  bool _isDriver = false;

  @override
  String? get uid => _me?.uid ?? (_pendingPhone == null ? null : 'demo-$_pendingPhone');

  @override
  String? get phone => _me?.phone ?? _pendingPhone;

  @override
  Future<Profile?> restore() async => _me;

  @override
  Future<Profile?> signIn(String phone, String code) async {
    if (code != demoCode) throw const LoginError(LoginProblem.badCode);
    _pendingPhone = phone;
    _me = _profiles[phone];
    return _me;
  }

  @override
  Future<Profile> createProfile(String name) async {
    final p = Profile(uid: 'demo-$_pendingPhone', name: name, phone: _pendingPhone ?? '');
    _profiles[p.phone] = p;
    _me = p;
    return p;
  }

  @override
  Future<void> registerDriver(Profile p) async {
    _isDriver = true;
    _status.add(driverApproved ? DriverStatus.approved : DriverStatus.pending);
  }

  /// ডেমো/পরীক্ষায় অ্যাডমিনের অনুমোদন দেওয়ার মতো
  void approveDriver() {
    driverApproved = true;
    _status.add(DriverStatus.approved);
  }

  @override
  Stream<DriverStatus> driverStatus() async* {
    if (_me == null) {
      yield DriverStatus.none;
      return;
    }
    yield driverApproved
        ? DriverStatus.approved
        : (_isDriver ? DriverStatus.pending : DriverStatus.none);
    yield* _status.stream;
  }

  @override
  Future<void> signOut() async {
    _me = null;
    _pendingPhone = null;
  }
}
