import 'package:flutter/foundation.dart';

import '../models/kurs.dart';
import '../storage/cache_kurs.dart';
import 'galat_api.dart';
import 'kurs_api.dart';

/// Mengambil kurs dari API, dan memakai kurs terakhir di SQLite saat API tidak
/// bisa dihubungi.
class KursRepository {
  KursRepository(this._api, this._cache);

  final KursApi _api;
  final CacheKurs _cache;

  /// Melempar [GalatApi] jika API gagal dan belum ada kurs yang tersimpan.
  Future<Kurs> ambil() async {
    try {
      final kurs = await _api.ambil();
      try {
        await _cache.simpan(kurs);
      } catch (galat) {
        // Kurs tetap bisa dipakai walaupun gagal disimpan.
        debugPrint('Kurs gagal disimpan: $galat');
      }
      return kurs;
    } on GalatApi {
      final tersimpan = await _cache.muat();
      if (tersimpan == null) rethrow;
      return tersimpan;
    }
  }
}
