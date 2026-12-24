import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../state/keuangan_state.dart';

/// Pemilih bulan yang dipakai bersama oleh Beranda, Transaksi, dan Anggaran.
class PilihBulan extends StatelessWidget {
  const PilihBulan({super.key});

  @override
  Widget build(BuildContext context) {
    final (bulan, bulanIni) = context.select<KeuanganState, (DateTime, bool)>(
      (state) => (state.bulan, state.bulanIni),
    );
    final keuangan = context.read<KeuanganState>();
    return Row(
      children: [
        IconButton(
          tooltip: 'Bulan sebelumnya',
          onPressed: () => keuangan.geserBulan(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            teksBulan(bulan),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Bulan berikutnya',
          onPressed: bulanIni ? null : () => keuangan.geserBulan(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
