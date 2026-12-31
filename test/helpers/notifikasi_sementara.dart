import 'dart:async';

import 'package:take_wealth/services/layanan_notifikasi.dart';

/// Pengganti FCM di memori.
class NotifikasiSementara implements LayananNotifikasi {
  bool izin = true;
  bool offline = false;

  /// Akun yang tokennya sedang tersimpan.
  final Set<String> terdaftar = {};
  int jumlahDaftar = 0;

  final pesan = StreamController<PesanNotifikasi>.broadcast();
  final ketukan = StreamController<void>.broadcast();
  final tokenBaru = StreamController<void>.broadcast();

  void _periksa() {
    if (offline) throw const GalatNotifikasi('Periksa internet.');
  }

  @override
  Stream<PesanNotifikasi> get pesanMasuk => pesan.stream;

  @override
  Stream<void> get diketuk => ketukan.stream;

  @override
  Stream<void> get tokenBerganti => tokenBaru.stream;

  @override
  Future<bool> mintaIzin() async => izin;

  @override
  Future<void> daftarkan(String uid) async {
    _periksa();
    terdaftar.add(uid);
    jumlahDaftar++;
  }

  @override
  Future<void> batalkan(String uid) async {
    _periksa();
    terdaftar.remove(uid);
  }
}
