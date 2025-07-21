import 'package:flutter/material.dart';
import '../utils/pressure_utils.dart';
import '../theme/app_theme.dart';

class PressureHeatmap extends StatelessWidget {
  final List<List<double>> data;

  const PressureHeatmap({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Foot Pressure Map',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            
            // Heatmap grid
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderGray),
              ),
              child: Column(
                children: data.asMap().entries.map((rowEntry) {
                  final rowIndex = rowEntry.key;
                  final row = rowEntry.value;
                  
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: row.asMap().entries.map((colEntry) {
                      final colIndex = colEntry.key;
                      final value = colEntry.value;
                      
                      return Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: PressureUtils.getPressureColor(value),
                          border: Border.all(
                            color: Colors.white,
                            width: 0.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            value.toInt().toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            
            // Legend
            Column(
              children: [
                Text(
                  'Pressure Scale',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLegendItem('Low', const Color(0xFFE3F2FD)),
                    _buildLegendItem('Medium', const Color(0xFF42A5F5)),
                    _buildLegendItem('High', const Color(0xFF1565C0)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Column(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}