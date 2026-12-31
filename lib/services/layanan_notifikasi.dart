/// Isi notifikasi yang diterima saat aplikasi sedang terbuka.
typedef PesanNotifikasi = ({String judul, String isi});

/// Notifikasi pengingat. State dan halaman hanya mengenal kelas ini, sehingga
/// test bisa berjalan tanpa Firebase.
abstract interface class LayananNotifikasi {
  /// Notifikasi yang datang saat aplikasi sedang terbuka (foreground).
  Stream<PesanNotifikasi> get pesanMasuk;

  /// Kejadian saat pengguna mengetuk notifikasi, baik dari latar belakang
  /// maupun dari keadaan aplikasi tertutup (terminated).
  Stream<void> get diketuk;

  /// Token baru untuk HP ini, karena FCM bisa menggantinya sewaktu-waktu.
  Stream<void> get tokenBerganti;

  /// Meminta izin notifikasi. False jika pengguna menolak.
  Future<bool> mintaIzin();

  /// Mendaftarkan HP ini sebagai penerima pengingat, lalu menyimpan tokennya.
  Future<void> daftarkan(String uid);

  /// Berhenti menerima pengingat dan menghapus token yang tersimpan.
  Future<void> batalkan(String uid);
}

/// Kegagalan notifikasi dengan pesan yang siap ditampilkan ke pengguna.
class GalatNotifikasi implements Exception {
  const GalatNotifikasi(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}
