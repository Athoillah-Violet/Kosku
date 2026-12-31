// Konstanta pemilik, autentikasi Google, Firestore, REST API, dan SQLite.
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';

// Data pemilik kost (satu tempat agar mudah diubah)
const String namaKost = 'KosKu';
const String namaPemilik = 'Athoillah';
const String waPemilik = '085643322270';
const String waLinkPemilik = 'https://wa.me/6285643322270';
const String emailPemilik = 'athoillahalma836@gmail.com';
const String alamatKost =
    'RT.03/RW.01, Wonokerto, Kec. Bancak, Kabupaten Semarang, Jawa Tengah 50182.';
const String noRekBriPemilik = '6046 0102 5901 536';

// Web Client ID dari Firebase Console -> Authentication -> Google Sign-In
const String webClientId =
    '920853684952-3hv5249kq3esjs23uq0ujhe7oicc2j86.apps.googleusercontent.com';

// Penanda agar GoogleSignIn.initialize hanya dipanggil sekali
bool _googleSiap = false;

/// Mengambil user Firebase yang sedang login (null jika tamu)
User? get userSekarang => FirebaseAuth.instance.currentUser;

/// Mengecek apakah user yang login adalah pemilik kost
bool get adalahPemilik {
  final email = userSekarang?.email;
  return email != null && email.toLowerCase() == emailPemilik.toLowerCase();
}

/// Login dengan akun Google lalu masuk ke Firebase Auth
Future<User?> loginGoogle() async {
  if (!_googleSiap) {
    await GoogleSignIn.instance.initialize(serverClientId: webClientId);
    _googleSiap = true;
  }

  try {
    final GoogleSignInAccount akun = await GoogleSignIn.instance.authenticate();
    final String? idToken = akun.authentication.idToken;
    if (idToken == null) {
      throw Exception('Token Google tidak ditemukan. Periksa Web Client ID.');
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final hasil = await FirebaseAuth.instance.signInWithCredential(credential);
    return hasil.user;
  } on GoogleSignInException catch (e) {
    // Jika pengguna membatalkan popup login, kembalikan null tanpa error
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return null;
    }
    rethrow;
  }
}

/// Logout dari Firebase Auth dan Google Sign-In
Future<void> logoutGoogle() async {
  await FirebaseAuth.instance.signOut();
  if (_googleSiap) {
    await GoogleSignIn.instance.signOut();
  }
}

/// Mengambil data diri pengguna dari koleksi Firestore users/{uid}
Future<Map<String, dynamic>?> ambilDataDiri(String uid) async {
  final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
  return doc.data();
}

/// Menyimpan data diri pengguna ke koleksi Firestore users/{uid}
Future<void> simpanDataDiri({
  required String uid,
  required String nama,
  required String wa,
  required String alamat,
  required String keperluan,
  required String email,
  String foto = '',
}) async {
  await FirebaseFirestore.instance.collection('users').doc(uid).set({
    'nama': nama,
    'wa': wa,
    'alamat': alamat,
    'keperluan': keperluan,
    'email': email,
    'foto': foto,
  }, SetOptions(merge: true));
}

/// Mengecek apakah data diri wajib (nama, wa, alamat) sudah diisi
Future<bool> dataDiriLengkap(String uid) async {
  final data = await ambilDataDiri(uid);
  if (data == null) return false;
  final nama = (data['nama'] ?? '').toString().trim();
  final wa = (data['wa'] ?? '').toString().trim();
  final alamat = (data['alamat'] ?? '').toString().trim();
  return nama.isNotEmpty && wa.isNotEmpty && alamat.isNotEmpty;
}

/// Membuka aplikasi WhatsApp menuju nomor pemilik kost
Future<bool> bukaWhatsApp({String? pesan}) async {
  final url = (pesan != null && pesan.isNotEmpty)
      ? '$waLinkPemilik?text=${Uri.encodeComponent(pesan)}'
      : waLinkPemilik;
  final uri = Uri.parse(url);
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Menampilkan pesan singkat (SnackBar) untuk sukses atau error
void tampilPesan(BuildContext context, String pesan, {bool error = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(pesan),
      backgroundColor: error ? Colors.red.shade700 : null,
    ),
  );
}

/// Memformat angka menjadi format Rupiah sederhana (contoh: Rp 500.000)
String formatRupiah(int angka) {
  final str = angka.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return 'Rp $str';
}

/// Warna status kamar: hijau kosong, kuning menunggu, merah terisi
Color warnaStatusKamar(String status) {
  switch (status) {
    case 'kosong':
      return Colors.green;
    case 'menunggu':
      return Colors.amber.shade700;
    case 'terisi':
      return Colors.red;
    default:
      return Colors.grey;
  }
}

/// Memilih foto dari galeri lalu mengubahnya ke Base64 terkompresi
Future<String?> pilihFotoBase64({
  double maxWidth = 600,
  int imageQuality = 45,
}) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: maxWidth,
    imageQuality: imageQuality,
  );
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  final hasil = base64Encode(bytes);
  // Batas aman agar tidak melebihi limit dokumen Firestore 1 MiB
  if (hasil.length > 700000) {
    throw Exception('Ukuran foto terlalu besar (maksimal 700.000 karakter).');
  }
  return hasil;
}

/// Mengambil daftar foto kamar (mendukung format baru `fotos` & format lama `foto`)
List<String> ambilDaftarFotoKamar(Map<String, dynamic> data) {
  final rawList = data['fotos'];
  if (rawList is List && rawList.isNotEmpty) {
    return rawList
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();
  }
  final tunggal = (data['foto'] ?? '').toString();
  if (tunggal.isNotEmpty) return [tunggal];
  return [];
}

// --- Operasi Firestore Kamar ---

Stream<QuerySnapshot<Map<String, dynamic>>> streamKamar() {
  return FirebaseFirestore.instance.collection('kamar').snapshots();
}

Future<void> tambahKamar({
  required String nomor,
  required int harga,
  required String fasilitas,
  required List<String> fotos,
}) async {
  await FirebaseFirestore.instance.collection('kamar').add({
    'nomor': nomor,
    'harga': harga,
    'fasilitas': fasilitas,
    'foto': fotos.isNotEmpty ? fotos.first : '',
    'fotos': fotos,
    'status': 'kosong',
    'penyewaId': '',
  });
}

Future<void> editKamar({
  required String kamarId,
  required String nomor,
  required int harga,
  required String fasilitas,
  required List<String> fotos,
}) async {
  await FirebaseFirestore.instance.collection('kamar').doc(kamarId).update({
    'nomor': nomor,
    'harga': harga,
    'fasilitas': fasilitas,
    'foto': fotos.isNotEmpty ? fotos.first : '',
    'fotos': fotos,
  });
}

Future<void> hapusKamar(String kamarId) async {
  await FirebaseFirestore.instance.collection('kamar').doc(kamarId).delete();
}

/// Penyewa mengajukan sewa kamar kosong (sesuai aturan Firestore Rules)
Future<void> ajukanSewaKamar(String kamarId, String uid) async {
  await FirebaseFirestore.instance.collection('kamar').doc(kamarId).update({
    'status': 'menunggu',
    'penyewaId': uid,
  });
}

/// Pemilik menyetujui, menolak, atau mengosongkan kamar
Future<void> ubahStatusKamar({
  required String kamarId,
  required String status,
  required String penyewaId,
}) async {
  await FirebaseFirestore.instance.collection('kamar').doc(kamarId).update({
    'status': status,
    'penyewaId': penyewaId,
  });
}

// --- Operasi Firestore Pembayaran ---

/// Stream pembayaran: pemilik melihat semua, penyewa melihat miliknya saja
Stream<QuerySnapshot<Map<String, dynamic>>> streamPembayaran() {
  final col = FirebaseFirestore.instance.collection('pembayaran');
  if (adalahPemilik) {
    return col.snapshots();
  }
  final uid = userSekarang?.uid ?? '';
  return col.where('uid', isEqualTo: uid).snapshots();
}

Future<void> kirimPembayaran({
  required String uid,
  required String kamarId,
  required String nomorKamar,
  required String bulan,
  required int tahun,
  required int nominal,
  required String buktiBase64,
}) async {
  await FirebaseFirestore.instance.collection('pembayaran').add({
    'uid': uid,
    'kamarId': kamarId,
    'nomorKamar': nomorKamar,
    'bulan': bulan,
    'tahun': tahun,
    'nominal': nominal,
    'bukti': buktiBase64,
    'status': 'menunggu',
    'dibuat': FieldValue.serverTimestamp(),
  });
}

Future<void> verifikasiPembayaran({
  required String pembayaranId,
  required String statusBaru,
}) async {
  await FirebaseFirestore.instance
      .collection('pembayaran')
      .doc(pembayaranId)
      .update({'status': statusBaru});
}

// --- Operasi Firestore Laporan ---

/// Stream laporan: pemilik melihat semua, penyewa melihat miliknya saja
Stream<QuerySnapshot<Map<String, dynamic>>> streamLaporan() {
  final col = FirebaseFirestore.instance.collection('laporan');
  if (adalahPemilik) {
    return col.snapshots();
  }
  final uid = userSekarang?.uid ?? '';
  return col.where('uid', isEqualTo: uid).snapshots();
}

Future<void> kirimLaporan({
  required String uid,
  required String nomorKamar,
  required String jenis,
  required String judul,
  required String keterangan,
  required String fotoBase64,
}) async {
  await FirebaseFirestore.instance.collection('laporan').add({
    'uid': uid,
    'nomorKamar': nomorKamar,
    'jenis': jenis,
    'judul': judul,
    'keterangan': keterangan,
    'foto': fotoBase64,
    'status': 'baru',
    'balasan': '',
    'dibuat': FieldValue.serverTimestamp(),
  });
}

Future<void> tanggapiLaporan({
  required String laporanId,
  required String statusBaru,
  required String balasan,
}) async {
  await FirebaseFirestore.instance.collection('laporan').doc(laporanId).update({
    'status': statusBaru,
    'balasan': balasan,
  });
}

// --- Operasi REST API Inventaris ---

const String apiInventarisUrl = 'https://mathalibulhudamlonggo.com/api/index.php';
const String prefixInventaris = 'KOS-';

/// Mengambil data inventaris dari REST API dan memfilter hanya awalan KOS-
Future<List<Map<String, dynamic>>> ambilInventaris() async {
  final res = await http.get(Uri.parse(apiInventarisUrl));
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw Exception('Gagal memuat data (${res.statusCode})');
  }
  final body = jsonDecode(res.body);
  final List<dynamic> mentah = (body is Map && body['data'] is List)
      ? body['data'] as List<dynamic>
      : [];

  final List<Map<String, dynamic>> hasil = [];
  for (final item in mentah) {
    if (item is! Map) continue;
    final name = (item['name'] ?? '').toString();
    // Hanya tampilkan data milik KosKu (berawalan KOS-)
    if (!name.startsWith(prefixInventaris)) continue;
    hasil.add({
      'id': (item['id'] ?? '').toString(),
      'nama': name.substring(prefixInventaris.length),
      'jumlah': int.tryParse('${item['quantity']}') ?? 0,
    });
  }
  return hasil;
}

Future<void> tambahInventaris(String nama, int jumlah) async {
  final res = await http.post(
    Uri.parse(apiInventarisUrl),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'name': '$prefixInventaris$nama',
      'quantity': jumlah,
    }),
  );
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw Exception('Gagal menambah barang (${res.statusCode})');
  }
}

Future<void> ubahInventaris(String id, String nama, int jumlah) async {
  final res = await http.put(
    Uri.parse('$apiInventarisUrl?id=$id'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'name': '$prefixInventaris$nama',
      'quantity': jumlah,
    }),
  );
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw Exception('Gagal mengubah barang (${res.statusCode})');
  }
}

Future<void> hapusInventaris(String id) async {
  final res = await http.delete(Uri.parse('$apiInventarisUrl?id=$id'));
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw Exception('Gagal menghapus barang (${res.statusCode})');
  }
}

// --- Operasi SQLite Catatan Pemilik (Offline) ---

Database? _dbLokal;

Future<Database> _bukaDb() async {
  if (_dbLokal != null) return _dbLokal!;
  final folderDb = await getDatabasesPath();
  final lokasi = p.join(folderDb, 'kosku.db');
  _dbLokal = await openDatabase(
    lokasi,
    version: 1,
    onCreate: (db, version) async {
      await db.execute(
        'CREATE TABLE catatan(id INTEGER PRIMARY KEY AUTOINCREMENT, judul TEXT, isi TEXT, selesai INTEGER)',
      );
    },
  );
  return _dbLokal!;
}

Future<List<Map<String, dynamic>>> ambilCatatan() async {
  final db = await _bukaDb();
  return db.query('catatan', orderBy: 'id DESC');
}

Future<void> tambahCatatan(String judul, String isi) async {
  final db = await _bukaDb();
  await db.insert('catatan', {
    'judul': judul,
    'isi': isi,
    'selesai': 0,
  });
}

Future<void> ubahCatatan(int id, String judul, String isi, int selesai) async {
  final db = await _bukaDb();
  await db.update(
    'catatan',
    {'judul': judul, 'isi': isi, 'selesai': selesai},
    where: 'id = ?',
    whereArgs: [id],
  );
}

Future<void> hapusCatatan(int id) async {
  final db = await _bukaDb();
  await db.delete('catatan', where: 'id = ?', whereArgs: [id]);
}

// --- Operasi Firestore Profil Semua Pengguna & Notifikasi ---

/// Stream semua profil pengguna (khusus pemilik)
Stream<QuerySnapshot<Map<String, dynamic>>> streamSemuaUsers() {
  return FirebaseFirestore.instance.collection('users').snapshots();
}

/// Stream notifikasi: pemilik melihat semua, penyewa melihat miliknya saja
Stream<QuerySnapshot<Map<String, dynamic>>> streamNotifikasi() {
  final col = FirebaseFirestore.instance.collection('notifikasi');
  if (adalahPemilik) {
    return col.snapshots();
  }
  final uid = userSekarang?.uid ?? '';
  return col.where('uid', isEqualTo: uid).snapshots();
}

/// Mengirim notifikasi ke penyewa (khusus pemilik)
Future<void> kirimNotifikasi({
  required String uid,
  required String judul,
  required String pesan,
  String tipe = 'manual',
}) async {
  await FirebaseFirestore.instance.collection('notifikasi').add({
    'uid': uid,
    'judul': judul,
    'pesan': pesan,
    'tipe': tipe,
    'dibaca': false,
    'dibuat': FieldValue.serverTimestamp(),
  });
}

Future<void> tandaiNotifikasiDibaca(String notifId) async {
  await FirebaseFirestore.instance
      .collection('notifikasi')
      .doc(notifId)
      .update({'dibaca': true});
}

Future<void> hapusNotifikasi(String notifId) async {
  await FirebaseFirestore.instance
      .collection('notifikasi')
      .doc(notifId)
      .delete();
}

/// Mengirim pengingat otomatis ke semua penyewa aktif yang belum bayar bulan ini
Future<int> kirimPengingatBelumBayarOtomatis() async {
  const daftarBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final sekarang = DateTime.now();
  final bulanIni = daftarBulan[sekarang.month - 1];
  final tahunIni = sekarang.year;

  final kamarTerisiSnap = await FirebaseFirestore.instance
      .collection('kamar')
      .where('status', isEqualTo: 'terisi')
      .get();

  final pembayaranDiterimaSnap = await FirebaseFirestore.instance
      .collection('pembayaran')
      .where('status', isEqualTo: 'diterima')
      .get();

  int terkirim = 0;
  for (final kDoc in kamarTerisiSnap.docs) {
    final kData = kDoc.data();
    final penyewaId = (kData['penyewaId'] ?? '').toString();
    final nomorKamar = (kData['nomor'] ?? '-').toString();
    if (penyewaId.isEmpty) continue;

    final sudahBayar = pembayaranDiterimaSnap.docs.any((pDoc) {
      final p = pDoc.data();
      final pUid = (p['uid'] ?? '').toString();
      final pTahun = (p['tahun'] is int)
          ? p['tahun'] as int
          : int.tryParse('${p['tahun']}') ?? 0;
      final pBulan = (p['bulan'] ?? '').toString();
      return pUid == penyewaId &&
          pTahun == tahunIni &&
          pBulan.contains(bulanIni);
    });

    if (!sudahBayar) {
      await kirimNotifikasi(
        uid: penyewaId,
        judul: 'Pengingat Bayar Kamar $nomorKamar',
        pesan:
            'Pembayaran sewa Kamar $nomorKamar untuk bulan $bulanIni $tahunIni belum tercatat. Silakan transfer dan kirim bukti di menu Pembayaran.',
        tipe: 'otomatis',
      );
      terkirim++;
    }
  }
  return terkirim;
}
