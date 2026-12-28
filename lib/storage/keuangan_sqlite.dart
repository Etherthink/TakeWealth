import 'package:sqflite/sqflite.dart';

import '../models/anggaran.dart';
import '../models/transaksi.dart';
import 'basis_data.dart';
import 'penyimpanan_keuangan.dart';

/// Tabel `transaksi` dan `anggaran` berisi kolom `uid` supaya data setiap akun
/// terpisah di HP yang sama.
///
/// Kolom `sinkron` berisi:
/// - `perlu_kirim`: draf yang belum terkirim ke Firestore,
/// - `perlu_hapus`: penanda transaksi yang harus dihapus di Firestore,
/// - `tersinkron`: sudah sama dengan Firestore.
class KeuanganSqlite implements PenyimpananKeuangan {
  KeuanganSqlite({this.pabrik, this.lokasi});

  static const _perluKirim = 'perlu_kirim';
  static const _perluHapus = 'perlu_hapus';
  static const _tersinkron = 'tersinkron';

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

  Map<String, Object?> _barisTransaksi(
    String uid,
    Transaksi transaksi,
    String sinkron,
  ) => {'uid': uid, ...transaksi.toMap(), 'sinkron': sinkron};

  Map<String, Object?> _barisAnggaran(
    String uid,
    Anggaran anggaran,
    String sinkron,
  ) => {'uid': uid, ...anggaran.toMap(), 'sinkron': sinkron};

  static String _kunciAnggaran(Anggaran anggaran) => anggaran.id;

  @override
  Future<List<Transaksi>> muatTransaksi(String uid) async {
    final db = await _db;
    final baris = await db.query(
      'transaksi',
      where: 'uid = ? AND sinkron != ?',
      whereArgs: [uid, _perluHapus],
      orderBy: 'tanggal DESC, id DESC',
    );
    return [for (final b in baris) Transaksi.fromMap(b)];
  }

  @override
  Future<List<Anggaran>> muatAnggaran(String uid) async {
    final db = await _db;
    final baris = await db.query(
      'anggaran',
      where: 'uid = ? AND batas > 0',
      whereArgs: [uid],
    );
    return [for (final b in baris) Anggaran.fromMap(b)];
  }

  @override
  Future<void> simpanTransaksi(String uid, Transaksi transaksi) async {
    final db = await _db;
    await db.insert(
      'transaksi',
      _barisTransaksi(uid, transaksi, _perluKirim),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> hapusTransaksi(String uid, String id) async {
    final db = await _db;
    // Barisnya tetap disimpan sebagai penanda hapus sampai Firestore
    // mengonfirmasi penghapusan. Waktunya diperbarui supaya penghapusan ikut
    // aturan versi terbaru saat bentrok dengan perubahan dari HP lain.
    await db.rawUpdate(
      'UPDATE transaksi SET sinkron = ?, diperbarui_pada = ? '
      'WHERE uid = ? AND id = ?',
      [_perluHapus, DateTime.now().millisecondsSinceEpoch, uid, id],
    );
  }

  @override
  Future<void> simpanAnggaran(String uid, Anggaran anggaran) async {
    final db = await _db;
    await db.insert(
      'anggaran',
      _barisAnggaran(uid, anggaran, _perluKirim),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Draf> ambilDraf(String uid) async {
    final db = await _db;
    return db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        where: 'uid = ? AND sinkron = ?',
        whereArgs: [uid, _perluKirim],
      );
      final dihapus = await txn.query(
        'transaksi',
        columns: ['id', 'diperbarui_pada'],
        where: 'uid = ? AND sinkron = ?',
        whereArgs: [uid, _perluHapus],
      );
      final anggaran = await txn.query(
        'anggaran',
        where: 'uid = ? AND sinkron = ?',
        whereArgs: [uid, _perluKirim],
      );
      return (
        transaksi: [for (final b in transaksi) Transaksi.fromMap(b)],
        dihapus: {
          for (final b in dihapus)
            b['id']! as String: DateTime.fromMillisecondsSinceEpoch(
              (b['diperbarui_pada']! as num).toInt(),
            ),
        },
        anggaran: [for (final b in anggaran) Anggaran.fromMap(b)],
      );
    });
  }

  @override
  Future<void> tandaiTransaksi(String uid, Transaksi terkirim) async {
    final db = await _db;
    // Hanya baris yang tidak berubah selama pengiriman yang menjadi tersinkron.
    await db.rawUpdate(
      'UPDATE transaksi SET sinkron = ? '
      'WHERE uid = ? AND id = ? AND sinkron = ? AND diperbarui_pada = ?',
      [
        _tersinkron,
        uid,
        terkirim.id,
        _perluKirim,
        terkirim.diperbaruiPada.millisecondsSinceEpoch,
      ],
    );
  }

  @override
  Future<void> tandaiAnggaran(String uid, Anggaran terkirim) async {
    final db = await _db;
    await db.rawUpdate(
      'UPDATE anggaran SET sinkron = ? '
      'WHERE uid = ? AND bulan = ? AND kategori = ? AND sinkron = ? '
      'AND diperbarui_pada = ?',
      [
        _tersinkron,
        uid,
        terkirim.bulan,
        terkirim.kategori?.name ?? 'total',
        _perluKirim,
        terkirim.diperbaruiPada.millisecondsSinceEpoch,
      ],
    );
  }

  @override
  Future<void> tandaiTerhapus(String uid, String id) async {
    final db = await _db;
    await db.delete(
      'transaksi',
      where: 'uid = ? AND id = ? AND sinkron = ?',
      whereArgs: [uid, id, _perluHapus],
    );
  }

  @override
  Future<void> terapkanTransaksi(String uid, List<Transaksi> cloud) async {
    final db = await _db;
    await db.transaction((txn) async {
      // Draf dan penanda hapus yang belum terkirim dipertahankan, kecuali ada
      // versi cloud yang lebih baru.
      final tertunda = await txn.query(
        'transaksi',
        where: 'uid = ? AND sinkron IN (?, ?)',
        whereArgs: [uid, _perluKirim, _perluHapus],
      );
      final lokal = <String, int>{
        for (final b in tertunda)
          b['id']! as String: (b['diperbarui_pada']! as num).toInt(),
      };

      // Semua baris yang sudah sinkron diganti dengan isi cloud terbaru.
      await txn.delete(
        'transaksi',
        where: 'uid = ? AND sinkron = ?',
        whereArgs: [uid, _tersinkron],
      );

      for (final t in cloud) {
        final waktuCloud = t.diperbaruiPada.millisecondsSinceEpoch;
        final waktuLokal = lokal[t.id];
        if (waktuLokal != null && waktuCloud <= waktuLokal) continue;
        await txn.insert(
          'transaksi',
          _barisTransaksi(uid, t, _tersinkron),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> terapkanAnggaran(String uid, List<Anggaran> cloud) async {
    final db = await _db;
    await db.transaction((txn) async {
      final tertunda = await txn.query(
        'anggaran',
        where: 'uid = ? AND sinkron = ?',
        whereArgs: [uid, _perluKirim],
      );
      final lokal = <String, int>{
        for (final b in tertunda)
          _kunciAnggaran(Anggaran.fromMap(b)): (b['diperbarui_pada']! as num)
              .toInt(),
      };

      await txn.delete(
        'anggaran',
        where: 'uid = ? AND sinkron = ?',
        whereArgs: [uid, _tersinkron],
      );

      for (final a in cloud) {
        final waktuCloud = a.diperbaruiPada.millisecondsSinceEpoch;
        final waktuLokal = lokal[_kunciAnggaran(a)];
        if (waktuLokal != null && waktuCloud <= waktuLokal) continue;
        await txn.insert(
          'anggaran',
          _barisAnggaran(uid, a, _tersinkron),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
