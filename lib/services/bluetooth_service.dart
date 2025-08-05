import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:smart_insole_app/providers/app_provider.dart';

import 'package:smart_insole_app/providers/app_provider.dart';

class BluetoothService with ChangeNotifier {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _controlChar;
  bool _isConnected = false;
  StreamSubscription<BluetoothConnectionState>? _connectionStateSubscription;

  BluetoothDevice? get device => _device;
  bool get isConnected => _isConnected;

  BluetoothService() {
    FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.on) {
        scanAndConnect();
      }
    });
  }

  void scanAndConnect() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));

    FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult r in results) {
        if (r.device.platformName == "ZENSOLE_ESP32") {
          FlutterBluePlus.stopScan();
          _device = r.device;
          _connectionStateSubscription =
              _device!.connectionState.listen((state) {
                _isConnected = state == BluetoothConnectionState.connected;
                if (_isConnected) {
                  _discoverServices();
                  debugPrint('Connected to SootheSole device');
                }
                notifyListeners();
              });
          _device!.connect();
        }
      }
    });
  }

  Future<void> _discoverServices() async {
    if (_device == null) return;
    var services = await _device!.discoverServices();
    for (var service in services) {
      for (var characteristic in service.characteristics) {
        if (characteristic.uuid.toString() ==
            "abcd1234-5678-90ab-cdef-123456789abc") {
          _controlChar = characteristic;
        }
      }
    }
  }

  Future<void> disconnect() async {
    if (_device != null) {
      await _device!.disconnect();
      _isConnected = false;
      _device = null;
      _controlChar = null;
      notifyListeners();
      debugPrint('Disconnected from device');
    }
  }

  Future<void> forgetDevice(AppProvider appProvider) async {
    await disconnect();
    appProvider.resetState();
    // Here you might also want to clear any stored device identifiers
    // from shared_preferences or other storage.
    debugPrint('Device forgotten');
  }

  void sendCommand(String cmd) {
    if (_controlChar != null && _isConnected) {
      _controlChar!.write(utf8.encode(cmd));
    }
  }

  @override
  void dispose() {
    _connectionStateSubscription?.cancel();
    _device?.disconnect();
    super.dispose();
  }
}
