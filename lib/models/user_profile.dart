import 'package:flutter/material.dart';

class MassagePreference {
  final String mode; // 'Period', 'Pregnancy', 'Normal'
  final double temperature; // 30-45°C
  final bool vibrationEnabled;
  final int duration; // in minutes
  final String acupointFocus; // 'Toe', 'Arch', 'Heel'

  MassagePreference({
    required this.mode,
    required this.temperature,
    required this.vibrationEnabled,
    required this.duration,
    required this.acupointFocus,
  });

  Map<String, dynamic> toJson() {
    return {
      'mode': mode,
      'temperature': temperature,
      'vibrationEnabled': vibrationEnabled,
      'duration': duration,
      'acupointFocus': acupointFocus,
    };
  }

  factory MassagePreference.fromJson(Map<String, dynamic> json) {
    return MassagePreference(
      mode: json['mode'],
      temperature: (json['temperature'] as num).toDouble(),
      vibrationEnabled: json['vibrationEnabled'],
      duration: json['duration'],
      acupointFocus: json['acupointFocus'],
    );
  }
}

class UserProfile {
  final String id;
  final String name;
  final List<List<double>> pressureProfile; // 5x5 grid
  final MassagePreference massagePreference;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.pressureProfile,
    required this.massagePreference,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'pressureProfile': pressureProfile,
      'massagePreference': massagePreference.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      name: json['name'],
      pressureProfile: (json['pressureProfile'] as List<dynamic>)
          .map((row) => (row as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList())
          .toList(),
      massagePreference: MassagePreference.fromJson(json['massagePreference']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class SessionLog {
  final String id;
  final DateTime timestamp;
  final List<List<double>> pressureData;
  final String? matchedProfileId;
  final double matchAccuracy;

  SessionLog({
    required this.id,
    required this.timestamp,
    required this.pressureData,
    this.matchedProfileId,
    required this.matchAccuracy,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'pressureData': pressureData,
      'matchedProfileId': matchedProfileId,
      'matchAccuracy': matchAccuracy,
    };
  }

  factory SessionLog.fromJson(Map<String, dynamic> json) {
    return SessionLog(
      id: json['id'],
      timestamp: DateTime.parse(json['timestamp']),
      pressureData: (json['pressureData'] as List<dynamic>)
          .map((row) => (row as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList())
          .toList(),
      matchedProfileId: json['matchedProfileId'],
      matchAccuracy: (json['matchAccuracy'] as num).toDouble(),
    );
  }
}
