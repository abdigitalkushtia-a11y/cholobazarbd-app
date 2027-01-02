import 'app_rules.dart';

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

/// 2.0 → 2, 3.2 → 3.2 (ফোনে পূর্ণ সংখ্যার শেষে ".0" যেন না আসে)
String plain(num n) => n == n.roundToDouble() ? n.toInt().toString() : n.toString();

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

  // ---------- লগইন (টেস্ট মোড) ----------
  static String get phoneTitle => _t('আপনার ফোন নম্বর দিন', 'Enter your phone number');
  static String get phoneSub => _t(
    'নতুন হলে অ্যাকাউন্ট খুলবে, আগে খোলা থাকলে সোজা ঢুকবেন',
    'New number opens an account; an existing one signs you in',
  );
  static String get phoneLabel => _t('ফোন নম্বর', 'Phone number');
  static String get phoneInvalidAbroad => _t('এই দেশের সঠিক ফোন নম্বর দিন', 'Enter a valid phone number for this country');
  static String get chooseCountry => _t('দেশ বেছে নিন', 'Choose your country');
  static String get searchCountry => _t('দেশের নাম বা কোড লিখুন', 'Search by country name or code');
  static String get countryNotFound => _t('এই নামে কোনো দেশ পাওয়া যায়নি', 'No country found');
  static String get phoneInvalid => _t('১১ অঙ্কের সঠিক নম্বর দিন, যেমন ০১৭১২৩৪৫৬৭৮', 'Enter a valid 11-digit number, e.g. 01712345678');
  static String get next => _t('এগিয়ে যান', 'Continue');
  static String get codeTitle => _t('টেস্ট কোড দিন', 'Enter the test code');
  static String codeSub(String phone) => _t(
    '$phone নম্বরের জন্য। এখন SMS যাবে না, অ্যাডমিনের দেওয়া ৬ অঙ্কের কোড দিন।',
    'For $phone. No SMS for now: enter the 6-digit code from the admin.',
  );
  static String get codeLabel => _t('৬ অঙ্কের কোড', '6-digit code');
  static String get codeInvalid => _t('৬ অঙ্কের কোড দিন', 'Enter the 6-digit code');
  static String get verify => _t('যাচাই করুন', 'Verify');
  static String get changeNumber => _t('নম্বর বদলান', 'Change number');
  static String get testModeNote => _t('টেস্ট মোড · শুধু পরীক্ষার জন্য', 'Test mode · for testing only');
  static String get nameTitle => _t('আপনার নাম কী?', 'What is your name?');
  static String get nameSub => _t('চালক আর যাত্রী এই নাম দেখবেন', 'Drivers and riders will see this name');
  static String get nameLabel => _t('পুরো নাম', 'Full name');
  static String get nameInvalid => _t('২ থেকে ৪০ অক্ষরের নাম দিন', 'Enter a name of 2 to 40 letters');
  static String get startUsing => _t('শুরু করুন', 'Get started');
  static String get loginBadCode => _t('কোডটা মেলেনি। অ্যাডমিনের কাছ থেকে সঠিক কোড নিন।', 'Wrong code. Get the right code from the admin.');
  static String get loginNoNetwork => _t('ইন্টারনেট সংযোগ নেই। আবার চেষ্টা করুন।', 'No internet connection. Try again.');
  static String get loginNotEnabled => _t(
    'লগইন এখনো চালু হয়নি (Firebase-এ Email/Password চালু করুন)',
    'Login is not enabled yet (turn on Email/Password in Firebase)',
  );
  static String get loginFailed => _t('কিছু একটা সমস্যা হয়েছে। আবার চেষ্টা করুন।', 'Something went wrong. Try again.');
  static String get account => _t('আমার অ্যাকাউন্ট', 'My account');
  static String get logout => _t('লগআউট', 'Log out');
  static String get waitingTitle => _t('অ্যাডমিনের অনুমোদনের অপেক্ষায়', 'Waiting for admin approval');
  static String get waitingBody => _t(
    'আপনার আবেদন জমা হয়েছে। অ্যাডমিন অনুমোদন দিলেই এই পাতা নিজে থেকে বদলে যাবে, অ্যাপ বন্ধ করার দরকার নেই।',
    'Your application is in. This page changes by itself once the admin approves; no need to close the app.',
  );

  // ---------- চালকের আবেদন ও অনলাইন (ধাপ ৪) ----------
  static String get applyTitle => _t('চালক হিসেবে আবেদন', 'Apply as a driver');
  static String get applyStep1 => _t('ধাপ ১/২ · আপনার তথ্য', 'Step 1/2 · Your details');
  static String get applyStep2 => _t('ধাপ ২/২ · কাগজের ছবি', 'Step 2/2 · Document photos');
  static String get phoneFromLogin => _t('ফোন নম্বর (লগইন থেকে)', 'Phone number (from login)');
  static String get nameWord => _t('নাম', 'Name');
  static String get whatDrive => _t('কী চালান?', 'What do you drive?');
  static String get plateLabel => _t('বাইকের নম্বর', 'Bike number');
  static String get plateHint => _t('যেমন: কুষ্টিয়া-হ ১২-৩৪৫৬', 'Example: Kushtia-Ha 12-3456');
  static String get modelLabel => _t('বাইকের মডেল ও রং', 'Bike model and colour');
  static String get plateMissing => _t('বাইকের নম্বরটা পুরো লিখুন', 'Enter the full bike number');
  static String get modelMissing => _t('বাইকের মডেল ও রং লিখুন', 'Enter the bike model and colour');
  static String get nextStep => _t('পরের ধাপ', 'Next step');
  static String get docNidFront => _t('NID সামনের পাশ', 'NID front side');
  static String get docNidBack => _t('NID পেছনের পাশ', 'NID back side');
  static String get docGiven => _t('দেওয়া হয়েছে', 'Added');
  static String get docTake => _t('ছবি তুলুন', 'Take photo');
  static String get fromCamera => _t('ক্যামেরায় তুলুন', 'Use the camera');
  static String get fromGallery => _t('গ্যালারি থেকে নিন', 'Choose from gallery');
  static String get photoFailed => _t('ছবি নেওয়া যায়নি। ক্যামেরার অনুমতি দেখে আবার চেষ্টা করুন।', "Couldn't get the photo. Check the camera permission and try again.");
  static String get photoTooBig => _t('ছবিটা অনেক বড়। ক্যামেরায় নতুন করে তুলুন।', 'The photo is too large. Take a new one with the camera.');
  static String plateOf(String v) => v == 'bike' ? plateLabel : v == 'auto' ? _t('অটোর নম্বর', 'Auto number') : _t('কারের নম্বর', 'Car number');
  static String plateHintOf(String v) => switch (v) {
    'auto' => _t('যেমন: পৌর ১২৩৪', 'Example: Pouro 1234'),
    'car' => _t('যেমন: কুষ্টিয়া-গ ১২-৩৪৫৬', 'Example: Kushtia-Ga 12-3456'),
    _ => plateHint,
  };
  static String modelOf(String v) => switch (v) {
    'auto' => _t('অটোর রং ও ধরন', 'Auto colour and type'),
    'car' => _t('কারের মডেল ও রং', 'Car model and colour'),
    _ => modelLabel,
  };
  static String plateMissingOf(String v) =>
      v == 'bike' ? plateMissing : _t('গাড়ির নম্বরটা পুরো লিখুন', 'Enter the full vehicle number');
  static String modelMissingOf(String v) =>
      v == 'bike' ? modelMissing : _t('গাড়ির ধরন ও রং লিখুন', 'Enter the vehicle type and colour');
  static String ownOnly(String v) => switch (v) {
    'auto' => _t(
      'আপাতত শুধু নিজের অটো দিয়ে আবেদন করা যাবে। রেজিস্ট্রেশন না থাকলে পৌরসভার কাগজ দিন।',
      'For now you can apply only with your own auto. If it has no registration, give the municipality paper.',
    ),
    'car' => _t(
      'আপাতত শুধু নিজের নামে রেজিস্ট্রেশন করা কার দিয়ে আবেদন করা যাবে।',
      'For now you can apply only with a car registered in your own name.',
    ),
    _ => ownBikeOnly,
  };
  static String docPlateOf(String v) => switch (v) {
    'auto' => _t('অটোর পেছনের ছবি (নম্বরসহ)', 'Back of the auto (with number)'),
    'car' => _t('কারের পেছনের ছবি (নম্বর প্লেটসহ)', 'Back of the car (with number plate)'),
    _ => docBikePlate,
  };
  static String docPaperOf(String v) =>
      v == 'auto' ? _t('রেজিস্ট্রেশন বা পৌরসভার কাগজ', 'Registration or municipality paper') : docBikeReg;
  static String get docBikePlate => _t('বাইকের পেছনের ছবি (নম্বর প্লেটসহ)', 'Back of the bike (with number plate)');
  static String get docBikeReg => _t('রেজিস্ট্রেশনের কাগজ বা স্মার্ট কার্ড', 'Registration paper or smart card');
  static String get ownBikeOnly => _t(
    'আপাতত শুধু নিজের নামে রেজিস্ট্রেশন করা বাইক দিয়ে আবেদন করা যাবে।',
    'For now you can apply only with a bike registered in your own name.',
  );
  static String get docsMissing => _t('ছয়টা ছবিই দিতে হবে', 'All six photos are needed');
  static String get submitApplication => _t('আবেদন জমা দিন', 'Submit application');
  static String sendingDocs(int n, int all) => _t('ছবি পাঠানো হচ্ছে… ${digits(n)}/${digits(all)}', 'Sending photos… $n/$all');
  static String get submitFailed => _t('জমা হয়নি। ইন্টারনেট দেখে আবার চাপুন, যেগুলো গেছে সেগুলো আবার পাঠাতে হবে না।', 'Not submitted. Check the internet and try again; photos already sent are kept.');
  static String get returnedTitle => _t('আবেদন ফেরত এসেছে', 'Application returned');
  static String get returnedHint => _t('ঠিক করে আবার জমা দিন', 'Fix it and submit again');
  static String get liveOnlineHint => _t('আপনার লোকেশন পাঠানো হচ্ছে', 'Your location is being shared');
  static String get liveOfflineHint => _t('অনলাইন হতে চাপুন', 'Tap to go online');
  static String get goingOnline => _t('অনলাইন হচ্ছে…', 'Going online…');
  static String get onlineNoNetwork => _t('ইন্টারনেট সংযোগ নেই, তাই অনলাইন হওয়া যায়নি', "No internet connection, so you couldn't go online");
  static String get onlineNotAllowed => _t('অ্যাডমিনের অনুমোদন মেলেনি। অ্যাডমিনকে আবার অনুমোদন দিতে বলুন।', 'Approval not found. Ask the admin to approve you again.');
  static String get wentOffline => _t('লোকেশন পাওয়া যাচ্ছে না, তাই অফলাইন করা হয়েছে। আবার অনলাইন হন।', 'Location stopped, so you were set offline. Go online again.');
  static String get onlineNoticeTitle => _t('আপনি অনলাইনে আছেন', 'You are online');
  static String get onlineNoticeText => _t('Cholo Bazar BD Driver আপনার লোকেশন পাঠাচ্ছে', 'Cholo Bazar BD Driver is sharing your location');
  static String get noRidesYet => _t('এখনো কোনো রাইড নেই। রাইড চালু হলে এখানে হিসাব দেখাবে।', 'No rides yet. Your records will show here once rides start.');
  static String get noNoticesYet => _t('এখনো কোনো ঘোষণা নেই', 'No notices yet');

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
    'Driver in ${digits(minutes)} min · ${digits(seats)} ${seats == 1 ? 'seat' : 'seats'}',
  );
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

  // ---------- প্রোমো আর ঘোষণা (ধাপ ৭) ----------
  static String promoOffer(int percent, int most) =>
      _t('${digits(percent)}% ছাড়, সর্বোচ্চ ${taka(most)}', '$percent% off, up to ${taka(most)}');
  static String promoLine(String code, DateTime until) => _t(
    'প্রোমো কোড: $code · ${digits('${until.day}/${until.month}')} পর্যন্ত',
    'Promo code: $code · until ${until.day}/${until.month}',
  );
  static String get promoHint => _t('প্রোমো কোড', 'Promo code');
  static String get promoApply => _t('লাগান', 'Apply');
  static String get promoRemove => _t('কোড সরান', 'Remove code');
  static String promoApplied(String code) => _t('$code লাগানো হয়েছে', '$code applied');
  static String get promoUnknown => _t('এই কোড চালু নেই বা মেয়াদ শেষ', 'This code is not active or has expired');
  static String get promoUsed => _t('এই কোড আপনি আগেই ব্যবহার করেছেন', 'You have already used this code');
  static String get fareWord => _t('ভাড়া', 'Fare');
  static String get discountWord => _t('ছাড়', 'Discount');
  static String get youPay => _t('দিতে হবে', 'You pay');
  static String get newsTitle => _t('ঘোষণা', 'Notices');
  static String get newsFailed => _t('ঘোষণা আনা যায়নি। ইন্টারনেট দেখে আবার আসুন।', 'Could not load notices. Check your internet.');

  // ---------- ম্যাপ, গন্তব্য ও ভাড়া (ধাপ ৩) ----------
  static String nearPlace(String name) => _t('$name-এর কাছে', 'Near $name');
  static String get pointOnMap => _t('ম্যাপে দেখানো জায়গা', 'Point on the map');
  static String get yourPlace => _t('আপনার জায়গা: ', 'Your location: ');
  static String get myCurrentPlace => _t('আমার বর্তমান জায়গা', 'My current location');
  static String get locating => _t('আপনার লোকেশন খোঁজা হচ্ছে…', 'Finding your location…');
  static String get locationOff => _t('ফোনের লোকেশন বন্ধ। চালু করতে চাপুন', 'Location is off. Tap to turn it on');
  static String get locationDenied => _t('লোকেশনের অনুমতি দিতে চাপুন', 'Tap to allow location');
  static String get locationFailed => _t('লোকেশন পাওয়া যায়নি। আবার চাপুন', 'Location not found. Tap to retry');
  static String get whereFrom => _t('কোথা থেকে উঠবেন?', 'Pickup from where?');
  static String get pickOnMap => _t('ম্যাপে দেখিয়ে দিন', 'Choose on the map');
  static String get confirmPlace => _t('এই জায়গাটা ঠিক আছে', 'Confirm this place');
  static String get moveMapHint => _t('ম্যাপ সরিয়ে পিনটা ঠিক জায়গায় আনুন', 'Move the map to place the pin');
  static String get noPlaceFound => _t(
    'এই নামে কিছু পাওয়া যায়নি। অন্যভাবে লিখুন, বা ম্যাপে দেখিয়ে দিন।',
    'Nothing found. Try another spelling or choose on the map.',
  );
  static String get searchFailed => _t('খোঁজা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', 'Search failed. Check your internet.');
  static String get findingRoute => _t('রাস্তা আর ভাড়া বের করা হচ্ছে…', 'Finding route and fare…');
  static String get routeFailed => _t('রাস্তা বা ভাড়া পাওয়া যায়নি।', 'Could not get the route or fare.');
  static String get tooFar => _t('জায়গাটা অনেক দূরে। ${digits(AppRules.now.maxKm)} কিমির ভেতরে গন্তব্য দিন।', 'Too far. Choose a place within ${AppRules.now.maxKm} km.');
  static String get tooNear => _t('ওঠার জায়গা আর গন্তব্য প্রায় একই।', 'Pickup and destination are almost the same.');
  static String get tryAgain => _t('আবার চেষ্টা করুন', 'Try again');
  static String tripLine(num km, int min) =>
      _t('${digits(plain(km))} কিমি · ${digits(min)} মিনিট', '${plain(km)} km · $min min');
  static String get baseFare => _t('বেস ভাড়া', 'Base fare');
  static String kmFare(num km, num rate) => _t('${digits(plain(km))} কিমি × ৳${digits(plain(rate))}', '${plain(km)} km × ৳${plain(rate)}');
  static String minFare(int min, num rate) => _t('${digits(min)} মিনিট × ৳${digits(plain(rate))}', '$min min × ৳${plain(rate)}');
  static String get cashOnly => _t('নগদ পেমেন্ট', 'Cash payment');
  static String vehicleOff(String id) => id == 'bike'
      ? _t('বাইক এখন বন্ধ আছে, একটু পরে দেখুন', 'Bike rides are off right now. Please check later.')
      : _t('${vehicleName(id)} এখনো চালু হয়নি, শিগগির আসছে', '${vehicleName(id)} is not available yet. Coming soon.');
  static String vehicleGone(String id, String other) => _t(
    '${vehicleName(id)} এখন বন্ধ আছে, তাই ${vehicleName(other)}${other == 'auto' ? 'র' : 'ের'} ভাড়া দেখানো হলো',
    '${vehicleName(id)} is off right now, so this is the ${vehicleName(other).toLowerCase()} fare',
  );
  static String get ridesOff => _t('রাইড এখন বন্ধ আছে, একটু পরে আবার দেখুন', 'Rides are off right now. Please try again later.');
  static String seats(String id, int n) => id == 'auto'
      ? _t('পুরো অটো, ${digits(n)} জন', 'Whole auto, ${digits(n)} seats')
      : _t('${digits(n)} জন', '${digits(n)} ${n == 1 ? 'seat' : 'seats'}');
  static String get pickVehicle => _t('গাড়ি বাছুন', 'Choose a vehicle');
  static String get bookFailed => _t('বুক করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', 'Booking failed. Check your internet and try again.');
  static String get fareChanged => _t('ভাড়া নতুন করে হিসাব হয়েছে। দেখে আবার বুক করুন।', 'The fare was recalculated. Check it and book again.');
  static String get cancelFailed => _t('বাতিল করা যায়নি। আবার চেষ্টা করুন।', 'Could not cancel. Try again.');

  // ---------- আসল রাইড (ধাপ ৫) ----------
  static String get searchLive => _t('কাছের চালক খোঁজা হচ্ছে…', 'Finding a driver nearby…');
  static String get searchLiveHint => _t('চালক রাজি না হওয়া পর্যন্ত অ্যাপটা খোলা রাখুন', 'Keep the app open until a driver accepts');
  static String askingDriver(int n) =>
      _t('${digits(n)} নম্বর চালককে জিজ্ঞেস করা হচ্ছে। অ্যাপটা খোলা রাখুন।', 'Asking driver ${digits(n)}. Keep the app open.');
  static String get searchTrouble => _t('ইন্টারনেট সমস্যা, আবার চেষ্টা চলছে…', 'Internet problem, trying again…');
  static String get noDriverTitle => _t('এখন কাছে কোনো চালক নেই', 'No driver nearby right now');
  static String get noDriverHint => _t('একটু পরে আবার খুঁজুন। আপনার বুকিং আর ভাড়া রাখা আছে।', 'Try again in a little while. Your booking and fare are kept.');
  static String get searchAgain => _t('আবার খুঁজুন', 'Search again');
  static String get driverOnWay => _t('চালক আসছেন', 'Your driver is coming');
  static String driverInMinutes(int n) => _t('চালক ${digits(n)} মিনিটে আসছেন', 'Driver arriving in ${digits(n)} min');
  static String get driverHere => _t('চালক এসে গেছেন', 'Your driver is here');
  static String minutes(int n) => _t('${digits(n)} মিনিট', '${digits(n)} min');
  static String kmLeft(num km) => _t('বাকি ${digits(plain(km))} কিমি', '${plain(km)} km left');
  static String etaTo(String place, int n) => _t('$place পৌঁছাতে প্রায় ${digits(n)} মিনিট', 'About ${digits(n)} min to $place');
  static String get newPerson => _t('নতুন', 'New');
  static String get callFailed => _t('ফোনের কল বা মেসেজ খোলা যায়নি', "Couldn't open calls or messages");
  static String get noShowForRider => _t('চালক ${digits(AppRules.now.noShow)} মিনিট অপেক্ষা করে রাইড বাতিল করেছেন', 'The driver waited ${AppRules.now.noShow} min and cancelled the ride');
  static String get closedByAdmin => _t('অ্যাডমিন রাইডটা বন্ধ করেছেন', 'The admin closed this ride');
  static String get ratingNotSaved => _t('রেটিং জমা হয়নি, তবে রাইড ঠিকমতো শেষ হয়েছে', "Your rating wasn't saved, but the ride is complete");
  static String get actionFailed => _t('হয়নি। ইন্টারনেট দেখে আবার চাপুন।', "That didn't work. Check the internet and try again.");
  static String get requestGone => _t('রিকোয়েস্টটা আর নেই', 'That request is no longer available');
  static String get riderCancelled => _t('যাত্রী রাইড বাতিল করেছেন', 'The passenger cancelled the ride');
  static String get pinWrong => _t('পিন মেলেনি। ৪ অঙ্কের পিনটা আবার শুনে নিন।', "PIN doesn't match. Ask for the 4-digit PIN again.");
  static String get tooEarlyNoShow => _t('এখনো ${digits(AppRules.now.noShow)} মিনিট হয়নি, একটু পরে আবার চাপুন', "It hasn't been ${AppRules.now.noShow} min yet. Try again shortly.");
  static String requestInfo(num away, num km) =>
      _t('আপনার থেকে ${digits(plain(away))} কিমি দূরে · রাইড ${digits(plain(km))} কিমি', '${plain(away)} km from you · Ride ${plain(km)} km');
  static String awayInfo(String place, num away) => _t('$place · ${digits(plain(away))} কিমি', '$place · ${plain(away)} km');
  static String destinationIs(String place) => _t('গন্তব্য: $place', 'Destination: $place');
  static String dayTime(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12, m = d.minute.toString().padLeft(2, '0');
    final day = _t('${digits(d.day)}/${digits(d.month)}/${digits(d.year)}', '${d.day}/${d.month}/${d.year}');
    final part = switch (d.hour) { < 4 => 'রাত', < 12 => 'সকাল', < 16 => 'দুপুর', < 18 => 'বিকেল', < 20 => 'সন্ধ্যা', _ => 'রাত' };
    return _t('$day, $part ${digits(h)}:${digits(m)}', '$day, $h:$m ${d.hour < 12 ? 'am' : 'pm'}');
  }

  // ---------- অভিযোগ (ধাপ ৬) ----------
  static String get complain => _t('অভিযোগ জানান', 'Report a problem');
  static String get complaintTitle => _t('কী সমস্যা হয়েছে?', 'What went wrong?');
  static String get complaintHint => _t('একটু খুলে লিখুন', 'Tell us a little more');
  static String get complaintSend => _t('অভিযোগ পাঠান', 'Send report');
  static String get complaintPick => _t('আগে একটা কারণ বাছুন', 'Choose a reason first');
  static String get complaintWrite => _t('কী হয়েছে, লিখে জানান', 'Please write what happened');
  static String get complaintSent => _t('অভিযোগ পৌঁছে গেছে। আমরা দেখব।', "Report sent. We'll look into it.");
  static String get complaintAlready => _t('এই রাইড নিয়ে আগেই অভিযোগ জানানো হয়েছে', 'You already reported this ride');
  static String complaintKind(String k) => switch (k) {
    'overcharge' => _t('বেশি ভাড়া চেয়েছেন', 'Asked for extra money'),
    'behaviour' => _t('খারাপ ব্যবহার', 'Bad behaviour'),
    'unsafe' => _t('বিপজ্জনক চালানো', 'Unsafe driving'),
    'lostItem' => _t('জিনিস ফেলে গেছে', 'Item left behind'),
    'notPaid' => _t('ভাড়া দেননি', "Didn't pay"),
    'wrongPlace' => _t('ভুল জায়গা দেওয়া', 'Wrong location given'),
    _ => _t('অন্য কিছু', 'Something else'),
  };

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
  static String get rideEta =>
      _t('কুষ্টিয়া রেলস্টেশন পৌঁছাতে প্রায় ১৪ মিনিট', 'About 14 min to Kushtia Railway Station');
  static String get minutesLeft => _t('১৪ মিনিট', '14 min');
  static String get distanceLeft => _t('বাকি ৩.১ কিমি', '3.1 km left');
  static String get arrived => _t('গন্তব্যে পৌঁছেছি (ডেমো)', 'I have arrived (demo)');

  // ---------- রাইড শেষ ----------
  static String get rideFinished => _t('রাইড শেষ হয়েছে', 'Ride completed');
  static String get rateDriver => _t('চালককে রেটিং দিন', 'Rate your driver');
  static String stars(int n) => _t('${digits(n)} তারা', '${digits(n)} ${n == 1 ? 'star' : 'stars'}');
  static String ratingLabel(int n) => switch (n) {
    1 => _t('খুব খারাপ', 'Very bad'),
    2 => _t('খারাপ', 'Bad'),
    3 => _t('মোটামুটি', 'Okay'),
    4 => _t('ভালো', 'Good'),
    5 => _t('চমৎকার', 'Excellent'),
    _ => '',
  };
  static String totalFareWith(String pay) => _t('মোট ভাড়া · $pay', 'Total fare · $pay');

  // ---------- পার্সেল ----------
  static String get sendParcel => _t('পার্সেল পাঠান', 'Send a parcel');
  static String get from => _t('কোথা থেকে', 'From');
  static String get to => _t('কোথায় যাবে', 'To');
  static String get receiverAddress => _t('প্রাপকের ঠিকানা', "Receiver's address");
  static String get receiverPhone => _t('প্রাপকের ফোন', "Receiver's phone");
  static String get phoneHint => _t('০১XXXXXXXXX', '01XXXXXXXXX');
  static String get receiverName => _t('প্রাপকের নাম', "Receiver's name");
  static String get parcelWhat => _t('কী পাঠাবেন', 'What are you sending');
  static String get parcelWhatHint => _t('যেমন: কাগজপত্র, কাপড়', 'e.g. papers, clothes');
  static String get parcelWeight => _t('ওজন', 'Weight');
  static String upToKg(int n) => _t('${digits(n)} কেজি পর্যন্ত', 'Up to $n kg');
  static String get seeCharge => _t('চার্জ দেখুন', 'See the charge');
  static String get choosePlace => _t('জায়গা বাছতে চাপুন', 'Tap to choose a place');
  static String get needPlaces => _t('কোথা থেকে আর কোথায়, দুটোই বাছুন', 'Choose both places');
  static String get needWhat => _t('কী পাঠাবেন লিখুন', 'Write what you are sending');
  static String get needName => _t('প্রাপকের নাম লিখুন', "Write the receiver's name");
  static String get needBdPhone => _t('সঠিক বাংলাদেশি নম্বর দিন, যেমন ০১XXXXXXXXX', 'Enter a valid Bangladeshi number, e.g. 01XXXXXXXXX');
  static String get weightExtra => _t('ওজনের জন্য বাড়তি', 'Extra for weight');
  static String get parcelPayNote =>
      _t('নগদ টাকা দেবেন পার্সেল দেওয়ার সময়, চালকের হাতে', 'Pay the driver in cash when you hand over the parcel');
  static String get parcelOff => _t('পার্সেল সেবা এখন বন্ধ আছে', 'Parcel delivery is off right now');
  static String sendParcelFor(int n) => _t('পার্সেল পাঠান · ${taka(n)}', 'Send parcel · ${taka(n)}');
  static String get handoverPin => _t('পার্সেল দেওয়ার পিন', 'Handover PIN');
  static String get tellParcelPin => _t('পার্সেল আর টাকা দিয়ে নম্বরটা বলুন', 'Tell it after giving the parcel and cash');
  static String get parcelGoing => _t('পার্সেল যাচ্ছে', 'Parcel on the way');
  static String get parcelDone => _t('পার্সেল পৌঁছে গেছে', 'Parcel delivered');
  static String get totalChargeCash => _t('মোট চার্জ · নগদ', 'Total charge · Cash');
  static String receiverLine(String name, String phone) => _t('প্রাপক: $name · ${digits(phone)}', 'Receiver: $name · $phone');
  static String parcelLine(String what, int kg) => '$what · ${upToKg(kg)}';

  // ---------- চালকের কাছে পার্সেল ----------
  static String get newParcel => _t('নতুন পার্সেল', 'New parcel');
  static String get goingToSender => _t('প্রেরকের কাছে যাচ্ছেন', 'Going to the sender');
  static String get atSender => _t('পার্সেল বুঝে নিন', 'Collect the parcel');
  static String get reachedSender => _t('প্রেরকের কাছে পৌঁছেছি', "I've reached the sender");
  static String get startParcel => _t('পার্সেল নিয়েছি, রওনা দিন', 'Got the parcel, start');
  static String get enterSenderPin => _t('টাকা আর পার্সেল নিয়ে প্রেরকের পিন দিন', "Take the cash and parcel, then enter the sender's PIN");
  static String get parcelGiven => _t('প্রাপককে দিয়েছি', 'Given to the receiver');
  static String get receiverWord => _t('প্রাপক', 'Receiver');
  static String get cashFromSender => _t('প্রেরকের কাছ থেকে নেবেন', 'Collect from the sender');
  static String get cashTaken => _t('প্রেরকের কাছ থেকে নেওয়া নগদ', 'Cash taken from the sender');
  static String get senderMissing => _t('প্রেরককে পাওয়া যায়নি, বাতিল', "Sender not found, cancel");
  static String get rateSender => _t('প্রেরককে রেটিং দিন', 'Rate the sender');
  static String get parcelCancelled => _t('প্রেরক পার্সেল বাতিল করেছেন', 'The sender cancelled the parcel');

  // ---------- দুই ট্যাব, সেবা আর অর্ডারের ইতিহাস ----------
  static String get tabRide => _t('রাইড', 'Ride');
  static String get tabServices => _t('বাজার ও সেবা', 'Bazar & services');
  static String get groupFood => _t('খাবার ও কেনাকাটা', 'Food & shopping');
  static String get groupSend => _t('পাঠানো', 'Sending');
  static String get bazar => _t('বাজার', 'Bazar');
  static String get medicine => _t('ওষুধ', 'Medicine');
  static String get soon => _t('শিগগির', 'Soon');
  static String get soonNote => _t('এই সেবা শিগগির আসছে', 'This service is coming soon');
  static String get myOrders => _t('আমার অর্ডার', 'My orders');
  static String get noOrders => _t('এখনো কোনো অর্ডার নেই', 'No orders yet');
  static String get ordersFailed => _t('অর্ডার আনা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', "Couldn't load your orders. Check the internet and try again.");
  static String get allWord => _t('সব', 'All');
  static String get orderCount => _t('শেষ হয়েছে', 'Completed');
  static String get spentTotal => _t('মোট খরচ', 'Total spent');
  static String get statusDone => _t('শেষ হয়েছে', 'Completed');
  static String get statusCancelled => _t('বাতিল', 'Cancelled');
  static String get statusRunning => _t('চলছে', 'In progress');
  static String get driverWord => _t('চালক', 'Driver');

  // ---------- দোকান থেকে কেনা ----------
  static String get searchShop => _t('দোকান খুঁজুন', 'Search shops');
  static String get foodShops => _t('খাবারের দোকান', 'Food shops');
  static String get groceryShops => _t('মুদি দোকান', 'Grocery shops');
  static String get noShops => _t('কাছে এখনো কোনো দোকান নেই', 'No shops nearby yet');
  static String get noShopFound => _t('এই নামে কোনো দোকান পাওয়া যায়নি', 'No shop found with this name');
  static String get shopsFailed => _t('দোকানের তালিকা আনা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', "Couldn't load the shops. Check the internet and try again.");
  static String get openWord => _t('খোলা', 'Open');
  static String get closedWord => _t('বন্ধ', 'Closed');
  static String opensAtTime(int minutes) => _t('${clock(minutes)}-এ খুলবে', 'Opens at ${clock(minutes)}');
  static String kmAway(double km) => _t('${digits(km)} কিমি', '$km km');
  static String get storeEmpty => _t('এই দোকানে এখনো কোনো পণ্য নেই', 'This shop has no products yet');
  static String get shopNowClosed => _t('দোকান এখন বন্ধ', 'The shop is closed now');
  static String get cartReplaced =>
      _t('এক অর্ডারে এক দোকান, তাই আগের দোকানের কার্ট খালি করা হলো', 'One shop per order, so the other cart was cleared');
  static String get cartFull => _t('এক অর্ডারে এর বেশি নেওয়া যায় না', "You can't add more to one order");
  static String get whereDeliver => _t('কোথায় পৌঁছে দেবে?', 'Where should we deliver?');
  static String get deliverHere => _t('পৌঁছে দেবে', 'Deliver to');
  static String get needDelivery => _t('কোথায় পৌঁছাবে সেটা ম্যাপে দেখিয়ে দিন', 'Set the delivery place on the map');
  static String get shopTooFar => _t('দোকান থেকে জায়গাটা বেশি দূরে', 'This place is too far from the shop');
  static String get ordersOff => _t('দোকান থেকে অর্ডার এখন বন্ধ আছে', 'Ordering is off right now');
  static String overLimit(int n) => _t(
    'এক অর্ডারে জিনিসের দাম সর্বোচ্চ ${taka(n)} হতে পারে',
    'You can order goods for up to ${taka(n)} at a time',
  );
  static String get goodsPrice => _t('জিনিসের দাম', 'Goods');
  static String get payOnHand => _t('নগদ টাকা দেবেন জিনিস হাতে পেয়ে', 'Pay in cash when you get the goods');
  static String get orderDenied =>
      _t('দোকান এর মধ্যে বন্ধ হয়েছে বা চার্জ বদলেছে। দেখে আবার চাপুন।', 'The shop has closed or the charge has changed. Check and try again.');

  // ---------- অর্ডারের অবস্থা ----------
  static String get orderWaiting => _t('দোকানের উত্তরের অপেক্ষা', 'Waiting for the shop');
  static String get orderWaitingHint => _t('দোকান অর্ডারটা দেখে নেবে', 'The shop will check your order');
  static String get orderCooking => _t('দোকান তৈরি করছে', 'The shop is getting it ready');
  static String get orderSearching => _t('চালক খোঁজা হচ্ছে', 'Looking for a driver');
  static String get orderToShop => _t('চালক দোকানে যাচ্ছেন', 'The driver is going to the shop');
  static String get orderAtShop => _t('চালক দোকানে আছেন', 'The driver is at the shop');
  static String get orderComing => _t('চালক জিনিস নিয়ে আসছেন', 'The driver is on the way to you');
  static String get stepTaken => _t('দোকান অর্ডার নিয়েছে', 'Shop accepted');
  static String get stepReady => _t('তৈরি হয়েছে', 'Ready');
  static String get stepComing => _t('চালক জিনিস নিয়ে আসছেন', 'Driver on the way');
  static String get stepGot => _t('হাতে পেয়েছেন', 'Received');
  static String get orderPin => _t('হাতে পাওয়ার পিন', 'Delivery PIN');
  static String get tellOrderPin => _t('জিনিস হাতে পেয়ে তবেই বলুন', 'Tell it only after you get the goods');
  static String get orderLateNote =>
      _t('দোকান নেওয়ার পর ${digits(AppRules.now.patience)} মিনিটেও চালক না এলে এখানে বাতিল করা যাবে', 'If no driver comes within ${AppRules.now.patience} minutes, you can cancel here');
  static String get cancelOrder => _t('অর্ডার বাতিল করুন', 'Cancel the order');
  static String get orderArrived => _t('অর্ডার পৌঁছে গেছে', 'Order delivered');
  static String get orderPaid => _t('মোট দিয়েছেন · নগদ', 'Total paid · Cash');
  static String get orderRefused => _t('দোকান অর্ডারটা নিতে পারেনি', "The shop couldn't take the order");
  static String get orderReturned =>
      _t('আপনাকে পাওয়া যায়নি, তাই জিনিস দোকানে ফেরত গেছে', "You couldn't be reached, so the goods went back to the shop");
  static String get orderNotReady =>
      _t('দোকান জিনিস দিতে পারেনি, তাই অর্ডার বাতিল হয়েছে', "The shop couldn't hand over the goods, so the order was cancelled");
  static String get callShop => _t('দোকানে কল', 'Call the shop');
  static String get shopWord => _t('দোকান', 'Shop');
  static String get itemsWord => _t('জিনিস', 'Items');

  // ---------- ওষুধ ----------
  static String get pharmacies => _t('ফার্মেসি', 'Pharmacies');
  static String get noPharmacies => _t('কাছে এখনো কোনো ফার্মেসি নেই', 'No pharmacies nearby yet');
  static String get searchPharmacy => _t('ফার্মেসি খুঁজুন', 'Search pharmacies');
  static String get medicineOff => _t('ওষুধ ডেলিভারি শিগগির চালু হবে', 'Medicine delivery is coming soon');
  static String get rxTitle => _t('প্রেসক্রিপশনের ছবি', 'Prescription photo');
  static String get rxAdd => _t('ছবি তুলুন বা বাছুন', 'Take or choose a photo');
  static String get rxChange => _t('ছবি বদলান', 'Change the photo');
  static String get rxRemove => _t('ছবি সরান', 'Remove the photo');
  static String get rxPrivate =>
      _t('ছবি দেখবে শুধু এই ফার্মেসি আর অ্যাডমিন, চালক না', 'Only this pharmacy and the admin see it, not the driver');
  static String get rxSee => _t('প্রেসক্রিপশন দেখুন', 'See the prescription');
  static String get medNames => _t('ওষুধের নাম', 'Medicine names');
  static String get medNamesHint => _t('ছবি দিলে নাম না লিখলেও চলবে', 'You can skip the names if you add a photo');
  static String get medItem => _t('ওষুধ', 'Medicine');
  static String get medItemHint => _t('নাপা ৫০০', 'Napa 500');
  static String get medAnother => _t('আরেকটা ওষুধ', 'Another medicine');
  static String get medPriceBox => _t('দাম কত', 'Price');
  static String get medQtyHint => _t('১০টা', '10 pcs');
  static String get medNeedsRx =>
      _t('অ্যান্টিবায়োটিকের মতো ওষুধে প্রেসক্রিপশন লাগবেই', 'Medicines such as antibiotics need a prescription');
  static String get medEmpty => _t('প্রেসক্রিপশনের ছবি দিন বা ওষুধের নাম লিখুন', 'Add a prescription photo or write the medicine names');
  static String get medPriceLater => _t('ওষুধের দাম ফার্মেসি জানাবে', 'The pharmacy will tell you the price');
  static String get medSend => _t('ফার্মেসিতে পাঠান', 'Send to the pharmacy');
  static String get medDenied => _t(
    'ফার্মেসি এর মধ্যে বন্ধ হয়েছে বা চার্জ বদলেছে। দেখে আবার চাপুন।',
    'The pharmacy has closed or the charge has changed. Check and try again.',
  );
  static String get medPrice => _t('ওষুধের দাম', 'Medicines');
  static String get medWaiting => _t('ফার্মেসি দেখছে', 'The pharmacy is checking');
  static String get medWaitingHint => _t('দাম জানালে এখানেই দেখবেন', 'You will see the price here');
  static String get medPriced => _t('ফার্মেসি দাম জানিয়েছে', 'The pharmacy sent the price');
  static String get medPriceFinal => _t('এই দামই চূড়ান্ত, পরে আর বাড়বে না', 'This price is final and will not go up');
  static String get medConfirm => _t('ঠিক আছে, পাঠান', 'OK, send it');
  static String get medConfirmFailed => _t('পাঠানো যায়নি। ইন্টারনেট দেখে আবার চাপুন।', "Couldn't send. Check the internet and try again.");
  static String get medPacking => _t('ফার্মেসি প্যাকেট তৈরি করছে', 'The pharmacy is packing it');
  static String get stepMedPrice => _t('দাম নিশ্চিত হয়েছে', 'Price confirmed');
  static String get stepMedPacked => _t('প্যাকেট তৈরি', 'Packed');
  static String get medNone => _t('নেই', 'Not available');
  static String get medListFailed => _t('ওষুধের তালিকা আনা যায়নি', "Couldn't load the medicine list");
  static String get callPharmacy => _t('ফার্মেসিতে কল', 'Call the pharmacy');
  static String medRefused(String why) => switch (why) {
    'needRx' => _t('এই ওষুধে প্রেসক্রিপশন লাগবে, তাই ফার্মেসি অর্ডারটা নেয়নি', "This needs a prescription, so the pharmacy didn't take the order"),
    'unclear' => _t('প্রেসক্রিপশনের ছবি পড়া যায়নি। পরিষ্কার ছবি দিয়ে আবার পাঠান।', "The prescription photo couldn't be read. Send a clear one again."),
    '' => _t('ফার্মেসি অর্ডারটা নিতে পারেনি', "The pharmacy couldn't take the order"),
    _ => _t('ফার্মেসিতে ওষুধগুলো নেই', "The pharmacy doesn't have these medicines"),
  };

  // ফার্মেসির দিক
  static String get medNewOrder => _t('নতুন ওষুধের অর্ডার', 'New medicine order');
  static String get medSetPrices => _t('প্রতিটার দাম লিখুন, না থাকলে "নেই" চাপুন', 'Enter each price, or press "Not available"');
  static String get medAddRow => _t('প্রেসক্রিপশন দেখে যোগ করুন', 'Add from the prescription');
  static String get medSendPrice => _t('দাম পাঠান', 'Send the price');
  static String get medPriceMissing =>
      _t('প্রতিটা ওষুধের নাম আর দাম লিখুন, না থাকলে "নেই" চাপুন', 'Fill in every name and price, or press "Not available"');
  static String get medAllNone => _t('অন্তত একটা ওষুধের দাম দিন, নইলে "দেওয়া যাবে না" চাপুন', 'Price at least one medicine, or press "Can\'t supply"');
  static String get medCannot => _t('দেওয়া যাবে না', "Can't supply");
  static String get medWhy => _t('কেন দেওয়া যাবে না?', "Why can't you supply it?");
  static String medReason(String why) => switch (why) {
    'needRx' => _t('প্রেসক্রিপশন লাগবে', 'Needs a prescription'),
    'unclear' => _t('ছবি পড়া যাচ্ছে না', "Can't read the photo"),
    _ => _t('ওষুধ নেই', 'Not in stock'),
  };
  static String get medBuyerWait => _t('ক্রেতার উত্তরের অপেক্ষা', 'Waiting for the customer');
  static String get medPack => _t('প্যাকেট তৈরি করুন', 'Pack the order');
  static String get medSealNote => _t('প্যাকেট সিল করে চালককে দিন', 'Seal the packet before giving it to the driver');

  // চালকের দিক
  static String get medPacket => _t('ওষুধের প্যাকেট', 'Medicine packet');
  static String get payPharmacy => _t('ফার্মেসিকে দেবেন', 'Pay the pharmacy');
  static String get goingToPharmacy => _t('ফার্মেসিতে যাচ্ছেন', 'Going to the pharmacy');
  static String get takePacket => _t('ফার্মেসি থেকে প্যাকেট নিন', 'Take the packet from the pharmacy');
  static String get reachedPharmacy => _t('ফার্মেসিতে পৌঁছেছি', 'I reached the pharmacy');
  static String get gotPacket => _t('টাকা দিয়ে প্যাকেট নিয়েছি', 'Paid and got the packet');
  static String get packetGiven => _t('প্যাকেট দিয়েছি', 'Handed over the packet');
  static String get medPacketNote => _t('সিল করা প্যাকেট, খুলবেন না', 'Sealed packet, do not open it');

  // ---------- লিস্ট দিয়ে বাজার ----------
  static String get listBazar => _t('লিস্ট দিয়ে বাজার', 'Bazar by list');
  static String get listBazarSub => _t('যা লাগবে লিখুন, চালক কিনে এনে দেবেন', 'Write what you need and a driver will buy it');
  static String get whatNeeded => _t('কী কী লাগবে', 'What do you need?');
  static String get listItem => _t('জিনিস', 'Item');
  static String get listItemHint => _t('আলু', 'Potato');
  static String get itemQty => _t('কতটুকু', 'Amount');
  static String get itemQtyHint => _t('২ কেজি', '2 kg');
  static String get removeItem => _t('বাদ দিন', 'Remove');
  static String get addAnother => _t('আরেকটা জিনিস', 'Another item');
  static String get maxGoods => _t('সব মিলিয়ে সর্বোচ্চ কত টাকার?', 'At most how much in total?');
  static String get maxGoodsHint => _t('এর বেশি হলে চালক কিনবেন না', "The driver won't buy for more than this");
  static String get needItems => _t('অন্তত একটা জিনিস লিখুন', 'Write at least one item');
  static String get needLimit => _t('সর্বোচ্চ কত টাকার বাজার, লিখুন', 'Write the most you want to spend');
  static String limitTooHigh(int n) =>
      _t('এক লিস্টে সর্বোচ্চ ${taka(n)} লেখা যায়', 'You can write up to ${taka(n)} for one list');
  static String get whichMarket => _t('কোন বাজার থেকে', 'From which market');
  static String get needMarket => _t('কোন বাজার থেকে, সেটা বাছুন', 'Choose the market');
  static String get marketTooFar => _t('বাজার থেকে জায়গাটা বেশি দূরে', 'This place is too far from the market');
  static String get listOff => _t('লিস্ট দিয়ে বাজার এখন বন্ধ আছে', 'Bazar by list is off right now');
  static String upToTaka(int n) => _t('${taka(n)} পর্যন্ত', 'Up to ${taka(n)}');
  static String get errandFee => _t('বাজার করার চার্জ', 'Shopping charge');
  static String get mostYouPay => _t('সর্বোচ্চ দেবেন', 'You pay at most');
  static String get lessIfLess => _t('আসল বিল কম হলে কমই দেবেন। নগদ টাকা দেবেন জিনিস হাতে পেয়ে।', 'If the real bill is less, you pay less. Pay in cash when you get the goods.');
  static String get sendToBazar => _t('বাজার করতে পাঠান', 'Send to the bazar');
  static String get listDenied => _t('চার্জ বা সীমা বদলেছে। দেখে আবার চাপুন।', 'The charge or limit has changed. Check and try again.');
  static String get toMarket => _t('চালক বাজারে যাচ্ছেন', 'The driver is going to the market');
  static String get buyingNow => _t('চালক বাজার করছেন', 'The driver is shopping');
  static String get buyingHint => _t('কেনা শেষ হলে এখানে আসল দাম দেখবেন', 'The real prices will show here when done');
  static String get stepFound => _t('চালক পাওয়া গেছে', 'Driver found');
  static String get stepBought => _t('কেনা শেষ', 'Shopping done');
  static String get notFound => _t('পাননি', 'Not found');
  static String get seePhoto => _t('জিনিসের ছবি দেখুন', 'See the photo of the goods');
  static String get noPhoto => _t('ছবি আনা যায়নি', "Couldn't load the photo");
  static String get cancelList => _t('বাজার বাতিল করুন', 'Cancel');
  static String get listCannotCancel =>
      _t('চালক বাজারে পৌঁছে গেছেন, তাই আর বাতিল করা যাবে না। কিছু বলার থাকলে কল করুন।', 'The driver is at the market, so this can no longer be cancelled. Call the driver if you need anything.');
  static String get listNotBought => _t('চালক জিনিস কিনতে পারেননি, তাই বাজার বাতিল হয়েছে', "The driver couldn't buy the goods, so it was cancelled");
  static String get listArrived => _t('বাজার পৌঁছে গেছে', 'Your bazar has arrived');

  // ---------- চালকের কাছে বাজারের লিস্ট ----------
  static String newList(int n) => _t('বাজার করতে হবে · ${digits(n)}টা জিনিস', 'Shopping list · $n ${n == 1 ? 'item' : 'items'}');
  static String get ownMoney => _t('নিজের কাছে লাগবে', 'You need on hand');
  static String get yourCharge => _t('আপনার চার্জ', 'Your charge');
  static String get goodsPaidBack => _t('জিনিসের টাকা ক্রেতা ফেরত দেবেন', 'The customer pays you back for the goods');
  static String get goingToMarket => _t('বাজারে যাচ্ছেন', 'Going to the market');
  static String get reachedMarket => _t('বাজারে পৌঁছেছি', "I've reached the market");
  static String get buyList => _t('বাজার করুন', 'Buy the items');
  static String get realPrice => _t('কত নিল', 'Price');
  static String get notFoundMe => _t('পাইনি', 'Not found');
  static String get totalBill => _t('মোট কেনা', 'Total bought');
  static String customerLimit(int n) => _t('ক্রেতার সীমা ${taka(n)}', 'Customer limit ${taka(n)}');
  static String overCustomerLimit(int n) =>
      _t('ক্রেতার সীমা ${taka(n)}, এর বেশি কেনা যাবে না', "The customer's limit is ${taka(n)}, don't buy for more");
  static String get takeGoodsPhoto => _t('জিনিস বা রসিদের ছবি তুলুন', 'Take a photo of the goods or receipt');
  static String get retakePhoto => _t('আবার ছবি তুলুন', 'Take the photo again');
  static String get boughtAndGo => _t('কেনা শেষ, রওনা দিলাম', 'Done shopping, on my way');
  static String get fillEveryItem => _t('প্রতিটা জিনিসের দাম লিখুন, না পেলে "পাইনি" চাপুন', 'Write a price for every item, or press "Not found"');
  static String get nothingBought =>
      _t('কিছুই না পেলে ক্রেতাকে কল করে জানান, তারপর নিচের বোতামে বাতিল করুন', 'If you found nothing, call the customer, then cancel with the button below');
  static String get needPhoto => _t('আগে জিনিসের ছবি তুলুন', 'Take a photo of the goods first');
  static String listCancelIn(String time) => _t('কিছু না পেলে ${digits(time)} পর বাতিল করা যাবে', 'If you find nothing, you can cancel in $time');
  static String get nothingFoundCancel => _t('জিনিস পাওয়া যায়নি, বাতিল', 'Nothing found, cancel');
  static String get listBuyerMissing =>
      _t('ক্রেতাকে না পেলে কল করুন। তবু না পেলে জিনিস রেখে অ্যাডমিনকে জানান।', "If you can't find the customer, call them. If that fails, keep the goods and tell the admin.");
  static String get listCancelledDriver => _t('ক্রেতা বাজার বাতিল করেছেন', 'The customer cancelled the shopping');

  // ---------- দোকানদারের কাছে অর্ডার ----------
  static String get newOrder => _t('নতুন অর্ডার', 'New order');
  static String get takeOrder => _t('গ্রহণ করুন', 'Accept');
  static String get refuse => _t('বাদ', 'Refuse');
  static String get refuseAsk => _t('অর্ডারটা বাদ দেবেন?', 'Refuse this order?');
  static String get yesRefuse => _t('হ্যাঁ, বাদ দিন', 'Yes, refuse');
  static String get preparing => _t('তৈরি হচ্ছে', 'Getting ready');
  static String get readyCall => _t('তৈরি, চালক ডাকুন', 'Ready, call a driver');
  static String takeFromDriver(int n) =>
      _t('চালকের কাছ থেকে ${taka(n)} নগদ নিয়ে জিনিস দিন', 'Take ${taka(n)} cash from the driver, then hand over the goods');
  static String get goodsReturned => _t('চালক জিনিস ফেরত এনেছেন', 'The driver brought the goods back');
  static String returnedAsk(int n) => _t(
    'ক্রেতাকে না পাওয়ায় জিনিস ফেরত এলে চালককে ${taka(n)} ফেরত দিন। দিয়েছেন?',
    'If the goods came back because the customer was not found, give ${taka(n)} back to the driver. Done?',
  );
  static String get yesReturned => _t('হ্যাঁ, দিয়েছি', 'Yes, I did');
  static String priceDiffers(int n) => _t(
    'আপনার এখনকার দামে মোট ${taka(n)}। নেওয়ার আগে ক্রেতাকে কল করে মিলিয়ে নিন।',
    'At your current prices this is ${taka(n)}. Call the customer before accepting.',
  );
  static String get keepOpen =>
      _t('অর্ডার পেতে দোকান খোলা রেখে অ্যাপটাও খুলে রাখুন', 'Keep the shop on and this app open to get orders');
  static String get tabSales => _t('হিসাব', 'Accounts');
  static String get salesTitle => _t('এই মাসের বিক্রি', 'Sales this month');
  static String get noSales => _t('এই মাসে এখনো কোনো বিক্রি নেই', 'No sales this month yet');

  // ---------- চালকের কাছে দোকানের অর্ডার ----------
  static String get goingToShop => _t('দোকানে যাচ্ছেন', 'Going to the shop');
  static String get takeFromShop => _t('দোকান থেকে জিনিস নিন', 'Collect from the shop');
  static String get reachedShop => _t('দোকানে পৌঁছেছি', "I've reached the shop");
  static String get gotGoods => _t('টাকা দিয়ে জিনিস নিয়েছি', 'Paid and got the goods');
  static String get goodsGoing => _t('জিনিস নিয়ে যাচ্ছেন', 'Taking it to the customer');
  static String get payShop => _t('দোকানে দেবেন', 'Pay the shop');
  static String get takeFromBuyer => _t('ক্রেতার কাছ থেকে নেবেন', 'Collect from the customer');
  static String get enterBuyerPin => _t('টাকা নিয়ে ক্রেতার পিন দিন', "Take the cash, then enter the customer's PIN");
  static String get goodsGiven => _t('জিনিস দিয়েছি', 'Goods delivered');
  static String get buyerMissing => _t(
    'ক্রেতাকে না পেলে কল করুন। তবু না পেলে জিনিস দোকানে ফেরত দিয়ে টাকা ফেরত নিন, দোকান অর্ডারটা বন্ধ করবে।',
    "If you can't find the customer, call them. If that fails, return the goods to the shop, take your money back, and the shop will close the order.",
  );
  static String get shopNotReady => _t('দোকান জিনিস দিতে পারেনি, বাতিল', "Shop couldn't give the goods, cancel");
  static String shopWaitIn(String time) => _t(
    'আরো ${digits(time)} পর "দোকান জিনিস দিতে পারেনি" দিয়ে বাতিল করা যাবে',
    'You can cancel as "shop couldn\'t give the goods" in $time',
  );
  static String get orderCancelledDriver => _t('অর্ডারটা বাতিল হয়েছে', 'The order was cancelled');
  static String get goodsReturnedDriver => _t('জিনিস দোকানে ফেরত দেওয়া হয়েছে', 'The goods were returned to the shop');
  static String get rateBuyer => _t('ক্রেতাকে রেটিং দিন', 'Rate the customer');

  static String addToCart(String item) => _t('$item কার্টে যোগ করুন', 'Add $item to cart');
  static String items(int n) => _t('${digits(n)}টি আইটেম', '${digits(n)} ${n == 1 ? 'item' : 'items'}');
  static String viewCart(int n, int total) =>
      _t('${items(n)} · ${taka(total)} · কার্ট দেখুন', '${items(n)} · ${taka(total)} · View cart');
  static String get yourCart => _t('আপনার কার্ট', 'Your cart');
  static String get deliveryCharge => _t('ডেলিভারি চার্জ', 'Delivery charge');
  static String get total => _t('মোট', 'Total');
  static String payment(String method) => _t('পেমেন্ট: $method', 'Payment: $method');
  static String placeOrder(int total) => _t('অর্ডার করুন · ${taka(total)}', 'Place order · ${taka(total)}');
  static String removeFromCart(String item) => _t('$item একটা কমান', 'Remove one $item');

  // ---------- চালক মোড ----------
  static String get driverMode => _t('চালক মোড', 'Driver mode');
  static String get online => _t('অনলাইন', 'Online');
  static String get offline => _t('অফলাইন', 'Offline');
  static String get todayEarnings => _t('আজকের আয়', "Today's earnings");
  static String get todayRides => _t('আজকের রাইড', "Today's rides");
  static String rideCount(int n) => _t('${digits(n)}টি', digits(n));
  static String get offlineNote =>
      _t('আপনি অফলাইনে আছেন, রিকোয়েস্ট আসবে না', "You are offline, so no requests will come");
  static String get missedNote => _t(
    '${digits(AppRules.now.seconds)} সেকেন্ডে গ্রহণ করেননি, রিকোয়েস্টটা পরের কাছের চালকের কাছে চলে গেছে',
    'Not accepted in ${AppRules.now.seconds} seconds, so the request went to the next nearest driver',
  );
  static String get waitingNote => _t('নতুন রিকোয়েস্টের অপেক্ষায়…', 'Waiting for new requests…');
  static String get showRequestDemo => _t('নতুন রিকোয়েস্ট দেখান (ডেমো)', 'Show a new request (demo)');
  static String newRequestOf(String v) => v == 'bike'
      ? newRequest
      : _t('নতুন ${vehicleName(v)} রিকোয়েস্ট', 'New ${vehicleName(v).toLowerCase()} request');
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
  static String get startWithPin => _t('পিন দিয়ে রাইড শুরু', 'Start ride with PIN');
  static String get endRide => _t('রাইড শেষ করুন', 'End ride');
  static String pinMismatch(String pin) => _t(
    'পিন মেলেনি। যাত্রীর কাছ থেকে ৪ অঙ্কের পিনটা নিন (ডেমোতে ${digits(pin)})',
    "PIN doesn't match. Ask the passenger for the 4-digit PIN (demo: ${digits(pin)})",
  );

  // ---------- চালকের হোম (নতুন ডিজাইন) ----------
  static String get onlineHint => _t('রিকোয়েস্ট আসবে', 'Requests will come');
  static String get offlineHint => _t('রিকোয়েস্ট আসবে না', 'No requests will come');
  static String get commissionDue => _t('কমিশন পাওনা', 'Commission due');
  static String get commissionCredit => _t('আপনি পাবেন', 'You will get back');
  static String get blockedTitle => _t('অ্যাকাউন্ট আটকে আছে', 'Account paused');
  static String get blockedText =>
      _t('পাওনা জমা দিলে আবার অনলাইন হতে পারবেন', 'Pay your dues to go online again');
  static String promoForDriver(int discount, int cash) => _t(
    'প্রোমো ছাড় ${taka(discount)}: যাত্রী দেবেন ${taka(cash)}, বাকি ${taka(discount)} আপনার পাওনা থেকে কমবে',
    'Promo ${taka(discount)} off: the passenger pays ${taka(cash)}, and ${taka(discount)} comes off your dues',
  );
  static String fareToCommission(int fare) => _t('ভাড়া ${taka(fare)}', 'Fare ${taka(fare)}');
  static String limitOf(int n) => _t('সীমা ${taka(n)}', 'Limit ${taka(n)}');
  static String get secondsLeft => _t('সেকেন্ড বাকি', 'seconds left');
  static String get fareCash => _t('ভাড়া · নগদ', 'Fare · Cash');
  static String get menuEarnings => _t('আয়', 'Earnings');
  static String get menuHistory => _t('ইতিহাস', 'History');
  static String get menuNotices => _t('ঘোষণা', 'Notices');
  static String get menuProfile => _t('প্রোফাইল', 'Profile');

  // ---------- চালকের রাইড: যাত্রী, অপেক্ষা, ম্যাপ ----------
  static String get passengerName => _t('করিম উদ্দিন', 'Karim Uddin');
  static String get passengerInitial => _t('ক', 'K');
  static String get passengerRatingValue => _t('৪.৬', '4.6');
  static String get openMaps => _t('Google Maps-এ রাস্তা', 'Route in Google Maps');
  static String get mapsFailed => _t('Google Maps খোলা গেল না', "Couldn't open Google Maps");
  static String get callPassengerNote =>
      _t('আসল অ্যাপে এখানে যাত্রীকে কল যাবে', 'In the real app this will call the passenger');
  static String get arrivedAtPickup => _t('যাত্রীর কাছে পৌঁছেছি', "I've reached the passenger");
  static String get waitingForPassenger => _t('যাত্রীর জন্য অপেক্ষা', 'Waiting for the passenger');
  static String get passengerNotified =>
      _t('যাত্রীকে জানানো হয়েছে যে আপনি পৌঁছেছেন', 'The passenger has been told you have arrived');
  static String waitedFor(String time) => _t('অপেক্ষা: ${digits(time)}', 'Waiting: $time');
  static String noShowIn(String time) => _t(
    'আরো ${digits(time)} পর "যাত্রী আসেননি" দিয়ে বাতিল করা যাবে',
    'You can cancel as "passenger didn\'t come" in $time',
  );
  static String get noShowCancel => _t('যাত্রী আসেননি, রাইড বাতিল', "Passenger didn't come, cancel");
  static String get noShowDone => _t('রাইড বাতিল হয়েছে: যাত্রী আসেননি', "Ride cancelled: passenger didn't come");
  static String get skipWaitDemo => _t('৫ মিনিট পার করুন (ডেমো)', 'Skip 5 minutes (demo)');
  static String get collectCash => _t('নগদ নিতে হবে', 'Collect in cash');

  // ---------- রাইড শেষে যাত্রীকে রেটিং ----------
  static String get rideDone => _t('রাইড শেষ', 'Ride finished');
  static String get takeCash => _t('যাত্রীর কাছ থেকে নগদ নিন', 'Collect cash from the passenger');
  static String get ratePassenger => _t('যাত্রীকে রেটিং দিন', 'Rate the passenger');
  static String get ratePassengerHint =>
      _t('খারাপ আচরণ হলে কম তারা দিন, অ্যাডমিন দেখবেন', 'Give fewer stars for bad behaviour; the admin will check');
  static String get pickStarsFirst => _t('আগে তারা বাছুন', 'Choose the stars first');
  static String get submit => _t('জমা দিন', 'Submit');
  static String commissionAdded(int n) =>
      _t('এই রাইডের কমিশন ${taka(n)} পাওনায় যোগ হলো', 'Commission of ${taka(n)} for this ride was added to your dues');

  // ---------- আয়ের হিসাব ----------
  static String get periodToday => _t('আজ', 'Today');
  static String get periodWeek => _t('এই সপ্তাহ', 'This week');
  static String get periodMonth => _t('এই মাস', 'This month');
  static String get totalFare => _t('মোট ভাড়া', 'Total fares');
  static String get commissionWord => _t('কমিশন', 'Commission');
  static String get yourIncome => _t('আপনার আয়', 'Your income');
  static String get ridesWord => _t('রাইড', 'Rides');
  static List<String> get weekDays => bangla
      ? ['শনি', 'রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহ', 'শুক্র']
      : ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  static String get last7Days => _t('গত ৭ দিনের আয়', 'Income in the last 7 days');

  // ---------- রাইডের ইতিহাস (নমুনা) ----------
  static String get historyTitle => _t('রাইডের ইতিহাস', 'Ride history');
  static String get ratingFromPassenger => _t('যাত্রীর রেটিং', 'Passenger rating');
  static String get todayWord => _t('আজ', 'Today');
  static String get yesterdayWord => _t('গতকাল', 'Yesterday');

  /// নমুনা রাইড: সময়, কোথা থেকে, কোথায়
  static List<(String, String, String)> get demoTrips => [
    (
      _t('আজ, বিকেল ৪:১০', 'Today, 4:10 pm'),
      _t('চৌড়হাস মোড়', 'Chourhas Mor'),
      _t('কুষ্টিয়া রেলস্টেশন', 'Kushtia Railway Station'),
    ),
    (
      _t('আজ, দুপুর ২:৩৫', 'Today, 2:35 pm'),
      _t('মজমপুর গেট', 'Mojompur Gate'),
      _t('কুষ্টিয়া মেডিকেল কলেজ', 'Kushtia Medical College'),
    ),
    (_t('আজ, সকাল ১১:২০', 'Today, 11:20 am'), _t('থানাপাড়া', 'Thanapara'), _t('এনএস রোড', 'NS Road')),
    (_t('গতকাল, সন্ধ্যা ৭:০৫', 'Yesterday, 7:05 pm'), _t('কোর্টপাড়া', 'Courtpara'), _t('বড় বাজার', 'Boro Bazar')),
    (
      _t('গতকাল, বিকেল ৫:৪০', 'Yesterday, 5:40 pm'),
      _t('ইসলামিয়া কলেজ', 'Islamia College'),
      _t('চৌড়হাস মোড়', 'Chourhas Mor'),
    ),
  ];

  // ---------- প্রোফাইল ও কাগজ ----------
  static String get approvedByAdmin => _t('অ্যাডমিন অনুমোদিত', 'Approved by admin');
  static String get totalRides => _t('মোট রাইড', 'Total rides');
  static String get ratingWord => _t('রেটিং', 'Rating');
  static String get memberSince => _t('যোগ দিয়েছেন', 'Joined');
  static String get memberSinceValue => _t('ডিসে ২০২৬', 'Dec 2026');
  static String get bikeWord => _t('বাইক', 'Bike');
  static String get bikeModel => _t('মোটরসাইকেল · ১২৫ সিসি', 'Motorcycle · 125 cc');
  static String get documents => _t('কাগজপত্র', 'Documents');
  static String get docNid => _t('জাতীয় পরিচয়পত্র (NID)', 'National ID (NID)');
  static String get docLicense => _t('ড্রাইভিং লাইসেন্\u200Cস', 'Driving licence');
  static String get docBikePaper => _t('বাইকের রেজিস্ট্রেশন', 'Bike registration');
  static String get docPhoto => _t('নিজের ছবি', 'Your photo');
  static String get docApproved => _t('অনুমোদিত', 'Approved');
  static String get docsPrivateNote =>
      _t('আপনার কাগজ শুধু অ্যাডমিন দেখতে পারেন, যাত্রীরা না', 'Only the admin can see your documents, not passengers');

  // ---------- দোকানদার অ্যাকাউন্ট ----------
  static String get whoAreYou => _t('আপনি কে?', 'Who are you?');
  static String get customerType => _t('যাত্রী বা ক্রেতা', 'Rider or customer');
  static String get customerTypeSub => _t('রাইড নেব, অর্ডার করব', 'I will take rides and order');
  static String get shopType => _t('দোকানদার', 'Shopkeeper');
  static String get shopTypeSub => _t('জিনিস বা খাবার বিক্রি করব', 'I will sell goods or food');
  static String get typeLater =>
      _t('পরে "আমার অ্যাকাউন্ট" থেকেও দোকান খোলা যাবে', 'You can also open a shop later from "My account"');
  static String get useAs => _t('এখন কোন হিসেবে চালাবেন?', 'Use the app as');
  static String get asCustomer => _t('যাত্রী', 'Customer');
  static String get asShop => _t('দোকান', 'Shop');
  static String get useAsCustomer => _t('যাত্রী হিসেবে চালান', 'Use as a customer');
  static String get shopFood => _t('রেস্টুরেন্ট', 'Restaurant');
  static String get shopGrocery => _t('মুদি দোকান', 'Grocery');
  static String get shopPharmacy => _t('ফার্মেসি', 'Pharmacy');
  static String get docShop => _t('দোকানের ছবি', 'Shop photo');
  // ---------- লাইট / ডার্ক ----------
  static String get lookTitle => _t('স্ক্রিনের রং', 'Appearance');
  static String get lookLight => _t('লাইট', 'Light');
  static String get lookDark => _t('ডার্ক', 'Dark');
  static String get lookPhone => _t('ফোনের মতো', 'Same as phone');

  static String get docTrade => _t('ট্রেড লাইসেন্\u200Cস', 'Trade licence');
  static String get docDrug => _t('ড্রাগ লাইসেন্\u200Cস', 'Drug licence');
  static String get shopApplyTitle => _t('দোকানের আবেদন', 'Shop application');
  static String get shopKindLabel => _t('কীসের দোকান', 'Type of shop');
  static String get shopNameLabel => _t('দোকানের নাম', 'Shop name');
  static String get shopPlaceLabel => _t('দোকানের জায়গা', 'Shop location');
  static String get shopPlacePick => _t('ম্যাপে দোকানের ওপর পিন রাখুন', 'Put the pin on your shop');
  static String get opensAt => _t('খোলে', 'Opens');
  static String get closesAt => _t('বন্ধ হয়', 'Closes');
  static String get shopNameMissing => _t('দোকানের নাম লিখুন', 'Enter the shop name');
  static String get shopPlaceMissing => _t('ম্যাপে দোকানের জায়গা দিন', 'Set the shop location on the map');
  static String get shopHoursSame =>
      _t('খোলা আর বন্ধের সময় আলাদা দিন', 'Opening and closing times must be different');
  static String get shopDocsMissing => _t('সবগুলো ছবি দিতে হবে', 'All the photos are needed');
  static String get shopDocsPrivate => _t('লাইসেন্\u200Cসের ছবি শুধু অ্যাডমিন দেখবেন', 'Only the admin can see the licence photos');
  static String get shopSeenBy => _t(
    'অনুমোদনের পর দোকানের নাম, জায়গা, আপনার নাম আর ফোন নম্বর ক্রেতারা দেখতে পারবেন',
    'After approval, customers can see the shop name, place, your name and phone number',
  );
  static String get shopBdOnly =>
      _t('দোকান খুলতে বাংলাদেশি নম্বরের অ্যাকাউন্ট লাগবে', 'You need an account with a Bangladeshi number to open a shop');
  static String get shopWaitingTitle => _t('আবেদন জমা হয়েছে', 'Application sent');
  static String get shopWaitingBody =>
      _t('অ্যাডমিন দেখে অনুমোদন দিলে দোকান চালু হবে', 'Your shop will open once the admin approves it');
  static String get shopLoadFailed => _t('দোকানের তথ্য আনা যায়নি', "Couldn't load your shop");
  static String get tabOrders => _t('অর্ডার', 'Orders');
  static String get tabItems => _t('পণ্য', 'Products');
  static String get shopOpenNow => _t('দোকান খোলা', 'Shop is open');
  static String get shopClosedNow => _t('দোকান বন্ধ', 'Shop is closed');
  static String get noShopOrders => _t('এখনো কোনো অর্ডার নেই', 'No orders yet');
  static String get shopOrdersSoon => _t(
    'ওষুধের অর্ডার নেওয়া শিগগির চালু হবে।',
    'Medicine orders are coming soon.',
  );
  static String get myItems => _t('আমার পণ্য', 'My products');
  static String get noItems => _t('এখনো কোনো পণ্য নেই', 'No products yet');
  static String get addItem => _t('নতুন পণ্য যোগ করুন', 'Add a product');
  static String get editItem => _t('পণ্য বদলান', 'Edit product');
  static String get itemName => _t('পণ্যের নাম', 'Product name');
  static String get itemNameHint => _t('যেমন: চাল মিনিকেট, ১ কেজি', 'e.g. Miniket rice, 1 kg');
  static String get itemPrice => _t('দাম (টাকা)', 'Price (taka)');
  static String get itemNameMissing => _t('পণ্যের নাম লিখুন', 'Enter the product name');
  static String get itemPriceWrong =>
      _t('১ থেকে ১,০০,০০০ টাকার মধ্যে পূর্ণ সংখ্যা দিন', 'Enter a whole number from 1 to 100,000');
  static String get itemOn => _t('আছে', 'In stock');
  static String get itemOff => _t('শেষ', 'Out');
  static String get save => _t('রাখুন', 'Save');
  static String get deleteItem => _t('পণ্যটা মুছুন', 'Delete product');
  static String deleteItemAsk(String name) => _t('"$name" মুছে ফেলবেন?', 'Delete "$name"?');
  static String get no => _t('না', 'No');
  static String get yesDelete => _t('হ্যাঁ, মুছুন', 'Yes, delete');

  /// রাত ১২টা থেকে মিনিট → "সকাল ১০:০০"
  static String clock(int minutes) {
    final h = minutes ~/ 60, m = (minutes % 60).toString().padLeft(2, '0');
    final h12 = h % 12 == 0 ? 12 : h % 12;
    if (!bangla) return '$h12:$m ${h < 12 ? 'am' : 'pm'}';
    final part = switch (h) {
      < 4 => 'রাত',
      < 6 => 'ভোর',
      < 12 => 'সকাল',
      < 15 => 'দুপুর',
      < 18 => 'বিকেল',
      < 20 => 'সন্ধ্যা',
      _ => 'রাত',
    };
    return '$part ${digits('$h12:$m')}';
  }

  // ---------- কমিশন পরিশোধ ----------
  static String get commissionExplain => _t(
    'নগদ রাইডের পুরো ভাড়া আপনার হাতে থাকে, তাই কমিশন আমাদের পাওনা হয়। পাওনা সীমা ছাড়ালে অ্যাকাউন্ট নিজে থেকে আটকে যাবে।',
    'You keep the full fare on cash rides, so the commission is owed to us. If your dues pass the limit, your account is paused automatically.',
  );
  static String beforeLimit(int n) => _t('সীমার আগে আরো ${taka(n)}', '${taka(n)} left before the limit');
  static String get howToPay => _t('কীভাবে দেবেন', 'How to pay');
  static String get payAtOffice => _t('Cholo Bazar BD অফিসে নগদ জমা দিন', 'Pay cash at the Cholo Bazar BD office');
  static String get payBkashSoon =>
      _t('bKash ও Nagad দিয়ে দেওয়া শিগগির আসছে', 'Paying by bKash and Nagad is coming soon');
  static String get recentCommission => _t('সাম্প্রতিক কমিশন', 'Recent commission');

  // ---------- অ্যাডমিনের ঘোষণা (নমুনা) ----------
  static String get noticesTitle => _t('অ্যাডমিনের ঘোষণা', 'Notices from admin');

  /// নমুনা ঘোষণা: তারিখ, শিরোনাম, লেখা
  static List<(String, String, String)> get demoNotices => [
    (
      _t('আজ', 'Today'),
      _t('শুক্রবার সন্ধ্যায় বেশি রিকোয়েস্ট', 'More requests on Friday evening'),
      _t(
        'শুক্রবার সন্ধ্যা ৬টা থেকে ৯টা কোর্টপাড়া আর এনএস রোডে যাত্রী বেশি থাকে। অনলাইনে থাকুন।',
        'From 6 to 9 pm on Friday there are more passengers around Courtpara and NS Road. Stay online.',
      ),
    ),
    (
      _t('গতকাল', 'Yesterday'),
      _t('হেলমেট বাধ্যতামূলক', 'Helmets are required'),
      _t(
        'প্রতিটা রাইডে চালক আর যাত্রী দুজনের জন্য হেলমেট রাখুন।',
        'Carry a helmet for both you and the passenger on every ride.',
      ),
    ),
    (
      _t('১৫ ডিসে', '15 Dec'),
      _t('কমিশন জমার নতুন সময়', 'New hours for paying commission'),
      _t(
        'অফিসে কমিশন জমা দেওয়া যাবে প্রতিদিন সকাল ১০টা থেকে সন্ধ্যা ৬টা।',
        'You can pay commission at the office every day from 10 am to 6 pm.',
      ),
    ),
  ];
}
