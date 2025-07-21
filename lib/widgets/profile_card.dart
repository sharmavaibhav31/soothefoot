import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';

class ProfileCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onDelete;

  const ProfileCard({
    super.key,
    required this.profile,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                // Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: AppTheme.primaryBlue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                
                // Name and date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Created ${_formatDate(profile.createdAt)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                
                // Delete button
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.errorRed,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Details
            Column(
              children: [
                _buildDetailRow(
                  'Wellness Mode:',
                  profile.massagePreference.mode,
                ),
                const SizedBox(height: 8),
                _buildDetailRow(
                  'Temperature:',
                  '${profile.massagePreference.temperature.toInt()}°C',
                ),
                const SizedBox(height: 8),
                _buildDetailRow(
                  'Vibration:',
                  profile.massagePreference.vibrationEnabled ? 'Enabled' : 'Disabled',
                ),
                const SizedBox(height: 8),
                _buildDetailRow(
                  'Duration:',
                  '${profile.massagePreference.duration} min',
                ),
                const SizedBox(height: 8),
                _buildDetailRow(
                  'Acupoint Focus:',
                  profile.massagePreference.acupointFocus,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            color: AppTheme.textSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}