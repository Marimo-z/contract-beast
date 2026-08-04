import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import 'object_class_stamp.dart';

class ArchiveCard extends StatelessWidget {
  const ArchiveCard({
    super.key,
    required this.code,
    required this.name,
    required this.speciesLabel,
    this.statusLabel = '在养',
    this.summaryLines = const [],
    this.onTap,
    this.width,
  });

  final String code;
  final String name;
  final String speciesLabel;
  final String statusLabel;
  final List<String> summaryLines;
  final VoidCallback? onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SizedBox(
      width: width,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: colors.borderRule),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      code,
                      style: GoogleFonts.ibmPlexMono(
                        color: colors.textMuted,
                        fontSize: 11,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const Spacer(),
                    ObjectClassStamp(label: statusLabel),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.libreBaskerville(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Object Class · $speciesLabel',
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 11,
                    color: colors.accentClass,
                  ),
                ),
                if (summaryLines.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Divider(height: 1, color: colors.borderRule),
                  const SizedBox(height: 8),
                  ...summaryLines.take(3).map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
