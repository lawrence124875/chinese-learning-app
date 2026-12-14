import 'package:audio_service/audio_service.dart';

/// 背景播放／鎖屏控制。實際播放邏輯在 Player，這裡只轉發按鈕與更新鎖屏顯示。
class CruiseAudioHandler extends BaseAudioHandler {
  Future<void> Function()? onPlay;
  Future<void> Function()? onPause;
  Future<void> Function()? onNext;
  Future<void> Function()? onPrevious;

  void show({
    required String title,
    required String subtitle,
    required bool playing,
    required int index,
    required int total,
  }) {
    mediaItem.add(MediaItem(
      id: '$index',
      title: title,
      artist: subtitle,
      album: 'Chinese Audio Cruise ($index / $total)',
    ));
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
      ],
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.ready,
      playing: playing,
    ));
  }

  @override
  Future<void> play() async => onPlay?.call();

  @override
  Future<void> pause() async => onPause?.call();

  @override
  Future<void> skipToNext() async => onNext?.call();

  @override
  Future<void> skipToPrevious() async => onPrevious?.call();

  @override
  Future<void> stop() async {
    await onPause?.call();
    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.idle,
      playing: false,
    ));
    await super.stop();
  }
}
