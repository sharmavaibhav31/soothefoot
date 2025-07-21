import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/pressure_heatmap.dart';
import '../widgets/session_log.dart';
import '../theme/app_theme.dart';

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
        if (provider.simulationActive) {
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
        title: const Text('Pressure Simulation'),
        backgroundColor: AppTheme.cardWhite,
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Real-time sensor data simulation',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Control panel
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Status row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Status',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  provider.simulationActive ? 'Active' : 'Inactive',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: provider.simulationActive 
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
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Control buttons
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: provider.togglePressureSimulation,
                                icon: Icon(provider.simulationActive ? Icons.stop : Icons.play_arrow),
                                label: Text(provider.simulationActive ? 'Stop' : 'Start'),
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
                const SizedBox(height: 24),

                // Live pressure data
                Text(
                  'Live Pressure Data',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                PressureHeatmap(data: provider.currentPressureData),
                const SizedBox(height: 24),

                // Profile match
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