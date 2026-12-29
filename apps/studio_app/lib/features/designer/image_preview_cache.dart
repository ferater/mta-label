/// Bounded LRU `ui.Image` decode cache for live 60fps canvas rendering of ImageElement.
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Decodes base64 PNG/JPEG/BMP bytes into GPU-backed [ui.Image] instances with
/// bounded LRU eviction and explicit `.dispose()` cleanup to avoid leaks.
class CanvasImagePreviewCache {
  CanvasImagePreviewCache({this.maxEntries = 24});

  final int maxEntries;
  final LinkedHashMap<String, ui.Image> _cache = LinkedHashMap();
  final Set<String> _inFlight = <String>{};
  final Set<String> _failed = <String>{};

  /// Returns a cached [ui.Image] synchronously if ready, or kicks off async
  /// decoding and invokes [onDecoded] once complete.
  ui.Image? getOrDecode(String base64Data, VoidCallback onDecoded) {
    if (base64Data.isEmpty) return null;
    final key = _cacheKey(base64Data);

    final hit = _cache.remove(key);
    if (hit != null) {
      // Refresh LRU recency
      _cache[key] = hit;
      return hit;
    }

    if (_inFlight.contains(key) || _failed.contains(key)) {
      return null;
    }

    _inFlight.add(key);
    try {
      final bytes = base64Decode(base64Data);
      ui.decodeImageFromList(bytes, (ui.Image image) {
        _inFlight.remove(key);
        _insert(key, image);
        onDecoded();
      });
    } on Object {
      _inFlight.remove(key);
      _failed.add(key);
    }
    return null;
  }

  void _insert(String key, ui.Image image) {
    final existing = _cache.remove(key);
    existing?.dispose();
    _cache[key] = image;
    while (_cache.length > maxEntries) {
      final oldestKey = _cache.keys.first;
      _cache.remove(oldestKey)?.dispose();
    }
  }

  String _cacheKey(String base64Data) {
    final len = base64Data.length;
    final head = len > 32 ? base64Data.substring(0, 32) : base64Data;
    final tail = len > 32 ? base64Data.substring(len - 16) : '';
    return '$len:$head:$tail';
  }

  void dispose() {
    for (final img in _cache.values) {
      img.dispose();
    }
    _cache.clear();
    _inFlight.clear();
    _failed.clear();
  }
}
