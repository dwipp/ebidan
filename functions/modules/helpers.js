export function getMonthString(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`;
}

// Ambil usia kehamilan dalam minggu dari format "X minggu Y hari"
export function parseUK(ukString) {
  const match = ukString.match(/(\d+)\s*minggu\s*(\d+)?\s*hari?/i);
  if (!match) return 0;
  const minggu = parseInt(match[1] || 0);
  return minggu;
}

// Helper agar tidak pernah NaN
export function safeIncrement(obj, key, val = 1) {
  obj[key] = (typeof obj[key] === "number" ? obj[key] : 0) + val;
}

export function safeDecrement(obj, key, val = 1) {
  const current = typeof obj[key] === "number" ? obj[key] : 0;
  obj[key] = Math.max(current - val, 0);
}

// ============================================================
// Bantuan untuk trigger updateKehamilanStats (kehamilan/update_kehamilan.js)
// ============================================================

// Ambang usia kehamilan (hari) yang dilacak di statistics.by_month[bulan].sf
export const SF_THRESHOLDS = [30, 60, 90, 120, 150, 180, 210, 240, 270];

// Daftar ambang yang BARU dilampaui saat sf_count bergerak dari sfBase ke sfNow.
// Nilai non-numerik diperlakukan 0 (konsisten dengan `|| 0` di trigger).
export function newlyCrossedSfThresholds(sfBase, sfNow) {
  const base = Number.isFinite(sfBase) ? sfBase : 0;
  const now = Number.isFinite(sfNow) ? sfNow : 0;
  return SF_THRESHOLDS.filter((t) => base < t && now >= t);
}

// sf_count pembanding untuk mendeteksi crossing.
// Satu-satunya definisi baseline — dipakai bersama oleh
// bumilUpdateNeedsStats dan trigger updateKehamilanStats agar tidak
// berbeda interpretasi.
export function sfBaseline(before, after) {
  const wasHamil = Boolean(before?.is_hamil);
  const isHamil = Boolean(after?.is_hamil);
  // kehamilan baru (false→true): baseline 0 — ambang yang sudah terlampaui
  // saat entri data dihitung sekali untuk kehamilan ini.
  if (!wasHamil && isHamil) return 0;
  return Number(before?.latest_kehamilan?.sf_count ?? 0);
}

// Keputusan apakah update dokumen bumil perlu diproses trigger statistik.
// Lewati (false) untuk update yang tidak menyentuh apa pun yang dilacak:
//   - transisi is_hamil (false→true / true→false), ATAU
//   - kehamilan berjalan (is_hamil tetap true) yang menyeberangi ambang SF.
// Aturan baseline SF:
//   - false→true: kehamilan baru, baseline mulai dari 0 (semua ambang yang
//     sudah terlampaui saat entri dihitung sekali);
//   - true→true : baseline dari sf_count sebelumnya (hanya ambang yang
//     baru dilewati);
//   - true→false: kehamilan berakhir — SF tidak pernah diubah.
// Catatan: jika client mengganti latest_kehamilan ke kehamilan baru TANPA
// melewati is_hamil=false, baseline tetap sf sebelumnya — ambang yang lebih
// rendah dari nilai lama tidak dihitung ulang. Jalur normal client selalu
// lewat is_hamil false→true, jadi kasus ini tidak terjadi di praktik.
export function bumilUpdateNeedsStats(before, after) {
  const wasHamil = Boolean(before?.is_hamil);
  const isHamil = Boolean(after?.is_hamil);
  if (wasHamil !== isHamil) return true;

  if (!isHamil) return false;

  const sfBase = sfBaseline(before, after);
  const sfNow = Number(after?.latest_kehamilan?.sf_count ?? 0);
  return newlyCrossedSfThresholds(sfBase, sfNow).length > 0;
}
