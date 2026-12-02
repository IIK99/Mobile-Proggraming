import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/audio_viewmodel.dart';

class MusicPlayerPage extends StatelessWidget {
  const MusicPlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AudioViewModel(),
      child: const _MusicPlayerView(),
    );
  }
}

class _MusicPlayerView extends StatelessWidget {
  const _MusicPlayerView();

  String _formatDurasi(Duration d) {
    final menit = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final detik = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$menit:$detik';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AudioViewModel>();
    final maxDetik = vm.durasi.inSeconds > 0
        ? vm.durasi.inSeconds.toDouble()
        : 1.0;
    final posDetik = vm.posisi.inSeconds.toDouble().clamp(0.0, maxDetik);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.music_note,
                  size: 72,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                vm.judulAktif,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (vm.errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  vm.errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: 16),
              Slider(
                value: posDetik,
                max: maxDetik,
                onChanged: vm.isLoading ? null : vm.seek,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDurasi(vm.posisi)),
                    Text(_formatDurasi(vm.durasi)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    iconSize: 32,
                    onPressed: vm.isLoading ? null : vm.previous,
                    icon: const Icon(Icons.skip_previous),
                  ),
                  const SizedBox(width: 20),
                  IconButton.filled(
                    iconSize: 44,
                    onPressed: vm.isLoading ? null : vm.togglePlay,
                    icon: vm.isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Icon(vm.isPlaying ? Icons.pause : Icons.play_arrow),
                  ),
                  const SizedBox(width: 20),
                  IconButton.filledTonal(
                    iconSize: 32,
                    onPressed: vm.isLoading ? null : vm.next,
                    icon: const Icon(Icons.skip_next),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
