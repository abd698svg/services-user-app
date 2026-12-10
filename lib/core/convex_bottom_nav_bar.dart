import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Shared floating bottom navigation bar used by Home, My Requests and
/// Profile. The active tab expands into a pill showing its label; the
/// others show only their icon.
///
/// [activeTabIndex]: 0 = Home, 1 = My Requests, 2 = Profile.
class AppConvexNavBar extends StatelessWidget {
  final int activeTabIndex;

  const AppConvexNavBar({super.key, this.activeTabIndex = 0});

  static const double _barHeight = 64;

  void _goTo(BuildContext context, int index, String route) {
    if (activeTabIndex != index) {
      Navigator.pushReplacementNamed(context, route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + bottomInset),
      child: Container(
        height: _barHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: const Border.fromBorderSide(AppBorders.outline),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavTab(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'الرئيسية',
              isActive: activeTabIndex == 0,
              onTap: () {
                if (activeTabIndex != 0) {
                  _goTo(context, 0, '/home');
                } else {
                  // Same reselect behaviour as the original Home bar.
                  Scrollable.ensureVisible(
                    context,
                    alignment: 0,
                    duration: const Duration(milliseconds: 300),
                  );
                }
              },
            ),
            _NavTab(
              icon: Icons.receipt_long_outlined,
              activeIcon: Icons.receipt_long_rounded,
              label: 'طلباتي',
              isActive: activeTabIndex == 1,
              onTap: () => _goTo(context, 1, '/my_requests'),
            ),
            _AddAction(
              onTap: () => Navigator.pushNamed(context, '/new_request'),
            ),
            _NavTab(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'الملف الشخصي',
              isActive: activeTabIndex == 2,
              onTap: () => _goTo(context, 2, '/profile'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tab that grows into a labelled pill when active.
class _NavTab extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  static const _duration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          splashColor: AppColors.primarySoft,
          highlightColor: AppColors.primarySoft.withValues(alpha: 0.5),
          child: AnimatedContainer(
            duration: _duration,
            curve: Curves.easeOutCubic,
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: isActive ? 14 : 12),
            decoration: BoxDecoration(
              color: isActive ? AppColors.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  size: 24,
                  color: isActive ? AppColors.ink : AppColors.taupe,
                ),
                AnimatedSize(
                  duration: _duration,
                  curve: Curves.easeOutCubic,
                  child: isActive
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: Text(
                            label,
                            maxLines: 1,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular "add request" button inside the bar.
class _AddAction extends StatelessWidget {
  final VoidCallback onTap;

  const _AddAction({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'إضافة طلب',
      excludeSemantics: true,
      child: Tooltip(
        message: 'إضافة طلب',
        child: Material(
          color: AppColors.primary,
          shape: const CircleBorder(side: AppBorders.outline),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: AppColors.primaryDark.withValues(alpha: 0.3),
            child: const SizedBox(
              width: 46,
              height: 46,
              child: Icon(
                Icons.add_rounded,
                size: 28,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
