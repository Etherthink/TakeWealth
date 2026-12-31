import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/akun_state.dart';
import '../state/pengingat_state.dart';
import '../state/sinkron_state.dart';
import '../state/tampilan_state.dart';
import '../widgets/panel.dart';
import 'masukan_page.dart';
import 'sinkronisasi_page.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tampilan = context.watch<TampilanState>();
    final teks = Theme.of(context).textTheme;
    final merah = Theme.of(context).colorScheme.error;
    final (tersedia, draf) = context.select<SinkronState, (bool, int)>(
      (state) => (state.tersedia, state.jumlahDraf),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text('Akun', style: teks.titleLarge),
          const SizedBox(height: 14),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Masuk sebagai'),
                  subtitle: Builder(
                    builder: (context) {
                      final akun = context.watch<AkunState>().akun;
                      final email = akun?.email;
                      return Text(
                        email == null || email.isEmpty
                            ? 'Masuk dengan ${akun?.provider.label ?? 'Email'}'
                            : '$email • ${akun?.provider.label}',
                      );
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: const Text('Sinkronisasi'),
                  subtitle: Text(
                    !tersedia
                        ? 'Firebase belum disambungkan'
                        : draf == 0
                        ? 'Semua data sudah di cloud'
                        : '$draf draf menunggu',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const SinkronisasiPage(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Keluar'),
                  iconColor: merah,
                  textColor: merah,
                  onTap: context.read<AkunState>().keluar,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text('Tampilan', style: teks.titleLarge),
          const SizedBox(height: 14),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Mode gelap'),
                  value: tampilan.modeGelap,
                  onChanged: context.read<TampilanState>().aturModeGelap,
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Sembunyikan saldo'),
                  value: tampilan.sembunyikanSaldo,
                  onChanged: context.read<TampilanState>().aturSembunyikanSaldo,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text('Notifikasi', style: teks.titleLarge),
          const SizedBox(height: 14),
          const Panel(padding: EdgeInsets.zero, child: _SakelarPengingat()),
          const SizedBox(height: 32),
          Text('Bantuan', style: teks.titleLarge),
          const SizedBox(height: 14),
          Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.feedback_outlined),
              title: const Text('Kirim masukan'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const MasukanPage()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SakelarPengingat extends StatelessWidget {
  const _SakelarPengingat();

  @override
  Widget build(BuildContext context) {
    final pengingat = context.watch<PengingatState>();
    return SwitchListTile(
      secondary: const Icon(Icons.notifications_outlined),
      title: const Text('Pengingat mencatat'),
      subtitle: Text(
        !pengingat.tersedia
            ? 'Firebase belum disambungkan'
            : pengingat.proses
            ? 'Sedang menyimpan...'
            : 'Notifikasi untuk mencatat pengeluaran hari ini',
      ),
      value: pengingat.aktif,
      onChanged: !pengingat.tersedia || pengingat.proses
          ? null
          : (nilai) async {
              final pesan = ScaffoldMessenger.of(context);
              final galat = await context.read<PengingatState>().atur(nilai);
              if (galat != null) {
                pesan.showSnackBar(SnackBar(content: Text(galat)));
              }
            },
    );
  }
}
