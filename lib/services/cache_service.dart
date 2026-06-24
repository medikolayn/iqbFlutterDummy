import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class CacheEntry {
  final String key;
  final dynamic data;
  final DateTime cachedAt;
  final Duration ttl;

  CacheEntry({
    required this.key,
    required this.data,
    required this.cachedAt,
    this.ttl = const Duration(hours: 24),
  });

  bool get isExpired => DateTime.now().isAfter(cachedAt.add(ttl));

  Map<String, dynamic> toMap() => {
    'key': key,
    'data': data,
    'cachedAt': cachedAt.toIso8601String(),
    'ttlSeconds': ttl.inSeconds,
  };

  factory CacheEntry.fromMap(Map<String, dynamic> map) => CacheEntry(
    key: map['key'],
    data: map['data'],
    cachedAt: DateTime.parse(map['cachedAt']),
    ttl: Duration(seconds: map['ttlSeconds'] ?? 86400),
  );
}

class CacheService {
  static const String _boxName = 'cacheBox';

  static Box get _box => Hive.box(_boxName);

  // Save data to cache
  static Future<void> save(
    String key,
    dynamic data, {
    Duration ttl = const Duration(hours: 24),
  }) async {
    try {
      final entry = CacheEntry(
        key: key,
        data: data is Map || data is List ? jsonEncode(data) : data,
        cachedAt: DateTime.now(),
        ttl: ttl,
      );
      await _box.put(key, jsonEncode(entry.toMap()));
    } catch (e) {
      debugPrint('Cache save error: $e');
    }
  }

  // Get data from cache
  static T? get<T>(String key) {
    try {
      final raw = _box.get(key);
      if (raw == null) return null;

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final entry = CacheEntry.fromMap(map);

      if (entry.isExpired) {
        _box.delete(key);
        return null;
      }

      if (T == String) return entry.data as T;
      if (T == int) return int.tryParse(entry.data.toString()) as T?;
      if (T == double) return double.tryParse(entry.data.toString()) as T?;
      if (T == bool) return (entry.data == true || entry.data == 'true') as T;

      // For Map/List, decode JSON
      if (entry.data is String) {
        try {
          return jsonDecode(entry.data as String) as T;
        } catch (_) {
          return entry.data as T;
        }
      }

      return entry.data as T;
    } catch (e) {
      debugPrint('Cache get error: $e');
      return null;
    }
  }

  // Check if valid (non-expired) cache exists
  static bool has(String key) {
    try {
      final raw = _box.get(key);
      if (raw == null) return false;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final entry = CacheEntry.fromMap(map);
      return !entry.isExpired;
    } catch (e) {
      return false;
    }
  }

  // Get cache age
  static Duration? getAge(String key) {
    try {
      final raw = _box.get(key);
      if (raw == null) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final entry = CacheEntry.fromMap(map);
      return DateTime.now().difference(entry.cachedAt);
    } catch (e) {
      return null;
    }
  }

  // Delete specific key
  static Future<void> delete(String key) async {
    await _box.delete(key);
  }

  // Clear expired entries
  static Future<int> clearExpired() async {
    int count = 0;
    final keys = _box.keys.toList();
    for (final key in keys) {
      try {
        final raw = _box.get(key);
        if (raw != null) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final entry = CacheEntry.fromMap(map);
          if (entry.isExpired) {
            await _box.delete(key);
            count++;
          }
        }
      } catch (_) {
        await _box.delete(key);
        count++;
      }
    }
    return count;
  }

  // Clear all cache
  static Future<void> clearAll() async {
    await _box.clear();
  }

  // Get total cache size (approximate)
  static int get cacheCount => _box.length;

  // Get all cache keys
  static List<String> get allKeys =>
      _box.keys.map((k) => k.toString()).toList();
}

// Offline-first data helper
class OfflineFirstHelper {
  static Future<T?> fetchWithCache<T>({
    required String cacheKey,
    required Future<T?> Function() networkFetch,
    Duration cacheTtl = const Duration(hours: 1),
    bool forceRefresh = false,
  }) async {
    // If not forcing refresh and cache is valid, return cached data
    if (!forceRefresh && CacheService.has(cacheKey)) {
      final cached = CacheService.get<T>(cacheKey);
      if (cached != null) {
        debugPrint('Cache hit: $cacheKey');
        return cached;
      }
    }

    // Try network fetch
    try {
      final data = await networkFetch();
      if (data != null) {
        await CacheService.save(cacheKey, data, ttl: cacheTtl);
        return data;
      }
    } catch (e) {
      debugPrint('Network fetch failed, trying cache: $e');
      // Fall back to possibly stale cache
      final stale = CacheService.get<T>(cacheKey);
      if (stale != null) return stale;
    }

    return null;
  }
}