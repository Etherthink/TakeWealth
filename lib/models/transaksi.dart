import 'package:material_ui/material_ui.dart';

import '../format.dart';

enum JenisTransaksi {
  pengeluaran('Pengeluaran'),
  pemasukan('Pemasukan');

  const JenisTransaksi(this.label);
  final String label;
}

/// Kategori bawaan. Nama enum disimpan di SQLite dan Firestore, jadi jangan
/// diganti setelah aplikasi dipakai.
enum Kategori {
  makan('Makan dan minum', Icons.restaurant_outlined),
  transport('Transportasi', Icons.directions_bus_outlined),
  kos('Kos dan listrik', Icons.home_work_outlined),
  kuliah('Kebutuhan kuliah', Icons.school_outlined),
  pulsa('Pulsa dan internet', Icons.wifi),
  hiburan('Hiburan', Icons.movie_outlined),
  kesehatan('Kesehatan', Icons.medical_services_outlined),
  lainKeluar('Lainnya', Icons.more_horiz),
  kiriman(
    'Kiriman orang tua',
    Icons.family_restroom,
    jenis: JenisTransaksi.pemasukan,
  ),
  beasiswa(
    'Beasiswa',
    Icons.workspace_premium_outlined,
    jenis: JenisTransaksi.pemasukan,
  ),
  gaji('Gaji dan usaha', Icons.work_outline, jenis: JenisTransaksi.pemasukan),
  lainMasuk('Lainnya', Icons.add_card, jenis: JenisTransaksi.pemasukan);

  const Kategori(
    this.label,
    this.ikon, {
    this.jenis = JenisTransaksi.pengeluaran,
  });

  final String label;
  final IconData ikon;
  final JenisTransaksi jenis;

  static List<Kategori> untuk(JenisTransaksi jenis) =>
      values.where((k) => k.jenis == jenis).toList();
}

/// Satu catatan uang masuk atau keluar. [jumlah] selalu dalam rupiah; untuk
/// transaksi mata uang asing, jumlah asli dan kursnya ikut disimpan.
class Transaksi {
  const Transaksi({
    required this.id,
    required this.jumlah,
    required this.kategori,
    required this.tanggal,
    this.catatan = '',
    this.mataUang = 'IDR',
    this.jumlahAsing,
    this.kurs,
    required this.diperbaruiPada,
    this.tersinkron = false,
  });

  final String id;
  final int jumlah;
  final Kategori kategori;
  final DateTime tanggal;
  final String catatan;
  final String mataUang;
  final double? jumlahAsing;

  /// Nilai satu unit [mataUang] dalam rupiah saat transaksi dicatat.
  final double? kurs;

  /// Penentu versi terbaru saat data yang sama diubah di dua HP.
  final DateTime diperbaruiPada;

  /// False berarti masih draf di HP dan belum terkirim ke Firestore.
  final bool tersinkron;

  JenisTransaksi get jenis => kategori.jenis;
  bool get masuk => jenis == JenisTransaksi.pemasukan;
  bool get asing => mataUang != 'IDR';

  /// Membaca baris SQLite atau dokumen Firestore, karena kuncinya sama.
  factory Transaksi.fromMap(Map<String, Object?> data) => Transaksi(
    id: data['id'] as String,
    jumlah: (data['jumlah'] as num).toInt(),
    kategori: Kategori.values.byName(data['kategori'] as String),
    tanggal: DateTime.parse(data['tanggal'] as String),
    catatan: data['catatan'] as String? ?? '',
    mataUang: data['mata_uang'] as String? ?? 'IDR',
    jumlahAsing: (data['jumlah_asing'] as num?)?.toDouble(),
    kurs: (data['kurs'] as num?)?.toDouble(),
    diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(
      (data['diperbarui_pada'] as num).toInt(),
    ),
    tersinkron: data['sinkron'] == 'tersinkron',
  );

  /// Kolom `uid` dan `sinkron` diisi oleh lapisan penyimpanan.
  Map<String, Object?> toMap() => {
    'id': id,
    'jumlah': jumlah,
    'jenis': jenis.name,
    'kategori': kategori.name,
    'tanggal': kunciTanggal(tanggal),
    'catatan': catatan,
    'mata_uang': mataUang,
    'jumlah_asing': jumlahAsing,
    'kurs': kurs,
    'diperbarui_pada': diperbaruiPada.millisecondsSinceEpoch,
  };
}
