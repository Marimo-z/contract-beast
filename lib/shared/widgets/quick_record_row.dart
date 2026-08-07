import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../data/db/app_database.dart';
import 'event_type_icon.dart';

class QuickRecordRow extends StatelessWidget {
  const QuickRecordRow({
    super.key,
    required this.types,
    required this.onRecord,
  });

  final List<EventType> types;
  final void Function(String eventTypeCode) onRecord;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (types.isEmpty) {
      return Text('暂无可用事件类型', style: TextStyle(color: colors.textMuted));
    }

    final rows = <List<EventType>>[];
    for (var i = 0; i < types.length; i += 3) {
      rows.add(types.sublist(i, i + 3 > types.length ? types.length : i + 3));
    }

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) const SizedBox(width: 8),
                Expanded(
                  child: c < rows[r].length
                      ? _QuickButton(
                          type: rows[r][c],
                          onTap: () => onRecord(rows[r][c].code),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({required this.type, required this.onTap});

  final EventType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        side: BorderSide(color: colors.borderRule),
      ),
      child: Column(
        children: [
          EventTypeIcon(
            icon: type.icon,
            code: type.code,
            color: colors.accentClass,
            size: 20,
          ),
          const SizedBox(height: 4),
          Text(
            type.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.ibmPlexMono(
              fontSize: 12,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
