import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simai_flutter/simai_flutter.dart';

/// 单曲共享音量和背景偏好，单谱修正绑定实际谱面与音源。
class ChartPracticeStore {
  ChartPracticeStore._(this._prefs, this._song, this._chart);
  final SharedPreferences _prefs;
  final String _song;
  final String _chart;
  int correction = 0;
  int volume = 0;
  bool disablePv = false;
  Timer? _timer;

  static Future<ChartPracticeStore> load(
      String song, String text, String? path) async {
    String digest(String value) =>
        sha256.convert(utf8.encode(value)).toString();
    var source = path ?? '';
    if (path != null) {
      try {
        final file = File(path);
        final length = await file.length();
        final prefix = await file
            .openRead(0, length.clamp(0, 16384))
            .fold<List<int>>([], (a, b) => a..addAll(b));
        source = '$length-${sha256.convert(prefix)}';
      } on IOException {
        // 音源不可读时仍可保存手动设置。
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final songKey = 'practice_song_${digest('$song|$source')}';
    final chartKey = 'practice_chart_${digest('$songKey|$text')}';
    final store = ChartPracticeStore._(prefs, songKey, chartKey);
    try {
      final shared = jsonDecode(prefs.getString(songKey) ?? '{}') as Map;
      final local = jsonDecode(prefs.getString(chartKey) ?? '{}') as Map;
      store.volume = (shared['volume'] as int? ?? 0).clamp(-100, 100);
      store.disablePv = shared['disablePv'] == true;
      store.correction = (local['offset'] as int? ?? 0).clamp(-2000, 2000);
    } catch (_) {
      // 损坏的练习偏好不阻断谱面加载。
    }
    return store;
  }

  void apply(SimaiPlayerController controller) =>
      controller.setChartAudio(correction, volume / 100);

  void save() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 450), flush);
  }

  void flush() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    if (volume == 0 && !disablePv) {
      unawaited(_prefs.remove(_song));
    } else {
      unawaited(_prefs.setString(
          _song, jsonEncode({'volume': volume, 'disablePv': disablePv})));
    }
    if (correction == 0) {
      unawaited(_prefs.remove(_chart));
    } else {
      unawaited(_prefs.setString(_chart, jsonEncode({'offset': correction})));
    }
  }
}
