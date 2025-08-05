import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../utils/pressure_utils.dart';

class AppProvider extends ChangeNotifier {
  final List<UserProfile> _profiles = [];
  List<List<double>> _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
  bool _simulationActive = false;
  bool _massageActive = false;
  UserProfile? _matchedProfile;
  double _matchAccuracy = 0;
  final List<SessionLog> _sessionLogs = [];
  Timer? _simulationTimer;

  // Getters
  List<UserProfile> get profiles => _profiles;
  List<List<double>> get currentPressureData => _currentPressureData;
  bool get simulationActive => _simulationActive;
  bool get massageActive => _massageActive;
  UserProfile? get matchedProfile => _matchedProfile;
  double get matchAccuracy => _matchAccuracy;
  List<SessionLog> get sessionLogs => _sessionLogs;

  // Profile management
  Future<void> createProfile(String name, MassagePreference massagePreference) async {
    final newProfile = UserProfile(
      id: const Uuid().v4(),
      name: name,
      pressureProfile: PressureUtils.generateRandomPressureData(),
      massagePreference: massagePreference,
      createdAt: DateTime.now(),
    );
    
    _profiles.add(newProfile);
    await ApiService.createProfile(newProfile);
    notifyListeners();
  }

  Future<void> deleteProfile(String profileId) async {
    _profiles.removeWhere((p) => p.id == profileId);
    if (_matchedProfile?.id == profileId) {
      _matchedProfile = null;
      _matchAccuracy = 0;
    }
    await ApiService.deleteProfile(profileId);
    notifyListeners();
  }

  // Simulation control
  void startPressureSimulation() {
    if (_simulationActive) return;

    _simulationActive = true;
    notifyListeners();

    _simulationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updatePressureData();
    });
  }

  void stopPressureSimulation() {
    _simulationTimer?.cancel();
    _simulationActive = false;
    notifyListeners();
  }

  void togglePressureSimulation() {
    if (_simulationActive) {
      stopPressureSimulation();
    } else {
      startPressureSimulation();
    }
  }

  void toggleMassage() {
    _massageActive = !_massageActive;
    notifyListeners();
  }

  void resetSimulation() {
    stopPressureSimulation();
    _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
    _matchedProfile = null;
    _matchAccuracy = 0;
    _massageActive = false;
    notifyListeners();
  }

  void resetState() {
    stopPressureSimulation();
    _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
    _matchedProfile = null;
    _matchAccuracy = 0;
    _massageActive = false;
    notifyListeners();
  }

  void _updatePressureData() {
    _currentPressureData = PressureUtils.generateRandomPressureData();
    
    // Find matching profile
    _findMatchingProfile();
    
    // Add session log
    final sessionLog = SessionLog(
      id: const Uuid().v4(),
      timestamp: DateTime.now(),
      pressureData: _currentPressureData,
      matchedProfileId: _matchedProfile?.id,
      matchAccuracy: _matchAccuracy,
    );
    
    _sessionLogs.insert(0, sessionLog);
    if (_sessionLogs.length > 50) {
      _sessionLogs.removeLast();
    }
    
    ApiService.logSession(sessionLog);
    notifyListeners();
  }

  void _findMatchingProfile() {
    if (_profiles.isEmpty) {
      _matchedProfile = null;
      _matchAccuracy = 0;
      return;
    }

    UserProfile? bestMatch;
    double minDistance = double.infinity;

    for (final profile in _profiles) {
      final distance = PressureUtils.calculateDistance(_currentPressureData, profile.pressureProfile);
      if (distance < minDistance) {
        minDistance = distance;
        bestMatch = profile;
      }
    }

    _matchedProfile = bestMatch;
    
    // Calculate accuracy as a percentage (inverse of distance)
    final maxDistance = sqrt(25 * 100 * 100); // Max possible distance for 5x5 grid with max value 100
    _matchAccuracy = max(0, ((1 - minDistance / maxDistance) * 100)).round().toDouble();
  }

  String _vibrationIntensity = 'Gentle';

  String get vibrationIntensity => _vibrationIntensity;

  void setVibrationIntensity(String intensity) {
    _vibrationIntensity = intensity;
    if (intensity == 'Off') {
      _massageActive = false;
    } else {
      _massageActive = true;
    }
    notifyListeners();
  }

  // Data management

  // Data management
  Future<void> clearAllData() async {
    stopPressureSimulation();
    _profiles.clear();
    _sessionLogs.clear();
    _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
    _matchedProfile = null;
    _matchAccuracy = 0;
    _massageActive = false;
    ApiService.clearAllData();
    notifyListeners();
  }

  Future<bool> testBackendConnection() async {
    return await ApiService.testConnection();
  }

  Future<void> syncWithBackend() async {
    await ApiService.syncProfiles(_profiles);
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }
}