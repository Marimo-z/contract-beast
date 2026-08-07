import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/changelog/app_changelog.dart';
import '../../shared/widgets/file_header_bar.dart';

class ChangelogPage extends StatelessWidget {
  const ChangelogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      body: Column(
        children: [
          const FileHeaderBar(
            itemCode: 'CHANGELOG',
            title: '更新说明',
            subtitle: '每个版本给你带来的变化',
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              itemCount: AppChangelog.releases.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final note = AppChangelog.releases[index];
                final isLatest = index == 0;
                return Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isLatest
                          ? colors.accentClass.withValues(alpha: 0.55)
                          : colors.borderRule,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'v${note.version}',
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: colors.accentClass,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isLatest)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: colors.accentSeal),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                '最新',
                                style: GoogleFonts.ibmPlexMono(
                                  fontSize: 10,
                                  color: colors.accentSeal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const Spacer(),
                          Text(
                            note.date,
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 11,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        note.title,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final line in note.highlights)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '·  ',
                                style: TextStyle(color: colors.accentClass),
                              ),
                              Expanded(
                                child: Text(
                                  line,
                                  style: TextStyle(
                                    color: colors.textMuted,
                                    height: 1.4,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
