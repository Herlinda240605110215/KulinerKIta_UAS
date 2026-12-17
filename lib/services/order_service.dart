import 'package:supabase_flutter/supabase_flutter.dart';

class OrderService {
  final SupabaseClient _db = Supabase.instance.client;

  // Mengambil semua pesanan
  Future<List<Map<String, dynamic>>> ambilPesanan() async {
    try {
      final data = await _db
          .from('pesanan')
          .select()
          .order('tanggal', ascending: false);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception('Gagal mengambil pesanan: $e');
    }
  }

  // Menyimpan pesanan baru
  Future<void> simpanPesanan({
    required List<Map<String, dynamic>> daftarItem,
    required int total,
    required String namaPelanggan,
  }) async {
    try {
      await _db.from('pesanan').insert({
        'nama_pelanggan': namaPelanggan,
        'tanggal': DateTime.now().toIso8601String(),
        'total': total,
        'status': 'Menunggu',
        'items': daftarItem,
      });
    } catch (e) {
      throw Exception('Gagal menyimpan pesanan: $e');
    }
  }

  // Mengubah status pesanan
  Future<void> ubahStatus({
    required String idPesanan,
    required String statusBaru,
  }) async {
    try {
      await _db
          .from('pesanan')
          .update({'status': statusBaru})
          .eq('id', idPesanan);
    } catch (e) {
      throw Exception('Gagal mengubah status pesanan: $e');
    }
  }

  // Menyimpan rating dan ulasan
  Future<void> beriPenilaian({
    required String idPesanan,
    required int rating,
    required String ulasan,
  }) async {
    if (rating < 1 || rating > 5) {
      throw Exception('Rating harus antara 1 sampai 5.');
    }

    try {
      await _db.from('pesanan').update({
        'rating': rating,
        'ulasan': ulasan,
        'tanggal_rating': DateTime.now().toIso8601String(),
      }).eq('id', idPesanan);
    } catch (e) {
      throw Exception('Gagal menyimpan penilaian: $e');
    }
  }

  // Menghapus pesanan
  Future<void> hapusPesanan(String idPesanan) async {
    try {
      await _db
          .from('pesanan')
          .delete()
          .eq('id', idPesanan);
    } catch (e) {
      throw Exception('Gagal menghapus pesanan: $e');
    }
  }

  // Mengambil detail satu pesanan
  Future<Map<String, dynamic>> detailPesanan(
      String idPesanan,
      ) async {
    try {
      final data = await _db
          .from('pesanan')
          .select()
          .eq('id', idPesanan)
          .single();

      return Map<String, dynamic>.from(data);
    } catch (e) {
      throw Exception('Gagal mengambil detail pesanan: $e');
    }
  }
}
