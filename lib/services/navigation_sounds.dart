import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class NavigationSounds {
  final AudioPlayer player = AudioPlayer();
  final Random _random = Random();
  double _volume = 1.0;

  void setVolume(double volume) {
    _volume = volume.clamp(0.0, 1.0);
  }

  static final _alarmContext = AudioContext(
    android: const AudioContextAndroid(
      usageType: AndroidUsageType.alarm,
      contentType: AndroidContentType.music,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: const {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  Future<void> _play(Source source) async {
    try {
      await player.stop();
    } catch (_) {}
    await player.setAudioContext(_alarmContext);
    await player.play(source, volume: _volume, ctx: _alarmContext);
  }

  Future<void> playOffTrackSound() async {
    try {
      await _play(AssetSource('sound/alarm_off_track.mp3'));
    } catch (e) {
      debugPrint('Error playing off-track sound: $e');
    }
  }

  Future<void> playBackOnTrackSound() async {
    try {
      await _play(AssetSource('sound/alarm_back_on_track.mp3'));
    } catch (e) {
      debugPrint('Error playing back-on-track sound: $e');
    }
  }

  Future<void> playReversedTrackSound() async {
    try {
      final fileName = _random.nextInt(2) == 0
          ? 'sound/alarm_reverse_direction_1.mp3'
          : 'sound/alarm_reverse_direction_2.mp3';
      await _play(AssetSource(fileName));
    } catch (e) {
      debugPrint('Error playing reversed-track sound: $e');
    }
  }

  Future<void> playEndTrackSound() async {
    try {
      final fileName = _random.nextInt(2) == 0
          ? 'sound/alarm_track_end_1.mp3'
          : 'sound/alarm_track_end_2.mp3';
      await _play(AssetSource(fileName));
    } catch (e) {
      debugPrint('Error playing end-track sound: $e');
    }
  }
}
