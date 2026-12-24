import 'package:flutter_test/flutter_test.dart';
import 'package:take_wealth/models/anggaran.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/state/keuangan_state.dart';

import '../helpers/keuangan_sementara.dart';

void main() {
  // Tersisa 10 hari di bulan Desember, termasuk hari ini.
  var kini = DateTime(2026, 12, 22, 9);
  late KeuanganState state;

  setUp(() async {
    kini = DateTime(2026, 12, 22, 9);
    state = KeuanganState(KeuanganSementara(), 'uji', jam: () => kini);
    await pumpEventQueue();
  });

  Future<List<PemakaianAnggaran>> belanja(
    int jumlah, {
    Kategori kategori = Kategori.makan,
    DateTime? tanggal,
  }) => state.simpanTransaksi(
    jumlah: jumlah,
    kategori: kategori,
    tanggal: tanggal ?? kini,
  );

  test('peringatan hanya muncul saat batas baru terlewati', () async {
    await state.aturAnggaran(null, 100000);
    await state.aturAnggaran(Kategori.makan, 50000);

    expect(await belanja(50000), isEmpty);
    expect(state.pemakaianUntuk(Kategori.makan)!.hampirHabis, isTrue);
    expect((await belanja(1000)).single.anggaran.kategori, Kategori.makan);
    expect(await belanja(1000), isEmpty);
    expect(state.pemakaianUntuk(Kategori.makan)!.sisa, -2000);

    final total = await belanja(60000, kategori: Kategori.hiburan);
    expect(total.single.anggaran.kategori, isNull);
  });

  test('pemasukan dan bulan lain tidak memakai anggaran', () async {
    await state.aturAnggaran(null, 100000);
    await belanja(500000, kategori: Kategori.kiriman);
    await belanja(500000, tanggal: DateTime(2026, 11, 30));
    expect(state.pemakaianUntuk(null)!.terpakai, 0);
  });

  test('jatah harian membagi sisa anggaran ke sisa hari', () async {
    expect(state.jatahHarian, isNull);
    await state.aturAnggaran(null, 1000000);
    await belanja(500000, tanggal: DateTime(2026, 12, 5));
    await belanja(20000);

    final jatah = state.jatahHarian!;
    expect(jatah.sisaHari, 10);
    // Belanja hari ini mengurangi sisa, bukan mengubah jatah hari ini.
    expect(jatah.jatah, 50000);
    expect(jatah.terpakai, 20000);
    expect(jatah.sisa, 30000);
  });

  test('jatah harian nol saat anggaran sudah habis', () async {
    await state.aturAnggaran(null, 100000);
    await belanja(150000, tanggal: DateTime(2026, 12, 5));
    expect(state.jatahHarian!.jatah, 0);
    kini = DateTime(2026, 12, 31);
    expect(state.jatahHarian!.sisaHari, 1);
  });

  test('anggaran bulan lalu bisa disalin sekali', () async {
    state.geserBulan(-1);
    await state.aturAnggaran(null, 900000);
    await state.aturAnggaran(Kategori.kos, 400000);
    state.geserBulan(1);
    expect(state.bisaSalinAnggaran, isTrue);

    await state.salinAnggaran();
    expect(state.pemakaian.map((p) => p.anggaran.batas), [900000, 400000]);
    expect(state.bisaSalinAnggaran, isFalse);
  });

  test('batas nol menghapus anggaran', () async {
    await state.aturAnggaran(null, 100000);
    await state.aturAnggaran(null, 0);
    expect(state.pemakaian, isEmpty);
  });
}
