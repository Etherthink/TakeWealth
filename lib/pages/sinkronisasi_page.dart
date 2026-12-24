import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/transaksi.dart';
import '../services/layanan_cloud.dart';
import '../state/akun_state.dart';
import '../state/sinkron_state.dart';
import '../widgets/panel.dart';
import '../widgets/transaksi_tile.dart';

/// Status draf di HP dan isi Firestore secara realtime.
class SinkronisasiPage extends StatelessWidget {
  const SinkronisasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sinkron = context.watch<SinkronState>();
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    final keterangan = switch (sinkron) {
      _ when !sinkron.tersedia =>
        'Firebase belum disambungkan, jadi data hanya ada di HP ini.',
      _ when sinkron.berjalan => 'Sedang menyamakan data...',
      SinkronState(:final galat?) => galat,
      SinkronState(:final terakhir?) =>
        'Terakhir disamakan pukul ${teksJam(terakhir)}.',
      _ => 'Belum pernah disamakan.',
    };

    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Sinkronisasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sinkron.jumlahDraf == 0
                      ? 'Tidak ada draf'
                      : '${sinkron.jumlahDraf} draf menunggu',
                  style: tema.textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  keterangan,
                  style: TextStyle(
                    color: sinkron.galat != null && !sinkron.berjalan
                        ? warna.error
                        : warna.onSurfaceVariant,
                  ),
                ),
                if (sinkron.tersedia) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: sinkron.berjalan
                        ? null
                        : context.read<SinkronState>().sinkronkan,
                    icon: const Icon(Icons.sync),
                    label: const Text('Sinkronkan sekarang'),
                  ),
                ],
              ],
            ),
          ),
          if (sinkron.tersedia) ...[
            const SizedBox(height: 32),
            Text('Tersimpan di cloud', style: tema.textTheme.titleLarge),
            const SizedBox(height: 14),
            const _IsiCloud(),
          ],
        ],
      ),
    );
  }
}

/// Lima transaksi terbaru langsung dari Firestore. Isinya berubah sendiri saat
/// data ditambah dari HP lain.
class _IsiCloud extends StatefulWidget {
  const _IsiCloud();

  @override
  State<_IsiCloud> createState() => _IsiCloudState();
}

class _IsiCloudState extends State<_IsiCloud> {
  // Disimpan di state, supaya langganan tidak dibuat ulang setiap build.
  late final Stream<List<Transaksi>> _isi = context
      .read<LayananCloud?>()!
      .pantauTransaksi(context.read<AkunState>().akun!.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Transaksi>>(
      stream: _isi,
      builder: (_, hasil) {
        if (hasil.hasError) return Text('${hasil.error}');
        if (!hasil.hasData) return const Text('Menunggu data dari cloud...');
        final semua = [...hasil.data!]..sort((a, b) => b.id.compareTo(a.id));
        if (semua.isEmpty) return const Text('Belum ada transaksi di cloud.');
        return Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(title: Text('${semua.length} transaksi')),
              for (final t in semua.take(5)) ...[
                const Divider(),
                ListTile(
                  leading: IkonKategori(t.kategori),
                  title: Text(t.kategori.label),
                  subtitle: Text(teksTanggal(t.tanggal)),
                  trailing: JumlahTransaksi(
                    t,
                    gaya: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
