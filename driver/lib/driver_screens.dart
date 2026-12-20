import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'driver_state.dart';

const _darkLabel = TextStyle(fontSize: 14, color: Color(0xFFA9B8B2));
const _softWhite = Color(0xFFD3DDD9);

/// ১. চালকের হোম: অনলাইন/অফলাইন, আজকের আয়, নতুন রিকোয়েস্ট
class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen(this.d, {super.key});
  final DriverState d;

  @override
  Widget build(BuildContext context) {
    final showRequest = d.online && d.hasRequest;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(S.driverAppName, style: _darkLabel),
                Text(S.driverName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ),
            // ভাষা বদলানোর বাটন
            IconButton(
              tooltip: S.changeLanguage,
              style: IconButton.styleFrom(backgroundColor: kDarkCard, minimumSize: const Size(44, 44)),
              onPressed: () => d.go(DriverScreenId.language),
              icon: const Icon(Icons.translate, color: _softWhite),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: d.online ? const Color(0xFF1E8F6E) : kMuted,
                minimumSize: const Size(0, 44),
              ),
              onPressed: d.toggleOnline,
              child: Text(d.online ? S.online : S.offline,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _Stat(S.todayEarnings, taka(d.earnings))),
          const SizedBox(width: 10),
          Expanded(child: _Stat(S.todayRides, S.rideCount(d.ridesToday))),
        ]),
        const SizedBox(height: 16),
        const SizedBox(
          height: 200,
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            child: DemoMap(dark: true),
          ),
        ),
        const SizedBox(height: 16),
        if (showRequest)
          _RequestCard(d)
        else
          CardBox(
            color: kDarkCard,
            child: Column(children: [
              Text(
                  !d.online
                      ? S.offlineNote
                      : d.requestMissed
                          ? S.missedNote
                          : S.waitingNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: _softWhite)),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2A4A40), minimumSize: const Size(0, 44)),
                onPressed: d.showNewRequest,
                child: Text(S.showRequestDemo),
              ),
            ]),
          ),
      ],
    );
  }
}

/// নতুন রিকোয়েস্টের কার্ড, ১৫ সেকেন্ডের উল্টো গণনাসহ
class _RequestCard extends StatefulWidget {
  const _RequestCard(this.d);
  final DriverState d;

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  int left = requestSeconds;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left <= 1) {
        timer?.cancel();
        widget.d.missRequest();
      } else {
        setState(() => left--);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final urgent = left <= 5;
    return CardBox(
      padding: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(S.newRequest,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kGreen)),
            ),
            Text(S.seconds(left),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: urgent ? kRed : kInk)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: left / requestSeconds,
              minHeight: 6,
              color: urgent ? kRed : kGreen,
              backgroundColor: kGreenLight,
            ),
          ),
          const SizedBox(height: 10),
          Text(S.requestFare, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 6),
          Text(S.requestRoute, style: const TextStyle(fontSize: 15, color: kInk)),
          Text(S.requestDistance, style: const TextStyle(fontSize: 13, color: kMuted)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: d.rejectRequest,
                  child: Text(S.reject,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: PrimaryButton(S.accept, onTap: d.acceptRequest)),
          ]),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      color: kDarkCard,
      padding: 14,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFFA9B8B2))),
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
      ]),
    );
  }
}

/// ২. চলমান রাইড: যাত্রীর কাছে যাওয়া, পিন দিয়ে শুরু, রাইড শেষ
class DriverTripScreen extends StatefulWidget {
  const DriverTripScreen(this.d, {super.key});
  final DriverState d;

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  final pin = TextEditingController();

  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  void _next() {
    final d = widget.d;
    // যাত্রীর পিন না মিললে রাইড শুরু হবে না
    if (d.tripStep == 0 && toAsciiDigits(pin.text.trim()) != demoPin) {
      showDemoNote(context, S.pinMismatch(demoPin));
      return;
    }
    pin.clear();
    FocusScope.of(context).unfocus();
    d.tripNext();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final pickup = d.tripStep == 0;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          // কিবোর্ড খুললেও স্ক্রিন কাটবে না, সরিয়ে দেখা যাবে
          constraints: BoxConstraints(minHeight: box.maxHeight - 40),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.driverAppName, style: _darkLabel),
                Text(pickup ? S.goingToPassenger : S.rideInProgress,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
                Text(pickup ? S.pickupInfo : S.destinationInfo, style: const TextStyle(fontSize: 15, color: _softWhite)),
                const SizedBox(height: 16),
                const SizedBox(
                  height: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    child: DemoMap(dark: true, showRoute: true),
                  ),
                ),
                const SizedBox(height: 16),
                CardBox(
                  color: kDarkCard,
                  child: Row(children: [
                    Expanded(child: Text(S.passenger, style: const TextStyle(fontSize: 16, color: Colors.white))),
                    Text(S.tripFare,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                  ]),
                ),
                const SizedBox(height: 16),
                if (pickup) ...[
                  Text(S.enterPin, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    style: const TextStyle(fontSize: 20, letterSpacing: 4),
                    decoration: InputDecoration(
                      hintText: S.pinHint,
                      filled: true,
                      fillColor: Colors.white,
                      counterText: '',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
                const Spacer(),
                const SizedBox(height: 16),
                PrimaryButton(pickup ? S.startWithPin : S.endRide, color: const Color(0xFF1E8F6E), onTap: _next),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
