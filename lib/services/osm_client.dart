import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:expense_tracker/config/osm_config.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

class OsmClient {
  OsmClient._();
  static final OsmClient instance = OsmClient._();

  final HttpClient _httpClient = HttpClient();
  Future<void> _lastRequestTime = Future.value();

  String _userAgent = 'Mizanaa/unknown ($kOsmContact)';

  Future<void> _initUserAgent() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _userAgent = 'Mizanaa/${info.version} ($kOsmContact)';
    } catch (_) {
      _userAgent = 'Mizanaa/unknown ($kOsmContact)';
    }
  }

  Future<String> _throttle() async {
    await _initUserAgent();
    final completer = Completer<String>();
    final previous = _lastRequestTime;
    _lastRequestTime = completer.future;
    await previous;
    await Future.delayed(const Duration(milliseconds: 1100));
    completer.complete(_userAgent);
    return _userAgent;
  }

  Future<HttpClientResponse?> get(Uri uri, {Duration timeout = const Duration(seconds: 8)}) async {
    final ua = await _throttle();
    try {
      final request = await _httpClient.getUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.userAgentHeader, ua);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(timeout);
      if (response.statusCode == 429 || response.statusCode >= 500) {
        return null;
      }
      return response;
    } catch (e) {
      debugPrint('OsmClient.get error: $e');
      return null;
    }
  }

  Future<HttpClientResponse?> post(Uri uri, String body, {Duration timeout = const Duration(seconds: 8)}) async {
    final ua = await _throttle();
    try {
      final request = await _httpClient.postUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.userAgentHeader, ua);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/x-www-form-urlencoded');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.write(body);
      final response = await request.close().timeout(timeout);
      if (response.statusCode == 429 || response.statusCode >= 500) {
        return null;
      }
      return response;
    } catch (e) {
      debugPrint('OsmClient.post error: $e');
      return null;
    }
  }

  Future<String?> readResponse(HttpClientResponse response) async {
    try {
      final body = await response.transform(utf8.decoder).join();
      return body;
    } catch (_) {
      return null;
    }
  }
}
