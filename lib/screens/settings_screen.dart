import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppTheme.cardWhite,
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    'App configuration, BLE sync & SAP HANA Cloud',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 24),

                // App statistics
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'App Statistics',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '${provider.profiles.length}',
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    color: AppTheme.primaryPurple,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Profiles',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  '${provider.sessionLogs.length}',
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    color: AppTheme.primaryPurple,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sessions',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  '${provider.pendingSyncCount}',
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    color: AppTheme.primaryPurple,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Queued',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Sync status: ${provider.lastSyncSummary}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                _buildSettingsOption(
                  context,
                  icon: Icons.cloud_sync,
                  title: 'Test SAP HANA Connection',
                  subtitle: 'Endpoint: ${ApiService.baseUrl}',
                  onTap: () => _testConnection(context, provider),
                ),
                const SizedBox(height: 12),
                _buildSettingsOption(
                  context,
                  icon: Icons.sync,
                  title: 'Sync Queued Batches to HANA',
                  subtitle: '${provider.pendingSyncCount} reading(s) waiting in offline queue',
                  onTap: () => _syncData(context, provider),
                ),
                const SizedBox(height: 12),
                _buildSettingsOption(
                  context,
                  icon: Icons.bar_chart,
                  title: 'SAP HANA Cloud Analytics',
                  subtitle: 'View foot-zone pressure averages & mode usage',
                  onTap: () => _showAnalytics(context, provider),
                ),
                const SizedBox(height: 12),
                _buildSettingsOption(
                  context,
                  icon: Icons.link,
                  title: 'Configure Backend URL',
                  subtitle: 'Set Express / BTP API base URL',
                  onTap: () => _configureBackendUrl(context),
                ),
                const SizedBox(height: 12),
                _buildSettingsOption(
                  context,
                  icon: Icons.privacy_tip,
                  title: 'Privacy & Data Security',
                  subtitle: 'Local BLE control; server-held HANA credentials',
                  onTap: () => _showPrivacySettings(context),
                ),
                const SizedBox(height: 12),
                _buildSettingsOption(
                  context,
                  icon: Icons.delete_forever,
                  title: 'Clear All Data',
                  subtitle: 'Delete local profiles, sessions & sync queue',
                  onTap: () => _showClearDataDialog(context, provider),
                  isDestructive: true,
                ),
                const SizedBox(height: 40),

                Center(
                  child: Column(
                    children: [
                      Text(
                        'SootheFoot (Zensole) v1.0.0',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ESP32 BLE + Flutter + SAP HANA Cloud',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingsOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(
          icon,
          color: isDestructive ? AppTheme.errorRed : AppTheme.primaryPurple,
          size: 24,
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: isDestructive ? AppTheme.errorRed : null,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(subtitle),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  void _testConnection(BuildContext context, AppProvider provider) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Checking SAP HANA API...'),
          ],
        ),
      ),
    );

    final success = await provider.testBackendConnection();

    if (context.mounted) {
      Navigator.of(context).pop();
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('SAP HANA Backend'),
          content: Text(success
              ? 'Connected to SAP HANA Cloud API at ${ApiService.baseUrl}!'
              : 'Could not reach ${ApiService.baseUrl}. Readings are queued locally and will sync automatically when online.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  void _syncData(BuildContext context, AppProvider provider) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Syncing batch to SAP HANA...'),
          ],
        ),
      ),
    );

    final result = await provider.syncWithBackend();

    if (context.mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['success'] == true
                ? 'Synced ${result['syncedProfiles']} profiles & ${result['uploadedSessions']} sessions to SAP HANA!'
                : 'Backend offline — ${result['pendingSessions']} batch(es) safely queued locally.',
          ),
        ),
      );
    }
  }

  void _showAnalytics(BuildContext context, AppProvider provider) async {
    final report = await provider.getAnalyticsReport();
    if (!context.mounted) return;
    final analytics = report['analytics'] as Map<String, dynamic>? ?? {};
    final zones = (analytics['zones'] as List<dynamic>? ?? []);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Analytics (${report['source']})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Average Pressure by Foot Zone:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (zones.isEmpty)
              const Text('No readings recorded yet.')
            else
              ...zones.map((z) {
                final m = z as Map<String, dynamic>;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text((m['zone'] ?? '').toString().toUpperCase()),
                      Text('${m['avg_pressure'] ?? 0} (${m['sample_count'] ?? 0} samples)'),
                    ],
                  ),
                );
              }),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _configureBackendUrl(BuildContext context) {
    final controller = TextEditingController(text: ApiService.baseUrl);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('SAP HANA API Base URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'http://10.0.2.2:4000',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ApiService.setBaseUrl(controller.text);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showPrivacySettings(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy & Security'),
        content: const Text(
          '• Therapy controls stay local over Bluetooth Low Energy.\n'
          '• SAP HANA Cloud credentials live strictly on the Node.js API server, never inside the mobile app.\n'
          '• Offline sessions are buffered locally until synced.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
            'This will delete all local profiles, session logs, and queued SAP HANA uploads. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.clearAllData();
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All local data cleared!')),
              );
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorRed,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
