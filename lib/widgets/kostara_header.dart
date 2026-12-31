import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Latar belakang Warm Ivory dengan aksen gradasi pastel halus di area header.
class KostaraHeaderBackdrop extends StatelessWidget {
  final Widget child;
  final double washHeight;

  const KostaraHeaderBackdrop({
    super.key,
    required this.child,
    this.washHeight = 280,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -60,
          left: -70,
          width: 240,
          height: washHeight,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    KostaraColors.dustyBlue.withValues(alpha: 0.22),
                    KostaraColors.warmIvory.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: -40,
          right: -60,
          width: 230,
          height: washHeight,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    KostaraColors.sandyBeige.withValues(alpha: 0.34),
                    KostaraColors.warmIvory.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Judul besar two-tone khas Kostara (Deep Ocean + Dusty Blue).
class KostaraTwoToneTitle extends StatelessWidget {
  final String firstText;
  final String secondText;
  final String? eyebrow;
  final double fontSize;
  final bool stackLines;
  final TextAlign textAlign;

  const KostaraTwoToneTitle({
    super.key,
    required this.firstText,
    required this.secondText,
    this.eyebrow,
    this.fontSize = 32,
    this.stackLines = false,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.displaySmall?.copyWith(
      fontSize: fontSize,
      height: 1.08,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
    );

    final align = textAlign == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;

    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: KostaraColors.deepOcean,
              borderRadius: BorderRadius.circular(KostaraRadius.full),
            ),
            child: Text(
              eyebrow!.toUpperCase(),
              style: KostaraTextStyles.mono(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: KostaraColors.warmIvory,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: KostaraSpacing.sm),
        ],
        Text.rich(
          TextSpan(
            style: baseStyle,
            children: [
              TextSpan(
                text: stackLines ? '$firstText\n' : '$firstText ',
                style: const TextStyle(color: KostaraColors.deepOcean),
              ),
              TextSpan(
                text: secondText,
                style: const TextStyle(color: KostaraColors.dustyBlue),
              ),
            ],
          ),
          textAlign: textAlign,
        ),
      ],
    );
  }
}

/// Tombol ikon lingkaran (Back / Refresh / Logout / WA quick action).
class KostaraCircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? backgroundColor;
  final Color? iconColor;
  final Color? borderColor;
  final double size;

  const KostaraCircleIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.backgroundColor,
    this.iconColor,
    this.borderColor,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: backgroundColor ?? KostaraColors.surfaceCard,
      shape: CircleBorder(
        side: BorderSide(
          color: borderColor ?? KostaraColors.softTaupe.withValues(alpha: 0.65),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: 20,
            color: iconColor ?? KostaraColors.deepOcean,
          ),
        ),
      ),
    );

    if (tooltip == null) {
      return button;
    }
    return Tooltip(message: tooltip!, child: button);
  }
}
