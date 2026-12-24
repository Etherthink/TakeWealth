import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/masukan.dart';
import '../services/galat_api.dart';
import '../services/masukan_api.dart';
import '../widgets/judul_dua_baris.dart';
import '../widgets/keadaan_kosong.dart';

/// Formulir masukan yang dikirim dengan POST.
class MasukanPage extends StatefulWidget {
  const MasukanPage({super.key});

  @override
  State<MasukanPage> createState() => _MasukanPageState();
}

class _MasukanPageState extends State<MasukanPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  bool _mengirim = false;
  String? _galat;
  Masukan? _terkirim;

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  String? _wajib(String? nilai, String nama) =>
      nilai == null || nilai.trim().isEmpty ? '$nama wajib diisi.' : null;

  Future<void> _kirim() async {
    if (_mengirim || !_formKey.currentState!.validate()) return;
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    Masukan? hasil;
    String? galat;
    try {
      hasil = await context.read<MasukanApi>().kirim(
        Masukan(judul: _judul.text.trim(), isi: _isi.text.trim()),
      );
    } on GalatApi catch (e) {
      galat = e.pesan;
    }
    if (!mounted) return;
    setState(() {
      _mengirim = false;
      _terkirim = hasil;
      _galat = galat;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('Kirim masukan')),
      body: _terkirim != null
          ? KeadaanKosong(
              ikon: Icons.check,
              judul: 'Masukan terkirim',
              pesan:
                  'Server membalas dengan nomor ${_terkirim!.id}. Pengiriman '
                  'ini simulasi, jadi isinya tidak disimpan.',
              aksi: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Selesai'),
              ),
            )
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const JudulDuaBaris('Ada yang kurang?', 'Beri tahu kami.'),
                    const SizedBox(height: 28),
                    TextFormField(
                      key: const Key('masukan_judul'),
                      controller: _judul,
                      validator: (nilai) => _wajib(nilai, 'Judul'),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Judul'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('masukan_isi'),
                      controller: _isi,
                      validator: (nilai) => _wajib(nilai, 'Masukan'),
                      minLines: 5,
                      maxLines: 10,
                      decoration: const InputDecoration(
                        labelText: 'Masukan',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_galat != null) ...[
                      const SizedBox(height: 16),
                      Text(_galat!, style: TextStyle(color: warna.error)),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _mengirim ? null : _kirim,
                      icon: const Icon(Icons.send_outlined),
                      label: Text(_mengirim ? 'Mengirim...' : 'Kirim masukan'),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Dikirim ke server simulasi. Jangan tulis data pribadi.',
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: warna.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
