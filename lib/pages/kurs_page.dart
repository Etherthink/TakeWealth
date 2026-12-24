import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/kurs.dart';
import '../services/kurs_repository.dart';
import '../state/tampilan_state.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/panel.dart';

/// Kurs hari ini dan penghitung dari mata uang asing ke rupiah.
class KursPage extends StatefulWidget {
  const KursPage({super.key});

  @override
  State<KursPage> createState() => _KursPageState();
}

class _KursPageState extends State<KursPage> {
  // Disimpan di state, supaya API tidak dipanggil ulang setiap build.
  late Future<Kurs> _kurs = context.read<KursRepository>().ambil();

  Future<void> _muatUlang() async {
    final baru = context.read<KursRepository>().ambil();
    setState(() {
      _kurs = baru;
    });
    try {
      await baru;
    } catch (_) {
      // Pesan galatnya ditampilkan oleh FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kurs'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang kurs',
            onPressed: _muatUlang,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<Kurs>(
        future: _kurs,
        builder: (_, hasil) {
          if (hasil.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (hasil.hasError) {
            return KeadaanKosong(
              ikon: Icons.cloud_off_outlined,
              judul: 'Kurs gagal dimuat',
              pesan: '${hasil.error}',
              aksi: FilledButton(
                onPressed: _muatUlang,
                child: const Text('Coba lagi'),
              ),
            );
          }
          final kurs = hasil.data!;
          if (kurs.rupiahPerUnit.isEmpty) {
            return const KeadaanKosong(
              ikon: Icons.currency_exchange,
              judul: 'Belum ada data kurs',
              pesan: 'Penyedia kurs mengirim data kosong. Coba lagi nanti.',
            );
          }
          return _Isi(kurs);
        },
      ),
    );
  }
}

class _Isi extends StatefulWidget {
  const _Isi(this.kurs);

  final Kurs kurs;

  @override
  State<_Isi> createState() => _IsiState();
}

class _IsiState extends State<_Isi> {
  final _jumlah = TextEditingController(text: '1');

  @override
  void dispose() {
    _jumlah.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pudar = TextStyle(color: tema.colorScheme.onSurfaceVariant);
    final kurs = widget.kurs;
    final pilihan = context.watch<TampilanState>().mataUang;
    final kode = kurs.rupiahPerUnit.containsKey(pilihan)
        ? pilihan
        : kurs.rupiahPerUnit.keys.first;
    final jumlah = bacaDesimal(_jumlah.text);
    final hasil = jumlah == null ? null : kurs.keRupiah(jumlah, kode);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          hasil == null ? 'Rp -' : rupiah(hasil),
          style: tema.textTheme.headlineLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('jumlah_kurs'),
          controller: _jumlah,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Jumlah',
            prefixText: '$kode ',
            errorText: jumlah == null
                ? 'Tulis angka seperti 12 atau 12,50.'
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          kurs.dariCache
              ? 'Sedang offline. Memakai kurs ${teksTanggal(kurs.diperbaruiPada)}.'
              : 'Kurs ${teksTanggal(kurs.diperbaruiPada)}, dari '
                    'open.er-api.com.',
          style: pudar,
        ),
        const SizedBox(height: 28),
        Text('Pilih mata uang', style: tema.textTheme.titleLarge),
        const SizedBox(height: 14),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, e) in kurs.rupiahPerUnit.entries.indexed) ...[
                if (i > 0) const Divider(),
                ListTile(
                  selected: e.key == kode,
                  leading: Icon(
                    e.key == kode
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(e.key),
                  subtitle: Text(mataUangAsing[e.key] ?? ''),
                  trailing: Text(
                    rupiah(e.value.round()),
                    style: tema.textTheme.labelLarge,
                  ),
                  onTap: () =>
                      context.read<TampilanState>().aturMataUang(e.key),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
