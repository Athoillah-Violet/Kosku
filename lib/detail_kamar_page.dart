// Halaman detail kamar: info kamar, ajukan sewa, persetujuan pemilik, dan tombol WA.
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'form_kamar_page.dart';
import 'profil_page.dart';
import 'services.dart';

class DetailKamarPage extends StatefulWidget {
  final String kamarId;
  final Map<String, dynamic> dataAwal;

  const DetailKamarPage({
    super.key,
    required this.kamarId,
    required this.dataAwal,
  });

  @override
  State<DetailKamarPage> createState() => _DetailKamarPageState();
}

class _DetailKamarPageState extends State<DetailKamarPage> {
  bool _loading = false;
  int _halamanFoto = 0;

  /// Proses penyewa mengajukan sewa kamar kosong
  Future<void> _ajukanSewa(String nomorKamar) async {
    var user = userSekarang;
    // Jika belum login, arahkan ke login Google dulu
    if (user == null) {
      setState(() => _loading = true);
      try {
        user = await loginGoogle();
      } catch (e) {
        if (mounted) tampilPesan(context, 'Login gagal: $e', error: true);
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      if (user == null) return;
    }

    // Cek kelengkapan data diri sebelum mengajukan sewa
    setState(() => _loading = true);
    try {
      final lengkap = await dataDiriLengkap(user.uid);
      if (!lengkap) {
        if (mounted) {
          setState(() => _loading = false);
          tampilPesan(
            context,
            'Lengkapi data diri dulu sebelum mengajukan sewa.',
            error: true,
          );
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfilPage()),
          );
        }
        return;
      }

      await ajukanSewaKamar(widget.kamarId, user.uid);
      if (mounted) {
        tampilPesan(
          context,
          'Pengajuan sewa Kamar $nomorKamar terkirim! Menunggu persetujuan pemilik.',
        );
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengajukan sewa: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Proses pemilik mengubah status kamar (setujui, tolak, kosongkan)
  Future<void> _ubahStatus({
    required String judulKonfirmasi,
    required String pesanKonfirmasi,
    required String statusBaru,
    required String penyewaIdBaru,
    required String pesanSukses,
  }) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judulKonfirmasi),
        content: Text(pesanKonfirmasi),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _loading = true);
    try {
      await ubahStatusKamar(
        kamarId: widget.kamarId,
        status: statusBaru,
        penyewaId: penyewaIdBaru,
      );
      if (mounted) tampilPesan(context, pesanSukses);
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengubah status: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Pemilik mengeluarkan paksa penyewa dari kamar terisi dengan alasan wajib
  Future<void> _keluarkanPaksaPenyewa(
    String nomorKamar,
    String penyewaId,
  ) async {
    final formKey = GlobalKey<FormState>();
    final alasanC = TextEditingController();

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluarkan Penyewa'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Peringatan: Penyewa di Kamar $nomorKamar akan dikeluarkan paksa dan status kamar langsung menjadi kosong.',
                style: TextStyle(color: Colors.red.shade700, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: alasanC,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan mengeluarkan *',
                  hintText: 'Contoh: Menunggak pembayaran sewa',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Alasan wajib diisi';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Keluarkan'),
          ),
        ],
      ),
    );

    if (yakin != true) {
      alasanC.dispose();
      return;
    }

    setState(() => _loading = true);
    try {
      final alasan = alasanC.text.trim();
      await ubahStatusKamar(
        kamarId: widget.kamarId,
        status: 'kosong',
        penyewaId: '',
      );
      if (penyewaId.isNotEmpty) {
        await kirimNotifikasi(
          uid: penyewaId,
          judul: 'Sewa Kamar $nomorKamar Dihentikan',
          pesan: 'Pemilik mengosongkan Kamar $nomorKamar. Alasan: $alasan',
          tipe: 'manual',
        );
      }
      if (mounted) {
        tampilPesan(
          context,
          'Penyewa dikeluarkan & Kamar $nomorKamar sekarang kosong.',
        );
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengeluarkan: $e', error: true);
    } finally {
      alasanC.dispose();
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Penyewa keluar/berhenti sewa secara sukarela (menunggu atau terisi)
  Future<void> _berhentiSewa(String nomorKamar, String statusSaatIni) async {
    final alasanC = TextEditingController();
    final isMenunggu = statusSaatIni == 'menunggu';

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMenunggu ? 'Batalkan Pengajuan' : 'Berhenti Sewa Kos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Peringatan: Jika kamu sudah melakukan pembayaran, uang yang sudah dibayarkan tidak dapat dikembalikan.',
              style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: alasanC,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Alasan keluar (opsional)',
                hintText: 'Boleh dikosongkan',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isMenunggu ? 'Ya, Batalkan' : 'Ya, Berhenti Sewa'),
          ),
        ],
      ),
    );

    if (yakin != true) {
      alasanC.dispose();
      return;
    }

    final user = userSekarang;
    if (user == null) {
      alasanC.dispose();
      return;
    }

    setState(() => _loading = true);
    try {
      final alasan = alasanC.text.trim();
      await ubahStatusKamar(
        kamarId: widget.kamarId,
        status: 'kosong',
        penyewaId: '',
      );
      await kirimLaporan(
        uid: user.uid,
        nomorKamar: nomorKamar,
        jenis: 'Lainnya',
        judul: isMenunggu
            ? 'Batal Pengajuan Kamar $nomorKamar'
            : 'Berhenti Sewa Kamar $nomorKamar',
        keterangan: alasan.isEmpty
            ? 'Penyewa menghentikan sewa secara sukarela.'
            : 'Penyewa berhenti sewa. Alasan: $alasan',
        fotoBase64: '',
      );
      if (mounted) {
        tampilPesan(
          context,
          isMenunggu
              ? 'Pengajuan sewa dibatalkan.'
              : 'Berhasil berhenti sewa Kamar $nomorKamar.',
        );
      }
    } catch (e) {
      if (mounted) {
        tampilPesan(context, 'Gagal memproses: $e', error: true);
      }
    } finally {
      alasanC.dispose();
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Pemilik menghapus kamar (hanya jika status kosong)
  Future<void> _hapusKamar(String nomorKamar) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kamar'),
        content: Text('Yakin ingin menghapus Kamar $nomorKamar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _loading = true);
    try {
      await hapusKamar(widget.kamarId);
      if (mounted) {
        tampilPesan(context, 'Kamar $nomorKamar berhasil dihapus');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal menghapus: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('kamar')
          .doc(widget.kamarId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? widget.dataAwal;
        final nomor = (data['nomor'] ?? '-').toString();
        final harga = (data['harga'] is int)
            ? data['harga'] as int
            : int.tryParse('${data['harga']}') ?? 0;
        final fasilitas = (data['fasilitas'] ?? '-').toString();
        final daftarFoto = ambilDaftarFotoKamar(data);
        final status = (data['status'] ?? 'kosong').toString();
        final penyewaId = (data['penyewaId'] ?? '').toString();
        final warnaStatus = warnaStatusKamar(status);
        final uidSaya = userSekarang?.uid;

        return Scaffold(
          appBar: AppBar(
            title: Text('Kamar $nomor'),
            actions: [
              if (adalahPemilik) ...[
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Edit Kamar',
                  onPressed: _loading
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FormKamarPage(
                              kamarId: widget.kamarId,
                              dataAwal: data,
                            ),
                          ),
                        ),
                ),
                if (status == 'kosong')
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Hapus Kamar',
                    onPressed: _loading ? null : () => _hapusKamar(nomor),
                  ),
              ],
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Slideshow foto kamar (maksimal 4 foto, geser kiri/kanan)
              Container(
                height: 230,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: daftarFoto.isEmpty
                    ? const Center(
                        child: Icon(Icons.bed, size: 64, color: Colors.grey),
                      )
                    : Stack(
                        children: [
                          PageView.builder(
                            itemCount: daftarFoto.length,
                            onPageChanged: (idx) =>
                                setState(() => _halamanFoto = idx),
                            itemBuilder: (context, idx) {
                              final imgBytes = base64Decode(daftarFoto[idx]);
                              return GestureDetector(
                                onTap: () => showDialog(
                                  context: context,
                                  builder: (ctx) => Dialog(
                                    child: InteractiveViewer(
                                      child: Image.memory(
                                        imgBytes,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                child: Image.memory(
                                  imgBytes,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              );
                            },
                          ),
                          if (daftarFoto.length > 1) ...[
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_halamanFoto + 1}/${daftarFoto.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 10,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  daftarFoto.length,
                                  (i) => Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    width: _halamanFoto == i ? 16 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _halamanFoto == i
                                          ? Colors.white
                                          : Colors.white54,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 16),

              // Nomor, Status, dan Harga
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kamar $nomor',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Chip(
                    label: Text(
                      status.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: warnaStatus,
                    side: BorderSide.none,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${formatRupiah(harga)} / bulan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),

              // Fasilitas
              const Text(
                'Fasilitas',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(fasilitas),
                ),
              ),
              const SizedBox(height: 16),

              // Info Penyewa (khusus pemilik jika status menunggu/terisi)
              if (adalahPemilik && penyewaId.isNotEmpty) ...[
                const Text(
                  'Data Calon / Penyewa',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                FutureBuilder<Map<String, dynamic>?>(
                  future: ambilDataDiri(penyewaId),
                  builder: (ctx, userSnap) {
                    if (userSnap.connectionState == ConnectionState.waiting) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: LinearProgressIndicator(),
                        ),
                      );
                    }
                    final u = userSnap.data;
                    if (u == null) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Data diri penyewa belum tersedia.'),
                        ),
                      );
                    }
                    final keperluan = (u['keperluan'] ?? '').toString().trim();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Nama: ${u['nama'] ?? '-'}'),
                            Text('WhatsApp: ${u['wa'] ?? '-'}'),
                            Text('Alamat: ${u['alamat'] ?? '-'}'),
                            if (keperluan.isNotEmpty)
                              Text('Keperluan: $keperluan'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Tombol aksi berdasarkan peran & status kamar
              if (adalahPemilik) ...[
                if (status == 'menunggu')
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _loading
                              ? null
                              : () => _ubahStatus(
                                  judulKonfirmasi: 'Tolak Pengajuan',
                                  pesanKonfirmasi:
                                      'Tolak pengajuan sewa dan kembalikan Kamar $nomor menjadi kosong?',
                                  statusBaru: 'kosong',
                                  penyewaIdBaru: '',
                                  pesanSukses: 'Pengajuan ditolak',
                                ),
                          child: const Text('Tolak'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _loading
                              ? null
                              : () => _ubahStatus(
                                  judulKonfirmasi: 'Setujui Penyewa',
                                  pesanKonfirmasi:
                                      'Setujui penyewa untuk menempati Kamar $nomor?',
                                  statusBaru: 'terisi',
                                  penyewaIdBaru: penyewaId,
                                  pesanSukses: 'Kamar $nomor disetujui (terisi)',
                                ),
                          child: const Text('Setujui'),
                        ),
                      ),
                    ],
                  ),
                if (status == 'terisi')
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
                    onPressed: _loading
                        ? null
                        : () => _keluarkanPaksaPenyewa(nomor, penyewaId),
                    icon: const Icon(Icons.person_remove_outlined),
                    label: const Text('Keluarkan Penyewa / Kosongkan'),
                  ),
              ] else ...[
                if (status == 'kosong')
                  FilledButton.icon(
                    onPressed: _loading ? null : () => _ajukanSewa(nomor),
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('Sewa Kamar Ini'),
                  ),
                if (status == 'menunggu' && penyewaId == uidSaya) ...[
                  Card(
                    color: Colors.amber.shade50,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Pengajuan sewa kamu sedang menunggu persetujuan pemilik.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    onPressed: _loading
                        ? null
                        : () => _berhentiSewa(nomor, status),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Batalkan Pengajuan Sewa'),
                  ),
                ],
                if (status == 'terisi' && penyewaId == uidSaya) ...[
                  Card(
                    color: Colors.green.shade50,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Kamu adalah penyewa aktif kamar ini.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    onPressed: _loading
                        ? null
                        : () => _berhentiSewa(nomor, status),
                    icon: const Icon(Icons.exit_to_app),
                    label: const Text('Berhenti Sewa Kos'),
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await bukaWhatsApp(
                      pesan:
                          'Halo Mas $namaPemilik, saya ingin bertanya tentang Kamar $nomor di $namaKost.',
                    );
                    if (!ok && context.mounted) {
                      tampilPesan(context, 'Tidak bisa membuka WhatsApp', error: true);
                    }
                  },
                  icon: const Icon(Icons.chat),
                  label: const Text('Tanya Pemilik via WhatsApp'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
