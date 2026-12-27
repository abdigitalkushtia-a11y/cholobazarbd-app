import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ডাটাবেসের একটা ডকুমেন্ট ১ MB পর্যন্ত, তাই ছবি এর চেয়ে ছোট রাখতে হয়
const maxPhotoBytes = 700000;

/// কাগজের ছবি নেওয়া। ছবি ছোট করে নেয়, আর আবেদনের খসড়া ফোনে মনে রাখে:
/// কম মেমোরির ফোনে ক্যামেরা খুললে Android অ্যাপটা বন্ধ করে দিতে পারে, তখন আবার শুরু থেকে করতে না হয়।
class PhotoPicker {
  PhotoPicker(this._prefs, this._uid);
  final SharedPreferences _prefs;
  final String _uid;
  final _picker = ImagePicker();

  String _key(String name) => 'apply_${_uid}_$name';

  String draft(String field) => _prefs.getString(_key(field)) ?? '';
  void saveDraft(String field, String value) {
    _prefs.setString(_key(field), value);
  }

  Future<Uint8List?> pick(String kind, {required bool camera}) async {
    await _prefs.setString(_key('waiting'), kind);
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: kind == 'photo' ? CameraDevice.front : CameraDevice.rear,
      maxWidth: 1400,
      maxHeight: 1400,
      imageQuality: 65,
    );
    await _prefs.remove(_key('waiting'));
    if (file == null) return null;
    await _prefs.setString(_key('file_$kind'), file.path);
    return file.readAsBytes();
  }

  /// আগে নেওয়া ছবিগুলো ফিরিয়ে আনা
  Future<Map<String, Uint8List>> restore(List<String> kinds) async {
    final waiting = _prefs.getString(_key('waiting'));
    if (waiting != null) {
      try {
        final lost = (await _picker.retrieveLostData()).file;
        if (lost != null) await _prefs.setString(_key('file_$waiting'), lost.path);
      } catch (_) {}
      await _prefs.remove(_key('waiting'));
    }
    final out = <String, Uint8List>{};
    for (final k in kinds) {
      final path = _prefs.getString(_key('file_$k'));
      if (path == null) continue;
      try {
        out[k] = await XFile(path).readAsBytes();
      } catch (_) {
        await _prefs.remove(_key('file_$k')); // ফোন ফাইলটা মুছে ফেলেছে
      }
    }
    return out;
  }

  /// একটা ছবি আর লাগবে না
  Future<void> forget(String kind) async => _prefs.remove(_key('file_$kind'));

  /// জমা হয়ে গেলে খসড়া আর দরকার নেই
  Future<void> clear() async {
    for (final k in _prefs.getKeys().where((k) => k.startsWith('apply_${_uid}_')).toList()) {
      await _prefs.remove(k);
    }
  }
}
