import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/pages/detail_transaksi_page.dart';
import 'package:take_wealth/widgets/transaksi_tile.dart';

import '../helpers/aplikasi.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('anggaran yang terlampaui memunculkan peringatan', (
    tester,
  ) async {
    aturLayar(tester, ukuran: const Size(360, 740));
    await bukaAplikasi(tester);
    await bukaTab(tester, 'Anggaran');
    await tekan(tester, find.text('Total sebulan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Isi batas lebih dari nol.'), findsOneWidget);
    await isi(tester, 'batas', '50000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Rp0 dari Rp50.000'), findsOneWidget);

    await bukaTab(tester, 'Beranda');
    expect(find.text('Sisa jatah hari ini'), findsOneWidget);
    await tekan(tester, find.text('Catat'));
    await isi(tester, 'jumlah', '60000');
    await pilihKategori(tester, 'Hiburan');
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('Anggaran total sebulan terlampaui.'), findsOneWidget);
    expect(
      find.text('Anggaran total sebulan terlampaui Rp10.000.'),
      findsOneWidget,
    );
    expect(find.text('Melewati jatah hari ini'), findsOneWidget);
  });

  testWidgets('semua halaman muat di layar kecil dengan huruf besar', (
    tester,
  ) async {
    aturLayar(tester, skala: 1.5);
    await bukaAplikasi(tester);
    final keuangan = keuanganAktif(tester);
    for (final k in Kategori.values) {
      await keuangan.simpanTransaksi(
        jumlah: 987654321,
        kategori: k,
        tanggal: DateTime.now(),
        catatan: 'Catatan yang cukup panjang untuk satu baris di layar kecil',
      );
    }
    await keuangan.aturAnggaran(null, 1000000000);
    await tester.pumpAndSettle();
    for (final tab in [
      'Beranda',
      'Transaksi',
      'Anggaran',
      'Kurs',
      'Pengaturan',
    ]) {
      await bukaTab(tester, tab);
      for (var i = 0; i < 6; i++) {
        await tester.dragFrom(const Offset(160, 400), const Offset(0, -300));
        await tester.pumpAndSettle();
      }
    }
    await bukaTab(tester, 'Transaksi');
    await tester.fling(find.byType(ListView), const Offset(0, 900), 3000);
    await tester.pumpAndSettle();
    await tekan(tester, find.byType(TransaksiTile).first);
    expect(find.byType(DetailTransaksiPage), findsOneWidget);
  });
}
