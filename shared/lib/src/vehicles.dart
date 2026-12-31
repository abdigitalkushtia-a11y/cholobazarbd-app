import 'package:flutter/material.dart';

/// কোন কোন গাড়িতে রাইড হয় (firestore.rules আর অ্যাডমিন প্যানেলেও একই নাম)।
/// পার্সেল, দোকান, বাজার আর ওষুধ যায় শুধু বাইকে।
const vehicleIds = ['bike', 'auto', 'car'];

/// অজানা বা পুরোনো তথ্যে গাড়ির নাম না থাকলে বাইক
String vehicleFrom(Object? v) => vehicleIds.contains(v) ? '$v' : 'bike';

/// কতজন বসতে পারেন
int vehicleSeats(String id) => id == 'bike' ? 1 : 4;

IconData vehicleIcon(String id) => switch (id) {
  'auto' => Icons.electric_rickshaw,
  'car' => Icons.directions_car_rounded,
  _ => Icons.two_wheeler,
};
