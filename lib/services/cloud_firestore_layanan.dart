import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/anggaran.dart';
import '../models/transaksi.dart';
import 'layanan_cloud.dart';

/// Data pengguna di `users/{uid}/transaksi` dan `users/{uid}/anggaran`.
class CloudFirestoreLayanan implements LayananCloud {
  CloudFirestoreLayanan() : _db = FirebaseFirestore.instance {
    // Penyimpanan offline sudah ditangani SQLite, jadi cache Firestore
    // dimatikan supaya data tidak disimpan dua kali.
    _db.settings = const Settings(persistenceEnabled: false);
  }

  static const _batasWaktu = Duration(seconds: 10);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _koleksi(String uid, String nama) =>
      _db.collection('users').doc(uid).collection(nama);

  @override
  Stream<List<Transaksi>> pantauTransaksi(String uid) =>
      _pantau(_koleksi(uid, 'transaksi'), Transaksi.fromMap);

  @override
  Stream<List<Anggaran>> pantauAnggaran(String uid) =>
      _pantau(_koleksi(uid, 'anggaran'), Anggaran.fromMap);

  @override
  Future<bool> simpanTransaksi(String uid, Transaksi t) => _tulis(
    _koleksi(uid, 'transaksi').doc(t.id),
    t.diperbaruiPada,
    (trx, dokumen) => trx.set(dokumen, t.toMap()),
  );

  @override
  Future<bool> hapusTransaksi(String uid, String id, DateTime dihapusPada) =>
      _tulis(
        _koleksi(uid, 'transaksi').doc(id),
        dihapusPada,
        (trx, dokumen) => trx.delete(dokumen),
      );

  @override
  Future<bool> simpanAnggaran(String uid, Anggaran a) => _tulis(
    _koleksi(uid, 'anggaran').doc(a.id),
    a.diperbaruiPada,
    (trx, dokumen) => trx.set(dokumen, a.toMap()),
  );

  /// Membandingkan waktu lalu menulis dalam satu transaksi Firestore, supaya
  /// HP lain tidak bisa mengubah dokumen di antara kedua langkah itu.
  Future<bool> _tulis(
    DocumentReference<Map<String, dynamic>> dokumen,
    DateTime waktu,
    void Function(Transaction, DocumentReference<Map<String, dynamic>>) aksi,
  ) => _jalankan(
    () => _db.runTransaction((trx) async {
      final cloud = (await trx.get(dokumen)).data();
      final waktuCloud = (cloud?['diperbarui_pada'] as num?)?.toInt() ?? 0;
      if (waktuCloud > waktu.millisecondsSinceEpoch) return false;
      aksi(trx, dokumen);
      return true;
    }, timeout: _batasWaktu),
  );

  Stream<List<T>> _pantau<T>(
    CollectionReference<Map<String, dynamic>> koleksi,
    T Function(Map<String, Object?>) baca,
  ) => koleksi
      .snapshots(includeMetadataChanges: true)
      // Saat offline Firestore mengirim daftar kosong dari cache. Daftar itu
      // dilewati supaya data di HP tidak dianggap sudah dihapus.
      .where((s) => !s.metadata.isFromCache)
      .map((s) => [for (final d in s.docs) baca(d.data())])
      .handleError((Object galat) => throw _terjemahkan(galat));

  Future<T> _jalankan<T>(Future<T> Function() aksi) async {
    try {
      // Saat offline, Firestore bisa menunggu lama.
      return await aksi().timeout(_batasWaktu);
    } catch (galat) {
      throw _terjemahkan(galat);
    }
  }

  GalatCloud _terjemahkan(Object galat) {
    debugPrint('Firestore: $galat');
    if (galat is TimeoutException) {
      return const GalatCloud('Belum terhubung ke internet.');
    }
    return switch (galat) {
      FirebaseException(code: 'permission-denied') => const GalatCloud(
        'Akses ditolak. Periksa Security Rules di Firebase.',
      ),
      FirebaseException(code: 'unavailable') => const GalatCloud(
        'Belum terhubung ke internet.',
      ),
      FirebaseException(code: 'not-found') => const GalatCloud(
        'Database Firestore belum dibuat di Firebase.',
      ),
      _ => const GalatCloud('Sinkronisasi gagal. Coba lagi nanti.'),
    };
  }
}
