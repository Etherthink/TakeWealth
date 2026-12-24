import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferensi pengguna, disimpan di shared_preferences supaya tetap sama saat
/// aplikasi dibuka lagi.
class TampilanState extends ChangeNotifier {
  TampilanState(this._preferensi);

  static const _kunciModeGelap = 'mode_gelap';
  static const _kunciSembunyikanSaldo = 'sembunyikan_saldo';
  static const _kunciMataUang = 'mata_uang_terakhir';

  final SharedPreferences _preferensi;

  bool get modeGelap => _preferensi.getBool(_kunciModeGelap) ?? false;

  /// Jika true, jumlah uang di Beranda ditutup.
  bool get sembunyikanSaldo =>
      _preferensi.getBool(_kunciSembunyikanSaldo) ?? false;

  /// Mata uang asing yang terakhir dipilih di halaman Kurs.
  String get mataUang => _preferensi.getString(_kunciMataUang) ?? 'USD';

  void aturMataUang(String kode) {
    _preferensi.setString(_kunciMataUang, kode);
    notifyListeners();
  }

  void aturModeGelap(bool nilai) => _atur(_kunciModeGelap, nilai);

  void aturSembunyikanSaldo(bool nilai) => _atur(_kunciSembunyikanSaldo, nilai);

  // setBool langsung mengubah nilai di memori, jadi tampilan tidak perlu
  // menunggu penulisan ke HP selesai.
  void _atur(String kunci, bool nilai) {
    _preferensi.setBool(kunci, nilai);
    notifyListeners();
  }
}
