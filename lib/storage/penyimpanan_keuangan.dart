import '../models/anggaran.dart';
import '../models/transaksi.dart';

/// Perubahan di HP yang belum terkirim ke Firestore. [dihapus] berisi ID
/// transaksi dan waktu penghapusannya.
typedef Draf = ({
  List<Transaksi> transaksi,
  Map<String, DateTime> dihapus,
  List<Anggaran> anggaran,
});

/// Tempat menyimpan transaksi dan anggaran setiap akun di HP. State hanya
/// mengenal kelas ini, sehingga test bisa berjalan tanpa database.
abstract interface class PenyimpananKeuangan {
  Future<List<Transaksi>> muatTransaksi(String uid);
  Future<List<Anggaran>> muatAnggaran(String uid);

  /// Menambah atau menimpa transaksi, lalu menandainya sebagai draf.
  Future<void> simpanTransaksi(String uid, Transaksi transaksi);
  Future<void> hapusTransaksi(String uid, String id);
  Future<void> simpanAnggaran(String uid, Anggaran anggaran);

  Future<Draf> ambilDraf(String uid);

  /// Mencatat bahwa draf sudah terkirim. Draf yang diubah lagi selama
  /// pengiriman tetap menjadi draf.
  Future<void> tandaiTransaksi(String uid, Transaksi terkirim);
  Future<void> tandaiAnggaran(String uid, Anggaran terkirim);
  Future<void> tandaiTerhapus(String uid, String id);

  /// Menyamakan isi HP dengan Firestore. Draf yang lebih baru dipertahankan.
  Future<void> terapkanTransaksi(String uid, List<Transaksi> cloud);
  Future<void> terapkanAnggaran(String uid, List<Anggaran> cloud);
}
