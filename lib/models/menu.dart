class Menu {
  final int id;
  final String nama;
  final String kategori;
  final int harga;
  final String deskripsi;
  final String gambar;
  final bool levelPedas;

  const Menu({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.deskripsi,
    required this.gambar,
    required this.levelPedas,
  });

  factory Menu.fromJson(Map<String, dynamic> json) {
    return Menu(
      id: int.tryParse(json['id'].toString()) ?? 0,
      nama: json['nama']?.toString() ?? '',
      kategori: json['kategori']?.toString() ?? '',
      harga: int.tryParse(json['harga'].toString()) ?? 0,
      deskripsi: json['deskripsi']?.toString() ?? '',
      gambar: json['gambar']?.toString() ?? '',
      levelPedas: json['level_pedas'] == true ||
          json['levelPedas'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'kategori': kategori,
      'harga': harga,
      'deskripsi': deskripsi,
      'gambar': gambar,
      'level_pedas': levelPedas,
    };
  }

  Menu copyWith({
    int? id,
    String? nama,
    String? kategori,
    int? harga,
    String? deskripsi,
    String? gambar,
    bool? levelPedas,
  }) {
    return Menu(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      harga: harga ?? this.harga,
      deskripsi: deskripsi ?? this.deskripsi,
      gambar: gambar ?? this.gambar,
      levelPedas: levelPedas ?? this.levelPedas,
    );
  }
}
