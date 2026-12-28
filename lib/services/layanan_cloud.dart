import '../models/anggaran.dart';
import '../models/transaksi.dart';

/// Penyimpanan data pengguna di cloud. State dan halaman hanya mengenal kelas
/// ini, sehingga test bisa berjalan tanpa Firebase.
abstract interface class LayananCloud {
  /// Isi cloud secara realtime.
  Stream<List<Transaksi>> pantauTransaksi(String uid);
  Stream<List<Anggaran>> pantauAnggaran(String uid);

  /// Menulis ke cloud, kecuali cloud sudah punya versi yang lebih baru dari HP
  /// lain. Hasilnya false jika versi cloud yang dipertahankan.
  Future<bool> simpanTransaksi(String uid, Transaksi transaksi);
  Future<bool> hapusTransaksi(String uid, String id, DateTime dihapusPada);
  Future<bool> simpanAnggaran(String uid, Anggaran anggaran);
}

/// Kegagalan cloud dengan pesan yang siap ditampilkan ke pengguna.
class GalatCloud implements Exception {
  const GalatCloud(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}
