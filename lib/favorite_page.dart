import 'package:flutter/material.dart';
import 'models/menu.dart';

class FavoritePage extends StatelessWidget {
  final List<Menu> daftarFavorit;
  final Function(Menu) onBukaDetail;
  final Function(Menu) onTambahKeranjang;
  final Function(Menu) onHapusFavorit;

  const FavoritePage({
    super.key,
    required this.daftarFavorit,
    required this.onBukaDetail,
    required this.onTambahKeranjang,
    required this.onHapusFavorit,
  });

  static const Color warnaUtama = Color(0xFFB71C1C);
  static const Color warnaLatar = Color(0xFFFFF8F0);

  String rupiah(int angka) {
    return 'Rp ${angka.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
    )}';
  }

  Widget gambarMenu(String gambar) {
    final path = gambar.trim();

    if (path.startsWith('http://') ||
        path.startsWith('https://')) {
      return Image.network(
        path,
        width: 85,
        height: 85,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => gambarError(),
      );
    }

    return Image.asset(
      path,
      width: 85,
      height: 85,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => gambarError(),
    );
  }

  Widget gambarError() {
    return Container(
      width: 85,
      height: 85,
      color: Colors.grey.shade200,
      child: const Icon(
        Icons.restaurant,
        color: Colors.grey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, 5),
              child: Text(
                'Menu Favorit',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Text(
                'Kumpulan menu yang kamu sukai.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ),
            Expanded(
              child: daftarFavorit.isEmpty
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 75,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'Belum ada menu favorit',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 25,
                      ),
                      child: Text(
                        'Tekan ikon hati pada menu yang kamu sukai.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                itemCount: daftarFavorit.length,
                itemBuilder: (context, index) {
                  final menu = daftarFavorit[index];

                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => onBukaDetail(menu),
                            child: ClipRRect(
                              borderRadius:
                              BorderRadius.circular(12),
                              child: gambarMenu(menu.gambar),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  menu.nama,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  menu.kategori,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  rupiah(menu.harga),
                                  style: const TextStyle(
                                    color: warnaUtama,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 32,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        onTambahKeranjang(menu),
                                    style:
                                    ElevatedButton.styleFrom(
                                      backgroundColor: warnaUtama,
                                      foregroundColor: Colors.white,
                                      padding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    child: const Text(
                                      'Tambah ke Keranjang',
                                      style: TextStyle(
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus dari favorit',
                            onPressed: () =>
                                onHapusFavorit(menu),
                            icon: const Icon(
                              Icons.favorite,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
