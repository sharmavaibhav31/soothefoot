import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/profile_card.dart';
import '../widgets/create_profile_dialog.dart';
import '../theme/app_theme.dart';

class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profiles'),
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
                        'Manage up to 3 user profiles (${provider.profiles.length}/3)',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Profiles list
                if (provider.profiles.isNotEmpty) ...[
                  ...provider.profiles.map((profile) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ProfileCard(
                      profile: profile,
                      onDelete: () => _showDeleteDialog(context, provider, profile.id),
                    ),
                  )),
                ],

                // Add profile button
                if (provider.profiles.length < 3) ...[
                  Card(
                    child: InkWell(
                      onTap: () => _showCreateProfileDialog(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppTheme.primaryBlue,
                            width: 2,
                            style: BorderStyle.solid,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add,
                              color: AppTheme.primaryBlue,
                              size: 24,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Create New Profile',
                              style: TextStyle(
                                color: AppTheme.primaryBlue,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                // Empty state
                if (provider.profiles.isEmpty) ...[
                  const SizedBox(height: 40),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'No Profiles Yet',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            'Create your first profile to start tracking pressure patterns and receive personalized massage recommendations.',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _showCreateProfileDialog(BuildContext context) {
    final provider = Provider.of<AppProvider>(context, listen: false);
    
    if (provider.profiles.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum profiles reached. Please delete an existing profile to create a new one.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => const CreateProfileDialog(),
    );
  }

  void _showDeleteDialog(BuildContext context, AppProvider provider, String profileId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Profile'),
        content: const Text('Are you sure you want to delete this profile? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteProfile(profileId);
              Navigator.of(context).pop();
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorRed,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}