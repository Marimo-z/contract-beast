import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/event_icons/event_icon_catalog.dart';
import 'event_type_icon.dart';

/// 事件类型图标选择网格（固定高度内滚动浏览全部）
class EventIconPicker extends StatelessWidget {
  const EventIconPicker({
    super.key,
    required this.selectedId,
    required this.onChanged,
    this.visibleRows = EventIconCatalog.collapsedRows,
  });

  final String selectedId;
  final ValueChanged<String> onChanged;

  /// 可视区域行数（超出部分滚动）
  final int visibleRows;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    const cols = EventIconCatalog.gridColumns;
    const gap = 8.0;
    final icons = EventIconCatalog.icons;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = (constraints.maxWidth - gap * (cols - 1)) / cols;
        final maxHeight = visibleRows * cell + (visibleRows - 1) * gap;

        return SizedBox(
          height: maxHeight,
          child: GridView.builder(
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              childAspectRatio: 1,
            ),
            itemCount: icons.length,
            itemBuilder: (context, i) {
              final def = icons[i];
              final selected = def.id == selectedId;
              return InkWell(
                onTap: () => onChanged(def.id),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: selected
                          ? colors.accentClass
                          : colors.borderRule,
                      width: selected ? 1.6 : 1,
                    ),
                    color: selected
                        ? colors.accentClass.withValues(alpha: 0.08)
                        : null,
                  ),
                  child: EventTypeIcon(
                    icon: def.id,
                    size: cell * 0.42,
                    color: selected
                        ? colors.accentClass
                        : colors.textPrimary,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
