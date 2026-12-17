import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'client_home_page.dart';
import 'admin_menu_page.dart';
import 'admin_order_page.dart';
import 'services/notification_service.dart';

// ==================================================
// KONFIGURASI SUPABASE
// ==================================================

const String supabaseUrl = 'https://ygiwlsvxdbwvvpcpegns.supabase.co';
const String supabaseKey =
    'sb_publishable_TTelYN8EiLm-JyrUW9GYOw_hudIXlQg';

bool get keyBelumDiisi =>
    supabaseKey.trim().isEmpty || supabaseKey.startsWith('MASUKKAN');

// Navigator global untuk berpindah halaman setelah logout.
final GlobalKey<NavigatorState> navigatorKey =
GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey.trim(),
  );

  // Jika notifikasi gagal, aplikasi tetap bisa dibuka.
  try {
    await NotificationService.init();
  } catch (e) {
    debugPrint('Notifikasi gagal diinisialisasi: $e');
  }

  runApp(const KulinerKitaApp());
}

const Color warnaUtama = Color(0xFFB71C1C);
const Color warnaLatar = Color(0xFFFFF8F0);

class KulinerKitaApp extends StatelessWidget {
  const KulinerKitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'KulinerKita',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: warnaUtama,
        ),
        scaffoldBackgroundColor: warnaLatar,
        appBarTheme: const AppBarTheme(
          backgroundColor: warnaUtama,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const LoginPage(),
    );
  }
}

// ==================================================
// HALAMAN LOGIN
// ==================================================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final namaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool modeDaftar = false;
  bool loading = false;
  bool passwordTerlihat = false;

  @override
  void dispose() {
    namaController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void pesan(String teks) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          behavior: SnackBarBehavior.floating,
          backgroundColor: warnaUtama,
          duration: const Duration(seconds: 6),
        ),
      );
  }

  // ==================================================
  // LOGIN DAN DAFTAR
  // ==================================================

  Future<void> masuk() async {
    if (keyBelumDiisi) {
      pesan(
        'API key belum diisi. Buka main.dart lalu ganti '
            'MASUKKAN_PUBLISHABLE_KEY_KAMU dengan key Supabase asli.',
      );
      return;
    }

    final nama = namaController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      pesan('Email dan password wajib diisi.');
      return;
    }

    if (modeDaftar && nama.isEmpty) {
      pesan('Nama lengkap wajib diisi.');
      return;
    }

    if (password.length < 6) {
      pesan('Password minimal 6 karakter.');
      return;
    }

    setState(() {
      loading = true;
    });

    final supabase = Supabase.instance.client;

    try {
      AuthResponse hasil;

      if (modeDaftar) {
        hasil = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {
            'nama': nama,
          },
        );
      } else {
        hasil = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }

      if (!mounted) return;

      // Jika konfirmasi email masih diperlukan.
      if (hasil.session == null || hasil.user == null) {
        pesan(
          'Pendaftaran berhasil. Silakan cek email untuk konfirmasi.',
        );
        return;
      }

      final user = hasil.user!;

      // Ambil data profil.
      final profil = await supabase
          .from('profiles')
          .select('nama, role')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      String namaProfil =
          (profil?['nama'] as String?)?.trim() ?? '';

      String role =
          (profil?['role'] as String?)?.trim().toLowerCase() ?? '';

      // Jika profil belum ada, buat profil pelanggan.
      if (profil == null) {
        final namaDariAuth =
            (user.userMetadata?['nama'] as String?)?.trim() ?? '';

        namaProfil = namaDariAuth.isNotEmpty ? namaDariAuth : email;

        role = 'pelanggan';

        await supabase.from('profiles').insert({
          'id': user.id,
          'nama': namaProfil,
          'role': role,
        });
      }

      if (namaProfil.isEmpty) {
        namaProfil = email;
      }

      if (!mounted) return;

      // ==================================================
      // FUNGSI LOGOUT PELANGGAN - SUDAH DIPERBAIKI
      // ==================================================

      Future<void> keluar() async {
        try {
          await supabase.auth.signOut();

          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => const LoginPage(),
            ),
                (route) => false,
          );
        } catch (e) {
          debugPrint('Gagal logout pelanggan: $e');
        }
      }

      // ==================================================
      // MASUK KE HALAMAN SESUAI ROLE
      // ==================================================

      if (role == 'admin') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ProfilePage(
              nama: namaProfil,
              role: 'Admin',
            ),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ClientHomePage(
              namaPelanggan: namaProfil,
              onLogout: keluar,
            ),
          ),
        );
      }
    } on AuthException catch (e) {
      pesan(e.message);
    } on PostgrestException catch (e) {
      pesan('Kesalahan database: ${e.message}');
    } catch (e) {
      pesan('Terjadi kesalahan: $e');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ==================================================
  // KOLOM INPUT
  // ==================================================

  Widget kolom(
      TextEditingController controller,
      String label,
      IconData ikon, {
        bool rahasia = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        obscureText: rahasia && !passwordTerlihat,
        keyboardType: label == 'Email'
            ? TextInputType.emailAddress
            : TextInputType.text,
        textCapitalization: label == 'Nama'
            ? TextCapitalization.words
            : TextCapitalization.none,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            ikon,
            color: warnaUtama,
          ),
          suffixIcon: rahasia
              ? IconButton(
            onPressed: () {
              setState(() {
                passwordTerlihat = !passwordTerlihat;
              });
            },
            icon: Icon(
              passwordTerlihat
                  ? Icons.visibility
                  : Icons.visibility_off,
            ),
          )
              : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: Colors.grey.shade300,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: warnaUtama,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  // ==================================================
  // TAMPILAN LOGIN
  // ==================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warnaLatar,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 30),
                const Icon(
                  Icons.restaurant_menu,
                  size: 85,
                  color: warnaUtama,
                ),
                const SizedBox(height: 15),
                const Text(
                  'KulinerKita',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: warnaUtama,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Aplikasi Pemesanan Makanan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 35),
                Text(
                  modeDaftar ? 'Buat Akun Baru' : 'Selamat Datang!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  modeDaftar
                      ? 'Daftarkan akun KulinerKita kamu.'
                      : 'Silakan masuk untuk melanjutkan.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 25),
                if (modeDaftar)
                  kolom(
                    namaController,
                    'Nama',
                    Icons.person_outline,
                  ),
                kolom(
                  emailController,
                  'Email',
                  Icons.email_outlined,
                ),
                kolom(
                  passwordController,
                  'Password',
                  Icons.lock_outline,
                  rahasia: true,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: loading ? null : masuk,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: warnaUtama,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: loading
                        ? const SizedBox(
                      width: 23,
                      height: 23,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : Text(
                      modeDaftar ? 'DAFTAR' : 'MASUK',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                TextButton(
                  onPressed: loading
                      ? null
                      : () {
                    setState(() {
                      modeDaftar = !modeDaftar;
                    });
                  },
                  child: Text(
                    modeDaftar
                        ? 'Sudah punya akun? Masuk'
                        : 'Belum punya akun? Daftar',
                    style: const TextStyle(
                      color: warnaUtama,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================================================
// HALAMAN PROFIL ADMIN
// ==================================================

class ProfilePage extends StatelessWidget {
  final String nama;
  final String role;

  const ProfilePage({
    super.key,
    required this.nama,
    required this.role,
  });

  Future<void> keluar(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Pengguna'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 25),
          const CircleAvatar(
            radius: 48,
            backgroundColor: warnaUtama,
            child: Icon(
              Icons.person,
              size: 55,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            nama,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            role,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 30),
          ListTile(
            leading: const Icon(
              Icons.dashboard,
              color: warnaUtama,
            ),
            title: const Text('Dashboard Admin'),
            subtitle: const Text('Pengelolaan menu aplikasi'),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminMenuPage(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(
              Icons.receipt_long,
              color: warnaUtama,
            ),
            title: const Text('Pesanan Masuk'),
            subtitle: const Text('Lihat semua pesanan pelanggan'),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminOrderPage(),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(
              Icons.info,
              color: warnaUtama,
            ),
            title: const Text('Tentang KulinerKita'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'KulinerKita',
                applicationVersion: '1.0.0',
                applicationLegalese:
                'Aplikasi pemesanan makanan dan minuman.',
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(
              Icons.logout,
              color: Colors.red,
            ),
            title: const Text(
              'Keluar',
              style: TextStyle(
                color: Colors.red,
              ),
            ),
            onTap: () {
              showDialog(
                context: context,
                builder: (dialogContext) {
                  return AlertDialog(
                    title: const Text('Keluar dari akun?'),
                    content: const Text(
                      'Apakah kamu yakin ingin keluar?',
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
                        onPressed: () async {
                          Navigator.pop(dialogContext);
                          await keluar(context);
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
      ),
    );
  }
}
