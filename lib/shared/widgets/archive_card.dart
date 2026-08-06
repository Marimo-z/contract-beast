import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import 'object_class_stamp.dart';
import 'pet_avatar.dart';

class ArchiveCardFact {
  const ArchiveCardFact({required this.label, required this.value});

  final String label;
  final String value;
}

class ArchiveCard extends StatelessWidget {
  const ArchiveCard({
    super.key,
    required this.code,
    required this.name,
    required this.speciesLabel,
    this.statusLabel = '存活',
    this.statusTone = StampTone.safe,
    this.breed,
    this.genderCode,
    this.ageLabel,
    this.avatarPath,
    this.facts = const [],
    this.summaryLines = const [],
    this.onTap,
    this.width,
    this.height,
  });

  /// 首页横滑卡片统一高度
  static const double homeHeight = 120;

  final String code;
  final String name;
  final String speciesLabel;
  final String statusLabel;
  final StampTone statusTone;
  final String? breed;
  /// `male` / `female` / `unknown` / null
  final String? genderCode;
  /// 年龄行文案；固定占位，缺省显示「未登记」
  final String? ageLabel;
  final String? avatarPath;
  final List<ArchiveCardFact> facts;
  final List<String> summaryLines;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final breedText = breed?.trim();
    final speciesBreed = [
      if (speciesLabel.trim().isNotEmpty) speciesLabel.trim(),
      if (breedText != null && breedText.isNotEmpty) breedText,
    ].join(' · ');
    final ageText = (ageLabel != null && ageLabel!.trim().isNotEmpty)
        ? ageLabel!.trim()
        : '未登记';

    // 列表页仍可用 facts/summary；首页用固定四行结构
    final useFixedBody = height != null;
    final avatarSize = useFixedBody ? 72.0 : 64.0;

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(width: 3, color: colors.accentClass),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
          child: Align(
            alignment: Alignment.topCenter,
            child: PetAvatar(path: avatarPath, size: avatarSize),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: useFixedBody
                ? _FixedHomeBody(
                    code: code,
                    name: name,
                    statusLabel: statusLabel,
                    statusTone: statusTone,
                    genderCode: genderCode,
                    speciesBreed: speciesBreed,
                    ageText: ageText,
                  )
                : _FlexibleBody(
                    code: code,
                    name: name,
                    statusLabel: statusLabel,
                    statusTone: statusTone,
                    genderCode: genderCode,
                    speciesBreed: speciesBreed,
                    ageText: ageLabel,
                    facts: facts,
                    summaryLines: summaryLines,
                  ),
          ),
        ),
      ],
    );

    final card = Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: colors.borderRule),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        // 列表场景高度无界，需 IntrinsicHeight 才能 stretch 左侧色条
        child: height != null ? body : IntrinsicHeight(child: body),
      ),
    );

    if (width == null && height == null) return card;
    return SizedBox(width: width, height: height, child: card);
  }
}

class _FixedHomeBody extends StatelessWidget {
  const _FixedHomeBody({
    required this.code,
    required this.name,
    required this.statusLabel,
    required this.statusTone,
    required this.genderCode,
    required this.speciesBreed,
    required this.ageText,
  });

  final String code;
  final String name;
  final String statusLabel;
  final StampTone statusTone;
  final String? genderCode;
  final String speciesBreed;
  final String ageText;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                code,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.ibmPlexMono(
                  color: colors.textMuted,
                  fontSize: 10,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ObjectClassStamp(label: statusLabel, tone: statusTone),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.libreBaskerville(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _GenderMark(genderCode: genderCode),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          speciesBreed.isEmpty ? '未分类' : speciesBreed,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: colors.textMuted,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Divider(height: 1, thickness: 1, color: colors.borderRule),
        const SizedBox(height: 5),
        Row(
          children: [
            Text(
              '年龄  ',
              style: TextStyle(fontSize: 11, color: colors.textMuted),
            ),
            Expanded(
              child: Text(
                ageText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textPrimary,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FlexibleBody extends StatelessWidget {
  const _FlexibleBody({
    required this.code,
    required this.name,
    required this.statusLabel,
    required this.statusTone,
    required this.genderCode,
    required this.speciesBreed,
    required this.ageText,
    required this.facts,
    required this.summaryLines,
  });

  final String code;
  final String name;
  final String statusLabel;
  final StampTone statusTone;
  final String? genderCode;
  final String speciesBreed;
  final String? ageText;
  final List<ArchiveCardFact> facts;
  final List<String> summaryLines;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final factRows = [
      if (ageText != null && ageText!.trim().isNotEmpty)
        ArchiveCardFact(label: '年龄', value: ageText!.trim()),
      ...facts.take(2),
    ];
    final extras = summaryLines.take(1).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                code,
                style: GoogleFonts.ibmPlexMono(
                  color: colors.textMuted,
                  fontSize: 10,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ObjectClassStamp(label: statusLabel, tone: statusTone),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.libreBaskerville(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _GenderMark(genderCode: genderCode),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          speciesBreed.isEmpty ? '未分类' : speciesBreed,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: colors.textMuted,
            height: 1.25,
          ),
        ),
        if (factRows.isNotEmpty || extras.isNotEmpty) ...[
          const SizedBox(height: 6),
          Divider(height: 1, color: colors.borderRule),
          const SizedBox(height: 6),
          for (final fact in factRows)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  Text(
                    '${fact.label}  ',
                    style: TextStyle(fontSize: 11, color: colors.textMuted),
                  ),
                  Expanded(
                    child: Text(
                      fact.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          for (final line in extras)
            Text(
              line,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: colors.textMuted),
            ),
        ],
      ],
    );
  }
}

class _GenderMark extends StatelessWidget {
  const _GenderMark({required this.genderCode});

  final String? genderCode;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final code = genderCode ?? 'unknown';
    final (IconData icon, Color color) = switch (code) {
      'male' => (Icons.male, const Color(0xFF3D6F8C)),
      'female' => (Icons.female, colors.accentSeal),
      _ => (Icons.question_mark, colors.textMuted),
    };

    return Icon(icon, size: 18, color: color);
  }
}
