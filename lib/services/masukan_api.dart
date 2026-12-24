import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/masukan.dart';
import 'galat_api.dart';

/// Mengirim masukan ke JSONPlaceholder. Server ini hanya simulasi: ia membalas
/// seperti server asli, tetapi tidak menyimpan apa pun.
class MasukanApi {
  MasukanApi(this._client);

  static final alamat = Uri.parse('https://jsonplaceholder.typicode.com/posts');

  final http.Client _client;

  Future<Masukan> kirim(Masukan masukan) => panggilApi(
    () => _client.post(
      alamat,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(masukan.toJson()),
    ),
    (isi) => Masukan.fromJson(jsonDecode(isi) as Map<String, dynamic>),
    kodeBerhasil: 201,
  );
}
