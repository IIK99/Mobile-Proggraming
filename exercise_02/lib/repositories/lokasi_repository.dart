import '../models/lokasi.dart';
import 'repository_exception.dart';

class LokasiException extends RepositoryException {
  final bool perluPengaturanLokasi;
  final bool perluPengaturanAplikasi;

  const LokasiException(
    super.message, {
    this.perluPengaturanLokasi = false,
    this.perluPengaturanAplikasi = false,
  });
}

abstract class LokasiRepository {
  Future<Lokasi> ambilPosisi();
  Future<void> bukaPengaturanLokasi();
  Future<void> bukaPengaturanAplikasi();
}
