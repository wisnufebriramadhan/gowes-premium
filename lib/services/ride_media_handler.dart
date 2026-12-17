import 'dart:ui' show VoidCallback;

import 'package:audio_service/audio_service.dart';

/// Handler sesi media untuk menampilkan status rekaman di notifikasi dan
/// layar kunci, lengkap dengan tombol jeda/lanjut dan selesai.
class RideMediaHandler extends BaseAudioHandler {
  VoidCallback? onPlay;
  VoidCallback? onPause;
  VoidCallback? onStop;

  @override
  Future<void> play() async {
    onPlay?.call();
  }

  @override
  Future<void> pause() async {
    onPause?.call();
  }

  @override
  Future<void> stop() async {
    onStop?.call();
    await super.stop();
  }

  /// Tampilkan atau perbarui kartu rekaman di notifikasi.
  void show({
    required String title,
    required String subtitle,
    required Duration elapsed,
    required bool playing,
  }) {
    final duration =
        elapsed > Duration.zero ? elapsed : const Duration(seconds: 1);
    mediaItem.add(
      MediaItem(
        id: 'gowes_live',
        album: 'Gowes Premium',
        title: title,
        artist: subtitle,
        duration: duration,
      ),
    );
    playbackState.add(
      playbackState.value.copyWith(
        controls: <MediaControl>[
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const <int>[0, 1],
        systemActions: const <MediaAction>{},
        processingState: AudioProcessingState.ready,
        playing: playing,
        updatePosition: elapsed,
        speed: 1.0,
      ),
    );
  }

  /// Sembunyikan notifikasi dan hentikan layanan foreground sesi media.
  Future<void> hide() async {
    await super.stop();
  }
}
