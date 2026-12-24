import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'pages/masuk_page.dart';
import 'pages/utama_page.dart';
import 'state/akun_state.dart';
import 'state/keuangan_state.dart';
import 'widgets/keadaan_kosong.dart';

/// Memilih halaman pertama menurut status masuk pengguna.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final akun = context.watch<AkunState>();
    if (akun.siap && akun.akun == null) return const MasukPage();

    final (siap, gagal) = context.select<KeuanganState, (bool, bool)>(
      (state) => (state.siap, state.gagalMuat),
    );
    if (gagal) {
      return Scaffold(
        body: KeadaanKosong(
          ikon: Icons.error_outline,
          judul: 'Data gagal dimuat',
          pesan: 'Catatan keuangan di HP tidak bisa dibaca saat ini.',
          aksi: FilledButton(
            onPressed: context.read<KeuanganState>().muat,
            child: const Text('Coba lagi'),
          ),
        ),
      );
    }
    if (!akun.siap || !siap) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const UtamaPage();
  }
}
