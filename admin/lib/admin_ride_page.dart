import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_map.dart';
import 'admin_rides.dart';
import 'colors.dart';
import 'map_base.dart';
import 'ride_data.dart';

// ধাপ ৬: একটা রাইডের সব তথ্য: ম্যাপে আসল পথ, কখন কী হলো, কে কার সাথে।

void openRide(BuildContext context, DocumentReference<Data> ref) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RideDetailPage(ref)));

class RideDetailPage extends StatefulWidget {
  const RideDetailPage(this.ref, {super.key});
  final DocumentReference<Data> ref;

  @override
  State<RideDetailPage> createState() => _RideDetailPageState();
}

class _RideDetailPageState extends State<RideDetailPage> {
  late final _ride = widget.ref.snapshots();
  // রাইড চলার সময় পথ মিনিটে একবার বাড়ে, তাই সেটাও লাইভ
  late final _line = widget.ref.collection('track').doc('line').snapshots();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kGround,
      appBar: AppBar(backgroundColor: kCard, foregroundColor: kInk, title: const Text('রাইডের বিবরণ')),
      body: StreamBuilder<DocumentSnapshot<Data>>(
        stream: _ride,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('রাইডটা পড়া যায়নি', style: TextStyle(color: kRed)));
          if (!snap.hasData) return Center(child: CircularProgressIndicator(color: kAccent));
          final r = snap.data!.data();
          if (r == null) return Center(child: Text('রাইডটা আর নেই', style: TextStyle(color: kMuted)));
          return StreamBuilder<DocumentSnapshot<Data>>(
            stream: _line,
            builder: (context, line) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: RideDetailView(
                r,
                line: line.hasData ? decodeLine('${line.data!.data()?['line'] ?? ''}') : null,
                lineFailed: line.hasError,
                onClose: () => closeRide(context, widget.ref, r),
              ),
            ),
          );
        },
      ),
    );
  }
}

class RideDetailView extends StatelessWidget {
  const RideDetailView(this.r, {super.key, this.line, this.lineFailed = false, this.onClose, this.tiles = true});
  final Data r;

  /// আসল পথ। null = এখনো আনা হচ্ছে
  final List<LatLng>? line;
  final bool lineFailed;
  final VoidCallback? onClose;
  final bool tiles;

  Marker _dot(LatLng p, Color color, IconData icon) => Marker(
    point: p,
    width: 30,
    height: 30,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: kCard, width: 3),
      ),
      child: Icon(icon, size: 15, color: Colors.white),
    ),
  );

  Widget _fact(String a, String b, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 130, child: Text(a, style: TextStyle(fontSize: 15, color: kMuted))),
        Expanded(
          child: SelectableText(b, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color ?? kInk)),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pickup = pointOf(r['pickup']), drop = pointOf(r['drop']);
    final path = line ?? const <LatLng>[];
    final all = [?pickup, ?drop, ...path];
    final (status, color) = rideStatus(r);
    final parcel = parcelOf(r), order = orderOf(r);
    final off = (r['discount'] as num? ?? 0).toInt();
    final pathNote = lineFailed
        ? 'পথ পড়া যায়নি'
        : line == null
        ? 'পথ আনা হচ্ছে...'
        : path.length > 1
        ? null
        : r['status'] == 'riding'
        ? 'রাইড মাত্র শুরু হয়েছে, এক মিনিটের মধ্যে পথ দেখা যাবে'
        : 'এই রাইডের পথ জমা নেই। শুরু হওয়ার আগে বাতিল, বা পুরোনো অ্যাপ দিয়ে করা রাইডে পথ থাকে না।';

    final map = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 400,
            child: FlutterMap(
              // পথ আসার পর ম্যাপ নতুন করে মাপে বসে
              key: ValueKey(path.length > 1),
              options: MapOptions(
                initialCenter: pickup ?? kushtia,
                initialZoom: 14,
                initialCameraFit: all.length < 2
                    ? null
                    : CameraFit.coordinates(coordinates: all, padding: const EdgeInsets.all(44), maxZoom: 17),
                minZoom: 6,
                maxZoom: 19,
                backgroundColor: kMapGround,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              ),
              children: [
                if (tiles) const MapBase(),
                if (path.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(points: path, color: kAccent, strokeWidth: 5, borderColor: Colors.white, borderStrokeWidth: 2),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (pickup != null) _dot(pickup, kGreen, Icons.person),
                    if (drop != null) _dot(drop, kRed, Icons.flag),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          pathNote ?? 'সবুজ দাগ = যে পথে গেছেন। সবুজ গোল = ওঠার জায়গা, লাল গোল = বুক করা গন্তব্য।',
          style: TextStyle(fontSize: 14, color: kMuted),
        ),
      ],
    );

    final facts = Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(status, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color))),
              Text(taka(paidOf(r)),
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk)),
            ],
          ),
          const Divider(height: 24),
          _fact('কোথা থেকে', '${r['pickupName']}'),
          _fact('কোথায়', '${r['dropName']}'),
          if (parcel != null) ...[
            _fact('পার্সেল', '${parcel['what']}\n${bn(parcel['kg'])} কেজি পর্যন্ত'),
            _fact('প্রাপক', '${parcel['toName']}\n${phoneText(parcel['toPhone'])}'),
          ],
          if (order != null) ...[
            _fact('দোকান', '${order['name']}\n${phoneText(order['phone'])}'),
            _fact('জিনিস', orderItems(r).map((i) => '${i['name']} × ${bn(i['n'])} = ${taka((i['price'] as num? ?? 0) * (i['n'] as num? ?? 0))}').join('\n')),
          ],
          _fact(order != null ? 'ক্রেতা' : parcel == null ? 'যাত্রী' : 'প্রেরক', '${r['riderName']}\n${phoneText(r['riderPhone'])}'),
          _fact('চালক', r['driverName'] == null
              ? 'কেউ নেননি'
              : '${r['driverName']}\n${phoneText(r['driverPhone'])}\n${r['driverPlate']}'),
          const Divider(height: 24),
          _fact('বুকিং', dayClock(timeOf(r['createdAt']))),
          for (final (key, name) in const [
            ('cookingAt', 'দোকান নিয়েছে'),
            ('readyAt', 'তৈরি হয়েছে'),
            ('acceptedAt', 'চালক নিয়েছেন'),
            ('arrivedAt', 'চালক পৌঁছেছেন'),
            ('startedAt', 'রাইড শুরু'),
            ('endedAt', 'রাইড শেষ'),
            ('cancelledAt', 'বাতিল'),
          ])
            if (r[key] != null) _fact(name, clock(timeOf(r[key]))),
          const Divider(height: 24),
          if (order != null) _fact('জিনিসের দাম', taka(goodsOf(r))),
          _fact(order != null ? 'ডেলিভারি চার্জ' : 'ভাড়া', taka(r['fare'] as num? ?? 0)),
          if (off > 0) _fact('ছাড় (${r['promo']})', '− ${taka(off)}'),
          if (r['commission'] != null) _fact('আপনার কমিশন', taka(r['commission'] as num)),
          if ((r['shopCut'] as num? ?? 0) > 0) _fact('দোকানের কমিশন', taka(r['shopCut'] as num)),
          const Divider(height: 24),
          _fact('হিসাবের পথ', '${bn(r['km'])} কিমি'),
          if (path.length > 1) _fact('আসল পথ', '${bn(lineKm(path).toStringAsFixed(1))} কিমি'),
          if (r['driverStars'] != null) _fact('চালক পেয়েছেন', '★ ${bn(r['driverStars'])}'),
          if (r['riderStars'] != null) _fact('যাত্রী পেয়েছেন', '★ ${bn(r['riderStars'])}'),
          if (isActive(r) && onClose != null)
            TextButton(
              onPressed: onClose,
              child: Text('আটকে গেলে বন্ধ করুন', style: TextStyle(color: kRed)),
            ),
        ],
      ),
    );

    return MediaQuery.sizeOf(context).width >= 900
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Expanded(flex: 3, child: map), const SizedBox(width: 16), Expanded(flex: 2, child: facts)],
          )
        : Column(children: [map, const SizedBox(height: 12), facts]);
  }
}
