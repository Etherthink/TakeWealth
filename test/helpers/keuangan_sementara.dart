import 'package:take_wealth/models/anggaran.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/storage/penyimpanan_keuangan.dart';

/// Penyimpanan di memori. [gagal] meniru memori HP yang penuh.
class KeuanganSementara implements PenyimpananKeuangan {
  bool gagal = false;
  final Map<String, Transaksi> _transaksi = {};
  final Map<String, Anggaran> _anggaran = {};
  final Set<String> _drafTransaksi = {};
  final Set<String> _drafAnggaran = {};
  final Map<String, DateTime> _dihapus = {};

  void _periksa() {
    if (gagal) throw Exception('uji');
  }

  Iterable<T> _milik<T>(String uid, Map<String, T> data) => [
    for (final e in data.entries)
      if (e.key.startsWith('$uid/')) e.value,
  ];

  @override
  Future<List<Transaksi>> muatTransaksi(String uid) async {
    _periksa();
    return _milik(uid, _transaksi).toList();
  }

  @override
  Future<List<Anggaran>> muatAnggaran(String uid) async =>
      _milik(uid, _anggaran).where((a) => a.batas > 0).toList();

  @override
  Future<void> simpanTransaksi(String uid, Transaksi t) async {
    _periksa();
    _transaksi['$uid/${t.id}'] = Transaksi.fromMap(t.toMap());
    _drafTransaksi.add('$uid/${t.id}');
  }

  @override
  Future<void> hapusTransaksi(String uid, String id) async {
    _periksa();
    _transaksi.remove('$uid/$id');
    _drafTransaksi.remove('$uid/$id');
    _dihapus['$uid/$id'] = DateTime.now();
  }

  @override
  Future<void> simpanAnggaran(String uid, Anggaran a) async {
    _periksa();
    _anggaran['$uid/${a.id}'] = a;
    _drafAnggaran.add('$uid/${a.id}');
  }

  @override
  Future<Draf> ambilDraf(String uid) async => (
    transaksi: [
      for (final k in _drafTransaksi)
        if (k.startsWith('$uid/')) _transaksi[k]!,
    ],
    dihapus: {
      for (final MapEntry(key: k, :value) in _dihapus.entries)
        if (k.startsWith('$uid/')) k.substring(uid.length + 1): value,
    },
    anggaran: [
      for (final k in _drafAnggaran)
        if (k.startsWith('$uid/')) _anggaran[k]!,
    ],
  );

  @override
  Future<void> tandaiTransaksi(String uid, Transaksi terkirim) async {
    final kunci = '$uid/${terkirim.id}';
    if (_transaksi[kunci]?.diperbaruiPada != terkirim.diperbaruiPada) return;
    _drafTransaksi.remove(kunci);
    _transaksi[kunci] = _tersinkron(terkirim);
  }

  @override
  Future<void> tandaiAnggaran(String uid, Anggaran terkirim) async =>
      _drafAnggaran.remove('$uid/${terkirim.id}');

  @override
  Future<void> tandaiTerhapus(String uid, String id) async =>
      _dihapus.remove('$uid/$id');

  // Aturan penggabungan yang lengkap diuji pada KeuanganSqlite.
  @override
  Future<void> terapkanTransaksi(String uid, List<Transaksi> cloud) async {
    _transaksi.removeWhere(
      (k, _) => k.startsWith('$uid/') && !_drafTransaksi.contains(k),
    );
    for (final t in cloud) {
      final kunci = '$uid/${t.id}';
      if (_drafTransaksi.contains(kunci) || _dihapus.containsKey(kunci)) {
        continue;
      }
      _transaksi[kunci] = _tersinkron(t);
    }
  }

  @override
  Future<void> terapkanAnggaran(String uid, List<Anggaran> cloud) async {
    _anggaran.removeWhere(
      (k, _) => k.startsWith('$uid/') && !_drafAnggaran.contains(k),
    );
    for (final a in cloud) {
      _anggaran.putIfAbsent('$uid/${a.id}', () => a);
    }
  }

  Transaksi _tersinkron(Transaksi t) =>
      Transaksi.fromMap({...t.toMap(), 'sinkron': 'tersinkron'});
}
