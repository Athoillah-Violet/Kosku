// Halaman catatan pemilik: CRUD offline menggunakan SQLite.
import 'package:flutter/material.dart';
import 'services.dart';

class CatatanPage extends StatefulWidget {
  const CatatanPage({super.key});

  @override
  State<CatatanPage> createState() => _CatatanPageState();
}

class _CatatanPageState extends State<CatatanPage> {
  List<Map<String, dynamic>> _daftar = [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muatCatatan();
  }

  Future<void> _muatCatatan() async {
    setState(() => _memuat = true);
    try {
      final data = await ambilCatatan();
      if (mounted) setState(() => _daftar = data);
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal memuat catatan: $e', error: true);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  /// Dialog tambah atau edit catatan
  Future<void> _bukaFormDialog({Map<String, dynamic>? item}) async {
    final modeEdit = item != null;
    final formKey = GlobalKey<FormState>();
    final judulC = TextEditingController(
      text: modeEdit ? '${item['judul'] ?? ''}' : '',
    );
    final isiC = TextEditingController(
      text: modeEdit ? '${item['isi'] ?? ''}' : '',
    );

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(modeEdit ? 'Edit Catatan' : 'Tambah Catatan'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: judulC,
                decoration: const InputDecoration(
                  labelText: 'Judul *',
                  hintText: 'Contoh: Cek token listrik',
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
                controller: isiC,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Isi Catatan',
                  hintText: 'Detail catatan...',
                  border: OutlineInputBorder(),
                ),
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
      judulC.dispose();
      isiC.dispose();
      return;
    }

    try {
      final judul = judulC.text.trim();
      final isi = isiC.text.trim();
      if (modeEdit) {
        await ubahCatatan(
          item['id'] as int,
          judul,
          isi,
          (item['selesai'] as int?) ?? 0,
        );
      } else {
        await tambahCatatan(judul, isi);
      }
      if (mounted) {
        tampilPesan(
          context,
          modeEdit ? 'Catatan diperbarui.' : 'Catatan ditambahkan.',
        );
      }
      await _muatCatatan();
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal menyimpan: $e', error: true);
    } finally {
      judulC.dispose();
      isiC.dispose();
    }
  }

  Future<void> _toggleSelesai(Map<String, dynamic> item) async {
    final selesaiBaru = ((item['selesai'] as int?) ?? 0) == 1 ? 0 : 1;
    try {
      await ubahCatatan(
        item['id'] as int,
        '${item['judul'] ?? ''}',
        '${item['isi'] ?? ''}',
        selesaiBaru,
      );
      await _muatCatatan();
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengubah status: $e', error: true);
    }
  }

  Future<void> _konfirmasiHapus(Map<String, dynamic> item) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan'),
        content: Text('Yakin ingin menghapus "${item['judul']}"?'),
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

    try {
      await hapusCatatan(item['id'] as int);
      if (mounted) tampilPesan(context, 'Catatan dihapus.');
      await _muatCatatan();
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal menghapus: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Pemilik (Offline)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaFormDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Catatan'),
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : _daftar.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada catatan offline.\nTekan + Catatan untuk menambah.',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _daftar.length,
                  itemBuilder: (context, index) {
                    final item = _daftar[index];
                    final selesai = ((item['selesai'] as int?) ?? 0) == 1;
                    final isi = '${item['isi'] ?? ''}'.trim();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Checkbox(
                          value: selesai,
                          onChanged: (_) => _toggleSelesai(item),
                        ),
                        title: Text(
                          '${item['judul'] ?? ''}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            decoration: selesai
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                        subtitle: isi.isEmpty ? null : Text(isi),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Edit',
                              onPressed: () => _bukaFormDialog(item: item),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              tooltip: 'Hapus',
                              onPressed: () => _konfirmasiHapus(item),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
