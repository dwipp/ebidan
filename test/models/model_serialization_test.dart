import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ebidan/data/models/bumil_model.dart';
import 'package:ebidan/data/models/riwayat_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Test untuk crash hydrated state yang ditemukan di review:
/// Riwayat.toMap menyimpan tgl_lahir sebagai String ISO, sedangkan
/// fromMap lama melakukan cast keras `as Timestamp` → TypeError
/// setiap kali Bumil di-restore dari HydratedBloc.
void main() {
  group('Riwayat.fromMap', () {
    test('menerima String ISO hasil toMap (round trip hydrated)', () {
      final original = Riwayat(
        id: 'r1',
        tglLahir: DateTime(2023, 5, 17),
        beratBayi: 3000,
        komplikasi: '',
        panjangBayi: '48',
        penolong: 'bidan',
        statusBayi: 'hidup',
        statusLahir: 'spontan',
        statusTerm: 'term',
        tempat: 'puskesmas',
      );

      final restored = Riwayat.fromMap(original.toMap());

      expect(restored.id, 'r1');
      expect(restored.tglLahir, DateTime(2023, 5, 17));
      expect(restored.beratBayi, 3000);
    });

    test('menerima Timestamp Firestore', () {
      final map = {
        'id': 'r2',
        'tgl_lahir': Timestamp.fromDate(DateTime(2022, 1, 2)),
        'berat_bayi': 2500,
      };

      final riwayat = Riwayat.fromMap(map);

      expect(riwayat.tglLahir, DateTime(2022, 1, 2));
    });

    test('tidak crash saat tgl_lahir kosong', () {
      final riwayat = Riwayat.fromMap({'id': 'r3'});

      expect(riwayat.id, 'r3');
      expect(riwayat.tglLahir, isA<DateTime>());
    });
  });

  group('Bumil.fromJson (hydrated)', () {
    test('round trip toJson → fromJson mempertahankan data', () {
      final original = Bumil(
        idBumil: 'b1',
        idBidan: 'bidan1',
        namaIbu: 'Sari',
        namaSuami: 'Budi',
        noHp: '0812',
        nikIbu: '123',
        nikSuami: '456',
        kkIbu: '789',
        kkSuami: '789',
        alamat: 'Jl. Mawar',
        agamaIbu: 'islam',
        agamaSuami: 'islam',
        bloodIbu: 'O',
        bloodSuami: 'A',
        birthdateIbu: DateTime(1995, 3, 4),
        birthdateSuami: DateTime(1993, 8, 9),
        jobIbu: 'irt',
        jobSuami: 'petani',
        pendidikanIbu: 'SMA',
        pendidikanSuami: 'SMP',
        createdAt: DateTime(2026, 12, 1),
        riwayat: [
          Riwayat(
            id: 'r1',
            tglLahir: DateTime(2020, 2, 2),
            beratBayi: 2800,
            komplikasi: '',
            panjangBayi: '47',
            penolong: 'bidan',
            statusBayi: 'hidup',
            statusLahir: 'spontan',
            statusTerm: 'term',
            tempat: 'rumah',
          ),
        ],
        isHamil: true,
      );

      final restored = Bumil.fromJson(original.toJson());

      expect(restored.idBumil, 'b1');
      expect(restored.namaIbu, 'Sari');
      expect(restored.isHamil, isTrue);
      expect(restored.birthdateIbu, DateTime(1995, 3, 4));
      expect(restored.createdAt, DateTime(2026, 12, 1));
      expect(restored.riwayat?.length, 1);
      // Inti perbaikan: riwayat yang tadinya crash saat di-restore.
      expect(restored.riwayat?.first.tglLahir, DateTime(2020, 2, 2));
    });

    test('tidak crash saat semua field kosong/null', () {
      final bumil = Bumil.fromJson({});

      expect(bumil.idBumil, '');
      expect(bumil.namaIbu, '');
      expect(bumil.birthdateIbu, isNull);
      expect(bumil.riwayat, isNull);
      expect(bumil.isHamil, isFalse);
    });
  });
}
