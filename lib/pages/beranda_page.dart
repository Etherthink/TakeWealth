import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/anggaran.dart';
import '../models/transaksi.dart';
import '../state/keuangan_state.dart';
import '../state/tampilan_state.dart';
import '../tema.dart';
import '../widgets/batang.dart';
import '../widgets/judul_dua_baris.dart';
import '../widgets/jumlah_muat.dart';
import '../widgets/panel.dart';
import '../widgets/pilih_bulan.dart';
import '../widgets/transaksi_tile.dart';
import 'form_transaksi_page.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({
    super.key,
    required this.onLihatTransaksi,
    required this.onAturAnggaran,
  });

  /// Dipanggil saat pengguna ingin pindah ke tab Transaksi.
  final VoidCallback onLihatTransaksi;

  /// Dipanggil saat pengguna ingin pindah ke tab Anggaran.
  final VoidCallback onAturAnggaran;

  @override
  Widget build(BuildContext context) {
    final keuangan = context.watch<KeuanganState>();
    final teks = Theme.of(context).textTheme;
    final terbaru = keuangan.transaksiBulan().take(3).toList();
    final jatah = keuangan.jatahHarian;

    return Scaffold(
      appBar: AppBar(title: const Text('Take Wealth')),
      body: ListView(
        // Ruang di bawah supaya isi terakhir tidak tertutup tombol Catat.
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
        children: [
          if (keuangan.kosong) ...[
            const JudulDuaBaris('Belum ada catatan,', 'mulai dari hari ini.'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => bukaFormTransaksi(context),
              icon: const Icon(Icons.add),
              label: const Text('Catat transaksi pertama'),
            ),
          ] else
            _Saldo(saldo: keuangan.saldo),
          const SizedBox(height: 20),
          for (final p in keuangan.pemakaian)
            if (p.terlampaui || p.hampirHabis)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _Peringatan(p, onTap: onAturAnggaran),
              ),
          if (jatah != null)
            _Jatah(jatah)
          else if (keuangan.bulanIni)
            Panel(
              onTap: onAturAnggaran,
              child: const Row(
                children: [
                  Icon(Icons.savings_outlined),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Atur anggaran total untuk melihat jatah belanja '
                      'setiap hari.',
                    ),
                  ),
                  Icon(Icons.chevron_right),
                ],
              ),
            ),
          const SizedBox(height: 20),
          const PilihBulan(),
          const SizedBox(height: 8),
          _ArusBulan(keuangan: keuangan),
          const SizedBox(height: 32),
          Text('Uangmu ke mana', style: teks.titleLarge),
          const SizedBox(height: 14),
          _PerKategori(data: keuangan.pengeluaranPerKategori),
          if (terbaru.isNotEmpty) ...[
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: Text('Transaksi terbaru', style: teks.titleLarge),
                ),
                TextButton(
                  onPressed: onLihatTransaksi,
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, t) in terbaru.indexed) ...[
                    if (i > 0) const Divider(),
                    TransaksiTile(transaksi: t),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Saldo extends StatelessWidget {
  const _Saldo({required this.saldo});

  final int saldo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tertutup = context.select<TampilanState, bool>(
      (state) => state.sembunyikanSaldo,
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo saat ini',
                style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
              ),
              // Saldo besar mengecil supaya tetap muat di layar sempit.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tertutup ? 'Rp ••••••' : rupiah(saldo),
                  style: tema.textTheme.headlineLarge?.copyWith(
                    color: saldo < 0 && !tertutup
                        ? tema.colorScheme.error
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: tertutup ? 'Tampilkan saldo' : 'Sembunyikan saldo',
          onPressed: () =>
              context.read<TampilanState>().aturSembunyikanSaldo(!tertutup),
          icon: Icon(
            tertutup
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ],
    );
  }
}

/// Pemasukan dan pengeluaran pada bulan yang dipilih.
class _ArusBulan extends StatelessWidget {
  const _ArusBulan({required this.keuangan});

  final KeuanganState keuangan;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final masuk = keuangan.totalBulan(JenisTransaksi.pemasukan);
    final keluar = keuangan.totalBulan(JenisTransaksi.pengeluaran);

    Widget kolom(
      String label,
      String nilai,
      JenisTransaksi jenis, [
      Color? warna,
    ]) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              nilai,
              style: tema.textTheme.titleLarge?.copyWith(color: warna),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _teksPerubahan(keuangan, jenis),
            style: tema.textTheme.bodySmall?.copyWith(
              color: _warnaPerubahan(keuangan, jenis, tema),
            ),
          ),
        ],
      ),
    );

    return Panel(
      child: Row(
        children: [
          kolom(
            'Pemasukan',
            rupiah(masuk),
            JenisTransaksi.pemasukan,
            warnaMasuk(context),
          ),
          const SizedBox(width: 16),
          kolom('Pengeluaran', rupiah(keluar), JenisTransaksi.pengeluaran),
        ],
      ),
    );
  }

  String _teksPerubahan(KeuanganState keuangan, JenisTransaksi jenis) {
    final sekarang = keuangan.totalBulan(jenis);
    final persen = keuangan.perubahanPersen(jenis);
    if (persen == null) {
      if (sekarang == 0) return 'Tidak ada perubahan';
      return 'Baru dibanding bulan lalu';
    }
    final nilai = persen.round().abs();
    final arah = persen > 0
        ? 'naik'
        : persen < 0
        ? 'turun'
        : 'tetap';
    return persen == 0
        ? 'Tetap dari bulan lalu'
        : '$arah $nilai% dari bulan lalu';
  }

  Color? _warnaPerubahan(
    KeuanganState keuangan,
    JenisTransaksi jenis,
    ThemeData tema,
  ) {
    final persen = keuangan.perubahanPersen(jenis);
    if (persen == null || persen == 0) {
      return tema.colorScheme.onSurfaceVariant;
    }
    final baik = jenis == JenisTransaksi.pemasukan ? persen > 0 : persen < 0;
    return baik
        ? tema.brightness == Brightness.light
              ? Warna.hijauTua
              : Warna.mint
        : tema.colorScheme.error;
  }
}

/// Pengeluaran per kategori. Panjang batang adalah bagiannya dari total.
class _PerKategori extends StatelessWidget {
  const _PerKategori({required this.data});

  final List<(Kategori, int)> data;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pudar = tema.textTheme.bodySmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    if (data.isEmpty) {
      return Text('Belum ada pengeluaran di bulan ini.', style: pudar);
    }
    final total = data.fold(0, (n, d) => n + d.$2);
    return Panel(
      child: Column(
        children: [
          for (final (i, (kategori, jumlah)) in data.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text(kategori.label)),
                const SizedBox(width: 12),
                JumlahMuat(
                  child: Text(rupiah(jumlah), style: tema.textTheme.labelLarge),
                ),
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(44),
                  child: Text(
                    '${(jumlah * 100 / total).round()}%',
                    textAlign: TextAlign.end,
                    style: pudar,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Batang(bagian: jumlah / total, warna: tema.colorScheme.primary),
          ],
        ],
      ),
    );
  }
}

class _Jatah extends StatelessWidget {
  const _Jatah(this.jatah);

  final JatahHarian jatah;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    final lewat = jatah.sisa < 0;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lewat ? 'Melewati jatah hari ini' : 'Sisa jatah hari ini',
            style: TextStyle(color: warna.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              rupiah(jatah.sisa.abs()),
              style: tema.textTheme.headlineMedium?.copyWith(
                color: lewat ? warna.error : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Batang(
            bagian: jatah.jatah == 0
                ? (jatah.terpakai > 0 ? 1 : 0)
                : jatah.terpakai / jatah.jatah,
            warna: lewat ? warna.error : warna.secondary,
          ),
          const SizedBox(height: 10),
          Text(
            'Jatah ${rupiah(jatah.jatah)}, terpakai ${rupiah(jatah.terpakai)}. '
            'Tersisa ${jatah.sisaHari} hari di bulan ini.',
            style: tema.textTheme.bodySmall?.copyWith(
              color: warna.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Peringatan extends StatelessWidget {
  const _Peringatan(this.pemakaian, {required this.onTap});

  final PemakaianAnggaran pemakaian;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final merah = Theme.of(context).colorScheme.error;
    final p = pemakaian;
    return Panel(
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            p.terlampaui ? Icons.error_outline : Icons.warning_amber_outlined,
            color: p.terlampaui ? merah : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              p.terlampaui
                  ? 'Anggaran ${p.anggaran.label.toLowerCase()} terlampaui '
                        '${rupiah(-p.sisa)}.'
                  : 'Anggaran ${p.anggaran.label.toLowerCase()} hampir habis, '
                        'sisa ${rupiah(p.sisa)}.',
              style: TextStyle(color: p.terlampaui ? merah : null),
            ),
          ),
        ],
      ),
    );
  }
}
