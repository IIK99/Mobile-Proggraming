import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'foto_repository.dart';
import 'repository_exception.dart';

class FotoRepositoryImpl implements FotoRepository {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<XFile?> pilihFoto(ImageSource source) async {
    try {
      return await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1280,
      );
    } on PlatformException catch (e) {
      throw RepositoryException('Error kamera ${e.code} ${e.message}');
    }
  }

  @override
  Future<void> unggah(Uint8List bytes) async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw const RepositoryException(
        'Silakan login dan pilih foto terlebih dahulu',
      );
    }

    try {
      // Folder pertama menggunakan UID pengguna
      final path = '${user.id}/${DateTime.now().microsecondsSinceEpoch}.jpg';
      await supabase.storage
          .from('todo-images')
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );
    } catch (e) {
      throw RepositoryException('Upload gagal $e');
    }
  }
}
