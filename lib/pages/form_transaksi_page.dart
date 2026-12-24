import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/anggaran.dart';
import '../models/kurs.dart';
import '../models/transaksi.dart';
import '../services/galat_api.dart';
import '../services/kurs_repository.dart';
import '../state/keuangan_state.dart';
import '../widgets/coba_simpan.dart';

/// Membuka formulir kosong, atau formulir berisi [transaksi] untuk diubah.
Future<void> bukaFormTransaksi(BuildContext context, [Transaksi? transaksi]) =>
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => FormTransaksiPage(transaksi: transaksi),
      ),
    );

class FormTransaksiPage extends StatefulWidget {
  const FormTransaksiPage({super.key, this.transaksi});

  /// Null berarti mencatat transaksi baru.
  final Transaksi? transaksi;

  @override
  State<FormTransaksiPage> createState() => _FormTransaksiPageState();
}

class _FormTransaksiPageState extends State<FormTransaksiPage> {
  final _formKey = GlobalKey<FormState>();
  late final Transaksi? _awal = widget.transaksi;
  late final _jumlah = TextEditingController(text: _teksJumlahAwal());
  late final _catatan = TextEditingController(text: _awal?.catatan);

  late JenisTransaksi _jenis = _awal?.jenis ?? JenisTransaksi.pengeluaran;
  late Kategori? _kategori = _awal?.kategori;
  late DateTime _tanggal = _awal?.tanggal ?? DateUtils.dateOnly(DateTime.now());
  bool _menyimpan = false;

  late String _mataUang = _awal?.mataUang ?? 'IDR';

  /// Nilai satu unit [_mataUang] dalam rupiah. Null selama belum diketahui.
  late double? _kurs = _awal?.kurs;
  bool _memuatKurs = false;
  String? _galatKurs;

  bool get _asing => _mataUang != 'IDR';

  String _teksJumlahAwal() {
    final t = _awal;
    if (t == null) return '';
    if (t.asing) return teksDesimal(t.jumlahAsing!);
    return ribuan(t.jumlah);
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _gantiMataUang(String kode) async {
    if (kode == _mataUang) return;
    setState(() {
      // Format angkanya berbeda, jadi isian lama tidak dipakai lagi.
      if (_asing != (kode != 'IDR')) _jumlah.clear();
      _mataUang = kode;
      _kurs = null;
      _galatKurs = null;
    });
    if (_asing) await _muatKurs();
  }

  Future<void> _muatKurs() async {
    final diminta = _mataUang;
    setState(() {
      _memuatKurs = true;
      _galatKurs = null;
    });
    double? nilai;
    String? galat;
    try {
      final Kurs kurs = await context.read<KursRepository>().ambil();
      nilai = kurs.rupiahPerUnit[diminta];
      if (nilai == null) galat = 'Kurs $diminta tidak tersedia.';
    } on GalatApi catch (e) {
      galat = e.pesan;
    }
    // Pengguna bisa berganti mata uang selama kurs dimuat.
    if (!mounted || diminta != _mataUang) return;
    setState(() {
      _memuatKurs = false;
      _kurs = nilai;
      _galatKurs = galat;
    });
  }

  /// Hasil konversi dari isian saat ini, atau null jika belum bisa dihitung.
  int? get _hasilRupiah {
    final jumlah = bacaDesimal(_jumlah.text);
    final kurs = _kurs;
    return jumlah == null || kurs == null ? null : (jumlah * kurs).round();
  }

  String? _periksaJumlah(String? nilai) {
    if (_asing) {
      final jumlah = bacaDesimal(nilai ?? '');
      if (jumlah == null) return 'Tulis angka seperti 12 atau 12,50.';
      if (_kurs == null) return 'Kurs $_mataUang belum tersedia.';
      return _hasilRupiah! > 0 ? null : 'Jumlah harus lebih dari nol.';
    }
    final jumlah = bacaRibuan(nilai ?? '');
    if (jumlah == null) return 'Jumlah wajib diisi.';
    return jumlah > 0 ? null : 'Jumlah harus lebih dari nol.';
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (dipilih != null && mounted) setState(() => _tanggal = dipilih);
  }

  /// Halaman baru ditutup setelah tersimpan, supaya isiannya tidak hilang jika
  /// penyimpanan gagal.
  Future<void> _simpan() async {
    if (_menyimpan || !_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    final pesan = ScaffoldMessenger.of(context);
    var terlampaui = <PemakaianAnggaran>[];
    final berhasil = await cobaSimpan(context, () async {
      terlampaui = await context.read<KeuanganState>().simpanTransaksi(
        id: _awal?.id,
        jumlah: _asing ? _hasilRupiah! : bacaRibuan(_jumlah.text)!,
        mataUang: _mataUang,
        jumlahAsing: _asing ? bacaDesimal(_jumlah.text) : null,
        kurs: _asing ? _kurs : null,
        kategori: _kategori!,
        tanggal: _tanggal,
        catatan: _catatan.text,
      );
    });
    if (!mounted) return;
    if (!berhasil) {
      setState(() => _menyimpan = false);
      return;
    }
    Navigator.pop(context);
    if (terlampaui.isNotEmpty) {
      final nama = terlampaui
          .map((p) => p.anggaran.label.toLowerCase())
          .join(' dan ');
      pesan.showSnackBar(SnackBar(content: Text('Anggaran $nama terlampaui.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    const jarak = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(_awal == null ? 'Catat transaksi' : 'Ubah transaksi'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final jenis in JenisTransaksi.values)
                    ChoiceChip(
                      label: Text(jenis.label),
                      selected: _jenis == jenis,
                      onSelected: (_) => setState(() {
                        if (_jenis != jenis) _kategori = null;
                        _jenis = jenis;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                key: const Key('mata_uang'),
                initialValue: _mataUang,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Mata uang'),
                items: [
                  const DropdownMenuItem(value: 'IDR', child: Text('Rupiah')),
                  for (final e in mataUangAsing.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text('${e.key}, ${e.value}'),
                    ),
                ],
                onChanged: (kode) => _gantiMataUang(kode!),
              ),
              jarak,
              TextFormField(
                key: const Key('jumlah'),
                controller: _jumlah,
                validator: _periksaJumlah,
                autofocus: _awal == null,
                style: tema.textTheme.headlineSmall,
                keyboardType: TextInputType.numberWithOptions(decimal: _asing),
                inputFormatters: [if (!_asing) FormatRibuan()],
                onChanged: _asing ? (_) => setState(() {}) : null,
                decoration: InputDecoration(
                  labelText: 'Jumlah',
                  prefixText: _asing ? '$_mataUang ' : 'Rp',
                ),
              ),
              if (_asing) ...[const SizedBox(height: 8), _keteranganKurs(tema)],
              jarak,
              DropdownButtonFormField<Kategori>(
                // Key baru mengosongkan pilihan saat jenis transaksi berganti.
                key: ValueKey(_jenis),
                initialValue: _kategori,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kategori'),
                validator: (k) => k == null ? 'Pilih kategori.' : null,
                items: [
                  for (final k in Kategori.untuk(_jenis))
                    DropdownMenuItem(value: k, child: Text(k.label)),
                ],
                onChanged: (k) => setState(() => _kategori = k),
              ),
              jarak,
              InkWell(
                key: const Key('tanggal'),
                onTap: _pilihTanggal,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    suffixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(teksTanggal(_tanggal)),
                ),
              ),
              jarak,
              TextFormField(
                key: const Key('catatan'),
                controller: _catatan,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _menyimpan ? null : _simpan,
                child: const Text('Simpan transaksi'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keteranganKurs(ThemeData tema) {
    if (_memuatKurs) return Text('Mengambil kurs $_mataUang...');
    if (_galatKurs != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _galatKurs!,
              style: TextStyle(color: tema.colorScheme.error),
            ),
          ),
          TextButton(onPressed: _muatKurs, child: const Text('Coba lagi')),
        ],
      );
    }
    final hasil = _hasilRupiah;
    return Text(
      [
        '1 $_mataUang = ${rupiah(_kurs!.round())}',
        if (hasil != null) 'Tercatat sebagai ${rupiah(hasil)}',
      ].join('. '),
      style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
    );
  }
}
