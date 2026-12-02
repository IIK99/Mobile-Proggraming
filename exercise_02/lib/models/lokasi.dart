class Lokasi {
  final double latitude;
  final double longitude;
  final double akurasi; // meter
  final String? alamat;

  const Lokasi({
    required this.latitude,
    required this.longitude,
    required this.akurasi,
    this.alamat,
  });
}

class TempatKampus {
  final String id;
  final String nama;
  final double latitude;
  final double longitude;

  const TempatKampus({
    required this.id,
    required this.nama,
    required this.latitude,
    required this.longitude,
  });
}
