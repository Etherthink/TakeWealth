import 'package:sqflite/sqflite.dart';

import '../models/kurs.dart';
import 'basis_data.dart';

/// Kurs terakhir yang berhasil diambil.
abstract interface class CacheKurs {
  Future<Kurs?> muat();
  Future<void> simpan(Kurs kurs);
}

/// Menyimpan kurs terakhir di tabel `cache_kurs`, supaya halaman Kurs masih
/// bisa dibuka walaupun HP sedang tanpa internet.
class CacheKursSqlite implements CacheKurs {
  CacheKursSqlite({this.pabrik, this.lokasi});

  /// Hanya diisi oleh test, supaya bisa memakai database di memori.
  final DatabaseFactory? pabrik;
  final String? lokasi;
  Future<Database>? _basis;

  Future<Database> get _db => _basis ??= _buka();

  Future<Database> _buka() async {
    try {
      return await bukaBasisData(pabrik: pabrik, lokasi: lokasi);
    } catch (_) {
      // Kegagalan membuka tidak disimpan, supaya percobaan berikutnya membuka
      // ulang.
      _basis = null;
      rethrow;
    }
  }

  /// Menutup database. Dipakai test; aplikasi cukup membiarkannya terbuka.
  Future<void> tutup() async {
    final basis = _basis;
    _basis = null;
    if (basis == null) return;
    try {
      await (await basis).close();
    } catch (_) {
      // Database memang gagal dibuka.
    }
  }

  @override
  Future<Kurs?> muat() async {
    final db = await _db;
    final baris = await db.query('cache_kurs');
    if (baris.isEmpty) return null;
    final rupiahPerUnit = <String, double>{};
    var waktu = 0;
    for (final b in baris) {
      rupiahPerUnit[b['mata_uang']! as String] = (b['rupiah']! as num)
          .toDouble();
      final t = (b['diperbarui_pada']! as num).toInt();
      if (t > waktu) waktu = t;
    }
    return Kurs(
      rupiahPerUnit: rupiahPerUnit,
      diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(waktu),
      dariCache: true,
    );
  }

  @override
  Future<void> simpan(Kurs kurs) async {
    final db = await _db;
    await db.transaction((txn) async {
      // Tabel hanya berisi kurs terakhir, jadi isi lama diganti semuanya.
      await txn.delete('cache_kurs');
      final batch = txn.batch();
      final waktu = kurs.diperbaruiPada.millisecondsSinceEpoch;
      for (final e in kurs.rupiahPerUnit.entries) {
        batch.insert('cache_kurs', {
          'mata_uang': e.key,
          'rupiah': e.value,
          'diperbarui_pada': waktu,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }
}
