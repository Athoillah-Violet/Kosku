# Laporan Project Akhir Semester — Mobile Programming
**Aplikasi: KosKu (Aplikasi Sewa & Pengelolaan Kost Berbasis Flutter)**

> **Catatan Format Dokumen (untuk konversi ke Word / `.docx`):**
> - **Font:** Times New Roman
> - **Judul Utama:** 12 pt, Bold
> - **Subjudul / Poin:** 11 pt, Bold
> - **Teks Isi:** 11 pt, Regular
> - **Spasi:** 1,15 atau 1,5 (menyesuaikan agar rapi)
> - **Tabel (jika diperlukan):** Polos tanpa hiasan (garis hitam tipis standar, tanpa warna latar mencolok)
> - **Bagian `[TEMPEL SCREENSHOT DI SINI: ...]`:** Biarkan kosong berupa tempat/kotak keterangan agar mudah diisi gambar secara manual sebelum diekspor ke PDF.

## Identitas Mahasiswa
- **Nama:** Ahmad Athoillah Almadany
- **NPM:** 24670012
- **Mata Kuliah:** Mobile Programming (Project Akhir Semester)
- **Link GitHub Source Code:** https://github.com/Athoillah-Violet/Kosku.git
- **Link File APK Release:** https://drive.google.com/drive/folders/1sFuN5uiRiBXyXKZwhAG3ySJGdE7iZxUv?usp=sharing

---

## A. Deskripsi Project
**KosKu** adalah aplikasi mobile Android berbasis Flutter untuk pengelolaan dan penyewaan 1 rumah kost. Aplikasi ini dirancang sederhana, ringan, dan memiliki 3 peran pengguna:
1. **Tamu (tanpa login):** Dapat melihat daftar kamar, detail kamar, slideshow foto, profil kost, dan inventaris kost.
2. **Penyewa (login Google):** Dapat mengisi data diri & foto profil, mengajukan sewa kamar, membatalkan/berhenti sewa, mengirim bukti pembayaran (QRIS / transfer BRI), melapor kerusakan/kejadian, serta menerima notifikasi.
3. **Pemilik/Admin (login Google email pemilik):** Dapat mengelola kamar (tambah, edit, hapus, hingga 4 foto per kamar), menyetujui/menolak/mengeluarkan paksa penyewa, memverifikasi pembayaran + memantau transparansi status bayar per kamar, menanggapi laporan, mengirim notifikasi manual maupun pengingat otomatis belum bayar, mengelola inventaris kost (REST API), dan mencatat tugas pemilik secara offline (SQLite).

---

## B. Ketentuan Project (Jumlah Halaman & CRUD)
Aplikasi **KosKu** memiliki **9 halaman utama** (melebihi syarat minimal 6 halaman) yang saling terhubung melalui `Navigator.push`, `showModalBottomSheet`, dan `Drawer`:
1. `BerandaPage` (`lib/beranda_page.dart`) — Daftar kamar (`GridView`), ringkasan, menu cepat, Drawer, dan panel notifikasi.
2. `DetailKamarPage` (`lib/detail_kamar_page.dart`) — Detail kamar, slideshow foto, ajukan sewa, persetujuan, keluar paksa/berhenti sewa, dan tombol WhatsApp.
3. `FormKamarPage` (`lib/form_kamar_page.dart`) — Tambah dan edit data kamar (hingga 4 foto).
4. `ProfilPage` (`lib/profil_page.dart`) — Login/logout Google, upload foto profil, ringkasan & edit data diri, daftar semua profil pengguna (khusus pemilik), dan kartu info kost.
5. `PembayaranPage` (`lib/pembayaran_page.dart`) — Transparansi status bayar per kamar, info QRIS/BRI, kirim bukti bayar, riwayat, dan verifikasi pemilik.
6. `LaporanPage` (`lib/laporan_page.dart`) — Kirim laporan kerusakan/kejadian, daftar laporan, dan tanggapan pemilik.
7. `InventarisPage` (`lib/inventaris_page.dart`) — CRUD data barang inventaris kost via REST API.
8. `CatatanPage` (`lib/catatan_page.dart`) — CRUD catatan pemilik secara offline via SQLite.
9. Panel Notifikasi (`_PanelNotifikasi` di `lib/beranda_page.dart`) — Daftar notifikasi penyewa serta pengirim notifikasi manual & otomatis pemilik.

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
- **Aritmatika:** Menghitung saran nominal pembayaran otomatis (`_hargaKamarDipilih * jumlahBulan`) dan penjumlahan total pembayaran diterima (`total += ...`).
- **Perbandingan & Logika:** Validasi angka harga (`angka == null || angka <= 0`), batas total karakter base64 (`totalKarakter > 700000`), filter awalan `KOS-` (`!name.startsWith(prefixInventaris)`), dan deteksi peran pemilik:
```dart
bool get adalahPemilik {
  final email = userSekarang?.email;
  return email != null && email.toLowerCase() == emailPemilik.toLowerCase();
}
```

### 4. Struktur Kondisi (`if-else` & `switch-case`)
`switch-case` digunakan pada `warnaStatusKamar(status)` di `lib/services.dart` untuk menentukan warna status kamar, sedangkan `if-else` membedakan tampilan Tamu, Penyewa, dan Pemilik:
```dart
Color warnaStatusKamar(String status) {
  switch (status) {
    case 'kosong': return Colors.green;
    case 'menunggu': return Colors.amber.shade700;
    case 'terisi': return Colors.red;
    default: return Colors.grey;
  }
}
```

### 5. Navigasi Flutter
Perpindahan antarhalaman menggunakan `Navigator.push` dengan `MaterialPageRoute`, `Navigator.pop` untuk menutup halaman/dialog/drawer, serta `showModalBottomSheet` untuk panel notifikasi.

### 6. Flutter Forms dan Validasi Input
Form validasi diterapkan pada `lib/profil_page.dart`, `lib/form_kamar_page.dart`, `lib/pembayaran_page.dart`, dan `lib/laporan_page.dart`. Contoh validasi nomor WhatsApp (wajib 10–15 digit angka) di `lib/profil_page.dart`:
```dart
validator: (v) {
  final teks = (v ?? '').trim();
  if (teks.isEmpty) return 'No. WhatsApp wajib diisi';
  if (!RegExp(r'^[0-9]{10,15}$').hasMatch(teks)) {
    return 'Isi angka 10 sampai 15 digit';
  }
  return null;
},
```

### 7. ListView, GridView, dan Transfer Data Antarhalaman
- **`GridView.builder` (`lib/beranda_page.dart`):** Menampilkan daftar kamar dalam grid 2 kolom.
- **`ListView.builder`:** Menampilkan riwayat pembayaran (`lib/pembayaran_page.dart`), daftar laporan (`lib/laporan_page.dart`), inventaris (`lib/inventaris_page.dart`), dan catatan offline (`lib/catatan_page.dart`).
- **Transfer Data Antarhalaman:** Saat kartu kamar di `GridView` diketuk, `kamarId` dan `dataAwal` dikirim ke `DetailKamarPage`:
```dart
GridView.builder(
  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.82,
  ),
  itemCount: daftarKamar.length,
  itemBuilder: (context, index) {
    final doc = daftarKamar[index];
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailKamarPage(kamarId: doc.id, dataAwal: doc.data()),
        ),
      ),
      child: Card(/* ... */),
    );
  },
)
```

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

1. **CRUD 1 — Firebase Cloud Firestore (`lib/services.dart`):**
   Mengelola koleksi `users`, `kamar`, `pembayaran`, `laporan`, dan `notifikasi` secara real-time dengan `StreamBuilder`:
   ```dart
   Future<void> ajukanSewaKamar(String kamarId, String uid) async {
     await FirebaseFirestore.instance.collection('kamar').doc(kamarId).update({
       'status': 'menunggu',
       'penyewaId': uid,
     });
   }
   ```

2. **CRUD 2 — REST API (`lib/inventaris_page.dart` & `lib/services.dart`):**
   Mengelola inventaris barang kost ke endpoint `https://mathalibulhudamlonggo.com/api/index.php` (`GET`, `POST`, `PUT`, `DELETE`) dengan filter awalan `KOS-`:
   ```dart
   Future<void> tambahInventaris(String nama, int jumlah) async {
     final res = await http.post(
       Uri.parse(apiInventarisUrl),
       headers: {'Content-Type': 'application/json'},
       body: jsonEncode({'name': '$prefixInventaris$nama', 'quantity': jumlah}),
     );
     if (res.statusCode < 200 || res.statusCode >= 300) {
       throw Exception('Gagal menambah barang (${res.statusCode})');
     }
   }
   ```

3. **CRUD 3 — Local Database SQLite (`lib/catatan_page.dart` & `lib/services.dart`):**
   Mengelola catatan pemilik secara **100% offline** pada tabel `catatan(id, judul, isi, selesai)` di `kosku.db`:
   ```dart
   Future<void> tambahCatatan(String judul, String isi) async {
     final db = await _bukaDb();
     await db.insert('catatan', {'judul': judul, 'isi': isi, 'selesai': 0});
   }
   ```

---

## E. Fitur Tambahan di Luar Ketentuan Soal (Nilai Bonus)
Untuk meningkatkan kegunaan aplikasi secara nyata, ditambahkan beberapa fitur pelengkap:
1. **Multi-Peran & Keamanan Firestore Rules:** Memisahkan hak akses Tamu, Penyewa, dan Pemilik langsung di aplikasi maupun server Rules Firestore.
2. **Multi-Foto Kamar (Maksimal 4 Foto) + Slideshow & Zoom:** Penyewa dapat menggeser hingga 4 foto kamar (`PageView.builder`) dan mengetuk gambar untuk memperbesar (`InteractiveViewer`).
3. **Transparansi Pembayaran per Kamar & Info QRIS/BRI:** Menampilkan status bayar tiap kamar (`SUDAH BAYAR`, `MENUNGGU`, `BELUM BAYAR`) dengan filter Bulan & Tahun, gambar QRIS yang bisa diperbesar, salin nomor rekening BRI, serta pilihan rentang bulan bayar dengan kalkulasi nominal otomatis.
4. **Notifikasi In-App Real-Time (Otomatis & Manual):** Pemilik dapat mengirim pengingat otomatis ke seluruh penyewa aktif yang belum membayar bulan berjalan, mengirim notifikasi manual, serta otomatis mengirim notifikasi saat membalas laporan.
5. **Keluarkan Paksa & Berhenti Sewa Sukarela:** Pemilik dapat mengeluarkan paksa penyewa (wajib mengisi alasan dan mengirim notifikasi), sementara penyewa dapat membatalkan pengajuan atau berhenti sewa dengan peringatan uang tidak kembali serta alasan opsional yang tercatat di laporan.
6. **Integrasi WhatsApp (`url_launcher`):** Tombol chat langsung ke WhatsApp pemilik dengan pesan otomatis sesuai konteks kamar/kost.

---

## F. Screenshot Aplikasi dan Penjelasan Singkat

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
