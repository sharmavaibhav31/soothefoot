import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';

class WellnessModeSelector extends StatefulWidget {
  const WellnessModeSelector({super.key});

  @override
  State<WellnessModeSelector> createState() => _WellnessModeSelectorState();
}

class _WellnessModeSelectorState extends State<WellnessModeSelector> {
  final List<Map<String, dynamic>> modes = [
    {
      'name': 'Period',
      'description': 'Relief during menstruation',
      'color': AppTheme.periodColor,
      'icon': '🩸',
    },
    {
      'name': 'Pregnancy',
      'description': 'Comfort in pregnancy',
      'color': AppTheme.pregnancyColor,
      'icon': '🤰',
    },
    {
      'name': 'Normal',
      'description': 'Everyday use',
      'color': AppTheme.reliefColor,
      'icon': '🚶‍♀️',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final bluetooth = context.read<BluetoothService>();
    final selectedMode = provider.selectedMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Period Relief Insole',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppTheme.primaryPurple,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Select mode',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 200,
          child: PageView.builder(
            itemCount: modes.length,
            onPageChanged: (index) {
              provider.setWellnessMode(
                modes[index]['name'] as String,
                bluetooth: bluetooth,
              );
            },
            itemBuilder: (context, index) {
              final mode = modes[index];
              final isSelected = selectedMode == mode['name'];

              return GestureDetector(
                onTap: () => provider.setWellnessMode(
                  mode['name'] as String,
                  bluetooth: bluetooth,
                ),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (mode['color'] as Color).withOpacity(0.1)
                        : AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? mode['color'] as Color : AppTheme.borderGray,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: (mode['color'] as Color).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            mode['icon'] as String,
                            style: const TextStyle(fontSize: 40),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        mode['name'] as String,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primaryPurple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        mode['description'] as String,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
