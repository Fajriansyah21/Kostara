import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'kostara_bento_card.dart';

class MetricSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final Color? color;
  final BentoTone tone;
  final VoidCallback? onTap;
  final bool showArrow;
  final String? badgeText;

  const MetricSummaryCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color,
    this.tone = BentoTone.light,
    this.onTap,
    this.showArrow = false,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = tone == BentoTone.deep;
    final accent =
        color ?? (isDark ? KostaraColors.warmIvory : KostaraColors.deepOcean);
    final iconBg = isDark
        ? KostaraColors.warmIvory.withValues(alpha: 0.16)
        : accent.withValues(alpha: 0.12);

    return BentoCard(
      tone: tone,
      onTap: onTap,
      padding: const EdgeInsets.all(KostaraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(KostaraRadius.sm + 4),
                  ),
                  child: Icon(icon, color: accent, size: 18),
                )
              else if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? KostaraColors.warmIvory.withValues(alpha: 0.16)
                        : KostaraColors.surfaceCard.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(KostaraRadius.full),
                  ),
                  child: Text(
                    badgeText!,
                    style: KostaraTextStyles.mono(
                      fontSize: 10,
                      color: tone.primaryTextColor,
                    ),
                  ),
                ),
              const Spacer(),
              if (showArrow)
                KostaraArrowCircle(
                  size: 28,
                  backgroundColor: isDark
                      ? KostaraColors.warmIvory
                      : KostaraColors.surfaceMuted.withValues(alpha: 0.6),
                  iconColor: KostaraColors.deepOcean,
                ),
            ],
          ),
          const SizedBox(height: KostaraSpacing.md),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: tone.primaryTextColor,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: tone.secondaryTextColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
