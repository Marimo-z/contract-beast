import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 底部导航：中间「宠物」略凸起圆形；侧项选中用实色墨绿
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _items = <({IconData icon, String label})>[
    (icon: Icons.home_outlined, label: '首页'),
    (icon: Icons.calendar_month_outlined, label: '日程'),
    (icon: Icons.pets, label: '宠物'),
    (icon: Icons.insights_outlined, label: '统计'),
    (icon: Icons.folder_shared_outlined, label: '我的'),
  ];

  static const double barHeight = 58;
  static const double fabSize = 58;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    // 只占栏身高度；圆钮用 clip none 略向上溢出，避免整条栏被抬高留白
    return SizedBox(
      height: barHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.borderRule)),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: i == 2
                          ? const SizedBox.shrink()
                          : _SideTab(
                              icon: _items[i].icon,
                              label: _items[i].label,
                              selected: selectedIndex == i,
                              onTap: () => onSelect(i),
                            ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            // 略上移：底边距减小，圆钮更大时上凸更明显
            bottom: 10,
            child: _PetsFab(
              selected: selectedIndex == 2,
              onTap: () => onSelect(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideTab extends StatelessWidget {
  const _SideTab({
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
    final colors = context.appColors;
    final color = selected ? colors.accentClass : colors.textMuted;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: color),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetsFab extends StatelessWidget {
  const _PetsFab({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fill = selected ? colors.accentClass : colors.header;
    final ring = selected ? colors.accentClass : colors.borderRule;

    return Material(
      color: Colors.transparent,
      elevation: 0,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: AppBottomNavBar.fabSize,
          height: AppBottomNavBar.fabSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            border: Border.all(color: ring, width: 2),
          ),
          child: Icon(Icons.pets, size: 28, color: colors.textOnHeader),
        ),
      ),
    );
  }
}
