import 'package:flutter/services.dart';

const namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Memberi titik setiap tiga angka: 1500000 menjadi `1.500.000`.
String ribuan(int nilai) {
  final angka = nilai.abs().toString();
  final hasil = StringBuffer(nilai < 0 ? '-' : '');
  for (var i = 0; i < angka.length; i++) {
    if (i > 0 && (angka.length - i) % 3 == 0) hasil.write('.');
    hasil.write(angka[i]);
  }
  return hasil.toString();
}

String rupiah(int nilai) =>
    nilai < 0 ? '-Rp${ribuan(-nilai)}' : 'Rp${ribuan(nilai)}';

/// `2026-12`, dipakai sebagai kunci anggaran per bulan.
String kunciBulan(DateTime tanggal) =>
    '${tanggal.year}-${'${tanggal.month}'.padLeft(2, '0')}';

/// `2026-12-23`, supaya tanggal tidak bergeser karena zona waktu.
String kunciTanggal(DateTime tanggal) =>
    '${kunciBulan(tanggal)}-${'${tanggal.day}'.padLeft(2, '0')}';

String teksBulan(DateTime tanggal) =>
    '${namaBulan[tanggal.month - 1]} ${tanggal.year}';

String teksTanggal(DateTime tanggal) => '${tanggal.day} ${teksBulan(tanggal)}';

String teksJam(DateTime waktu) =>
    '${'${waktu.hour}'.padLeft(2, '0')}.${'${waktu.minute}'.padLeft(2, '0')}';

/// Memberi titik pemisah ribuan selama jumlah rupiah diketik.
class FormatRibuan extends TextInputFormatter {
  /// Cukup untuk ratusan miliar rupiah.
  static const maksimalDigit = 12;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final angka = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (angka.isEmpty) return TextEditingValue.empty;
    if (angka.length > maksimalDigit) return oldValue;
    final teks = ribuan(int.parse(angka));
    return TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
  }
}

/// Membaca hasil [FormatRibuan]. Null jika kosong.
int? bacaRibuan(String teks) => int.tryParse(teks.replaceAll('.', ''));

/// Membaca jumlah mata uang asing seperti `12,50` atau `12.50`. Tulisan yang
/// bisa bermakna ganda, misalnya `1.000`, ditolak.
double? bacaDesimal(String teks) {
  final rapi = teks.trim();
  if (!RegExp(r'^\d{1,9}([.,]\d{1,2})?$').hasMatch(rapi)) return null;
  return double.parse(rapi.replaceAll(',', '.'));
}

/// Menulis jumlah asing tanpa nol yang tidak perlu: 12.5 menjadi `12,50`.
String teksDesimal(double nilai) => nilai == nilai.roundToDouble()
    ? '${nilai.round()}'
    : nilai.toStringAsFixed(2).replaceAll('.', ',');
