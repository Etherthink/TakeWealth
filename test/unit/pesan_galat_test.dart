import 'package:flutter_test/flutter_test.dart';
import 'package:take_wealth/services/akun_firebase.dart';

void main() {
  test('email tidak terdaftar dan sandi salah memberi pesan yang sama', () {
    expect(pesanGalat('user-not-found'), pesanGalat('wrong-password'));
    expect(pesanGalat('invalid-credential'), pesanGalat('wrong-password'));
  });

  test('kode yang tidak dikenal tetap disebutkan', () {
    expect(pesanGalat('kode-baru'), contains('kode-baru'));
  });
}
