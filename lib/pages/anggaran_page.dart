import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/anggaran.dart';
import '../models/transaksi.dart';
import '../state/keuangan_state.dart';
import '../widgets/batang.dart';
import '../widgets/coba_simpan.dart';
import '../widgets/panel.dart';
import '../widgets/pilih_bulan.dart';

/// Anggaran total dan per kategori untuk bulan yang dipilih.
class AnggaranPage extends StatelessWidget {
  const AnggaranPage({super.key});

  @override
  Widget build(BuildContext context) {
    final keuangan = context.watch<KeuanganState>();
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Anggaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          const PilihBulan(),
          const SizedBox(height: 12),
          if (keuangan.bisaSalinAnggaran) ...[
            OutlinedButton.icon(
              onPressed: () => cobaSimpan(context, keuangan.salinAnggaran),
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Salin anggaran bulan lalu'),
            ),
            const SizedBox(height: 16),
          ],
          _BarisAnggaran(null, keuangan.pemakaianUntuk(null)),
          const SizedBox(height: 28),
          Text('Per kategori', style: teks.titleLarge),
          const SizedBox(height: 14),
          for (final k in Kategori.untuk(JenisTransaksi.pengeluaran))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _BarisAnggaran(k, keuangan.pemakaianUntuk(k)),
            ),
        ],
      ),
    );
  }
}

class _BarisAnggaran extends StatelessWidget {
  const _BarisAnggaran(this.kategori, this.pemakaian);

  /// Null untuk anggaran total.
  final Kategori? kategori;

  /// Null jika anggarannya belum diatur.
  final PemakaianAnggaran? pemakaian;

  Future<void> _atur(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) =>
        _DialogAnggaran(kategori: kategori, batas: pemakaian?.anggaran.batas),
  );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    final pudar = tema.textTheme.bodySmall?.copyWith(
      color: warna.onSurfaceVariant,
    );
    final p = pemakaian;
    return Panel(
      onTap: () => _atur(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(kategori?.ikon ?? Icons.savings_outlined, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  kategori?.label ?? 'Total sebulan',
                  style: tema.textTheme.titleMedium,
                ),
              ),
              if (p == null) Text('Atur', style: tema.textTheme.labelLarge),
            ],
          ),
          if (p != null) ...[
            const SizedBox(height: 12),
            Batang(
              bagian: p.bagian,
              warna: p.terlampaui ? warna.error : warna.secondary,
            ),
            const SizedBox(height: 10),
            Text(
              '${rupiah(p.terpakai)} dari ${rupiah(p.anggaran.batas)}',
              style: pudar,
            ),
            Text(
              p.terlampaui
                  ? 'Terlampaui ${rupiah(-p.sisa)}'
                  : p.hampirHabis
                  ? 'Hampir habis, sisa ${rupiah(p.sisa)}'
                  : 'Sisa ${rupiah(p.sisa)}',
              style: p.terlampaui ? pudar?.copyWith(color: warna.error) : pudar,
            ),
          ],
        ],
      ),
    );
  }
}

class _DialogAnggaran extends StatefulWidget {
  const _DialogAnggaran({required this.kategori, required this.batas});

  final Kategori? kategori;
  final int? batas;

  @override
  State<_DialogAnggaran> createState() => _DialogAnggaranState();
}

class _DialogAnggaranState extends State<_DialogAnggaran> {
  late final _batas = TextEditingController(
    text: widget.batas == null ? '' : ribuan(widget.batas!),
  );
  String? _galat;

  @override
  void dispose() {
    _batas.dispose();
    super.dispose();
  }

  Future<void> _simpan(int batas) async {
    final berhasil = await cobaSimpan(
      context,
      () => context.read<KeuanganState>().aturAnggaran(widget.kategori, batas),
    );
    if (berhasil && mounted) Navigator.pop(context);
  }

  void _kirim() {
    final batas = bacaRibuan(_batas.text) ?? 0;
    if (batas == 0) {
      setState(() => _galat = 'Isi batas lebih dari nol.');
    } else {
      _simpan(batas);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
      ),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      scrollable: true,
      title: Text(widget.kategori?.label ?? 'Total sebulan'),
      content: TextField(
        key: const Key('batas'),
        controller: _batas,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FormatRibuan()],
        onSubmitted: (_) => _kirim(),
        decoration: InputDecoration(
          labelText: 'Batas pengeluaran',
          prefixText: 'Rp',
          errorText: _galat,
        ),
      ),
      actions: [
        if (widget.batas != null)
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _simpan(0),
            child: const Text('Hapus'),
          ),
        FilledButton(onPressed: _kirim, child: const Text('Simpan')),
      ],
    );
  }
}
