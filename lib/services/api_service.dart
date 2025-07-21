import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';

class ApiService {
  static const String baseUrl = 'https://mock-sap-hana.api.com';
  
  // Mock data storage for prototype
  static List<UserProfile> _mockProfiles = [];
  static List<SessionLog> _mockSessionLogs = [];

  // Simulate network delay
  static Future<void> _delay([int milliseconds = 500]) async {
    await Future.delayed(Duration(milliseconds: milliseconds));
  }

  static Future<bool> testConnection() async {
    try {
      await _delay(1000);
      print('Testing backend connection...');
      // Simulate 90% success rate
      return Random().nextDouble() > 0.1;
    } catch (e) {
      print('Connection test failed: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> createProfile(UserProfile profile) async {
    try {
      await _delay();
      print('Creating profile: ${profile.name}');
      
      _mockProfiles.add(profile);
      
      return {
        'success': true,
        'data': profile.toJson(),
      };
    } catch (e) {
      print('Failed to create profile: $e');
      return {
        'success': false,
        'error': 'Failed to create profile',
      };
    }
  }

  static Future<Map<String, dynamic>> getProfiles() async {
    try {
      await _delay(300);
      print('Fetching profiles...');
      
      return {
        'success': true,
        'data': _mockProfiles.map((p) => p.toJson()).toList(),
      };
    } catch (e) {
      print('Failed to fetch profiles: $e');
      return {
        'success': false,
        'error': 'Failed to fetch profiles',
      };
    }
  }

  static Future<Map<String, dynamic>> deleteProfile(String profileId) async {
    try {
      await _delay();
      print('Deleting profile: $profileId');
      
      _mockProfiles.removeWhere((p) => p.id == profileId);
      
      return {
        'success': true,
      };
    } catch (e) {
      print('Failed to delete profile: $e');
      return {
        'success': false,
        'error': 'Failed to delete profile',
      };
    }
  }

  static Future<Map<String, dynamic>> logSession(SessionLog sessionLog) async {
    try {
      print('Logging session data...');
      
      _mockSessionLogs.add(sessionLog);
      
      return {
        'success': true,
        'data': sessionLog.toJson(),
      };
    } catch (e) {
      print('Failed to log session: $e');
      return {
        'success': false,
        'error': 'Failed to log session',
      };
    }
  }

  static Future<Map<String, dynamic>> getSessionLogs({int limit = 50}) async {
    try {
      await _delay(200);
      print('Fetching session logs...');
      
      final logs = _mockSessionLogs
          .take(limit)
          .map((log) => log.toJson())
          .toList();
      
      return {
        'success': true,
        'data': logs,
      };
    } catch (e) {
      print('Failed to fetch session logs: $e');
      return {
        'success': false,
        'error': 'Failed to fetch session logs',
      };
    }
  }

  static Future<Map<String, dynamic>> syncProfiles(List<UserProfile> profiles) async {
    try {
      await _delay(1000);
      print('Syncing profiles with backend...');
      
      _mockProfiles = List.from(profiles);
      
      return {
        'success': true,
      };
    } catch (e) {
      print('Failed to sync profiles: $e');
      return {
        'success': false,
        'error': 'Failed to sync profiles',
      };
    }
  }

  static void clearAllData() {
    print('Clearing all local data...');
    _mockProfiles.clear();
    _mockSessionLogs.clear();
  }
}