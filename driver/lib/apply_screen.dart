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
      backgroundColor: kCard,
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
                leading: Icon(icon, color: kAccent),
                title: Text(label, style: TextStyle(fontSize: 16, color: kInk)),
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
      style: TextStyle(fontSize: 17, color: kInk),
      cursorColor: kAccent,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        labelStyle: TextStyle(color: kMuted),
        hintStyle: TextStyle(color: kMuted),
        filled: true,
        fillColor: kCard,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: kAccent, width: 1.5),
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
            Text(label, style: TextStyle(fontSize: 13, color: kMuted)),
            Text(value, style: TextStyle(fontSize: 17, color: kInk)),
          ],
        ),
      ),
    ),
  );

  Widget _docRow(String kind) {
    final done = _has(kind);
    final photo = _photos[kind];
    final color = done ? kAccent : kAmberInk;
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
                        color: kLine,
                        child: Icon(kind == 'photo' ? Icons.person_rounded : Icons.badge_rounded, color: kAccent),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(docName(kind), style: TextStyle(fontSize: 16, color: kInk)),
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
          Text(S.applyTitle, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk))
        else
          DarkHeader(S.applyTitle, onBack: () => sending ? null : setState(() => step = 1)),
        const SizedBox(height: 4),
        Text(step == 1 ? S.applyStep1 : S.applyStep2, style: TextStyle(fontSize: 14, color: kMuted)),
        const SizedBox(height: 16),
        if (r.status == DriverStatus.returned) ...[
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.returnedTitle, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kRed)),
                if (r.reason.isNotEmpty) Text(r.reason, style: TextStyle(fontSize: 16, color: kInk)),
                Text(S.returnedHint, style: TextStyle(fontSize: 14, color: kMuted)),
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
                Icon(Icons.info_rounded, size: 18, color: kAmberInk),
                const SizedBox(width: 8),
                Expanded(child: Text(S.ownBikeOnly, style: TextStyle(fontSize: 14, color: kAmberInk))),
              ],
            ),
          ),
          _field(_plate, S.plateLabel, hint: S.plateHint, key: const Key('plateField')),
          _field(_model, S.modelLabel, key: const Key('modelField')),
        ] else ...[
          for (final k in docKinds) _docRow(k),
          Row(
            children: [
              Icon(Icons.lock_rounded, size: 16, color: kMuted),
              const SizedBox(width: 6),
              Expanded(child: Text(S.docsPrivateNote, style: TextStyle(fontSize: 13, color: kMuted))),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (error != null) ...[
          Text(error!, style: TextStyle(fontSize: 15, color: kRed)),
          const SizedBox(height: 12),
        ],
        if (sending)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: kAccent)),
              const SizedBox(width: 12),
              Text(S.sendingDocs(_sent.length, _photos.length), style: TextStyle(fontSize: 15, color: kSoft)),
            ],
          )
        else
          PrimaryButton(step == 1 ? S.nextStep : S.submitApplication, onTap: step == 1 ? _next : _submit),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: sending ? null : d.logout,
          icon: Icon(Icons.logout, color: kMuted),
          label: Text(S.logout, style: TextStyle(fontSize: 16, color: kMuted)),
        ),
      ],
    );
  }
}
