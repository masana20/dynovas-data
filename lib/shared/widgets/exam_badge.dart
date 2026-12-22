import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';

/// Circular 360° exam body logo avatar (WAEC, NECO, NABTEB, NBAIS, JAMB).
class ExamCircleAvatar extends StatelessWidget {
  const ExamCircleAvatar({super.key, required this.exam, this.size = 44});

  final ExamBody exam;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: exam.accentColor.withValues(alpha: 0.24),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          exam.assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
