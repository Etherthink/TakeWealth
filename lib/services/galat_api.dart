import 'dart:async';

import 'package:http/http.dart' as http;

/// Kegagalan API dengan pesan yang siap ditampilkan ke pengguna.
class GalatApi implements Exception {
  const GalatApi(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}

const batasWaktuApi = Duration(seconds: 10);

/// Menjalankan satu request dengan batas waktu, lalu mengubah semua jenis
/// kegagalan menjadi [GalatApi].
Future<T> panggilApi<T>(
  Future<http.Response> Function() request,
  T Function(String isi) baca, {
  int kodeBerhasil = 200,
}) async {
  try {
    final jawaban = await request().timeout(batasWaktuApi);
    if (jawaban.statusCode != kodeBerhasil) {
      throw GalatApi('Server menjawab dengan kode ${jawaban.statusCode}.');
    }
    return baca(jawaban.body);
  } on GalatApi {
    rethrow;
  } on TimeoutException {
    throw const GalatApi('Server terlalu lama menjawab. Coba lagi.');
  } on http.ClientException {
    throw const GalatApi('Tidak bisa terhubung. Periksa koneksi internet.');
  } catch (_) {
    throw const GalatApi('Jawaban server tidak bisa dibaca.');
  }
}
