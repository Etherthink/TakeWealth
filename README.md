# Take Wealth

Aplikasi Android untuk mencatat pemasukan dan pengeluaran mahasiswa, melihat ke mana uang digunakan, dan menjaga anggaran bulanan. Proyek akhir Pemrograman Mobile, Soal B (KasKu).

## Anggota kelompok

| Nama | NIM | Pembagian tugas |
| --- | --- | --- |
| Muhammad Farhan | 241011044 | (isi) |
| Fikri Sujud | 241011028 | (isi) |

## Fitur

- Daftar dan masuk dengan email, dengan sesi yang tetap aktif
- Mode gelap dan saldo yang bisa disembunyikan
- Catat, ubah, dan hapus pemasukan atau pengeluaran dengan kategori
- Ringkasan saldo, pemasukan, dan pengeluaran per kategori, dengan pilihan bulan
- Data tersimpan di HP dengan SQLite, jadi tetap terbuka tanpa internet
- Anggaran total dan per kategori, dengan peringatan saat hampir habis dan terlampaui
- Jatah harian: uang yang aman dibelanjakan hari ini supaya anggaran cukup sampai akhir bulan (variasi kelompok kami)
- Kurs mata uang dan transaksi mata uang asing yang dikonversi ke rupiah
- Transaksi yang dibuat saat offline menjadi draf, lalu terkirim ke Firestore setelah online
- Formulir masukan

Belum dibuat: notifikasi FCM, integration test, ikon, splash screen, dan signing release.

## Status proyek

Semua tahap sudah terpasang di folder ini: tampilan 10 halaman, penyimpanan SQLite, API kurs dan masukan, login Firebase, Firestore, sinkronisasi, dan Security Rules. Berkas zip pemasangan dan panduan terpisah sudah dihapus karena isinya sudah menyatu di proyek dan di README ini.

Tanpa Firebase, aplikasi tetap berjalan dalam **mode coba**: akun hanya ada selama aplikasi terbuka, dan data tidak dikirim ke cloud. Data keuangan tetap tersimpan di HP dengan SQLite.

## Menjalankan aplikasi

Perlu Flutter 3.50.2 atau lebih baru (Dart 3.14.2).

```
flutter pub get
flutter run
```

Di Android, SQLite memakai plugin `sqflite`. Saat dijalankan di Windows atau Linux, aplikasi otomatis memakai `sqflite_common_ffi` lewat `siapkanDatabaseLokal()` di `lib/storage/basis_data.dart`, yang dipanggil di `lib/main.dart`.

## Menjalankan test

```
flutter analyze
flutter test
```

## API

| Kegunaan | Metode | Alamat |
| --- | --- | --- |
| Kurs mata uang | GET | `https://open.er-api.com/v6/latest/USD` |
| Masukan (simulasi) | POST | `https://jsonplaceholder.typicode.com/posts` |

Kurs terakhir yang berhasil diambil disimpan di SQLite, jadi halaman Kurs masih bisa dibuka saat offline. Masukan dikirim ke server simulasi JSONPlaceholder dan tidak benar-benar disimpan di sana.

## Struktur data

**SQLite** (`take_wealth.db`)

| Tabel | Kunci utama | Kolom lain |
| --- | --- | --- |
| `transaksi` | `uid`, `id` | `jumlah`, `jenis`, `kategori`, `tanggal`, `catatan`, `mata_uang`, `jumlah_asing`, `kurs`, `diperbarui_pada`, `sinkron` |
| `anggaran` | `uid`, `bulan`, `kategori` | `batas`, `diperbarui_pada`, `sinkron` |
| `cache_kurs` | `mata_uang` | `rupiah`, `diperbarui_pada` |

Kolom `sinkron` berisi `perlu_kirim` (draf), `perlu_hapus`, atau `tersinkron`.

**Firestore**

| Dokumen | Isi |
| --- | --- |
| `users/{uid}/transaksi/{id}` | Sama dengan tabel `transaksi`, tanpa `uid` dan `sinkron` |
| `users/{uid}/anggaran/{bulan_kategori}` | Sama dengan tabel `anggaran`, tanpa `uid` dan `sinkron` |

Jika data yang sama diubah di dua HP, versi dengan `diperbarui_pada` terbaru yang dipakai.

## Struktur folder

- `lib/main.dart`: menyiapkan Firebase, SQLite, API, dan Provider
- `lib/auth_gate.dart`: memilih halaman Masuk atau halaman utama menurut status login
- `lib/models/`: bentuk data
- `lib/state/`: ChangeNotifier untuk Provider
- `lib/services/`: akun, API, dan Firebase
- `lib/storage/`: SQLite (`basis_data.dart`, `keuangan_sqlite.dart`, `cache_kurs.dart`)
- `lib/pages/` dan `lib/widgets/`: tampilan
- `firestore.rules`: Security Rules Firestore
- `test/helpers/`: pengganti Firebase, SQLite, dan data API untuk test
- `test/unit/` dan `test/widget/`: test

## Menyambungkan Firebase

Kerjakan setelah aplikasi bisa dijalankan. Cukup satu orang yang mengerjakan, sekitar satu kali duduk. Paket gratis Firebase (Spark) sudah cukup dan tidak meminta kartu. Nama menu di Firebase Console kadang berpindah; kalau menunya tidak ketemu, pakai kotak pencarian di Console.

### A. Di Firebase Console (browser)

1. **Buat project**
   - Buka https://console.firebase.google.com dan masuk dengan akun Google.
   - Buat project baru, beri nama `take-wealth`.
   - Google Analytics boleh dimatikan, karena aplikasi ini tidak memakainya.
2. **Aktifkan login email**
   - Buka **Security > Authentication**, lalu tekan **Get started** kalau tombolnya muncul.
   - Buka tab **Sign-in method**, pilih **Email/Password**.
   - Nyalakan **Email/Password** saja. Pilihan "Email link" biarkan mati. Tekan **Save**.
3. **Buat database Firestore**
   - Buka **Databases & Storage > Firestore**, lalu tekan **Create database**.
   - Kalau ditanya edisi, pilih **Standard**. Kalau ditanya ID database, biarkan **(default)**.
   - Pilih lokasi `asia-southeast2 (Jakarta)`. Lokasi tidak bisa diganti setelah dibuat.
   - Pilih **Production mode**, lalu tekan **Create**.
4. **Beri akses ke teman satu tim**
   - Buka ikon gerigi, **Project settings > Users and permissions > Add member**.
   - Masukkan email Google teman kalian dengan peran **Editor**.

### B. Di laptop

Pakai **Command Prompt**, bukan PowerShell. PowerShell sering menolak perintah `npm` dan `firebase`.

1. **Pasang alat Firebase, sekali saja**

   Firebase CLI memerlukan Node.js versi 22 atau lebih baru. Cek dengan `node -v`. Kalau belum ada, unduh versi LTS dari https://nodejs.org, lalu buka ulang Command Prompt.

   ```
   npm install -g firebase-tools
   firebase login
   firebase projects:list
   dart pub global activate flutterfire_cli
   ```

   `firebase login` membuka browser. Masuk dengan akun Google yang membuat project. Setelah itu `take-wealth` harus muncul di hasil `projects:list`.

2. **Sembunyikan konfigurasi Firebase dari Git**

   Konfigurasi Firebase berisi kunci API, jadi tidak disimpan di repository. `lib/firebase_options.dart` di repo masih berupa placeholder yang membuat aplikasi berjalan dalam mode coba.

   Jika folder ini sudah menjadi repository Git dan `lib/firebase_options.dart` sudah pernah di-commit, cukup jalankan:

   ```
   git update-index --skip-worktree lib/firebase_options.dart
   ```

   Jika belum punya repository Git, buat dulu lalu commit kondisi placeholder ini:

   ```
   git init
   git add .
   git commit -m "Tambah login dan sinkronisasi Firebase"
   git update-index --skip-worktree lib/firebase_options.dart
   ```

3. **Hubungkan aplikasi**

   Buka Command Prompt di folder `take_wealth`, lalu jalankan:

   ```
   flutterfire configure --platforms=android --android-package-name=com.takewealth.take_wealth
   ```

   - Pilih project `take-wealth`.
   - Kalau ditanya apakah `firebase_options.dart` boleh ditimpa, jawab **yes**.

   Perintah ini menulis `lib/firebase_options.dart` dan `android/app/google-services.json` berisi kunci API project kalian. Kedua berkas itu diabaikan Git (lewat `skip-worktree` dan `.gitignore`).

   Kalau muncul "flutterfire is not recognized", jalankan ini di jendela Command Prompt yang sama, lalu ulangi perintah di atas:

   ```
   set PATH=%PATH%;%LOCALAPPDATA%\Pub\Cache\bin
   ```

4. **Pasang Security Rules**

   - Buka file `firestore.rules` di folder ini, lalu salin semua isinya.
   - Di Console, buka **Firestore > Rules**. Hapus isi yang lama, tempel yang baru, lalu tekan **Publish**.

   Aturan ini membuat setiap akun hanya bisa membuka datanya sendiri. Tanpa langkah ini, sinkronisasi ditolak.

5. **Jalankan ulang**

   Hentikan aplikasi dulu. Hot reload tidak cukup.

   ```
   flutter pub get
   flutter run
   ```

   Tulisan "Mode coba" di halaman Masuk harus sudah hilang. Akun yang dibuat dalam mode coba tidak ikut pindah, jadi daftar lagi.

### C. Periksa hasilnya

- [ ] Daftar akun baru dengan kata sandi minimal 8 karakter. Emailnya muncul di **Authentication > Users**.
- [ ] Tutup aplikasi, lalu buka lagi. Kalian tetap masuk.
- [ ] Catat satu transaksi. Datanya muncul di **Firestore > Data**, di `users / (uid) / transaksi`.
- [ ] Nyalakan mode pesawat, catat satu transaksi lagi. Halaman Sinkronisasi menampilkan "1 draf menunggu".
- [ ] Matikan mode pesawat. Drafnya terkirim, dan muncul di Firestore.
- [ ] Keluar, lalu daftar akun kedua. Transaksi akun pertama tidak terlihat.

Simpan tangkapan layar untuk laporan, tetapi jangan sampai kunci API terlihat.

### D. Commit

Pastikan `google-services.json`, `firebase.json`, dan `lib/firebase_options.dart` tidak ikut ter-commit. Karena `lib/firebase_options.dart` diabaikan dengan `skip-worktree`, file itu tidak muncul di `git status`.

```
git status
flutter analyze
flutter test
git add .
git commit -m "Tambah login dan sinkronisasi Firebase"
```

**Kenapa disembunyikan?** Modul melarang kunci API masuk repository dan memotong nilai kalau bocor. Menurut Firebase, kunci ini sebenarnya boleh ada di kode selama aturan keamanannya terpasang, tetapi kita mengikuti modul.

Akibatnya ada dua hal yang perlu diingat:

1. **Repository hasil clone berjalan dalam mode coba.** Teman kalian perlu menjalankan langkah B.1–B.4 di laptopnya, dan memilih project yang sama.
2. **APK untuk dikumpulkan harus dibangun di laptop yang sudah tersambung.** Kalau tidak, login di APK itu hanya mode coba.

Jangan mengganti ID aplikasi `com.takewealth.take_wealth` setelah tersambung.

### Kalau muncul masalah

| Yang terlihat | Penyebab | Yang dilakukan |
| --- | --- | --- |
| Masih tertulis "Mode coba" | Konfigurasi belum ditimpa, atau baru hot reload | Ulangi langkah B.3, lalu jalankan `flutter run` lagi |
| "Login email belum diaktifkan di Firebase Console." | Email/Password masih mati | Ulangi langkah A.2 |
| "Database Firestore belum dibuat di Firebase." | Database belum ada | Ulangi langkah A.3 |
| "Akses ditolak. Periksa Security Rules di Firebase." | Aturan belum di-Publish | Ulangi langkah B.4 |
| "Belum terhubung ke internet." | HP tidak mendapat internet | Periksa koneksi HP |
| `take-wealth` tidak ada di daftar project | Masuk dengan akun Google lain | `firebase logout`, lalu `firebase login` |

## Catatan untuk tanya jawab

- **Kenapa Firestore dan SQLite dipakai bersama?** SQLite menyimpan data di HP supaya aplikasi jalan tanpa internet. Firestore menyimpan salinannya di cloud.
- **Apa yang menjaga data pengguna?** Security Rules di `firestore.rules`, yang mencocokkan `request.auth.uid` dengan pemilik data.
- **Di mana login ditangani?** Di `lib/services/akun_firebase.dart`, dan `lib/auth_gate.dart` memilih halaman yang dibuka.
- **Di mana kunci API Firebase?** Tidak disimpan di repo. Kunci ada di `lib/firebase_options.dart` dan `android/app/google-services.json` setelah `flutterfire configure` dijalankan; keduanya diabaikan Git.

### Halaman dan file yang perlu dipahami

| Halaman/Fitur | File | Yang perlu bisa dijelaskan |
| --- | --- | --- |
| Kerangka aplikasi | `lib/main.dart`, `lib/tema.dart`, `lib/auth_gate.dart` | Provider di atas MaterialApp, tema terang dan gelap, pemilihan halaman pertama |
| Beranda | `lib/pages/beranda_page.dart` | Cara halaman membaca `KeuanganState` |
| Transaksi | `lib/pages/transaksi_page.dart` | `Consumer`, dan `setState` untuk pilihan jenis |
| Detail transaksi | `lib/pages/detail_transaksi_page.dart` | Mengirim object `Transaksi` antarhalaman dan menghapus transaksi |
| Catat transaksi | `lib/pages/form_transaksi_page.dart` | Validasi formulir dan penyimpanan lewat state |
| Anggaran | `lib/pages/anggaran_page.dart` | Perhitungan pemakaian dan peringatan |
| Kurs | `lib/pages/kurs_page.dart` | `FutureBuilder`: memuat, berhasil, dan gagal |
| Pengaturan | `lib/pages/pengaturan_page.dart` | Mode gelap yang disimpan di shared_preferences |
| Sinkronisasi | `lib/pages/sinkronisasi_page.dart` | `StreamBuilder` dan arti draf |
| Kirim masukan | `lib/pages/masukan_page.dart` | Pengiriman data dan pesan saat gagal |
| SQLite | `lib/storage/keuangan_sqlite.dart`, `lib/storage/cache_kurs.dart`, `lib/storage/basis_data.dart` | Tabel, kolom `sinkron`, aturan versi `diperbarui_pada` |
| Firebase | `lib/services/akun_firebase.dart`, `lib/services/cloud_firestore_layanan.dart`, `firestore.rules` | Login, Firestore realtime, dan keamanan data |

### Riwayat tahap pengembangan

Semua tahap di bawah ini sudah terpasang di kode saat ini. Dulu setiap tahap dipasang dari zip terpisah lalu di-commit dengan pesan berikut:

| Tahap | Isi | Pesan commit |
| --- | --- | --- |
| 1 | Proyek, tema, dan 10 halaman dengan data contoh | Tambah tampilan semua halaman |
| 2 | Transaksi, anggaran, dan kurs terakhir tersimpan di HP | Simpan data dengan SQLite |
| 3 | Kurs asli (GET) dan masukan (POST) | Sambungkan kurs dan masukan ke API |
| 4 | Login, Firestore, sinkronisasi, Security Rules | Tambah login dan sinkronisasi Firebase |
