// getToken dan onTokenRefresh sudah ditandai usang, tetapi masih menjadi cara
// bawaan. Penggantinya, register(), baru aktif setelah diubah di manifest.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'layanan_notifikasi.dart';

/// Topik tujuan pengingat. Nama ini dipakai sebagai target saat mengirim
/// notifikasi dari Firebase Console.
const topikPengingat = 'pengingat_mencatat';

/// Notifikasi lewat Firebase Cloud Messaging. Token setiap HP disimpan di
/// `users/{uid}/token/{token}`.
class NotifikasiFcm implements LayananNotifikasi {
  static const _batasWaktu = Duration(seconds: 20);

  final _fcm = FirebaseMessaging.instance;

  @override
  Stream<PesanNotifikasi> get pesanMasuk => FirebaseMessaging.onMessage
      .where((pesan) => pesan.notification != null)
      .map(
        (pesan) => (
          judul: pesan.notification!.title ?? '',
          isi: pesan.notification!.body ?? '',
        ),
      );

  @override
  Stream<void> get diketuk async* {
    // Terisi jika aplikasi yang tertutup dibuka lewat notifikasi.
    if (await _fcm.getInitialMessage() != null) yield null;
    yield* FirebaseMessaging.onMessageOpenedApp;
  }

  @override
  Stream<void> get tokenBerganti => _fcm.onTokenRefresh;

  @override
  Future<bool> mintaIzin() async {
    final izin = await _fcm.requestPermission();
    return izin.authorizationStatus == AuthorizationStatus.authorized;
  }

  @override
  Future<void> daftarkan(String uid) => _jalankan(() async {
    final token = await _fcm.getToken();
    if (token == null) {
      throw const GalatNotifikasi('Token notifikasi belum tersedia.');
    }
    await _dokumenToken(
      uid,
      token,
    ).set({'token': token, 'diperbarui_pada': FieldValue.serverTimestamp()});
    await _fcm.subscribeToTopic(topikPengingat);
  });

  @override
  Future<void> batalkan(String uid) => _jalankan(() async {
    await _fcm.unsubscribeFromTopic(topikPengingat);
    final token = await _fcm.getToken();
    if (token != null) await _dokumenToken(uid, token).delete();
  });

  DocumentReference<Map<String, dynamic>> _dokumenToken(
    String uid,
    String token,
  ) => FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('token')
      .doc(token);

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      // Saat offline, FCM dan Firestore bisa menunggu tanpa batas.
      await aksi().timeout(_batasWaktu);
    } on GalatNotifikasi {
      rethrow;
    } catch (galat) {
      debugPrint('FCM: $galat');
      throw GalatNotifikasi(
        galat is FirebaseException && galat.code == 'permission-denied'
            ? 'Token ditolak. Terbitkan Security Rules terbaru di Firebase.'
            : 'Pengingat gagal diatur. Periksa internet, lalu coba lagi.',
      );
    }
  }
}
