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

  bool _kalahBaru(DateTime? cloud, DateTime hp) =>
      cloud != null && cloud.isAfter(hp);

  @override
  Future<bool> simpanTransaksi(String uid, Transaksi t) async {
    _periksa();
    if (_kalahBaru(transaksi[t.id]?.diperbaruiPada, t.diperbaruiPada)) {
      return false;
    }
    transaksi[t.id] = t;
    kabarkan();
    return true;
  }

  @override
  Future<bool> hapusTransaksi(
    String uid,
    String id,
    DateTime dihapusPada,
  ) async {
    _periksa();
    if (_kalahBaru(transaksi[id]?.diperbaruiPada, dihapusPada)) return false;
    transaksi.remove(id);
    kabarkan();
    return true;
  }

  @override
  Future<bool> simpanAnggaran(String uid, Anggaran a) async {
    _periksa();
    if (_kalahBaru(anggaran[a.id]?.diperbaruiPada, a.diperbaruiPada)) {
      return false;
    }
    anggaran[a.id] = a;
    kabarkan();
    return true;
  }
}
