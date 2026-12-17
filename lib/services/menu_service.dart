import 'package:supabase_flutter/supabase_flutter.dart';

class FavoriteService {
  final SupabaseClient supabase = Supabase.instance.client;

  // Mengambil ID pengguna yang sedang login
  String get userId {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception(
        'Kamu belum login menggunakan Supabase Auth.',
      );
    }

    return user.id;
  }

  // Mengambil semua ID menu favorit
  Future<Set<int>> ambilFavorit() async {
    try {
      final data = await supabase
          .from('favorit')
          .select('menu_id')
          .eq('user_id', userId);

      return data
          .map<int>(
            (item) => (item['menu_id'] as num).toInt(),
      )
          .toSet();
    } catch (e) {
      throw Exception('Gagal mengambil favorit: $e');
    }
  }

  // Menambahkan menu ke favorit
  Future<void> tambahFavorit(int menuId) async {
    try {
      await supabase.from('favorit').upsert(
        {
          'user_id': userId,
          'menu_id': menuId,
        },
        onConflict: 'user_id,menu_id',
        ignoreDuplicates: true,
      );
    } catch (e) {
      throw Exception('Gagal menambahkan favorit: $e');
    }
  }

  // Menghapus menu dari favorit
  Future<void> hapusFavorit(int menuId) async {
    try {
      await supabase
          .from('favorit')
          .delete()
          .eq('user_id', userId)
          .eq('menu_id', menuId);
    } catch (e) {
      throw Exception('Gagal menghapus favorit: $e');
    }
  }

  // Mengubah status favorit
  Future<void> toggleFavorit(
      int menuId,
      bool sudahFavorit,
      ) async {
    if (sudahFavorit) {
      await hapusFavorit(menuId);
    } else {
      await tambahFavorit(menuId);
    }
  }
}
