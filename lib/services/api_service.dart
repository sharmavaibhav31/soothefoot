import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class ApiService {
  static const String _defaultBaseUrl = 'http://10.0.2.2:4000';
  static const String _baseUrlPrefKey = 'hana_backend_base_url';
  static const String _pendingQueuePrefKey = 'hana_pending_sessions_queue';
  static const Duration _requestTimeout = Duration(seconds: 5);

  static String _baseUrl = const String.fromEnvironment(
    'HANA_BACKEND_URL',
    defaultValue: _defaultBaseUrl,
  );

  // In-memory cache & local fallback for offline interview demos
  static List<UserProfile> _localProfiles = [];
  static final List<SessionLog> _localSessionLogs = [];
  static final List<Map<String, dynamic>> _pendingBatch = [];

  static String get baseUrl => _baseUrl;
  static int get pendingSyncCount => _pendingBatch.length;

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_baseUrlPrefKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _baseUrl = savedUrl.trim();
      }
      final queuedRaw = prefs.getString(_pendingQueuePrefKey);
      if (queuedRaw != null && queuedRaw.isNotEmpty) {
        final list = jsonDecode(queuedRaw) as List<dynamic>;
        _pendingBatch
          ..clear()
          ..addAll(list.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      debugPrint('ApiService.init fallback: $e');
    }
  }

  static Future<void> setBaseUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    _baseUrl = cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_baseUrlPrefKey, cleaned);
    } catch (_) {}
  }

  static Future<void> _persistQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingQueuePrefKey, jsonEncode(_pendingBatch));
    } catch (_) {}
  }

  static Future<bool> testConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(_requestTimeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return body['status'] == 'ok';
      }
      return false;
    } catch (e) {
      debugPrint('SAP HANA backend health check failed: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> createProfile(UserProfile profile) async {
    _localProfiles.removeWhere((p) => p.id == profile.id);
    _localProfiles.add(profile);

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/profile'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': profile.id,
              'name': profile.name,
              'pressure_profile': profile.pressureProfile,
              'preferred_mode': profile.massagePreference.mode,
            }),
          )
          .timeout(_requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'synced': true, 'data': profile.toJson()};
      }
      return {
        'success': true,
        'synced': false,
        'data': profile.toJson(),
        'warning': 'Saved locally (HTTP ${response.statusCode})',
      };
    } catch (e) {
      debugPrint('Profile saved locally; SAP HANA sync deferred: $e');
      return {
        'success': true,
        'synced': false,
        'data': profile.toJson(),
      };
    }
  }

  static Future<Map<String, dynamic>> getProfiles() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/profiles'))
          .timeout(_requestTimeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return {'success': true, 'synced': true, 'data': body['profiles'] ?? []};
      }
    } catch (e) {
      debugPrint('Using local profiles (backend unreachable): $e');
    }
    return {
      'success': true,
      'synced': false,
      'data': _localProfiles.map((p) => p.toJson()).toList(),
    };
  }

  static Future<Map<String, dynamic>> deleteProfile(String profileId) async {
    _localProfiles.removeWhere((p) => p.id == profileId);
    try {
      final response = await http
          .delete(Uri.parse('$_baseUrl/profile/$profileId'))
          .timeout(_requestTimeout);
      return {'success': true, 'synced': response.statusCode == 200};
    } catch (e) {
      debugPrint('Profile deleted locally; backend unreachable: $e');
      return {'success': true, 'synced': false};
    }
  }

  static Future<Map<String, dynamic>> logSession(
    SessionLog sessionLog, {
    String mode = 'Normal',
    String acupointFocus = 'Arch',
    double targetTemp = 38.0,
    String deviceId = 'ZENSOLE_ESP32',
  }) async {
    _localSessionLogs.insert(0, sessionLog);
    if (_localSessionLogs.length > 200) {
      _localSessionLogs.removeLast();
    }

    final payload = {
      'session_id': sessionLog.id,
      'user_id': sessionLog.matchedProfileId ?? 'guest-user',
      'device_id': deviceId,
      'mode': mode,
      'acupoint_focus': acupointFocus,
      'target_temp': targetTemp,
      'match_accuracy': sessionLog.matchAccuracy,
      'pressure_data': sessionLog.pressureData,
      'timestamp': sessionLog.timestamp.toIso8601String(),
    };

    _pendingBatch.add(payload);
    await _persistQueue();

    // Flush in batches of 5 to save battery and network overhead
    if (_pendingBatch.length >= 5) {
      final flushResult = await flushPendingSessions();
      return {
        'success': true,
        'synced': flushResult['synced'] == true,
        'data': sessionLog.toJson(),
      };
    }

    return {'success': true, 'synced': false, 'queued': _pendingBatch.length, 'data': sessionLog.toJson()};
  }

  static Future<Map<String, dynamic>> flushPendingSessions() async {
    if (_pendingBatch.isEmpty) {
      return {'success': true, 'synced': true, 'uploaded': 0};
    }

    final batchToSend = List<Map<String, dynamic>>.from(_pendingBatch);
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/sessions/batch'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'sessions': batchToSend}),
          )
          .timeout(_requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _pendingBatch.removeRange(0, batchToSend.length);
        await _persistQueue();
        return {'success': true, 'synced': true, 'uploaded': batchToSend.length};
      }
      return {
        'success': false,
        'synced': false,
        'error': 'Server returned ${response.statusCode}',
      };
    } catch (e) {
      debugPrint('Offline queue retained (${_pendingBatch.length} pending): $e');
      return {
        'success': false,
        'synced': false,
        'queued': _pendingBatch.length,
        'error': e.toString(),
      };
    }
  }

  static Future<Map<String, dynamic>> getSessionLogs({int limit = 50}) async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/sessions?limit=$limit'))
          .timeout(_requestTimeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return {'success': true, 'synced': true, 'data': body['sessions'] ?? []};
      }
    } catch (e) {
      debugPrint('Returning local session logs: $e');
    }

    final logs = _localSessionLogs.take(limit).map((log) => log.toJson()).toList();
    return {'success': true, 'synced': false, 'data': logs};
  }

  static Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/analytics'))
          .timeout(_requestTimeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return {'success': true, 'source': 'sap-hana-cloud', 'analytics': body['analytics']};
      }
    } catch (e) {
      debugPrint('Analytics fallback to local summary: $e');
    }
    return {'success': false, 'source': 'local'};
  }

  static Future<Map<String, dynamic>> syncProfiles(List<UserProfile> profiles) async {
    _localProfiles = List.from(profiles);
    int syncedProfiles = 0;

    for (final profile in profiles) {
      final res = await createProfile(profile);
      if (res['synced'] == true) {
        syncedProfiles++;
      }
    }

    final batchRes = await flushPendingSessions();
    return {
      'success': syncedProfiles == profiles.length && (batchRes['synced'] == true || _pendingBatch.isEmpty),
      'syncedProfiles': syncedProfiles,
      'pendingSessions': _pendingBatch.length,
      'uploadedSessions': batchRes['uploaded'] ?? 0,
    };
  }

  static Future<void> clearAllData() async {
    _localProfiles.clear();
    _localSessionLogs.clear();
    _pendingBatch.clear();
    await _persistQueue();
  }
}
