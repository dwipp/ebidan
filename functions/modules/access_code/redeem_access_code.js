import { db, admin } from "../firebase.js";
import { onCall, HttpsError } from "firebase-functions/v2/https";

const REGION = "asia-southeast2";
const DAY_MS = 24 * 60 * 60 * 1000;

function toDate(v) {
  if (!v) return null;
  if (typeof v.toDate === "function") return v.toDate();
  const d = new Date(v);
  return isNaN(d.getTime()) ? null : d;
}

/**
 * Validasi & tebus kode akses secara server-side.
 *
 * data:
 *   code         string  kode akses
 *   validateOnly bool    true = hanya cek validitas tanpa menulis apa pun
 *
 * Semua pengecekan (kedaluwarsa, kuota, pemakaian per-user) dilakukan di
 * dalam satu transaksi, sehingga submit ganda tidak bisa menambah
 * redeemed_count dua kali. Client tidak lagi membaca koleksi access_code.
 */
export const redeemAccessCode = onCall({ region: REGION }, async (request) => {
  const { auth, data } = request;
  if (!auth) {
    throw new HttpsError("unauthenticated", "User belum login");
  }

  const uid = auth.uid;
  const code = typeof data?.code === "string" ? data.code.trim() : "";
  const validateOnly = data?.validateOnly === true;

  if (!code) {
    throw new HttpsError("invalid-argument", "Kode akses tidak boleh kosong");
  }

  const codeRef = db.collection("access_code").doc(code);
  const userRef = db.collection("bidan").doc(uid);

  try {
    const result = await db.runTransaction(async (tx) => {
      const codeSnap = await tx.get(codeRef);
      if (!codeSnap.exists) {
        throw new HttpsError("not-found", "Kode akses tidak ditemukan");
      }

      const c = codeSnap.data();
      const now = new Date();
      const expiryDate = toDate(c.expiry_date);
      const durationDays = Number(c.access_duration_days) || 0;
      const maxRedemptions = Number(c.max_redemptions) || 0;

      if (expiryDate && expiryDate.getTime() < now.getTime()) {
        throw new HttpsError("failed-precondition", "Kode akses telah kedaluwarsa");
      }

      const redemptionRef = codeRef.collection("redemptions").doc(uid);
      const redemptionSnap = await tx.get(redemptionRef);
      if (redemptionSnap.exists) {
        throw new HttpsError("failed-precondition", "Kode ini sudah pernah Anda gunakan");
      }

      const redeemedCount = Number(c.redeemed_count) || 0;
      if (redeemedCount >= maxRedemptions) {
        throw new HttpsError("failed-precondition", "Kuota penggunaan kode telah habis");
      }

      if (validateOnly) {
        return { msg_title: c.msg_title || "", msg_desc: c.msg_desc || "" };
      }

      const userSnap = await tx.get(userRef);
      const currentPremium = userSnap.exists
        ? userSnap.data().premium_until
        : null;
      const nowMillis = now.getTime();
      const base =
        typeof currentPremium === "number" && currentPremium > nowMillis
          ? currentPremium
          : nowMillis;
      const newPremiumUntil = base + durationDays * DAY_MS;

      tx.update(codeRef, { redeemed_count: redeemedCount + 1 });
      tx.set(redemptionRef, {
        uid,
        redeemed_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      tx.set(
        userRef,
        { premium_until: newPremiumUntil },
        { merge: true }
      );

      return {
        msg_title: c.msg_title || "",
        msg_desc: c.msg_desc || "",
        premium_until: newPremiumUntil,
      };
    });

    return { success: true, ...result };
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    console.error("Error redeeming access code:", error);
    throw new HttpsError("internal", "Terjadi kesalahan");
  }
});
