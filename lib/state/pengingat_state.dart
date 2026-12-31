import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/layanan_notifikasi.dart';

/// Sakelar "Pengingat mencatat". Pilihannya disimpan di shared_preferences dan
/// berlaku untuk HP ini.
class PengingatState extends ChangeNotifier {
  /// [_layanan] null berarti Firebase belum disambungkan, dan [_uid] null
  /// berarti belum ada akun yang masuk.
  PengingatState(this._preferensi, this._layanan, this._uid) {
    final layanan = _layanan;
    if (layanan == null || _uid == null) return;
    _segarkan();
    _langganan = layanan.tokenBerganti.listen((_) => _segarkan());
  }

  static const _kunci = 'pengingat_mencatat';

  final SharedPreferences _preferensi;
  final LayananNotifikasi? _layanan;
  final String? _uid;
  StreamSubscription<void>? _langganan;
  bool _proses = false;
  bool _dibuang = false;

  bool get tersedia => _layanan != null;
  bool get aktif => tersedia && (_preferensi.getBool(_kunci) ?? false);

  /// True selama perubahan sakelar sedang dikirim ke Firebase.
  bool get proses => _proses;

  /// Menyalakan atau mematikan pengingat. Hasilnya pesan galat, atau null jika
  /// berhasil. Sakelar tidak berubah jika prosesnya gagal.
  Future<String?> atur(bool nilai) async {
    final layanan = _layanan;
    final uid = _uid;
    if (layanan == null || uid == null || _proses) return null;
    _proses = true;
    _beriTahu();
    try {
      if (nilai) {
        if (!await layanan.mintaIzin()) {
          return 'Izin notifikasi ditolak. Nyalakan lewat pengaturan HP.';
        }
        await layanan.daftarkan(uid);
      } else {
        await layanan.batalkan(uid);
      }
      await _preferensi.setBool(_kunci, nilai);
      return null;
    } on GalatNotifikasi catch (galat) {
      return galat.pesan;
    } catch (galat) {
      debugPrint('Pengingat gagal diatur: $galat');
      return 'Pengingat gagal diatur. Coba lagi nanti.';
    } finally {
      _proses = false;
      _beriTahu();
    }
  }

  /// Menyimpan token terbaru untuk akun yang sedang masuk. Kegagalannya tidak
  /// ditampilkan, karena dicoba lagi saat aplikasi dibuka berikutnya.
  Future<void> _segarkan() async {
    if (!aktif) return;
    try {
      await _layanan!.daftarkan(_uid!);
    } catch (galat) {
      debugPrint('Token gagal diperbarui: $galat');
    }
  }

  void _beriTahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    _langganan?.cancel();
    super.dispose();
  }
}
