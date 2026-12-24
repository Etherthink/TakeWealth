import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/kurs.dart';
import 'galat_api.dart';

/// Kurs harian dari open.er-api.com, tanpa kunci API.
class KursApi {
  KursApi(this._client);

  static final alamat = Uri.parse('https://open.er-api.com/v6/latest/USD');

  final http.Client _client;

  Future<Kurs> ambil() => panggilApi(
    () => _client.get(alamat),
    (isi) => Kurs.fromJson(jsonDecode(isi) as Map<String, dynamic>),
  );
}
