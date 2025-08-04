import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';
import '../services/bluetooth_service.dart';
import '../utils/pressure_utils.dart';

class AppProvider extends ChangeNotifier {
  final List<UserProfile> _profiles = [];
  List<List<double>> _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
  final List<List<List<double>>> _pressureWindow = [];
  static const int _movingAverageWindow = 3;

  bool _simulationActive = false;
  bool _bleStreamActive = false;
  bool _massageActive = false;
  UserProfile? _matchedProfile;
  double _matchAccuracy = 0;
  final List<SessionLog> _sessionLogs = [];
  Timer? _simulationTimer;

  // Active therapy control state (synced with Dashboard & BLE ESP32)
  String _selectedMode = 'Period';
  double _targetTemperature = 38.0;
  String _vibrationIntensity = 'Gentle';
  String _selectedAcupoint = 'Toe';
  DateTime? _lastSyncAt;
  String _lastSyncSummary = 'Not synced yet';

  // Getters
  List<UserProfile> get profiles => _profiles;
  List<List<double>> get currentPressureData => _currentPressureData;
  bool get simulationActive => _simulationActive;
  bool get bleStreamActive => _bleStreamActive;
  bool get massageActive => _massageActive;
  UserProfile? get matchedProfile => _matchedProfile;
  double get matchAccuracy => _matchAccuracy;
  List<SessionLog> get sessionLogs => _sessionLogs;
  String get selectedMode => _selectedMode;
  double get targetTemperature => _targetTemperature;
  String get vibrationIntensity => _vibrationIntensity;
  String get selectedAcupoint => _selectedAcupoint;
  int get pendingSyncCount => ApiService.pendingSyncCount;
  DateTime? get lastSyncAt => _lastSyncAt;
  String get lastSyncSummary => _lastSyncSummary;

  Map<String, double> get currentZoneAverages =>
      PressureUtils.extractZoneAverages(_currentPressureData);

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

  // Therapy control setters (also dispatch BLE command when connected)
  void setWellnessMode(String mode, {BluetoothService? bluetooth}) {
    _selectedMode = mode;
    _dispatchTherapyCommand(bluetooth);
    notifyListeners();
  }

  void setTargetTemperature(double temp, {BluetoothService? bluetooth}) {
    _targetTemperature = temp.clamp(30.0, 45.0);
    _dispatchTherapyCommand(bluetooth);
    notifyListeners();
  }

  void setVibrationIntensity(String intensity, {BluetoothService? bluetooth}) {
    _vibrationIntensity = intensity;
    _massageActive = intensity != 'Off';
    _dispatchTherapyCommand(bluetooth);
    notifyListeners();
  }

  void setAcupointFocus(String acupoint, {BluetoothService? bluetooth}) {
    _selectedAcupoint = acupoint;
    _dispatchTherapyCommand(bluetooth);
    notifyListeners();
  }

  void toggleMassage({BluetoothService? bluetooth}) {
    _massageActive = !_massageActive;
    if (_massageActive && _vibrationIntensity == 'Off') {
      _vibrationIntensity = 'Gentle';
    }
    _dispatchTherapyCommand(bluetooth);
    notifyListeners();
  }

  void _dispatchTherapyCommand(BluetoothService? bluetooth) {
    if (bluetooth != null && bluetooth.isConnected) {
      bluetooth.sendTherapyCommand(
        mode: _selectedMode,
        temperature: _targetTemperature,
        vibrationIntensity: _vibrationIntensity,
        acupointFocus: _selectedAcupoint,
        active: _massageActive,
      );
    }
  }

  // Live BLE sensor ingestion (with moving average smoothing)
  void ingestBlePacket(BleSensorPacket packet) {
    if (_simulationActive) {
      stopPressureSimulation();
    }
    _bleStreamActive = true;
    _recordPressureFrame(packet.pressureGrid);
  }

  void setBleStreamInactive() {
    if (_bleStreamActive) {
      _bleStreamActive = false;
      notifyListeners();
    }
  }

  // Simulation control (fallback when physical hardware is not connected)
  void startPressureSimulation() {
    if (_simulationActive) return;

    _simulationActive = true;
    notifyListeners();

    _simulationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _recordPressureFrame(PressureUtils.generateRandomPressureData());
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

  void resetSimulation() {
    stopPressureSimulation();
    _pressureWindow.clear();
    _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
    _matchedProfile = null;
    _matchAccuracy = 0;
    _massageActive = false;
    notifyListeners();
  }

  void resetState() {
    stopPressureSimulation();
    _bleStreamActive = false;
    _pressureWindow.clear();
    _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
    _matchedProfile = null;
    _matchAccuracy = 0;
    _massageActive = false;
    notifyListeners();
  }

  void _recordPressureFrame(List<List<double>> rawGrid) {
    _pressureWindow.add(rawGrid);
    if (_pressureWindow.length > _movingAverageWindow) {
      _pressureWindow.removeAt(0);
    }
    _currentPressureData = PressureUtils.movingAverageGrid(_pressureWindow);

    _findMatchingProfile();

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

    ApiService.logSession(
      sessionLog,
      mode: _selectedMode,
      acupointFocus: _selectedAcupoint,
      targetTemp: _targetTemperature,
    );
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
      final distance =
          PressureUtils.calculateDistance(_currentPressureData, profile.pressureProfile);
      if (distance < minDistance) {
        minDistance = distance;
        bestMatch = profile;
      }
    }

    _matchedProfile = bestMatch;

    final maxDistance = sqrt(25 * 100 * 100);
    _matchAccuracy = max(0, ((1 - minDistance / maxDistance) * 100)).round().toDouble();
  }

  // Data & SAP HANA Cloud sync management
  Future<void> clearAllData() async {
    stopPressureSimulation();
    _pressureWindow.clear();
    _profiles.clear();
    _sessionLogs.clear();
    _currentPressureData = List.generate(5, (_) => List.filled(5, 0.0));
    _matchedProfile = null;
    _matchAccuracy = 0;
    _massageActive = false;
    await ApiService.clearAllData();
    _lastSyncSummary = 'Local data cleared';
    notifyListeners();
  }

  Future<bool> testBackendConnection() async {
    return await ApiService.testConnection();
  }

  Future<Map<String, dynamic>> syncWithBackend() async {
    final result = await ApiService.syncProfiles(_profiles);
    _lastSyncAt = DateTime.now();
    if (result['success'] == true) {
      _lastSyncSummary =
          'Synced ${result['syncedProfiles']} profiles & ${result['uploadedSessions']} sessions';
    } else {
      _lastSyncSummary =
          'Queued offline (${result['pendingSessions']} batches pending)';
    }
    notifyListeners();
    return result;
  }

  Future<Map<String, dynamic>> getAnalyticsReport() async {
    final remote = await ApiService.getAnalytics();
    if (remote['success'] == true) {
      return remote;
    }

    // Local analytics fallback computed from recorded sessions
    final zoneTotals = {'toe': 0.0, 'ball': 0.0, 'arch': 0.0, 'heel': 0.0};
    for (final log in _sessionLogs) {
      final zones = PressureUtils.extractZoneAverages(log.pressureData);
      zoneTotals['toe'] = zoneTotals['toe']! + (zones['Toe'] ?? 0);
      zoneTotals['ball'] = zoneTotals['ball']! + (zones['Ball'] ?? 0);
      zoneTotals['arch'] = zoneTotals['arch']! + (zones['Arch'] ?? 0);
      zoneTotals['heel'] = zoneTotals['heel']! + (zones['Heel'] ?? 0);
    }
    final count = _sessionLogs.length;
    return {
      'success': true,
      'source': 'local-cache',
      'analytics': {
        'zones': zoneTotals.entries
            .map((e) => {
                  'zone': e.key,
                  'avg_pressure': count == 0 ? 0 : (e.value / count).round(),
                  'sample_count': count,
                })
            .toList(),
        'modes': [
          {
            'mode': _selectedMode,
            'session_count': count,
          }
        ],
      },
    };
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }
}
