import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/pages/form_transaksi_page.dart';

import '../helpers/aplikasi.dart';
import '../helpers/notifikasi_sementara.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  SwitchListTile sakelar(WidgetTester tester) => tester.widget<SwitchListTile>(
    find.widgetWithText(SwitchListTile, 'Pengingat mencatat'),
  );

  testWidgets('sakelar pengingat dinyalakan dari Pengaturan', (tester) async {
    final notifikasi = NotifikasiSementara();
    await bukaAplikasi(tester, notifikasi: notifikasi);
    await bukaTab(tester, 'Pengaturan');
    await tekan(tester, find.text('Pengingat mencatat'));
    expect(sakelar(tester).value, isTrue);
    expect(notifikasi.terdaftar, {'uji'});
  });

  testWidgets('tanpa Firebase sakelar pengingat tidak aktif', (tester) async {
    await bukaAplikasi(tester);
    await bukaTab(tester, 'Pengaturan');
    await tester.dragUntilVisible(
      find.text('Pengingat mencatat'),
      find.byType(ListView),
      const Offset(0, -150),
    );
    expect(sakelar(tester).onChanged, isNull);
  });

  testWidgets('notifikasi tampil saat aplikasi terbuka', (tester) async {
    final notifikasi = NotifikasiSementara();
    await bukaAplikasi(tester, notifikasi: notifikasi);
    notifikasi.pesan.add((judul: 'Sudah mencatat?', isi: 'Catat hari ini.'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sudah mencatat?'), findsOneWidget);

    await tester.tap(find.widgetWithText(SnackBarAction, 'Catat'));
    await tester.pumpAndSettle();
    expect(find.byType(FormTransaksiPage), findsOneWidget);
  });

  testWidgets('notifikasi yang diketuk membuka formulir', (tester) async {
    final notifikasi = NotifikasiSementara();
    await bukaAplikasi(tester, notifikasi: notifikasi);
    notifikasi.ketukan.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(FormTransaksiPage), findsOneWidget);
  });
}
