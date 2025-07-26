import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_insole_app/providers/app_provider.dart';
import 'package:smart_insole_app/utils/pressure_utils.dart';

enum BleLinkStatus {
  disconnected,
  scanning,
  connecting,
  connected,
  reconnecting,
}

class BleSensorPacket {
  final List<List<double>> pressureGrid;
  final double? temperature;
  final int? batteryPercent;
  final DateTime receivedAt;

  BleSensorPacket({
    required this.pressureGrid,
    this.temperature,
    this.batteryPercent,
    required this.receivedAt,
  });

  /// Parses either JSON (`{"z":[toe,ball,arch,heel],"t":38.2,"bat":88}` or `{"p":[25 vals]}`)
  /// or comma-separated numeric readings (`toe,ball,arch,heel` or 25 values).
  static BleSensorPacket? parse(String rawPayload) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) return null;

    try {
      if (trimmed.startsWith('{')) {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final temp = (decoded['t'] as num?)?.toDouble();
          final bat = (decoded['bat'] as num?)?.toInt();

          if (decoded['p'] is List && (decoded['p'] as List).length == 25) {
            final flat = (decoded['p'] as List).map((e) => (e as num).toDouble()).toList();
            final grid = List.generate(5, (r) => flat.sublist(r * 5, (r + 1) * 5));
            return BleSensorPacket(
              pressureGrid: grid,
              temperature: temp,
              batteryPercent: bat,
              receivedAt: DateTime.now(),
            );
          }

          if (decoded['z'] is List && (decoded['z'] as List).length >= 4) {
            final z = (decoded['z'] as List).map((e) => (e as num).toDouble()).toList();
            return BleSensorPacket(
              pressureGrid: PressureUtils.expandZonesToGrid(
                toe: z[0],
                ball: z[1],
                arch: z[2],
                heel: z[3],
              ),
              temperature: temp,
              batteryPercent: bat,
              receivedAt: DateTime.now(),
            );
          }
        }
      }

      // Fallback CSV format: 4 zone values or 25 grid values
      final parts = trimmed
          .split(',')
          .map((s) => double.tryParse(s.trim()))
          .whereType<double>()
          .toList();

      if (parts.length == 25) {
        final grid = List.generate(5, (r) => parts.sublist(r * 5, (r + 1) * 5));
        return BleSensorPacket(pressureGrid: grid, receivedAt: DateTime.now());
      }
      if (parts.length >= 4) {
        return BleSensorPacket(
          pressureGrid: PressureUtils.expandZonesToGrid(
            toe: parts[0],
            ball: parts[1],
            arch: parts[2],
            heel: parts[3],
          ),
          receivedAt: DateTime.now(),
        );
      }
    } catch (e) {
      debugPrint('Failed to parse BLE sensor packet "$trimmed": $e');
    }
    return null;
  }
}

class BluetoothService with ChangeNotifier {
  static const String targetDeviceName = 'ZENSOLE_ESP32';
  static const String serviceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String controlCharUuid = 'abcd1234-5678-90ab-cdef-123456789abc';
  static const String sensorCharUuid = 'abcd1235-5678-90ab-cdef-123456789abc';
  static const String _savedDeviceIdKey = 'ble_last_device_id';
  static const String _savedDeviceNameKey = 'ble_last_device_name';

  BluetoothDevice? _device;
  BluetoothCharacteristic? _controlChar;
  BluetoothCharacteristic? _sensorChar;

  BleLinkStatus _status = BleLinkStatus.disconnected;
  BluetoothAdapterState _adapterState = BluetoothAdapterState.unknown;
  List<ScanResult> _scanResults = [];
  String? _lastError;
  int _packetsReceived = 0;
  DateTime? _lastPacketAt;
  int? _batteryPercent;
  bool _manualDisconnect = false;
  int _reconnectAttempts = 0;

  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<List<ScanResult>>? _scanResultsSub;
  StreamSubscription<bool>? _isScanningSub;
  StreamSubscription<BluetoothConnectionState>? _connectionStateSub;
  StreamSubscription<List<int>>? _sensorNotifySub;
  Timer? _reconnectTimer;

  final StreamController<BleSensorPacket> _sensorStreamController =
      StreamController<BleSensorPacket>.broadcast();

  BluetoothDevice? get device => _device;
  BleLinkStatus get status => _status;
  bool get isConnected => _status == BleLinkStatus.connected;
  bool get isScanning => _status == BleLinkStatus.scanning;
  bool get isReconnecting => _status == BleLinkStatus.reconnecting;
  BluetoothAdapterState get adapterState => _adapterState;
  List<ScanResult> get scanResults => List.unmodifiable(_scanResults);
  String? get lastError => _lastError;
  int get packetsReceived => _packetsReceived;
  DateTime? get lastPacketAt => _lastPacketAt;
  int? get batteryPercent => _batteryPercent;
  Stream<BleSensorPacket> get sensorPacketStream => _sensorStreamController.stream;

  String get connectedDeviceName {
    if (_device == null) return targetDeviceName;
    final name = _device!.platformName.trim();
    return name.isNotEmpty ? name : targetDeviceName;
  }

  String get statusLabel {
    switch (_status) {
      case BleLinkStatus.disconnected:
        return 'Disconnected';
      case BleLinkStatus.scanning:
        return 'Scanning BLE...';
      case BleLinkStatus.connecting:
        return 'Connecting...';
      case BleLinkStatus.connected:
        return 'Connected ($connectedDeviceName)';
      case BleLinkStatus.reconnecting:
        return 'Reconnecting...';
    }
  }

  BluetoothService() {
    _initAdapterListener();
  }

  void _initAdapterListener() {
    try {
      _adapterSub = FlutterBluePlus.adapterState.listen(
        (state) {
          _adapterState = state;
          if (state == BluetoothAdapterState.on && _status == BleLinkStatus.disconnected) {
            scanAndConnect();
          } else if (state == BluetoothAdapterState.off) {
            _status = BleLinkStatus.disconnected;
            _lastError = 'Bluetooth adapter is turned off';
            notifyListeners();
          }
        },
        onError: (e) {
          debugPrint('BLE adapter stream error: $e');
        },
      );
    } catch (e) {
      debugPrint('BLE unavailable on this platform/test environment: $e');
    }
  }

  Future<void> startScan({Duration timeout = const Duration(seconds: 10)}) async {
    _lastError = null;
    _scanResults = [];
    _status = BleLinkStatus.scanning;
    notifyListeners();

    await _scanResultsSub?.cancel();
    await _isScanningSub?.cancel();

    try {
      _scanResultsSub = FlutterBluePlus.scanResults.listen((results) {
        final byId = <String, ScanResult>{};
        for (final r in results) {
          byId[r.device.remoteId.str] = r;
        }
        final list = byId.values.toList();
        list.sort((a, b) {
          final aMatch = _isSootheFootDevice(a) ? 0 : 1;
          final bMatch = _isSootheFootDevice(b) ? 0 : 1;
          if (aMatch != bMatch) return aMatch.compareTo(bMatch);
          return b.rssi.compareTo(a.rssi);
        });
        _scanResults = list;
        notifyListeners();
      });

      _isScanningSub = FlutterBluePlus.isScanning.listen((scanning) {
        if (!scanning && _status == BleLinkStatus.scanning) {
          _status = _device != null && _status == BleLinkStatus.connected
              ? BleLinkStatus.connected
              : BleLinkStatus.disconnected;
          notifyListeners();
        }
      });

      await FlutterBluePlus.startScan(timeout: timeout);
    } catch (e) {
      _status = BleLinkStatus.disconnected;
      _lastError = 'Scan failed: $e';
      debugPrint(_lastError);
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (e) {
      debugPrint('Error stopping BLE scan: $e');
    }
    if (_status == BleLinkStatus.scanning) {
      _status = BleLinkStatus.disconnected;
      notifyListeners();
    }
  }

  bool _isSootheFootDevice(ScanResult r) {
    final name = r.device.platformName.toUpperCase();
    final advName = r.advertisementData.advName.toUpperCase();
    final hasService = r.advertisementData.serviceUuids
        .any((u) => u.toString().toLowerCase() == serviceUuid);
    return name.contains('ZENSOLE') ||
        name.contains('SOOTHESOLE') ||
        name.contains('SOOTHEFOOT') ||
        advName.contains('ZENSOLE') ||
        hasService;
  }

  Future<void> scanAndConnect() async {
    await startScan(timeout: const Duration(seconds: 12));
    // Auto-connect if our target peripheral appears
    for (final r in _scanResults) {
      if (_isSootheFootDevice(r)) {
        await connectToDevice(r.device);
        break;
      }
    }
  }

  Future<void> connectToDevice(BluetoothDevice targetDevice) async {
    _reconnectTimer?.cancel();
    _manualDisconnect = false;
    _lastError = null;
    await stopScan();

    _device = targetDevice;
    _status = BleLinkStatus.connecting;
    notifyListeners();

    await _connectionStateSub?.cancel();
    _connectionStateSub = _device!.connectionState.listen((state) async {
      if (state == BluetoothConnectionState.connected) {
        _reconnectAttempts = 0;
        _status = BleLinkStatus.connected;
        await _persistDevice(targetDevice);
        await _discoverServicesAndSubscribe();
        notifyListeners();
      } else if (state == BluetoothConnectionState.disconnected) {
        _controlChar = null;
        _sensorChar = null;
        await _sensorNotifySub?.cancel();

        if (_manualDisconnect) {
          _status = BleLinkStatus.disconnected;
        } else {
          _scheduleReconnect();
        }
        notifyListeners();
      }
    });

    try {
      await _device!.connect(timeout: const Duration(seconds: 12), autoConnect: false);
    } catch (e) {
      _lastError = 'Connection failed: $e';
      _status = BleLinkStatus.disconnected;
      debugPrint(_lastError);
      notifyListeners();
    }
  }

  void _scheduleReconnect() {
    if (_device == null || _manualDisconnect || _reconnectAttempts >= 3) {
      _status = BleLinkStatus.disconnected;
      return;
    }
    _reconnectAttempts++;
    _status = BleLinkStatus.reconnecting;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: 2 * _reconnectAttempts), () async {
      if (_device != null && !_manualDisconnect && !isConnected) {
        try {
          await _device!.connect(timeout: const Duration(seconds: 10), autoConnect: false);
        } catch (e) {
          debugPrint('BLE reconnect attempt $_reconnectAttempts failed: $e');
          _scheduleReconnect();
          notifyListeners();
        }
      }
    });
  }

  Future<void> _discoverServicesAndSubscribe() async {
    if (_device == null) return;
    try {
      final services = await _device!.discoverServices();
      for (final service in services) {
        for (final characteristic in service.characteristics) {
          final uuid = characteristic.uuid.toString().toLowerCase();
          if (uuid == controlCharUuid) {
            _controlChar = characteristic;
          } else if (uuid == sensorCharUuid ||
              (service.uuid.toString().toLowerCase() == serviceUuid &&
                  characteristic.properties.notify)) {
            _sensorChar = characteristic;
          }
        }
      }

      if (_sensorChar != null && _sensorChar!.properties.notify) {
        // Writes CCCD descriptor (0x2902) to enable BLE notifications
        await _sensorChar!.setNotifyValue(true);
        await _sensorNotifySub?.cancel();
        _sensorNotifySub = _sensorChar!.onValueReceived.listen(_handleIncomingBytes);
      }
    } catch (e) {
      _lastError = 'Service discovery error: $e';
      debugPrint(_lastError);
    }
  }

  void _handleIncomingBytes(List<int> bytes) {
    if (bytes.isEmpty) return;
    final payload = utf8.decode(bytes, allowMalformed: true);
    final packet = BleSensorPacket.parse(payload);
    if (packet != null) {
      _packetsReceived++;
      _lastPacketAt = packet.receivedAt;
      if (packet.batteryPercent != null) {
        _batteryPercent = packet.batteryPercent;
      }
      _sensorStreamController.add(packet);
      notifyListeners();
    }
  }

  Future<void> _persistDevice(BluetoothDevice dev) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_savedDeviceIdKey, dev.remoteId.str);
      await prefs.setString(_savedDeviceNameKey, dev.platformName);
    } catch (_) {}
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    await _sensorNotifySub?.cancel();
    if (_device != null) {
      try {
        await _device!.disconnect();
      } catch (e) {
        debugPrint('Disconnect error: $e');
      }
    }
    _status = BleLinkStatus.disconnected;
    _controlChar = null;
    _sensorChar = null;
    notifyListeners();
  }

  Future<void> forgetDevice(AppProvider appProvider) async {
    await disconnect();
    _device = null;
    _packetsReceived = 0;
    _batteryPercent = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_savedDeviceIdKey);
      await prefs.remove(_savedDeviceNameKey);
    } catch (_) {}
    appProvider.resetState();
    notifyListeners();
  }

  Future<bool> sendCommand(String cmd) async {
    if (_controlChar == null || !isConnected) {
      debugPrint('BLE command skipped (not connected): $cmd');
      return false;
    }
    try {
      final canWriteWithoutResponse = _controlChar!.properties.writeWithoutResponse;
      await _controlChar!.write(
        utf8.encode(cmd),
        withoutResponse: canWriteWithoutResponse,
      );
      debugPrint('BLE TX: $cmd');
      return true;
    } catch (e) {
      _lastError = 'Write failed: $e';
      debugPrint(_lastError);
      notifyListeners();
      return false;
    }
  }

  Future<bool> sendTherapyCommand({
    required String mode,
    required double temperature,
    required String vibrationIntensity,
    required String acupointFocus,
    required bool active,
  }) {
    final vibCode = switch (vibrationIntensity) {
      'Gentle' => 1,
      'Rhythmic' || 'Rhythemic' => 2,
      'Strong' => 3,
      _ => 0,
    };
    final cmd =
        'MODE=$mode;TEMP=${temperature.toStringAsFixed(1)};VIB=$vibCode;ZONE=$acupointFocus;ON=${active ? 1 : 0}';
    return sendCommand(cmd);
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _adapterSub?.cancel();
    _scanResultsSub?.cancel();
    _isScanningSub?.cancel();
    _connectionStateSub?.cancel();
    _sensorNotifySub?.cancel();
    _sensorStreamController.close();
    _device?.disconnect();
    super.dispose();
  }
}
