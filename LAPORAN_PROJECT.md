# Laporan Project Akhir Semester — Mobile Programming
**Aplikasi: KosKu (Aplikasi Sewa & Pengelolaan Kost Berbasis Flutter)**

- **Link GitHub Source Code:** https://github.com/Athoillah-Violet/Kosku.git
- **Link File APK Release:** `[ISI LINK GOOGLE DRIVE / RELEASE APK DI SINI]`
- **Nama Pembuat:** Athoillah

---

## A. Deskripsi Project
**KosKu** adalah aplikasi mobile Android berbasis Flutter untuk pengelolaan dan penyewaan 1 rumah kost. Aplikasi ini memiliki 3 peran pengguna:
1. **Tamu (tanpa login):** Dapat melihat daftar kamar, detail kamar, slideshow foto, dan inventaris kost.
2. **Penyewa (login Google):** Dapat mengisi data diri, mengajukan sewa kamar, membatalkan/berhenti sewa, mengirim bukti pembayaran (QRIS / transfer BRI), melapor kerusakan/kejadian, serta menerima notifikasi.
3. **Pemilik/Admin (login Google email pemilik):** Dapat mengelola kamar (tambah, edit, hapus, hingga 4 foto per kamar), menyetujui/menolak/mengeluarkan paksa penyewa, memverifikasi pembayaran + melihat transparansi status bayar per kamar, menanggapi laporan, mengirim notifikasi manual maupun pengingat otomatis belum bayar, mengelola inventaris kost (REST API), dan mencatat tugas pemilik secara offline (SQLite).

---

## B. Ketentuan Project (Jumlah Halaman & CRUD)
Aplikasi **KosKu** memiliki **9 halaman utama** (melebihi syarat minimal 6 halaman) yang saling terhubung melalui `Navigator.push` dan `Drawer`:
1. `BerandaPage` (`lib/beranda_page.dart`) — Daftar kamar (`GridView`), ringkasan, menu cepat, Drawer, dan panel notifikasi.
2. `DetailKamarPage` (`lib/detail_kamar_page.dart`) — Detail kamar, slideshow foto, ajukan sewa, persetujuan, keluar paksa/berhenti sewa, dan tombol WhatsApp.
3. `FormKamarPage` (`lib/form_kamar_page.dart`) — Tambah dan edit data kamar (hingga 4 foto).
4. `ProfilPage` (`lib/profil_page.dart`) — Login/logout Google, upload foto profil, form data diri, daftar semua profil pengguna (khusus pemilik), dan kartu info kost.
5. `PembayaranPage` (`lib/pembayaran_page.dart`) — Transparansi status bayar per kamar, info QRIS/BRI, kirim bukti bayar, riwayat, dan verifikasi pemilik.
6. `LaporanPage` (`lib/laporan_page.dart`) — Kirim laporan kerusakan/kejadian, daftar laporan, dan tanggapan pemilik.
7. `InventarisPage` (`lib/inventaris_page.dart`) — CRUD data barang inventaris kost via REST API.
8. `CatatanPage` (`lib/catatan_page.dart`) — CRUD catatan pemilik secara offline via SQLite.
9. Panel Notifikasi (`_PanelNotifikasi` modal sheet di `lib/beranda_page.dart`) — Daftar notifikasi penyewa serta pengirim notifikasi manual & otomatis pemilik.

---

## C. Materi yang Diterapkan

### 1. Widget Flutter
Menggunakan berbagai widget Material 3 di seluruh halaman, antara lain: `Scaffold`, `AppBar`, `Drawer`, `Card`, `GridView.builder`, `ListView.builder`, `PageView.builder`, `StreamBuilder`, `FutureBuilder`, `TextFormField`, `DropdownButtonFormField`, `FilledButton`, `OutlinedButton`, `CircleAvatar`, `Chip`, `Badge`, `Checkbox`, `AlertDialog`, dan `SnackBar`.

### 2. Tipe Data dan Variabel
- `String`: `namaKost`, `namaPemilik`, `emailPemilik`, `alamatKost`, `noRekBriPemilik`, status kamar (`kosong`/`menunggu`/`terisi`), data base64 foto.
- `int`: `harga`, `nominal`, `tahun`, `selesai` (SQLite), penghitung kamar kosong/terisi dan total pembayaran.
- `bool`: `_loading`, `_memuat`, `_modeEdit`, `adalahPemilik`, `dibaca`.
- `List<String>` & `List<Map<String, dynamic>>`: `_daftarFoto` (maksimal 4 foto kamar), `_daftarBulan`, daftar inventaris API, dan daftar catatan SQLite.

### 3. Operator dan Ekspresi
- **Aritmatika:** Menghitung saran nominal pembayaran otomatis (`_hargaKamarDipilih * jumlahBulan`), penjumlahan total pembayaran diterima (`total += ...`), dan penghitungan jumlah bulan (`_bulanSampaiIdx - _bulanMulaiIdx + 1`).
- **Perbandingan & Logika:** Validasi angka harga (`angka == null || angka <= 0`), batas total karakter base64 (`totalKarakter > 700000`), filter awalan `KOS-` (`!name.startsWith(prefixInventaris)`), dan pengecekan peran pemilik (`email != null && email.toLowerCase() == emailPemilik.toLowerCase()`).

### 4. Struktur Kondisi (`if-else` & `switch-case`)
- `switch-case` pada `warnaStatusKamar(status)` di `lib/services.dart` (hijau untuk `kosong`, kuning untuk `menunggu`, merah untuk `terisi`) serta `_warnaStatus()` di `lib/pembayaran_page.dart` dan `lib/laporan_page.dart`.
- `if-else` untuk membedakan tampilan Tamu, Penyewa, dan Pemilik (misalnya tombol tambah/edit/hapus kamar, tombol verifikasi pembayaran, dan menu khusus pemilik).

### 5. Navigasi Flutter
Menggunakan `Navigator.push` dengan `MaterialPageRoute` untuk berpindah antarhalaman (dari `BerandaPage` ke `DetailKamarPage`, `FormKamarPage`, `ProfilPage`, `PembayaranPage`, `LaporanPage`, `InventarisPage`, `CatatanPage`), `Navigator.pop` untuk menutup halaman/dialog/drawer, serta `showModalBottomSheet` untuk panel notifikasi.

### 6. Flutter Forms dan Validasi Input
- **`lib/profil_page.dart`:** Form data diri dengan validasi nama wajib diisi, nomor WhatsApp wajib 10–15 digit angka (`RegExp(r'^[0-9]{10,15}$')`), alamat wajib diisi, dan keperluan opsional.
- **`lib/form_kamar_page.dart`:** Validasi nomor kamar wajib diisi, harga angka `> 0`, dan fasilitas wajib diisi.
- **`lib/pembayaran_page.dart` & `lib/laporan_page.dart`:** Validasi tahun, nominal, judul, dan keterangan laporan wajib diisi.

### 7. ListView, GridView, dan Transfer Data Antarhalaman
- **`GridView.builder`:** Digunakan di `lib/beranda_page.dart` untuk menampilkan daftar kamar dalam 2 kolom beserta foto thumbnail, nomor kamar, badge status warna, dan harga sewa per bulan.
- **`ListView.builder`:** Digunakan pada riwayat pembayaran (`lib/pembayaran_page.dart`), daftar laporan (`lib/laporan_page.dart`), daftar inventaris (`lib/inventaris_page.dart`), dan daftar catatan offline (`lib/catatan_page.dart`).
- **Transfer Data Antarhalaman:** Saat kartu kamar di `GridView` pada `BerandaPage` diketuk, data `kamarId` (`doc.id`) dan `dataAwal` (`doc.data()`) dikirim melalui konstruktor menuju `DetailKamarPage(kamarId: doc.id, dataAwal: data)` dan ke `FormKamarPage(kamarId: ..., dataAwal: ...)` saat edit kamar.

### 8. Penggunaan Plugin Flutter
Aplikasi menggunakan 9 plugin di `pubspec.yaml`:
1. `firebase_core` — Inisialisasi Firebase.
2. `firebase_auth` — Autentikasi pengguna dengan akun Google.
3. `cloud_firestore` — Database cloud real-time (`users`, `kamar`, `pembayaran`, `laporan`, `notifikasi`).
4. `google_sign_in` — Login menggunakan akun Google.
5. `image_picker` — Memilih & mengompres foto dari galeri (kamar, profil, bukti bayar, laporan).
6. `http` — Komunikasi REST API (`GET`, `POST`, `PUT`, `DELETE`) pada menu Inventaris.
7. `sqflite` — Database lokal SQLite offline pada menu Catatan Pemilik.
8. `path` — Menyusun lokasi file database lokal `kosku.db`.
9. `url_launcher` — Membuka aplikasi WhatsApp langsung ke nomor pemilik kost.

---

## D. Implementasi 3 Metode CRUD (Nilai Tambah Maksimal)

Aplikasi **KosKu** mengimplementasikan **ketiga metode CRUD sekaligus** dan semuanya berjalan nyata:

1. **CRUD 1 — Firebase Cloud Firestore (`lib/services.dart`, `beranda_page.dart`, `detail_kamar_page.dart`, `form_kamar_page.dart`, `profil_page.dart`, `pembayaran_page.dart`, `laporan_page.dart`):**
   - **Create:** Tambah kamar, simpan profil baru, kirim bukti bayar, kirim laporan, kirim notifikasi.
   - **Read:** `StreamBuilder` real-time untuk kamar, pembayaran, laporan, notifikasi, dan daftar profil.
   - **Update:** Edit kamar, ubah status sewa (`kosong`/`menunggu`/`terisi`), verifikasi pembayaran (`diterima`/`ditolak`), tanggapi laporan, tandai notifikasi dibaca.
   - **Delete:** Hapus kamar kosong dan hapus notifikasi.

2. **CRUD 2 — REST API (`lib/inventaris_page.dart` & `lib/services.dart`):**
   - Endpoint: `https://mathalibulhudamlonggo.com/api/index.php` (dengan filter awalan `KOS-` agar data tidak tercampur dengan pengguna lain).
   - **Read (`GET`):** `ambilInventaris()` menampilkan daftar barang inventaris kost (dapat dilihat tamu, penyewa, maupun pemilik).
   - **Create (`POST`):** `tambahInventaris()` menambah barang baru (khusus pemilik).
   - **Update (`PUT`):** `ubahInventaris()` mengubah nama/jumlah barang (khusus pemilik).
   - **Delete (`DELETE`):** `hapusInventaris()` menghapus barang dengan konfirmasi (khusus pemilik).

3. **CRUD 3 — Local Database SQLite (`lib/catatan_page.dart` & `lib/services.dart`):**
   - Database lokal `kosku.db` dengan tabel `catatan(id, judul, isi, selesai)` yang berjalan **100% offline**.
   - **Create:** `tambahCatatan()` menambah catatan tugas pemilik.
   - **Read:** `ambilCatatan()` membaca daftar catatan dari penyimpanan lokal perangkat.
   - **Update:** `ubahCatatan()` mengedit isi/judul catatan dan mencentang status selesai.
   - **Delete:** `hapusCatatan()` menghapus catatan dengan dialog konfirmasi.

---

## E. Screenshot Aplikasi dan Penjelasan Singkat

### 1. Halaman Beranda (GridView Kamar & Menu Cepat)
`[TEMPEL SCREENSHOT DI SINI: Halaman Beranda menampilkan banner atas, ringkasan kamar kosong/terisi, bar menu cepat, dan GridView daftar kamar]`
- **Penjelasan:** Menampilkan daftar seluruh kamar menggunakan `GridView.builder` yang dapat dilihat tanpa login (mode Tamu), lengkap dengan indikator warna status (hijau kosong, kuning menunggu, merah terisi) dan ringkasan pembayaran diterima untuk pemilik.

### 2. Menu Samping (Drawer)
`[TEMPEL SCREENSHOT DI SINI: Drawer terbuka menampilkan header gambar menu2.png dan daftar menu]`
- **Penjelasan:** Navigasi utama menuju Profil, Pembayaran, Laporan, Inventaris Kost, Kelola Notifikasi, dan Catatan Pemilik (Offline).

### 3. Halaman Detail Kamar & Slideshow Foto
`[TEMPEL SCREENSHOT DI SINI: Detail Kamar menampilkan slideshow foto (1/4), fasilitas, tombol Sewa / Keluarkan / Berhenti Sewa, dan tombol WhatsApp]`
- **Penjelasan:** Menerima data kamar dari `GridView` Beranda. Menampilkan slideshow hingga 4 foto, fasilitas, serta aksi sesuai peran (Sewa / Berhenti Sewa / Batalkan Pengajuan untuk penyewa; Setujui / Tolak / Keluarkan Paksa dengan alasan untuk pemilik).

### 4. Halaman Tambah / Edit Kamar
`[TEMPEL SCREENSHOT DI SINI: Form Tambah/Edit Kamar dengan preview hingga 4 foto]`
- **Penjelasan:** Form input khusus pemilik untuk menambah atau mengubah nomor, harga, fasilitas, dan maksimal 4 foto kamar dengan validasi input.

### 5. Halaman Profil & Data Diri
`[TEMPEL SCREENSHOT DI SINI: Halaman Profil menampilkan akun Google, foto profil, ringkasan data diri / form edit, daftar profil (admin), dan info KosKu]`
- **Penjelasan:** Login/logout Google, upload foto profil, pengisian data diri penyewa dengan validasi nomor WA 10–15 digit, kartu info kost + alamat, serta daftar seluruh profil pengguna khusus admin.

### 6. Halaman Pembayaran (Transparansi, QRIS/BRI & Verifikasi)
`[TEMPEL SCREENSHOT DI SINI: Halaman Pembayaran menampilkan status per kamar bulan/tahun, QRIS & No. Rekening BRI, form kirim bukti, dan riwayat pembayaran]`
- **Penjelasan:** Menampilkan transparansi status bayar per kamar (**SUDAH BAYAR / MENUNGGU / BELUM BAYAR**) dengan filter bulan & tahun, info transfer BRI & QRIS, form kirim bukti bayar rentang bulan, serta tombol Terima/Tolak oleh pemilik.

### 7. Halaman Laporan Kerusakan / Kejadian
`[TEMPEL SCREENSHOT DI SINI: Halaman Laporan menampilkan form buat laporan, daftar laporan dengan status, dan balasan pemilik]`
- **Penjelasan:** Penyewa dapat mengirim laporan disertai foto opsional, dan pemilik dapat mengubah status (`baru` -> `diproses` -> `selesai`) beserta balasan yang otomatis mengirim notifikasi ke penyewa.

### 8. Panel Notifikasi
`[TEMPEL SCREENSHOT DI SINI: Bottom sheet Notifikasi menampilkan pengingat otomatis belum bayar, kirim notifikasi manual, dan daftar notifikasi]`
- **Penjelasan:** Pemilik dapat mengirim pengingat otomatis kepada penyewa yang belum membayar pada bulan berjalan maupun notifikasi manual; penyewa menerima tanda lonceng dan dapat menandai notifikasi sudah dibaca.

### 9. Halaman Inventaris Kost (CRUD REST API)
`[TEMPEL SCREENSHOT DI SINI: Halaman Inventaris Kost menampilkan daftar barang dari REST API]`
- **Penjelasan:** Mengimplementasikan CRUD REST API (`GET`, `POST`, `PUT`, `DELETE`) dengan filter awalan `KOS-`. Semua pengguna dapat melihat daftar inventaris, sedangkan tambah/edit/hapus hanya tersedia bagi pemilik.

### 10. Halaman Catatan Pemilik (CRUD SQLite Offline)
`[TEMPEL SCREENSHOT DI SINI: Halaman Catatan Pemilik menampilkan daftar catatan offline dengan checkbox selesai]`
- **Penjelasan:** Mengimplementasikan CRUD database lokal SQLite (`sqflite`) sehingga catatan pemilik tetap tersimpan secara offline meskipun aplikasi ditutup.
