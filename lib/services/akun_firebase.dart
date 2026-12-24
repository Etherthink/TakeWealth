import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/akun.dart';
import 'layanan_akun.dart';

/// Login email dan kata sandi lewat Firebase Authentication. Firebase
/// menyimpan sesinya, jadi pengguna tetap masuk saat aplikasi dibuka lagi.
class AkunFirebase implements LayananAkun {
  final _auth = FirebaseAuth.instance;
  Future<void>? _googleSiap;

  @override
  Stream<Akun?> pantau() => _auth.authStateChanges().map(
    (user) => user == null
        ? null
        : Akun(uid: user.uid, email: user.email, provider: _provider(user)),
  );

  ProviderAkun _provider(User user) {
    final providerId = user.providerData.firstOrNull?.providerId;
    return switch (providerId) {
      'google.com' => ProviderAkun.google,
      'github.com' => ProviderAkun.github,
      _ => ProviderAkun.email,
    };
  }

  @override
  Future<void> masuk(String email, String kataSandi) => _jalankan(
    () => _auth.signInWithEmailAndPassword(email: email, password: kataSandi),
  );

  @override
  Future<void> daftar(String email, String kataSandi) => _jalankan(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: kataSandi),
  );

  @override
  Future<void> masukGoogle() => _jalankan(() async {
    await (_googleSiap ??= GoogleSignIn.instance.initialize());
    final akun = await GoogleSignIn.instance.authenticate();
    final idToken = akun.authentication.idToken;
    if (idToken == null) {
      throw const GalatAkun('Token Google tidak tersedia. Coba lagi.');
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    await _auth.signInWithCredential(credential);
  });

  @override
  Future<void> masukGitHub() => _jalankan(() async {
    final provider = GithubAuthProvider()
      ..addScope('read:user')
      ..addScope('user:email');
    await _auth.signInWithProvider(provider);
  });

  @override
  Future<void> keluar() => _auth.signOut();

  Future<void> _jalankan(Future<void> Function() aksi) async {
    try {
      await aksi();
    } on FirebaseAuthException catch (e) {
      throw GalatAkun(pesanGalat(e.code));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const GalatAkun('Login Google dibatalkan.');
      }
      throw const GalatAkun('Login Google gagal. Coba lagi.');
    }
  }
}

/// Menerjemahkan kode galat Firebase ke pesan untuk pengguna.
String pesanGalat(String kode) => switch (kode) {
  // Email yang tidak terdaftar sengaja tidak dibedakan dari sandi yang salah.
  'invalid-credential' ||
  'user-not-found' ||
  'wrong-password' => 'Email atau kata sandi salah.',
  'account-exists-with-different-credential' =>
    'Email ini sudah dipakai dengan metode login lain.',
  'email-already-in-use' => 'Email ini sudah terdaftar. Silakan masuk.',
  'invalid-email' => 'Format email belum benar.',
  'weak-password' => 'Kata sandi terlalu lemah.',
  'user-disabled' => 'Akun ini dinonaktifkan.',
  'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi nanti.',
  'network-request-failed' => 'Tidak ada koneksi internet.',
  'operation-not-allowed' =>
    'Login email belum diaktifkan di Firebase Console.',
  'cancelled-popup-request' ||
  'popup-closed-by-user' ||
  'user-cancelled' => 'Login dibatalkan.',
  _ => 'Terjadi kesalahan ($kode). Coba lagi.',
};
