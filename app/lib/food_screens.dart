import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';
import 'rider_screens.dart' show PayChip;

const _title = TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk, height: 1.3);
const _muted = TextStyle(fontSize: 13, color: kMuted);

/// ডেলিভারি চার্জ (ডেমো)। আসল অ্যাপে অ্যাডমিন ঠিক করবেন।
const _deliveryCharge = 30;

/// প্রতিটা খাবারের আইকন আর রং (foods তালিকার ক্রমে)
const _foodIcons = [
  Icons.rice_bowl_rounded,
  Icons.lunch_dining_rounded,
  Icons.cookie_rounded,
  Icons.ramen_dining_rounded,
];
const _iconColors = [Color(0xFF854F0B), Color(0xFF185FA5), Color(0xFF993556), Color(0xFF3B6D11)];

/// ওপরে পেছনে যাওয়ার বাটন আর শিরোনাম
class _Header extends StatelessWidget {
  const _Header(this.title, {this.subtitle, required this.onBack});
  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BackCircle(onTap: onBack),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _title),
              if (subtitle != null)
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 15, color: kGreen),
                    const SizedBox(width: 3),
                    Expanded(child: Text(subtitle!, style: _muted)),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// − ১ + : কয়টা নেবেন তা কমানো-বাড়ানো
class _Stepper extends StatelessWidget {
  const _Stepper(this.app, this.food);
  final AppState app;
  final FoodItem food;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback onTap) => IconButton(
      tooltip: tip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
      onPressed: onTap,
      icon: Icon(icon, size: 20, color: kGreen),
    );
    return Container(
      decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, S.removeFromCart(food.name), () => app.removeFood(food)),
          Text(
            digits(app.countOf(food)),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kGreen),
          ),
          btn(Icons.add_rounded, S.addToCart(food.name), () => app.addFood(food)),
        ],
      ),
    );
  }
}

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
              _Header(S.food, subtitle: S.myArea, onBack: () => app.go(Screen.services)),
              const SizedBox(height: 16),
              for (final (i, f) in foods.indexed) ...[
                CardBox(
                  padding: 12,
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: Color(f.tint), borderRadius: BorderRadius.circular(14)),
                        child: Icon(_foodIcons[i], color: _iconColors[i], size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              f.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                            ),
                            Text(f.shop, style: _muted),
                            Text(
                              taka(f.price),
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                            ),
                          ],
                        ),
                      ),
                      // একবার যোগ করলে − ১ + আসে
                      if (app.countOf(f) == 0)
                        IconButton.filled(
                          tooltip: S.addToCart(f.name),
                          style: IconButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size(44, 44)),
                          onPressed: () => app.addFood(f),
                          icon: const Icon(Icons.add_rounded, color: Colors.white),
                        )
                      else
                        _Stepper(app, f),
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
    final total = app.cartTotal + _deliveryCharge;
    Widget line(String a, String b, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              a,
              style: TextStyle(
                fontSize: bold ? 17 : 15,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: bold ? kInk : kMuted,
              ),
            ),
          ),
          Text(
            b,
            style: TextStyle(fontSize: bold ? 17 : 15, fontWeight: FontWeight.w700, color: kInk),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Header(S.yourCart, onBack: () => app.go(Screen.food)),
              const SizedBox(height: 16),

              // খাবারগুলো
              CardBox(
                padding: 12,
                child: Column(
                  children: [
                    for (final e in app.cart.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    foods[e.key].name,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                                  ),
                                  Text(foods[e.key].shop, style: _muted),
                                ],
                              ),
                            ),
                            _Stepper(app, foods[e.key]),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 64,
                              child: Text(
                                taka(foods[e.key].price * e.value),
                                textAlign: TextAlign.end,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ডেলিভারি ঠিকানা
              CardBox(
                child: Row(
                  children: [
                    const Icon(Icons.location_on_rounded, color: kGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.deliveryAddress, style: _muted),
                          Text(
                            S.myArea,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // পেমেন্ট: নগদ / bKash / Nagad
              Text(
                S.paymentTitle,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (i, id) in payMethodIds.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: PayChip(id, app.pay == id, () => app.choosePay(id))),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // হিসাব
              CardBox(
                child: Column(
                  children: [
                    line(S.foodWord, taka(app.cartTotal)),
                    line(S.deliveryCharge, taka(_deliveryCharge)),
                    const Divider(color: kLine),
                    line(S.total, taka(total), bold: true),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(S.placeOrder(total), onTap: () => app.placeOrder(total)),
        ),
      ],
    );
  }
}

/// ১০. অর্ডারের অবস্থা
class OrderedScreen extends StatelessWidget {
  const OrderedScreen(this.app, {super.key});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final steps = [S.stepAccepted, S.stepCooking, S.stepOnTheWay, S.stepDelivered];
    const doneSteps = 2; // ডেমোতে প্রথম দুটো ধাপ হয়ে গেছে
    final times = S.stepTimes;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
            children: [
              Text(S.orderPlaced, style: _title),
              const SizedBox(height: 12),

              // কখন পৌঁছাবে
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: kGreenLight, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.arrivingIn, style: _muted),
                    Text(
                      S.thirtyMin,
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kGreen),
                    ),
                    Text(S.orderInfo(app.lastOrderTotal, app.payName), style: _muted),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ধাপগুলো, দাগ দিয়ে জোড়া
              CardBox(
                child: Column(
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      Row(
                        children: [
                          Icon(
                            i < doneSteps ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: i < doneSteps ? kGreen : const Color(0xFFC9D2CD),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              steps[i],
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: i == doneSteps - 1 ? FontWeight.w700 : FontWeight.w400,
                                color: i < doneSteps ? kInk : kMuted,
                              ),
                            ),
                          ),
                          if (times[i].isNotEmpty) Text(digits(times[i]), style: _muted),
                        ],
                      ),
                      if (i < steps.length - 1)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 2,
                            height: 18,
                            margin: const EdgeInsets.only(left: 11),
                            color: i < doneSteps - 1 ? kGreen : kLine,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // রেস্টুরেন্ট
              if (app.lastOrderShop.isNotEmpty)
                CardBox(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6D9B8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.restaurant_rounded, color: Color(0xFF854F0B)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.lastOrderShop,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
                            ),
                            Text(S.items(app.lastOrderItems), style: _muted),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(S.goHome, onTap: () => app.go(Screen.home)),
        ),
      ],
    );
  }
}
