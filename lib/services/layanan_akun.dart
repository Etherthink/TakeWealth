import '../models/akun.dart';

/// Operasi akun yang dibutuhkan aplikasi. Halaman dan state hanya mengenal
/// kelas ini, sehingga penyedia login bisa diganti tanpa mengubah tampilan.
abstract interface class LayananAkun {
  /// Mengirim akun yang sedang masuk, atau null jika belum masuk.
  Stream<Akun?> pantau();

  Future<void> masuk(String email, String kataSandi);
  Future<void> daftar(String email, String kataSandi);
  Future<void> masukGoogle();
  Future<void> masukGitHub();
  Future<void> keluar();
}

/// Kegagalan akun dengan pesan yang siap ditampilkan ke pengguna.
class GalatAkun implements Exception {
  const GalatAkun(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}
