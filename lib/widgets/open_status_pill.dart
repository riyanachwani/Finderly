import 'package:finderly/models/place.dart';
import 'package:finderly/theme/app_colors.dart';
import 'package:finderly/widgets/brand.dart';
import 'package:flutter/material.dart';

/// "Open · till 11 PM" in green or "Closed · opens 8 AM" in red, or nothing
/// when a place's hours aren't known.
class OpenStatusPill extends StatelessWidget {
  const OpenStatusPill({super.key, required this.place, this.onDark = false, this.now});

  final Place place;

  /// Brighter colours for use on a coloured card.
  final bool onDark;

  /// The time to check against; now when not given.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final status = place.openStatus(now);
    if (status == null) return const SizedBox.shrink();
    final color = status.isOpen ? AppColors.success : AppColors.danger;
    return InfoPill(
      label: status.label,
      icon: Icons.circle,
      color: onDark ? Colors.white : color,
      background: onDark
          ? Colors.white.withValues(alpha: 0.2)
          : color.withValues(alpha: 0.12),
    );
  }
}
