import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Nama berkas SQLite di HP. Isinya dipakai bersama oleh transaksi, anggaran,
/// dan kurs terakhir.
const namaBasisData = 'take_wealth.db';
const versiBasisData = 1;

bool _factoryDisiapkan = false;

/// Menyiapkan factory SQLite untuk platform desktop.
///
/// Di Android/iOS/macOS, plugin `sqflite` sudah mengisi [databaseFactory]
/// sendiri. Di Windows dan Linux plugin itu tidak tersedia, jadi aplikasi
/// memakai `sqflite_common_ffi`. Dipanggil sekali di `main()` sebelum
/// `runApp`, dan tetap aman dipanggil berulang kali.
void siapkanDatabaseLokal() {
  if (_factoryDisiapkan) return;
  _factoryDisiapkan = true;
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}

/// Membuka [namaBasisData] dan membuat tabelnya saat pertama kali dipakai.
///
/// [pabrik] dan [lokasi] hanya diganti oleh test, supaya bisa memakai
/// `sqflite_common_ffi` dan database di memori.
Future<Database> bukaBasisData({DatabaseFactory? pabrik, String? lokasi}) {
  if (pabrik == null) siapkanDatabaseLokal();
  final factory = pabrik ?? databaseFactory;
  return factory.getDatabasesPath().then((folder) {
    final path = lokasi ?? '$folder${Platform.pathSeparator}$namaBasisData';
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: versiBasisData,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS transaksi (
              uid TEXT NOT NULL,
              id TEXT NOT NULL,
              jumlah INTEGER NOT NULL,
              jenis TEXT NOT NULL,
              kategori TEXT NOT NULL,
              tanggal TEXT NOT NULL,
              catatan TEXT NOT NULL DEFAULT '',
              mata_uang TEXT NOT NULL DEFAULT 'IDR',
              jumlah_asing REAL,
              kurs REAL,
              diperbarui_pada INTEGER NOT NULL,
              sinkron TEXT NOT NULL,
              PRIMARY KEY (uid, id)
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS anggaran (
              uid TEXT NOT NULL,
              bulan TEXT NOT NULL,
              kategori TEXT NOT NULL,
              batas INTEGER NOT NULL,
              diperbarui_pada INTEGER NOT NULL,
              sinkron TEXT NOT NULL,
              PRIMARY KEY (uid, bulan, kategori)
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS cache_kurs (
              mata_uang TEXT NOT NULL PRIMARY KEY,
              rupiah REAL NOT NULL,
              diperbarui_pada INTEGER NOT NULL
            )
          ''');
        },
      ),
    );
  });
}
