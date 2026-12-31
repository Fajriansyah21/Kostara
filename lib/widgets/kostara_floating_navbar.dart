import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class KostaraNavItemData {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;

  const KostaraNavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });
}

// Komponen navbar melayang bergaya Editorial Bento untuk navigasi utama
class KostaraFloatingNavbar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int penghuniBadge;
  final int lainnyaBadge;

  // Daftar tab kustom opsional (misalnya 4 tab untuk shell penyewa)
  final List<KostaraNavItemData>? items;

  const KostaraFloatingNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.penghuniBadge = 0,
    this.lainnyaBadge = 0,
    this.items,
  });

  @override
  Widget build(BuildContext context) {
    // Menggunakan tab kustom bila tersedia, atau 5 tab default milik admin
    final navItems =
        items ??
        <KostaraNavItemData>[
          const KostaraNavItemData(
            label: 'Beranda',
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
          const KostaraNavItemData(
            label: 'Unit',
            icon: Icons.home_work_outlined,
            activeIcon: Icons.home_work_rounded,
          ),
          KostaraNavItemData(
            label: 'Penghuni',
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            badgeCount: penghuniBadge,
          ),
          const KostaraNavItemData(
            label: 'Keuangan',
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
          ),
          KostaraNavItemData(
            label: 'Lainnya',
            icon: Icons.grid_view_outlined,
            activeIcon: Icons.grid_view_rounded,
            badgeCount: lainnyaBadge,
          ),
        ];

    // Pembuatan kontainer navbar bawah berbentuk kapsul
    return Container(
      decoration: BoxDecoration(
        color: KostaraColors.surfaceCard,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        border: Border.all(
          color: KostaraColors.softTaupe.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: KostaraColors.onSurfaceDeep.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: Row(
        children: List.generate(navItems.length, (index) {
          final item = navItems[index];
          final isActive = index == currentIndex;
          return Expanded(
            child: _NavPillTile(
              item: item,
              isActive: isActive,
              onTap: () => onTap(index),
            ),
          );
        }),
      ),
    );
  }
}

class _NavPillTile extends StatelessWidget {
  final KostaraNavItemData item;
  final bool isActive;
  final VoidCallback onTap;

  const _NavPillTile({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = isActive
        ? KostaraColors.warmIvory
        : KostaraColors.onSurfaceMuted;
    final badgeText = item.badgeCount > 99 ? '99+' : '${item.badgeCount}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KostaraRadius.full),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? KostaraColors.deepOcean : Colors.transparent,
            borderRadius: BorderRadius.circular(KostaraRadius.full),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    isActive ? item.activeIcon : item.icon,
                    size: 20,
                    color: fgColor,
                  ),
                  if (item.badgeCount > 0)
                    Positioned(
                      top: -5,
                      right: -10,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: KostaraColors.error,
                          borderRadius: BorderRadius.circular(
                            KostaraRadius.full,
                          ),
                          border: Border.all(
                            color: isActive
                                ? KostaraColors.deepOcean
                                : KostaraColors.surfaceCard,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: KostaraColors.onError,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    color: fgColor,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
