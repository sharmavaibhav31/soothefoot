import 'package:flutter/material.dart';
import 'dart:math';

class PressureUtils {
  /// Generates realistic simulated 5x5 plantar pressure data (0-100 scale).
  static List<List<double>> generateRandomPressureData() {
    final random = Random();
    final data = <List<double>>[];

    for (int i = 0; i < 5; i++) {
      final row = <double>[];
      for (int j = 0; j < 5; j++) {
        // Higher pressure on heel (row 4) and toe/ball (rows 0-1)
        double baseValue = 0;

        if (i == 0 || i == 4) {
          baseValue = random.nextDouble() * 60 + 20; // 20-80
        } else if (i == 1 || i == 3) {
          baseValue = random.nextDouble() * 40 + 10; // 10-50
        } else {
          baseValue = random.nextDouble() * 30 + 5; // 5-35
        }

        baseValue += (random.nextDouble() - 0.5) * 20;
        row.add((baseValue.clamp(0, 100)).roundToDouble());
      }
      data.add(row);
    }

    return data;
  }

  /// Expands 4 zone readings [toe, ball, arch, heel] into a 5x5 pressure grid.
  static List<List<double>> expandZonesToGrid({
    required double toe,
    required double ball,
    required double arch,
    required double heel,
  }) {
    double clampVal(double v) => v.clamp(0, 100).roundToDouble();
    return [
      [clampVal(toe * 0.85), clampVal(toe), clampVal(toe), clampVal(toe * 0.9), clampVal(toe * 0.75)],
      [clampVal(ball * 0.9), clampVal(ball), clampVal(ball), clampVal(ball * 0.95), clampVal(ball * 0.8)],
      [clampVal(arch * 0.6), clampVal(arch * 0.85), clampVal(arch), clampVal(arch * 0.9), clampVal(arch * 0.7)],
      [clampVal(arch * 0.75), clampVal(arch * 0.9), clampVal(arch), clampVal(arch * 0.95), clampVal(arch * 0.8)],
      [clampVal(heel * 0.8), clampVal(heel * 0.95), clampVal(heel), clampVal(heel * 0.95), clampVal(heel * 0.8)],
    ];
  }

  /// Computes a temporal moving average over a window of 5x5 frames to reduce sensor jitter.
  static List<List<double>> movingAverageGrid(List<List<List<double>>> window) {
    if (window.isEmpty) {
      return List.generate(5, (_) => List.filled(5, 0.0));
    }
    final result = List.generate(5, (_) => List.filled(5, 0.0));
    for (final frame in window) {
      for (int i = 0; i < 5 && i < frame.length; i++) {
        for (int j = 0; j < 5 && j < frame[i].length; j++) {
          result[i][j] += frame[i][j];
        }
      }
    }
    final count = window.length;
    for (int i = 0; i < 5; i++) {
      for (int j = 0; j < 5; j++) {
        result[i][j] = (result[i][j] / count).roundToDouble();
      }
    }
    return result;
  }

  /// Extracts zone averages (Toe, Ball, Arch, Heel) from a 5x5 pressure grid.
  static Map<String, double> extractZoneAverages(List<List<double>> grid) {
    if (grid.length < 5) {
      return {'Toe': 0, 'Ball': 0, 'Arch': 0, 'Heel': 0};
    }
    double rowAvg(List<int> rows) {
      double sum = 0;
      int count = 0;
      for (final r in rows) {
        for (final v in grid[r]) {
          sum += v;
          count++;
        }
      }
      return count == 0 ? 0 : (sum / count).roundToDouble();
    }

    return {
      'Toe': rowAvg([0]),
      'Ball': rowAvg([1]),
      'Arch': rowAvg([2, 3]),
      'Heel': rowAvg([4]),
    };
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
    final normalized = value / 100;

    if (normalized < 0.2) return const Color(0xFFE3F2FD);
    if (normalized < 0.4) return const Color(0xFF90CAF9);
    if (normalized < 0.6) return const Color(0xFF42A5F5);
    if (normalized < 0.8) return const Color(0xFF1E88E5);
    return const Color(0xFF1565C0);
  }

  static String getPressureIntensity(double value) {
    if (value < 33) return 'Low';
    if (value < 67) return 'Medium';
    return 'High';
  }
}
