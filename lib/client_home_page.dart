import 'package:flutter/material.dart';

import 'models/menu.dart';
import 'services/menu_service.dart';
import 'services/order_service.dart';
import 'services/notification_service.dart';
import 'services/favorite_service.dart';

import 'client_order_page.dart';
import 'menu_detail_page.dart';
import 'favorite_page.dart';

class ClientHomePage extends StatefulWidget {
  final String namaPelanggan;
  final VoidCallback onLogout;

  const ClientHomePage({
    super.key,
    required this.namaPelanggan,
    required this.onLogout,
  });

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  // ==========================================
  // KONFIGURASI WARNA
  // ==========================================

  static const Color warnaUtama = Color(0xFFB71C1C);
  static const Color warnaLatar = Color(0xFFFFF8F0);
  static const Color warnaCream = Color(0xFFFFE9DF);

  // ==========================================
  // VARIABEL
  // ==========================================

  int halamanAktif = 0;

  String namaProfil = '';
  String kategoriAktif = 'Semua';
  String kataKunci = '';

  final TextEditingController searchController = TextEditingController();

  List<Menu> daftarMenu = [];

  Set<int> daftarFavorit = {};

  // Keranjang menggunakan record (id menu, level pedas).
  final Map<(int, int?), int> keranjang = {};

  bool sedangMemuat = true;
  bool sedangMemuatFavorit = true;
  bool sedangCheckout = false;

  final MenuService menuService = MenuService();
  final OrderService orderService = OrderService();
  final FavoriteService favoriteService = FavoriteService();

  final List<String> kategori = [
    'Semua',
    'Mie',
    'Dimsum',
    'Minuman',
  ];

  // ==========================================
  // INITIALIZATION
  // ==========================================

  @override
  void initState() {
    super.initState();

    namaProfil = widget.namaPelanggan;

    muatMenu();
    muatFavorit();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ==========================================
  // PESAN NOTIFIKASI APLIKASI
  // ==========================================

  void tampilkanPesan(
      String teks, {
        Color warna = warnaUtama,
      }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          backgroundColor: warna,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  // ==========================================
  // MEMUAT MENU DARI SUPABASE
  // ==========================================

  Future<void> muatMenu() async {
    try {
      final data = await menuService.ambilMenu();

      if (!mounted) return;

      setState(() {
        daftarMenu = data;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
      });

      tampilkanPesan(
        'Gagal memuat menu: $e',
        warna: Colors.red,
      );
    }
  }

  // ==========================================
  // MEMUAT FAVORIT DARI SUPABASE
  // ==========================================

  Future<void> muatFavorit() async {
    try {
      final data = await favoriteService.ambilFavorit();

      if (!mounted) return;

      setState(() {
        daftarFavorit = data;
        sedangMemuatFavorit = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuatFavorit = false;
      });

      tampilkanPesan(
        'Gagal memuat favorit: $e',
        warna: Colors.red,
      );
    }
  }

  // ==========================================
  // TAMBAH / HAPUS FAVORIT
  // ==========================================

  Future<void> toggleFavorit(Menu menu) async {
    final sudahFavorit = daftarFavorit.contains(menu.id);

    setState(() {
      if (sudahFavorit) {
        daftarFavorit.remove(menu.id);
      } else {
        daftarFavorit.add(menu.id);
      }
    });

    try {
      await favoriteService.toggleFavorit(
        menu.id,
        sudahFavorit,
      );

      if (!mounted) return;

      tampilkanPesan(
        sudahFavorit
            ? '${menu.nama} dihapus dari favorit'
            : '${menu.nama} ditambahkan ke favorit',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (sudahFavorit) {
          daftarFavorit.add(menu.id);
        } else {
          daftarFavorit.remove(menu.id);
        }
      });

      tampilkanPesan(
        'Gagal mengubah favorit: $e',
        warna: Colors.red,
      );
    }
  }

  // ==========================================
  // FILTER MENU
  // ==========================================

  List<Menu> get menuDitampilkan {
    return daftarMenu.where((menu) {
      final cocokKategori = kategoriAktif == 'Semua' ||
          menu.kategori.toLowerCase() == kategoriAktif.toLowerCase();

      final teksMenu =
      '${menu.nama} ${menu.deskripsi} ${menu.kategori}'.toLowerCase();

      final cocokPencarian = teksMenu.contains(
        kataKunci.trim().toLowerCase(),
      );

      return cocokKategori && cocokPencarian;
    }).toList();
  }

  // ==========================================
  // MENCARI MENU BERDASARKAN ID
  // ==========================================

  Menu? cariMenu(int id) {
    for (final menu in daftarMenu) {
      if (menu.id == id) {
        return menu;
      }
    }

    return null;
  }

  // ==========================================
  // TOTAL ITEM KERANJANG
  // ==========================================

  int get totalItem {
    return keranjang.values.fold(
      0,
          (total, jumlah) => total + jumlah,
    );
  }

  // ==========================================
  // TOTAL HARGA KERANJANG
  // ==========================================

  int get totalHarga {
    int total = 0;

    for (final entry in keranjang.entries) {
      final menu = cariMenu(entry.key.$1);

      if (menu != null) {
        total += menu.harga * entry.value;
      }
    }

    return total;
  }

  // ==========================================
  // FORMAT RUPIAH
  // ==========================================

  String rupiah(int angka) {
    return 'Rp ${angka.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
    )}';
  }

  // ==========================================
  // NAMA MENU DENGAN LEVEL PEDAS
  // ==========================================

  String namaDenganLevel(Menu menu, int? level) {
    return level == null ? menu.nama : '${menu.nama} (Level $level)';
  }

  // ==========================================
  // MEMBUKA DETAIL MENU
  // ==========================================

  void bukaDetailMenu(Menu menu) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MenuDetailPage(
          menu: menu,
          onTambahKeranjang: () => pilihMenu(menu),
        ),
      ),
    );
  }

  // ==========================================
  // MEMBACA PILIHAN LEVEL PEDAS
  // ==========================================

  List<int> pilihanLevel(Menu menu) {
    final cocok = RegExp(
      r'Lv\s*(\d+)\s*-\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(menu.nama);

    if (cocok == null) return [];

    final awal = int.parse(cocok.group(1)!);
    final akhir = int.parse(cocok.group(2)!);

    return [
      for (var i = awal; i <= akhir; i++) i,
    ];
  }

  // ==========================================
  // MEMILIH MENU DAN LEVEL PEDAS
  // ==========================================

  Future<void> pilihMenu(Menu menu) async {
    final pilihan = pilihanLevel(menu);

    if (pilihan.isEmpty) {
      tambahKeranjang(menu, null);
      return;
    }

    final level = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Level Pedas 🌶',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  menu.nama,
                  style: const TextStyle(
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final i in pilihan)
                      ActionChip(
                        label: Text('Level $i'),
                        backgroundColor: warnaCream,
                        onPressed: () {
                          Navigator.pop(sheetContext, i);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );

    if (level != null && mounted) {
      tambahKeranjang(menu, level);
    }
  }

  // ==========================================
  // MENAMBAHKAN MENU KE KERANJANG
  // ==========================================

  void tambahKeranjang(Menu menu, int? level) {
    final kunci = (menu.id, level);

    setState(() {
      keranjang[kunci] = (keranjang[kunci] ?? 0) + 1;
    });

    tampilkanPesan(
      '${namaDenganLevel(menu, level)} ditambahkan ke keranjang',
    );
  }

  // ==========================================
  // MENGURANGI JUMLAH MENU
  // ==========================================

  void kurangiKeranjang((int, int?) kunci) {
    setState(() {
      final jumlah = keranjang[kunci];

      if (jumlah == null) return;

      if (jumlah > 1) {
        keranjang[kunci] = jumlah - 1;
      } else {
        keranjang.remove(kunci);
      }
    });
  }

  // ==========================================
  // CHECKOUT PESANAN
  // ==========================================

  Future<void> checkout() async {
    if (keranjang.isEmpty || sedangCheckout) return;

    final daftarItem = <Map<String, dynamic>>[];

    for (final entry in keranjang.entries) {
      final menu = cariMenu(entry.key.$1);

      if (menu == null) continue;

      daftarItem.add({
        'id_menu': menu.id,
        'nama': namaDenganLevel(menu, entry.key.$2),
        'harga': menu.harga,
        'jumlah': entry.value,
        'level_pedas': menu.levelPedas,
        'level': entry.key.$2,
      });
    }

    if (daftarItem.isEmpty) {
      tampilkanPesan(
        'Menu tidak ditemukan.',
        warna: Colors.red,
      );
      return;
    }

    final totalPesanan = totalHarga;

    setState(() {
      sedangCheckout = true;
    });

    try {
      await orderService.simpanPesanan(
        daftarItem: daftarItem,
        total: totalPesanan,
        namaPelanggan: namaProfil,
      );

      if (!mounted) return;

      setState(() {
        keranjang.clear();
        halamanAktif = 3;
        sedangCheckout = false;
      });

      tampilkanPesan(
        'Pesanan berhasil dibuat!',
        warna: Colors.green,
      );

      // Notifikasi lokal.
      try {
        await NotificationService.tampilkan(
          judul: 'Pesanan Berhasil!',
          pesan: 'Pesanan kamu sedang menunggu konfirmasi.',
        );
      } catch (e) {
        debugPrint('Notifikasi gagal: $e');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangCheckout = false;
      });

      tampilkanPesan(
        'Checkout gagal: $e',
        warna: Colors.red,
      );
    }
  }

  // ==========================================
  // HALAMAN FAVORIT
  // ==========================================

  Widget halamanFavorit() {
    final menuFavorit = daftarMenu
        .where((menu) => daftarFavorit.contains(menu.id))
        .toList();

    if (sedangMemuatFavorit) {
      return const Center(
        child: CircularProgressIndicator(
          color: warnaUtama,
        ),
      );
    }

    return FavoritePage(
      daftarFavorit: menuFavorit,
      onBukaDetail: bukaDetailMenu,
      onTambahKeranjang: pilihMenu,
      onHapusFavorit: toggleFavorit,
    );
  }

  // ==========================================
  // MEMBANGUN HALAMAN UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final halaman = [
      halamanBeranda(),
      halamanFavorit(),
      halamanKeranjang(),
      ClientOrderPage(
        namaPelanggan: namaProfil,
      ),
      halamanProfil(),
    ];

    return Scaffold(
      backgroundColor: warnaLatar,
      body: SafeArea(
        child: halaman[halamanAktif],
      ),

      // NAVIGASI BAWAH
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: halamanAktif,
        onTap: (index) {
          setState(() {
            halamanAktif = index;
          });

          if (index == 0) {
            muatMenu();
          }

          if (index == 1) {
            muatFavorit();
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: warnaUtama,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        elevation: 10,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 10,
        ),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.favorite_border),
            activeIcon: const Icon(Icons.favorite),
            label: 'Favorit (${daftarFavorit.length})',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.shopping_cart_outlined),
            activeIcon: const Icon(Icons.shopping_cart),
            label: 'Keranjang ($totalItem)',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Riwayat',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  // ==========================================
  // GAMBAR MENU
  // ==========================================

  Widget gambarMenu(Menu menu, double ukuran) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image(image: (menu.gambar.startsWith('http') ? NetworkImage(menu.gambar) : AssetImage(menu.gambar)) as ImageProvider,
        width: ukuran,
        height: ukuran,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stack) {
          return Container(
            width: ukuran,
            height: ukuran,
            color: Colors.grey.shade200,
            child: const Icon(
              Icons.restaurant,
              size: 35,
              color: Colors.grey,
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // HEADER BERANDA
  // ==========================================

  Widget headerBeranda() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: warnaCream,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.restaurant_menu,
            color: warnaUtama,
            size: 27,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KulinerKita',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: warnaUtama,
                ),
              ),
              Text(
                'Halo, $namaProfil!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            setState(() {
              halamanAktif = 4;
            });
          },
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
          ),
          icon: const Icon(
            Icons.person_outline,
            color: warnaUtama,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // KOLOM PENCARIAN
  // ==========================================

  Widget kolomPencarian() {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() {
          kataKunci = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Cari mie, dimsum, minuman...',
        hintStyle: const TextStyle(
          fontSize: 13,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: warnaUtama,
        ),
        suffixIcon: kataKunci.isNotEmpty
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            searchController.clear();

            setState(() {
              kataKunci = '';
            });
          },
        )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.grey.shade200,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: warnaUtama,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ==========================================
  // BANNER PROMO
  // ==========================================

  Widget bannerPromo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFB71C1C),
            Color(0xFF8E1010),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            bottom: -18,
            child: Icon(
              Icons.restaurant,
              size: 115,
              color: Colors.white.withOpacity(0.12),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'SELAMAT DATANG',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 13),
              const Text(
                'Lagi Lapar?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Temukan makanan favoritmu\nhanya di KulinerKita!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Yuk, pesan sekarang!',
                  style: TextStyle(
                    color: warnaUtama,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // KATEGORI MENU
  // ==========================================

  Widget bagianKategori() {
    final ikonKategori = {
      'Semua': Icons.grid_view_rounded,
      'Mie': Icons.ramen_dining,
      'Dimsum': Icons.bakery_dining,
      'Minuman': Icons.local_cafe,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kategori Menu',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 91,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kategori.length,
            separatorBuilder: (_, __) => const SizedBox(width: 13),
            itemBuilder: (context, index) {
              final item = kategori[index];
              final terpilih = kategoriAktif == item;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    kategoriAktif = item;
                  });
                },
                child: SizedBox(
                  width: 70,
                  child: Column(
                    children: [
                      Container(
                        width: 57,
                        height: 57,
                        decoration: BoxDecoration(
                          color: terpilih ? warnaUtama : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: terpilih
                                ? warnaUtama
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Icon(
                          ikonKategori[item] ?? Icons.restaurant,
                          color: terpilih ? Colors.white : warnaUtama,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: terpilih
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: terpilih ? warnaUtama : Colors.black87,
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
    );
  }

  // ==========================================
  // KARTU MENU
  // ==========================================

  Widget kartuMenu(Menu menu) {
    final favorit = daftarFavorit.contains(menu.id);

    return GestureDetector(
      onTap: () => bukaDetailMenu(menu),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: Image(image: (menu.gambar.startsWith('http') ? NetworkImage(menu.gambar) : AssetImage(menu.gambar)) as ImageProvider,
                    height: 125,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, error, stack) {
                      return Container(
                        height: 125,
                        color: Colors.grey.shade200,
                        child: const Center(
                          child: Icon(
                            Icons.restaurant,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => toggleFavorit(menu),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          favorit ? Icons.favorite : Icons.favorite_border,
                          color: favorit ? Colors.red : Colors.grey,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.kategori,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    menu.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          rupiah(menu.harga),
                          style: const TextStyle(
                            color: warnaUtama,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => pilihMenu(menu),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: warnaUtama,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (menu.levelPedas) ...[
                    const SizedBox(height: 5),
                    const Text(
                      '🌶 Bisa pilih level pedas',
                      style: TextStyle(fontSize: 9),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HALAMAN BERANDA
  // ==========================================

  Widget halamanBeranda() {
    return RefreshIndicator(
      color: warnaUtama,
      onRefresh: muatMenu,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          headerBeranda(),
          const SizedBox(height: 20),
          kolomPencarian(),
          const SizedBox(height: 20),
          bannerPromo(),
          const SizedBox(height: 25),
          bagianKategori(),
          const SizedBox(height: 23),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                kataKunci.isNotEmpty ? 'Hasil Pencarian' : 'Menu untuk Kamu',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (kataKunci.isEmpty)
                const Text(
                  'Pilihan menu',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (sedangMemuat)
            const Padding(
              padding: EdgeInsets.all(35),
              child: Center(
                child: CircularProgressIndicator(
                  color: warnaUtama,
                ),
              ),
            )
          else if (menuDitampilkan.isEmpty)
            Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off,
                    size: 55,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    kataKunci.isNotEmpty
                        ? 'Menu yang kamu cari tidak ditemukan.'
                        : 'Belum ada menu tersedia.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: menuDitampilkan.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 13,
                mainAxisExtent: 235,
              ),
              itemBuilder: (context, index) {
                return kartuMenu(menuDitampilkan[index]);
              },
            ),
        ],
      ),
    );
  }

  // ==========================================
  // HALAMAN KERANJANG
  // ==========================================

  Widget halamanKeranjang() {
    final itemKeranjang = keranjang.keys
        .where((kunci) => cariMenu(kunci.$1) != null)
        .toList();

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Keranjang Saya',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Expanded(
          child: itemKeranjang.isEmpty
              ? const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 70,
                  color: Colors.grey,
                ),
                SizedBox(height: 12),
                Text('Keranjang masih kosong'),
                SizedBox(height: 5),
                Text(
                  'Yuk, pilih menu favoritmu!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            itemCount: itemKeranjang.length,
            itemBuilder: (context, index) {
              final kunci = itemKeranjang[index];
              final menu = cariMenu(kunci.$1)!;
              final jumlah = keranjang[kunci] ?? 0;

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      gambarMenu(menu, 85),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              namaDenganLevel(menu, kunci.$2),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(rupiah(menu.harga)),
                            Text(
                              'Subtotal: ${rupiah(menu.harga * jumlah)}',
                              style: const TextStyle(
                                color: warnaUtama,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          kurangiKeranjang(kunci);
                        },
                        icon: const Icon(
                          Icons.remove_circle_outline,
                        ),
                      ),
                      Text(
                        '$jumlah',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          tambahKeranjang(menu, kunci.$2);
                        },
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: warnaUtama,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (itemKeranjang.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            color: Colors.white,
            child: Column(
              children: [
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
                      rupiah(totalHarga),
                      style: const TextStyle(
                        color: warnaUtama,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: sedangCheckout ? null : checkout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: warnaUtama,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: sedangCheckout
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Text(
                      'Checkout Pesanan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ==========================================
  // HALAMAN PROFIL PELANGGAN
  // ==========================================

  Widget halamanProfil() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 55),
        const CircleAvatar(
          radius: 48,
          backgroundColor: warnaCream,
          child: Icon(
            Icons.person,
            size: 50,
            color: warnaUtama,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          namaProfil,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Pelanggan KulinerKita',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 30),

        // RIWAYAT PESANAN
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: const Icon(
            Icons.receipt_long,
            color: warnaUtama,
          ),
          title: const Text('Riwayat Pesanan'),
          subtitle: const Text(
            'Lihat daftar pesanan kamu',
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
          ),
          onTap: () {
            setState(() {
              halamanAktif = 3;
            });
          },
        ),

        // MENU FAVORIT
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: const Icon(
            Icons.favorite_border,
            color: warnaUtama,
          ),
          title: const Text('Menu Favorit'),
          subtitle: const Text(
            'Lihat makanan favorit kamu',
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
          ),
          onTap: () {
            setState(() {
              halamanAktif = 1;
            });

            muatFavorit();
          },
        ),

        // TENTANG APLIKASI
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: const Icon(
            Icons.info_outline,
            color: warnaUtama,
          ),
          title: const Text('Tentang Aplikasi'),
          subtitle: const Text(
            'Informasi KulinerKita',
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
          ),
          onTap: () {
            showAboutDialog(
              context: context,
              applicationName: 'KulinerKita',
              applicationVersion: '1.0.0',
              applicationLegalese: 'Aplikasi Pemesanan Kuliner',
            );
          },
        ),

        const Divider(height: 30),

        // LOGOUT
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: const Icon(
            Icons.logout,
            color: Colors.red,
          ),
          title: const Text(
            'Keluar',
            style: TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: const Text(
            'Keluar dari akun KulinerKita',
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
          ),
          onTap: () {
            showDialog(
              context: context,
              builder: (dialogContext) {
                return AlertDialog(
                  title: const Text(
                    'Keluar dari akun?',
                  ),
                  content: const Text(
                    'Apakah kamu yakin ingin keluar dan kembali ke halaman login?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                      },
                      child: const Text('Batal'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: warnaUtama,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        widget.onLogout();
                      },
                      child: const Text('Keluar'),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}
