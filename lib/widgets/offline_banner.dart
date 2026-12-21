import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Non-intrusive banner displayed when Cloud Firestore is unreachable and the
/// app is serving bundled offline curriculum data.
class OfflineBanner extends StatelessWidget {
  final String message;

  const OfflineBanner({
    super.key,
    this.message = 'Offline mode: showing bundled curriculum.',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final bgColor = isDark
        ? Colors.amber.shade900.withValues(alpha: 0.25)
        : Colors.amber.shade50;
    final borderColor = isDark
        ? Colors.amber.shade700.withValues(alpha: 0.6)
        : Colors.amber.shade200;
    final fgColor = isDark ? Colors.amber.shade200 : Colors.amber.shade900;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 16, color: fgColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: fgColor),
            ),
          ),
        ],
      ),
    );
  }
}