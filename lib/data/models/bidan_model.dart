// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:cloud_firestore/cloud_firestore.dart';

enum PremiumType { none, trial, subscription }

class PremiumStatus {
  final bool isPremium;
  final PremiumType premiumType;
  final DateTime? expiryDate;

  PremiumStatus({
    required this.isPremium,
    required this.premiumType,
    this.expiryDate,
  });
}

class Bidan {
  final String? photoUrl;
  final bool active;
  final DateTime createdAt;
  final String email;
  final String nama;
  final String noHp;
  final String role;
  final String? kategoriBidan;

  // premium
  final String? premiumSource;
  DateTime? premiumUntil;
  final Subscription? subscription;
  final Trial trial;

  // PMB
  final String? namaPraktik;
  final String? alamatPraktik;

  // Bidan Desa/Puskesmas
  final String? puskesmas;
  final String? idPuskesmas; // simpan path
  final String? nip;
  final String? desa;

  // Bidan Koordinator
  final List<String>? bidanIds;

  Bidan({
    required this.photoUrl,
    required this.active,
    required this.createdAt,
    this.desa,
    required this.email,
    this.idPuskesmas,
    required this.nama,
    this.nip,
    required this.noHp,
    this.puskesmas,
    required this.role,
    this.bidanIds,
    this.kategoriBidan,
    this.namaPraktik,
    this.alamatPraktik,
    required this.premiumSource,
    required this.premiumUntil,
    required this.subscription,
    required this.trial,
  });

  /// ---------------- FROM FIRESTORE ----------------
  factory Bidan.fromFirestore(
    Map<String, dynamic> json, {
    required String? avatar,
  }) {
    return Bidan(
      photoUrl: avatar,
      active: json['active'] ?? false,
      createdAt: _parseDate(json['created_at']) ?? DateTime.now(),
      desa: json['desa'] ?? '',
      email: json['email'] ?? '',
      idPuskesmas: json['id_puskesmas'] is DocumentReference
          ? (json['id_puskesmas'] as DocumentReference).path
          : null,
      nama: json['nama'] ?? '',
      nip: json['nip'] ?? '',
      noHp: json['no_hp'] ?? '',
      puskesmas: json['puskesmas'] ?? '',
      role: json['role'] ?? '',
      subscription: json['subscription'] != null
          ? Subscription.fromJson(json['subscription'])
          : null,
      trial: Trial.fromJson(json['trial'] ?? {}),
      premiumSource: json['premium_source'] ?? '',
      premiumUntil: _parseDate(json['premium_until']),
      bidanIds: json['bidan_ids'] != null
          ? List<String>.from(json['bidan_ids'])
          : null,
      kategoriBidan: json['kategori_bidan'],
      namaPraktik: json['nama_praktik'],
      alamatPraktik: json['alamat_praktik'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'photo_url': photoUrl,
      'active': active,
      'created_at': createdAt,
      'desa': desa,
      'email': email,
      'id_puskesmas': idPuskesmas != null
          ? FirebaseFirestore.instance.doc(idPuskesmas!)
          : null,
      'nama': nama,
      'nip': nip,
      'no_hp': noHp,
      'puskesmas': puskesmas,
      'role': role,
      if (subscription != null) 'subscription': subscription!.toFirestore(),
      'trial': trial.toFirestore(),
      'premium_source': premiumSource,
      'premium_until': premiumUntil?.millisecondsSinceEpoch,
      'bidan_ids': bidanIds,
      'kategori_bidan': kategoriBidan,
      'nama_praktik': namaPraktik,
      'alamat_praktik': alamatPraktik,
    };
  }

  /// ---------------- FOR HYDRATED BLOC ----------------
  factory Bidan.fromJson(Map<String, dynamic> json) {
    return Bidan(
      photoUrl: json['photo_url'],
      active: json['active'] ?? false,
      createdAt: _parseDate(json['created_at']) ?? DateTime.now(),
      desa: json['desa'] ?? '',
      email: json['email'] ?? '',
      idPuskesmas: json['id_puskesmas'] ?? '',
      nama: json['nama'] ?? '',
      nip: json['nip'] ?? '',
      noHp: json['no_hp'] ?? '',
      puskesmas: json['puskesmas'] ?? '',
      role: json['role'] ?? '',
      subscription: json['subscription'] != null
          ? Subscription.fromJson(json['subscription'])
          : null,
      trial: Trial.fromJson(json['trial'] ?? {}),
      premiumSource: json['premium_source'] ?? '',
      premiumUntil: _parseDate(json['premium_until']) ?? DateTime.now(),
      bidanIds: json['bidan_ids'] != null
          ? List<String>.from(json['bidan_ids'])
          : null,
      kategoriBidan: json['kategori_bidan'],
      namaPraktik: json['nama_praktik'],
      alamatPraktik: json['alamat_praktik'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'photo_url': photoUrl,
      'active': active,
      'created_at': createdAt.toIso8601String(),
      'desa': desa,
      'email': email,
      'id_puskesmas': idPuskesmas,
      'nama': nama,
      'nip': nip,
      'no_hp': noHp,
      'puskesmas': puskesmas,
      'role': role,
      'premium_until': premiumUntil?.toIso8601String(),
      'premium_source': premiumSource,
      if (subscription != null) 'subscription': subscription!.toJson(),
      'trial': trial.toJson(),
      'bidan_ids': bidanIds,
      'kategori_bidan': kategoriBidan,
      'nama_praktik': namaPraktik,
      'alamat_praktik': alamatPraktik,
    };
  }

  /// ---------------- PREMIUM STATUS ----------------
  PremiumStatus get premiumStatus {
    final now = DateTime.now();

    if (premiumUntil != null && premiumUntil!.isAfter(now)) {
      var premiumType = PremiumType.none;
      switch (premiumSource) {
        case 'subscription':
          premiumType = PremiumType.subscription;
          break;
        case 'trial':
          premiumType = PremiumType.trial;
          break;
        default:
          premiumType = PremiumType.none;
          break;
      }
      return PremiumStatus(
        isPremium: true,
        premiumType: premiumType,
        expiryDate: premiumUntil,
      );
    }

    // logic lama, sudah tidak dipakai
    /*else {
      if (trial.expiryDate.isAfter(now)) {
        return PremiumStatus(
          isPremium: true,
          premiumType: PremiumType.trial,
          expiryDate: trial.expiryDate,
        );
      }

      if (subscription != null &&
          (subscription!.status == 'active' ||
              subscription!.status == 'canceled') &&
          subscription!.expiryDate != null &&
          subscription!.expiryDate!.isAfter(now)) {
        return PremiumStatus(
          isPremium: true,
          premiumType: PremiumType.subscription,
          expiryDate: subscription!.expiryDate,
        );
      }
    }*/

    return PremiumStatus(
      isPremium: false,
      premiumType: PremiumType.none,
      expiryDate: null,
    );
  }

  PremiumType get premiumType => premiumStatus.premiumType;
  DateTime? get expiryDate => premiumStatus.expiryDate;
  bool get isSubsCanceled => subscription?.status == 'canceled';

  Bidan copyWith({
    String? photoUrl,
    bool? active,
    DateTime? createdAt,
    String? email,
    String? nama,
    String? noHp,
    String? role,
    String? kategoriBidan,
    String? premiumSource,
    DateTime? premiumUntil,
    Subscription? subscription,
    Trial? trial,
    String? namaPraktik,
    String? alamatPraktik,
    String? puskesmas,
    String? idPuskesmas,
    String? nip,
    String? desa,
    List<String>? bidanIds,
  }) {
    return Bidan(
      photoUrl: photoUrl ?? this.photoUrl,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      email: email ?? this.email,
      nama: nama ?? this.nama,
      noHp: noHp ?? this.noHp,
      role: role ?? this.role,
      kategoriBidan: kategoriBidan ?? this.kategoriBidan,
      premiumSource: premiumSource ?? this.premiumSource,
      premiumUntil: premiumUntil ?? this.premiumUntil,
      subscription: subscription ?? this.subscription,
      trial: trial ?? this.trial,
      namaPraktik: namaPraktik ?? this.namaPraktik,
      alamatPraktik: alamatPraktik ?? this.alamatPraktik,
      puskesmas: puskesmas ?? this.puskesmas,
      idPuskesmas: idPuskesmas ?? this.idPuskesmas,
      nip: nip ?? this.nip,
      desa: desa ?? this.desa,
      bidanIds: bidanIds ?? this.bidanIds,
    );
  }
}

/// ---------------- SUBSCRIPTION ----------------
class Subscription {
  final String? productId;
  final String? purchaseToken;
  final String? orderId;
  final DateTime? startDate;
  final DateTime? expiryDate;
  final String status;
  final String platform;
  final bool autoRenew;
  final DateTime? lastVerified;
  final DateTime? updatedAt;

  Subscription({
    this.autoRenew = false,
    this.expiryDate,
    this.startDate,
    this.status = '',
    this.orderId,
    this.productId,
    this.purchaseToken,
    this.lastVerified,
    this.platform = '',
    this.updatedAt,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      autoRenew: json['auto_renew'] ?? false,
      expiryDate: _parseDate(json['expiry_date']),
      startDate: _parseDate(json['start_date']),
      status: json['status'] ?? '',
      orderId: json['order_id'] ?? '',
      productId: json['product_id'] ?? '',
      purchaseToken: json['purchase_token'] ?? '',
      lastVerified: _parseDate(json['last_verified']),
      platform: json['platform'] ?? '',
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'auto_renew': autoRenew,
      if (expiryDate != null) 'expiry_date': expiryDate!.millisecondsSinceEpoch,
      if (startDate != null) 'start_date': startDate!.millisecondsSinceEpoch,
      'status': status,
      'order_id': orderId,
      'product_id': productId,
      'purchase_token': purchaseToken,
      if (lastVerified != null)
        'last_verified': lastVerified!.millisecondsSinceEpoch,
      'platform': platform,
      if (updatedAt != null) 'updated_at': updatedAt!.millisecondsSinceEpoch,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'auto_renew': autoRenew,
      if (expiryDate != null) 'expiry_date': expiryDate!.toIso8601String(),
      if (startDate != null) 'start_date': startDate!.toIso8601String(),
      'status': status,
      'order_id': orderId,
      'product_id': productId,
      'purchase_token': purchaseToken,
      if (lastVerified != null)
        'last_verified': lastVerified!.toIso8601String(),
      'platform': platform,
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}

/// ---------------- TRIAL ----------------
class Trial {
  final DateTime expiryDate;
  final DateTime startDate;
  final bool used;

  Trial({
    required this.expiryDate,
    required this.startDate,
    required this.used,
  });

  factory Trial.fromJson(Map<String, dynamic> json) {
    return Trial(
      expiryDate: _parseDate(json['expiry_date']) ?? DateTime.now(),
      startDate: _parseDate(json['start_date']) ?? DateTime.now(),
      used: json['used'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {'expiry_date': expiryDate, 'start_date': startDate, 'used': used};
  }

  Map<String, dynamic> toJson() {
    return {
      'expiry_date': expiryDate.toIso8601String(),
      'start_date': startDate.toIso8601String(),
      'used': used,
    };
  }
}

/// ---------------- HELPER ----------------
DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}

class MinimumBidan {
  final String? desa;
  final String email;
  final String nama;
  final String? nip;
  final String noHp;
  final String? puskesmas;
  final DocumentReference? idPuskesmas;
  final String? namaPraktik;
  final String? alamatPraktik;

  MinimumBidan({
    this.desa,
    required this.email,
    required this.nama,
    this.nip,
    required this.noHp,
    this.puskesmas,
    this.idPuskesmas,
    this.namaPraktik,
    this.alamatPraktik,
  });
}
