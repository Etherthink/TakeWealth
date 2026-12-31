import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/main.dart';
import 'package:take_wealth/models/akun.dart';
import 'package:take_wealth/pages/utama_page.dart';
import 'package:take_wealth/services/akun_sementara.dart';
import 'package:take_wealth/services/kurs_api.dart';
import 'package:take_wealth/services/kurs_repository.dart';
import 'package:take_wealth/services/layanan_cloud.dart';
import 'package:take_wealth/services/layanan_notifikasi.dart';
import 'package:take_wealth/services/masukan_api.dart';
import 'package:take_wealth/state/keuangan_state.dart';
import 'package:take_wealth/storage/penyimpanan_keuangan.dart';

import 'cache_kurs_sementara.dart';
import 'keuangan_sementara.dart';

const akunUji = Akun(uid: 'uji', email: 'uji@kampus.ac.id');

/// Membuka aplikasi. [akun] null berarti dimulai dari halaman Masuk.
Future<void> bukaAplikasi(
  WidgetTester tester, {
  Akun? akun = akunUji,
  PenyimpananKeuangan? penyimpanan,
  http.Client? client,
  LayananCloud? cloud,
  LayananNotifikasi? notifikasi,
}) async {
  final server =
      client ?? MockClient((_) async => http.Response(jawabanKurs, 200));
  await tester.pumpWidget(
    TakeWealthApp(
      layananAkun: AkunSementara(awal: akun),
      preferensi: await SharedPreferences.getInstance(),
      penyimpanan: penyimpanan ?? KeuanganSementara(),
      kurs: KursRepository(KursApi(server), CacheKursSementara()),
      cloud: cloud,
      notifikasi: notifikasi,
      masukan: MasukanApi(server),
    ),
  );
  await tester.pumpAndSettle();
}

KeuanganState keuanganAktif(WidgetTester tester) =>
    tester.element(find.byType(UtamaPage)).read<KeuanganState>();

Future<void> isi(WidgetTester tester, String kunci, String nilai) =>
    tester.enterText(find.byKey(Key(kunci)), nilai);

/// Menggulir sampai [tujuan] terlihat, lalu mengetuknya.
Future<void> tekan(WidgetTester tester, Finder tujuan) async {
  // Isi daftar yang jauh di bawah belum dibuat sampai digulir ke sana.
  if (tujuan.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      tujuan,
      find.byType(ListView),
      const Offset(0, -150),
    );
  }
  await tester.ensureVisible(tujuan);
  await tester.pumpAndSettle();
  await tester.tap(tujuan);
  await tester.pumpAndSettle();
}

/// Pindah ke tab bernama [nama] di navigasi bawah.
Future<void> bukaTab(WidgetTester tester, String nama) => tekan(
  tester,
  find.descendant(of: find.byType(NavigationBar), matching: find.text(nama)),
);

Future<void> pilihKategori(WidgetTester tester, String nama) async {
  await tekan(tester, find.text('Kategori'));
  await tester.tap(find.text(nama).last);
  await tester.pumpAndSettle();
}

/// Memakai layar kecil, dengan huruf sebesar [skala] kali ukuran biasa.
void aturLayar(
  WidgetTester tester, {
  Size ukuran = const Size(320, 568),
  double skala = 1,
}) {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}
