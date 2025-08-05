import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/bluetooth_service.dart';
import '../widgets/vibration_intensity_control.dart';
import '../providers/app_provider.dart';
import '../widgets/wellness_mode_selector.dart';
import '../widgets/temperature_control.dart';
import '../widgets/acupoint_heat_display.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showBluetoothConnection(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Consumer<BluetoothService>(
          builder: (context, bluetoothService, child) {
            // For now, using dummy data.
            // In a real app, you'd get this from bluetoothService.availableDevices
            final availableDevices = [
              'SootheSole-1234',
              'My Insole',
              'BT-Device-5678',
            ];

            return Container(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Available Devices',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    itemCount: availableDevices.length,
                    itemBuilder: (context, index) {
                      final deviceName = availableDevices[index];
                      return ListTile(
                        leading: const Icon(Icons.bluetooth, color: AppTheme.primaryBlue),
                        title: Text(deviceName),
                        onTap: () {
                          // TODO: Implement actual connection logic
                          print('Connecting to $deviceName...');
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: () {
                        AppSettings.openAppSettings(type: AppSettingsType.bluetooth);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Scan for Devices'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: ElevatedButton(
                      onPressed: () {
                        final appProvider = Provider.of<AppProvider>(context, listen: false);
                        Provider.of<BluetoothService>(context, listen: false).forgetDevice(appProvider);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPurple,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Forget Device'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SootheSole',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryPurple,
          ),
        ),
        actions: [
          Consumer<BluetoothService>(
            builder: (context, bluetoothService, child) {
              return Padding(
                padding: const EdgeInsets.only(right: 20.0),
                child: IconButton(
                  icon: Icon(
                    bluetoothService.isConnected
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth_disabled,
                    color: bluetoothService.isConnected
                        ? AppTheme.primaryPurple
                        : Colors.grey,
                  ),
                  onPressed: () {
                    _showBluetoothConnection(context);
                  },
                ),
              );
            },
          ),
        ],
        backgroundColor: AppTheme.backgroundLight,
        elevation: 0,
        centerTitle: true,
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mode Selector
                const WellnessModeSelector(),
                const SizedBox(height: 24),

                // Temperature Control
                const TemperatureControl(),
                const SizedBox(height: 24),

                // Vibration Mode Toggle
                const VibrationIntensityControl(),
                const SizedBox(height: 24),

                // Acupoint Heat Display
                const AcupointHeatDisplay(),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}
