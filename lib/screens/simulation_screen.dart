import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pressure_heatmap.dart';
import '../widgets/session_log.dart';

class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen> {
  int _sessionDuration = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        final provider = Provider.of<AppProvider>(context, listen: false);
        if (provider.simulationActive || provider.bleStreamActive) {
          setState(() {
            _sessionDuration++;
          });
        } else {
          _sessionDuration = 0;
        }
        _startTimer();
      }
    });
  }

  String _formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pressure & Analytics'),
        backgroundColor: AppTheme.cardWhite,
      ),
      body: Consumer2<AppProvider, BluetoothService>(
        builder: (context, provider, bluetooth, child) {
          final isLiveBle = bluetooth.isConnected && provider.bleStreamActive;
          final isStreaming = isLiveBle || provider.simulationActive;
          final zones = provider.currentZoneAverages;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      Text(
                        isLiveBle
                            ? 'Live BLE GATT Sensor Stream (${bluetooth.packetsReceived} pkts)'
                            : 'Simulated sensor data (connect ZENSOLE_ESP32 for live BLE)',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Control panel
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Source',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isLiveBle
                                      ? 'BLE Live'
                                      : (provider.simulationActive ? 'Simulated' : 'Idle'),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: isStreaming
                                        ? AppTheme.healingGreen
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  'Duration',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatDuration(_sessionDuration),
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  'HANA Queue',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${provider.pendingSyncCount} pending',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppTheme.primaryPurple,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: isLiveBle ? null : provider.togglePressureSimulation,
                                icon: Icon(provider.simulationActive ? Icons.stop : Icons.play_arrow),
                                label: Text(provider.simulationActive ? 'Stop Sim' : 'Start Sim'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: provider.simulationActive
                                      ? AppTheme.errorRed
                                      : AppTheme.healingGreen,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: provider.resetSimulation,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Reset'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.primaryPurple,
                                  side: const BorderSide(color: AppTheme.primaryPurple),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Zone summary strip
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: zones.entries.map((e) {
                        return Column(
                          children: [
                            Text(e.key, style: Theme.of(context).textTheme.bodyMedium),
                            const SizedBox(height: 4),
                            Text(
                              '${e.value.toInt()}',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppTheme.primaryPurple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Live pressure data
                Text(
                  'Live Pressure Data (Smoothed)',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                PressureHeatmap(data: provider.currentPressureData),
                const SizedBox(height: 24),

                if (provider.matchedProfile != null) ...[
                  Text(
                    'Profile Match',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Matched: ${provider.matchedProfile!.name}',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppTheme.primaryPurple,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Accuracy: ${provider.matchAccuracy.toInt()}%',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: AppTheme.healingGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Session log
                Text(
                  'Session Log',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                const SessionLog(),
              ],
            ),
          );
        },
      ),
    );
  }
}
