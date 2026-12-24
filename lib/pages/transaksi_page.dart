import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/transaksi.dart';
import '../state/keuangan_state.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/pilih_bulan.dart';
import '../widgets/transaksi_tile.dart';

/// Daftar transaksi per bulan, dikelompokkan menurut tanggal.
class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  /// Null berarti semua jenis ditampilkan.
  JenisTransaksi? _jenis;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: PilihBulan(),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                for (final jenis in [null, ...JenisTransaksi.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(jenis?.label ?? 'Semua'),
                      selected: _jenis == jenis,
                      onSelected: (_) => setState(() => _jenis = jenis),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: Consumer<KeuanganState>(
              builder: (_, keuangan, _) =>
                  _Daftar(keuangan.transaksiBulan(_jenis)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar(this.items);

  final List<Transaksi> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const KeadaanKosong(
        ikon: Icons.receipt_long_outlined,
        judul: 'Belum ada transaksi',
        pesan: 'Tekan Catat untuk menambahkan, atau pilih bulan lain.',
      );
    }
    final tema = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final t = items[i];
        final tanggalBaru = i == 0 || items[i - 1].tanggal != t.tanggal;
        if (!tanggalBaru) return TransaksiTile(transaksi: t);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text(
                teksTanggal(t.tanggal),
                style: tema.textTheme.labelLarge?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TransaksiTile(transaksi: t),
          ],
        );
      },
    );
  }
}
