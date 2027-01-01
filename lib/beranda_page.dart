// Halaman utama: GridView kamar, ringkasan, notifikasi, dan menu navigasi (Drawer).
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'catatan_page.dart';
import 'detail_kamar_page.dart';
import 'form_kamar_page.dart';
import 'inventaris_page.dart';
import 'laporan_page.dart';
import 'pembayaran_page.dart';
import 'profil_page.dart';
import 'services.dart';

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  Future<void> _bukaProfil() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilPage()),
    );
    if (mounted) setState(() {});
  }

  /// Panel notifikasi untuk Pemilik (atur otomatis & kirim manual) dan Penyewa (baca)
  void _bukaPanelNotifikasi() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (ctx, scrollC) => _PanelNotifikasi(scrollController: scrollC),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = userSekarang;

    return Scaffold(
      appBar: AppBar(
        title: const Text(namaKost),
        actions: [
          if (user != null)
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: streamNotifikasi(),
              builder: (context, notifSnap) {
                final belumDibaca = (notifSnap.data?.docs ?? [])
                    .where((d) => d.data()['dibaca'] != true)
                    .length;
                return IconButton(
                  onPressed: _bukaPanelNotifikasi,
                  tooltip: adalahPemilik ? 'Kelola Notifikasi' : 'Notifikasi',
                  icon: Badge(
                    isLabelVisible: !adalahPemilik && belumDibaca > 0,
                    label: Text('$belumDibaca'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                );
              },
            ),
          IconButton(
            onPressed: _bukaProfil,
            icon: const Icon(Icons.person),
            tooltip: 'Profil & Akun',
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/menu2.png'),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      namaKost,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(blurRadius: 6, color: Colors.black54),
                        ],
                      ),
                    ),
                    Text(
                      user == null
                          ? 'Mode Tamu'
                          : (adalahPemilik
                              ? 'Pemilik: ${user.email}'
                              : 'Penyewa: ${user.email}'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        shadows: [
                          Shadow(blurRadius: 6, color: Colors.black54),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profil & Akun'),
              onTap: () {
                Navigator.pop(context);
                _bukaProfil();
              },
            ),
            if (user != null) ...[
              ListTile(
                leading: const Icon(Icons.payment),
                title: const Text('Pembayaran'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PembayaranPage()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.report_problem_outlined),
                title: const Text('Laporan'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LaporanPage()),
                  );
                },
              ),
            ],
            // Inventaris kost bisa dilihat semua orang (tamu, penyewa, pemilik)
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: const Text('Inventaris Kost'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const InventarisPage()),
                );
              },
            ),
            if (adalahPemilik) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Kelola Notifikasi'),
                onTap: () {
                  Navigator.pop(context);
                  _bukaPanelNotifikasi();
                },
              ),
              ListTile(
                leading: const Icon(Icons.note_alt_outlined),
                title: const Text('Catatan Pemilik (Offline)'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CatatanPage()),
                  );
                },
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: adalahPemilik
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FormKamarPage()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Kamar'),
            )
          : null,
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/background.png'),
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            opacity: 0.38,
          ),
        ),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: streamKamar(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          final daftarKamar = List.of(docs)
            ..sort((a, b) => (a.data()['nomor'] ?? '')
                .toString()
                .compareTo((b.data()['nomor'] ?? '').toString()));

          final jumlahKosong = daftarKamar
              .where((d) => d.data()['status'] == 'kosong')
              .length;
          final jumlahTerisi = daftarKamar
              .where((d) => d.data()['status'] == 'terisi')
              .length;

          return ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: [
              // Banner gambar menu atas (ala referensi tema)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      Image.asset(
                        'assets/menu_atas.png',
                        height: 135,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E324B).withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            user == null
                                ? 'Mode Tamu'
                                : (adalahPemilik ? 'Pemilik Kost' : 'Penyewa'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Ringkasan jumlah kamar + total pembayaran diterima (khusus pemilik)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _KartuAngka(
                              label: 'Kosong',
                              nilai: '$jumlahKosong',
                              warna: Colors.green,
                            ),
                            _KartuAngka(
                              label: 'Terisi',
                              nilai: '$jumlahTerisi',
                              warna: Colors.red,
                            ),
                            _KartuAngka(
                              label: 'Total Kamar',
                              nilai: '${daftarKamar.length}',
                              warna: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                        if (adalahPemilik) ...[
                          const Divider(height: 16),
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('pembayaran')
                                .where('status', isEqualTo: 'diterima')
                                .snapshots(),
                            builder: (ctx, bayarSnap) {
                              int total = 0;
                              for (final d in bayarSnap.data?.docs ?? []) {
                                final nom = d.data()['nominal'];
                                total += (nom is int)
                                    ? nom
                                    : int.tryParse('$nom') ?? 0;
                              }
                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total Pembayaran Diterima:',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    formatRupiah(total),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // Bar menu cepat bergaya ikon bersih (ala referensi tema)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (user != null) ...[
                        _TombolMenuCepat(
                          ikon: Icons.payment,
                          label: 'Bayar',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PembayaranPage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TombolMenuCepat(
                          ikon: Icons.report_problem_outlined,
                          label: 'Lapor',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LaporanPage(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      _TombolMenuCepat(
                        ikon: Icons.inventory_2_outlined,
                        label: 'Inventaris',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const InventarisPage(),
                          ),
                        ),
                      ),
                      if (adalahPemilik) ...[
                        const SizedBox(width: 8),
                        _TombolMenuCepat(
                          ikon: Icons.note_alt_outlined,
                          label: 'Catatan',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CatatanPage(),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 8),
                      _TombolMenuCepat(
                        ikon: Icons.person_outline,
                        label: 'Profil',
                        onTap: _bukaProfil,
                      ),
                    ],
                  ),
                ),
              ),

              // GridView daftar kamar (ikut ter-scroll bersama banner & ringkasan)
              if (daftarKamar.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48, horizontal: 16),
                  child: Center(
                    child: Text(
                      'Belum ada data kamar.\nPemilik dapat menambahkan kamar dari tombol +.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  itemCount: daftarKamar.length,
                  itemBuilder: (context, index) {
                          final doc = daftarKamar[index];
                          final data = doc.data();
                          final nomor = (data['nomor'] ?? '-').toString();
                          final harga = (data['harga'] is int)
                              ? data['harga'] as int
                              : int.tryParse('${data['harga']}') ?? 0;
                          final daftarFoto = ambilDaftarFotoKamar(data);
                          final foto =
                              daftarFoto.isNotEmpty ? daftarFoto.first : '';
                          final status =
                              (data['status'] ?? 'kosong').toString();
                          final warna = warnaStatusKamar(status);

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailKamarPage(
                                  kamarId: doc.id,
                                  dataAwal: data,
                                ),
                              ),
                            ),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: foto.isNotEmpty
                                        ? Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              Image.memory(
                                                base64Decode(foto),
                                                fit: BoxFit.cover,
                                              ),
                                              if (daftarFoto.length > 1)
                                                Positioned(
                                                  right: 6,
                                                  bottom: 6,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black54,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        8,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const Icon(
                                                          Icons.photo_library,
                                                          size: 12,
                                                          color: Colors.white,
                                                        ),
                                                        const SizedBox(
                                                          width: 3,
                                                        ),
                                                        Text(
                                                          '${daftarFoto.length}',
                                                          style:
                                                              const TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          )
                                        : Container(
                                            color: Colors.grey.shade200,
                                            child: const Icon(
                                              Icons.bed,
                                              size: 42,
                                              color: Colors.grey,
                                            ),
                                          ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Kamar $nomor',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: warna,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                status,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${formatRupiah(harga)}/bln',
                                          style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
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
      ),
    );
  }
}

class _KartuAngka extends StatelessWidget {
  final String label;
  final String nilai;
  final Color warna;

  const _KartuAngka({
    required this.label,
    required this.nilai,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          nilai,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: warna,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _TombolMenuCepat extends StatelessWidget {
  final IconData ikon;
  final String label;
  final VoidCallback onTap;

  const _TombolMenuCepat({
    required this.ikon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFCFE2F6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 18, color: const Color(0xFF128AFA)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E324B),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet notifikasi (Pemilik: atur otomatis & kirim manual; Penyewa: baca)
class _PanelNotifikasi extends StatefulWidget {
  final ScrollController scrollController;

  const _PanelNotifikasi({required this.scrollController});

  @override
  State<_PanelNotifikasi> createState() => _PanelNotifikasiState();
}

class _PanelNotifikasiState extends State<_PanelNotifikasi> {
  final _judulC = TextEditingController();
  final _pesanC = TextEditingController();
  String? _uidTujuan;
  bool _proses = false;

  @override
  void dispose() {
    _judulC.dispose();
    _pesanC.dispose();
    super.dispose();
  }

  Future<void> _kirimOtomatis() async {
    setState(() => _proses = true);
    try {
      final jumlah = await kirimPengingatBelumBayarOtomatis();
      if (mounted) {
        tampilPesan(
          context,
          jumlah == 0
              ? 'Semua penyewa aktif sudah bayar bulan ini.'
              : 'Pengingat otomatis terkirim ke $jumlah penyewa.',
        );
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengirim: $e', error: true);
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  Future<void> _kirimManual() async {
    if (_uidTujuan == null ||
        _judulC.text.trim().isEmpty ||
        _pesanC.text.trim().isEmpty) {
      tampilPesan(context, 'Pilih penerima, judul, dan pesan.', error: true);
      return;
    }

    setState(() => _proses = true);
    try {
      await kirimNotifikasi(
        uid: _uidTujuan!,
        judul: _judulC.text.trim(),
        pesan: _pesanC.text.trim(),
        tipe: 'manual',
      );
      _judulC.clear();
      _pesanC.clear();
      if (mounted) tampilPesan(context, 'Notifikasi manual terkirim.');
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengirim: $e', error: true);
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              adalahPemilik ? 'Kelola Notifikasi' : 'Notifikasi Saya',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        const Divider(),

        if (adalahPemilik) ...[
          // Tombol pengingat otomatis untuk penyewa yang belum bayar bulan ini
          FilledButton.icon(
            onPressed: _proses ? null : _kirimOtomatis,
            icon: const Icon(Icons.notifications_active),
            label: const Text('Kirim Pengingat Otomatis (Belum Bayar)'),
          ),
          const SizedBox(height: 12),

          // Form kirim notifikasi manual ke penyewa
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Kirim Notifikasi Manual',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: streamSemuaUsers(),
                    builder: (context, userSnap) {
                      final users = (userSnap.data?.docs ?? [])
                          .where(
                            (d) =>
                                (d.data()['email'] ?? '').toString() !=
                                emailPemilik,
                          )
                          .toList();
                      if (users.isEmpty) {
                        return const Text('Belum ada akun penyewa terdaftar.');
                      }
                      if (_uidTujuan == null ||
                          !users.any((u) => u.id == _uidTujuan)) {
                        _uidTujuan = users.first.id;
                      }
                      return DropdownButtonFormField<String>(
                        initialValue: _uidTujuan,
                        decoration: const InputDecoration(
                          labelText: 'Penerima',
                          border: OutlineInputBorder(),
                        ),
                        items: users.map((u) {
                          final nama = (u.data()['nama'] ?? '').toString();
                          final email = (u.data()['email'] ?? '').toString();
                          return DropdownMenuItem(
                            value: u.id,
                            child: Text(
                              nama.isNotEmpty ? '$nama ($email)' : email,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _uidTujuan = v),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _judulC,
                    decoration: const InputDecoration(
                      labelText: 'Judul Notifikasi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _pesanC,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Isi Pesan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonal(
                    onPressed: _proses ? null : _kirimManual,
                    child: const Text('Kirim Notifikasi'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Riwayat Notifikasi Terkirim',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
        ],

        // Daftar Notifikasi
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: streamNotifikasi(),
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
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('Belum ada notifikasi.')),
              );
            }

            return Column(
              children: docs.map((doc) {
                final data = doc.data();
                final judul = (data['judul'] ?? '-').toString();
                final pesan = (data['pesan'] ?? '').toString();
                final tipe = (data['tipe'] ?? 'manual').toString();
                final dibaca = data['dibaca'] == true;

                return Card(
                  color: !adalahPemilik && !dibaca
                      ? Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: 0.4)
                      : null,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      tipe == 'otomatis'
                          ? Icons.schedule_send
                          : (tipe == 'laporan'
                              ? Icons.report_outlined
                              : Icons.notifications),
                    ),
                    title: Text(
                      judul,
                      style: TextStyle(
                        fontWeight:
                            dibaca ? FontWeight.normal : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(pesan),
                    trailing: adalahPemilik
                        ? IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () => hapusNotifikasi(doc.id),
                          )
                        : (!dibaca
                            ? TextButton(
                                onPressed: () =>
                                    tandaiNotifikasiDibaca(doc.id),
                                child: const Text('Tandai Dibaca'),
                              )
                            : const Icon(
                                Icons.done_all,
                                size: 18,
                                color: Colors.green,
                              )),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
