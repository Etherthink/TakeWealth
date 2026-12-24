import 'dart:math';

import 'package:flutter/foundation.dart';

import '../format.dart';
import '../models/anggaran.dart';
import '../models/transaksi.dart';
import '../storage/penyimpanan_keuangan.dart';

/// State transaksi dan anggaran milik satu akun. Setiap perubahan ditulis ke
/// [PenyimpananKeuangan] dulu, lalu tampilan diperbarui, sehingga yang terlihat
/// di layar pasti sudah tersimpan.
class KeuanganState extends ChangeNotifier {
  /// [uid] null berarti belum ada akun yang masuk, jadi tidak ada yang dimuat.
  /// [jam] hanya diganti oleh test.
  KeuanganState(this._penyimpanan, this._uid, {this._jam = DateTime.now}) {
    _bulan = _awalBulan(_jam());
    if (_uid != null) muat();
  }

  final PenyimpananKeuangan _penyimpanan;
  final String? _uid;
  final DateTime Function() _jam;
  final Map<String, Transaksi> _transaksi = {};
  final Map<String, Anggaran> _anggaran = {};
  late DateTime _bulan;
  Future<void> _antrean = Future.value();
  bool _siap = false;
  bool _gagalMuat = false;
  bool _dibuang = false;

  /// Dipanggil setelah perubahan tersimpan di HP, untuk memulai sinkronisasi.
  VoidCallback? setelahTulis;

  /// False sampai data selesai dibaca dari penyimpanan.
  bool get siap => _siap;
  bool get gagalMuat => _gagalMuat;

  // ---------- Bulan yang sedang dilihat ----------

  DateTime get bulan => _bulan;
  bool get bulanIni => _bulan == _awalBulan(_jam());

  /// Berpindah [selisih] bulan. Bulan yang belum tiba tidak bisa dibuka.
  void geserBulan(int selisih) {
    final tujuan = DateTime(_bulan.year, _bulan.month + selisih);
    if (tujuan.isAfter(_awalBulan(_jam()))) return;
    _bulan = tujuan;
    notifyListeners();
  }

  // ---------- Ringkasan ----------

  /// Pemasukan dikurangi pengeluaran dari semua bulan.
  int get saldo =>
      _transaksi.values.fold(0, (n, t) => n + (t.masuk ? t.jumlah : -t.jumlah));

  bool get kosong => _transaksi.isEmpty;

  /// Transaksi pada [bulan], dimulai dari tanggal terbaru.
  List<Transaksi> transaksiBulan([JenisTransaksi? jenis]) =>
      _transaksi.values
          .where(
            (t) =>
                _samaBulan(t.tanggal, _bulan) &&
                (jenis == null || t.jenis == jenis),
          )
          .toList()
        ..sort((a, b) {
          final urut = b.tanggal.compareTo(a.tanggal);
          return urut != 0 ? urut : b.id.compareTo(a.id);
        });

  int totalBulan(JenisTransaksi jenis) =>
      transaksiBulan(jenis).fold(0, (n, t) => n + t.jumlah);

  /// Total jenis transaksi pada bulan sebelumnya.
  int totalBulanSebelumnya(JenisTransaksi jenis) {
    final bulanLalu = DateTime(_bulan.year, _bulan.month - 1);
    return _transaksi.values
        .where((t) => _samaBulan(t.tanggal, bulanLalu) && t.jenis == jenis)
        .fold(0, (n, t) => n + t.jumlah);
  }

  /// Persentase perubahan terhadap bulan lalu. Null jika bulan lalu nol.
  double? perubahanPersen(JenisTransaksi jenis) {
    final lalu = totalBulanSebelumnya(jenis);
    if (lalu == 0) return null;
    return (totalBulan(jenis) - lalu) * 100 / lalu;
  }

  /// Pengeluaran bulan ini per kategori, dari yang terbesar.
  List<(Kategori, int)> get pengeluaranPerKategori {
    final hasil = <Kategori, int>{};
    for (final t in transaksiBulan(JenisTransaksi.pengeluaran)) {
      hasil[t.kategori] = (hasil[t.kategori] ?? 0) + t.jumlah;
    }
    return [for (final e in hasil.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  Transaksi? cari(String id) => _transaksi[id];

  // ---------- Anggaran ----------

  /// Pemakaian semua anggaran pada [bulan]: total dulu, lalu per kategori.
  List<PemakaianAnggaran> get pemakaian => _pemakaian(_bulan);

  PemakaianAnggaran? pemakaianUntuk(Kategori? kategori) =>
      pemakaian.where((p) => p.anggaran.kategori == kategori).firstOrNull;

  List<PemakaianAnggaran> _pemakaian(DateTime bulan) {
    final daftar =
        _anggaran.values
            .where((a) => a.bulan == kunciBulan(bulan) && a.batas > 0)
            .toList()
          ..sort(
            (a, b) =>
                (a.kategori?.index ?? -1).compareTo(b.kategori?.index ?? -1),
          );
    return [
      for (final a in daftar)
        PemakaianAnggaran(
          a,
          _transaksi.values
              .where(
                (t) =>
                    !t.masuk &&
                    _samaBulan(t.tanggal, bulan) &&
                    (a.kategori == null || t.kategori == a.kategori),
              )
              .fold(0, (n, t) => n + t.jumlah),
        ),
    ];
  }

  /// Null jika yang dilihat bukan bulan berjalan atau anggaran total belum
  /// diatur.
  JatahHarian? get jatahHarian {
    final total = pemakaianUntuk(null);
    if (!bulanIni || total == null) return null;
    final kini = _jam();
    final terpakaiHariIni = transaksiBulan(JenisTransaksi.pengeluaran)
        .where((t) => t.tanggal.day == kini.day)
        .fold(0, (n, t) => n + t.jumlah);
    final sisaHari = DateTime(kini.year, kini.month + 1, 0).day - kini.day + 1;
    final tersedia = total.sisa + terpakaiHariIni;
    return JatahHarian(
      jatah: tersedia <= 0 ? 0 : tersedia ~/ sisaHari,
      terpakai: terpakaiHariIni,
      sisaHari: sisaHari,
    );
  }

  /// True jika bulan lalu punya anggaran dan bulan yang dilihat belum.
  bool get bisaSalinAnggaran =>
      pemakaian.isEmpty && _pemakaian(_bulanSebelum).isNotEmpty;

  DateTime get _bulanSebelum => DateTime(_bulan.year, _bulan.month - 1);

  Future<void> salinAnggaran() => _bergiliran(() async {
    if (!bisaSalinAnggaran) return;
    for (final p in _pemakaian(_bulanSebelum)) {
      await _tulisAnggaran(p.anggaran.kategori, p.anggaran.batas, _bulan);
    }
    _selesaiTulis();
  });

  /// Mengatur anggaran pada [bulan]. [batas] nol menghapusnya.
  Future<void> aturAnggaran(Kategori? kategori, int batas) {
    final bulan = _bulan;
    return _bergiliran(() async {
      await _tulisAnggaran(kategori, batas, bulan);
      _selesaiTulis();
    });
  }

  Future<void> _tulisAnggaran(
    Kategori? kategori,
    int batas,
    DateTime bulan,
  ) async {
    final anggaran = Anggaran(
      bulan: kunciBulan(bulan),
      kategori: kategori,
      batas: batas,
      diperbaruiPada: _jam(),
    );
    await _penyimpanan.simpanAnggaran(_uid!, anggaran);
    _anggaran[anggaran.id] = anggaran;
  }

  // ---------- Perubahan transaksi ----------

  /// Menambah transaksi, atau mengubahnya jika [id] diisi. Hasilnya adalah
  /// anggaran yang baru saja terlampaui karena perubahan ini.
  Future<List<PemakaianAnggaran>> simpanTransaksi({
    String? id,
    required int jumlah,
    required Kategori kategori,
    required DateTime tanggal,
    String catatan = '',
    String mataUang = 'IDR',
    double? jumlahAsing,
    double? kurs,
  }) => _bergiliran(() async {
    final sebelum = {
      for (final p in _pemakaian(tanggal))
        if (p.terlampaui) p.anggaran.id,
    };
    final transaksi = Transaksi(
      id: id ?? _idBaru(),
      jumlah: jumlah,
      kategori: kategori,
      tanggal: DateTime(tanggal.year, tanggal.month, tanggal.day),
      catatan: catatan.trim(),
      mataUang: mataUang,
      jumlahAsing: jumlahAsing,
      kurs: kurs,
      diperbaruiPada: _jam(),
    );
    await _penyimpanan.simpanTransaksi(_uid!, transaksi);
    _transaksi[transaksi.id] = transaksi;
    _selesaiTulis();
    return [
      for (final p in _pemakaian(tanggal))
        if (p.terlampaui && !sebelum.contains(p.anggaran.id)) p,
    ];
  });

  Future<void> hapusTransaksi(String id) => _bergiliran(() async {
    if (!_transaksi.containsKey(id)) return;
    await _penyimpanan.hapusTransaksi(_uid!, id);
    _transaksi.remove(id);
    _selesaiTulis();
  });

  /// Membaca ulang isi penyimpanan, saat aplikasi dibuka dan setelah
  /// sinkronisasi.
  Future<void> muat() => _bergiliran(() async {
    try {
      final transaksi = await _penyimpanan.muatTransaksi(_uid!);
      final anggaran = await _penyimpanan.muatAnggaran(_uid);
      _transaksi
        ..clear()
        ..addEntries(transaksi.map((t) => MapEntry(t.id, t)));
      _anggaran
        ..clear()
        ..addEntries(anggaran.map((a) => MapEntry(a.id, a)));
      _siap = true;
      _gagalMuat = false;
    } catch (galat) {
      debugPrint('Data keuangan gagal dimuat: $galat');
      _gagalMuat = !_siap;
    }
    _beriTahu();
  });

  /// Menjalankan perubahan satu per satu, supaya dua ketukan cepat tidak saling
  /// menimpa. Perubahan yang gagal tidak menghentikan perubahan berikutnya.
  Future<T> _bergiliran<T>(Future<T> Function() aksi) {
    final hasil = _antrean.then((_) => aksi());
    _antrean = hasil.then((_) {}, onError: (_) {});
    return hasil;
  }

  void _selesaiTulis() {
    _beriTahu();
    if (!_dibuang) setelahTulis?.call();
  }

  // Penulisan bisa selesai setelah pengguna keluar dan state ini dibuang.
  void _beriTahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    super.dispose();
  }

  static final _acak = Random();

  // Waktu di depan membuat transaksi yang lebih baru punya ID lebih besar.
  static String _idBaru() =>
      '${DateTime.now().microsecondsSinceEpoch}_'
      '${_acak.nextInt(1 << 32).toRadixString(36)}';

  static DateTime _awalBulan(DateTime t) => DateTime(t.year, t.month);
  static bool _samaBulan(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;
}
