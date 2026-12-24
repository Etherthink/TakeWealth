import 'package:flutter_test/flutter_test.dart';
import 'package:take_wealth/models/transaksi.dart';

void main() {
  test('toMap dan fromMap mempertahankan data transaksi', () {
    final asli = Transaksi(
      id: '1',
      jumlah: 160000,
      kategori: Kategori.kuliah,
      tanggal: DateTime(2026, 12, 3),
      catatan: 'Langganan jurnal',
      mataUang: 'USD',
      jumlahAsing: 10,
      kurs: 16000,
      diperbaruiPada: DateTime(2026, 12, 3, 8),
    );
    final hasil = Transaksi.fromMap(asli.toMap());
    expect(hasil.toMap(), asli.toMap());
    expect(hasil.tanggal, DateTime(2026, 12, 3));
    expect(hasil.masuk, isFalse);
    expect(hasil.asing, isTrue);
  });

  test('setiap kategori hanya muncul pada jenisnya', () {
    expect(Kategori.untuk(JenisTransaksi.pemasukan), contains(Kategori.gaji));
    expect(
      Kategori.untuk(JenisTransaksi.pengeluaran),
      isNot(contains(Kategori.gaji)),
    );
  });
}
