import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../repositories/foto_repository_impl.dart';
import '../viewmodels/camera_viewmodel.dart';

// Pembungkus memasang Provider untuk halaman ini
class CameraPage extends StatelessWidget {
  const CameraPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CameraViewModel(FotoRepositoryImpl()),
      child: const _CameraView(),
    );
  }
}

class _CameraView extends StatelessWidget {
  const _CameraView();

  // Web + kamera: buka preview webcam (butuh context, jadi di View).
  // Selain itu serahkan ke ViewModel.
  Future<void> _ambil(BuildContext context, ImageSource source) async {
    final vm = context.read<CameraViewModel>();
    if (kIsWeb && source == ImageSource.camera) {
      final hasil = await showDialog<XFile>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const WebcamDialog(),
      );
      await vm.terimaFoto(hasil);
    } else {
      await vm.ambilFoto(source);
    }
  }

  Future<void> _unggah(BuildContext context) async {
    final berhasil = await context.read<CameraViewModel>().unggah();
    if (!berhasil || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Foto berhasil diunggah'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CameraViewModel>();
    final fotoBytes = vm.fotoBytes;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Kamera dan Upload Foto',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              // Preview foto
              if (fotoBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    fotoBytes,
                    width: 250,
                    height: 250,
                    fit: BoxFit.contain,
                  ),
                )
              else
                Container(
                  width: 250,
                  height: 200,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    size: 70,
                    color: Colors.grey,
                  ),
                ),
              const SizedBox(height: 16),
              Text(vm.status, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              // Tombol Ambil Foto dan Pilih dari Galeri bersandingan
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: vm.isLoading
                          ? null
                          : () => _ambil(context, ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Ambil Foto'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: vm.isLoading
                          ? null
                          : () => _ambil(context, ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Galeri'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Tombol upload lebar penuh di bawahnya
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: fotoBytes == null || vm.isLoading
                      ? null
                      : () => _unggah(context),
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Upload ke Supabase'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              if (vm.isLoading) ...[
                const SizedBox(height: 16),
                const CircularProgressIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Dialog webcam untuk Flutter Web
class WebcamDialog extends StatefulWidget {
  const WebcamDialog({super.key});

  @override
  State<WebcamDialog> createState() => _WebcamDialogState();
}

class _WebcamDialogState extends State<WebcamDialog> {
  CameraController? _controller;
  String? _error;
  bool _siap = false;
  bool _mengambil = false;

  @override
  void initState() {
    super.initState();
    _initKamera();
  }

  Future<void> _initKamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'Webcam tidak ditemukan');
        return;
      }
      final controller = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _siap = true;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Kamera gagal dibuka: ${e.code}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Kamera gagal dibuka: $e');
    }
  }

  Future<void> _ambil(BuildContext context, ImageSource source) async {
    final vm = context.read<CameraViewModel>();
    if (kIsWeb && source == ImageSource.camera) {
      final hasil = await showDialog<XFile>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const WebcamDialog(),
      );
      if (hasil != null) {
        await vm.terimaFoto(hasil);
      } else {
        // Fallback jika batal atau webcam tidak ditemukan
        await vm.ambilFoto(ImageSource.gallery);
      }
    } else {
      await vm.ambilFoto(source);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget isi;
    if (_error != null) {
      isi = Padding(
        padding: const EdgeInsets.all(16),
        child: Text(_error!, textAlign: TextAlign.center),
      );
    } else if (!_siap || _controller == null) {
      isi = const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      isi = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: _controller!.value.aspectRatio,
          child: CameraPreview(_controller!),
        ),
      );
    }

    return AlertDialog(
      title: const Text('Ambil Foto'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: isi,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          onPressed: _siap && !_mengambil ? _ambil : null,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Jepret'),
        ),
      ],
    );
  }
}
