import 'package:flutter/material.dart';
import 'dart:math';

class PressureUtils {
  static List<List<double>> generateRandomPressureData() {
    final random = Random();
    final data = <List<double>>[];
    
    for (int i = 0; i < 5; i++) {
      final row = <double>[];
      for (int j = 0; j < 5; j++) {
        // Generate more realistic pressure patterns
        // Higher pressure on heel and ball of foot areas
        double baseValue = 0;
        
        if (i == 0 || i == 4) { // Heel and toe areas
          baseValue = random.nextDouble() * 60 + 20; // 20-80
        } else if (i == 1 || i == 3) { // Mid-foot areas
          baseValue = random.nextDouble() * 40 + 10; // 10-50
        } else { // Arch area
          baseValue = random.nextDouble() * 30 + 5; // 5-35
        }
        
        // Add some randomness
        baseValue += (random.nextDouble() - 0.5) * 20;
        row.add((baseValue.clamp(0, 100)).roundToDouble());
      }
      data.add(row);
    }
    
    return data;
  }

  static double calculateDistance(List<List<double>> data1, List<List<double>> data2) {
    double sum = 0;
    
    for (int i = 0; i < 5; i++) {
      for (int j = 0; j < 5; j++) {
        final diff = data1[i][j] - data2[i][j];
        sum += diff * diff;
      }
    }
    
    return sqrt(sum);
  }

  static Color getPressureColor(double value) {
    // Normalize value to 0-1 range
    final normalized = value / 100;
    
    if (normalized < 0.2) return const Color(0xFFE3F2FD); // Very light blue
    if (normalized < 0.4) return const Color(0xFF90CAF9); // Light blue
    if (normalized < 0.6) return const Color(0xFF42A5F5); // Medium blue
    if (normalized < 0.8) return const Color(0xFF1E88E5); // Dark blue
    return const Color(0xFF1565C0); // Very dark blue
  }

  static String getPressureIntensity(double value) {
    if (value < 33) return 'Low';
    if (value < 67) return 'Medium';
    return 'High';
  }
}