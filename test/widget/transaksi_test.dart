import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/pages/form_transaksi_page.dart';
import 'package:take_wealth/pages/utama_page.dart';

import '../helpers/aplikasi.dart';
import '../helpers/keuangan_sementara.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('catat, ubah, lalu hapus transaksi', (tester) async {
    aturLayar(tester, ukuran: const Size(360, 640));
    await bukaAplikasi(tester);
    expect(find.textContaining('Belum ada catatan'), findsOneWidget);

    await tekan(tester, find.text('Catat'));
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('Jumlah wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih kategori.'), findsOneWidget);

    await isi(tester, 'jumlah', '25000');
    expect(find.text('25.000'), findsOneWidget);
    await pilihKategori(tester, 'Makan dan minum');
    await isi(tester, 'catatan', 'Ayam geprek');
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('-Rp25.000'), findsWidgets);

    await bukaTab(tester, 'Transaksi');
    await tekan(tester, find.text('Makan dan minum').last);
    expect(find.text('Ayam geprek'), findsWidgets);
    await tekan(tester, find.text('Ubah transaksi'));
    await isi(tester, 'jumlah', '30000');
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('-Rp30.000'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus transaksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('-Rp30.000'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus transaksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi'), findsOneWidget);
  });

  testWidgets('empty state membuka formulir pencatatan', (tester) async {
    await bukaAplikasi(tester);
    await tekan(tester, find.text('Catat transaksi pertama'));
    expect(find.byType(FormTransaksiPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Transaksi');
    await tekan(tester, find.text('Catat transaksi pertama'));
    expect(find.byType(FormTransaksiPage), findsOneWidget);
  });

  testWidgets('kategori dikosongkan saat jenis transaksi berganti', (
    tester,
  ) async {
    await bukaAplikasi(tester);
    await tekan(tester, find.text('Catat'));
    await pilihKategori(tester, 'Hiburan');
    await tekan(tester, find.widgetWithText(ChoiceChip, 'Pemasukan'));
    expect(find.text('Hiburan'), findsNothing);
    await isi(tester, 'jumlah', '1000');
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('Pilih kategori.'), findsOneWidget);
    await pilihKategori(tester, 'Beasiswa');
    await tekan(tester, find.text('Simpan transaksi'));
    expect(keuanganAktif(tester).saldo, 1000);
  });

  testWidgets('daftar disaring menurut jenis dan bulan', (tester) async {
    await bukaAplikasi(tester);
    final keuangan = keuanganAktif(tester);
    final kini = DateTime.now();
    await keuangan.simpanTransaksi(
      jumlah: 1000,
      kategori: Kategori.beasiswa,
      tanggal: kini,
    );
    await keuangan.simpanTransaksi(
      jumlah: 2000,
      kategori: Kategori.kos,
      tanggal: kini,
    );
    await bukaTab(tester, 'Transaksi');
    expect(find.text('Beasiswa'), findsOneWidget);
    expect(find.text('Kos dan listrik'), findsOneWidget);

    await tekan(tester, find.widgetWithText(ChoiceChip, 'Pemasukan'));
    expect(find.text('Beasiswa'), findsOneWidget);
    expect(find.text('Kos dan listrik'), findsNothing);

    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi'), findsOneWidget);
  });

  testWidgets('transaksi bisa dicari berdasarkan kategori atau catatan', (
    tester,
  ) async {
    await bukaAplikasi(tester);
    final keuangan = keuanganAktif(tester);
    final kini = DateTime.now();
    await keuangan.simpanTransaksi(
      jumlah: 1000,
      kategori: Kategori.makan,
      tanggal: kini,
      catatan: 'Ayam geprek',
    );
    await keuangan.simpanTransaksi(
      jumlah: 2000,
      kategori: Kategori.kos,
      tanggal: kini,
      catatan: 'Bayar kos',
    );
    await bukaTab(tester, 'Transaksi');

    await isi(tester, 'pencarian_transaksi', 'ayam');
    await tester.pump();
    expect(find.text('Makan dan minum'), findsOneWidget);
    expect(find.text('Kos dan listrik'), findsNothing);

    await isi(tester, 'pencarian_transaksi', 'kos');
    await tester.pump();
    expect(find.text('Makan dan minum'), findsNothing);
    expect(find.text('Kos dan listrik'), findsOneWidget);

    await isi(tester, 'pencarian_transaksi', 'tidak ada');
    await tester.pump();
    expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
  });

  testWidgets('saldo bisa disembunyikan', (tester) async {
    await bukaAplikasi(tester);
    await keuanganAktif(tester).simpanTransaksi(
      jumlah: 1234567,
      kategori: Kategori.kiriman,
      tanggal: DateTime.now(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp1.234.567'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Sembunyikan saldo'));
    await tester.pumpAndSettle();
    expect(find.text('Rp1.234.567'), findsOneWidget);
  });

  testWidgets('isian tidak hilang saat penyimpanan gagal', (tester) async {
    final penyimpanan = KeuanganSementara();
    await bukaAplikasi(tester, penyimpanan: penyimpanan);
    await tekan(tester, find.text('Catat'));
    await isi(tester, 'jumlah', '5000');
    await pilihKategori(tester, 'Hiburan');
    penyimpanan.gagal = true;
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('Perubahan gagal disimpan. Coba lagi.'), findsOneWidget);
    expect(find.byType(FormTransaksiPage), findsOneWidget);
    expect(find.text('5.000'), findsOneWidget);
  });

  testWidgets('data yang gagal dimuat bisa dicoba lagi', (tester) async {
    final penyimpanan = KeuanganSementara()..gagal = true;
    await bukaAplikasi(tester, penyimpanan: penyimpanan);
    expect(find.text('Data gagal dimuat'), findsOneWidget);
    penyimpanan.gagal = false;
    await tekan(tester, find.text('Coba lagi'));
    expect(find.byType(UtamaPage), findsOneWidget);
  });
}
