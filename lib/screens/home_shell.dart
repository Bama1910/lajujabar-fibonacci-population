import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/app_controller.dart';
import 'algorithms_page.dart';
import 'data_page.dart';
import 'model_page.dart';

/// Kerangka aplikasi: tiga halaman dalam IndexedStack + navigasi bawah.
///
/// Halaman baru dibangun saat pertama kali dibuka supaya benchmark algoritma
/// tidak berjalan di latar belakang sejak aplikasi diluncurkan.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final Set<int> _visited = <int>{0};

  static const _tabs = <_TabSpec>[
    _TabSpec(
      label: 'Model',
      icon: Icons.query_stats_rounded,
      description: 'Model dan kurva',
    ),
    _TabSpec(
      label: 'Algoritma',
      icon: Icons.account_tree_outlined,
      description: 'Rekursif vs iteratif',
    ),
    _TabSpec(
      label: 'Data',
      icon: Icons.table_chart_outlined,
      description: 'Data dan rumus',
    ),
  ];

  void _select(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            return IndexedStack(
              index: _index,
              children: [
                if (_visited.contains(0))
                  ModelPage(controller: widget.controller)
                else
                  const SizedBox.shrink(),
                if (_visited.contains(1))
                  AlgorithmsPage()
                else
                  const SizedBox.shrink(),
                if (_visited.contains(2))
                  DataPage(controller: widget.controller)
                else
                  const SizedBox.shrink(),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _index,
        tabs: _tabs,
        onSelected: _select,
      ),
    );
  }
}

class _TabSpec {
  const _TabSpec({required this.label, required this.icon, required this.description});

  final String label;
  final IconData icon;
  final String description;
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.currentIndex,
    required this.tabs,
    required this.onSelected,
  });

  final int currentIndex;
  final List<_TabSpec> tabs;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: _NavButton(
                    spec: tabs[i],
                    selected: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  final _TabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.cyan : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: '${spec.label} — ${spec.description}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: selected ? AppColors.cyan.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(spec.icon, size: 21, color: fg),
                  const SizedBox(height: 4),
                  Text(
                    spec.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kFontSans,
                      fontSize: 11.4,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                      height: 1.1,
                      letterSpacing: 0.05,
                    ),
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
