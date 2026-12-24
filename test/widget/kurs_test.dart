import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/aplikasi.dart';
import '../helpers/cache_kurs_sementara.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('kurs dihitung ke rupiah dan pilihannya diingat', (tester) async {
    await bukaAplikasi(tester);
    await bukaTab(tester, 'Kurs');
    await isi(tester, 'jumlah_kurs', '2,5');
    await tester.pumpAndSettle();
    expect(find.text('Rp40.000'), findsOneWidget);
    await tekan(tester, find.text('SGD'));
    expect(find.text('Rp32.000'), findsOneWidget);
    final preferensi = await SharedPreferences.getInstance();
    expect(preferensi.getString('mata_uang_terakhir'), 'SGD');
  });

  testWidgets('kurs yang gagal bisa dicoba lagi', (tester) async {
    var online = false;
    final client = MockClient(
      (_) async => online
          ? http.Response(jawabanKurs, 200)
          : throw http.ClientException('uji'),
    );
    await bukaAplikasi(tester, client: client);
    await bukaTab(tester, 'Kurs');
    expect(find.text('Kurs gagal dimuat'), findsOneWidget);
    online = true;
    await tekan(tester, find.text('Coba lagi'));
    expect(find.text('Rp16.000'), findsWidgets);
    online = false;
    await tester.tap(find.byTooltip('Muat ulang kurs'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sedang offline'), findsOneWidget);
  });

  testWidgets('server yang diam berhenti ditunggu setelah batas waktu', (
    tester,
  ) async {
    final client = MockClient(
      (_) => Future.delayed(
        const Duration(minutes: 1),
        () => http.Response(jawabanKurs, 200),
      ),
    );
    await bukaAplikasi(tester, client: client);
    await tester.pump(const Duration(seconds: 11));
    await bukaTab(tester, 'Kurs');
    expect(find.textContaining('terlalu lama'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('transaksi asing dicatat dalam rupiah', (tester) async {
    await bukaAplikasi(tester);
    await tekan(tester, find.text('Catat'));
    await tekan(tester, find.text('Rupiah'));
    await tester.tap(find.text('USD, Dolar Amerika').last);
    await tester.pumpAndSettle();
    await isi(tester, 'jumlah', '1.000');
    await tekan(tester, find.text('Simpan transaksi'));
    expect(find.text('Tulis angka seperti 12 atau 12,50.'), findsOneWidget);

    await isi(tester, 'jumlah', '4,99');
    await tester.pumpAndSettle();
    expect(find.textContaining('Tercatat sebagai Rp79.840'), findsOneWidget);
    await pilihKategori(tester, 'Kebutuhan kuliah');
    await tekan(tester, find.text('Simpan transaksi'));

    final t = keuanganAktif(tester).transaksiBulan().single;
    expect(t.jumlah, 79840);
    expect(t.jumlahAsing, 4.99);
    expect(t.kurs, 16000);
  });
}
