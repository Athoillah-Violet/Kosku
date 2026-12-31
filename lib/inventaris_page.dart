// Halaman inventaris barang kost: CRUD menggunakan REST API.
import 'package:flutter/material.dart';
import 'services.dart';

class InventarisPage extends StatefulWidget {
  const InventarisPage({super.key});

  @override
  State<InventarisPage> createState() => _InventarisPageState();
}

class _InventarisPageState extends State<InventarisPage> {
  List<Map<String, dynamic>> _daftar = [];
  bool _memuat = true;
  bool _proses = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      final data = await ambilInventaris();
      if (mounted) setState(() => _daftar = data);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  /// Dialog tambah atau edit barang inventaris
  Future<void> _bukaFormDialog({Map<String, dynamic>? item}) async {
    final modeEdit = item != null;
    final formKey = GlobalKey<FormState>();
    final namaC = TextEditingController(
      text: modeEdit ? '${item['nama']}' : '',
    );
    final jumlahC = TextEditingController(
      text: modeEdit ? '${item['jumlah']}' : '1',
    );

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(modeEdit ? 'Edit Barang' : 'Tambah Barang'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: namaC,
                decoration: const InputDecoration(
                  labelText: 'Nama Barang *',
                  hintText: 'Contoh: Kasur, Lemari, Kipas',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama barang wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: jumlahC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Jumlah *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final angka = int.tryParse((v ?? '').trim());
                  if (angka == null || angka < 0) {
                    return 'Masukkan angka 0 atau lebih';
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
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (simpan != true) {
      namaC.dispose();
      jumlahC.dispose();
      return;
    }

    setState(() => _proses = true);
    try {
      final nama = namaC.text.trim();
      final jumlah = int.parse(jumlahC.text.trim());
      if (modeEdit) {
        await ubahInventaris('${item['id']}', nama, jumlah);
      } else {
        await tambahInventaris(nama, jumlah);
      }
      if (mounted) {
        tampilPesan(
          context,
          modeEdit ? 'Barang berhasil diubah.' : 'Barang berhasil ditambahkan.',
        );
      }
      await _muatData();
    } catch (e) {
      if (mounted) tampilPesan(context, '$e', error: true);
    } finally {
      namaC.dispose();
      jumlahC.dispose();
      if (mounted) setState(() => _proses = false);
    }
  }

  Future<void> _konfirmasiHapus(Map<String, dynamic> item) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Barang'),
        content: Text('Yakin ingin menghapus "${item['nama']}"?'),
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

    setState(() => _proses = true);
    try {
      await hapusInventaris('${item['id']}');
      if (mounted) tampilPesan(context, 'Barang berhasil dihapus.');
      await _muatData();
    } catch (e) {
      if (mounted) tampilPesan(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris Kost (API)'),
        actions: [
          IconButton(
            onPressed: _memuat || _proses ? null : _muatData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
          ),
        ],
      ),
      floatingActionButton: adalahPemilik
          ? FloatingActionButton.extended(
              onPressed: _proses ? null : () => _bukaFormDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Barang'),
            )
          : null,
      body: Column(
        children: [
          if (_proses) const LinearProgressIndicator(),
          Expanded(
            child: _memuat
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _muatData,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _daftar.isEmpty
                        ? const Center(
                            child: Text(
                              'Belum ada data inventaris KosKu.\nTekan + Barang untuk menambah.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _muatData,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _daftar.length,
                              itemBuilder: (context, index) {
                                final item = _daftar[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      child: Icon(Icons.inventory_2_outlined),
                                    ),
                                    title: Text(
                                      '${item['nama']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text('Jumlah: ${item['jumlah']}'),
                                    trailing: adalahPemilik
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.edit_outlined),
                                                tooltip: 'Edit',
                                                onPressed: _proses
                                                    ? null
                                                    : () => _bukaFormDialog(
                                                        item: item),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  color: Colors.red,
                                                ),
                                                tooltip: 'Hapus',
                                                onPressed: _proses
                                                    ? null
                                                    : () =>
                                                        _konfirmasiHapus(item),
                                              ),
                                            ],
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
