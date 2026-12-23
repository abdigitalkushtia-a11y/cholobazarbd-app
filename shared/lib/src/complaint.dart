import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'strings.dart';
import 'ui.dart';

// রাইড শেষে অভিযোগ: complaints/{রাইড}_{rider বা driver}। একজন একটা রাইডে একবারই পারেন, দেখেন শুধু অ্যাডমিন।

/// এই নামগুলো অ্যাডমিন প্যানেলেও আছে (admin/lib/admin_complaints.dart)
const riderComplaints = ['overcharge', 'behaviour', 'unsafe', 'lostItem', 'other'];
const driverComplaints = ['notPaid', 'behaviour', 'wrongPlace', 'lostItem', 'other'];

/// এই রাইড নিয়ে আগেই অভিযোগ করা হয়েছে
class AlreadyComplained implements Exception {}

Future<void> saveComplaint(
  FirebaseFirestore db, {
  required String rideId,
  required bool byDriver,
  required String uid,
  required String kind,
  required String text,
}) async {
  final by = byDriver ? 'driver' : 'rider';
  try {
    await db.runTransaction((tx) async {
      tx.set(db.doc('complaints/${rideId}_$by'), {
        'rideId': rideId,
        'by': by,
        'uid': uid,
        'kind': kind,
        'text': text,
        'status': 'new',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }, timeout: const Duration(seconds: 15));
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') throw AlreadyComplained();
    rethrow;
  }
}

/// "অভিযোগ জানান" বাটন, চাপলে নিচ থেকে ফর্ম ওঠে
class ComplaintButton extends StatefulWidget {
  const ComplaintButton({super.key, required this.byDriver, required this.send, this.color = kMuted});
  final bool byDriver;
  final Color color;
  final Future<void> Function(String kind, String text) send;

  @override
  State<ComplaintButton> createState() => _ComplaintButtonState();
}

class _ComplaintButtonState extends State<ComplaintButton> {
  /// জানানোর পর বাটনের জায়গায় এই লেখা, যাতে নিচের বড় বাটন ঢাকা না পড়ে
  String? sent;

  Future<void> _open() async {
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _ComplaintSheet(byDriver: widget.byDriver, send: widget.send),
    );
    if (note != null && mounted) setState(() => sent = note);
  }

  @override
  Widget build(BuildContext context) => sent != null
      ? Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            sent!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: widget.color),
          ),
        )
      : TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: widget.color, minimumSize: const Size(0, 48)),
          onPressed: _open,
          icon: const Icon(Icons.flag_outlined, size: 20),
          label: Text(S.complain, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        );
}

class _ComplaintSheet extends StatefulWidget {
  const _ComplaintSheet({required this.byDriver, required this.send});
  final bool byDriver;
  final Future<void> Function(String kind, String text) send;

  @override
  State<_ComplaintSheet> createState() => _ComplaintSheetState();
}

class _ComplaintSheetState extends State<_ComplaintSheet> {
  final _text = TextEditingController();
  String? kind, problem;
  bool busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (kind == null || (kind == 'other' && text.isEmpty)) {
      setState(() => problem = kind == null ? S.complaintPick : S.complaintWrite);
      return;
    }
    setState(() {
      busy = true;
      problem = null;
    });
    try {
      await widget.send(kind!, text);
      if (mounted) Navigator.pop(context, S.complaintSent);
    } on AlreadyComplained {
      if (mounted) Navigator.pop(context, S.complaintAlready);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          problem = S.actionFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.complaintTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in widget.byDriver ? driverComplaints : riderComplaints)
                  ChoiceChip(
                    label: Text(S.complaintKind(k)),
                    selected: k == kind,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: kGreenLight,
                    labelStyle: TextStyle(
                      fontFamily: kFont,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: k == kind ? kGreen : kInk,
                    ),
                    onSelected: (_) => setState(() {
                      kind = k;
                      problem = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(fontSize: 16, color: kInk),
              decoration: InputDecoration(
                hintText: S.complaintHint,
                hintStyle: const TextStyle(fontSize: 15, color: kMuted),
                counterStyle: const TextStyle(color: kMuted),
                filled: true,
                fillColor: const Color(0xFFF4F6F3),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            if (problem != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(problem!, style: const TextStyle(fontSize: 14, color: kRed)),
              ),
            const SizedBox(height: 4),
            busy
                ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(color: kGreen)))
                : PrimaryButton(S.complaintSend, onTap: _send),
          ],
        ),
      ),
    );
  }
}
