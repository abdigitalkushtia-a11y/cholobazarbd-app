// অ্যাপের সব লেখা এখানে, প্রতিটার বাংলা আর ইংরেজি পাশাপাশি।
// নতুন লেখা লাগলে এখানেই যোগ করতে হবে, স্ক্রিনের কোডে সরাসরি লেখা বসানো যাবে না।

/// ইংরেজি সংখ্যাকে বেছে নেওয়া ভাষার সংখ্যায় দেখায় (বাংলায় ০-৯)
String digits(Object n) {
  if (!S.bangla) return n.toString();
  const bnDigits = '০১২৩৪৫৬৭৮৯';
  return n.toString().replaceAllMapped(RegExp(r'\d'), (m) => bnDigits[int.parse(m[0]!)]);
}

/// বাংলা সংখ্যাকে ইংরেজি সংখ্যায় বদলায় (পিন মেলানোর জন্য)
String toAsciiDigits(String s) {
  const bnDigits = '০১২৩৪৫৬৭৮৯';
  return s.replaceAllMapped(RegExp('[০-৯]'), (m) => bnDigits.indexOf(m[0]!).toString());
}

String taka(int n) => '৳${digits(n)}';

class S {
  /// এখন কোন ভাষা চালু। দুই অ্যাপের অবস্থা (state) এটা বদলায়।
  static bool bangla = true;

  static String _t(String bn, String en) => bangla ? bn : en;

  // ---------- সাধারণ ----------
  static String get appName => 'Cholo Bazar BD';
  static String get driverAppName => 'Cholo Bazar BD Driver';
  static String get back => _t('পেছনে যান', 'Go back');
  static String get cancel => _t('বাতিল করুন', 'Cancel');
  static String get done => _t('শেষ করুন', 'Done');
  static String get goHome => _t('হোমে ফিরুন', 'Back to home');

  // ---------- ভাষা ----------
  // ভাষা বাছাইয়ের স্ক্রিনের লেখা language_screen.dart-এ, দুই ভাষায় একসাথে
  static String get changeLanguage => _t('ভাষা বদলান', 'Change language');
  static String get otherLanguageName => _t('English', 'বাংলা');

  // ---------- যানবাহন ও পেমেন্ট ----------
  static String vehicleName(String id) => switch (id) {
        'bike' => _t('বাইক', 'Bike'),
        'auto' => _t('অটো', 'Auto'),
        _ => _t('কার', 'Car'),
      };
  static String vehicleEta(int minutes, int seats) => _t(
      '${digits(minutes)} মিনিটে চালক · ${digits(seats)} জন',
      'Driver in ${digits(minutes)} min · ${digits(seats)} ${seats == 1 ? 'seat' : 'seats'}');
  static String payName(String id) => switch (id) {
        'cash' => _t('নগদ', 'Cash'),
        'bkash' => 'bKash',
        _ => 'Nagad',
      };
  static String get food => _t('ফুড', 'Food');
  static String get parcel => _t('পার্সেল', 'Parcel');

  // ---------- নমুনা জায়গা ও মানুষ (আসল তথ্য এলে সরে যাবে) ----------
  static String get myArea => _t('এনএস রোড, কুষ্টিয়া', 'NS Road, Kushtia');
  static String get pickupPlace => _t('চৌড়হাস মোড়', 'Chourhas Mor');
  static String get dropPlace => _t('কুষ্টিয়া রেলস্টেশন', 'Kushtia Railway Station');
  static String get tripInfo => _t('৫.২ কিমি · ১৮ মিনিট', '5.2 km · 18 min');
  static String get driverName => _t('রফিক হাসান', 'Rafiq Hasan');
  static String get driverRating => _t('৪.৮', '4.8');
  static String get bikePlate => _t('কুষ্টিয়া ল ১২-৩৪৫৬', 'Kushtia La 12-3456');
  static String get driverInitial => _t('র', 'R');

  // ---------- হোম ----------
  static String get myLocation => _t('আপনার অবস্থান: ', 'Your location: ') + myArea;
  /// দিনের সময় দেখে শুভেচ্ছা
  static String get greeting {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return _t('শুভ সকাল', 'Good morning');
    if (h >= 12 && h < 17) return _t('শুভ দুপুর', 'Good afternoon');
    if (h >= 17 && h < 20) return _t('শুভ সন্ধ্যা', 'Good evening');
    return _t('শুভ রাত্রি', 'Good night');
  }

  static String get services => _t('সেবাসমূহ', 'Services');
  static String get chooseRide => _t('রাইড বেছে নিন', 'Choose a ride');
  static String get paymentTitle => _t('পেমেন্ট', 'Payment');
  static String get bikeNearby => _t('কাছেই বাইক আছে · ৩ মিনিটে আসবে', 'Bikes nearby · 3 min away');
  static String get mapRiver => _t('গড়াই নদী', 'Gorai River');
  static String get mapArea1 => _t('মজমপুর', 'Majampur');
  static String get mapArea2 => _t('থানাপাড়া', 'Thanapara');
  static String get mapArea3 => _t('কোর্টপাড়া', 'Courtpara');
  static String get whereTo => _t('কোথায় যাবেন আজ?', 'Where to today?');
  static String get enterDestination => _t('গন্তব্য লিখুন', 'Enter destination');
  static String get promoTitle => _t('প্রথম রাইডে ৫০% ছাড়', '50% off your first ride');
  static String get promoCode => _t('প্রোমো কোড: [আপনার কোড]', 'Promo code: [your code]');

  // ---------- ভাড়া ----------
  static String bookButton(String vehicle, int fare) =>
      _t('$vehicle বুক করুন · ${taka(fare)}', 'Book $vehicle · ${taka(fare)}');

  // ---------- চালক খোঁজা ----------
  static String get searchingDriver => _t('কাছের চালক খোঁজা হচ্ছে…', 'Finding a driver nearby…');
  static String get searchingHint =>
      _t('আশেপাশের চালকদের কাছে আপনার রিকোয়েস্ট যাচ্ছে', 'Sending your request to drivers around you');

  // ---------- চালক আসছেন ----------
  static String get driverComing => _t('চালক ৩ মিনিটে আসছেন', 'Driver arriving in 3 min');
  static String get ridePin => _t('রাইড শুরুর পিন', 'Ride PIN');
  static String get tellDriverPin => _t('চালককে এই নম্বরটা বলুন', 'Tell this number to your driver');
  static String get call => _t('কল করুন', 'Call');
  static String get message => _t('মেসেজ', 'Message');
  static String get callNote => _t('আসল অ্যাপে এখানে চালককে কল যাবে', 'In the real app this will call the driver');
  static String get messageNote =>
      _t('আসল অ্যাপে এখানে চালককে মেসেজ লেখা যাবে', 'In the real app you can message the driver here');
  static String get driverArrived => _t('চালক এসেছেন, রাইড শুরু (ডেমো)', 'Driver is here, start ride (demo)');
  static String get cancelRide => _t('রাইড বাতিল করুন', 'Cancel ride');

  // ---------- রাইড চলছে ----------
  static String get onTheWay => _t('রেলস্টেশনের পথে', 'On the way to the station');
  static String get rideInProgress => _t('রাইড চলছে', 'Ride in progress');
  static String get rideEta => _t('কুষ্টিয়া রেলস্টেশন পৌঁছাতে প্রায় ১৪ মিনিট', 'About 14 min to Kushtia Railway Station');
  static String get arrived => _t('গন্তব্যে পৌঁছেছি (ডেমো)', 'I have arrived (demo)');

  // ---------- রাইড শেষ ----------
  static String get rideFinished => _t('রাইড শেষ হয়েছে', 'Ride completed');
  static String get rateDriver => _t('চালককে রেটিং দিন', 'Rate your driver');
  static String stars(int n) => _t('${digits(n)} তারা', '${digits(n)} ${n == 1 ? 'star' : 'stars'}');

  // ---------- পার্সেল ----------
  static String get sendParcel => _t('পার্সেল পাঠান', 'Send a parcel');
  static String get from => _t('কোথা থেকে', 'From');
  static String get to => _t('কোথায় যাবে', 'To');
  static String get receiverAddress => _t('প্রাপকের ঠিকানা', "Receiver's address");
  static String get receiverPhone => _t('প্রাপকের ফোন', "Receiver's phone");
  static String get phoneHint => _t('০১XXXXXXXXX', '01XXXXXXXXX');
  static String get estimatedCharge => _t('আনুমানিক চার্জ', 'Estimated charge');
  static String get findRider => _t('রাইডার খুঁজুন', 'Find a rider');

  // ---------- ফুড ----------
  static String get deliveryTo => _t('ডেলিভারি: ', 'Delivery: ') + myArea;
  static String addToCart(String item) => _t('$item কার্টে যোগ করুন', 'Add $item to cart');
  static String items(int n) => _t('${digits(n)}টি আইটেম', '${digits(n)} ${n == 1 ? 'item' : 'items'}');
  static String viewCart(int n, int total) =>
      _t('${items(n)} · ${taka(total)} · কার্ট দেখুন', '${items(n)} · ${taka(total)} · View cart');
  static String get yourCart => _t('আপনার কার্ট', 'Your cart');
  static String get deliveryCharge => _t('ডেলিভারি চার্জ', 'Delivery charge');
  static String get total => _t('মোট', 'Total');
  static String payment(String method) => _t('পেমেন্ট: $method', 'Payment: $method');
  static String placeOrder(int total) => _t('অর্ডার করুন · ${taka(total)}', 'Place order · ${taka(total)}');
  static String get orderPlaced => _t('অর্ডার গ্রহণ হয়েছে', 'Order placed');
  static String get orderEta => _t('আনুমানিক ৩০ মিনিটে পৌঁছাবে', 'Arriving in about 30 min');
  static String get stepAccepted => _t('রেস্টুরেন্ট অর্ডার নিয়েছে', 'Restaurant accepted the order');
  static String get stepCooking => _t('খাবার তৈরি হচ্ছে', 'Food is being prepared');
  static String get stepOnTheWay => _t('রাইডার খাবার নিয়ে আসছেন', 'Rider is on the way');
  static String get stepDelivered => _t('পৌঁছে গেছে', 'Delivered');

  // ---------- চালক মোড ----------
  static String get driverMode => _t('চালক মোড', 'Driver mode');
  static String get online => _t('অনলাইন', 'Online');
  static String get offline => _t('অফলাইন', 'Offline');
  static String get todayEarnings => _t('আজকের আয়', "Today's earnings");
  static String get todayRides => _t('আজকের রাইড', "Today's rides");
  static String rideCount(int n) => _t('${digits(n)}টি', digits(n));
  static String get offlineNote => _t('আপনি অফলাইনে আছেন, রিকোয়েস্ট আসবে না', "You are offline, so no requests will come");
  static String get missedNote => _t('১৫ সেকেন্ডে গ্রহণ করেননি, রিকোয়েস্টটা পরের কাছের চালকের কাছে চলে গেছে',
      'Not accepted in 15 seconds, so the request went to the next nearest driver');
  static String get waitingNote => _t('নতুন রিকোয়েস্টের অপেক্ষায়…', 'Waiting for new requests…');
  static String get showRequestDemo => _t('নতুন রিকোয়েস্ট দেখান (ডেমো)', 'Show a new request (demo)');
  static String get newRequest => _t('নতুন রাইড রিকোয়েস্ট', 'New ride request');
  static String seconds(int n) => _t('${digits(n)} সেকেন্ড', '${digits(n)} sec');
  static String get requestFare => _t('৳৯৫ · নগদ', '৳95 · Cash');
  static String get requestRoute => '$pickupPlace → $dropPlace';
  static String get requestDistance => _t('আপনার থেকে ০.৮ কিমি দূরে · রাইড ৫.২ কিমি', '0.8 km from you · Ride 5.2 km');
  static String get reject => _t('বাদ দিন', 'Reject');
  static String get accept => _t('গ্রহণ করুন', 'Accept');

  // ---------- চালকের চলমান রাইড ----------
  static String get goingToPassenger => _t('যাত্রীর কাছে যাচ্ছেন', 'Going to the passenger');
  static String get pickupInfo => _t('চৌড়হাস মোড় · ০.৮ কিমি', 'Chourhas Mor · 0.8 km');
  static String get destinationInfo => _t('গন্তব্য: ', 'Destination: ') + dropPlace;
  static String get passenger => _t('যাত্রী: [যাত্রীর নাম]', 'Passenger: [name]');
  static String get tripFare => _t('৳৯৫ নগদ', '৳95 Cash');
  static String get enterPin => _t('যাত্রীর পিন দিন', "Enter the passenger's PIN");
  static String get pinHint => _t('৪ অঙ্কের পিন', '4-digit PIN');
  static String get startWithPin => _t('পৌঁছেছি, পিন দিয়ে রাইড শুরু', 'Arrived, start ride with PIN');
  static String get endRide => _t('রাইড শেষ করুন', 'End ride');
  static String pinMismatch(String pin) => _t('পিন মেলেনি। যাত্রীর কাছ থেকে ৪ অঙ্কের পিনটা নিন (ডেমোতে ${digits(pin)})',
      "PIN doesn't match. Ask the passenger for the 4-digit PIN (demo: ${digits(pin)})");
}
