import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:take_wealth/models/transaksi.dart';
import 'package:take_wealth/services/kurs_api.dart';

import '../helpers/cache_kurs_sementara.dart';

void main() {
  test('kurs diambil dengan GET dari open.er-api.com', () async {
    late http.Request permintaan;
    final api = KursApi(
      MockClient((r) async {
        permintaan = r;
        return http.Response(jawabanKurs, 200);
      }),
    );
    final kurs = await api.ambil();
    expect(permintaan.method, 'GET');
    expect(permintaan.url, KursApi.alamat);
    expect(kurs.rupiahPerUnit['USD'], 16000);
    expect(kurs.rupiahPerUnit['SGD'], 12800);
    expect(kurs.keRupiah(2.5, 'SGD'), 32000);
    expect(
      kurs.diperbaruiPada,
      DateTime.fromMillisecondsSinceEpoch(1798000000000),
    );
  });

  test('jawaban kurs yang rusak menjadi pesan yang bisa ditampilkan', () async {
    final api = KursApi(
      MockClient((_) async => http.Response('bukan json', 200)),
    );
    await expectLater(api.ambil(), throwsA(isA<Exception>()));
  });

  test('kurs mata uang asing disimpan dalam rupiah dan jenisnya benar', () {
    final t = Transaksi(
      id: 't1',
      jumlah: 79840,
      kategori: Kategori.kuliah,
      tanggal: DateTime(2026, 12, 22),
      mataUang: 'USD',
      jumlahAsing: 4.99,
      kurs: 16000,
      diperbaruiPada: DateTime(2026, 12, 22),
    );
    expect(t.asing, isTrue);
    expect(t.masuk, isFalse);
    expect(t.jenis, JenisTransaksi.pengeluaran);
    expect(t.kurs, 16000);
  });
}
