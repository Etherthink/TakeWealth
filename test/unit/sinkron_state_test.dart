import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/services/layanan_cloud.dart';
import 'package:take_wealth/state/keuangan_state.dart';
import 'package:take_wealth/state/sinkron_state.dart';

import '../helpers/cloud_sementara.dart';
import '../helpers/keuangan_sementara.dart';

void main() {
  late KeuanganSementara penyimpanan;
  late KeuanganState keuangan;

  setUp(() async {
    penyimpanan = KeuanganSementara();
    keuangan = KeuanganState(penyimpanan, 'uji');
    await pumpEventQueue();
  });

  Future<SinkronState> mulai(
    LayananCloud? cloud, {
    Stream<void>? online,
  }) async {
    final state = SinkronState(
      penyimpanan,
      cloud,
      'uji',
      keuangan,
      online: online,
    );
    addTearDown(state.dispose);
    await pumpEventQueue();
    return state;
  }

  Future<void> catat(int jumlah) => keuangan.simpanTransaksi(
    jumlah: jumlah,
    kategori: Kategori.makan,
    tanggal: DateTime.now(),
  );

  test('transaksi offline menjadi draf, lalu terkirim saat online', () async {
    final cloud = CloudSementara()..offline = true;
    final online = StreamController<void>();
    addTearDown(online.close);
    final sinkron = await mulai(cloud, online: online.stream);

    await catat(5000);
    await keuangan.aturAnggaran(null, 100000);
    await pumpEventQueue();
    expect(sinkron.jumlahDraf, 2);
    expect(sinkron.galat, contains('internet'));
    expect(keuangan.transaksiBulan().single.tersinkron, isFalse);

    cloud.offline = false;
    online.add(null);
    await pumpEventQueue();
    expect(sinkron.jumlahDraf, 0);
    expect(sinkron.galat, isNull);
    expect(cloud.transaksi.values.single.jumlah, 5000);
    expect(cloud.anggaran.values.single.batas, 100000);
    expect(keuangan.transaksiBulan().single.tersinkron, isTrue);
  });

  test('data dari HP lain muncul dan hilang mengikuti cloud', () async {
    final cloud = CloudSementara();
    await mulai(cloud);
    final kini = DateTime.now();
    cloud.transaksi['x'] = Transaksi(
      id: 'x',
      jumlah: 7000,
      kategori: Kategori.gaji,
      tanggal: kini,
      diperbaruiPada: kini,
    );
    cloud.kabarkan();
    await pumpEventQueue();
    expect(keuangan.saldo, 7000);

    cloud.transaksi.clear();
    cloud.kabarkan();
    await pumpEventQueue();
    expect(keuangan.saldo, 0);
  });

  test('penghapusan ikut terkirim', () async {
    final cloud = CloudSementara();
    final sinkron = await mulai(cloud);
    await catat(5000);
    await pumpEventQueue();
    await keuangan.hapusTransaksi(cloud.transaksi.keys.single);
    await pumpEventQueue();
    expect(cloud.transaksi, isEmpty);
    expect(keuangan.kosong, isTrue);
    expect(sinkron.jumlahDraf, 0);
  });

  test('tanpa Firebase semua perubahan tetap menjadi draf', () async {
    final sinkron = await mulai(null);
    await catat(5000);
    await pumpEventQueue();
    expect(sinkron.tersedia, isFalse);
    expect(sinkron.jumlahDraf, 1);
    expect(sinkron.galat, isNull);
  });
}
