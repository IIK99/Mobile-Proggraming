import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/pesan_notifikasi.dart';
import '../repositories/notifikasi_repository.dart';
import 'safe_notifier.dart';

class NotifikasiViewModel extends ChangeNotifier with SafeNotifier {
  final NotifikasiRepository repository;

  NotifikasiViewModel(this.repository) {
    // pesan saat aplikasi terbuka
    _langganan = repository.pesanMasuk.listen(_onPesan);
  }

  StreamSubscription<PesanNotifikasi>? _langganan;
  String status = 'Belum diaktifkan';
  String? token;
  bool isLoading = false;

  final List<PesanNotifikasi> _pesanMasuk = [];
  List<PesanNotifikasi> get pesanMasuk => List.unmodifiable(_pesanMasuk);

  void _onPesan(PesanNotifikasi pesan) {
    status = 'Pesan: ${pesan.judul}';
    _pesanMasuk.insert(0, pesan);
    notifyListeners();
  }

  Future<void> aktifkan() async {
    isLoading = true;
    notifyListeners();

    try {
      final diizinkan = await repository.mintaIzin();
      if (!diizinkan) {
        status = 'Izin belum diberikan';
        return;
      }

      final t = await repository.ambilToken();
      debugPrint(
        'FCM token: $t',
      ); // salin dari log untuk uji di Firebase Console
      token = t;
      status = t == null ? 'Token belum tersedia' : 'FCM aktif; token tersedia';
    } catch (e) {
      status = 'Error $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _langganan?.cancel();
    super.dispose();
  }
}
