import 'package:flutter/material.dart';
import 'services/order_service.dart';
import 'services/notification_service.dart';

class AdminOrderPage extends StatefulWidget {
  const AdminOrderPage({super.key});

  @override
  State<AdminOrderPage> createState() => _AdminOrderPageState();
}

class _AdminOrderPageState extends State<AdminOrderPage> {
  final OrderService orderService = OrderService();

  List<Map<String, dynamic>> daftarPesanan = [];
  bool sedangMemuat = true;

  final Set<String> sedangUpdate = {};

  static const Color warnaUtama = Color(0xFFB71C1C);

  final List<String> pilihanStatus = [
    'Menunggu',
    'Diproses',
    'Sedang Dikirim',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    muatPesanan();
  }

  // Memuat semua pesanan
  Future<void> muatPesanan() async {
    if (mounted) {
      setState(() {
        sedangMemuat = true;
      });
    }

    try {
      final data = await orderService.ambilPesanan();

      if (!mounted) return;

      setState(() {
        daftarPesanan = data.reversed.toList();
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil pesanan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Mengubah status pesanan
  Future<void> ubahStatusPesanan(
      String idPesanan,
      String statusBaru,
      ) async {
    if (idPesanan.isEmpty || sedangUpdate.contains(idPesanan)) {
      return;
    }

    setState(() {
      sedangUpdate.add(idPesanan);
    });

    try {
      await orderService.ubahStatus(
        idPesanan: idPesanan,
        statusBaru: statusBaru,
      );

      if (!mounted) return;

      setState(() {
        final index = daftarPesanan.indexWhere(
              (pesanan) => pesanan['id'].toString() == idPesanan,
        );

        if (index != -1) {
          daftarPesanan[index]['status'] = statusBaru;
        }
      });

      try {
        await NotificationService.tampilkan(
          judul: 'Status Pesanan Diperbarui',
          pesan: 'Pesanan $idPesanan sekarang berstatus $statusBaru.',
        );
      } catch (_) {
        // Status tetap tersimpan meskipun notifikasi gagal.
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status berhasil diubah menjadi $statusBaru'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          sedangUpdate.remove(idPesanan);
        });
      }
    }
  }

  // Format rupiah
  String rupiah(dynamic angka) {
    final nilai = int.tryParse(angka.toString()) ?? 0;

    return 'Rp ${nilai.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
    )}';
  }

  // Format tanggal
  String formatTanggal(dynamic tanggal) {
    try {
      final date = DateTime.parse(tanggal.toString());

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '-';
    }
  }

  // Warna status
  Color warnaStatus(String status) {
    switch (status) {
      case 'Menunggu':
        return const Color(0xFFFFE6CC);
      case 'Diproses':
        return const Color(0xFFD6EAF8);
      case 'Sedang Dikirim':
        return const Color(0xFFFFF0C2);
      case 'Selesai':
        return const Color(0xFFD5F5E3);
      default:
        return Colors.grey.shade200;
    }
  }

  Color warnaTeksStatus(String status) {
    switch (status) {
      case 'Menunggu':
        return Colors.brown;
      case 'Diproses':
        return Colors.blue.shade800;
      case 'Sedang Dikirim':
        return Colors.orange.shade900;
      case 'Selesai':
        return Colors.green.shade800;
      default:
        return Colors.black;
    }
  }

  // Tampilan rating pelanggan
  Widget tampilanRating(Map<String, dynamic> pesanan) {
    final rating = int.tryParse(
      pesanan['rating']?.toString() ?? '',
    );

    final ulasan = pesanan['ulasan']?.toString() ?? '';

    if (rating == null || rating < 1 || rating > 5) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.star_border,
              color: Colors.grey,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pelanggan belum memberikan penilaian.',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.amber.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Penilaian Pelanggan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              ...List.generate(5, (index) {
                return Icon(
                  index < rating
                      ? Icons.star
                      : Icons.star_border,
                  color: Colors.amber.shade700,
                  size: 23,
                );
              }),
              const SizedBox(width: 8),
              Text(
                '$rating/5',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (ulasan.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"$ulasan"',
              style: const TextStyle(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Kartu pesanan
  Widget kartuPesanan(Map<String, dynamic> pesanan) {
    final items = pesanan['items'] is List
        ? pesanan['items'] as List
        : [];

    final idPesanan = pesanan['id']?.toString() ?? '';

    final status = pesanan['status']?.toString() ?? 'Menunggu';

    final statusValid = pilihanStatus.contains(status)
        ? status
        : 'Menunggu';

    final sedangDiproses = sedangUpdate.contains(idPesanan);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Identitas pelanggan
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(
                    Icons.person,
                    color: warnaUtama,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pesanan['nama_pelanggan']?.toString() ??
                        'Pelanggan',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              'ID Pesanan: $idPesanan',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),

            Text(
              'Tanggal: ${formatTanggal(pesanan['tanggal'])}',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),

            const Divider(height: 25),

            const Text(
              'Detail Pesanan',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 10),

            if (items.isEmpty)
              const Text('Tidak ada detail item.')
            else
              ...items.map((item) {
                if (item is! Map) {
                  return const SizedBox.shrink();
                }

                final data = Map<String, dynamic>.from(item);

                final nama = data['nama']?.toString() ?? 'Menu';

                final jumlah = int.tryParse(
                  data['jumlah']?.toString() ?? '',
                ) ?? 0;

                final harga = int.tryParse(
                  data['harga']?.toString() ?? '',
                ) ?? 0;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('$nama x $jumlah'),
                      ),
                      Text(rupiah(harga * jumlah)),
                    ],
                  ),
                );
              }),

            const Divider(height: 25),

            // Total pembayaran
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Pembayaran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  rupiah(pesanan['total']),
                  style: const TextStyle(
                    color: warnaUtama,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),

            const Divider(height: 25),

            // Pengaturan status
            const Text(
              'Ubah Status Pesanan',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: warnaStatus(statusValid),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: warnaTeksStatus(statusValid),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: statusValid,
                  isExpanded: true,
                  dropdownColor: Colors.white,
                  items: pilihanStatus.map((pilihan) {
                    return DropdownMenuItem<String>(
                      value: pilihan,
                      child: Text(pilihan),
                    );
                  }).toList(),
                  onChanged: sedangDiproses
                      ? null
                      : (statusBaru) {
                    if (statusBaru != null &&
                        statusBaru != statusValid) {
                      ubahStatusPesanan(
                        idPesanan,
                        statusBaru,
                      );
                    }
                  },
                ),
              ),
            ),

            if (sedangDiproses) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],

            const SizedBox(height: 18),

            // Rating pelanggan
            tampilanRating(pesanan),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        title: const Text(
          'Pesanan Pelanggan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: warnaUtama,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: muatPesanan,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: sedangMemuat
          ? const Center(
        child: CircularProgressIndicator(
          color: warnaUtama,
        ),
      )
          : daftarPesanan.isEmpty
          ? RefreshIndicator(
        onRefresh: muatPesanan,
        child: ListView(
          children: const [
            SizedBox(height: 180),
            Icon(
              Icons.receipt_long_outlined,
              size: 65,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Center(
              child: Text(
                'Belum ada pesanan pelanggan.',
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: muatPesanan,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: daftarPesanan.length,
          itemBuilder: (context, index) {
            return kartuPesanan(
              daftarPesanan[index],
            );
          },
        ),
      ),
    );
  }
}
