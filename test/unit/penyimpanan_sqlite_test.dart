import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:take_wealth/models/anggaran.dart';
import 'package:take_wealth/models/kurs.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/state/keuangan_state.dart';
import 'package:take_wealth/state/sinkron_state.dart';
import 'package:take_wealth/storage/basis_data.dart';
import 'package:take_wealth/storage/cache_kurs.dart';
import 'package:take_wealth/storage/keuangan_sqlite.dart';

import '../helpers/cloud_sementara.dart';

Transaksi _transaksi(
  String id,
  int jumlah, {
  Kategori kategori = Kategori.makan,
  int waktu = 100,
  String mataUang = 'IDR',
  double? jumlahAsing,
  double? kurs,
  String catatan = '',
}) => Transaksi(
  id: id,
  jumlah: jumlah,
  kategori: kategori,
  tanggal: DateTime(2026, 12, 22),
  catatan: catatan,
  mataUang: mataUang,
  jumlahAsing: jumlahAsing,
  kurs: kurs,
  diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(waktu),
);

Anggaran _anggaran(
  String bulan,
  Kategori? kategori,
  int batas, {
  int waktu = 100,
}) => Anggaran(
  bulan: bulan,
  kategori: kategori,
  batas: batas,
  diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(waktu),
);

void main() {
  sqfliteFfiInit();

  late KeuanganSqlite penyimpanan;

  setUp(() {
    penyimpanan = KeuanganSqlite(
      pabrik: databaseFactoryFfi,
      lokasi: inMemoryDatabasePath,
    );
  });

  tearDown(() => penyimpanan.tutup());

  test('transaksi tersimpan per akun dan menjadi draf', () async {
    final t = _transaksi(
      't1',
      79840,
      kategori: Kategori.kuliah,
      mataUang: 'USD',
      jumlahAsing: 4.99,
      kurs: 16000,
      catatan: 'Templat',
    );
    await penyimpanan.simpanTransaksi('a', t);
    await penyimpanan.simpanTransaksi('b', _transaksi('t2', 5000));

    final milikA = await penyimpanan.muatTransaksi('a');
    expect(milikA, hasLength(1));
    expect(milikA.single.id, 't1');
    expect(milikA.single.jumlah, 79840);
    expect(milikA.single.kategori, Kategori.kuliah);
    expect(milikA.single.tanggal, DateTime(2026, 12, 22));
    expect(milikA.single.mataUang, 'USD');
    expect(milikA.single.jumlahAsing, 4.99);
    expect(milikA.single.kurs, 16000);
    expect(milikA.single.catatan, 'Templat');
    expect(
      milikA.single.diperbaruiPada,
      DateTime.fromMillisecondsSinceEpoch(100),
    );
    expect(milikA.single.tersinkron, isFalse);

    final draf = await penyimpanan.ambilDraf('a');
    expect(draf.transaksi.map((t) => t.id), ['t1']);
    expect(await penyimpanan.muatTransaksi('c'), isEmpty);
  });

  test('tandaiTransaksi hanya untuk versi yang dikirim', () async {
    final awal = _transaksi('t1', 10000, waktu: 100);
    await penyimpanan.simpanTransaksi('a', awal);
    await penyimpanan.tandaiTransaksi('a', awal);
    expect((await penyimpanan.ambilDraf('a')).transaksi, isEmpty);
    expect((await penyimpanan.muatTransaksi('a')).single.tersinkron, isTrue);

    // Diubah lagi sebelum pengiriman selesai: tetap draf.
    final kirim = _transaksi('t1', 20000, waktu: 200);
    final ubah = _transaksi('t1', 30000, waktu: 300);
    await penyimpanan.simpanTransaksi('a', kirim);
    await penyimpanan.simpanTransaksi('a', ubah);
    await penyimpanan.tandaiTransaksi('a', kirim);

    final draf = await penyimpanan.ambilDraf('a');
    expect(draf.transaksi.single.jumlah, 30000);
    expect(draf.transaksi.single.tersinkron, isFalse);

    await penyimpanan.tandaiTransaksi('a', ubah);
    expect((await penyimpanan.ambilDraf('a')).transaksi, isEmpty);
  });

  test(
    'transaksi yang dihapus menjadi penanda hapus sampai dikonfirmasi',
    () async {
      final t = _transaksi('t1', 5000);
      await penyimpanan.simpanTransaksi('a', t);
      await penyimpanan.tandaiTransaksi('a', t);

      await penyimpanan.hapusTransaksi('a', 't1');
      expect(await penyimpanan.muatTransaksi('a'), isEmpty);
      expect((await penyimpanan.ambilDraf('a')).dihapus.keys, ['t1']);

      // Data akun lain tidak ikut terhapus.
      await penyimpanan.simpanTransaksi('b', _transaksi('t1', 7000));
      await penyimpanan.hapusTransaksi('a', 't1');
      expect(await penyimpanan.muatTransaksi('b'), hasLength(1));

      await penyimpanan.tandaiTerhapus('a', 't1');
      expect((await penyimpanan.ambilDraf('a')).dihapus, isEmpty);
    },
  );

  test('terapkanTransaksi mengikuti isi cloud dan versi terbaru', () async {
    // Data sinkron yang tidak ada lagi di cloud ikut terhapus.
    final lama = _transaksi('hilang', 1000, waktu: 100);
    await penyimpanan.simpanTransaksi('a', lama);
    await penyimpanan.tandaiTransaksi('a', lama);

    final dariCloud = _transaksi('t1', 5000, waktu: 200);
    await penyimpanan.terapkanTransaksi('a', [dariCloud]);
    final isi = await penyimpanan.muatTransaksi('a');
    expect(isi.map((t) => t.id), ['t1']);
    expect(isi.single.tersinkron, isTrue);

    // Draf lokal lebih baru dipertahankan.
    final drafBaru = _transaksi('t1', 6000, waktu: 300);
    await penyimpanan.simpanTransaksi('a', drafBaru);
    await penyimpanan.terapkanTransaksi('a', [dariCloud]);
    expect((await penyimpanan.muatTransaksi('a')).single.jumlah, 6000);

    // Cloud lebih baru menggantikan draf lama dan tidak menjadi draf lagi.
    final cloudLebihBaru = _transaksi('t1', 7000, waktu: 400);
    await penyimpanan.terapkanTransaksi('a', [cloudLebihBaru]);
    final hasil = (await penyimpanan.muatTransaksi('a')).single;
    expect(hasil.jumlah, 7000);
    expect(hasil.tersinkron, isTrue);
    expect((await penyimpanan.ambilDraf('a')).transaksi, isEmpty);

    // Penanda hapus yang lebih baru dipertahankan; yang lebih lama kalah.
    await penyimpanan.hapusTransaksi('a', 't1');
    await penyimpanan.terapkanTransaksi('a', [cloudLebihBaru]);
    expect((await penyimpanan.ambilDraf('a')).dihapus.keys, ['t1']);

    final cloudSesudahHapus = _transaksi('t1', 8000, waktu: 9999999999999);
    await penyimpanan.terapkanTransaksi('a', [cloudSesudahHapus]);
    expect((await penyimpanan.muatTransaksi('a')).single.jumlah, 8000);
    expect((await penyimpanan.ambilDraf('a')).dihapus, isEmpty);
  });

  test('anggaran per bulan dan kategori tersimpan sebagai draf', () async {
    await penyimpanan.simpanAnggaran('a', _anggaran('2026-12', null, 1000000));
    await penyimpanan.simpanAnggaran(
      'a',
      _anggaran('2026-12', Kategori.makan, 400000),
    );
    final isi = await penyimpanan.muatAnggaran('a');
    expect(isi, hasLength(2));
    final total = isi.singleWhere((a) => a.kategori == null);
    expect(total.id, '2026-12_total');
    expect(total.batas, 1000000);

    final draf = await penyimpanan.ambilDraf('a');
    expect(draf.anggaran, hasLength(2));

    // Batas nol tetap dikirim ke cloud, tetapi tidak ditampilkan.
    await penyimpanan.simpanAnggaran('a', _anggaran('2026-12', null, 0));
    expect(await penyimpanan.muatAnggaran('a'), hasLength(1));
    await penyimpanan.tandaiAnggaran(
      'a',
      _anggaran('2026-12', Kategori.makan, 400000),
    );
    expect((await penyimpanan.ambilDraf('a')).anggaran, hasLength(1));
  });

  test(
    'terapkanAnggaran menyamakan data dan mempertahankan draf lebih baru',
    () async {
      await penyimpanan.simpanAnggaran('a', _anggaran('2026-12', null, 900000));
      await penyimpanan.simpanAnggaran('a', _anggaran('2026-11', null, 800000));
      await penyimpanan.tandaiAnggaran('a', _anggaran('2026-12', null, 900000));
      await penyimpanan.tandaiAnggaran('a', _anggaran('2026-11', null, 800000));

      // Bulan November tidak ada di cloud lagi.
      await penyimpanan.terapkanAnggaran('a', [
        _anggaran('2026-12', null, 950000, waktu: 200),
        _anggaran('2026-12', Kategori.makan, 300000, waktu: 200),
      ]);
      var isi = await penyimpanan.muatAnggaran('a');
      expect(
        isi.map((a) => a.id),
        containsAll(['2026-12_total', '2026-12_makan']),
      );
      expect(isi, hasLength(2));
      expect(isi.singleWhere((a) => a.kategori == null).batas, 950000);

      // Draf lokal lebih baru menang; draf lama diganti cloud.
      await penyimpanan.simpanAnggaran(
        'a',
        _anggaran('2026-12', Kategori.makan, 350000, waktu: 300),
      );
      await penyimpanan.simpanAnggaran(
        'a',
        _anggaran('2026-12', null, 1000000, waktu: 100),
      );
      await penyimpanan.terapkanAnggaran('a', [
        _anggaran('2026-12', null, 950000, waktu: 200),
        _anggaran('2026-12', Kategori.makan, 300000, waktu: 200),
      ]);
      isi = await penyimpanan.muatAnggaran('a');
      expect(isi.singleWhere((a) => a.kategori == null).batas, 950000);
      expect(
        isi.singleWhere((a) => a.kategori == Kategori.makan).batas,
        350000,
      );
      final draf = await penyimpanan.ambilDraf('a');
      expect(draf.anggaran.single.kategori, Kategori.makan);
    },
  );

  test(
    'sinkronisasi dengan SQLite mengirim draf lalu menandai tersinkron',
    () async {
      // Operasi SQLite lewat isolate butuh beberapa putaran event loop.
      Future<void> tunggu(bool Function() syarat) async {
        for (var i = 0; i < 200 && !syarat(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }

      final cloud = CloudSementara()..offline = true;
      final keuangan = KeuanganState(penyimpanan, 'uji');
      final sinkron = SinkronState(penyimpanan, cloud, 'uji', keuangan);
      addTearDown(sinkron.dispose);
      await tunggu(() => keuangan.siap && !sinkron.berjalan);

      await keuangan.simpanTransaksi(
        jumlah: 5000,
        kategori: Kategori.makan,
        tanggal: DateTime.now(),
      );
      await tunggu(() => sinkron.jumlahDraf == 1 && !sinkron.berjalan);
      expect(sinkron.jumlahDraf, 1);
      expect(sinkron.galat, contains('internet'));
      expect(
        (await penyimpanan.muatTransaksi('uji')).single.tersinkron,
        isFalse,
      );

      cloud.offline = false;
      await sinkron.sinkronkan();
      await tunggu(() => sinkron.jumlahDraf == 0 && !sinkron.berjalan);
      expect(sinkron.jumlahDraf, 0);
      expect(keuangan.transaksiBulan().single.tersinkron, isTrue);
      expect(
        (await penyimpanan.muatTransaksi('uji')).single.tersinkron,
        isTrue,
      );
    },
  );

  group('data yang sama diubah di dua HP', () {
    late CloudSementara cloud;

    Future<SinkronState> mulai() async {
      final keuangan = KeuanganState(penyimpanan, 'uji');
      final sinkron = SinkronState(penyimpanan, cloud, 'uji', keuangan);
      addTearDown(sinkron.dispose);
      for (var i = 0; i < 200 && (sinkron.berjalan || !keuangan.siap); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      return sinkron;
    }

    setUp(() => cloud = CloudSementara());

    test('draf lama tidak menimpa data cloud yang lebih baru', () async {
      await penyimpanan.simpanTransaksi(
        'uji',
        _transaksi('t1', 10000, waktu: 100),
      );
      await penyimpanan.simpanAnggaran(
        'uji',
        _anggaran('2026-12', null, 500000, waktu: 100),
      );
      cloud.transaksi['t1'] = _transaksi('t1', 25000, waktu: 200);
      cloud.anggaran['2026-12_total'] = _anggaran(
        '2026-12',
        null,
        900000,
        waktu: 200,
      );

      final sinkron = await mulai();
      expect(cloud.transaksi['t1']!.jumlah, 25000);
      expect(cloud.anggaran['2026-12_total']!.batas, 900000);
      expect((await penyimpanan.muatTransaksi('uji')).single.jumlah, 25000);
      expect((await penyimpanan.muatAnggaran('uji')).single.batas, 900000);
      expect(sinkron.jumlahDraf, 0);
    });

    test('draf yang lebih baru tetap terkirim', () async {
      await penyimpanan.simpanTransaksi(
        'uji',
        _transaksi('t1', 10000, waktu: 300),
      );
      cloud.transaksi['t1'] = _transaksi('t1', 25000, waktu: 200);
      final sinkron = await mulai();
      expect(cloud.transaksi['t1']!.jumlah, 10000);
      expect(sinkron.jumlahDraf, 0);
    });

    test('cloud yang berubah sebelum kabarnya sampai tidak tertimpa', () async {
      final sinkron = await mulai();
      // HP lain sudah menulis, tetapi HP ini belum menerima perubahannya.
      cloud.transaksi['t1'] = _transaksi('t1', 25000, waktu: 200);
      cloud.transaksi['t2'] = _transaksi('t2', 7000, waktu: 9999999999999);
      await penyimpanan.simpanTransaksi(
        'uji',
        _transaksi('t1', 10000, waktu: 100),
      );
      await penyimpanan.simpanTransaksi('uji', _transaksi('t2', 5000));
      await penyimpanan.hapusTransaksi('uji', 't2');
      await sinkron.sinkronkan();
      expect(cloud.transaksi['t1']!.jumlah, 25000);
      expect(cloud.transaksi['t2']!.jumlah, 7000);
      expect(sinkron.jumlahDraf, 2);

      cloud.kabarkan();
      for (var i = 0; i < 200 && sinkron.jumlahDraf > 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final isi = await penyimpanan.muatTransaksi('uji');
      expect({for (final t in isi) t.id: t.jumlah}, {'t1': 25000, 't2': 7000});
      expect(sinkron.jumlahDraf, 0);
    });
  });

  test('database lokal bisa dibuka lewat factory global di desktop', () async {
    if (!Platform.isWindows && !Platform.isLinux) return;
    siapkanDatabaseLokal();
    final db = await bukaBasisData(lokasi: inMemoryDatabasePath);
    final tabel = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(
      tabel.map((b) => b['name']),
      containsAll(['transaksi', 'anggaran', 'cache_kurs']),
    );
    await db.close();
  });

  test('kurs terakhir tersimpan dan dibaca sebagai cache', () async {
    final cache = CacheKursSqlite(
      pabrik: databaseFactoryFfi,
      lokasi: inMemoryDatabasePath,
    );
    addTearDown(cache.tutup);

    expect(await cache.muat(), isNull);
    final kurs = Kurs(
      rupiahPerUnit: const {'USD': 16000, 'SGD': 20000},
      diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    await cache.simpan(kurs);

    final dibaca = await cache.muat();
    expect(dibaca, isNotNull);
    expect(dibaca!.rupiahPerUnit, {'USD': 16000, 'SGD': 20000});
    expect(dibaca.diperbaruiPada, kurs.diperbaruiPada);
    expect(dibaca.dariCache, isTrue);

    // Simpan berikutnya mengganti seluruh isi lama.
    final baru = Kurs(
      rupiahPerUnit: const {'USD': 16500},
      diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(1800000000000),
    );
    await cache.simpan(baru);
    final dibacaLagi = await cache.muat();
    expect(dibacaLagi!.rupiahPerUnit, {'USD': 16500});
    expect(dibacaLagi.diperbaruiPada, baru.diperbaruiPada);
  });
}
