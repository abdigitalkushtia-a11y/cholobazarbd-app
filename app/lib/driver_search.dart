import 'dart:async';

import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

/// কাছের চালকদের একে একে জিজ্ঞেস করা, প্রত্যেকে ১৫ সেকেন্ড পান।
/// ফ্রি ব্যবস্থায় এই কাজ অ্যাপ করে (রাইডে যাত্রীর, দোকানের অর্ডারে দোকানদারের); সবার জন্য ছাড়ার আগে সার্ভারে যাবে।
class DriverSearch {
  DriverSearch(this.rides, this.ride, this.changed, {this.others}) : asked = ride.tried.length {
    _run();
  }
  final RideStore rides;
  BookedRide ride;
  final void Function() changed;

  /// একই দোকানের অন্য অর্ডার এখন যাদের জিজ্ঞেস করছে, তাদের একসাথে দুটো রিকোয়েস্ট দেওয়া হয় না
  final Set<String> Function()? others;

  /// কাছে আর কোনো চালক বাকি নেই
  bool noDriver = false;
  bool trouble = false;

  /// কততম চালককে জিজ্ঞেস করা হচ্ছে
  int asked;

  int _no = 0;
  String asking = '';
  bool _seen = false;
  Completer<void>? _answer;

  void _answered() {
    if (_answer != null && !_answer!.isCompleted) _answer!.complete();
  }

  /// সার্ভারে রাইড বদলেছে
  void update(BookedRide r) {
    ride = r;
    if (r.offerTo == asking) {
      _seen = true;
    } else if (_seen) {
      _answered(); // চালক বাদ দিয়েছেন
    }
    if (r.status != RideStatus.searching) _answered();
  }

  void stop() {
    _no++;
    asking = '';
    _answered();
  }

  Future<void> _run() async {
    final no = ++_no;
    bool on() => no == _no && ride.status == RideStatus.searching;
    noDriver = trouble = false;
    var tried = [...ride.tried];
    asking = '';
    _seen = false;
    while (on()) {
      try {
        final near = await rides.nearby(ride.vehicle);
        if (!on()) return;
        final from = ride.pickup.point;
        final left = [
          for (final e in near.entries)
            if (!tried.contains(e.key) && e.key != ride.riderId && e.key != ride.order?.shopId)
              (e.key, metersBetween(from, e.value)),
        ]..removeWhere((e) => e.$2 > searchRadius);
        left.sort((a, b) => a.$2.compareTo(b.$2));
        if (left.isEmpty || tried.length >= 30) {
          asking = '';
          noDriver = true;
          changed();
          return;
        }
        final busy = others?.call() ?? const <String>{};
        final next = left.where((e) => !busy.contains(e.$1)).firstOrNull?.$1;
        if (next == null) {
          asking = '';
          await Future<void>.delayed(const Duration(seconds: 5));
          continue;
        }
        asking = next;
        _seen = false;
        final answer = _answer = Completer<void>();
        await rides.offer(ride.id, next, [...tried, next]);
        if (!on()) return;
        tried = [...tried, next];
        asked = tried.length;
        trouble = false;
        changed();
        // ১৫ সেকেন্ড, নেটের দেরির জন্য একটু বেশি। আগে বাদ দিলে সাথে সাথে পরের জন।
        final limit = Timer(offerWait, () {
          if (!answer.isCompleted) answer.complete();
        });
        await answer.future;
        limit.cancel();
      } catch (_) {
        if (!on()) return;
        trouble = true;
        changed();
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  /// "আবার খুঁজুন": সবাইকে নতুন করে জিজ্ঞেস
  Future<String?> again() async {
    if (!noDriver) return null;
    noDriver = false;
    asked = 0;
    changed();
    final no = _no;
    try {
      await rides.offer(ride.id, '', const []);
    } catch (_) {
      noDriver = true;
      changed();
      return S.actionFailed;
    }
    if (no != _no || ride.status != RideStatus.searching) return null;
    ride = ride.copyWith(offerTo: '', tried: const []);
    unawaited(_run());
    return null;
  }
}
