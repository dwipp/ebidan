import { defineSecret } from "firebase-functions/params";
import { timingSafeEqual } from "crypto";

// Secret yang wajib dikirim lewat header "x-recalc-key" pada semua
// endpoint recalculate. Set dulu sebelum deploy:
//   firebase functions:secrets:set RECALC_SECRET
export const RECALC_SECRET = defineSecret("RECALC_SECRET");

const HEADER_NAME = "x-recalc-key";

/**
 * Return true jika request boleh lanjut; jika tidak, merespon 401
 * dan caller cukup `return`.
 */
export function checkRecalcAuth(req, res) {
  const expected = RECALC_SECRET.value();
  const provided = req.get(HEADER_NAME);

  if (!expected) {
    console.error("RECALC_SECRET belum di-set. Jalankan: firebase functions:secrets:set RECALC_SECRET");
    res.status(500).json({ error: "Server belum dikonfigurasi (RECALC_SECRET kosong)." });
    return false;
  }

  if (
    typeof provided !== "string" ||
    provided.length !== expected.length ||
    !timingSafeEqual(Buffer.from(provided), Buffer.from(expected))
  ) {
    console.warn(`Percobaan akses recalculate tanpa ${HEADER_NAME} valid dari: ${req.ip}`);
    res.status(401).json({ error: `Unauthorized: sertakan header ${HEADER_NAME} yang valid.` });
    return false;
  }

  return true;
}
