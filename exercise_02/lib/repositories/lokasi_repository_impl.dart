import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/lokasi.dart';
import 'lokasi_repository.dart';
import 'repository_exception.dart';

class LokasiRepositoryImpl implements LokasiRepository {
  @override
  Future<Lokasi> ambilPosisi() async {
    // 1) layanan lokasi aktif?
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LokasiException(
        'Layanan lokasi belum aktif. Aktifkan GPS terlebih dahulu.',
        perluPengaturanLokasi: true,
      );
    }

    // 2) izin sudah ada? kalau belum, minta
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.deniedForever) {
      throw const LokasiException(
        'Izin lokasi ditolak permanen. Ubah lewat pengaturan aplikasi/browser.',
        perluPengaturanAplikasi: true,
      );
    }
    if (izin == LocationPermission.denied) {
      throw const LokasiException('Izin lokasi tidak diberikan');
    }

    // 3) ambil posisi
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );

      return Lokasi(
        latitude: p.latitude,
        longitude: p.longitude,
        akurasi: p.accuracy,
      );
    } on TimeoutException {
      throw const RepositoryException(
        'Waktu habis. Coba lagi di tempat terbuka.',
      );
    }
  }

  @override
  Future<void> bukaPengaturanLokasi() async {
    await Geolocator.openLocationSettings();
  }

  @override
  Future<void> bukaPengaturanAplikasi() async {
    await Geolocator.openAppSettings();
  }
}
