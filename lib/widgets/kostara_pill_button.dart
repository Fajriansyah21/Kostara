import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'kostara_bento_card.dart';

class KostaraPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool outlined;
  final bool expand;

  const KostaraPillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.outlined = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? KostaraColors.deepOcean : KostaraColors.warmIvory;
    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, size: 18),
              ],
            ],
          );

    final effectiveOnPressed = isLoading ? null : onPressed;
    final button = outlined
        ? OutlinedButton(onPressed: effectiveOnPressed, child: child)
        : FilledButton(onPressed: effectiveOnPressed, child: child);

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class KostaraStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  const KostaraStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  const KostaraStateView.empty({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.icon = Icons.inbox_outlined,
  }) : isError = false;

  const KostaraStateView.error({
    super.key,
    required this.message,
    this.title = 'Gagal memuat data',
    this.actionLabel = 'Coba Lagi',
    this.onAction,
    this.icon = Icons.cloud_off_rounded,
  }) : isError = true;

  @override
  Widget build(BuildContext context) {
    final accent = isError ? KostaraColors.error : KostaraColors.dustyBlue;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KostaraSpacing.xl),
        child: BentoCard(
          tone: BentoTone.light,
          padding: const EdgeInsets.all(KostaraSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: accent),
              ),
              const SizedBox(height: KostaraSpacing.lg),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (message != null && message!.trim().isNotEmpty) ...[
                const SizedBox(height: KostaraSpacing.xs),
                Text(
                  message!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: KostaraColors.onSurfaceMuted),
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: KostaraSpacing.lg),
                KostaraPillButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  icon: isError ? Icons.refresh_rounded : null,
                  expand: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
