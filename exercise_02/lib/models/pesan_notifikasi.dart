class PesanNotifikasi {
  final String judul;
  final String isi;

  const PesanNotifikasi({required this.judul, required this.isi});

  // Teks satu baris untuk daftar pesan masuk
  String get ringkas => '$judul - $isi';
}
