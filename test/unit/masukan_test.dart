import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:take_wealth/models/masukan.dart';
import 'package:take_wealth/services/masukan_api.dart';

void main() {
  test('masukan dikirim dengan POST dan nomornya dibaca', () async {
    late http.Request permintaan;
    final api = MasukanApi(
      MockClient((r) async {
        permintaan = r;
        final isi = jsonDecode(r.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({...isi, 'id': 101}), 201);
      }),
    );
    final hasil = await api.kirim(const Masukan(judul: 'Ide', isi: 'Grafik'));
    expect(permintaan.method, 'POST');
    expect(permintaan.url, MasukanApi.alamat);
    expect(hasil.id, 101);
    expect(hasil.judul, 'Ide');
    expect(hasil.isi, 'Grafik');
  });
}
