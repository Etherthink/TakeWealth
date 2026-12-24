import 'package:flutter_test/flutter_test.dart';
import 'package:take_wealth/format.dart';

void main() {
  test('rupiah memakai titik setiap tiga angka', () {
    expect(rupiah(0), 'Rp0');
    expect(rupiah(999), 'Rp999');
    expect(rupiah(1500000), 'Rp1.500.000');
    expect(rupiah(-25000), '-Rp25.000');
  });

  test('titik ribuan mengikuti ketikan dan bisa dibaca kembali', () {
    TextEditingValue ketik(String teks) => FormatRibuan().formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: teks),
    );
    expect(ketik('1500').text, '1.500');
    expect(ketik('1.5000').text, '15.000');
    expect(ketik('abc').text, '');
    expect(bacaRibuan('1.500.000'), 1500000);
    expect(bacaRibuan(''), isNull);
  });

  test('desimal menerima koma atau titik, dan menolak yang rancu', () {
    expect(bacaDesimal('12,50'), 12.5);
    expect(bacaDesimal('12.5'), 12.5);
    expect(bacaDesimal('1.000'), isNull);
    expect(bacaDesimal('-5'), isNull);
    expect(bacaDesimal(''), isNull);
  });
}
