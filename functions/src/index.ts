// Cholo Bazar BD-র সার্ভারের কাজ (Cloud Functions)।
// সব ফাংশন সিঙ্গাপুরে (asia-southeast1) চলবে, বাংলাদেশের সবচেয়ে কাছে।
// পরের ধাপগুলোতে এখানে যোগ হবে: OTP পাঠানো ও যাচাই (ধাপ ২), কাছের চালক খোঁজা (ধাপ ৫), টাকার হিসাব (ধাপ ৭)।

import { initializeApp } from "firebase-admin/app";
import { setGlobalOptions } from "firebase-functions/v2";
import { HttpsError, onCall } from "firebase-functions/v2/https";

initializeApp();

setGlobalOptions({
  region: "asia-southeast1",
  // খরচ নিয়ন্ত্রণে রাখতে একসাথে সর্বোচ্চ ১০টা কপি চলবে
  maxInstances: 10,
  memory: "256MiB",
});

/**
 * সংযোগ পরীক্ষা: অ্যাপ থেকে ডাকলে সার্ভারের সময় ফেরত দেয়।
 * শুধু লগইন করা ব্যবহারকারী ডাকতে পারবে।
 */
export const ping = onCall((request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "আগে লগইন করুন");
  }
  return { ok: true, serverTime: new Date().toISOString() };
});
