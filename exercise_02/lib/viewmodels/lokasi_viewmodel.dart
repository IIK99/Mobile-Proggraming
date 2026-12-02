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

  // Daftar 3 Marker Lokasi Kampus (sesuai tugas modul)
  final List<TempatKampus> daftarKampus = const [
    TempatKampus(
      id: 'unpam_pusat',
      nama: 'UNPAM Pusat (Pamulang)',
      latitude: -6.3453,
      longitude: 106.7340,
    ),
    TempatKampus(
      id: 'unpam_viktor',
      nama: 'UNPAM Kampus Viktor',
      latitude: -6.3461,
      longitude: 106.6917,
    ),
    TempatKampus(
      id: 'unpam_witana',
      nama: 'UNPAM Witana Harja',
      latitude: -6.3385,
      longitude: 106.7372,
    ),
  ];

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
      status = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> bukaPengaturanLokasi() => repository.bukaPengaturanLokasi();
  Future<void> bukaPengaturanAplikasi() => repository.bukaPengaturanAplikasi();
}
