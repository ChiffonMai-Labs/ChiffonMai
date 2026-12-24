import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../utils/CharterCatalog.dart';

class CharterCatalogService {
  static const _key = 'charters-v1';
  static Future<void>? _loading;
  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      CharterCatalog.current = CharterCatalog.parse(
          await rootBundle.loadString('assets/data/$_key.json'));
    } catch (_) {
      // 资源缺失时仍可用缓存或原始署名。
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_key);
      if (cached != null) {
        try {
          final catalog = CharterCatalog.parse(cached);
          if (catalog.version > CharterCatalog.current.version) {
            CharterCatalog.current = catalog;
          }
        } catch (_) {
          // 损坏的缓存不应阻止后续更新。
        }
      }
      unawaited(_refresh(prefs));
    } catch (_) {
      // 无本地存储权限时沿用内置资料。
    }
  }

  // 后台更新下次冷启动生效，避免当前页面中途换表。
  static Future<void> _refresh(SharedPreferences prefs) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final age = now - (prefs.getInt('$_key.checked') ?? 0);
      if (age >= 0 && age < const Duration(hours: 6).inMilliseconds) return;
      final response = await http
          .get(Uri.parse('${ApiUrls.BackendBaseUrl}/$_key.json'))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200 || response.bodyBytes.length > 512000)
        return;
      final source = utf8.decode(response.bodyBytes);
      final catalog = CharterCatalog.parse(source);
      if (catalog.version > CharterCatalog.current.version) {
        if (!await prefs.setString(_key, source)) return;
      }
      await prefs.setInt('$_key.checked', now);
    } catch (_) {
      // 网络错误或资料不完整时保留上一次有效版本。
    }
  }
}
