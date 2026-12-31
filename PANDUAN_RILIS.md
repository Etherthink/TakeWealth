# Memasang empat bagian terakhir Take Wealth

Semua perintah dijalankan di PowerShell, di dalam folder `E:\FARHAN\Uas Mobile f\TakeWealth`. Kerjakan berurutan. Setiap zip berisi file yang berubah saja.

## Cara memasang setiap zip

1. Jalankan `git status`. Kalau masih ada perubahan yang belum di-commit, commit dulu.
2. Ekstrak zip **ke dalam** folder TakeWealth (yang berisi `lib` dan `android`), lalu pilih **Replace**.
3. Jalankan:

```
flutter pub get
flutter analyze
flutter test
```

4. Kalau `flutter analyze` bersih dan semua test lulus, commit dengan pesan di bawah.

| Zip | Isi | Pesan commit |
| --- | --- | --- |
| `1_perbaikan_sinkronisasi.zip` | Draf lama tidak lagi menimpa data yang lebih baru | Perbaiki bentrok sinkronisasi dua HP |
| `2_splash_screen.zip` | Splash screen terang dan gelap | Tambah splash screen |
| `3_notifikasi_fcm.zip` | Sakelar Pengingat mencatat dan FCM | Tambah notifikasi FCM |
| `4_signing_rilis.zip` | Signing release dan README | Siapkan signing release |

```
git add .
git commit -m "pesan dari tabel"
```

Setiap commit harus atas nama orang yang mengerjakannya.

## Setelah zip 3: siapkan Firebase

1. Buka https://console.firebase.google.com, lalu project `take-wealth`.
2. Buka **Firestore > Rules**. Ganti isinya dengan isi `firestore.rules` yang baru, lalu tekan **Publish**. Tanpa langkah ini sakelar pengingat menampilkan "Token ditolak".
3. Jalankan aplikasi di HP. Buka **Pengaturan**, nyalakan **Pengingat mencatat**, lalu izinkan notifikasi.
4. Di Console, buka **Firestore > Data > users > (uid) > token**, lalu salin isi `token`.

### Uji notifikasi pada tiga keadaan

Di Console, buka **Messaging**, buat kampanye notifikasi baru, isi judul dan teks, lalu pilih kirim pesan uji dan tempel token tadi. Nama menu bisa sedikit berbeda.

| Keadaan | Cara menguji | Hasil yang benar |
| --- | --- | --- |
| Foreground | Aplikasi sedang terbuka | Pesan muncul di bagian bawah layar, dengan tombol Catat |
| Background | Tekan tombol Home, lalu kirim | Notifikasi muncul. Saat diketuk, formulir transaksi terbuka |
| Terminated | Geser aplikasi dari daftar aplikasi terakhir, lalu kirim | Sama seperti background |

Ambil tangkapan layar ketiganya untuk laporan. Jangan pakai **Force stop** di pengaturan HP, karena Android memblokir notifikasi sampai aplikasi dibuka lagi. Di Xiaomi, Oppo, atau Vivo, nyalakan juga **Mulai otomatis** untuk Take Wealth.

Untuk pengingat ke semua pengguna, pilih target **Topic** dengan nama `pengingat_mencatat`. Notifikasi tidak terkirim sendiri setiap hari, jadi jadwalnya diatur di Console.

## Setelah zip 4: buat kunci dan build

### 1. Buat keystore, sekali saja

```
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore android\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Kalau file itu tidak ditemukan, jalankan `flutter doctor -v` dan lihat baris **Java binary at**. `keytool.exe` ada di folder yang sama.

Buat kata sandi sendiri dan catat di tempat aman. Kalau ditanya kata sandi untuk `upload`, tekan Enter supaya sama.

### 2. Isi key.properties

```
copy android\key.properties.example android\key.properties
```

Buka `android\key.properties` di VS Code, lalu ganti kedua `GANTI_KATA_SANDI`. Hindari tanda `\` di kata sandi.

### 3. Pastikan kunci tidak ikut ke Git

```
git status
git check-ignore android/key.properties android/upload-keystore.jks
```

Perintah kedua harus menampilkan **kedua** nama file. `git status` tidak boleh menampilkannya.

### 4. Daftarkan kunci di Firebase

Tanpa langkah ini, login Google tidak berfungsi di APK release, dan login GitHub bisa ikut gagal.

```
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v -keystore android\upload-keystore.jks -alias upload
```

Salin **SHA1** dan **SHA256**. Di Console, buka **Project settings > General > Your apps > Add fingerprint** dan tambahkan keduanya. Lalu unduh `google-services.json` yang baru dan ganti file di `android\app`.

### 5. Build APK dan AAB

```
flutter build apk --release
flutter build appbundle --release
```

| Untuk | File |
| --- | --- |
| Dipasang di HP dan dikumpulkan | `build\app\outputs\flutter-apk\app-release.apk` |
| Dikumpulkan | `build\app\outputs\bundle\release\app-release.aab` |

Kalau muncul "PERINGATAN: key.properties tidak ada", hasilnya memakai kunci debug. Periksa lagi langkah 2.

### 6. Periksa tanda tangan AAB

```
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

**Owner** harus berisi nama yang Anda ketik saat membuat keystore, bukan `CN=Android Debug`.

### 7. Pasang di HP

1. Pastikan halaman Sinkronisasi menampilkan "Tidak ada draf", lalu **hapus aplikasi lama** dari HP. Android menolak pembaruan yang kunci tanda tangannya berbeda.
2. Jalankan `flutter install --release`.
3. Coba login, catat transaksi, dan nyalakan lagi pengingat.

Selanjutnya selalu build tanpa `--split-per-abi`. Pilihan itu membuat nomor versi menjadi 2001, sehingga versi berikutnya ditolak sebagai downgrade.

Jalankan `flutter test integration_test` **sebelum** memasang APK ini, karena test memakai kunci debug dan bisa menghapus aplikasi release dari HP.

## Kalau dosen bertanya

- **Apa bug sinkronisasinya?** HP yang lama offline mengirim draf lamanya dan menimpa data yang lebih baru dari HP lain. Draf diambil sebelum data cloud diterapkan, dan waktunya tidak dibandingkan saat dikirim.
- **Bagaimana memperbaikinya?** Data cloud diterapkan dulu, baru draf yang tersisa diambil. Saat mengirim, `runTransaction` membaca waktu di Firestore dan membatalkan penulisan kalau data di sana lebih baru. Kodenya di `lib/state/sinkron_state.dart` dan `lib/services/cloud_firestore_layanan.dart`.
- **Apa batasnya?** Waktu diambil dari jam HP, jadi jam kedua HP harus benar. Transaksi yang sudah dihapus di satu HP bisa muncul lagi kalau HP lain masih punya draf perubahannya.
- **Kenapa perlu keystore?** Tanda tangan membuktikan pembaruan aplikasi berasal dari pembuat yang sama.
- **Beda APK dan AAB?** APK langsung dipasang di HP. AAB diunggah ke Play Store, yang membuat APK sesuai tiap HP.
- **Topik dan token?** Token menunjuk satu HP. Topik menunjuk semua HP yang menyalakan pengingat.
