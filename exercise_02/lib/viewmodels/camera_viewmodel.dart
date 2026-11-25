import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../repositories/foto_repository.dart';
import '../repositories/repository_exception.dart';
import 'safe_notifier.dart';

class CameraViewModel extends ChangeNotifier with SafeNotifier {
  final FotoRepository repository;
  CameraViewModel(this.repository);

  Uint8List? fotoBytes;
  String status = 'Belum ada foto';
  bool isLoading = false;

  // Mengambil foto dari kamera/galeri lewat Repository
  Future<void> ambilFoto(ImageSource source) async {
    try {
      final hasil = await repository.pilihFoto(source);
      await terimaFoto(hasil);
    } on RepositoryException catch (e) {
      status = e.message;
      notifyListeners();
    } catch (e) {
      status = 'Gagal mengambil foto $e';
      notifyListeners();
    }
  }

  // Memproses foto yang sudah didapat (juga dipakai hasil dialog webcam)
  Future<void> terimaFoto(XFile? hasil) async {
    if (hasil == null) {
      status = 'Pengambilan foto dibatalkan';
      notifyListeners();
      return;
    }

    try {
      // Membaca gambar sebagai bytes (kompatibel Web dan Android)
      fotoBytes = await hasil.readAsBytes();
      status = 'Foto siap diunggah';
    } catch (e) {
      status = 'Gagal mengambil foto $e';
    }
    notifyListeners();
  }

  // Mengembalikan true jika upload berhasil
  Future<bool> unggah() async {
    final bytes = fotoBytes;
    if (bytes == null) {
      status = 'Silakan login dan pilih foto terlebih dahulu';
      notifyListeners();
      return false;
    }

    isLoading = true;
    status = 'Sedang mengunggah foto...';
    notifyListeners();

    try {
      await repository.unggah(bytes);
      status = 'Upload berhasil ke Supabase Storage';
      return true;
    } on RepositoryException catch (e) {
      status = e.message;
      return false;
    } catch (e) {
      status = 'Upload gagal $e';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
