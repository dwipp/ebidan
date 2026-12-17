import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { db } from "../firebase.js";
import { getMonthString, bumilUpdateNeedsStats, newlyCrossedSfThresholds, sfBaseline } from "../helpers.js";

const REGION = "asia-southeast2";

const toSafeDate = (v) => {
  if (!v) return null;
  if (typeof v?.toDate === "function") return v.toDate();
  if (v.seconds && typeof v.seconds === "number") return new Date(v.seconds * 1000);
  const d = new Date(v);
  return isNaN(d.getTime()) ? null : d;
};

export const updateKehamilanStats = onDocumentUpdated(
  { document: "bumil/{bumilId}", region: REGION },
  async (event) => {
    const before = event.data?.before?.data();
    const after = event.data?.after?.data();
    if (!before || !after || !after.id_bidan) return;

    // === EARLY EXIT (perbaikan biaya 15 Des 2026) ===
    // Sebelumnya SETIAP update bumil (termasuk edit nama/alamat) memicu
    // transaction read+write di dokumen statistics. Lewati update yang tidak
    // menyentuh is_hamil maupun ambang SF — tanpa console.log agar tidak
    // menambah biaya logging per update.
    if (!bumilUpdateNeedsStats(before, after)) return;

    const statsRef = db.doc(`statistics/${after.id_bidan}`);
    const latestKehamilan = after.latest_kehamilan;
    const riwayat = after.riwayat || [];
    const currentMonth = getMonthString(
      toSafeDate(latestKehamilan?.created_at) || new Date()
    );

    await db.runTransaction(async (t) => {
      const doc = await t.get(statsRef);
      const existing = doc.exists ? doc.data() : {};
      const byMonth = existing.by_month || {};
      const monthData = byMonth[currentMonth] || {};
      const resti = monthData.resti || {};
      const sf = monthData.sf || {};
      const kehamilanExisting = existing.kehamilan || {};

      let jarakHamil = resti.jarak_hamil || 0;
      let bbBayiUnder2500 = resti.bb_bayi_under_2500 || 0;
      let allBumilCount = kehamilanExisting.all_bumil_count || 0;

      // === is_hamil: false -> true ===
      if (!before.is_hamil && after.is_hamil) {
        // cari last birth date
        const birthDates = riwayat
          .map((r) => toSafeDate(r?.tgl_lahir))
          .filter((d) => d)
          .sort((a, b) => b.getTime() - a.getTime());
        const lastBirthDate = birthDates.length > 0 ? birthDates[0] : null;
        const createdAt = toSafeDate(latestKehamilan?.created_at);

        // resti jarak kehamilan < 2 tahun
        if (lastBirthDate && createdAt) {
          const diffDays = Math.floor(
            (createdAt.getTime() - lastBirthDate.getTime()) / (1000 * 60 * 60 * 24)
          );
          const diffYears = diffDays / 365;
          console.log(`[updateKehamilanStats] ${after.id_bidan}: diffYears=${diffYears}`);
          if (diffYears < 2) jarakHamil++;
        }

        // resti riwayat untuk berat bayi < 2500
        const hasUnder2500 = riwayat.some((r) => {
          const w = r?.berat_bayi;
          return (
            w !== undefined && w !== null && !isNaN(Number(w)) && Number(w) < 2500
          );
        });
        if (hasUnder2500) bbBayiUnder2500++;
      }

      // === is_hamil: true -> false ===
      if (before.is_hamil && !after.is_hamil) {
        allBumilCount = Math.max(allBumilCount - 1, 0);
      }

      // === SF Tracking (perbaikan akurasi 15 Des 2026) ===
      // Sebelumnya +1 untuk semua ambang yang <= sf_count pada SETIAP update —
      // counter menggembung seiring frekuensi edit. Kini +1 hanya untuk ambang
      // yang baru diseberangi (nilai sebelumnya < t <= nilai baru). Nilai lama
      // yang sudah menggembung tidak dikoreksi otomatis — jalankan
      // recalculate/manual reset bila perlu (recalculate sendiri tidak
      // menghitung sf).
      const updatedSf = {};
      if (after.is_hamil) {
        // Baseline dari sfBaseline() — definisi yang sama dipakai
        // bumilUpdateNeedsStats (false→true = kehamilan baru, baseline 0).
        const sfBase = sfBaseline(before, after);
        const sfNow = Number(after.latest_kehamilan?.sf_count ?? 0);
        const crossed = newlyCrossedSfThresholds(sfBase, sfNow);
        for (const tVal of crossed) {
          updatedSf[tVal] = (typeof sf[tVal] === "number" ? sf[tVal] : 0) + 1;
          console.log(
            `[updateKehamilanStats] ${after.id_bidan}: SF ambang ${tVal} hari terlampaui (sf_count ${sfBase} -> ${sfNow})`
          );
        }
      }

      // === Commit Transaction ===
      // updatedSf hanya berisi ambang yang berubah — merge menuliskan
      // ke kunci tersebut saja, ambang lain tetap.
      const sfPatch =
        after.is_hamil && Object.keys(updatedSf).length > 0
          ? { sf: updatedSf }
          : {};

      t.set(
        statsRef,
        {
          kehamilan: { all_bumil_count: allBumilCount },
          by_month: {
            [currentMonth]: {
              resti: {
                jarak_hamil: jarakHamil,
                bb_bayi_under_2500: bbBayiUnder2500,
              },
              ...sfPatch,
            },
          },
        },
        { merge: true }
      );
    });
  }
);
