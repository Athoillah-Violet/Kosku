// Halaman form tambah dan edit data kamar (khusus pemilik, maksimal 4 foto).
import 'dart:convert';
import 'package:flutter/material.dart';
import 'services.dart';

class FormKamarPage extends StatefulWidget {
  final String? kamarId;
  final Map<String, dynamic>? dataAwal;

  const FormKamarPage({super.key, this.kamarId, this.dataAwal});

  @override
  State<FormKamarPage> createState() => _FormKamarPageState();
}

class _FormKamarPageState extends State<FormKamarPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomorC = TextEditingController();
  final _hargaC = TextEditingController();
  final _fasilitasC = TextEditingController();

  List<String> _daftarFoto = [];
  bool _loading = false;

  bool get _modeEdit => widget.kamarId != null;

  @override
  void initState() {
    super.initState();
    final data = widget.dataAwal;
    if (data != null) {
      _nomorC.text = (data['nomor'] ?? '').toString();
      _hargaC.text = (data['harga'] ?? '').toString();
      _fasilitasC.text = (data['fasilitas'] ?? '').toString();
      _daftarFoto = ambilDaftarFotoKamar(data);
    }
  }

  @override
  void dispose() {
    _nomorC.dispose();
    _hargaC.dispose();
    _fasilitasC.dispose();
    super.dispose();
  }

  Future<void> _tambahFoto() async {
    if (_daftarFoto.length >= 4) {
      tampilPesan(context, 'Maksimal 4 foto per kamar.', error: true);
      return;
    }
    try {
      // Kompresi lebih ringan agar maksimal 4 foto aman di 1 dokumen Firestore
      final hasil = await pilihFotoBase64(maxWidth: 500, imageQuality: 40);
      if (hasil == null || !mounted) return;

      final totalKarakter =
          _daftarFoto.fold<int>(0, (sum, s) => sum + s.length) + hasil.length;
      if (totalKarakter > 700000) {
        tampilPesan(
          context,
          'Total ukuran semua foto melebihi batas Firestore. Coba foto lain yang lebih kecil.',
          error: true,
        );
        return;
      }

      setState(() => _daftarFoto.add(hasil));
    } catch (e) {
      if (mounted) tampilPesan(context, '$e', error: true);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final nomor = _nomorC.text.trim();
      final harga = int.parse(_hargaC.text.trim());
      final fasilitas = _fasilitasC.text.trim();

      if (_modeEdit) {
        await editKamar(
          kamarId: widget.kamarId!,
          nomor: nomor,
          harga: harga,
          fasilitas: fasilitas,
          fotos: _daftarFoto,
        );
      } else {
        await tambahKamar(
          nomor: nomor,
          harga: harga,
          fasilitas: fasilitas,
          fotos: _daftarFoto,
        );
      }

      if (mounted) {
        tampilPesan(
          context,
          _modeEdit ? 'Kamar berhasil diperbarui' : 'Kamar berhasil ditambahkan',
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal menyimpan: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeEdit ? 'Edit Kamar' : 'Tambah Kamar'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Foto Kamar (${_daftarFoto.length}/4)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (_daftarFoto.length < 4)
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _tambahFoto,
                    icon: const Icon(Icons.add_a_photo, size: 18),
                    label: const Text('Tambah Foto'),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (_daftarFoto.isEmpty)
              GestureDetector(
                onTap: _loading ? null : _tambahFoto,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo, size: 38, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Ketuk untuk pilih foto kamar (maks. 4, opsional)'),
                    ],
                  ),
                ),
              )
            else
              SizedBox(
                height: 130,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _daftarFoto.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Stack(
                        alignment: Alignment.topRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              base64Decode(_daftarFoto[index]),
                              width: 150,
                              height: 130,
                              fit: BoxFit.cover,
                            ),
                          ),
                          IconButton.filled(
                            iconSize: 16,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            onPressed: _loading
                                ? null
                                : () => setState(
                                    () => _daftarFoto.removeAt(index),
                                  ),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nomorC,
              decoration: const InputDecoration(
                labelText: 'Nomor Kamar *',
                hintText: 'Contoh: A1 atau 01',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Nomor kamar wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _hargaC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga per Bulan (Rp) *',
                hintText: 'Contoh: 500000',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final angka = int.tryParse((v ?? '').trim());
                if (angka == null || angka <= 0) {
                  return 'Masukkan harga berupa angka lebih dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _fasilitasC,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Fasilitas *',
                hintText: 'Contoh: Kasur, Lemari, Meja, WiFi',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Fasilitas wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),

            FilledButton(
              onPressed: _loading ? null : _simpan,
              child: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_modeEdit ? 'Simpan Perubahan' : 'Tambah Kamar'),
            ),
          ],
        ),
      ),
    );
  }
}
