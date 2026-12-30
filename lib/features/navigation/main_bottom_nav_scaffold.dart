import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/neo_widgets.dart';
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
    final ink = NeoColors.inkFor(context);

    return Scaffold(
      backgroundColor: p.bg,
      extendBody: false,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: ink, width: 2)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: NeoButton(
                    onPressed: () {
                      TransactionFormModal.show(
                        context,
                        initialType: TransactionType.expense,
                      );
                    },
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 18, color: p.onAccent),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'ADD',
                          style: AppTypography.caption(
                            p.onAccent,
                            weight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
    final color = selected ? p.textPrimary : p.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 2,
              ),
              decoration: selected
                  ? BoxDecoration(
                      color: NeoColors.cardFor(
                        context,
                        NeoColors.mustard,
                        NeoColors.darkMustard,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: NeoColors.inkFor(context),
                        width: 1.5,
                      ),
                    )
                  : null,
              child: Icon(
                selected ? icon : outlinedIcon,
                size: 20,
                color: selected ? Colors.black : color,
              ),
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
