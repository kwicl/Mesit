import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/today/quick_entry_sheet.dart';
import 'theme.dart';

const _destinations = [
  (icon: Icons.grid_view_rounded, label: 'Aujourd’hui'),
  (icon: Icons.flag_rounded, label: 'Objectifs'),
  (icon: Icons.fact_check_rounded, label: 'Suivi'),
  (icon: Icons.settings_rounded, label: 'Réglages'),
];

/// Barre du bas sur mobile, barre latérale sur grand écran.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  void _go(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.sidebar;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  _Sidebar(index: shell.currentIndex, onSelect: _go),
                  Expanded(child: shell),
                ],
              )
            : shell,
        bottomNavigationBar: wide
            ? null
            : _BottomBar(index: shell.currentIndex, onSelect: _go),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget item(int i) => Expanded(
      child: _NavItem(
        icon: _destinations[i].icon,
        label: _destinations[i].label,
        selected: i == index,
        onTap: () => onSelect(i),
      ),
    );
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            children: [
              item(0),
              item(1),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: _QuickEntryButton(),
              ),
              item(2),
              item(3),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.green : AppColors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall!
                      .copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickEntryButton extends StatelessWidget {
  const _QuickEntryButton({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Saisie rapide',
    child: Material(
      color: AppColors.green,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showQuickEntrySheet(context),
        child: Container(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.edit_rounded, color: AppColors.onGreen),
              if (label case final label?) ...[
                const SizedBox(width: 10),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge!
                      .copyWith(color: AppColors.onGreen),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      child: SizedBox(
        width: 232,
        child: SafeArea(
          right: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
                  child: Text(
                    'Mesit',
                    style: text.headlineMedium!.copyWith(
                      color: AppColors.green,
                    ),
                  ),
                ),
                for (final (i, destination) in _destinations.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _sidebarItem(text, i, destination),
                  ),
                const Spacer(),
                const _QuickEntryButton(label: 'Saisie rapide'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sidebarItem(
    TextTheme text,
    int i,
    ({IconData icon, String label}) destination,
  ) {
    final color = i == index ? AppColors.green : AppColors.textSecondary;
    return Semantics(
      selected: i == index,
      button: true,
      child: Material(
        color: i == index ? AppColors.greenSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.control),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelect(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(destination.icon, size: 22, color: color),
                const SizedBox(width: 12),
                Text(
                  destination.label,
                  style: text.labelLarge!.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
