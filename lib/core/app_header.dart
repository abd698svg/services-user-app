import 'package:flutter/material.dart';

import 'app_theme.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> actions;
  final bool showBackButton;
  final VoidCallback? onBack;

  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.actions = const [],
    this.showBackButton = false,
    this.onBack,
  });

  static const double _preferredHeight = 104;

  @override
  Size get preferredSize => const Size.fromHeight(_preferredHeight);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: AppColors.background,
        elevation: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                        style: textTheme.headlineMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.start,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                if (showBackButton || trailing != null || actions.isNotEmpty)
                  const SizedBox(width: 12),
                if (showBackButton)
                  AppHeaderIconButton(
                    icon: Icons.arrow_forward_rounded,
                    tooltip: 'رجوع',
                    onTap: onBack,
                  ),
                if (showBackButton && (trailing != null || actions.isNotEmpty))
                  const SizedBox(width: 8),
                ?trailing,
                if (trailing != null && actions.isNotEmpty)
                  const SizedBox(width: 8),
                if (actions.isNotEmpty)
                  Row(mainAxisSize: MainAxisSize.min, children: actions),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;

  const AppHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(side: AppBorders.outline),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, size: 22, color: AppColors.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class AppHeaderAvatar extends StatelessWidget {
  final String? name;

  const AppHeaderAvatar({super.key, this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name?.trim();

    if (initial == null || initial.isEmpty) {
      return Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.statusInProgress, AppColors.primaryDark],
          ),
        ),
        child: const Icon(
          Icons.assignment_turned_in_rounded,
          size: 22,
          color: AppColors.surface,
        ),
      );
    }

    return CircleAvatar(
      radius: 22,
      backgroundColor: AppColors.primary,
      child: Text(
        initial.substring(0, 1),
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: AppColors.surface, fontWeight: FontWeight.w700),
      ),
    );
  }
}
