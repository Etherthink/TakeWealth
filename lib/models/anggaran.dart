import 'transaksi.dart';

/// Batas pengeluaran satu bulan, untuk satu kategori atau untuk semuanya.
class Anggaran {
  const Anggaran({
    required this.bulan,
    this.kategori,
    required this.batas,
    required this.diperbaruiPada,
  });

  /// Bulan dalam bentuk `2026-12`.
  final String bulan;

  /// Null berarti anggaran total sebulan.
  final Kategori? kategori;

  /// Nol berarti anggarannya dihapus.
  final int batas;
  final DateTime diperbaruiPada;

  /// ID dokumen di Firestore, misalnya `2026-12_makan`.
  String get id => '${bulan}_${kategori?.name ?? 'total'}';
  String get label => kategori?.label ?? 'Total sebulan';

  factory Anggaran.fromMap(Map<String, Object?> data) => Anggaran(
    bulan: data['bulan'] as String,
    kategori: data['kategori'] == 'total'
        ? null
        : Kategori.values.byName(data['kategori'] as String),
    batas: (data['batas'] as num).toInt(),
    diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(
      (data['diperbarui_pada'] as num).toInt(),
    ),
  );

  Map<String, Object?> toMap() => {
    'bulan': bulan,
    'kategori': kategori?.name ?? 'total',
    'batas': batas,
    'diperbarui_pada': diperbaruiPada.millisecondsSinceEpoch,
  };
}

/// Anggaran beserta jumlah yang sudah dibelanjakan.
class PemakaianAnggaran {
  const PemakaianAnggaran(this.anggaran, this.terpakai);

  final Anggaran anggaran;
  final int terpakai;

  int get sisa => anggaran.batas - terpakai;
  double get bagian => terpakai / anggaran.batas;
  bool get terlampaui => terpakai > anggaran.batas;

  /// Sudah memakai sedikitnya 80 persen, tetapi belum melewati batas.
  bool get hampirHabis => !terlampaui && bagian >= 0.8;
}

/// Uang yang aman dibelanjakan hari ini supaya anggaran total cukup sampai
/// akhir bulan.
class JatahHarian {
  const JatahHarian({
    required this.jatah,
    required this.terpakai,
    required this.sisaHari,
  });

  final int jatah;

  /// Pengeluaran yang dicatat hari ini.
  final int terpakai;

  /// Sisa hari di bulan ini, termasuk hari ini.
  final int sisaHari;

  int get sisa => jatah - terpakai;
}
