import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/dicts/app_dicts.dart';

class QuickRecordRow extends StatelessWidget {
  const QuickRecordRow({super.key, required this.onRecord});

  final void Function(String eventTypeCode) onRecord;

  static const _items = [
    (EventTypeDict.feed, Icons.restaurant_outlined),
    (EventTypeDict.weight, Icons.monitor_weight_outlined),
    (EventTypeDict.observe, Icons.visibility_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        for (final item in _items) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: () => onRecord(item.$1),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: colors.borderRule),
              ),
              child: Column(
                children: [
                  Icon(item.$2, color: colors.accentClass, size: 20),
                  const SizedBox(height: 6),
                  Text(
                    findDict(EventTypeDict.items, item.$1)?.label ?? item.$1,
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 12,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (item != _items.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}
