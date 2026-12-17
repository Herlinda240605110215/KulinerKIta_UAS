import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClientOrderPage extends StatefulWidget {
  final String namaPelanggan;

  const ClientOrderPage({
    super.key,
    required this.namaPelanggan,
  });

  @override
  State<ClientOrderPage> createState() => _ClientOrderPageState();
}

class _ClientOrderPageState extends State<ClientOrderPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> daftarPesanan = [];
  bool loading = true;

  static const Color merah = Color(0xFFB71C1C);
  static const Color latar = Color(0xFFFFF8F0);
  static const Color emas = Color(0xFFFFB300);

  @override
  void initState() {
    super.initState();
    ambilPesanan();
  }

  // MENGAMBIL RIWAYAT PESANAN
  Future<void> ambilPesanan() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }

    try {
      final hasil = await supabase
          .from('pesanan')
          .select()
          .eq('user_id', user.id)
          .order('tanggal', ascending: false);

      if (!mounted) return;

      setState(() {
        daftarPesanan =
        List<Map<String, dynamic>>.from(hasil);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil pesanan: $e')),
      );
    }
  }

  // FORMAT RUPIAH
  String rupiah(dynamic nilai) {
    final angka = int.tryParse(nilai.toString()) ?? 0;

    return 'Rp ${angka.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
    )}';
  }

  // WARNA STATUS
  Color warnaStatus(String status) {
    switch (status) {
      case 'Selesai':
        return Colors.green;
      case 'Sedang Dikirim':
        return Colors.blue;
      case 'Diproses':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  // TAMPILAN BINTANG
  Widget tampilBintang(int jumlah, {double ukuran = 23}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < jumlah ? Icons.star : Icons.star_border,
          color: emas,
          size: ukuran,
        );
      }),
    );
  }

  // MEMBUKA DIALOG RATING
  Future<void> bukaRating(Map<String, dynamic> pesanan) async {
    final hasil = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return RatingDialog(
          pesananId: pesanan['id'].toString(),
        );
      },
    );

    if (!mounted) return;

    if (hasil == true) {
      await ambilPesanan();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Terima kasih! Rating berhasil dikirim ❤️',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // KARTU PESANAN
  Widget kartuPesanan(Map<String, dynamic> pesanan) {
    final status = pesanan['status']?.toString() ?? 'Menunggu';
    final sudahSelesai = status == 'Selesai';

    final rating = int.tryParse(
      pesanan['rating']?.toString() ?? '',
    );

    final items = pesanan['items'] is List
        ? List<dynamic>.from(pesanan['items'])
        : <dynamic>[];

    final tanggal = DateTime.tryParse(
      pesanan['tanggal']?.toString() ?? '',
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.receipt_long, color: merah),
                  SizedBox(width: 8),
                  Text(
                    'Detail Pesanan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: warnaStatus(status).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: warnaStatus(status),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            tanggal == null
                ? '-'
                : '${tanggal.day}/${tanggal.month}/${tanggal.year} '
                '${tanggal.hour}:${tanggal.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
            ),
          ),

          const Divider(height: 25),

          // DAFTAR MAKANAN
          const Text(
            'Daftar Menu',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          if (items.isEmpty)
            const Text(
              'Tidak ada detail menu',
              style: TextStyle(color: Colors.grey),
            ),

          ...items.map((item) {
            final data = Map<String, dynamic>.from(item as Map);

            final nama = data['nama_menu'] ??
                data['nama'] ??
                data['menu'] ??
                'Menu';

            final jumlah = data['jumlah'] ?? data['qty'] ?? 1;
            final harga = data['harga'] ?? 0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$nama x$jumlah',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    rupiah(
                      (int.tryParse(harga.toString()) ?? 0) *
                          (int.tryParse(jumlah.toString()) ?? 1),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            );
          }),

          const Divider(height: 22),

          // TOTAL PEMBAYARAN
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                rupiah(pesanan['total']),
                style: const TextStyle(
                  color: merah,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // PELACAKAN STATUS
          const Text(
            'Pelacakan Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          statusPesanan(status),

          const SizedBox(height: 18),

          // RATING
          if (sudahSelesai) ...[
            const Divider(),
            const SizedBox(height: 8),

            if (rating != null) ...[
              const Text(
                'Penilaian Kamu',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 7),

              Row(
                children: [
                  tampilBintang(rating),
                  const SizedBox(width: 8),
                  Text(
                    '$rating/5',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: merah,
                    ),
                  ),
                ],
              ),

              if ((pesanan['ulasan'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '"${pesanan['ulasan']}"',
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.black87,
                  ),
                ),
              ],

              const SizedBox(height: 5),

              const Text(
                'Terima kasih sudah memberikan penilaian!',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 11,
                ),
              ),
            ] else ...[
              const Text(
                'Pesanan sudah selesai! 🎉',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Yuk, berikan penilaian untuk pengalaman belanjamu.',
                style: TextStyle(fontSize: 12),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: merah,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => bukaRating(pesanan),
                  icon: const Icon(Icons.star),
                  label: const Text('Beri Rating Sekarang'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // TIMELINE STATUS
  Widget statusPesanan(String status) {
    final tahapan = [
      'Menunggu',
      'Diproses',
      'Sedang Dikirim',
      'Selesai',
    ];

    final posisi = tahapan.indexOf(status);

    return Column(
      children: List.generate(tahapan.length, (index) {
        final aktif = posisi >= index && posisi != -1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(
                  aktif ? Icons.check_circle : Icons.circle_outlined,
                  color: aktif ? Colors.green : Colors.grey,
                  size: 20,
                ),
                if (index != tahapan.length - 1)
                  Container(
                    height: 24,
                    width: 2,
                    color: aktif ? Colors.green : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                tahapan[index],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                  aktif ? FontWeight.bold : FontWeight.normal,
                  color: aktif ? Colors.green : Colors.grey,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: latar,
      appBar: AppBar(
        backgroundColor: merah,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'Pelacakan Pesanan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => loading = true);
              ambilPesanan();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(
        child: CircularProgressIndicator(color: merah),
      )
          : daftarPesanan.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.receipt_long,
              size: 70,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            const Text('Belum ada pesanan'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: ambilPesanan,
              child: const Text('Muat Ulang'),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: ambilPesanan,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Pesanan Saya',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: merah,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Halo, ${widget.namaPelanggan}! Berikut riwayat pesananmu.',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 18),
            ...daftarPesanan.map(kartuPesanan),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// DIALOG RATING PESANAN
// ======================================================

class RatingDialog extends StatefulWidget {
  final String pesananId;

  const RatingDialog({
    super.key,
    required this.pesananId,
  });

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  static const Color merah = Color(0xFFB71C1C);
  static const Color emas = Color(0xFFFFB300);
  static const Color latar = Color(0xFFFFF8F0);

  final TextEditingController ulasanController =
  TextEditingController();

  int ratingDipilih = 0;
  bool mengirim = false;
  String? pesanError;

  // KIRIM RATING KE SUPABASE
  Future<void> kirimRating() async {
    if (ratingDipilih == 0 || mengirim) return;

    setState(() {
      mengirim = true;
      pesanError = null;
    });

    try {
      await Supabase.instance.client.rpc(
        'kirim_rating',
        params: {
          'p_pesanan_id': widget.pesananId,
          'p_rating': ratingDipilih,
          'p_ulasan': ulasanController.text.trim(),
        },
      );

      if (!mounted) return;

      // TUTUP DIALOG DAN KIRIM HASIL KE HALAMAN PESANAN
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        mengirim = false;
        pesanError = 'Gagal mengirim rating: $e';
      });
    }
  }

  @override
  void dispose() {
    ulasanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !mengirim,
      child: AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: const Column(
          children: [
            Icon(
              Icons.restaurant,
              color: merah,
              size: 48,
            ),
            SizedBox(height: 10),
            Text(
              'Bagaimana pengalamanmu?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Berikan penilaian untuk pesananmu!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // PILIH BINTANG
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 39,
                    ),
                    onPressed: mengirim
                        ? null
                        : () {
                      setState(() {
                        ratingDipilih = index + 1;
                        pesanError = null;
                      });
                    },
                    icon: Icon(
                      index < ratingDipilih
                          ? Icons.star
                          : Icons.star_border,
                      color: emas,
                      size: 36,
                    ),
                  );
                }),
              ),

              Text(
                ratingDipilih == 0
                    ? 'Pilih bintang terlebih dahulu'
                    : '$ratingDipilih dari 5 bintang',
                style: const TextStyle(
                  color: merah,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 18),

              // KOLOM ULASAN
              TextField(
                controller: ulasanController,
                enabled: !mengirim,
                maxLines: 3,
                maxLength: 250,
                decoration: InputDecoration(
                  hintText: 'Tulis ulasanmu (opsional)...',
                  filled: true,
                  fillColor: latar,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              if (pesanError != null) ...[
                const SizedBox(height: 8),
                Text(
                  pesanError!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                  ),
                ),
              ],

              if (mengirim) ...[
                const SizedBox(height: 8),
                const CircularProgressIndicator(
                  color: merah,
                ),
                const SizedBox(height: 5),
                const Text(
                  'Mengirim penilaian...',
                  style: TextStyle(fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: mengirim
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text(
              'Nanti saja',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: merah,
              foregroundColor: Colors.white,
            ),
            onPressed:
            mengirim || ratingDipilih == 0 ? null : kirimRating,
            child: const Text('Kirim Penilaian'),
          ),
        ],
      ),
    );
  }
}
