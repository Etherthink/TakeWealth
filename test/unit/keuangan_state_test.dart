import 'package:flutter_test/flutter_test.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/state/keuangan_state.dart';

import '../helpers/keuangan_sementara.dart';

void main() {
  final kini = DateTime(2026, 12, 22, 9);
  late KeuanganSementara penyimpanan;
  late KeuanganState state;

  setUp(() async {
    penyimpanan = KeuanganSementara();
    state = KeuanganState(penyimpanan, 'uji', jam: () => kini);
    await pumpEventQueue();
  });

  Future<void> catat(int jumlah, Kategori kategori, DateTime tanggal) => state
      .simpanTransaksi(jumlah: jumlah, kategori: kategori, tanggal: tanggal);

  test('saldo dan ringkasan mengikuti bulan yang dipilih', () async {
    await catat(1000000, Kategori.kiriman, DateTime(2026, 11, 30));
    await catat(200000, Kategori.makan, DateTime(2026, 12, 1));
    await catat(50000, Kategori.transport, DateTime(2026, 12, 2));
    await catat(100000, Kategori.makan, DateTime(2026, 12, 3));

    expect(state.saldo, 650000);
    expect(state.totalBulan(JenisTransaksi.pemasukan), 0);
    expect(state.totalBulan(JenisTransaksi.pengeluaran), 350000);
    expect(state.pengeluaranPerKategori, [
      (Kategori.makan, 300000),
      (Kategori.transport, 50000),
    ]);

    state.geserBulan(-1);
    expect(state.totalBulan(JenisTransaksi.pemasukan), 1000000);
    expect(state.transaksiBulan(JenisTransaksi.pengeluaran), isEmpty);
  });

  test('perubahan bulanan dihitung dari bulan sebelumnya', () async {
    await catat(1000000, Kategori.kiriman, DateTime(2026, 11, 30));
    await catat(200000, Kategori.makan, DateTime(2026, 11, 30));
    await catat(1500000, Kategori.kiriman, DateTime(2026, 12, 1));
    await catat(100000, Kategori.makan, DateTime(2026, 12, 2));

    expect(state.totalBulanSebelumnya(JenisTransaksi.pemasukan), 1000000);
    expect(state.perubahanPersen(JenisTransaksi.pemasukan), 50);
    expect(state.perubahanPersen(JenisTransaksi.pengeluaran), -50);
  });

  test('bulan yang belum tiba tidak bisa dibuka', () {
    state.geserBulan(1);
    expect(state.bulan, DateTime(2026, 12));
    state
      ..geserBulan(-12)
      ..geserBulan(1);
    expect(state.bulan, DateTime(2026));
  });

  test('mengubah transaksi tidak menggandakannya', () async {
    await catat(10000, Kategori.makan, kini);
    final id = state.transaksiBulan().single.id;
    await state.simpanTransaksi(
      id: id,
      jumlah: 15000,
      kategori: Kategori.hiburan,
      tanggal: kini,
    );
    expect(state.transaksiBulan().single.jumlah, 15000);

    await state.hapusTransaksi(id);
    expect(state.kosong, isTrue);
    expect(state.saldo, 0);
  });

  test('transaksi yang gagal disimpan tidak muncul', () async {
    penyimpanan.gagal = true;
    await expectLater(
      catat(10000, Kategori.makan, kini),
      throwsA(isA<Exception>()),
    );
    expect(state.kosong, isTrue);

    // Kegagalan tidak menghentikan perubahan berikutnya.
    penyimpanan.gagal = false;
    await catat(10000, Kategori.makan, kini);
    expect(state.saldo, -10000);
  });
}
