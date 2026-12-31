import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:take_wealth/models/akun.dart';
import 'package:take_wealth/storage/basis_data.dart';
import 'package:take_wealth/storage/keuangan_sqlite.dart';

import '../test/helpers/aplikasi.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('catat transaksi, lalu periksa saldo', (tester) async {
    siapkanDatabaseLokal();
    // Akun baru setiap kali dijalankan, supaya saldo selalu mulai dari nol.
    final uid = 'uji_${DateTime.now().microsecondsSinceEpoch}';
    await bukaAplikasi(
      tester,
      akun: Akun(uid: uid, email: 'uji@kampus.ac.id'),
      penyimpanan: KeuanganSqlite(),
    );

    await tekan(tester, find.text('Catat'));
    await isi(tester, 'jumlah', '25000');
    await pilihKategori(tester, 'Makan dan minum');
    await tekan(tester, find.text('Simpan transaksi'));

    expect(find.text('-Rp25.000'), findsWidgets);
    final tersimpan = await KeuanganSqlite().muatTransaksi(uid);
    expect(tersimpan.single.jumlah, 25000);
  });
}
