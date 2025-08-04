import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_provider.dart';
import 'screens/main_screen.dart';
import 'services/api_service.dart';
import 'services/bluetooth_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.init();
  runApp(const SmartInsoleApp());
}

class SmartInsoleApp extends StatefulWidget {
  const SmartInsoleApp({super.key});

  @override
  State<SmartInsoleApp> createState() => _SmartInsoleAppState();
}

class _SmartInsoleAppState extends State<SmartInsoleApp> {
  late final AppProvider _appProvider;
  late final BluetoothService _bluetoothService;
  StreamSubscription<BleSensorPacket>? _bleSensorSub;

  @override
  void initState() {
    super.initState();
    _appProvider = AppProvider();
    _bluetoothService = BluetoothService();
    _bleSensorSub = _bluetoothService.sensorPacketStream.listen((packet) {
      _appProvider.ingestBlePacket(packet);
    });
    _bluetoothService.addListener(_onBleStateChanged);
  }

  void _onBleStateChanged() {
    if (!_bluetoothService.isConnected) {
      _appProvider.setBleStreamInactive();
    }
  }

  @override
  void dispose() {
    _bleSensorSub?.cancel();
    _bluetoothService.removeListener(_onBleStateChanged);
    _bluetoothService.dispose();
    _appProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppProvider>.value(value: _appProvider),
        ChangeNotifierProvider<BluetoothService>.value(value: _bluetoothService),
      ],
      child: MaterialApp(
        title: 'SootheFoot (Zensole)',
        theme: AppTheme.lightTheme,
        home: const MainScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
