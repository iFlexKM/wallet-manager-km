import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../settings/screens/more_tab_screen.dart';
import '../stats/screens/stats_tab_screen.dart';
import '../transactions/models/transaction_model.dart';
import '../transactions/screens/activity_screen.dart';
import '../transactions/screens/dashboard_screen.dart';
import '../transactions/screens/transaction_form_modal.dart';
import '../updater/services/github_update_service.dart';
import '../updater/widgets/force_update_dialog.dart';

class MainBottomNavScaffold extends ConsumerStatefulWidget {
  const MainBottomNavScaffold({super.key});

  @override
  ConsumerState<MainBottomNavScaffold> createState() =>
      _MainBottomNavScaffoldState();
}

class _MainBottomNavScaffoldState extends ConsumerState<MainBottomNavScaffold> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    setState(() => _currentIndex = index);
  }

  late final List<Widget> _screens = [
    DashboardScreen(
      onOpenActivityTab: () => _selectTab(1),
      onOpenInsightsTab: () => _selectTab(2),
    ),
    const ActivityScreen(),
    const StatsTabScreen(),
    const MoreTabScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkGithubReleaseUpdate();
    });
  }

  Future<void> _checkGithubReleaseUpdate() async {
    try {
      final release = await GithubUpdateService.instance.fetchLatestRelease();
      if (release != null) {
        final needsUpdate =
            await GithubUpdateService.instance.isUpdateAvailable(release);
        if (needsUpdate && release.apkDownloadUrl != null && mounted) {
          ForceUpdateDialog.show(context, release);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.bg,
      extendBody: false,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          HapticFeedback.lightImpact();
          ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
          TransactionFormModal.show(
            context,
            initialType: TransactionType.expense,
          );
        },
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        elevation: 4,
        shape: const CircleBorder(),
        tooltip: 'Add transaction',
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: BottomAppBar(
            color: p.card.withValues(alpha: p.isDark ? 0.88 : 0.92),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            height: 64,
            notchMargin: AppSpacing.sm,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            shape: const CircularNotchedRectangle(),
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.border, width: 1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Icons.home_rounded,
                    outlinedIcon: Icons.home_outlined,
                    label: 'Home',
                    selected: _currentIndex == 0,
                    onTap: () => _selectTab(0),
                  ),
                  _NavItem(
                    icon: Icons.receipt_long_rounded,
                    outlinedIcon: Icons.receipt_long_outlined,
                    label: 'Activity',
                    selected: _currentIndex == 1,
                    onTap: () => _selectTab(1),
                  ),
                  const SizedBox(width: 64), // Clear space for center amber + FAB
                  _NavItem(
                    icon: Icons.pie_chart_rounded,
                    outlinedIcon: Icons.pie_chart_outline_rounded,
                    label: 'Insights',
                    selected: _currentIndex == 2,
                    onTap: () => _selectTab(2),
                  ),
                  _NavItem(
                    icon: Icons.grid_view_rounded,
                    outlinedIcon: Icons.grid_view_outlined,
                    label: 'More',
                    selected: _currentIndex == 3,
                    onTap: () => _selectTab(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData outlinedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.outlinedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.accent : p.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? icon : outlinedIcon,
              size: 22,
              color: color,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(
                color,
                weight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
