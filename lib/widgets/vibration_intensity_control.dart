import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class VibrationIntensityControl extends StatelessWidget {
  const VibrationIntensityControl({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vibration Intensity',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildIntensityButton(context, provider, 'Off'),
                    _buildIntensityButton(context, provider, 'Gentle'),
                    _buildIntensityButton(context, provider, 'Rhythemic'),
                    _buildIntensityButton(context, provider, 'Strong'),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIntensityButton(
    BuildContext context,
    AppProvider provider,
    String intensity,
  ) {
    final bool isActive = provider.vibrationIntensity == intensity;

    return InkWell(
      onTap: () => provider.setVibrationIntensity(intensity),
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryPurple : AppTheme.backgroundLight,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isActive ? AppTheme.primaryPurple : AppTheme.textSecondary.withOpacity(0.5),
            width: 1.5,
          ),
        ),
        child: Text(
          intensity,
          style: TextStyle(
            color: isActive ? Colors.white : AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}