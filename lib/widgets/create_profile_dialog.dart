import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';

class CreateProfileDialog extends StatefulWidget {
  const CreateProfileDialog({super.key});

  @override
  State<CreateProfileDialog> createState() => _CreateProfileDialogState();
}

class _CreateProfileDialogState extends State<CreateProfileDialog> {
  final _nameController = TextEditingController();

  // ✅ Declare missing state variables
  String _mode = 'Normal';
  double _temperature = 37.0;
  bool _vibrationEnabled = true;
  int _duration = 15;
  String _acupointFocus = 'Arch';

  // ✅ Define the options
  final List<String> _modeOptions = ['Normal', 'Period', 'Pregnancy'];
  final List<String> _acupointOptions = ['Toe', 'Arch', 'Heel'];
  final List<int> _durationOptions = [10, 15, 20, 30, 45, 60];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                border: Border(
                  bottom: BorderSide(color: AppTheme.borderGray),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Create New Profile',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile name
                    Text('Profile Name', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        hintText: 'Enter user name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Wellness Mode
                    Text('Wellness Mode', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Row(
                      children: _modeOptions.map((option) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildOptionButton(
                              option,
                              _mode == option,
                                  () => setState(() => _mode = option),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Temperature
                    Text('Temperature (°C)', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Slider(
                      value: _temperature,
                      min: 30,
                      max: 45,
                      divisions: 15,
                      label: '${_temperature.toInt()}°C',
                      onChanged: (value) => setState(() => _temperature = value),
                    ),
                    const SizedBox(height: 24),

                    // Vibration
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Vibration Enabled', style: Theme.of(context).textTheme.titleMedium),
                        Switch(
                          value: _vibrationEnabled,
                          onChanged: (value) => setState(() => _vibrationEnabled = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Duration
                    Text('Duration (minutes)', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _durationOptions.map((option) {
                        return _buildOptionButton(
                          option.toString(),
                          _duration == option,
                              () => setState(() => _duration = option),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Acupoint Focus
                    Text('Acupoint Focus', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _acupointOptions.map((option) {
                        return SizedBox(
                          width: (MediaQuery.of(context).size.width - 80) / 2,
                          child: _buildOptionButton(
                            option,
                            _acupointFocus == option,
                                () => setState(() => _acupointFocus = option),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
                border: Border(
                  top: BorderSide(color: AppTheme.borderGray),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _createProfile,
                      child: const Text('Create Profile'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionButton(String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryPurple : AppTheme.cardWhite,
          border: Border.all(
            color: isSelected ? AppTheme.primaryPurple : AppTheme.borderGray,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  void _createProfile() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name for the profile.')),
      );
      return;
    }

    final massagePreference = MassagePreference(
      mode: _mode,
      temperature: _temperature,
      vibrationEnabled: _vibrationEnabled,
      duration: _duration,
      acupointFocus: _acupointFocus,
    );

    Provider.of<AppProvider>(context, listen: false)
        .createProfile(_nameController.text.trim(), massagePreference);

    Navigator.of(context).pop();
  }
}
