import 'dart:typed_data';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:flutter/material.dart';

import 'driver_screens.dart';
import 'driver_service.dart';
import 'driver_state.dart';

/// চালকের আবেদন: ১. বাইকের তথ্য, ২. কাগজের ছবি। ফেরত এলে কারণটা ওপরে দেখায়।
class ApplyScreen extends StatefulWidget {
  const ApplyScreen(this.d, {super.key});
  final DriverState d;

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  DriverState get d => widget.d;
  late final _plate = TextEditingController(text: _first(d.picker.draft('plate'), d.record.plate));
  late final _model = TextEditingController(text: _first(d.picker.draft('model'), d.record.model));
  final _photos = <String, Uint8List>{};

  /// এই পাতা থেকে যেগুলো সার্ভারে পৌঁছে গেছে: আবার চেষ্টা করলে সেগুলো বাদ
  final _sent = <String>{};
  int step = 1;
  bool sending = false;
  String? error;

  static String _first(String a, String b) => a.isNotEmpty ? a : b;

  @override
  void initState() {
    super.initState();
    d.picker.restore(docKinds).then((found) {
      if (mounted && found.isNotEmpty) {
        setState(() {
          for (final e in found.entries) {
            _photos.putIfAbsent(e.key, () => e.value);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _plate.dispose();
    _model.dispose();
    super.dispose();
  }

  bool _has(String kind) => _photos.containsKey(kind) || d.record.docs.contains(kind);

  void _next() {
    final plate = _plate.text.trim(), model = _model.text.trim();
    final problem = plate.length < 5
        ? S.plateMissing
        : model.length < 2
        ? S.modelMissing
        : null;
    if (problem == null) {
      d.picker
        ..saveDraft('plate', plate)
        ..saveDraft('model', model);
    }
    setState(() {
      error = problem;
      if (problem == null) step = 2;
    });
  }

  Future<void> _pick(String kind) async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: kDarkCard,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, value) in [
              (Icons.photo_camera_rounded, S.fromCamera, true),
              (Icons.photo_library_rounded, S.fromGallery, false),
            ])
              ListTile(
                minTileHeight: 60,
                leading: Icon(icon, color: kMint),
                title: Text(label, style: const TextStyle(fontSize: 16, color: Colors.white)),
                onTap: () => Navigator.pop(ctx, value),
              ),
          ],
        ),
      ),
    );
    if (camera == null) return;
    String? problem;
    try {
      final bytes = await d.picker.pick(kind, camera: camera);
      if (bytes != null && bytes.length > maxPhotoBytes) {
        problem = S.photoTooBig;
      } else if (bytes != null) {
        _photos[kind] = bytes;
        _sent.remove(kind);
      }
    } catch (_) {
      problem = S.photoFailed;
    }
    if (mounted) setState(() => error = problem);
  }

  Future<void> _submit() async {
    if (!docKinds.every(_has)) {
      setState(() => error = S.docsMissing);
      return;
    }
    setState(() {
      sending = true;
      error = null;
    });
    try {
      // একটা একটা করে পাঠানো: ধীর নেটে মাঝপথে থামলেও আগেরগুলো থেকে যায়
      for (final e in _photos.entries.toList()) {
        if (_sent.contains(e.key)) continue;
        await d.service.sendDoc(e.key, e.value);
        _sent.add(e.key);
        if (mounted) setState(() {});
      }
      await d.service.apply(d.profile!, plate: _plate.text.trim(), model: _model.text.trim());
      await d.picker.clear();
    } catch (_) {
      error = S.submitFailed;
    }
    if (mounted) setState(() => sending = false);
  }

  Widget _field(TextEditingController c, String label, {String? hint, Key? key, int max = 40}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: key,
      controller: c,
      maxLength: max,
      style: const TextStyle(fontSize: 17, color: Colors.white),
      cursorColor: kMint,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        labelStyle: const TextStyle(color: kDarkMuted),
        hintStyle: const TextStyle(color: kDarkMuted),
        filled: true,
        fillColor: kDarkCard,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kMint, width: 1.5),
        ),
      ),
    ),
  );

  Widget _known(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SizedBox(
      width: double.infinity,
      child: DarkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: kDarkMuted)),
            Text(value, style: const TextStyle(fontSize: 17, color: Colors.white)),
          ],
        ),
      ),
    ),
  );

  Widget _docRow(String kind) {
    final done = _has(kind);
    final photo = _photos[kind];
    final color = done ? kMint : const Color(0xFFFFD98A);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DarkCard(
        onTap: sending ? null : () => _pick(kind),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 56,
                height: 44,
                child: photo != null
                    ? Image.memory(photo, fit: BoxFit.cover, cacheWidth: 170)
                    : ColoredBox(
                        color: kDarkLine,
                        child: Icon(kind == 'photo' ? Icons.person_rounded : Icons.badge_rounded, color: kMint),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(docName(kind), style: const TextStyle(fontSize: 16, color: Colors.white)),
                  Text(done ? S.docGiven : S.docTake, style: TextStyle(fontSize: 14, color: color)),
                ],
              ),
            ),
            Icon(done ? Icons.check_circle_rounded : Icons.photo_camera_rounded, color: color),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = d.record;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (step == 1)
          Text(S.applyTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white))
        else
          DarkHeader(S.applyTitle, onBack: () => sending ? null : setState(() => step = 1)),
        const SizedBox(height: 4),
        Text(step == 1 ? S.applyStep1 : S.applyStep2, style: const TextStyle(fontSize: 14, color: kDarkMuted)),
        const SizedBox(height: 16),
        if (r.status == DriverStatus.returned) ...[
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.returnedTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kSoftRed)),
                if (r.reason.isNotEmpty) Text(r.reason, style: const TextStyle(fontSize: 16, color: Colors.white)),
                Text(S.returnedHint, style: const TextStyle(fontSize: 14, color: kDarkMuted)),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (step == 1) ...[
          _known(S.nameWord, d.displayName),
          _known(S.phoneFromLogin, digits(d.profile?.phoneShown ?? '')),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_rounded, size: 18, color: Color(0xFFFFD98A)),
                const SizedBox(width: 8),
                Expanded(child: Text(S.ownBikeOnly, style: const TextStyle(fontSize: 14, color: Color(0xFFFFD98A)))),
              ],
            ),
          ),
          _field(_plate, S.plateLabel, hint: S.plateHint, key: const Key('plateField')),
          _field(_model, S.modelLabel, key: const Key('modelField')),
        ] else ...[
          for (final k in docKinds) _docRow(k),
          Row(
            children: [
              const Icon(Icons.lock_rounded, size: 16, color: kDarkMuted),
              const SizedBox(width: 6),
              Expanded(child: Text(S.docsPrivateNote, style: const TextStyle(fontSize: 13, color: kDarkMuted))),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (error != null) ...[
          Text(error!, style: const TextStyle(fontSize: 15, color: kSoftRed)),
          const SizedBox(height: 12),
        ],
        if (sending)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: kMint)),
              const SizedBox(width: 12),
              Text(S.sendingDocs(_sent.length, _photos.length), style: const TextStyle(fontSize: 15, color: kSoftWhite)),
            ],
          )
        else
          PrimaryButton(step == 1 ? S.nextStep : S.submitApplication, onTap: step == 1 ? _next : _submit),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: sending ? null : d.logout,
          icon: const Icon(Icons.logout, color: kDarkMuted),
          label: Text(S.logout, style: const TextStyle(fontSize: 16, color: kDarkMuted)),
        ),
      ],
    );
  }
}
