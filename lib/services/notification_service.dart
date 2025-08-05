// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
//
// class NotificationService {
//   final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//       FlutterLocalNotificationsPlugin();
//
//   Future<void> init() async {
//     const AndroidInitializationSettings initializationSettingsAndroid =
//         AndroidInitializationSettings('@mipmap/ic_launcher');
//
//     const InitializationSettings initializationSettings = InitializationSettings(
//       android: initializationSettingsAndroid,
//     );
//
//     await flutterLocalNotificationsPlugin.initialize(initializationSettings);
//   }
//
//   Future<void> showNotification(
//       int id, String title, String body, String payload) async {
//     const AndroidNotificationDetails androidPlatformChannelSpecifics =
//         AndroidNotificationDetails(
//       'your channel id',
//       'your channel name',
//       channelDescription: 'your channel description',
//       importance: Importance.max,
//       priority: Priority.high,
//       showWhen: false,
//     );
//     const NotificationDetails platformChannelSpecifics =
//         NotificationDetails(android: androidPlatformChannelSpecifics);
//     await flutterLocalNotificationsPlugin.show(
//       id,
//       title,
//       body,
//       platformChannelSpecifics,
//       payload: payload,
//     );
//   }
// }

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:fluttertoast/fluttertoast.dart';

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

                  Fluttertoast.showToast(
                    msg: "Connected to SootheSole",
                    toastLength: Toast.LENGTH_SHORT,
                    gravity: ToastGravity.BOTTOM,
                    backgroundColor: Colors.green,
                    textColor: Colors.white,
                    fontSize: 16.0,
                  );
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

