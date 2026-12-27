import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';
import 'package:url_launcher/url_launcher.dart';

import 'driver_state.dart';

// চালকের গাঢ় থিমের রং
const kSoftWhite = Color(0xFFD3DDD9);
const kDarkMuted = Color(0xFFA9B8B2);
const kMint = Color(0xFF7FD3B5);
const kDarkLine = Color(0xFF2A4A40);
const kGo = Color(0xFF1E8F6E);
const kAmber = Color(0xFFE0A100);
const kSoftRed = Color(0xFFF09595);

/// গাঢ় কার্ড
class DarkCard extends StatelessWidget {
  const DarkCard({super.key, required this.child, this.padding = 14, this.onTap});
  final Widget child;
  final double padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kDarkCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}

/// Google Maps খুলে রাস্তা দেখায় (জায়গার নাম দিয়ে খোঁজে, কোনো খরচ নেই)
Future<void> openMapsTo(BuildContext context, String place, {LatLng? at}) async {
  final url = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': at == null ? '$place, Kushtia' : '${at.latitude},${at.longitude}',
  });
  var ok = false;
  try {
    ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) showDemoNote(context, S.mapsFailed);
}

class MapsButton extends StatelessWidget {
  const MapsButton(this.place, {super.key, this.at});
  final String place;

  /// আসল রাইডে ঠিক জায়গাটা
  final LatLng? at;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: kMint,
          side: const BorderSide(color: kDarkLine, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: () => openMapsTo(context, place, at: at),
        icon: const Icon(Icons.navigation_rounded, size: 20),
        label: Text(S.openMaps, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// ওপরে পেছনে যাওয়ার বাটন আর শিরোনাম (আয়, ইতিহাস ইত্যাদি পাতায়)
class DarkHeader extends StatelessWidget {
  const DarkHeader(this.title, {super.key, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: S.back,
          style: IconButton.styleFrom(backgroundColor: kDarkCard, minimumSize: const Size(44, 44)),
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded, color: kSoftWhite),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// ছোট গোল অক্ষর-ছবি
class Initial extends StatelessWidget {
  const Initial(this.letter, {super.key, this.radius = 22});
  final String letter;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: kDarkLine,
      child: Text(
        letter,
        style: TextStyle(fontSize: radius * 0.8, fontWeight: FontWeight.w700, color: kMint),
      ),
    );
  }
}

/// ১. চালকের হোম: অনলাইন/অফলাইন, আয়, কমিশন, মেনু, নতুন রিকোয়েস্ট
class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen(this.d, {super.key});
  final DriverState d;

  @override
  Widget build(BuildContext context) {
    final showRequest = d.online && d.hasRequest;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // নাম আর ভাষা বাটন
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.driverAppName, style: const TextStyle(fontSize: 13, color: kDarkMuted)),
                  Text(
                    d.displayName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: S.changeLanguage,
              style: IconButton.styleFrom(backgroundColor: kDarkCard, minimumSize: const Size(44, 44)),
              onPressed: () => d.go(DriverScreenId.language),
              icon: const Icon(Icons.translate, color: kSoftWhite),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // অনলাইন/অফলাইন সুইচ
        DarkCard(
          onTap: d.toggleOnline,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.goingOnline
                          ? S.goingOnline
                          : d.online
                          ? S.online
                          : S.offline,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: d.online ? kMint : kSoftWhite),
                    ),
                    Text(
                      d.live
                          ? (d.online ? S.liveOnlineHint : S.liveOfflineHint)
                          : (d.online ? S.onlineHint : S.offlineHint),
                      style: const TextStyle(fontSize: 13, color: kDarkMuted),
                    ),
                  ],
                ),
              ),
              Switch(
                value: d.online,
                onChanged: (_) => d.toggleOnline(),
                activeThumbColor: Colors.white,
                activeTrackColor: kGo,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (d.onlineNote != null) ...[
          DarkCard(
            onTap: d.fixOnline,
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: kSoftRed),
                const SizedBox(width: 10),
                Expanded(child: Text(d.onlineNote!, style: const TextStyle(fontSize: 15, color: kSoftRed))),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // পাওনা সীমায় পৌঁছালে: কেন অনলাইন হওয়া যাচ্ছে না
        if (d.blocked) ...[
          DarkCard(
            onTap: () => d.go(DriverScreenId.commission),
            child: Row(
              children: [
                const Icon(Icons.lock_rounded, color: kSoftRed),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.blockedTitle,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kSoftRed),
                      ),
                      Text(S.blockedText, style: const TextStyle(fontSize: 14, color: kSoftWhite)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // আজকের আয় আর রাইড (চাপলে বিস্তারিত পাতা)
        Row(
          children: [
            Expanded(child: _Stat(S.todayEarnings, taka(d.earnings), () => d.go(DriverScreenId.earnings))),
            const SizedBox(width: 10),
            Expanded(child: _Stat(S.todayRides, S.rideCount(d.ridesToday), () => d.go(DriverScreenId.history))),
          ],
        ),
        const SizedBox(height: 10),

        // কমিশন পাওনা (চাপলে কমিশনের পাতা)
        CommissionCard(d, onTap: () => d.go(DriverScreenId.commission)),
        const SizedBox(height: 10),

        // মেনু
        Row(
          children: [
            _MenuTile(Icons.account_balance_wallet_rounded, S.menuEarnings, () => d.go(DriverScreenId.earnings)),
            _MenuTile(Icons.history_rounded, S.menuHistory, () => d.go(DriverScreenId.history)),
            _MenuTile(Icons.campaign_rounded, S.menuNotices, () => d.go(DriverScreenId.notices)),
            _MenuTile(Icons.person_rounded, S.menuProfile, () => d.go(DriverScreenId.profile)),
          ],
        ),
        const SizedBox(height: 14),

        if (showRequest)
          // নতুন রিকোয়েস্টে ঘড়ি আবার ১৫ থেকে শুরু
          _RequestCard(d, key: ValueKey('${d.offer?.id} ${d.offer?.offerAt}'))
        else ...[
          SizedBox(
            height: d.live ? 230 : 170,
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              child: d.live
                  ? LiveMap(tiles: d.geo.live, center: d.me, me: d.online ? d.me : null)
                  : const DemoMap(dark: true),
            ),
          ),
          const SizedBox(height: 12),
          DarkCard(
            child: Column(
              children: [
                Text(
                  !d.online
                      ? S.offlineNote
                      : d.homeNote != null
                      ? d.homeNote!
                      : d.lastRideCancelled
                      ? S.noShowDone
                      : d.requestMissed
                      ? S.missedNote
                      : S.waitingNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: kSoftWhite),
                ),
                if (!d.live) ...[
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kDarkLine, minimumSize: const Size(0, 44)),
                    onPressed: d.showNewRequest,
                    child: Text(S.showRequestDemo),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.onTap);
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DarkCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: kDarkMuted)),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// কমিশন পাওনা আর সীমার দাগ। সীমার কাছে গেলে দাগ লাল হয়।
class CommissionCard extends StatelessWidget {
  const CommissionCard(this.d, {super.key, this.onTap});
  final DriverState d;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final part = (d.commissionDue / d.commissionLimit).clamp(0.0, 1.0);
    return DarkCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  d.commissionDue < 0 ? S.commissionCredit : S.commissionDue,
                  style: const TextStyle(fontSize: 13, color: kDarkMuted),
                ),
              ),
              Text(S.limitOf(d.commissionLimit), style: const TextStyle(fontSize: 13, color: kDarkMuted)),
            ],
          ),
          Text(
            taka(d.commissionDue.abs()),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: part,
              minHeight: 6,
              color: part > 0.8 ? const Color(0xFFE57368) : kAmber,
              backgroundColor: kDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: DarkCard(
          padding: 10,
          onTap: onTap,
          child: Column(
            children: [
              Icon(icon, color: kMint, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kSoftWhite),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// নতুন রিকোয়েস্ট: বড় গোল ঘড়িতে ১৫ সেকেন্ড উল্টো গোনা
class _RequestCard extends StatefulWidget {
  const _RequestCard(this.d, {super.key});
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
    HapticFeedback.vibrate();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left <= 1) {
        timer?.cancel();
        widget.d.missRequest();
      } else {
        setState(() => left--);
        if (left.isEven) HapticFeedback.vibrate();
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
    final ring = left <= 5 ? const Color(0xFFE57368) : kMint;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kDarkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kGo, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            d.parcel == null ? S.newRequest : S.newParcel,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 12),

          // গোল ঘড়ি
          SizedBox.square(
            dimension: 84,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: left / requestSeconds,
                  strokeWidth: 7,
                  color: ring,
                  backgroundColor: kDark,
                ),
                Center(
                  child: Text(
                    digits(left),
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: ring),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(S.secondsLeft, style: const TextStyle(fontSize: 12, color: kDarkMuted)),
          const SizedBox(height: 12),

          // কোথা থেকে কোথায়
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kDark, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlaceLine(kMint, d.pickupName, round: true),
                const SizedBox(height: 6),
                PlaceLine(Colors.white, d.dropName, round: false),
                if (d.parcel case final p?) ...[
                  const SizedBox(height: 8),
                  Text(
                    S.parcelLine(p.what, p.kg),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kAmber),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  d.live ? S.requestInfo(etaKm(d.metersToGo), d.offer?.km ?? 0) : S.requestDistance,
                  style: const TextStyle(fontSize: 12, color: kDarkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(S.fareCash, style: const TextStyle(fontSize: 14, color: kDarkMuted)),
              ),
              Text(
                taka(d.fare),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
          _PromoNote(d),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: kDarkLine, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: d.rejectRequest,
                    child: Text(
                      S.reject,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kSoftRed),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: PrimaryButton(S.accept, color: kGo, onTap: d.acceptRequest),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// জায়গার এক লাইন: শুরুর জায়গা গোল চিহ্ন, গন্তব্য চৌকো চিহ্ন
class PlaceLine extends StatelessWidget {
  const PlaceLine(this.color, this.text, {super.key, required this.round});
  final Color color;
  final String text;
  final bool round;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: round ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: round ? null : BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// ২. চলমান রাইড: যাত্রীর কাছে যাওয়া → অপেক্ষা ও পিন → রাইড চলছে
class DriverTripScreen extends StatefulWidget {
  const DriverTripScreen(this.d, {super.key});
  final DriverState d;

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  final pin = TextEditingController();
  Timer? ticker;

  @override
  void initState() {
    super.initState();
    // অপেক্ষার সময় প্রতি সেকেন্ডে বদলায়
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.d.tripStep == TripStep.waiting && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    pin.dispose();
    super.dispose();
  }

  /// কাজটা না হলে কারণ দেখায়
  Future<bool> _act(Future<String?> work) async {
    final problem = await work;
    if (problem != null && mounted) showDemoNote(context, problem);
    return problem == null;
  }

  Future<void> _start() async {
    if (!await _act(widget.d.startRide(toAsciiDigits(pin.text.trim()))) || !mounted) return;
    pin.clear();
    FocusScope.of(context).unfocus();
  }

  static String _clock(Duration t) {
    final m = t.inMinutes;
    final s = (t.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final step = d.tripStep;
    final riding = step == TripStep.riding;

    final parcel = d.parcel;
    final title = switch (step) {
      TripStep.toPickup => parcel == null ? S.goingToPassenger : S.goingToSender,
      TripStep.waiting => parcel == null ? S.waitingForPassenger : S.atSender,
      TripStep.riding => parcel == null ? S.rideInProgress : S.parcelGoing,
    };

    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          // কিবোর্ড খুললেও স্ক্রিন কাটবে না, সরিয়ে দেখা যাবে
          constraints: BoxConstraints(minHeight: box.maxHeight - 40),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: step == TripStep.waiting ? 120 : 170,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(16)),
                    child: d.live
                        ? LiveMap(
                            tiles: d.geo.live,
                            center: d.me ?? d.trip?.pickup.point,
                            pickup: riding ? null : d.trip?.pickup.point,
                            drop: riding ? d.trip?.drop.point : null,
                            bike: d.me,
                          )
                        : DemoMap(dark: true, showRoute: true, bike: riding ? const Offset(0.4, 0.4) : null),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                    if (riding)
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(color: kMint, shape: BoxShape.circle),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!riding) ...[
                  _PassengerCard(
                    d,
                    onCall: () => d.live
                        ? openPhone(context, d.trip?.riderPhone ?? '')
                        : showDemoNote(context, S.callPassengerNote),
                  ),
                  const SizedBox(height: 12),
                ],
                if (parcel != null) ...[_ParcelCard(parcel, d, call: riding), const SizedBox(height: 12)],
                ..._stepBody(d, step),
                const Spacer(),
                const SizedBox(height: 16),
                switch (step) {
                  TripStep.toPickup => PrimaryButton(parcel == null ? S.arrivedAtPickup : S.reachedSender, color: kGo, onTap: () => _act(d.arriveAtPickup())),
                  TripStep.waiting => PrimaryButton(parcel == null ? S.startWithPin : S.startParcel, color: kGo, onTap: _start),
                  TripStep.riding => PrimaryButton(parcel == null ? S.endRide : S.parcelGiven, color: kGo, onTap: () => _act(d.endRide())),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _stepBody(DriverState d, TripStep step) {
    switch (step) {
      case TripStep.toPickup:
        return [
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlaceLine(kMint, d.pickupName, round: true),
                const SizedBox(height: 4),
                Text(d.live ? S.awayInfo(S.minutes(etaMinutes(d.metersToGo)), etaKm(d.metersToGo)) : S.pickupInfo, style: const TextStyle(fontSize: 13, color: kDarkMuted)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MapsButton(d.pickupName, at: d.trip?.pickup.point),
        ];

      case TripStep.waiting:
        final waited = DateTime.now().difference(d.arrivedAt ?? DateTime.now());
        final left = noShowWait - waited;
        final canCancel = left <= Duration.zero;
        return [
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_rounded, color: kMint, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(S.passengerNotified, style: const TextStyle(fontSize: 13, color: kSoftWhite)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  S.waitedFor(_clock(waited)),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                if (!canCancel) Text(S.noShowIn(_clock(left)), style: const TextStyle(fontSize: 12, color: kDarkMuted)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            d.parcel == null ? S.enterPin : S.enterSenderPin,
            style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: pin,
            // ভুল পিনের বার্তা যেন নিচের বাটন ঢেকে না রাখে
            onChanged: (_) => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
            keyboardType: TextInputType.number,
            maxLength: 4,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, letterSpacing: 14, fontWeight: FontWeight.w700, color: Colors.white),
            decoration: InputDecoration(
              hintText: S.pinHint,
              hintStyle: const TextStyle(fontSize: 16, letterSpacing: 0, color: kDarkMuted),
              filled: true,
              fillColor: kDarkCard,
              counterText: '',
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: kDarkLine, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: kMint, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (canCancel)
            SizedBox(
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF7A3A35), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _act(d.cancelNoShow()),
                child: Text(
                  d.parcel == null ? S.noShowCancel : S.senderMissing,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kSoftRed),
                ),
              ),
            )
          else if (!d.live)
            TextButton(
              onPressed: d.skipWaitDemo,
              child: Text(S.skipWaitDemo, style: const TextStyle(color: kDarkMuted)),
            ),
        ];

      case TripStep.riding:
        return [
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(
                      d.live ? S.minutes(etaMinutes(d.metersToGo)) : S.minutesLeft,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kMint),
                    ))),
                    const SizedBox(width: 8),
                    Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(d.live ? S.kmLeft(etaKm(d.metersToGo)) : S.distanceLeft, style: const TextStyle(fontSize: 13, color: kSoftWhite)))),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: d.live && d.trip != null ? 1 - partLeft(d.trip!, d.me) : 0.4,
                    minHeight: 7,
                    color: kGo,
                    backgroundColor: kDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(d.live ? S.destinationIs(d.dropName) : S.destinationInfo, style: const TextStyle(fontSize: 13, color: kDarkMuted)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // পার্সেলের টাকা শুরুতেই নেওয়া হয়ে গেছে
          if (d.parcel == null) DarkCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(S.collectCash, style: const TextStyle(fontSize: 14, color: kDarkMuted)),
                    ),
                    Text(
                      taka(d.cash),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ],
                ),
                _PromoNote(d),
              ],
            ),
          ),
          const SizedBox(height: 12),
          MapsButton(d.dropName, at: d.trip?.drop.point),
        ];
    }
  }
}

/// পার্সেল: কী জিনিস, কার কাছে যাবে। শুরুর আগে প্রেরকের কাছ থেকে কত নেবেন, পরে প্রাপককে কল।
class _ParcelCard extends StatelessWidget {
  const _ParcelCard(this.p, this.d, {required this.call});
  final Parcel p;
  final DriverState d;
  final bool call;

  @override
  Widget build(BuildContext context) => DarkCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.inventory_2_rounded, color: kAmber, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    S.parcelLine(p.what, p.kg),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  Text(S.receiverLine(p.toName, p.toPhone), style: const TextStyle(fontSize: 14, color: kSoftWhite)),
                ],
              ),
            ),
            if (call)
              IconButton.filled(
                tooltip: S.call,
                style: IconButton.styleFrom(
                  backgroundColor: kDarkLine,
                  foregroundColor: kMint,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => openPhone(context, p.toPhone),
                icon: const Icon(Icons.call_rounded),
              ),
          ],
        ),
        if (!call) ...[
          const Divider(height: 20, color: kDarkLine),
          Row(
            children: [
              Expanded(child: Text(S.cashFromSender, style: const TextStyle(fontSize: 14, color: kDarkMuted))),
              Text(
                taka(d.cash),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
          _PromoNote(d),
        ],
      ],
    ),
  );
}

/// প্রোমো থাকলে: যাত্রী কত কম দেবেন, আর চালক সেটা কীভাবে ফেরত পান
class _PromoNote extends StatelessWidget {
  const _PromoNote(this.d);
  final DriverState d;

  @override
  Widget build(BuildContext context) => d.discount == 0
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(S.promoForDriver(d.discount, d.cash), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kAmber)),
        );
}

/// যাত্রীর ছোট কার্ড: নাম, রেটিং, কল বাটন
class _PassengerCard extends StatelessWidget {
  const _PassengerCard(this.d, {required this.onCall});
  final DriverState d;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    return DarkCard(
      padding: 12,
      child: Row(
        children: [
          Initial((d.passengerName.isEmpty ? '?' : d.passengerName.characters.first)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.passengerName,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 14, color: kAmber),
                    const SizedBox(width: 3),
                    Text(d.passengerRating, style: const TextStyle(fontSize: 13, color: kDarkMuted)),
                  ],
                ),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: S.call,
            style: IconButton.styleFrom(
              backgroundColor: kDarkLine,
              foregroundColor: kMint,
              minimumSize: const Size(48, 48),
            ),
            onPressed: onCall,
            icon: const Icon(Icons.call_rounded),
          ),
        ],
      ),
    );
  }
}

/// ৩. রাইড শেষ: নগদ নেওয়া আর যাত্রীকে ১-৫ তারা
class DriverRateScreen extends StatefulWidget {
  const DriverRateScreen(this.d, {super.key});
  final DriverState d;

  @override
  State<DriverRateScreen> createState() => _DriverRateScreenState();
}

class _DriverRateScreenState extends State<DriverRateScreen> {
  int stars = 0;

  Future<void> _submit() async {
    if (stars == 0) {
      showDemoNote(context, S.pickStarsFirst);
      return;
    }
    if (!widget.d.live) showDemoNote(context, S.commissionAdded(demoCommission));
    final messenger = ScaffoldMessenger.of(context);
    final problem = await widget.d.finishWithRating(stars);
    if (problem != null) messenger.showSnackBar(SnackBar(content: Text(problem)));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        const Center(child: Icon(Icons.check_circle_rounded, color: kMint, size: 64)),
        const SizedBox(height: 8),
        Text(
          d.parcel == null ? S.rideDone : S.parcelDone,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        const SizedBox(height: 18),
        DarkCard(
          padding: 18,
          child: Column(
            children: [
              Text(d.parcel == null ? S.takeCash : S.cashTaken, style: const TextStyle(fontSize: 14, color: kDarkMuted)),
              const SizedBox(height: 4),
              Text(
                taka(d.cash),
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              _PromoNote(d),
              if (d.trip?.commission case final n?) ...[
                const SizedBox(height: 6),
                Text(
                  S.commissionAdded(n),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: kDarkMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        DarkCard(
          padding: 18,
          child: Column(
            children: [
              Initial((d.passengerName.isEmpty ? '?' : d.passengerName.characters.first), radius: 26),
              const SizedBox(height: 6),
              Text(
                d.passengerName,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(d.parcel == null ? S.ratePassenger : S.rateSender, style: const TextStyle(fontSize: 15, color: kSoftWhite)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: digits(i),
                      iconSize: 40,
                      onPressed: () => setState(() => stars = i),
                      icon: Icon(
                        i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: i <= stars ? kAmber : kDarkMuted,
                      ),
                    ),
                ],
              ),
              Text(
                S.ratePassengerHint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: kDarkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        PrimaryButton(S.submit, color: kGo, onTap: _submit),
        const SizedBox(height: 4),
        ComplaintButton(
          byDriver: true,
          color: kDarkMuted,
          send: (kind, text) async {
            final r = d.trip;
            if (r != null) await d.service.complain(r, kind, text);
          },
        ),
      ],
    );
  }
}
