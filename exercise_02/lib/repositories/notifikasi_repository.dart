import '../models/pesan_notifikasi.dart';

abstract class NotifikasiRepository {
  // Pesan yang diterima saat aplikasi terbuka
  Stream<PesanNotifikasi> get pesanMasuk;

  // true jika pengguna mengizinkan notifikasi
  Future<bool> mintaIzin();
  Future<String?> ambilToken();
}
