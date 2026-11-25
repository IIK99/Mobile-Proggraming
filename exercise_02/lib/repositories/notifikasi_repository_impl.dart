import 'package:firebase_messaging/firebase_messaging.dart';

import '../models/pesan_notifikasi.dart';
import 'notifikasi_repository.dart';

class NotifikasiRepositoryImpl implements NotifikasiRepository {
  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  Stream<PesanNotifikasi> get pesanMasuk => FirebaseMessaging.onMessage.map(
    (m) => PesanNotifikasi(
      judul: m.notification?.title ?? 'Notifikasi',
      isi: m.notification?.body ?? '',
    ),
  );

  @override
  Future<bool> mintaIzin() async {
    final izin = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return izin.authorizationStatus == AuthorizationStatus.authorized;
  }

  @override
  Future<String?> ambilToken() => _fcm.getToken();
}
