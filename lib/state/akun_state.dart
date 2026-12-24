import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/akun.dart';
import '../services/akun_sementara.dart';
import '../services/layanan_akun.dart';

/// State akun yang mengikuti perubahan dari [LayananAkun].
class AkunState extends ChangeNotifier {
  AkunState(this._layanan) {
    _langganan = _layanan.pantau().listen((akun) {
      _akun = akun;
      _siap = true;
      notifyListeners();
    });
  }

  final LayananAkun _layanan;
  late final StreamSubscription<Akun?> _langganan;
  Akun? _akun;
  bool _siap = false;

  Akun? get akun => _akun;

  /// False sampai status masuk selesai diperiksa saat aplikasi dibuka.
  bool get siap => _siap;

  /// True jika akun hanya ada di memori karena Firebase belum disambungkan.
  bool get modeCoba => _layanan is AkunSementara;

  Future<void> masuk(String email, String kataSandi) =>
      _layanan.masuk(email.trim(), kataSandi);

  Future<void> daftar(String email, String kataSandi) =>
      _layanan.daftar(email.trim(), kataSandi);

  Future<void> masukGoogle() => _layanan.masukGoogle();

  Future<void> masukGitHub() => _layanan.masukGitHub();

  Future<void> keluar() => _layanan.keluar();

  @override
  void dispose() {
    _langganan.cancel();
    super.dispose();
  }
}
