import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/anggaran.dart';
import '../models/transaksi.dart';
import '../services/layanan_cloud.dart';
import '../storage/penyimpanan_keuangan.dart';
import 'keuangan_state.dart';

/// Menyamakan data di HP dengan Firestore: draf dikirim, dan perubahan dari HP
/// lain diterapkan ke SQLite.
class SinkronState extends ChangeNotifier {
  /// [cloud] null berarti Firebase belum disambungkan, sehingga semua perubahan
  /// tetap menjadi draf. [online] mengirim kejadian setiap kali HP terhubung.
  SinkronState(
    this._penyimpanan,
    this._cloud,
    this._uid,
    this._keuangan, {
    Stream<void>? online,
  }) {
    final cloud = _cloud;
    if (_uid == null) return;
    _keuangan.setelahTulis = sinkronkan;
    if (cloud != null) {
      _langganan.addAll([
        cloud.pantauTransaksi(_uid).listen((data) {
          _transaksiCloud = data;
          sinkronkan();
        }, onError: _catatGalat),
        cloud.pantauAnggaran(_uid).listen((data) {
          _anggaranCloud = data;
          sinkronkan();
        }, onError: _catatGalat),
        ?online?.listen((_) => sinkronkan()),
      ]);
    }
    sinkronkan();
  }

  final PenyimpananKeuangan _penyimpanan;
  final LayananCloud? _cloud;
  final String? _uid;
  final KeuanganState _keuangan;
  final List<StreamSubscription<void>> _langganan = [];

  // Hanya data cloud terbaru yang perlu diterapkan.
  List<Transaksi>? _transaksiCloud;
  List<Anggaran>? _anggaranCloud;

  int _jumlahDraf = 0;
  bool _berjalan = false;
  bool _ulangi = false;
  bool _dibuang = false;
  String? _galat;
  DateTime? _terakhir;

  /// False jika Firebase belum disambungkan.
  bool get tersedia => _cloud != null;
  int get jumlahDraf => _jumlahDraf;
  bool get berjalan => _berjalan;
  String? get galat => _galat;

  /// Waktu terakhir semua draf berhasil terkirim.
  DateTime? get terakhir => _terakhir;

  /// Menerapkan data cloud, lalu mengirim draf yang tersisa. Panggilan yang datang saat
  /// proses masih berjalan digabung menjadi satu putaran berikutnya.
  Future<void> sinkronkan() async {
    if (_berjalan) {
      _ulangi = true;
      return;
    }
    _berjalan = true;
    _beriTahu();
    try {
      do {
        _ulangi = false;
        await _satuPutaran();
      } while (_ulangi && !_dibuang);
    } on GalatCloud catch (e) {
      _galat = e.pesan;
    } catch (galat) {
      debugPrint('Sinkronisasi gagal: $galat');
      _galat = 'Sinkronisasi gagal. Coba lagi nanti.';
    }
    _berjalan = false;
    _beriTahu();
  }

  Future<void> _satuPutaran() async {
    final uid = _uid!;
    final cloud = _cloud;
    if (cloud == null) {
      _hitung(await _penyimpanan.ambilDraf(uid));
      return;
    }

    var berubah = false;
    try {
      // Diterapkan sebelum pengiriman, supaya data yang baru terkirim tidak
      // dianggap hilang oleh salinan cloud yang lebih lama.
      if (_transaksiCloud case final data?) {
        _transaksiCloud = null;
        await _penyimpanan.terapkanTransaksi(uid, data);
        berubah = true;
      }
      if (_anggaranCloud case final data?) {
        _anggaranCloud = null;
        await _penyimpanan.terapkanAnggaran(uid, data);
        berubah = true;
      }
      // Draf diambil setelah data cloud diterapkan, supaya draf yang sudah
      // kalah baru dari cloud tidak ikut terkirim. Draf yang ditolak cloud
      // diganti saat versi terbarunya diterima dari Firestore.
      final draf = await _penyimpanan.ambilDraf(uid);
      for (final t in draf.transaksi) {
        if (!await cloud.simpanTransaksi(uid, t)) continue;
        await _penyimpanan.tandaiTransaksi(uid, t);
        berubah = true;
      }
      for (final MapEntry(key: id, value: waktu) in draf.dihapus.entries) {
        if (!await cloud.hapusTransaksi(uid, id, waktu)) continue;
        await _penyimpanan.tandaiTerhapus(uid, id);
        berubah = true;
      }
      for (final a in draf.anggaran) {
        if (!await cloud.simpanAnggaran(uid, a)) continue;
        await _penyimpanan.tandaiAnggaran(uid, a);
        berubah = true;
      }
      _galat = null;
      _terakhir = DateTime.now();
    } finally {
      // Draf yang sempat terkirim tetap dihitung walaupun sisanya gagal.
      _hitung(await _penyimpanan.ambilDraf(uid));
      if (berubah && !_dibuang) await _keuangan.muat();
    }
  }

  void _hitung(Draf draf) => _jumlahDraf =
      draf.transaksi.length + draf.dihapus.length + draf.anggaran.length;

  void _catatGalat(Object galat) {
    _galat = galat is GalatCloud ? galat.pesan : 'Sinkronisasi gagal.';
    _beriTahu();
  }

  void _beriTahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    for (final l in _langganan) {
      l.cancel();
    }
    super.dispose();
  }
}
