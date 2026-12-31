import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_gate.dart';
import 'firebase_options.dart';
import 'services/akun_firebase.dart';
import 'services/akun_sementara.dart';
import 'services/cloud_firestore_layanan.dart';
import 'services/kurs_api.dart';
import 'services/kurs_repository.dart';
import 'services/layanan_akun.dart';
import 'services/layanan_cloud.dart';
import 'services/layanan_notifikasi.dart';
import 'services/masukan_api.dart';
import 'services/notifikasi_fcm.dart';
import 'state/akun_state.dart';
import 'state/keuangan_state.dart';
import 'state/pengingat_state.dart';
import 'state/sinkron_state.dart';
import 'state/tampilan_state.dart';
import 'storage/basis_data.dart';
import 'storage/cache_kurs.dart';
import 'storage/keuangan_sqlite.dart';
import 'storage/penyimpanan_keuangan.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Di Windows/Linux, SQLite memakai sqflite_common_ffi.
  siapkanDatabaseLokal();
  final (adaFirebase, preferensi) = await (
    _siapkanFirebase(),
    SharedPreferences.getInstance(),
  ).wait;
  final client = http.Client();
  runApp(
    TakeWealthApp(
      layananAkun: adaFirebase ? AkunFirebase() : AkunSementara(),
      preferensi: preferensi,
      penyimpanan: KeuanganSqlite(),
      kurs: KursRepository(KursApi(client), CacheKursSqlite()),
      cloud: adaFirebase ? CloudFirestoreLayanan() : null,
      online: _saatOnline(),
      notifikasi: adaFirebase ? NotifikasiFcm() : null,
      masukan: MasukanApi(client),
    ),
  );
}

/// False selama `flutterfire configure` belum dijalankan. Aplikasi lalu
/// berjalan dalam mode coba, dengan akun yang hanya ada di memori.
Future<bool> _siapkanFirebase() async {
  final FirebaseOptions opsi;
  try {
    opsi = DefaultFirebaseOptions.currentPlatform;
    await Firebase.initializeApp(options: opsi);
    return true;
  } on UnsupportedError {
    return false;
  } catch (e) {
    // Konfigurasi yang rusak atau plugin gagal dimuat: aplikasi tetap dibuka
    // dalam mode coba daripada layar putih.
    debugPrint('Firebase gagal disiapkan: $e');
    return false;
  }
}

/// Mengirim kejadian setiap kali HP kembali terhubung ke jaringan.
Stream<void> _saatOnline() => Connectivity().onConnectivityChanged.where(
  (jaringan) => !jaringan.contains(ConnectivityResult.none),
);

class TakeWealthApp extends StatelessWidget {
  const TakeWealthApp({
    super.key,
    required this.layananAkun,
    required this.preferensi,
    required this.penyimpanan,
    required this.kurs,
    required this.masukan,
    this.cloud,
    this.online,
    this.notifikasi,
  });

  final LayananAkun layananAkun;
  final SharedPreferences preferensi;
  final PenyimpananKeuangan penyimpanan;
  final KursRepository kurs;
  final MasukanApi masukan;

  /// Null jika Firebase belum disambungkan.
  final LayananCloud? cloud;
  final Stream<void>? online;
  final LayananNotifikasi? notifikasi;

  @override
  Widget build(BuildContext context) {
    // Provider dipasang di atas MaterialApp agar semua halaman bisa membacanya.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AkunState(layananAkun)),
        ChangeNotifierProvider(create: (_) => TampilanState(preferensi)),
        Provider.value(value: kurs),
        Provider.value(value: masukan),
        Provider.value(value: cloud),
        Provider.value(value: notifikasi),
      ],
      child: Selector<AkunState, String?>(
        selector: (_, state) => state.akun?.uid,
        // Key membuat state dan halaman yang terbuka dimulai dari awal saat akun
        // berganti, sehingga data dua akun tidak tercampur.
        builder: (_, uid, _) => MultiProvider(
          key: ValueKey(uid),
          providers: [
            ChangeNotifierProvider(
              create: (_) => KeuanganState(penyimpanan, uid),
            ),
            // Dibuat langsung, supaya draf terkirim tanpa membuka halamannya.
            ChangeNotifierProvider(
              lazy: false,
              create: (context) => SinkronState(
                penyimpanan,
                cloud,
                uid,
                context.read<KeuanganState>(),
                online: online,
              ),
            ),
            // Dibuat langsung, supaya token terbaru tersimpan setiap aplikasi
            // dibuka.
            ChangeNotifierProvider(
              lazy: false,
              create: (_) => PengingatState(preferensi, notifikasi, uid),
            ),
          ],
          child: Selector<TampilanState, bool>(
            selector: (_, state) => state.modeGelap,
            builder: (_, modeGelap, _) => MaterialApp(
              title: 'Take Wealth',
              debugShowCheckedModeBanner: false,
              theme: buatTema(Brightness.light),
              darkTheme: buatTema(Brightness.dark),
              themeMode: modeGelap ? ThemeMode.dark : ThemeMode.light,
              home: const AuthGate(),
            ),
          ),
        ),
      ),
    );
  }
}
