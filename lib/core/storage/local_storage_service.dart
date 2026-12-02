import 'dart:convert';
import 'package:hive_ce_flutter/hive_flutter.dart';
import '../utils/app_logger.dart';

class LocalStorageService {
  static const String productsBoxName = 'products_cache_box';
  static const String metadataBoxName = 'metadata_cache_box';

  Box<String>? _productsBox;
  Box<String>? _metadataBox;

  Future<void> init() async {
    try {
      await Hive.initFlutter();
      _productsBox = await Hive.openBox<String>(productsBoxName);
      _metadataBox = await Hive.openBox<String>(metadataBoxName);
    } catch (e, st) {
      AppLogger.error(
        'Failed to initialize Hive CE local storage',
        error: e,
        stackTrace: st,
        name: 'LocalStorageService',
      );
    }
  }

  Future<void> putJson(
    String key,
    Map<String, dynamic> value, {
    bool isMetadata = false,
  }) async {
    try {
      final box = isMetadata ? _metadataBox : _productsBox;
      if (box == null || !box.isOpen) return;
      await box.put(key, jsonEncode(value));
    } catch (e, st) {
      AppLogger.error(
        'Failed to write cache for key: $key',
        error: e,
        stackTrace: st,
        name: 'LocalStorageService',
      );
    }
  }

  Map<String, dynamic>? getJson(
    String key, {
    bool isMetadata = false,
  }) {
    try {
      final box = isMetadata ? _metadataBox : _productsBox;
      if (box == null || !box.isOpen) return null;
      final raw = box.get(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (e, st) {
      AppLogger.error(
        'Failed to read cache for key: $key',
        error: e,
        stackTrace: st,
        name: 'LocalStorageService',
      );
      return null;
    }
  }
}
