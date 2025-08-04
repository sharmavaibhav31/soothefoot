import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/acupoint_heat_display.dart';
import '../widgets/massage_control.dart';
import '../widgets/temperature_control.dart';
import '../widgets/vibration_intensity_control.dart';
import '../widgets/wellness_mode_selector.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showBluetoothConnection(BuildContext context) {
    final bluetooth = Provider.of<BluetoothService>(context, listen: false);
    if (!bluetooth.isConnected && !bluetooth.isScanning) {
      bluetooth.startScan();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return Consumer<BluetoothService>(
          builder: (context, bluetoothService, child) {
            final results = bluetoothService.scanResults;

            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'BLE Insole Connection',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                      if (bluetoothService.isScanning)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Status: ${bluetoothService.statusLabel}',
                    style: TextStyle(
                      color: bluetoothService.isConnected
                          ? AppTheme.healingGreen
                          : AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (bluetoothService.lastError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      bluetoothService.lastError!,
                      style: const TextStyle(color: AppTheme.errorRed, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Discovered BLE Peripherals (Target: ZENSOLE_ESP32)',
                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  if (results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          bluetoothService.isScanning
                              ? 'Scanning for BLE advertisements...'
                              : 'No BLE devices found yet. Tap Scan to search.',
                          style: const TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final r = results[index];
                          final name = r.device.platformName.isNotEmpty
                              ? r.device.platformName
                              : (r.advertisementData.advName.isNotEmpty
                                  ? r.advertisementData.advName
                                  : 'Unnamed BLE Device');
                          final isCurrent =
                              bluetoothService.device?.remoteId == r.device.remoteId &&
                                  bluetoothService.isConnected;

                          return ListTile(
                            leading: Icon(
                              isCurrent ? Icons.bluetooth_connected : Icons.bluetooth,
                              color: isCurrent ? AppTheme.healingGreen : AppTheme.primaryBlue,
                            ),
                            title: Text(name),
                            subtitle: Text('${r.device.remoteId.str} • RSSI ${r.rssi} dBm'),
                            trailing: isCurrent
                                ? const Chip(label: Text('Connected'))
                                : TextButton(
                                    onPressed: () async {
                                      await bluetoothService.connectToDevice(r.device);
                                      if (sheetContext.mounted && bluetoothService.isConnected) {
                                        Navigator.pop(sheetContext);
                                      }
                                    },
                                    child: const Text('Connect'),
                                  ),
                            onTap: () async {
                              await bluetoothService.connectToDevice(r.device);
                              if (sheetContext.mounted && bluetoothService.isConnected) {
                                Navigator.pop(sheetContext);
                              }
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: bluetoothService.isScanning
                              ? bluetoothService.stopScan
                              : () => bluetoothService.startScan(),
                          icon: Icon(bluetoothService.isScanning ? Icons.stop : Icons.search),
                          label: Text(bluetoothService.isScanning ? 'Stop Scan' : 'Scan BLE'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryPurple,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (bluetoothService.isConnected)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await bluetoothService.disconnect();
                              if (sheetContext.mounted) Navigator.pop(sheetContext);
                            },
                            child: const Text('Disconnect'),
                          ),
                        )
                      else
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              AppSettings.openAppSettings(type: AppSettingsType.bluetooth);
                            },
                            child: const Text('BT Settings'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        final appProvider =
                            Provider.of<AppProvider>(context, listen: false);
                        await bluetoothService.forgetDevice(appProvider);
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                      child: const Text(
                        'Forget Paired Insole',
                        style: TextStyle(color: AppTheme.errorRed),
                      ),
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

  Color _statusColor(BleLinkStatus status) {
    switch (status) {
      case BleLinkStatus.connected:
        return AppTheme.healingGreen;
      case BleLinkStatus.reconnecting:
      case BleLinkStatus.scanning:
      case BleLinkStatus.connecting:
        return Colors.orange;
      case BleLinkStatus.disconnected:
        return AppTheme.textSecondary;
    }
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
                padding: const EdgeInsets.only(right: 16.0),
                child: IconButton(
                  tooltip: bluetoothService.statusLabel,
                  icon: Icon(
                    bluetoothService.isConnected
                        ? Icons.bluetooth_connected
                        : (bluetoothService.isReconnecting
                            ? Icons.bluetooth_searching
                            : Icons.bluetooth_disabled),
                    color: _statusColor(bluetoothService.status),
                  ),
                  onPressed: () => _showBluetoothConnection(context),
                ),
              );
            },
          ),
        ],
        backgroundColor: AppTheme.backgroundLight,
        elevation: 0,
        centerTitle: true,
      ),
      body: Consumer2<AppProvider, BluetoothService>(
        builder: (context, provider, bluetooth, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Live BLE Link Status Pill
                InkWell(
                  onTap: () => _showBluetoothConnection(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.cardWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _statusColor(bluetooth.status).withOpacity(0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 10,
                          color: _statusColor(bluetooth.status),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'BLE: ${bluetooth.statusLabel}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (bluetooth.batteryPercent != null)
                          Text(
                            '${bluetooth.batteryPercent}%',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right, size: 18, color: AppTheme.textSecondary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Mode Selector
                const WellnessModeSelector(),
                const SizedBox(height: 24),

                // Temperature Control
                const TemperatureControl(),
                const SizedBox(height: 24),

                // Vibration Intensity Control
                const VibrationIntensityControl(),
                const SizedBox(height: 24),

                // Massage Power Control
                const MassageControl(),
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
