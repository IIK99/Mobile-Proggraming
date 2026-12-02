import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'safe_notifier.dart';

class AudioViewModel extends ChangeNotifier with SafeNotifier {
  final AudioPlayer _player = AudioPlayer();

  final List<Map<String, String>> playlist = const [ 
    {
      'judul': 'Sample Audio 1 (SoundHelix)',
      'url': 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    },
    {
      'judul': 'Sample Audio 2 (SoundHelix)',
      'url': 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    },
  ];

  int _currentIndex = 0;
  Duration posisi = Duration.zero;
  Duration durasi = Duration.zero;
  bool isPlaying = false;
  bool isLoading = true;
  String? errorMessage;

  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;

  String get judulAktif => playlist[_currentIndex]['judul']!;

  AudioViewModel() {
    _posSub = _player.positionStream.listen((p) {
      posisi = p;
      notifyListeners();
    });
    _durSub = _player.durationStream.listen((d) {
      durasi = d ?? Duration.zero;
      notifyListeners();
    });
    _stateSub = _player.playerStateStream.listen((state) {
      isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        next();
      }
      notifyListeners();
    });
    _muatLagu(0);
  }

  Future<void> _muatLagu(int index) async {
    isLoading = true;
    errorMessage = null;
    _currentIndex = index;
    notifyListeners();

    try {
      await _player.setUrl(playlist[index]['url']!);
    } catch (e) {
      errorMessage = 'Gagal memuat audio: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (isPlaying) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> seek(double detik) async {
    await _player.seek(Duration(seconds: detik.toInt()));
  }

  Future<void> next() async {
    final nextIndex = (_currentIndex + 1) % playlist.length;
    await _muatLagu(nextIndex);
    await _player.play();
  }

  Future<void> previous() async {
    final prevIndex = (_currentIndex - 1 + playlist.length) % playlist.length;
    await _muatLagu(prevIndex);
    await _player.play();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}