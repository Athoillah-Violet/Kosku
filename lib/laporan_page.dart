// Halaman laporan: kirim laporan kerusakan/kejadian dan tanggapan pemilik.
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services.dart';

const List<String> _daftarJenisLaporan = ['Kerusakan', 'Kejadian', 'Lainnya'];
const List<String> _daftarStatusLaporan = ['baru', 'diproses', 'selesai'];

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  final _formKey = GlobalKey<FormState>();
  final _judulC = TextEditingController();
  final _keteranganC = TextEditingController();

  String _jenis = _daftarJenisLaporan.first;
  String _fotoBase64 = '';
  String? _nomorKamarDipilih;
  bool _loading = false;

  @override
  void dispose() {
    _judulC.dispose();
    _keteranganC.dispose();
    super.dispose();
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'selesai':
        return Colors.green;
      case 'diproses':
        return Colors.amber.shade700;
      default:
        return Colors.red;
    }
  }

  Future<void> _pilihFoto() async {
    try {
      final hasil = await pilihFotoBase64();
      if (hasil != null && mounted) {
        setState(() => _fotoBase64 = hasil);
      }
    } catch (e) {
      if (mounted) tampilPesan(context, '$e', error: true);
    }
  }

  Future<void> _kirim() async {
    if (!_formKey.currentState!.validate()) return;
    if (_nomorKamarDipilih == null) {
      tampilPesan(context, 'Kamar belum dipilih.', error: true);
      return;
    }
    final user = userSekarang;
    if (user == null) return;

    setState(() => _loading = true);
    try {
      await kirimLaporan(
        uid: user.uid,
        nomorKamar: _nomorKamarDipilih!,
        jenis: _jenis,
        judul: _judulC.text.trim(),
        keterangan: _keteranganC.text.trim(),
        fotoBase64: _fotoBase64,
      );
      if (mounted) {
        _judulC.clear();
        _keteranganC.clear();
        setState(() => _fotoBase64 = '');
        tampilPesan(context, 'Laporan berhasil dikirim.');
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengirim laporan: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Dialog untuk pemilik mengubah status dan memberi balasan singkat
  Future<void> _bukaDialogTanggapan(
    String laporanId,
    String uidPenyewa,
    String judulLaporan,
    String statusSaatIni,
    String balasanSaatIni,
  ) async {
    String statusDipilih = _daftarStatusLaporan.contains(statusSaatIni)
        ? statusSaatIni
        : 'baru';
    final balasanC = TextEditingController(text: balasanSaatIni);

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Tanggapi Laporan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: statusDipilih,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: _daftarStatusLaporan
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setStateDialog(() => statusDipilih = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: balasanC,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Balasan Singkat',
                  hintText: 'Contoh: Segera diperbaiki besok pagi',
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
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (simpan != true) {
      balasanC.dispose();
      return;
    }

    setState(() => _loading = true);
    try {
      final teksBalasan = balasanC.text.trim();
      await tanggapiLaporan(
        laporanId: laporanId,
        statusBaru: statusDipilih,
        balasan: teksBalasan,
      );
      // Kirim notifikasi ke penyewa bahwa laporannya sudah ditanggapi
      if (uidPenyewa.isNotEmpty) {
        await kirimNotifikasi(
          uid: uidPenyewa,
          judul: 'Laporan "$judulLaporan" ($statusDipilih)',
          pesan: teksBalasan.isEmpty
              ? 'Status laporan kamu diperbarui menjadi $statusDipilih.'
              : 'Balasan pemilik: $teksBalasan',
          tipe: 'laporan',
        );
      }
      if (mounted) tampilPesan(context, 'Tanggapan laporan & notifikasi terkirim.');
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal menyimpan: $e', error: true);
    } finally {
      balasanC.dispose();
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Form kirim laporan (khusus penyewa yang kamarnya sudah disetujui)
  Widget _bagianFormPenyewa() {
    final uid = userSekarang?.uid ?? '';
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('kamar')
          .where('penyewaId', isEqualTo: uid)
          .where('status', isEqualTo: 'terisi')
          .snapshots(),
      builder: (context, kamarSnap) {
        if (kamarSnap.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            ),
          );
        }

        final kamarSaya = kamarSnap.data?.docs ?? [];
        if (kamarSaya.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Kamu belum menempati kamar yang disetujui. Ajukan sewa kamar dulu untuk mengirim laporan.',
              ),
            ),
          );
        }

        final daftarNomor = kamarSaya
            .map((d) => (d.data()['nomor'] ?? '-').toString())
            .toList();
        if (_nomorKamarDipilih == null ||
            !daftarNomor.contains(_nomorKamarDipilih)) {
          _nomorKamarDipilih = daftarNomor.first;
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Buat Laporan Baru',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _nomorKamarDipilih,
                          decoration: const InputDecoration(
                            labelText: 'Kamar',
                            border: OutlineInputBorder(),
                          ),
                          items: daftarNomor
                              .map(
                                (n) => DropdownMenuItem(
                                  value: n,
                                  child: Text('Kamar $n'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _nomorKamarDipilih = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _jenis,
                          decoration: const InputDecoration(
                            labelText: 'Jenis',
                            border: OutlineInputBorder(),
                          ),
                          items: _daftarJenisLaporan
                              .map(
                                (j) => DropdownMenuItem(
                                  value: j,
                                  child: Text(j),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _jenis = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _judulC,
                    decoration: const InputDecoration(
                      labelText: 'Judul Laporan *',
                      hintText: 'Contoh: Keran air bocor',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Judul wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _keteranganC,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Keterangan *',
                      hintText: 'Jelaskan kondisi atau keluhan secara singkat',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Keterangan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: _loading ? null : _pilihFoto,
                    icon: const Icon(Icons.add_a_photo),
                    label: Text(
                      _fotoBase64.isEmpty
                          ? 'Tambah Foto (opsional)'
                          : 'Foto Dipilih (Ketuk untuk ganti)',
                    ),
                  ),
                  if (_fotoBase64.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Stack(
                      alignment: Alignment.topRight,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(_fotoBase64),
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        IconButton.filled(
                          onPressed: _loading
                              ? null
                              : () => setState(() => _fotoBase64 = ''),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),

                  FilledButton(
                    onPressed: _loading ? null : _kirim,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Kirim Laporan'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!adalahPemilik) ...[
            _bagianFormPenyewa(),
            const SizedBox(height: 20),
          ],

          const Text(
            'Daftar Laporan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: streamLaporan(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Gagal memuat: ${snapshot.error}');
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = List.of(snapshot.data?.docs ?? [])
                ..sort((a, b) {
                  final ta = a.data()['dibuat'] as Timestamp?;
                  final tb = b.data()['dibuat'] as Timestamp?;
                  return (tb?.millisecondsSinceEpoch ?? 0)
                      .compareTo(ta?.millisecondsSinceEpoch ?? 0);
                });

              if (docs.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada laporan.'),
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final nomorKamar = (data['nomorKamar'] ?? '-').toString();
                  final jenis = (data['jenis'] ?? '-').toString();
                  final judul = (data['judul'] ?? '-').toString();
                  final keterangan = (data['keterangan'] ?? '').toString();
                  final foto = (data['foto'] ?? '').toString();
                  final status = (data['status'] ?? 'baru').toString();
                  final balasan = (data['balasan'] ?? '').toString().trim();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Kamar $nomorKamar • $jenis',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                                backgroundColor: _warnaStatus(status),
                                side: BorderSide.none,
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            judul,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(keterangan),
                          if (foto.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text(judul),
                                  content: Image.memory(
                                    base64Decode(foto),
                                    fit: BoxFit.contain,
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Tutup'),
                                    ),
                                  ],
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  base64Decode(foto),
                                  height: 120,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ],
                          if (balasan.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('Balasan Pemilik: $balasan'),
                            ),
                          ],
                          if (adalahPemilik) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.tonalIcon(
                                onPressed: _loading
                                    ? null
                                    : () => _bukaDialogTanggapan(
                                        doc.id,
                                        (data['uid'] ?? '').toString(),
                                        judul,
                                        status,
                                        balasan,
                                      ),
                                icon: const Icon(Icons.reply, size: 18),
                                label: const Text('Tanggapi'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
