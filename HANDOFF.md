# Handoff Take Wealth

Diperbarui Rabu, 23 Desember 2026, malam. Dokumen ini untuk siapa pun yang melanjutkan pengerjaan: Farhan, Fikri, atau sesi Claude baru.

**Singkatnya:** kode aplikasi sudah jadi dan lolos test di komputer, tetapi belum pernah dijalankan di HP atau disambungkan ke Firebase asli. Yang masih harus dibuat adalah notifikasi, integration test, ikon, splash screen, dan signing.

**Langkah berikutnya:** buat repository GitHub, pasang `tampilan/1_tampilan.zip`, jalankan di HP, lalu commit.

## 1. Tentang proyek

| | |
| --- | --- |
| Aplikasi | Take Wealth, pencatat keuangan mahasiswa (Soal B, KasKu) |
| Tim | 32, kelas IK24-B: Muhammad Farhan dan Fikri Sujud |
| Pembeda | Jatah harian: sisa anggaran bulan ini dibagi sisa hari |
| Teknologi | Flutter, Provider, SQLite, Firebase Auth, Firestore |
| Versi minimal | Flutter 3.50.2 (Dart 3.14.2) |

Proyek ini menggantikan BukuKampus yang ditolak dosen. Temanya tetap memakai tema BukuKampus. Kode dan proposal BukuKampus tidak dipakai lagi.

## 2. Letak semua berkas

Semua file ada di folder `take_wealth` di Library proyek.

| Kebutuhan | Berkas |
| --- | --- |
| Rancangan: user story, wireframe, struktur data | [Proposal](https://claude.ai/artifact/K794nSDK1BZQxTi2TaKxqV) |
| Desain tampilan | [Figma](https://www.figma.com/design/iiDZIF4kNtrJkmr3ifxdvR), dibuka dengan akun "fikri". Gambarnya: `tampilan_terang.png`, `tampilan_gelap.png` |
| Pembagian tugas dan jadwal | `RENCANA_PENGERJAAN.md` |
| Cara memasang zip dan pesan commit | `URUTAN_COMMIT.md` |
| Kode untuk dipasang | `tampilan/1_tampilan.zip`, `2_sqlite.zip`, `3_api.zip`, `4_firebase.zip` |
| Tampilan per halaman | `tampilan/tampilan_per_halaman.zip`, 10 zip pengganti `1_tampilan.zip` |
| Susunan lama, per fitur | folder `tahap`. Hasil akhirnya sama, jangan dicampur |
| Kode lengkap, untuk dibaca | `take_wealth_lengkap.zip` |
| APK percobaan | `take_wealth_uji_mode_coba.apk` |

## 3. Status

### Sudah diuji

Diuji ulang 23 Desember dari zip yang diekstrak berurutan, seperti cara kalian memasangnya.

| Setelah zip | Isi | `flutter analyze` | Test lulus |
| --- | --- | --- | --- |
| 1 | Tampilan 10 halaman dengan data contoh | Bersih | 39 |
| 2 | SQLite | Bersih | 45 |
| 3 | API kurs dan masukan | Bersih | 49 |
| 4 | Login, Firestore, sinkronisasi | Bersih | 51 |

APK release juga berhasil dibangun (20,8 MB). APK itu masih memakai kunci debug dan mode coba, jadi hanya untuk melihat aplikasinya di HP, bukan untuk dikumpulkan.

### Sudah ditulis, belum diuji dengan layanan asli

Test memakai pengganti (fake), jadi bagian ini harus dicoba langsung:

- [ ] Aplikasi di HP atau emulator
- [ ] Daftar dan login dengan Firebase Auth
- [ ] Kirim dan terima data Firestore
- [ ] Security Rules di Rules Playground
- [ ] Kurs dari open.er-api.com
- [ ] Kirim masukan ke JSONPlaceholder

### Belum dibuat

- [ ] Notifikasi FCM dan sakelar "Pengingat mencatat" (sudah ada di desain, belum ada di kode)
- [ ] Integration test
- [ ] Ikon, splash screen, dan signing release
- [ ] AAB
- [ ] Temuan DevTools: Inspector, Performance, Memory, Network
- [ ] Laporan, video demo, dan slide
- [ ] Pembagian tugas di README, masih "(isi)"

### Belum dikonfirmasi

- [ ] Persetujuan dosen untuk judul baru, dan baris 32 di daftar
- [ ] Jadwal ujian tim 32. Target Jumat, 25 Desember di rencana hanya perkiraan
- [ ] NIM Fikri: 241011028 di daftar dosen, 241011018 di README lama
- [ ] Pembagian tugas Farhan dan Fikri, masih usulan
- [ ] Jatah harian sebagai fitur pembeda, masih usulan

## 4. Mulai mengerjakan

1. Ekstrak `1_tampilan.zip`. Hasilnya folder baru `take_wealth`. Jangan digabung ke `Take_Whealy` atau proyek BukuKampus.
2. Di dalam folder itu, jalankan:

```
flutter pub get
flutter analyze
flutter test
flutter run
```

3. Jika semuanya bersih, commit dengan akun GitHub orang yang mengerjakan, lalu lanjut ke zip berikutnya.
4. Setelah `4_firebase.zip`, sambungkan Firebase dengan mengikuti `PANDUAN_FIREBASE.md`.

## 5. Hal yang mudah membuat salah

- **Mode coba.** Sebelum `4_firebase.zip` dan `flutterfire configure`, akun hilang setiap aplikasi ditutup dan data tidak terkirim ke cloud. Itu disengaja, bukan bug.
- **Zip menimpa `README.md` dan `lib/main.dart`.** Pasang dulu keempat zip sebelum mengubah kedua file itu, termasuk untuk FCM. Hasil `flutterfire configure` tidak tertimpa.
- **Tempat ekstrak.** Zip kedua dan seterusnya diekstrak ke folder yang berisi `take_wealth`, bukan ke dalamnya.
- **Kunci rilis.** `key.properties` dan file `.jks` sudah ada di `.gitignore`. Jangan dikirim lewat GitHub.
- **Konfigurasi Firebase tidak masuk repository**, karena modul melarang kunci API di sana. Hasil clone berjalan dalam mode coba, jadi APK untuk dikumpulkan harus dibangun di laptop yang sudah tersambung.
- **ID aplikasi** adalah `com.takewealth.take_wealth`. Jangan diganti setelah Firebase disambungkan.

## 6. Peta kode

| Mau mengubah | Buka |
| --- | --- |
| Warna, huruf, bentuk tombol | `lib/tema.dart` |
| Tampilan sebuah halaman | `lib/pages/` |
| Saldo, ringkasan, anggaran, jatah harian | `lib/state/keuangan_state.dart` dan `lib/models/anggaran.dart` |
| Tabel dan query SQLite | `lib/storage/database_lokal.dart` dan `keuangan_sqlite.dart` |
| Pengiriman draf ke Firestore | `lib/state/sinkron_state.dart` dan `lib/services/cloud_firestore_layanan.dart` |
| Kurs | `lib/services/kurs_api.dart` dan `kurs_repository.dart` |
| Login | `lib/services/akun_firebase.dart` dan `lib/auth_gate.dart` |

**Alur data:** setiap perubahan ditulis ke SQLite sebagai draf, lalu `SinkronState` mengirimnya ke Firestore. Jika data yang sama diubah di dua HP, perubahan terbaru yang dipakai.

## 7. Untuk sesi Claude berikutnya

- Pengguna meng-commit sendiri. Kirim pekerjaan sebagai zip per tahap.
- Zip per halaman dibuat dari isi `1_tampilan.zip` dengan `sumber_bertanda/tampilan/pecah.py`.
- Empat zip di `tampilan` dibuat dari kode lengkap dengan `sumber_bertanda/tampilan/susun.py <kode lengkap> <tujuan>`.
- Kode lengkap dan susunan lama dibuat dari `sumber_bertanda/take_wealth_sumber.tar.gz` dengan `tahap.py <sumber> <n> <tujuan>`, lalu `dart format`. Ubah sumbernya, bukan zip-nya, supaya semua tahap tetap cocok.
- Pekerjaan berikutnya cocok dibuat sebagai zip 5 (FCM dan pengingat) dan zip 6 (integration test, ikon, splash screen, signing).
- Sebagian ikon di Figma masih hitam karena kuota alat Figma habis. Gambar tampilan terlampir adalah acuan warna yang benar.

## 8. Penggunaan AI

Proposal, desain, kode, dan dokumen ini disusun dengan bantuan Claude. Modul mewajibkan hal ini ditulis di laporan, dan setiap anggota harus bisa menjelaskan kodenya.
