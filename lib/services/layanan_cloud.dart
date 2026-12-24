import '../models/anggaran.dart';
import '../models/transaksi.dart';

/// Penyimpanan data pengguna di cloud. State dan halaman hanya mengenal kelas
/// ini, sehingga test bisa berjalan tanpa Firebase.
abstract interface class LayananCloud {
  /// Isi cloud secara realtime.
  Stream<List<Transaksi>> pantauTransaksi(String uid);
  Stream<List<Anggaran>> pantauAnggaran(String uid);

  Future<void> simpanTransaksi(String uid, Transaksi transaksi);
  Future<void> hapusTransaksi(String uid, String id);
  Future<void> simpanAnggaran(String uid, Anggaran anggaran);
}

/// Kegagalan cloud dengan pesan yang siap ditampilkan ke pengguna.
class GalatCloud implements Exception {
  const GalatCloud(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}
