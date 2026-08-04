import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import 'object_class_stamp.dart';

class TimelineEntry extends StatelessWidget {
  const TimelineEntry({
    super.key,
    required this.petName,
    required this.eventLabel,
    required this.occurredAt,
    required this.summary,
    this.notePreview,
    this.onTap,
  });

  final String petName;
  final String eventLabel;
  final DateTime occurredAt;
  final String summary;
  final String? notePreview;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final timeText = DateFormat('MM-dd HH:mm').format(occurredAt);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: colors.borderRule),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ObjectClassStamp(label: eventLabel, tone: StampTone.seal),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      petName,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    timeText,
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 11,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(summary, style: TextStyle(color: colors.textPrimary)),
              if (notePreview != null && notePreview!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  notePreview!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: colors.textMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
