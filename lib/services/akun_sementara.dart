import 'dart:async';

import '../models/akun.dart';
import 'layanan_akun.dart';

/// Akun di memori untuk mode coba dan test. Semua akun hilang saat aplikasi
/// ditutup, jadi jangan dipakai untuk rilis.
class AkunSementara implements LayananAkun {
  AkunSementara({Akun? awal}) : _aktif = awal;

  final Map<String, String> _kataSandi = {};
  final _perubahan = StreamController<Akun?>.broadcast();
  Akun? _aktif;

  @override
  Stream<Akun?> pantau() => Stream.multi((penerima) {
    penerima.add(_aktif);
    final langganan = _perubahan.stream.listen(penerima.add);
    penerima.onCancel = langganan.cancel;
  });

  @override
  Future<void> masuk(String email, String kataSandi) async {
    final kunci = email.toLowerCase();
    if (!_kataSandi.containsKey(kunci) || _kataSandi[kunci] != kataSandi) {
      throw const GalatAkun('Email atau kata sandi salah.');
    }
    _ubah(Akun(uid: kunci, email: kunci));
  }

  @override
  Future<void> daftar(String email, String kataSandi) async {
    final kunci = email.toLowerCase();
    if (_kataSandi.containsKey(kunci)) {
      throw const GalatAkun('Email ini sudah terdaftar. Silakan masuk.');
    }
    _kataSandi[kunci] = kataSandi;
    _ubah(Akun(uid: kunci, email: kunci));
  }

  @override
  Future<void> masukGoogle() async => throw const GalatAkun(
    'Login Google hanya tersedia setelah Firebase disambungkan.',
  );

  @override
  Future<void> masukGitHub() async => throw const GalatAkun(
    'Login GitHub hanya tersedia setelah Firebase disambungkan.',
  );

  @override
  Future<void> keluar() async => _ubah(null);

  void _ubah(Akun? akun) {
    _aktif = akun;
    _perubahan.add(akun);
  }
}
