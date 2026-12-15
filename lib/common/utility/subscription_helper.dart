import 'package:cloud_functions/cloud_functions.dart';
import 'package:ebidan/common/Utils.dart';
import 'package:ebidan/data/models/bidan_model.dart';
import 'package:ebidan/state_management/auth/cubit/user_cubit.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SubscriptionHelper {
  /// 🔹 Jalankan setiap kali app dibuka, untuk memastikan status terkini
  static Future<void> verify({
    required String productId,
    required String purchaseToken,
    required UserCubit user,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
      region: 'asia-southeast2',
    );
    try {
      final callable = functions.httpsCallable('verifySubscription');

      // packageName dinamis dari perangkat (fix #7): sebelumnya hardcode
      // 'id.ebidan.aos' — iOS mengirim purchase token App Store dengan
      // nama paket Android, sehingga verifikasi selalu gagal di iOS.
      final packageName = (await PackageInfo.fromPlatform()).packageName;

      final result = await callable.call({
        'packageName': packageName,
        'productId': productId,
        'purchaseToken': purchaseToken,
      });

      final data = result.data;
      if (data == null || data['success'] != true) {
        debugPrint('Verifikasi subscription gagal');
        return;
      }

      final subsRaw = data['subscription'];
      if (subsRaw is! Map) {
        debugPrint('Respons verifySubscription tanpa data subscription');
        return;
      }
      final subs = Map<String, dynamic>.from(subsRaw);

      final expiryDate = Utils.toDateTime(subs['expiry_date']);
      if (expiryDate == null) {
        debugPrint('Respons verifySubscription tanpa expiry_date valid');
        return;
      }

      final bidan = user.state;
      if (bidan == null) return;

      final newSubs = Subscription(
        autoRenew: subs['auto_renew'] ?? false,
        expiryDate: expiryDate,
        status: subs['status'] ?? '',
        lastVerified: Utils.toDateTime(subs['last_verified']),
        orderId: subs['order_id'],
        productId: subs['product_id'],
        purchaseToken: subs['purchase_token'],
        startDate: Utils.toDateTime(subs['start_date']),
        platform: subs['platform'] ?? '',
        updatedAt: Utils.toDateTime(subs['updated_at']),
      );

      user.loggedInUser(
        bidan.copyWith(
          subscription: newSubs,
          premiumUntil: expiryDate,
          premiumSource: PremiumType.subscription.name,
        ),
      );
    } catch (e) {
      debugPrint('verifySubscription error: $e');
    }
  }
}
