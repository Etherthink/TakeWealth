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
  Future<void> simpanTransaksi(String uid, Transaksi t) =>
      _jalankan(() => _koleksi(uid, 'transaksi').doc(t.id).set(t.toMap()));

  @override
  Future<void> hapusTransaksi(String uid, String id) =>
      _jalankan(() => _koleksi(uid, 'transaksi').doc(id).delete());

  @override
  Future<void> simpanAnggaran(String uid, Anggaran a) =>
      _jalankan(() => _koleksi(uid, 'anggaran').doc(a.id).set(a.toMap()));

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

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      // Saat offline, Firestore menunggu tanpa batas.
      await aksi().timeout(const Duration(seconds: 10));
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
