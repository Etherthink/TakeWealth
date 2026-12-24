import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models/transaksi.dart';
import '../pages/detail_transaksi_page.dart';
import '../tema.dart';
import 'jumlah_muat.dart';

class TransaksiTile extends StatelessWidget {
  const TransaksiTile({super.key, required this.transaksi});

  final Transaksi transaksi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    final t = transaksi;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DetailTransaksiPage(transaksi: t),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            IkonKategori(t.kategori),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.kategori.label, style: tema.textTheme.titleMedium),
                  Text(
                    [
                      if (t.catatan.isNotEmpty) t.catatan,
                      if (t.asing)
                        '${t.mataUang} ${teksDesimal(t.jumlahAsing!)}',
                      if (!t.tersinkron) 'Draf',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: warna.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            JumlahMuat(
              child: JumlahTransaksi(t, gaya: tema.textTheme.titleMedium),
            ),
          ],
        ),
      ),
    );
  }
}

/// Jumlah dengan tanda plus untuk pemasukan dan minus untuk pengeluaran.
class JumlahTransaksi extends StatelessWidget {
  const JumlahTransaksi(this.transaksi, {super.key, this.gaya});

  final Transaksi transaksi;
  final TextStyle? gaya;

  @override
  Widget build(BuildContext context) => Text(
    '${transaksi.masuk ? '+' : '-'}${rupiah(transaksi.jumlah)}',
    style: gaya?.copyWith(color: transaksi.masuk ? warnaMasuk(context) : null),
  );
}

class IkonKategori extends StatelessWidget {
  const IkonKategori(this.kategori, {super.key});

  final Kategori kategori;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: warna.surfaceContainerLow,
        border: Border.all(color: warna.outlineVariant),
        borderRadius: sudut,
      ),
      child: Icon(kategori.ikon, size: 20),
    );
  }
}
