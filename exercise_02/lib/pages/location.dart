import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../repositories/lokasi_repository_impl.dart';
import '../viewmodels/lokasi_viewmodel.dart';

// Pembungkus memasang Provider untuk halaman ini
class LocationPage extends StatelessWidget {
  const LocationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LokasiViewModel(LokasiRepositoryImpl()),
      child: const _LocationView(),
    );
  }
}

class _LocationView extends StatefulWidget {
  const _LocationView();

  @override
  State<_LocationView> createState() => _LocationViewState();
}

class _LocationViewState extends State<_LocationView> {
  final MapController _mapController = MapController();

  // Ambil GPS lalu gerakkan kamera peta ke posisi pengguna
  Future<void> _ambilDanPindahKamera() async {
    final vm = context.read<LokasiViewModel>();
    await vm.ambil();

    final pos = vm.lokasi;
    if (pos != null) {
      _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
    }
  }

  // Menyalin koordinat ke clipboard
  Future<void> _salin(BuildContext context, String teks) async {
    await Clipboard.setData(ClipboardData(text: teks));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Koordinat disalin')));
  }

  Widget _baris(IconData ikon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: Colors.blueGrey),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.black54)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LokasiViewModel>();
    final p = vm.lokasi;
    final teksKoordinat = vm.teksKoordinat;

    // Daftar Marker: 3 kampus UNPAM (merah) + posisi saya (biru)
    final markers = <Marker>[
      for (final kampus in vm.daftarKampus)
        Marker(
          point: LatLng(kampus.latitude, kampus.longitude),
          width: 140,
          height: 65,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 3),
                  ],
                ),
                child: Text(
                  kampus.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.location_on, color: Colors.red, size: 32),
            ],
          ),
        ),
      if (p != null)
        Marker(
          point: LatLng(p.latitude, p.longitude),
          width: 120,
          height: 65,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Lokasi Saya',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(Icons.my_location, color: Color(0xFF0284C7), size: 30),
            ],
          ),
        ),
    ];

    return Column(
      children: [
        // Bagian Atas: OpenStreetMap + Marker
        Expanded(
          flex: 3,
          child: FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(-6.3453, 106.7340), // Default: UNPAM Pusat
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.exercise_02',
              ),
              MarkerLayer(markers: markers),
            ],
          ),
        ),

        // Bagian Bawah: Kartu Koordinat & Tombol Kontrol GPS
        Expanded(
          flex: 2,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (p != null)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              _baris(
                                Icons.south,
                                'Latitude',
                                p.latitude.toStringAsFixed(6),
                              ),
                              const Divider(height: 8),
                              _baris(
                                Icons.east,
                                'Longitude',
                                p.longitude.toStringAsFixed(6),
                              ),
                              const Divider(height: 8),
                              _baris(
                                Icons.my_location,
                                'Akurasi',
                                '${p.akurasi.toStringAsFixed(1)} m',
                              ),
                              if (p.alamat != null) ...[
                                const Divider(height: 8),
                                _baris(
                                  Icons.place_outlined,
                                  'Alamat',
                                  p.alamat!,
                                ),
                              ],
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: teksKoordinat == null
                                      ? null
                                      : () => _salin(context, teksKoordinat),
                                  icon: const Icon(Icons.copy, size: 16),
                                  label: const Text('Salin koordinat'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      vm.status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: vm.gagal ? Colors.red : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: vm.isLoading ? null : _ambilDanPindahKamera,
                      icon: vm.isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.gps_fixed),
                      label: Text(
                        vm.isLoading ? 'Mencari lokasi...' : 'Ambil GPS',
                      ),
                    ),
                    if (vm.perluPengaturanLokasi) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: vm.bukaPengaturanLokasi,
                        icon: const Icon(Icons.settings),
                        label: const Text('Buka Pengaturan Lokasi'),
                      ),
                    ],
                    if (vm.perluPengaturanAplikasi) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: vm.bukaPengaturanAplikasi,
                        icon: const Icon(Icons.settings),
                        label: const Text('Buka Pengaturan Aplikasi'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
