import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

abstract class FotoRepository {
  // Memilih foto dari kamera atau galeri (null jika dibatalkan)
  Future<XFile?> pilihFoto(ImageSource source);

  // Mengunggah foto ke penyimpanan
  Future<void> unggah(Uint8List bytes);
}
