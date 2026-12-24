import 'dart:async';

import 'package:take_wealth/models/anggaran.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/services/layanan_cloud.dart';

/// Pengganti Firestore di memori. [offline] meniru HP tanpa internet.
class CloudSementara implements LayananCloud {
  bool offline = false;
  final Map<String, Transaksi> transaksi = {};
  final Map<String, Anggaran> anggaran = {};
  final _perubahan = StreamController<void>.broadcast();

  void _periksa() {
    if (offline) throw const GalatCloud('Belum terhubung ke internet.');
  }

  /// Memberi tahu pendengar, seperti saat data berubah dari HP lain.
  void kabarkan() => _perubahan.add(null);

  Stream<List<T>> _pantau<T>(Map<String, T> data) => Stream.multi((penerima) {
    void kirim() {
      if (!offline) penerima.add(data.values.toList());
    }

    kirim();
    final langganan = _perubahan.stream.listen((_) => kirim());
    penerima.onCancel = langganan.cancel;
  });

  @override
  Stream<List<Transaksi>> pantauTransaksi(String uid) => _pantau(transaksi);

  @override
  Stream<List<Anggaran>> pantauAnggaran(String uid) => _pantau(anggaran);

  @override
  Future<void> simpanTransaksi(String uid, Transaksi t) async {
    _periksa();
    transaksi[t.id] = t;
    kabarkan();
  }

  @override
  Future<void> hapusTransaksi(String uid, String id) async {
    _periksa();
    transaksi.remove(id);
    kabarkan();
  }

  @override
  Future<void> simpanAnggaran(String uid, Anggaran a) async {
    _periksa();
    anggaran[a.id] = a;
    kabarkan();
  }
}
