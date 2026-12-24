import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/models/transaksi.dart';

import '../helpers/aplikasi.dart';
import '../helpers/cloud_sementara.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('draf dikirim dari halaman Sinkronisasi', (tester) async {
    final cloud = CloudSementara()..offline = true;
    await bukaAplikasi(tester, cloud: cloud);
    await keuanganAktif(tester).simpanTransaksi(
      jumlah: 5000,
      kategori: Kategori.pulsa,
      tanggal: DateTime.now(),
    );
    await tester.pumpAndSettle();
    await bukaTab(tester, 'Pengaturan');
    expect(find.text('1 draf menunggu'), findsOneWidget);
    await tekan(tester, find.text('Sinkronisasi'));
    expect(find.text('Belum terhubung ke internet.'), findsOneWidget);
    expect(find.text('Menunggu data dari cloud...'), findsOneWidget);

    cloud.offline = false;
    await tekan(tester, find.text('Sinkronkan sekarang'));
    expect(find.text('Tidak ada draf'), findsOneWidget);
    expect(find.text('1 transaksi'), findsOneWidget);
    expect(find.text('Pulsa dan internet'), findsOneWidget);
  });
}
