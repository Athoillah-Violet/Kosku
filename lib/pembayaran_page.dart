// Halaman pembayaran: info rekening/QRIS, kirim bukti bayar, riwayat, dan verifikasi.
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services.dart';

const List<String> _daftarBulan = [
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

class PembayaranPage extends StatefulWidget {
  const PembayaranPage({super.key});

  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _PembayaranPageState extends State<PembayaranPage> {
  final _formKey = GlobalKey<FormState>();
  final _nominalC = TextEditingController();
  final _tahunC = TextEditingController(text: '${DateTime.now().year}');

  int _bulanMulaiIdx = DateTime.now().month - 1;
  int _bulanSampaiIdx = DateTime.now().month - 1;
  int _cekBulanIdx = DateTime.now().month - 1;
  int _cekTahun = DateTime.now().year;
  int _hargaKamarDipilih = 0;

  String _buktiBase64 = '';
  String? _kamarIdDipilih;
  String _nomorKamarDipilih = '';
  bool _loading = false;

  @override
  void dispose() {
    _nominalC.dispose();
    _tahunC.dispose();
    super.dispose();
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'diterima':
        return Colors.green;
      case 'ditolak':
        return Colors.red;
      default:
        return Colors.amber.shade700;
    }
  }

  /// Menghitung saran nominal otomatis sesuai jumlah bulan yang dipilih
  void _hitungNominalOtomatis() {
    if (_hargaKamarDipilih <= 0) return;
    final jumlahBulan = (_bulanSampaiIdx - _bulanMulaiIdx + 1).clamp(1, 12);
    _nominalC.text = '${_hargaKamarDipilih * jumlahBulan}';
  }

  Future<void> _pilihBukti() async {
    try {
      final hasil = await pilihFotoBase64();
      if (hasil != null && mounted) {
        setState(() => _buktiBase64 = hasil);
      }
    } catch (e) {
      if (mounted) tampilPesan(context, '$e', error: true);
    }
  }

  Future<void> _kirim() async {
    if (!_formKey.currentState!.validate()) return;
    if (_kamarIdDipilih == null) {
      tampilPesan(context, 'Pilih kamar terlebih dahulu.', error: true);
      return;
    }
    if (_buktiBase64.isEmpty) {
      tampilPesan(context, 'Foto bukti transfer wajib dipilih.', error: true);
      return;
    }

    final user = userSekarang;
    if (user == null) return;

    final teksBulan = _bulanMulaiIdx == _bulanSampaiIdx
        ? _daftarBulan[_bulanMulaiIdx]
        : '${_daftarBulan[_bulanMulaiIdx]} - ${_daftarBulan[_bulanSampaiIdx]}';

    setState(() => _loading = true);
    try {
      await kirimPembayaran(
        uid: user.uid,
        kamarId: _kamarIdDipilih!,
        nomorKamar: _nomorKamarDipilih,
        bulan: teksBulan,
        tahun: int.parse(_tahunC.text.trim()),
        nominal: int.parse(_nominalC.text.trim()),
        buktiBase64: _buktiBase64,
      );
      if (mounted) {
        setState(() => _buktiBase64 = '');
        tampilPesan(context, 'Bukti pembayaran berhasil dikirim.');
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengirim: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifikasi(String id, String statusBaru) async {
    final label = statusBaru == 'diterima' ? 'Terima' : 'Tolak';
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$label Pembayaran'),
        content: Text('Yakin ingin menandai pembayaran ini sebagai $statusBaru?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _loading = true);
    try {
      await verifikasiPembayaran(pembayaranId: id, statusBaru: statusBaru);
      if (mounted) tampilPesan(context, 'Pembayaran ditandai $statusBaru.');
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal verifikasi: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _lihatBuktiDialog(String buktiBase64, String judul) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul),
        content: buktiBase64.isEmpty
            ? const Text('Tidak ada foto bukti.')
            : SingleChildScrollView(
                child: Image.memory(
                  base64Decode(buktiBase64),
                  fit: BoxFit.contain,
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  /// Kartu informasi rekening BRI & QRIS pemilik untuk memudahkan transfer
  Widget _kartuInfoTransfer() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tujuan Pembayaran',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bank BRI',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        SelectableText(
                          noRekBriPemilik,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text('a.n. $namaPemilik'),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin No. Rekening',
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text: noRekBriPemilik.replaceAll(' ', ''),
                        ),
                      );
                      if (mounted) {
                        tampilPesan(context, 'No. rekening BRI disalin.');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Atau scan QRIS KosKu (ketuk gambar untuk memperbesar):',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('QRIS KosKu'),
                  content: Image.asset('assets/qris_kosku.png', fit: BoxFit.contain),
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
                child: Image.asset(
                  'assets/qris_kosku.png',
                  height: 200,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Form kirim bukti bayar (khusus penyewa yang sudah disetujui menempati kamar)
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
                'Kamu belum menempati kamar yang disetujui. Ajukan sewa kamar dulu untuk mengirim bukti bayar.',
              ),
            ),
          );
        }

        // Pilih kamar pertama secara otomatis jika belum ada yang dipilih
        if (_kamarIdDipilih == null ||
            !kamarSaya.any((d) => d.id == _kamarIdDipilih)) {
          final pertama = kamarSaya.first;
          _kamarIdDipilih = pertama.id;
          _nomorKamarDipilih = (pertama.data()['nomor'] ?? '-').toString();
          final harga = pertama.data()['harga'];
          _hargaKamarDipilih =
              (harga is int) ? harga : int.tryParse('$harga') ?? 0;
          if (_nominalC.text.isEmpty) {
            _hitungNominalOtomatis();
          }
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
                    'Kirim Bukti Pembayaran',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: _kamarIdDipilih,
                    decoration: const InputDecoration(
                      labelText: 'Kamar',
                      border: OutlineInputBorder(),
                    ),
                    items: kamarSaya.map((d) {
                      final nomor = (d.data()['nomor'] ?? '-').toString();
                      return DropdownMenuItem(
                        value: d.id,
                        child: Text('Kamar $nomor'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      final doc = kamarSaya.firstWhere((d) => d.id == val);
                      final harga = doc.data()['harga'];
                      setState(() {
                        _kamarIdDipilih = val;
                        _nomorKamarDipilih =
                            (doc.data()['nomor'] ?? '-').toString();
                        _hargaKamarDipilih =
                            (harga is int) ? harga : int.tryParse('$harga') ?? 0;
                        _hitungNominalOtomatis();
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  // Pilihan rentang bulan (Dari Bulan - Sampai Bulan)
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _bulanMulaiIdx,
                          decoration: const InputDecoration(
                            labelText: 'Dari Bulan',
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(
                            _daftarBulan.length,
                            (i) => DropdownMenuItem(
                              value: i,
                              child: Text(_daftarBulan[i]),
                            ),
                          ),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _bulanMulaiIdx = v;
                              if (_bulanSampaiIdx < _bulanMulaiIdx) {
                                _bulanSampaiIdx = _bulanMulaiIdx;
                              }
                              _hitungNominalOtomatis();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _bulanSampaiIdx,
                          decoration: const InputDecoration(
                            labelText: 'Sampai Bulan',
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(
                            _daftarBulan.length - _bulanMulaiIdx,
                            (offset) {
                              final idx = _bulanMulaiIdx + offset;
                              return DropdownMenuItem(
                                value: idx,
                                child: Text(_daftarBulan[idx]),
                              );
                            },
                          ),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _bulanSampaiIdx = v;
                              _hitungNominalOtomatis();
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _tahunC,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Tahun',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final th = int.tryParse((v ?? '').trim());
                            if (th == null || th < 2020 || th > 2100) {
                              return 'Tahun tidak valid';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _nominalC,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Nominal (Rp) *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final nom = int.tryParse((v ?? '').trim());
                            if (nom == null || nom <= 0) {
                              return 'Nominal tidak valid';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: _loading ? null : _pilihBukti,
                    icon: const Icon(Icons.upload_file),
                    label: Text(
                      _buktiBase64.isEmpty
                          ? 'Pilih Foto Bukti Transfer *'
                          : 'Foto Bukti Dipilih (Ketuk untuk ganti)',
                    ),
                  ),
                  if (_buktiBase64.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        base64Decode(_buktiBase64),
                        height: 140,
                        fit: BoxFit.cover,
                      ),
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
                        : const Text('Kirim Bukti Bayar'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Kartu transparansi status pembayaran per kamar (bisa pilih bulan & tahun) + tombol auto notif
  Widget _kartuTransparansiBulanIni(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> daftarPembayaran,
  ) {
    final bulanDipilih = _daftarBulan[_cekBulanIdx];
    final tahunDipilih = _cekTahun;
    final uidSaya = userSekarang?.uid ?? '';
    final tahunSekarang = DateTime.now().year;
    final daftarTahun = [tahunSekarang - 1, tahunSekarang, tahunSekarang + 1];

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('kamar')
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

        var kamarTerisi = List.of(kamarSnap.data?.docs ?? [])
          ..sort((a, b) => (a.data()['nomor'] ?? '')
              .toString()
              .compareTo((b.data()['nomor'] ?? '').toString()));

        if (!adalahPemilik) {
          kamarTerisi = kamarTerisi
              .where((d) => d.data()['penyewaId'] == uidSaya)
              .toList();
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Status Pembayaran per Kamar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                // Pemilik/penyewa bisa pilih bulan & tahun untuk mengecek tunggakan bulan lalu
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<int>(
                        initialValue: _cekBulanIdx,
                        isDense: true,
                        decoration: const InputDecoration(
                          labelText: 'Bulan',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          _daftarBulan.length,
                          (i) => DropdownMenuItem(
                            value: i,
                            child: Text(_daftarBulan[i]),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) setState(() => _cekBulanIdx = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        initialValue: _cekTahun,
                        isDense: true,
                        decoration: const InputDecoration(
                          labelText: 'Tahun',
                          border: OutlineInputBorder(),
                        ),
                        items: daftarTahun
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text('$t'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _cekTahun = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (kamarTerisi.isEmpty)
                  const Text('Belum ada kamar terisi.')
                else
                  ...kamarTerisi.map((kDoc) {
                    final kData = kDoc.data();
                    final nomor = (kData['nomor'] ?? '-').toString();
                    final penyewaId = (kData['penyewaId'] ?? '').toString();

                    final bayarBulanIni = daftarPembayaran.where((pDoc) {
                      final p = pDoc.data();
                      final pUid = (p['uid'] ?? '').toString();
                      final pKamarId = (p['kamarId'] ?? '').toString();
                      final pTahun = (p['tahun'] is int)
                          ? p['tahun'] as int
                          : int.tryParse('${p['tahun']}') ?? 0;
                      final pBulan = (p['bulan'] ?? '').toString();
                      return (pKamarId == kDoc.id || pUid == penyewaId) &&
                          pTahun == tahunDipilih &&
                          pBulan.contains(bulanDipilih);
                    }).toList();

                    String labelStatus = 'BELUM BAYAR';
                    Color warna = Colors.red;
                    if (bayarBulanIni.any((p) => p.data()['status'] == 'diterima')) {
                      labelStatus = 'SUDAH BAYAR';
                      warna = Colors.green;
                    } else if (bayarBulanIni
                        .any((p) => p.data()['status'] == 'menunggu')) {
                      labelStatus = 'MENUNGGU';
                      warna = Colors.amber.shade700;
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Kamar $nomor',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: warna,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              labelStatus,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                if (adalahPemilik && kamarTerisi.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loading ? null : _kirimAutoNotif,
                    icon: const Icon(Icons.notifications_active),
                    label: const Text('Kirim Auto Notif Belum Bayar'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _kirimAutoNotif() async {
    setState(() => _loading = true);
    try {
      final jml = await kirimPengingatBelumBayarOtomatis();
      if (mounted) {
        tampilPesan(
          context,
          jml == 0
              ? 'Semua penyewa sudah bayar bulan ini.'
              : 'Auto notif terkirim ke $jml penyewa yang belum bayar.',
        );
      }
    } catch (e) {
      if (mounted) {
        tampilPesan(context, 'Gagal kirim notif: $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: streamPembayaran(),
        builder: (context, snapshot) {
          final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.of(
            snapshot.data?.docs ?? const [],
          )..sort((a, b) {
              final ta = a.data()['dibuat'] as Timestamp?;
              final tb = b.data()['dibuat'] as Timestamp?;
              return (tb?.millisecondsSinceEpoch ?? 0)
                  .compareTo(ta?.millisecondsSinceEpoch ?? 0);
            });

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _kartuTransparansiBulanIni(docs),
              const SizedBox(height: 16),

              if (!adalahPemilik) ...[
                _kartuInfoTransfer(),
                const SizedBox(height: 16),
                _bagianFormPenyewa(),
                const SizedBox(height: 20),
              ],

              const Text(
                'Riwayat Pembayaran',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              if (snapshot.hasError)
                Text('Gagal memuat: ${snapshot.error}')
              else if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (docs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada data pembayaran.'),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final nomorKamar = (data['nomorKamar'] ?? '-').toString();
                    final bulan = (data['bulan'] ?? '-').toString();
                    final tahun = (data['tahun'] ?? '-').toString();
                    final nominal = (data['nominal'] is int)
                        ? data['nominal'] as int
                        : int.tryParse('${data['nominal']}') ?? 0;
                    final status = (data['status'] ?? 'menunggu').toString();
                    final bukti = (data['bukti'] ?? '').toString();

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
                                    'Kamar $nomorKamar • $bulan $tahun',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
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
                              formatRupiah(nominal),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _lihatBuktiDialog(
                                    bukti,
                                    'Bukti Kamar $nomorKamar ($bulan $tahun)',
                                  ),
                                  icon: const Icon(Icons.image, size: 18),
                                  label: const Text('Lihat Bukti'),
                                ),
                                if (adalahPemilik && status == 'menunggu') ...[
                                  const Spacer(),
                                  TextButton(
                                    onPressed: _loading
                                        ? null
                                        : () => _verifikasi(doc.id, 'ditolak'),
                                    child: const Text(
                                      'Tolak',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  FilledButton(
                                    onPressed: _loading
                                        ? null
                                        : () => _verifikasi(doc.id, 'diterima'),
                                    child: const Text('Terima'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
