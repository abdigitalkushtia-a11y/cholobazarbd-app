import 'strings.dart';

/// ফোন নম্বরের দেশ: দুই অক্ষরের নাম, কলের কোড, বাংলা আর ইংরেজি নাম
class Country {
  const Country(this.iso, this.code, this.bn, this.en);
  final String iso;

  /// + ছাড়া কোড, যেমন 880
  final String code;
  final String bn;
  final String en;

  String get name => S.bangla ? bn : en;

  /// পতাকা (ইমোজি): দুই অক্ষর থেকে তৈরি হয়
  String get flag => String.fromCharCodes([for (final c in iso.codeUnits) c + 0x1F1A5]);
}

/// শুরুর দেশ
final bangladesh = countries.first;

/// প্রথম [popularCountries]টা বেশি দরকারি, তাই তালিকার ওপরে থাকে। বাকিগুলো নামের ক্রমে দেখানো হয়।
const popularCountries = 16;

const countries = [
  Country('BD', '880', 'বাংলাদেশ', 'Bangladesh'),
  Country('IN', '91', 'ভারত', 'India'),
  Country('SA', '966', 'সৌদি আরব', 'Saudi Arabia'),
  Country('AE', '971', 'সংযুক্ত আরব আমিরাত', 'United Arab Emirates'),
  Country('MY', '60', 'মালয়েশিয়া', 'Malaysia'),
  Country('QA', '974', 'কাতার', 'Qatar'),
  Country('OM', '968', 'ওমান', 'Oman'),
  Country('KW', '965', 'কুয়েত', 'Kuwait'),
  Country('BH', '973', 'বাহারিন', 'Bahrain'),
  Country('SG', '65', 'সিঙ্গাপুর', 'Singapore'),
  Country('IT', '39', 'ইতালি', 'Italy'),
  Country('GB', '44', 'যুক্তরাজ্য', 'United Kingdom'),
  Country('US', '1', 'মার্কিন যুক্তরাষ্ট্র', 'United States'),
  Country('CA', '1', 'কানাডা', 'Canada'),
  Country('PK', '92', 'পাকিস্তান', 'Pakistan'),
  Country('NP', '977', 'নেপাল', 'Nepal'),
  Country('AF', '93', 'আফগানিস্তান', 'Afghanistan'),
  Country('AX', '358', 'অলান্ড দ্বীপপুঞ্জ', 'Åland Islands'),
  Country('AL', '355', 'আলবেনিয়া', 'Albania'),
  Country('DZ', '213', 'আলজেরিয়া', 'Algeria'),
  Country('AS', '1684', 'আমেরিকান সামোয়া', 'American Samoa'),
  Country('AD', '376', 'আন্ডোরা', 'Andorra'),
  Country('AO', '244', 'অ্যাঙ্গোলা', 'Angola'),
  Country('AI', '1264', 'অ্যাঙ্গুইলা', 'Anguilla'),
  Country('AG', '1268', 'অ্যান্টিগুয়া ও বারবুডা', 'Antigua & Barbuda'),
  Country('AR', '54', 'আর্জেন্টিনা', 'Argentina'),
  Country('AM', '374', 'আর্মেনিয়া', 'Armenia'),
  Country('AW', '297', 'আরুবা', 'Aruba'),
  Country('AU', '61', 'অস্ট্রেলিয়া', 'Australia'),
  Country('AT', '43', 'অস্ট্রিয়া', 'Austria'),
  Country('AZ', '994', 'আজারবাইজান', 'Azerbaijan'),
  Country('BS', '1242', 'বাহামা দ্বীপপুঞ্জ', 'Bahamas'),
  Country('BB', '1246', 'বার্বাডোজ', 'Barbados'),
  Country('BY', '375', 'বেলারুশ', 'Belarus'),
  Country('BE', '32', 'বেলজিয়াম', 'Belgium'),
  Country('BZ', '501', 'বেলিজ', 'Belize'),
  Country('BJ', '229', 'বেনিন', 'Benin'),
  Country('BM', '1441', 'বারমুডা', 'Bermuda'),
  Country('BT', '975', 'ভুটান', 'Bhutan'),
  Country('BO', '591', 'বলিভিয়া', 'Bolivia'),
  Country('BQ', '599', 'ক্যারিবিয়ান নেদারল্যান্ডস', 'Caribbean Netherlands'),
  Country('BA', '387', 'বসনিয়া ও হার্জেগোভিনা', 'Bosnia & Herzegovina'),
  Country('BW', '267', 'বতসোয়ানা', 'Botswana'),
  Country('BR', '55', 'ব্রাজিল', 'Brazil'),
  Country('IO', '246', 'ব্রিটিশ ভারত মহাসাগরীয় অঞ্চল', 'British Indian Ocean Territory'),
  Country('VG', '1284', 'ব্রিটিশ ভার্জিন দ্বীপপুঞ্জ', 'British Virgin Islands'),
  Country('BN', '673', 'ব্রুনেই', 'Brunei'),
  Country('BG', '359', 'বুলগেরিয়া', 'Bulgaria'),
  Country('BF', '226', 'বুরকিনা ফাসো', 'Burkina Faso'),
  Country('BI', '257', 'বুরুন্ডি', 'Burundi'),
  Country('KH', '855', 'কম্বোডিয়া', 'Cambodia'),
  Country('CM', '237', 'ক্যামেরুন', 'Cameroon'),
  Country('CV', '238', 'কেপ ভার্দে', 'Cape Verde'),
  Country('KY', '1345', 'কেম্যান দ্বীপপুঞ্জ', 'Cayman Islands'),
  Country('CF', '236', 'মধ্য আফ্রিকান প্রজাতন্ত্র', 'Central African Republic'),
  Country('TD', '235', 'চাদ', 'Chad'),
  Country('CL', '56', 'চিলি', 'Chile'),
  Country('CN', '86', 'চীন', 'China'),
  Country('CO', '57', 'কলম্বিয়া', 'Colombia'),
  Country('KM', '269', 'কমোরোস', 'Comoros'),
  Country('CK', '682', 'কুক দ্বীপপুঞ্জ', 'Cook Islands'),
  Country('CR', '506', 'কোস্টারিকা', 'Costa Rica'),
  Country('CI', '225', 'কোট ডি‘আইভোর', 'Côte d’Ivoire'),
  Country('HR', '385', 'ক্রোয়েশিয়া', 'Croatia'),
  Country('CU', '53', 'কিউবা', 'Cuba'),
  Country('CW', '599', 'কুরাসাও', 'Curaçao'),
  Country('CY', '357', 'সাইপ্রাস', 'Cyprus'),
  Country('CZ', '420', 'চেকিয়া', 'Czechia'),
  Country('CD', '243', 'কঙ্গো-কিনশাসা', 'Congo - Kinshasa'),
  Country('DK', '45', 'ডেনমার্ক', 'Denmark'),
  Country('DJ', '253', 'জিবুতি', 'Djibouti'),
  Country('DM', '1767', 'ডোমিনিকা', 'Dominica'),
  Country('DO', '1809', 'ডোমেনিকান প্রজাতন্ত্র', 'Dominican Republic'),
  Country('EC', '593', 'ইকুয়েডর', 'Ecuador'),
  Country('EG', '20', 'মিশর', 'Egypt'),
  Country('SV', '503', 'এল সালভেদর', 'El Salvador'),
  Country('GQ', '240', 'নিরক্ষীয় গিনি', 'Equatorial Guinea'),
  Country('ER', '291', 'ইরিত্রিয়া', 'Eritrea'),
  Country('EE', '372', 'এস্তোনিয়া', 'Estonia'),
  Country('SZ', '268', 'ইসওয়াতিনি', 'Eswatini'),
  Country('ET', '251', 'ইথিওপিয়া', 'Ethiopia'),
  Country('FK', '500', 'ফকল্যান্ড দ্বীপপুঞ্জ', 'Falkland Islands'),
  Country('FO', '298', 'ফ্যারো দ্বীপপুঞ্জ', 'Faroe Islands'),
  Country('FJ', '679', 'ফিজি', 'Fiji'),
  Country('FI', '358', 'ফিনল্যান্ড', 'Finland'),
  Country('FR', '33', 'ফ্রান্স', 'France'),
  Country('GF', '594', 'ফরাসী গায়ানা', 'French Guiana'),
  Country('PF', '689', 'ফরাসী পলিনেশিয়া', 'French Polynesia'),
  Country('GA', '241', 'গ্যাবন', 'Gabon'),
  Country('GM', '220', 'গাম্বিয়া', 'Gambia'),
  Country('GE', '995', 'জর্জিয়া', 'Georgia'),
  Country('DE', '49', 'জার্মানি', 'Germany'),
  Country('GH', '233', 'ঘানা', 'Ghana'),
  Country('GI', '350', 'জিব্রাল্টার', 'Gibraltar'),
  Country('GR', '30', 'গ্রীস', 'Greece'),
  Country('GL', '299', 'গ্রীনল্যান্ড', 'Greenland'),
  Country('GD', '1473', 'গ্রেনাডা', 'Grenada'),
  Country('GP', '590', 'গুয়াদেলৌপ', 'Guadeloupe'),
  Country('GU', '1671', 'গুয়াম', 'Guam'),
  Country('GT', '502', 'গুয়াতেমালা', 'Guatemala'),
  Country('GG', '44', 'গার্নসি', 'Guernsey'),
  Country('GN', '224', 'গিনি', 'Guinea'),
  Country('GW', '245', 'গিনি-বিসাউ', 'Guinea-Bissau'),
  Country('GY', '592', 'গিয়ানা', 'Guyana'),
  Country('HT', '509', 'হাইতি', 'Haiti'),
  Country('HN', '504', 'হন্ডুরাস', 'Honduras'),
  Country('HK', '852', 'হংকং এসএআর চীনা', 'Hong Kong SAR China'),
  Country('HU', '36', 'হাঙ্গেরি', 'Hungary'),
  Country('IS', '354', 'আইসল্যান্ড', 'Iceland'),
  Country('ID', '62', 'ইন্দোনেশিয়া', 'Indonesia'),
  Country('IR', '98', 'ইরান', 'Iran'),
  Country('IQ', '964', 'ইরাক', 'Iraq'),
  Country('IE', '353', 'আয়ারল্যান্ড', 'Ireland'),
  Country('IM', '44', 'আইল অফ ম্যান', 'Isle of Man'),
  Country('IL', '972', 'ইজরায়েল', 'Israel'),
  Country('JM', '1876', 'জামাইকা', 'Jamaica'),
  Country('JP', '81', 'জাপান', 'Japan'),
  Country('JE', '44', 'জার্সি', 'Jersey'),
  Country('JO', '962', 'জর্ডন', 'Jordan'),
  Country('KZ', '7', 'কাজাখস্তান', 'Kazakhstan'),
  Country('KE', '254', 'কেনিয়া', 'Kenya'),
  Country('KI', '686', 'কিরিবাতি', 'Kiribati'),
  Country('XK', '383', 'কসোভো', 'Kosovo'),
  Country('KG', '996', 'কিরগিজিস্তান', 'Kyrgyzstan'),
  Country('LA', '856', 'লাওস', 'Laos'),
  Country('LV', '371', 'লাটভিয়া', 'Latvia'),
  Country('LB', '961', 'লেবানন', 'Lebanon'),
  Country('LS', '266', 'লেসোথো', 'Lesotho'),
  Country('LR', '231', 'লাইবেরিয়া', 'Liberia'),
  Country('LY', '218', 'লিবিয়া', 'Libya'),
  Country('LI', '423', 'লিচেনস্টেইন', 'Liechtenstein'),
  Country('LT', '370', 'লিথুয়ানিয়া', 'Lithuania'),
  Country('LU', '352', 'লাক্সেমবার্গ', 'Luxembourg'),
  Country('MO', '853', 'ম্যাকাও এসএআর চীন', 'Macao SAR China'),
  Country('MG', '261', 'মাদাগাস্কার', 'Madagascar'),
  Country('MW', '265', 'মালাউই', 'Malawi'),
  Country('MV', '960', 'মালদ্বীপ', 'Maldives'),
  Country('ML', '223', 'মালি', 'Mali'),
  Country('MT', '356', 'মাল্টা', 'Malta'),
  Country('MH', '692', 'মার্শাল দ্বীপপুঞ্জ', 'Marshall Islands'),
  Country('MQ', '596', 'মার্টিনিক', 'Martinique'),
  Country('MR', '222', 'মরিতানিয়া', 'Mauritania'),
  Country('MU', '230', 'মরিশাস', 'Mauritius'),
  Country('MX', '52', 'মেক্সিকো', 'Mexico'),
  Country('FM', '691', 'মাইক্রোনেশিয়া', 'Micronesia'),
  Country('MD', '373', 'মলডোভা', 'Moldova'),
  Country('MC', '377', 'মোনাকো', 'Monaco'),
  Country('MN', '976', 'মঙ্গোলিয়া', 'Mongolia'),
  Country('ME', '382', 'মন্টিনিগ্রো', 'Montenegro'),
  Country('MS', '1664', 'মন্টসেরাট', 'Montserrat'),
  Country('MA', '212', 'মরক্কো', 'Morocco'),
  Country('MZ', '258', 'মোজাম্বিক', 'Mozambique'),
  Country('MM', '95', 'মায়ানমার (বার্মা)', 'Myanmar (Burma)'),
  Country('NA', '264', 'নামিবিয়া', 'Namibia'),
  Country('NR', '674', 'নাউরু', 'Nauru'),
  Country('NL', '31', 'নেদারল্যান্ডস', 'Netherlands'),
  Country('NC', '687', 'নিউ ক্যালেডোনিয়া', 'New Caledonia'),
  Country('NZ', '64', 'নিউজিল্যান্ড', 'New Zealand'),
  Country('NI', '505', 'নিকারাগুয়া', 'Nicaragua'),
  Country('NE', '227', 'নাইজার', 'Niger'),
  Country('NG', '234', 'নাইজেরিয়া', 'Nigeria'),
  Country('NU', '683', 'নিউয়ে', 'Niue'),
  Country('NF', '672', 'নরফোক দ্বীপ', 'Norfolk Island'),
  Country('KP', '850', 'উত্তর কোরিয়া', 'North Korea'),
  Country('MK', '389', 'উত্তর ম্যাসেডোনিয়া', 'North Macedonia'),
  Country('MP', '1670', 'উত্তরাঞ্চলীয় মারিয়ানা দ্বীপপুঞ্জ', 'Northern Mariana Islands'),
  Country('NO', '47', 'নরওয়ে', 'Norway'),
  Country('PW', '680', 'পালাউ', 'Palau'),
  Country('PS', '970', 'প্যালেস্টাইন ভূখণ্ড', 'Palestinian Territories'),
  Country('PA', '507', 'পানামা', 'Panama'),
  Country('PG', '675', 'পাপুয়া নিউ গিনি', 'Papua New Guinea'),
  Country('PY', '595', 'প্যারাগুয়ে', 'Paraguay'),
  Country('PE', '51', 'পেরু', 'Peru'),
  Country('PH', '63', 'ফিলিপাইন', 'Philippines'),
  Country('PL', '48', 'পোল্যান্ড', 'Poland'),
  Country('PT', '351', 'পর্তুগাল', 'Portugal'),
  Country('PR', '1787', 'পুয়ের্তো রিকো', 'Puerto Rico'),
  Country('CG', '242', 'কঙ্গো - ব্রাজাভিল', 'Congo - Brazzaville'),
  Country('RE', '262', 'রিইউনিয়ন', 'Réunion'),
  Country('RO', '40', 'রোমানিয়া', 'Romania'),
  Country('RU', '7', 'রাশিয়া', 'Russia'),
  Country('RW', '250', 'রুয়ান্ডা', 'Rwanda'),
  Country('WS', '685', 'সামোয়া', 'Samoa'),
  Country('SM', '378', 'সান মারিনো', 'San Marino'),
  Country('ST', '239', 'সাওটোমা ও প্রিন্সিপি', 'São Tomé & Príncipe'),
  Country('SN', '221', 'সেনেগাল', 'Senegal'),
  Country('RS', '381', 'সার্বিয়া', 'Serbia'),
  Country('SC', '248', 'সিসিলি', 'Seychelles'),
  Country('SL', '232', 'সিয়েরা লিওন', 'Sierra Leone'),
  Country('SX', '1721', 'সিন্ট মার্টেন', 'Sint Maarten'),
  Country('SK', '421', 'স্লোভাকিয়া', 'Slovakia'),
  Country('SI', '386', 'স্লোভানিয়া', 'Slovenia'),
  Country('SB', '677', 'সলোমন দ্বীপপুঞ্জ', 'Solomon Islands'),
  Country('SO', '252', 'সোমালিয়া', 'Somalia'),
  Country('ZA', '27', 'দক্ষিণ আফ্রিকা', 'South Africa'),
  Country('KR', '82', 'দক্ষিণ কোরিয়া', 'South Korea'),
  Country('SS', '211', 'দক্ষিণ সুদান', 'South Sudan'),
  Country('ES', '34', 'স্পেন', 'Spain'),
  Country('LK', '94', 'শ্রীলঙ্কা', 'Sri Lanka'),
  Country('SH', '290', 'সেন্ট হেলেনা', 'St. Helena'),
  Country('KN', '1869', 'সেন্ট কিটস ও নেভিস', 'St. Kitts & Nevis'),
  Country('LC', '1758', 'সেন্ট লুসিয়া', 'St. Lucia'),
  Country('PM', '508', 'সেন্ট পিয়ের ও মিকুয়েলন', 'St. Pierre & Miquelon'),
  Country('VC', '1784', 'সেন্ট ভিনসেন্ট ও গ্রেনাডিনস', 'St. Vincent & Grenadines'),
  Country('SD', '249', 'সুদান', 'Sudan'),
  Country('SR', '597', 'সুরিনাম', 'Suriname'),
  Country('SE', '46', 'সুইডেন', 'Sweden'),
  Country('CH', '41', 'সুইজারল্যান্ড', 'Switzerland'),
  Country('SY', '963', 'সিরিয়া', 'Syria'),
  Country('TW', '886', 'তাইওয়ান', 'Taiwan'),
  Country('TJ', '992', 'তাজিকিস্তান', 'Tajikistan'),
  Country('TZ', '255', 'তাঞ্জানিয়া', 'Tanzania'),
  Country('TH', '66', 'থাইল্যান্ড', 'Thailand'),
  Country('TL', '670', 'তিমুর-লেস্তে', 'Timor-Leste'),
  Country('TG', '228', 'টোগো', 'Togo'),
  Country('TK', '690', 'টোকেলাউ', 'Tokelau'),
  Country('TO', '676', 'টোঙ্গা', 'Tonga'),
  Country('TT', '1868', 'ত্রিনিদাদ ও টোবাগো', 'Trinidad & Tobago'),
  Country('TN', '216', 'তিউনিসিয়া', 'Tunisia'),
  Country('TR', '90', 'তুরস্ক', 'Türkiye'),
  Country('TM', '993', 'তুর্কমেনিস্তান', 'Turkmenistan'),
  Country('TC', '1649', 'তুর্কস ও কাইকোস দ্বীপপুঞ্জ', 'Turks & Caicos Islands'),
  Country('TV', '688', 'টুভালু', 'Tuvalu'),
  Country('UG', '256', 'উগান্ডা', 'Uganda'),
  Country('UA', '380', 'ইউক্রেন', 'Ukraine'),
  Country('UY', '598', 'উরুগুয়ে', 'Uruguay'),
  Country('UZ', '998', 'উজবেকিস্তান', 'Uzbekistan'),
  Country('VU', '678', 'ভানুয়াটু', 'Vanuatu'),
  Country('VA', '39', 'ভ্যাটিকান সিটি', 'Vatican City'),
  Country('VE', '58', 'ভেনেজুয়েলা', 'Venezuela'),
  Country('VN', '84', 'ভিয়েতনাম', 'Vietnam'),
  Country('VI', '1340', 'মার্কিন যুক্তরাষ্ট্রীয় ভার্জিন দ্বীপপুঞ্জ', 'U.S. Virgin Islands'),
  Country('WF', '681', 'ওয়ালিস ও ফুটুনা', 'Wallis & Futuna'),
  Country('YE', '967', 'ইয়েমেন', 'Yemen'),
  Country('ZM', '260', 'জাম্বিয়া', 'Zambia'),
  Country('ZW', '263', 'জিম্বাবোয়ে', 'Zimbabwe'),
];

/// বেশি ব্যবহার হওয়া দেশের নম্বর কত অঙ্কের (কোড ছাড়া)। ভুল টাইপে যেন অন্য অ্যাকাউন্ট না খোলে।
const _lengths = {
  'IN': [10], 'SA': [9], 'AE': [9], 'MY': [9, 10], 'QA': [8], 'OM': [8], 'KW': [8], 'BH': [8],
  'SG': [8], 'GB': [10], 'US': [10], 'CA': [10], 'PK': [10], 'NP': [10],
};

/// এসব দেশে নম্বরের শুরুর ০ বাদ দেওয়া যায় না
const _keepsZero = {'IT', 'VA', 'SM', 'CI', 'CG', 'GA'};

/// দেশ আর লেখা নম্বর থেকে পুরো নম্বর, যেমন +919876543210। ঠিক না হলে null।
String? foreignPhone(Country c, String number) {
  bool fits(String n) => _lengths[c.iso]?.contains(n.length) ?? (n.length >= 6 && n.length + c.code.length <= 15);
  var n = _keepsZero.contains(c.iso) ? number : number.replaceFirst(RegExp('^0+'), '');
  // কোডসহ লিখে ফেললে কোডটা একবারই রাখা
  if (!fits(n) && n.startsWith(c.code)) n = n.substring(c.code.length).replaceFirst(RegExp('^0+'), '');
  final full = '+${c.code}$n';
  return fits(n) && full.length >= 9 ? full : null;
}

/// + দিয়ে লেখা পুরো নম্বর কোন দেশের (সবচেয়ে লম্বা মিলটা)
Country? countryOf(String full) {
  Country? best;
  for (final c in countries) {
    if (full.startsWith('+${c.code}') && c.code.length > (best?.code.length ?? 0)) best = c;
  }
  return best;
}

/// খোঁজার জন্য: ছোট হাতের অক্ষর, বাংলা সংখ্যা বদলানো, আর য়/ড়/ঢ় দুইভাবে লেখা হলেও মিলবে
String _plainText(String s) => toAsciiDigits(s)
    .toLowerCase()
    .replaceAll('\u09DF', '\u09AF\u09BC')
    .replaceAll('\u09DC', '\u09A1\u09BC')
    .replaceAll('\u09DD', '\u09A2\u09BC')
    .replaceAll('+', '')
    .trim();

/// তালিকা: ওপরে বেশি দরকারি দেশ, তারপর বাকিগুলো নামের ক্রমে। [query] থাকলে শুধু মিলগুলো।
List<Country> findCountries(String query) {
  final list = [
    ...countries.take(popularCountries),
    ...countries.skip(popularCountries).toList()..sort((a, b) => a.name.compareTo(b.name)),
  ];
  final q = _plainText(query);
  if (q.isEmpty) return list;
  return [
    for (final c in list)
      if (_plainText(c.bn).contains(q) || c.en.toLowerCase().contains(q) || c.code.startsWith(q) || c.iso.toLowerCase() == q) c,
  ];
}
