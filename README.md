# Cholo Bazar BD

রাইড, ফুড আর পার্সেল সেবা, শুরু কুষ্টিয়ায়। প্রজেক্টের সব সিদ্ধান্ত [CLAUDE.md](CLAUDE.md)-তে লেখা।

## ফোল্ডার
- `app/` — যাত্রীর অ্যাপ **Cholo Bazar BD** (Flutter, Android), বাংলা ও ইংরেজি।
- `driver/` — চালকের অ্যাপ **Cholo Bazar BD Driver** (Flutter, Android), বাংলা ও ইংরেজি, গাঢ় থিম।
- `shared/` — দুই অ্যাপের সাধারণ অংশ: রং, বাটন, আঁকা ম্যাপ, অনুবাদের তালিকা, ফন্ট।
- `admin/` — অ্যাডমিন প্যানেল (Flutter Web)। এখন শুধু কাঠামো, আসল কাজ ধাপ ৬-এ।
- `functions/` — Cloud Functions (TypeScript, সিঙ্গাপুর অঞ্চল)। এখন শুধু একটা পরীক্ষার ফাংশন।
- `firestore.rules`, `storage.rules`, `database.rules.json` — ডাটাবেস আর ফাইলের কড়া নিরাপত্তা নিয়ম।
- `firebase.json`, `.firebaserc` — Firebase-এর সেটিংস। `.firebaserc`-এ আপনার Firebase প্রজেক্টের ID বসবে।

এখনো সার্ভার যুক্ত হয়নি: অ্যাপের তথ্যগুলো নমুনা, ম্যাপ আঁকা।

## APK পাওয়ার নিয়ম
1. সব ফাইল GitHub রিপোজিটরির main ব্রাঞ্চে রাখুন।
2. Actions ট্যাবে "Build APK" নিজে থেকে চলবে (না চললে Run workflow চাপুন)।
3. সবুজ টিক এলে রানটায় ঢুকে নিচের Artifacts থেকে নামান:
   - `cholobazarbd-apk` → যাত্রীর ফোনে
   - `cholobazarbd-driver-apk` → চালকের ফোনে

## অনুবাদ
দুই অ্যাপের সব লেখা `shared/lib/src/strings.dart` ফাইলে, প্রতিটার বাংলা আর ইংরেজি পাশাপাশি।

## Firebase (ধাপ ১)
গোপন ফাইলগুলো রিপোজিটরিতে থাকে না, GitHub Secrets-এ থাকে:
- `GOOGLE_SERVICES_JSON` — Firebase থেকে নামানো google-services.json-এর পুরো লেখা (দুই অ্যাপের জন্য একটাই)। না থাকলে APK তবুও বানানো হয়, শুধু Firebase যুক্ত থাকে না।
- `LOGIN_PEPPER` : login secret (test login). Never change it.
- `BARIKOI_API_KEY` : Barikoi address search key (optional; OpenStreetMap search is used without it).
- `FIREBASE_WEB_CONFIG` — Firebase-এর ওয়েব অ্যাপের firebaseConfig লেখা (অ্যাডমিন প্যানেলের জন্য)।
- `FIREBASE_SERVICE_ACCOUNT` — Google Cloud service account-এর JSON key (Firebase-এ তোলার অনুমতি)।

"Deploy Firebase" workflow অ্যাডমিন প্যানেল `https://<প্রজেক্ট-ID>.web.app`-এ তোলে আর ডাটাবেসের নিয়মগুলো বসায়। ড্যাশবোর্ডে "Firebase সংযুক্ত ✓" দেখালে সংযোগ ঠিক আছে।
