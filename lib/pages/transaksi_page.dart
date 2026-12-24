import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/transaksi.dart';
import 'form_transaksi_page.dart';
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
  final _pencarian = TextEditingController();
  String _kataKunci = '';

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  List<Transaksi> _saring(List<Transaksi> transaksi) {
    final kata = _kataKunci.trim().toLowerCase();
    if (kata.isEmpty) return transaksi;
    return transaksi.where((t) {
      return t.kategori.label.toLowerCase().contains(kata) ||
          t.catatan.toLowerCase().contains(kata);
    }).toList();
  }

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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              key: const Key('pencarian_transaksi'),
              controller: _pencarian,
              onChanged: (nilai) => setState(() => _kataKunci = nilai),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari kategori atau catatan',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _kataKunci.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _pencarian.clear();
                          setState(() => _kataKunci = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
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
              builder: (_, keuangan, _) => _Daftar(
                _saring(keuangan.transaksiBulan(_jenis)),
                mencari: _kataKunci.trim().isNotEmpty,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar(this.items, {required this.mencari});

  final List<Transaksi> items;
  final bool mencari;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.receipt_long_outlined,
        judul: mencari ? 'Transaksi tidak ditemukan' : 'Belum ada transaksi',
        pesan: mencari
            ? 'Coba kata kunci lain, jenis lain, atau pilih bulan lain.'
            : 'Tekan Catat untuk menambahkan, atau pilih bulan lain.',
        aksi: mencari
            ? null
            : FilledButton.icon(
                onPressed: () => bukaFormTransaksi(context),
                icon: const Icon(Icons.add),
                label: const Text('Catat transaksi pertama'),
              ),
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
