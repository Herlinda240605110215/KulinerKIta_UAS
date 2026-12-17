import 'package:flutter/material.dart';
import 'models/menu.dart';

class MenuDetailPage extends StatelessWidget {
  final Menu menu;
  final Future<void> Function()? onTambahKeranjang;

  const MenuDetailPage({
    super.key,
    required this.menu,
    this.onTambahKeranjang,
  });

  static const Color warnaUtama = Color(0xFFB71C1C);
  static const Color warnaLatar = Color(0xFFFFF8F0);

  String rupiah(int angka) {
    return 'Rp ${angka.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
    )}';
  }

  Widget tampilkanGambar() {
    final gambar = menu.gambar.trim();

    if (gambar.startsWith('http://') ||
        gambar.startsWith('https://')) {
      return Image.network(
        gambar,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => gambarError(),
      );
    }

    return Image.asset(
      gambar,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (_, __, ___) => gambarError(),
    );
  }

  Widget gambarError() {
    return const Center(
      child: Icon(
        Icons.restaurant,
        size: 80,
        color: Colors.grey,
      ),
    );
  }

  Future<void> tambahKeranjang(BuildContext context) async {
    if (onTambahKeranjang == null) return;

    try {
      await onTambahKeranjang!();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menu berhasil ditambahkan ke keranjang.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menambahkan menu: $e'),
          backgroundColor: warnaUtama,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: AppBar(
        title: const Text(
          'Detail Menu',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: warnaLatar,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 280,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(18),
              ),
              clipBehavior: Clip.antiAlias,
              child: tampilkanGambar(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE6DC),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      menu.kategori,
                      style: const TextStyle(
                        color: warnaUtama,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    menu.nama,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    rupiah(menu.harga),
                    style: const TextStyle(
                      fontSize: 22,
                      color: warnaUtama,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'Deskripsi Menu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    menu.deskripsi.isNotEmpty
                        ? menu.deskripsi
                        : 'Belum ada deskripsi menu.',
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black87,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (menu.levelPedas)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.local_fire_department,
                            color: Colors.red,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Menu memiliki pilihan level pedas.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: onTambahKeranjang == null
          ? null
          : SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: SizedBox(
            height: 52,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => tambahKeranjang(context),
              icon: const Icon(Icons.shopping_cart),
              label: const Text(
                'Tambah ke Keranjang',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: warnaUtama,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
