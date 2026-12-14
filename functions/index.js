// index.js
import dotenv from "dotenv";

const projectId = process.env.GCLOUD_PROJECT;

// environment by dotenv
if (projectId === "ebidan-dev") {
  dotenv.config({ path: ".env.dev" });
} else {
  dotenv.config({ path: ".env.prod" });
}

if (!process.env.APP_ENV) {
  throw new Error("APP_ENV is not set");
}

import { incrementPasienCount } from "./modules/bumil/increment_pasien.js";
import { decrementPasienCount } from "./modules/bumil/decrement_pasien.js";
import { recalculateBumilStats } from "./modules/bumil/recalculate_bumil.js";
import { recalculateKunjunganStats } from "./modules/kunjungan/recalculate_kunjungan.js";
import { decrementKunjunganCount } from "./modules/kunjungan/decrement_kunjungan.js";
import { incrementKunjunganCount } from "./modules/kunjungan/increment_kunjungan.js";
import { decrementKehamilanCount } from "./modules/kehamilan/decrement_kehamilan.js";
import { incrementKehamilanCount } from "./modules/kehamilan/increment_kehamilan.js";
import { updateKehamilanStats } from "./modules/kehamilan/update_kehamilan.js";
import { recalculateKehamilanStats } from "./modules/kehamilan/recalculate_kehamilan.js";
import { decrementPersalinanCount } from "./modules/persalinan/decrement_persalinan.js";
import { incrementPersalinanCount } from "./modules/persalinan/increment_persalinan.js";
import { recalculatePersalinanStats } from "./modules/persalinan/recalculate_persalinan.js";
import { saveSubscription } from "./modules/subscription/save_subscription.js";
import { verifySubscription } from "./modules/subscription/verify_subscription.js";
import { handleSubscriptionUpdate } from "./modules/subscription/rtdn_subscription.js";
import { migratePremiumUntil } from "./modules/subscription/migrate_premium_until.js";
import { redeemAccessCode } from "./modules/access_code/redeem_access_code.js";
import { weeklyThursdayBroadcast } from "./modules/notification/notif_weekly_thursday.js";
import { weeklySundayBroadcast } from "./modules/notification/notif_weekly_edu.js";
import { monthlyReportBroadcast } from "./modules/notification/notif_monthly_report.js";

export { 
    incrementPasienCount, 
    decrementPasienCount, 
    recalculateBumilStats, 
    recalculateKunjunganStats, 
    decrementKunjunganCount, 
    incrementKunjunganCount, 
    decrementKehamilanCount,
    incrementKehamilanCount,
    updateKehamilanStats,
    incrementPersalinanCount,
    recalculatePersalinanStats,
    decrementPersalinanCount,
    recalculateKehamilanStats,
    saveSubscription,
    verifySubscription,
    handleSubscriptionUpdate,
    migratePremiumUntil,
    redeemAccessCode,
    weeklyThursdayBroadcast,
    weeklySundayBroadcast,
    monthlyReportBroadcast
};
