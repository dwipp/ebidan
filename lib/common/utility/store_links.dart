import 'dart:io';

import 'package:ebidan/common/utility/remote_config_helper.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// URL untuk membuka halaman update app di store.
///
/// Prioritas:
/// 1. `version_url` dari Remote Config (bisa diarahkan ke store mana pun).
/// 2. Android: URL Play Store dinamis dari package name asli perangkat
///    (fix #7 — sebelumnya `id.ebidan.aos` di-hardcode di dua tempat).
/// 3. iOS: null jika `version_url` kosong — URL App Store butuh numeric
///    app id yang belum tersedia; caller harus menangani null.
///
/// Catatan: packageName yang dikirim ke callable `verifySubscription`
/// juga kini diambil dinamis (lihat subscription_helper.dart).
Future<String?> updateStoreUrl() async {
  final versionUrl = RemoteConfigHelper.versionUrl;
  if (versionUrl.isNotEmpty) return versionUrl;

  if (Platform.isIOS) return null;

  final info = await PackageInfo.fromPlatform();
  return 'https://play.google.com/store/apps/details?id=${info.packageName}';
}
