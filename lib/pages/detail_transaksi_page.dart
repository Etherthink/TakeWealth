import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/transaksi.dart';
import '../state/keuangan_state.dart';
import '../widgets/coba_simpan.dart';
import '../widgets/konfirmasi.dart';
import '../widgets/transaksi_tile.dart';
import 'form_transaksi_page.dart';

class DetailTransaksiPage extends StatelessWidget {
  const DetailTransaksiPage({super.key, required this.transaksi});

  /// Object model yang dikirim dari halaman sebelumnya (passing data).
  final Transaksi transaksi;

  Future<void> _hapus(BuildContext context) async {
    final yakin = await konfirmasiHapus(
      context,
      judul: 'Hapus transaksi ini?',
      pesan: 'Saldo dan ringkasan bulan akan dihitung ulang.',
    );
    if (!yakin || !context.mounted) return;
    final berhasil = await cobaSimpan(
      context,
      () => context.read<KeuanganState>().hapusTransaksi(transaksi.id),
    );
    if (berhasil && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Memakai versi terbaru setelah transaksi diubah. Object awal dipakai
    // selama halaman menutup setelah transaksi dihapus.
    final t =
        context.select<KeuanganState, Transaksi?>(
          (state) => state.cari(transaksi.id),
        ) ??
        transaksi;
    final teks = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text('Detail ${t.jenis.label.toLowerCase()}'),
        actions: [
          IconButton(
            tooltip: 'Hapus transaksi',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _hapus(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              IkonKategori(t.kategori),
              const SizedBox(width: 14),
              Expanded(child: Text(t.kategori.label, style: teks.titleLarge)),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: JumlahTransaksi(t, gaya: teks.headlineLarge),
          ),
          const SizedBox(height: 20),
          const Divider(),
          _Keterangan('Tanggal', teksTanggal(t.tanggal)),
          if (t.asing) ...[
            _Keterangan(
              'Jumlah asli',
              '${t.mataUang} ${teksDesimal(t.jumlahAsing!)}',
            ),
            _Keterangan(
              'Kurs saat dicatat',
              '1 ${t.mataUang} = ${rupiah(t.kurs!.round())}',
            ),
          ],
          _Keterangan('Catatan', t.catatan.isEmpty ? 'Tidak ada' : t.catatan),
          _Keterangan(
            'Status',
            t.tersinkron ? 'Tersimpan di cloud' : 'Draf di HP ini',
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: () => bukaFormTransaksi(context, t),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Ubah transaksi'),
          ),
        ],
      ),
    );
  }
}

class _Keterangan extends StatelessWidget {
  const _Keterangan(this.nama, this.isi);

  final String nama;
  final String isi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  nama,
                  style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: Text(isi)),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
}
