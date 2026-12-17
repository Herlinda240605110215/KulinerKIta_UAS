import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/menu.dart';
import 'services/menu_service.dart';
import 'menu_detail_page.dart';

const Color warnaAdmin = Color(0xFFB71C1C);

// Menampilkan gambar dari internet (Supabase) maupun dari assets
Widget gambarMenu(String path, {double? width, double? height}) {
  Widget pengganti() => Container(
    width: width,
    height: height,
    color: const Color(0xFFFFE0B2),
    child: const Icon(Icons.restaurant, color: warnaAdmin),
  );

  if (path.startsWith('http')) {
    return Image.network(
      path,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => pengganti(),
    );
  }

  return Image.asset(
    path,
    width: width,
    height: height,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => pengganti(),
  );
}

class AdminMenuPage extends StatefulWidget {
  const AdminMenuPage({super.key});

  @override
  State<AdminMenuPage> createState() => _AdminMenuPageState();
}

class _AdminMenuPageState extends State<AdminMenuPage> {
  final MenuService service = MenuService();

  List<Menu> daftarMenu = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    muatMenu();
  }

  Future<void> muatMenu() async {
    if (mounted) setState(() => loading = true);

    try {
      final data = await service.ambilMenu();
      if (!mounted) return;

      setState(() {
        daftarMenu = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      pesan('Gagal memuat menu: $e');
    }
  }

  void pesan(String teks, {Color? warna}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks), backgroundColor: warna),
    );
  }

  void bukaDetailMenu(Menu menu) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MenuDetailPage(menu: menu)),
    );
  }

  Future<void> bukaForm({Menu? menu}) async {
    final hasil = await Navigator.push<Menu>(
      context,
      MaterialPageRoute(builder: (context) => FormMenuPage(menu: menu)),
    );

    if (hasil == null) return;

    try {
      if (menu == null) {
        await service.tambahMenu(hasil);
      } else {
        await service.editMenu(hasil);
      }

      await muatMenu();
      if (!mounted) return;

      pesan(
        menu == null
            ? 'Menu berhasil ditambahkan!'
            : 'Menu berhasil diperbarui!',
        warna: Colors.green,
      );
    } catch (e) {
      if (!mounted) return;
      pesan('Gagal menyimpan menu: $e');
    }
  }

  Future<void> hapusMenu(Menu menu) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Menu'),
        content: Text('Yakin ingin menghapus ${menu.nama}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: warnaAdmin,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true) return;

    try {
      await service.hapusMenu(menu.id);
      await muatMenu();
      if (!mounted) return;
      pesan('Menu berhasil dihapus!', warna: Colors.green);
    } catch (e) {
      if (!mounted) return;
      pesan('Gagal menghapus menu: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        title: const Text('Kelola Menu Admin'),
        backgroundColor: warnaAdmin,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: warnaAdmin,
        foregroundColor: Colors.white,
        onPressed: () => bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Menu'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : daftarMenu.isEmpty
          ? const Center(child: Text('Belum ada menu.'))
          : RefreshIndicator(
        onRefresh: muatMenu,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          itemCount: daftarMenu.length,
          itemBuilder: (context, index) {
            final menu = daftarMenu[index];

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                onTap: () => bukaDetailMenu(menu),
                contentPadding: const EdgeInsets.all(10),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: gambarMenu(
                    menu.gambar,
                    width: 65,
                    height: 65,
                  ),
                ),
                title: Text(
                  menu.nama,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${menu.kategori}\nRp ${menu.harga}'),
                isThreeLine: true,
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      bukaForm(menu: menu);
                    } else if (value == 'hapus') {
                      hapusMenu(menu);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit Menu'),
                    ),
                    PopupMenuItem(
                      value: 'hapus',
                      child: Text('Hapus Menu'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class FormMenuPage extends StatefulWidget {
  final Menu? menu;

  const FormMenuPage({super.key, this.menu});

  @override
  State<FormMenuPage> createState() => _FormMenuPageState();
}

class _FormMenuPageState extends State<FormMenuPage> {
  final formKey = GlobalKey<FormState>();

  late TextEditingController namaController;
  late TextEditingController hargaController;
  late TextEditingController deskripsiController;

  String gambar = '';
  bool sedangUpload = false;
  String kategori = 'Mie';
  bool levelPedas = false;

  @override
  void initState() {
    super.initState();

    final menu = widget.menu;

    namaController = TextEditingController(text: menu?.nama ?? '');
    hargaController = TextEditingController(
      text: menu == null ? '' : menu.harga.toString(),
    );
    deskripsiController = TextEditingController(text: menu?.deskripsi ?? '');

    gambar = menu?.gambar ?? '';
    kategori = menu?.kategori ?? 'Mie';
    levelPedas = menu?.levelPedas ?? false;
  }

  @override
  void dispose() {
    namaController.dispose();
    hargaController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  void pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks)),
    );
  }

  Future<void> pilihGambar() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );
      if (file == null || !mounted) return;

      setState(() => sedangUpload = true);

      final storage = Supabase.instance.client.storage.from('menu-images');
      final ekstensi = file.name.split('.').last.toLowerCase();
      final namaFile = '${DateTime.now().millisecondsSinceEpoch}.$ekstensi';

      await storage.uploadBinary(
        namaFile,
        await file.readAsBytes(),
        fileOptions: FileOptions(contentType: file.mimeType ?? 'image/jpeg'),
      );

      if (!mounted) return;
      setState(() => gambar = storage.getPublicUrl(namaFile));
    } catch (e) {
      if (mounted) pesan('Gagal upload gambar: $e');
    } finally {
      if (mounted) setState(() => sedangUpload = false);
    }
  }

  void simpan() {
    if (!formKey.currentState!.validate()) return;

    if (gambar.isEmpty) {
      pesan('Gambar makanan wajib dipilih');
      return;
    }

    final hasil = Menu(
      id: widget.menu?.id ?? 0,
      nama: namaController.text.trim(),
      kategori: kategori,
      harga: int.parse(hargaController.text.trim()),
      deskripsi: deskripsiController.text.trim(),
      gambar: gambar,
      levelPedas: levelPedas,
    );

    Navigator.pop(context, hasil);
  }

  Widget field(
      String label,
      TextEditingController controller, {
        TextInputType keyboardType = TextInputType.text,
        int maxLines = 1,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label wajib diisi';
          }

          if (keyboardType == TextInputType.number &&
              int.tryParse(value.trim()) == null) {
            return 'Masukkan angka yang valid';
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sedangEdit = widget.menu != null;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        title: Text(sedangEdit ? 'Edit Menu' : 'Tambah Menu'),
        backgroundColor: warnaAdmin,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            field('Nama Menu', namaController),
            DropdownButtonFormField<String>(
              value: kategori,
              decoration: InputDecoration(
                labelText: 'Kategori',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'Mie', child: Text('Mie')),
                DropdownMenuItem(value: 'Dimsum', child: Text('Dimsum')),
                DropdownMenuItem(value: 'Minuman', child: Text('Minuman')),
                DropdownMenuItem(value: 'Makanan', child: Text('Makanan')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => kategori = value);
              },
            ),
            const SizedBox(height: 16),
            field(
              'Harga',
              hargaController,
              keyboardType: TextInputType.number,
            ),
            field('Deskripsi', deskripsiController, maxLines: 3),
            if (gambar.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: gambarMenu(gambar, height: 180),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: sedangUpload ? null : pilihGambar,
              icon: const Icon(Icons.image),
              label: Text(
                sedangUpload
                    ? 'Mengupload...'
                    : gambar.isEmpty
                    ? 'Pilih Gambar'
                    : 'Ganti Gambar',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Memiliki pilihan level pedas'),
              value: levelPedas,
              activeColor: warnaAdmin,
              onChanged: (value) => setState(() => levelPedas = value),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: sedangUpload ? null : simpan,
                icon: const Icon(Icons.save),
                label: Text(sedangEdit ? 'Simpan Perubahan' : 'Simpan Menu'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: warnaAdmin,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
