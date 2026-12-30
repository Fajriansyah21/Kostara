import 'package:flutter/material.dart';

import '../core/app_theme.dart';

enum BentoTone { light, deep, dusty, warm, muted }

extension BentoToneStyle on BentoTone {
  Color get backgroundColor => switch (this) {
    BentoTone.light => KostaraColors.surfaceCard,
    BentoTone.deep => KostaraColors.deepOcean,
    BentoTone.dusty => KostaraColors.dustyBlue.withValues(alpha: 0.20),
    BentoTone.warm => KostaraColors.sandyBeige.withValues(alpha: 0.55),
    BentoTone.muted => KostaraColors.surfaceMuted,
  };

  Color get borderColor => switch (this) {
    BentoTone.light => KostaraColors.softTaupe.withValues(alpha: 0.45),
    BentoTone.deep => Colors.transparent,
    BentoTone.dusty => KostaraColors.dustyBlue.withValues(alpha: 0.35),
    BentoTone.warm => KostaraColors.sandyBeige,
    BentoTone.muted => KostaraColors.softTaupe.withValues(alpha: 0.35),
  };

  Color get primaryTextColor => switch (this) {
    BentoTone.deep => KostaraColors.warmIvory,
    _ => KostaraColors.onSurfaceDeep,
  };

  Color get secondaryTextColor => switch (this) {
    BentoTone.deep => KostaraColors.warmIvory.withValues(alpha: 0.78),
    _ => KostaraColors.onSurfaceMuted,
  };
}

class BentoCard extends StatelessWidget {
  final Widget child;
  final BentoTone tone;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool showBorder;

  const BentoCard({
    super.key,
    required this.child,
    this.tone = BentoTone.light,
    this.radius = KostaraRadius.lg,
    this.padding = const EdgeInsets.all(KostaraSpacing.lg),
    this.onTap,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final borderSide = showBorder && tone.borderColor != Colors.transparent
        ? BorderSide(color: tone.borderColor)
        : BorderSide.none;

    final content = Padding(padding: padding, child: child);

    return Material(
      color: tone.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: borderSide,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }
}

class KostaraArrowCircle extends StatelessWidget {
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;

  const KostaraArrowCircle({
    super.key,
    this.backgroundColor,
    this.iconColor,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? KostaraColors.warmIvory,
        shape: BoxShape.circle,
        border: Border.all(
          color: KostaraColors.softTaupe.withValues(alpha: 0.35),
        ),
      ),
      child: Icon(
        Icons.north_east_rounded,
        size: size * 0.52,
        color: iconColor ?? KostaraColors.deepOcean,
      ),
    );
  }
}
