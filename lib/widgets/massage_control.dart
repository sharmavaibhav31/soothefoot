import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';

class MassageControl extends StatelessWidget {
  const MassageControl({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Massage Control',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: provider.massageActive 
                            ? AppTheme.healingGreen 
                            : AppTheme.textSecondary,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: IconButton(
                        onPressed: () => provider.toggleMassage(
                          bluetooth: context.read<BluetoothService>(),
                        ),
                        icon: const Icon(
                          Icons.power_settings_new,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Status
                Row(
                  children: [
                    Text(
                      'Status: ',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    Text(
                      provider.massageActive ? 'Active' : 'Inactive',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: provider.massageActive 
                            ? AppTheme.healingGreen 
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),

                // Active indicator
                if (provider.massageActive) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.healingGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border(
                        left: BorderSide(
                          color: AppTheme.healingGreen,
                          width: 4,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text('🌟'),
                        const SizedBox(width: 8),
                        Text(
                          'Massage therapy in progress',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppTheme.healingGreen,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}