import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AcupointHeatDisplay extends StatefulWidget {
  const AcupointHeatDisplay({super.key});

  @override
  State<AcupointHeatDisplay> createState() => _AcupointHeatDisplayState();
}

class _AcupointHeatDisplayState extends State<AcupointHeatDisplay> {
  String selectedAcupoint = 'Toe';

  final List<Map<String, dynamic>> acupoints = [
    {'name': 'Toe', 'active': true},
    {'name': 'Arch', 'active': false},
    {'name': 'Heel', 'active': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Acupoint Heat',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: acupoints.map((acupoint) {
              final isActive = acupoint['name'] == selectedAcupoint;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedAcupoint = acupoint['name'];
                  });
                },
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 100,
                      decoration: BoxDecoration(
                        color: isActive 
                            ? AppTheme.softPink.withOpacity(0.3)
                            : AppTheme.lightPurple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(
                          color: isActive 
                              ? AppTheme.coralPink 
                              : AppTheme.primaryPurple.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Foot outline
                          Positioned.fill(
                            child: CustomPaint(
                              painter: FootPainter(
                                isActive: isActive,
                                acupointType: acupoint['name'],
                              ),
                            ),
                          ),
                          // Heat indicator
                          if (isActive)
                            Positioned(
                              top: _getHeatPosition(acupoint['name']),
                              left: 30,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: AppTheme.coralPink,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.coralPink.withOpacity(0.5),
                                      blurRadius: 8,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      acupoint['name'],
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: isActive ? AppTheme.primaryPurple : AppTheme.textSecondary,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  double _getHeatPosition(String acupointType) {
    switch (acupointType) {
      case 'Toe':
        return 10;
      case 'Arch':
        return 40;
      case 'Heel':
        return 70;
      default:
        return 40;
    }
  }
}

class FootPainter extends CustomPainter {
  final bool isActive;
  final String acupointType;

  FootPainter({required this.isActive, required this.acupointType});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isActive 
          ? AppTheme.primaryPurple.withOpacity(0.8)
          : AppTheme.primaryPurple.withOpacity(0.3)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = isActive 
          ? AppTheme.lightPurple.withOpacity(0.3)
          : AppTheme.lightPurple.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    // Draw foot outline
    final path = Path();
    path.moveTo(size.width * 0.5, size.height * 0.1);
    path.quadraticBezierTo(size.width * 0.7, size.height * 0.15, size.width * 0.8, size.height * 0.3);
    path.quadraticBezierTo(size.width * 0.85, size.height * 0.5, size.width * 0.8, size.height * 0.7);
    path.quadraticBezierTo(size.width * 0.7, size.height * 0.9, size.width * 0.5, size.height * 0.95);
    path.quadraticBezierTo(size.width * 0.3, size.height * 0.9, size.width * 0.2, size.height * 0.7);
    path.quadraticBezierTo(size.width * 0.15, size.height * 0.5, size.width * 0.2, size.height * 0.3);
    path.quadraticBezierTo(size.width * 0.3, size.height * 0.15, size.width * 0.5, size.height * 0.1);

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, paint);

    // Draw toes
    for (int i = 0; i < 5; i++) {
      final toeX = size.width * (0.3 + i * 0.08);
      final toeY = size.height * 0.05;
      canvas.drawCircle(Offset(toeX, toeY), 3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}