import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/models/akun.dart';
import 'package:take_wealth/pages/masuk_page.dart';
import 'package:take_wealth/pages/utama_page.dart';

import '../helpers/aplikasi.dart';

Future<void> _daftar(WidgetTester tester, String email) async {
  await tekan(tester, find.text('Belum punya akun? Daftar'));
  await isi(tester, 'email', email);
  await isi(tester, 'kata_sandi', 'rahasia123');
  await isi(tester, 'ulangi_kata_sandi', 'rahasia123');
  await tekan(tester, find.widgetWithText(FilledButton, 'Daftar'));
}

Future<void> _keluar(WidgetTester tester) async {
  await bukaTab(tester, 'Pengaturan');
  await tekan(tester, find.text('Keluar'));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('daftar, keluar, lalu masuk lagi', (tester) async {
    await bukaAplikasi(tester, akun: null);
    expect(find.byType(MasukPage), findsOneWidget);
    expect(find.textContaining('Mode coba'), findsOneWidget);

    await _daftar(tester, 'Farhan@kampus.ac.id');
    expect(find.byType(UtamaPage), findsOneWidget);
    await bukaTab(tester, 'Pengaturan');
    expect(find.text('farhan@kampus.ac.id • Email'), findsOneWidget);
    await _keluar(tester);
    expect(find.byType(MasukPage), findsOneWidget);

    await isi(tester, 'email', 'farhan@kampus.ac.id');
    await isi(tester, 'kata_sandi', 'salah');
    await tekan(tester, find.widgetWithText(FilledButton, 'Masuk'));
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);

    await isi(tester, 'kata_sandi', 'rahasia123');
    await tekan(tester, find.widgetWithText(FilledButton, 'Masuk'));
    expect(find.byType(UtamaPage), findsOneWidget);
  });

  testWidgets('formulir menolak isian yang salah', (tester) async {
    await bukaAplikasi(tester, akun: null);
    await tekan(tester, find.widgetWithText(FilledButton, 'Masuk'));
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    await isi(tester, 'email', 'bukan-email');
    await tekan(tester, find.text('Belum punya akun? Daftar'));
    expect(find.text('bukan-email'), findsOneWidget);
    await isi(tester, 'kata_sandi', 'pendek');
    await isi(tester, 'ulangi_kata_sandi', 'beda');
    await tekan(tester, find.widgetWithText(FilledButton, 'Daftar'));
    expect(find.text('Format email belum benar.'), findsOneWidget);
    expect(find.text('Minimal 8 karakter.'), findsOneWidget);
    expect(find.text('Kata sandi tidak sama.'), findsOneWidget);
  });

  testWidgets('login sosial menjelaskan saat mode coba', (tester) async {
    await bukaAplikasi(tester, akun: null);
    await tekan(tester, find.text('Masuk dengan Google'));
    expect(
      find.text('Login Google hanya tersedia setelah Firebase disambungkan.'),
      findsOneWidget,
    );

    await tekan(tester, find.text('Masuk dengan GitHub'));
    expect(
      find.text('Login GitHub hanya tersedia setelah Firebase disambungkan.'),
      findsOneWidget,
    );
  });

  testWidgets('transaksi tidak terbawa ke akun lain', (tester) async {
    await bukaAplikasi(tester, akun: null);
    await _daftar(tester, 'a@kampus.ac.id');
    await keuanganAktif(tester).simpanTransaksi(
      jumlah: 5000,
      kategori: Kategori.gaji,
      tanggal: DateTime.now(),
    );
    await tester.pumpAndSettle();
    await _keluar(tester);
    await _daftar(tester, 'b@kampus.ac.id');
    expect(keuanganAktif(tester).kosong, isTrue);

    // Data akun pertama masih ada saat ia masuk lagi.
    await _keluar(tester);
    await isi(tester, 'email', 'a@kampus.ac.id');
    await isi(tester, 'kata_sandi', 'rahasia123');
    await tekan(tester, find.widgetWithText(FilledButton, 'Masuk'));
    expect(keuanganAktif(tester).saldo, 5000);
  });

  testWidgets('mode gelap berlaku untuk seluruh aplikasi', (tester) async {
    aturLayar(tester);
    await bukaAplikasi(tester);
    await bukaTab(tester, 'Pengaturan');
    await tekan(tester, find.text('Mode gelap'));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('provider akun ditampilkan di Pengaturan', (tester) async {
    await bukaAplikasi(
      tester,
      akun: const Akun(
        uid: 'google',
        email: 'user@gmail.com',
        provider: ProviderAkun.google,
      ),
    );
    await bukaTab(tester, 'Pengaturan');
    expect(find.text('user@gmail.com • Google'), findsOneWidget);
  });
}
