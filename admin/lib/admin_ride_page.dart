import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_data.dart';
import 'admin_errand.dart';
import 'admin_medicine.dart';
import 'admin_map.dart';
import 'admin_rides.dart';
import 'colors.dart';
import 'map_base.dart';
import 'ride_data.dart';
import 'words.dart';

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
      appBar: AppBar(backgroundColor: kCard, foregroundColor: kInk, title: Text(t('রাইডের বিবরণ', 'Ride details'))),
      body: StreamBuilder<DocumentSnapshot<Data>>(
        stream: _ride,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(t('রাইডটা পড়া যায়নি', 'Could not load the ride'), style: TextStyle(color: kRed)));
          if (!snap.hasData) return Center(child: CircularProgressIndicator(color: kAccent));
          final r = snap.data!.data();
          if (r == null) return Center(child: Text(t('রাইডটা আর নেই', 'This ride no longer exists'), style: TextStyle(color: kMuted)));
          return StreamBuilder<DocumentSnapshot<Data>>(
            stream: _line,
            builder: (context, line) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: RideDetailView(
                r,
                line: line.hasData ? decodeLine('${line.data!.data()?['line'] ?? ''}') : null,
                lineFailed: line.hasError,
                onClose: () => closeRide(context, widget.ref, r),
                billPhoto: () => loadBillPhoto(widget.ref),
                medicine: MedicineFacts(
                  // দাম বসলে তালিকা নতুন করে আনা
                  key: ValueKey(r['pricedAt']),
                  list: () => loadMedicine(widget.ref),
                  photo: () => loadPrescription(widget.ref),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class RideDetailView extends StatelessWidget {
  const RideDetailView(this.r, {super.key, this.line, this.lineFailed = false, this.onClose, this.billPhoto, this.medicine, this.tiles = true});
  final Data r;

  /// আসল পথ। null = এখনো আনা হচ্ছে
  final List<LatLng>? line;
  final bool lineFailed;
  final VoidCallback? onClose;

  /// বাজারের জিনিসের ছবি আনা
  final Future<Uint8List?> Function()? billPhoto;

  /// ওষুধের অর্ডারে নাম, দাম আর প্রেসক্রিপশন
  final Widget? medicine;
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
    final parcel = parcelOf(r), order = orderOf(r), errand = errandOf(r);
    final fee = (errand?['fee'] as num? ?? 0).toInt(), bought = r['bill'] != null;
    final off = (r['discount'] as num? ?? 0).toInt();
    final pathNote = lineFailed
        ? t('পথ পড়া যায়নি', 'Could not load the route')
        : line == null
        ? t('পথ আনা হচ্ছে...', 'Loading the route...')
        : path.length > 1
        ? null
        : r['status'] == 'riding'
        ? t('রাইড মাত্র শুরু হয়েছে, এক মিনিটের মধ্যে পথ দেখা যাবে', 'The ride has just started, the route will show within a minute')
        : t('এই রাইডের পথ জমা নেই। শুরু হওয়ার আগে বাতিল, বা পুরোনো অ্যাপ দিয়ে করা রাইডে পথ থাকে না।', 'No route is saved for this ride. Rides cancelled before the start, or made with an old app, have none.');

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
          pathNote ?? t('সবুজ দাগ = যে পথে গেছেন। সবুজ গোল = ওঠার জায়গা, লাল গোল = বুক করা গন্তব্য।', 'Green line = the route taken. Green dot = pickup, red dot = booked destination.'),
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
          _fact(t('কোথা থেকে', 'From'), '${r['pickupName']}'),
          _fact(t('কোথায়', 'To'), '${r['dropName']}'),
          if (parcel != null) ...[
            _fact(t('পার্সেল', 'Parcel'), t('${parcel['what']}\n${bn(parcel['kg'])} কেজি পর্যন্ত', '${parcel['what']}\nup to ${bn(parcel['kg'])} kg')),
            _fact(t('প্রাপক', 'Receiver'), '${parcel['toName']}\n${phoneText(parcel['toPhone'])}'),
          ],
          if (order != null) ...[
            _fact(isMedicine(r) ? t('ফার্মেসি', 'Pharmacy') : t('দোকান', 'Shop'), '${order['name']}\n${phoneText(order['phone'])}'),
            if (isMedicine(r)) ?medicine else _fact(t('জিনিস', 'Items'), orderItems(r).map((i) => '${i['name']} × ${bn(i['n'])} = ${taka((i['price'] as num? ?? 0) * (i['n'] as num? ?? 0))}').join('\n')),
          ],
          if (errand != null) ...[
            _fact(t('বাজারের লিস্ট', 'Shopping list'), errandItems(r).map((i) {
              final n = i['price'] as num?;
              return t('${errandLine(i)}${n == null ? '' : n > 0 ? ' = ${taka(n)}' : ' (পাওয়া যায়নি)'}', '${errandLine(i)}${n == null ? '' : n > 0 ? ' = ${taka(n)}' : ' (not found)'}');
            }).join('\n')),
            _fact(t('ক্রেতার সীমা', 'Customer limit'), taka(errand['limit'] as num? ?? 0)),
            if (bought && billPhoto != null) BillPhoto(billPhoto!),
          ],
          _fact(order != null || errand != null ? t('ক্রেতা', 'Customer') : parcel == null ? t('যাত্রী', 'Rider') : t('প্রেরক', 'Sender'), '${r['riderName']}\n${phoneText(r['riderPhone'])}'),
          _fact(t('চালক', 'Driver'), r['driverName'] == null
              ? t('কেউ নেননি', 'Nobody took it')
              : '${r['driverName']}\n${phoneText(r['driverPhone'])}\n${vehicleName(vehicleOf(r['vehicle']))} · ${r['driverPlate']}${r['driverModel'] == null ? '' : '\n${r['driverModel']}'}'),
          const Divider(height: 24),
          _fact(t('বুকিং', 'Booked'), dayClock(timeOf(r['createdAt']))),
          for (final (key, name) in [
            ('pricedAt', t('দাম জানিয়েছে', 'Price sent')),
            ('cookingAt', isMedicine(r) ? t('ক্রেতা মেনেছেন', 'Customer agreed') : t('দোকান নিয়েছে', 'Shop accepted')),
            ('readyAt', t('তৈরি হয়েছে', 'Ready')),
            ('acceptedAt', t('চালক নিয়েছেন', 'Driver accepted')),
            ('arrivedAt', t('চালক পৌঁছেছেন', 'Driver arrived')),
            ('startedAt', errand != null ? t('কেনা শেষ', 'Shopping done') : t('রাইড শুরু', 'Ride started')),
            ('endedAt', errand != null ? t('পৌঁছে দিয়েছেন', 'Delivered') : t('রাইড শেষ', 'Ride ended')),
            ('cancelledAt', t('বাতিল', 'Cancelled')),
          ])
            if (r[key] != null) _fact(name, clock(timeOf(r[key]))),
          const Divider(height: 24),
          if (goodsOf(r) > 0) _fact(t('জিনিসের দাম', 'Goods'), taka(goodsOf(r))),
          _fact(order != null || errand != null ? t('ডেলিভারি চার্জ', 'Delivery charge') : t('ভাড়া', 'Fare'), taka((r['fare'] as num? ?? 0) - fee)),
          if (errand != null) _fact(t('বাজার করার চার্জ', 'Shopping charge'), taka(fee)),
          if (off > 0) _fact(t('ছাড় (${r['promo']})', 'Discount (${r['promo']})'), '− ${taka(off)}'),
          if (r['commission'] != null) _fact(t('আপনার কমিশন', 'Your commission'), taka(r['commission'] as num)),
          if ((r['shopCut'] as num? ?? 0) > 0) _fact(t('দোকানের কমিশন', 'Shop commission'), taka(r['shopCut'] as num)),
          const Divider(height: 24),
          _fact(t('হিসাবের পথ', 'Distance charged'), t('${bn(r['km'])} কিমি', '${bn(r['km'])} km')),
          if (path.length > 1) _fact(t('আসল পথ', 'Distance driven'), t('${bn(lineKm(path).toStringAsFixed(1))} কিমি', '${bn(lineKm(path).toStringAsFixed(1))} km')),
          if (r['driverStars'] != null) _fact(t('চালক পেয়েছেন', 'Driver got'), '★ ${bn(r['driverStars'])}'),
          if (r['riderStars'] != null) _fact(t('যাত্রী পেয়েছেন', 'Rider got'), '★ ${bn(r['riderStars'])}'),
          if (isActive(r) && onClose != null)
            TextButton(
              onPressed: onClose,
              child: Text(t('আটকে গেলে বন্ধ করুন', 'Close it if stuck'), style: TextStyle(color: kRed)),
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
