import 'package:flutter/foundation.dart';

import '../models/lokasi.dart';
import '../repositories/lokasi_repository.dart';
import '../repositories/repository_exception.dart';
import 'safe_notifier.dart';

class LokasiViewModel extends ChangeNotifier with SafeNotifier {
  final LokasiRepository repository;
  LokasiViewModel(this.repository);

  static const _statusAwal = 'Belum ada lokasi';

  Lokasi? lokasi;
  String status = _statusAwal;
  bool isLoading = false;

  // Tombol pengaturan muncul jika layanan/izin perlu diubah manual
  bool perluPengaturanLokasi = false;
  bool perluPengaturanAplikasi = false;

  // Pesan status ditampilkan merah jika pengambilan lokasi gagal
  bool get gagal => !isLoading && lokasi == null && status != _statusAwal;

  // Teks koordinat untuk disalin ke clipboard
  String? get teksKoordinat {
    final l = lokasi;
    return l == null ? null : '${l.latitude}, ${l.longitude}';
  }

  Future<void> ambil() async {
    isLoading = true;
    status = 'Mencari lokasi...';
    perluPengaturanLokasi = false;
    perluPengaturanAplikasi = false;
    notifyListeners();

    try {
      lokasi = await repository.ambilPosisi();
      status = 'Lokasi berhasil diambil';
    } on LokasiException catch (e) {
      perluPengaturanLokasi = e.perluPengaturanLokasi;
      perluPengaturanAplikasi = e.perluPengaturanAplikasi;
      status = e.message;
    } on RepositoryException catch (e) {
      status = e.message;
    } catch (e) {
      // tidak crash, tampilkan pesan error
      status = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> bukaPengaturanLokasi() => repository.bukaPengaturanLokasi();
  Future<void> bukaPengaturanAplikasi() => repository.bukaPengaturanAplikasi();
}
