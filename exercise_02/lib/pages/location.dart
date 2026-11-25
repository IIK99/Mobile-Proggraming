import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class _LocationView extends StatelessWidget {
  const _LocationView();

  // Menyalin koordinat ke clipboard
  Future<void> _salin(BuildContext context, String teks) async {
    await Clipboard.setData(ClipboardData(text: teks));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Koordinat disalin')));
  }

  Widget _baris(IconData ikon, String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(ikon, size: 20, color: Colors.blueGrey),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: Colors.black54)),
          const Spacer(),
          Text(nilai, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LokasiViewModel>();
    final p = vm.lokasi;
    final teksKoordinat = vm.teksKoordinat;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Lokasi GPS',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Icon(
                p != null ? Icons.location_on : Icons.location_off_outlined,
                size: 70,
                color: p != null ? Colors.green : Colors.grey,
              ),
              const SizedBox(height: 16),
              // Kartu hasil koordinat
              if (p != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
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
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: teksKoordinat == null
                                ? null
                                : () => _salin(context, teksKoordinat),
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Salin koordinat'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              // Status / pesan error
              Text(
                vm.status,
                textAlign: TextAlign.center,
                style: TextStyle(color: vm.gagal ? Colors.red : Colors.black87),
              ),
              const SizedBox(height: 20),
              // Tombol ambil GPS
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: vm.isLoading ? null : vm.ambil,
                  icon: vm.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.gps_fixed),
                  label: Text(vm.isLoading ? 'Mencari lokasi...' : 'Ambil GPS'),
                ),
              ),
              // Tombol bantuan jika perlu mengubah pengaturan
              if (vm.perluPengaturanLokasi) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: vm.bukaPengaturanLokasi,
                    icon: const Icon(Icons.settings),
                    label: const Text('Buka Pengaturan Lokasi'),
                  ),
                ),
              ],
              if (vm.perluPengaturanAplikasi) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: vm.bukaPengaturanAplikasi,
                    icon: const Icon(Icons.settings),
                    label: const Text('Buka Pengaturan Aplikasi'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
