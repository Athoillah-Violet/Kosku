// Halaman profil: login/logout Google, foto profil, ringkasan & edit profil, daftar profil (admin), dan info kost.
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaC = TextEditingController();
  final _waC = TextEditingController();
  final _alamatC = TextEditingController();
  final _keperluanC = TextEditingController();

  String _fotoBase64 = '';
  bool _loading = false;
  bool _memuatProfil = false;
  bool _modeEdit = false;

  @override
  void initState() {
    super.initState();
    _muatDataDiri();
  }

  @override
  void dispose() {
    _namaC.dispose();
    _waC.dispose();
    _alamatC.dispose();
    _keperluanC.dispose();
    super.dispose();
  }

  Future<void> _muatDataDiri() async {
    final user = userSekarang;
    if (user == null) return;

    setState(() => _memuatProfil = true);
    try {
      final data = await ambilDataDiri(user.uid);
      if (data != null && mounted) {
        _namaC.text = (data['nama'] ?? '').toString();
        _waC.text = (data['wa'] ?? '').toString();
        _alamatC.text = (data['alamat'] ?? '').toString();
        _keperluanC.text = (data['keperluan'] ?? '').toString();
        _fotoBase64 = (data['foto'] ?? '').toString();
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal memuat profil: $e', error: true);
    } finally {
      if (mounted) setState(() => _memuatProfil = false);
    }
  }

  Future<void> _prosesLogin() async {
    setState(() => _loading = true);
    try {
      final user = await loginGoogle();
      if (user != null && mounted) {
        tampilPesan(context, 'Berhasil masuk sebagai ${user.email}');
        await _muatDataDiri();
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Login gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _prosesLogout() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Yakin ingin keluar dari akun Google ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _loading = true);
    try {
      await logoutGoogle();
      _namaC.clear();
      _waC.clear();
      _alamatC.clear();
      _keperluanC.clear();
      _fotoBase64 = '';
      _modeEdit = false;
      if (mounted) tampilPesan(context, 'Berhasil keluar');
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal keluar: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pilihFotoProfil() async {
    try {
      final hasil = await pilihFotoBase64();
      if (hasil != null && mounted) {
        setState(() => _fotoBase64 = hasil);
      }
    } catch (e) {
      if (mounted) tampilPesan(context, '$e', error: true);
    }
  }

  Future<void> _simpanProfil() async {
    if (!_formKey.currentState!.validate()) return;
    final user = userSekarang;
    if (user == null) return;

    setState(() => _loading = true);
    try {
      await simpanDataDiri(
        uid: user.uid,
        nama: _namaC.text.trim(),
        wa: _waC.text.trim(),
        alamat: _alamatC.text.trim(),
        keperluan: _keperluanC.text.trim(),
        email: user.email ?? '',
        foto: _fotoBase64,
      );
      if (mounted) {
        setState(() => _modeEdit = false);
        tampilPesan(context, 'Data diri berhasil disimpan');
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal menyimpan: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _barisInfo(IconData ikon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 85,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              nilai.isEmpty ? '-' : nilai,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = userSekarang;
    final tema = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Akun')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Kartu Header Akun
          Card(
            elevation: 0,
            color: tema.primaryContainer.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: user == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: tema.primary,
                              child: const Icon(
                                Icons.person_outline,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mode Tamu',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Masuk dengan Google untuk menyewa kamar, bayar, atau melapor.',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _loading ? null : _prosesLogin,
                          icon: _loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login),
                          label: const Text('Masuk dengan Google'),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: tema.primary,
                          backgroundImage: _fotoBase64.isNotEmpty
                              ? MemoryImage(base64Decode(_fotoBase64))
                              : null,
                          child: _fotoBase64.isEmpty
                              ? Icon(
                                  adalahPemilik
                                      ? Icons.verified_user
                                      : Icons.person,
                                  color: Colors.white,
                                  size: 26,
                                )
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _namaC.text.trim().isNotEmpty
                                    ? _namaC.text.trim()
                                    : (adalahPemilik
                                        ? namaPemilik
                                        : 'Pengguna'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                user.email ?? '-',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tema.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  adalahPemilik ? 'Pemilik Kost' : 'Penyewa',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Keluar',
                          onPressed: _loading ? null : _prosesLogout,
                          icon: const Icon(Icons.logout),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // Bagian Data Diri Saya (ringkas, form edit disembunyikan sampai tombol Edit ditekan)
          if (user != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _memuatProfil
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Data Diri Saya',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _loading
                                    ? null
                                    : () => setState(
                                        () => _modeEdit = !_modeEdit,
                                      ),
                                icon: Icon(
                                  _modeEdit ? Icons.close : Icons.edit_outlined,
                                  size: 18,
                                ),
                                label: Text(_modeEdit ? 'Tutup' : 'Edit Profil'),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          if (!_modeEdit) ...[
                            _barisInfo(Icons.badge_outlined, 'Nama', _namaC.text),
                            _barisInfo(Icons.phone_outlined, 'No. WA', _waC.text),
                            _barisInfo(
                              Icons.home_outlined,
                              'Alamat',
                              _alamatC.text,
                            ),
                            if (_keperluanC.text.trim().isNotEmpty)
                              _barisInfo(
                                Icons.info_outline,
                                'Keperluan',
                                _keperluanC.text,
                              ),
                          ] else
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 28,
                                        backgroundColor: tema.primaryContainer,
                                        backgroundImage: _fotoBase64.isNotEmpty
                                            ? MemoryImage(
                                                base64Decode(_fotoBase64),
                                              )
                                            : null,
                                        child: _fotoBase64.isEmpty
                                            ? const Icon(Icons.person, size: 28)
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _loading
                                              ? null
                                              : _pilihFotoProfil,
                                          icon: const Icon(Icons.photo_camera),
                                          label: Text(
                                            _fotoBase64.isEmpty
                                                ? 'Upload Foto Profil'
                                                : 'Ganti Foto Profil',
                                          ),
                                        ),
                                      ),
                                      if (_fotoBase64.isNotEmpty)
                                        IconButton(
                                          tooltip: 'Hapus Foto',
                                          onPressed: _loading
                                              ? null
                                              : () => setState(
                                                  () => _fotoBase64 = '',
                                                ),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _namaC,
                                    decoration: const InputDecoration(
                                      labelText: 'Nama Panggilan *',
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Nama panggilan wajib diisi';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _waC,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText: 'No. WhatsApp (10-15 digit) *',
                                      hintText: '08xxxxxxxxxx',
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) {
                                      final teks = (v ?? '').trim();
                                      if (teks.isEmpty) {
                                        return 'No. WhatsApp wajib diisi';
                                      }
                                      if (!RegExp(r'^[0-9]{10,15}$')
                                          .hasMatch(teks)) {
                                        return 'Isi angka 10 sampai 15 digit';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _alamatC,
                                    maxLines: 2,
                                    decoration: const InputDecoration(
                                      labelText: 'Alamat Asal *',
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Alamat wajib diisi';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _keperluanC,
                                    decoration: const InputDecoration(
                                      labelText: 'Keperluan Ngekost (opsional)',
                                      hintText: 'Contoh: Kuliah / Kerja',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton(
                                    onPressed: _loading ? null : _simpanProfil,
                                    child: _loading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text('Simpan Data Diri'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Khusus Admin/Pemilik: Daftar Semua Profil Pengguna
          if (adalahPemilik) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Daftar Profil Pengguna',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 16),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: streamSemuaUsers(),
                      builder: (context, snap) {
                        if (snap.hasError) {
                          return Text('Gagal memuat: ${snap.error}');
                        }
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final docs = snap.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return const Text('Belum ada profil pengguna.');
                        }
                        return Column(
                          children: docs.map((d) {
                            final u = d.data();
                            final nama = (u['nama'] ?? '-').toString();
                            final email = (u['email'] ?? '-').toString();
                            final wa = (u['wa'] ?? '-').toString();
                            final alamat = (u['alamat'] ?? '-').toString();
                            final keperluan =
                                (u['keperluan'] ?? '').toString().trim();
                            final fotoUser = (u['foto'] ?? '').toString();
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundImage: fotoUser.isNotEmpty
                                    ? MemoryImage(base64Decode(fotoUser))
                                    : null,
                                child: fotoUser.isEmpty
                                    ? const Icon(Icons.person_outline)
                                    : null,
                              ),
                              title: Text(
                                nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '$email\nWA: $wa • Alamat: $alamat${keperluan.isNotEmpty ? '\nKeperluan: $keperluan' : ''}',
                              ),
                              isThreeLine: true,
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Kartu Info Pemilik Kost (tombol WA hanya tampil untuk tamu/penyewa, bukan admin)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Info $namaKost',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 16),
                  _barisInfo(Icons.person_outline, 'Pemilik', namaPemilik),
                  _barisInfo(Icons.phone_outlined, 'WhatsApp', waPemilik),
                  _barisInfo(Icons.location_on_outlined, 'Alamat', alamatKost),
                  if (!adalahPemilik) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await bukaWhatsApp(
                          pesan:
                              'Halo Mas $namaPemilik, saya ingin bertanya tentang $namaKost.',
                        );
                        if (!ok && context.mounted) {
                          tampilPesan(
                            context,
                            'Tidak bisa membuka WhatsApp',
                            error: true,
                          );
                        }
                      },
                      icon: const Icon(Icons.chat),
                      label: const Text('Hubungi Pemilik via WhatsApp'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
