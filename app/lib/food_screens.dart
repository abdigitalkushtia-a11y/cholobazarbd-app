import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';


const _title = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);

/// ৮. ফুড: খাবারের তালিকা
class FoodScreen extends StatelessWidget {
  const FoodScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(children: [
                BackCircle(onTap: () => app.go(Screen.home)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(S.food, style: _title),
                    Text(S.deliveryTo, style: const TextStyle(fontSize: 13, color: kMuted)),
                  ]),
                ),
              ]),
              const SizedBox(height: 16),
              for (final f in foods) ...[
                CardBox(
                  padding: 12,
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: Color(f.tint), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.restaurant, color: kInk),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            Text('${f.shop} · ${taka(f.price)}', style: const TextStyle(fontSize: 13, color: kMuted)),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        tooltip: S.addToCart(f.name),
                        style: IconButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(44, 44)),
                        onPressed: () => app.addFood(f),
                        icon: const Icon(Icons.add, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        if (app.cartItems > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: PrimaryButton(S.viewCart(app.cartItems, app.cartTotal), onTap: () => app.go(Screen.cart)),
          ),
      ],
    );
  }
}

/// ৯. কার্ট
class CartScreen extends StatelessWidget {
  const CartScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    const delivery = 30;
    Widget line(String a, String b, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(a, style: TextStyle(fontSize: bold ? 18 : 16, fontWeight: bold ? FontWeight.w700 : null))),
            Text(b, style: TextStyle(fontSize: bold ? 18 : 16, fontWeight: FontWeight.w700)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            BackCircle(onTap: () => app.go(Screen.food)),
            const SizedBox(width: 12),
            Text(S.yourCart, style: _title),
          ]),
          const SizedBox(height: 16),
          CardBox(
            child: Column(children: [
              line(S.items(app.cartItems), taka(app.cartTotal)),
              line(S.deliveryCharge, taka(delivery)),
              const Divider(),
              line(S.total, taka(app.cartTotal + delivery), bold: true),
            ]),
          ),
          const SizedBox(height: 10),
          Text(S.payment(app.payName), style: const TextStyle(fontSize: 14, color: kMuted)),
          const Spacer(),
          PrimaryButton(S.placeOrder(app.cartTotal + delivery), onTap: app.placeOrder),
        ],
      ),
    );
  }
}

/// ১০. অর্ডারের অবস্থা
class OrderedScreen extends StatelessWidget {
  const OrderedScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    Widget step(String text, bool done) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? kGreen : const Color(0xFF9AA8A2)),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(fontSize: 16, color: done ? kInk : kMuted))),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.orderPlaced, style: _title),
          Text(S.orderEta, style: const TextStyle(fontSize: 15, color: kMuted)),
          const SizedBox(height: 20),
          CardBox(
            child: Column(children: [
              step(S.stepAccepted, true),
              step(S.stepCooking, true),
              step(S.stepOnTheWay, false),
              step(S.stepDelivered, false),
            ]),
          ),
          const Spacer(),
          PrimaryButton(S.goHome, onTap: () => app.go(Screen.home)),
        ],
      ),
    );
  }
}
