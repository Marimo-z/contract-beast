import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/avatar/avatar_style.dart';
import '../../core/dicts/app_dicts.dart';
import 'object_class_stamp.dart';
import 'personality_icon.dart';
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
    this.personalityCode,
    this.affinity = 0,
    this.showAffinity = true,
    this.ageLabel,
    this.avatar = const AvatarStyle(),
    this.facts = const [],
    this.summaryLines = const [],
    this.onTap,
    this.width,
    this.height,
  });

  /// 首页横滑：外高 = 内边距 + 正方形头像边长
  static const double homePad = 8;
  static const double homeAvatar = 76;
  static const double homeHeight = homePad * 2 + homeAvatar;

  /// 宠物列表：上半区正方形头像边长（与右侧三行文案同高）
  static const double listAvatar = 52;

  final String code;
  final String name;
  final String speciesLabel;
  final String statusLabel;
  final StampTone statusTone;
  final String? breed;
  /// `male` / `female` / `unknown` / null
  final String? genderCode;
  final String? personalityCode;
  final int affinity;
  final bool showAffinity;
  /// 年龄行文案；首页缺省显示「未登记」，列表卡在有值时展示
  final String? ageLabel;
  final AvatarStyle avatar;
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
    final homeAgeText = (ageLabel != null && ageLabel!.trim().isNotEmpty)
        ? ageLabel!.trim()
        : '未登记';

    final Widget content = height != null
        ? _HomeCardBody(
            code: code,
            name: name,
            genderCode: genderCode,
            personalityCode: personalityCode,
            speciesBreed: speciesBreed,
            affinity: affinity,
            showAffinity: showAffinity,
            ageText: homeAgeText,
            avatar: avatar,
          )
        : _ListCardBody(
            code: code,
            name: name,
            genderCode: genderCode,
            personalityCode: personalityCode,
            speciesBreed: speciesBreed,
            affinity: affinity,
            showAffinity: showAffinity,
            ageText: ageLabel,
            avatar: avatar,
            statusLabel: statusLabel,
            statusTone: statusTone,
            facts: facts,
            summaryLines: summaryLines,
          );

    final stripeRow = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(width: 3, color: colors.accentClass),
        Expanded(child: content),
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
        child: height != null ? stripeRow : IntrinsicHeight(child: stripeRow),
      ),
    );

    if (width == null && height == null) return card;
    return SizedBox(width: width, height: height, child: card);
  }
}

class _HomeCardBody extends StatelessWidget {
  const _HomeCardBody({
    required this.code,
    required this.name,
    required this.genderCode,
    required this.personalityCode,
    required this.speciesBreed,
    required this.affinity,
    required this.showAffinity,
    required this.ageText,
    required this.avatar,
  });

  final String code;
  final String name;
  final String? genderCode;
  final String? personalityCode;
  final String speciesBreed;
  final int affinity;
  final bool showAffinity;
  final String ageText;
  final AvatarStyle avatar;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.all(ArchiveCard.homePad),
      child: Row(
        children: [
          PetAvatar(
            style: avatar,
            size: ArchiveCard.homeAvatar,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: ArchiveCard.homeAvatar,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PetInfoColumn(
                    code: code,
                    name: name,
                    genderCode: genderCode,
                    personalityCode: personalityCode,
                    speciesBreed: speciesBreed,
                    affinity: affinity,
                    showAffinity: showAffinity,
                    dense: true,
                    compact: true,
                  ),
                  const Spacer(),
                  Divider(height: 1, thickness: 1, color: colors.borderRule),
                  const SizedBox(height: 4),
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListCardBody extends StatelessWidget {
  const _ListCardBody({
    required this.code,
    required this.name,
    required this.genderCode,
    required this.personalityCode,
    required this.speciesBreed,
    required this.affinity,
    required this.showAffinity,
    required this.ageText,
    required this.avatar,
    required this.statusLabel,
    required this.statusTone,
    required this.facts,
    required this.summaryLines,
  });

  final String code;
  final String name;
  final String? genderCode;
  final String? personalityCode;
  final String speciesBreed;
  final int affinity;
  final bool showAffinity;
  final String? ageText;
  final AvatarStyle avatar;
  final String statusLabel;
  final StampTone statusTone;
  final List<ArchiveCardFact> facts;
  final List<String> summaryLines;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final metaRows = [
      if (ageText != null && ageText!.trim().isNotEmpty)
        ArchiveCardFact(label: '年龄', value: ageText!.trim()),
      ...facts.take(2),
    ];
    final extras = summaryLines.take(1).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PetAvatar(
                style: avatar,
                size: ArchiveCard.listAvatar,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: ArchiveCard.listAvatar,
                  child: _PetInfoColumn(
                    code: code,
                    name: name,
                    genderCode: genderCode,
                    personalityCode: personalityCode,
                    speciesBreed: speciesBreed,
                    affinity: affinity,
                    showAffinity: showAffinity,
                    dense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(height: 1, thickness: 1, color: colors.borderRule),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final fact in metaRows)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Row(
                          children: [
                            Text(
                              '${fact.label}  ',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.textMuted,
                              ),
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
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ObjectClassStamp(label: statusLabel, tone: statusTone),
            ],
          ),
        ],
      ),
    );
  }
}

/// 三行：文字靠左，图标靠右
/// 1 编号 + 爱心 · 2 姓名 + 性格 · 3 物种 + 性别
/// [compact] 首页：紧凑排列，下方留给分割线与年龄
class _PetInfoColumn extends StatelessWidget {
  const _PetInfoColumn({
    required this.code,
    required this.name,
    required this.genderCode,
    required this.personalityCode,
    required this.speciesBreed,
    required this.affinity,
    required this.showAffinity,
    required this.dense,
    this.compact = false,
  });

  final String code;
  final String name;
  final String? genderCode;
  final String? personalityCode;
  final String speciesBreed;
  final int affinity;
  final bool showAffinity;
  final bool dense;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasPersonality =
        PersonalityDict.assetOf(personalityCode) != null;

    final rows = <Widget>[
      Row(
        children: [
          Expanded(
            child: Text(
              code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: GoogleFonts.ibmPlexMono(
                color: colors.textMuted,
                fontSize: dense ? 10 : 11,
                letterSpacing: 0.8,
                height: compact ? 1.2 : 1.1,
              ),
            ),
          ),
          if (showAffinity) ...[
            const SizedBox(width: 6),
            AffinityHearts(affinity: affinity, size: dense ? 11 : 13),
          ],
        ],
      ),
      Row(
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: GoogleFonts.libreBaskerville(
                fontSize: dense ? 14 : 15,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
                height: compact ? 1.15 : 1.1,
              ),
            ),
          ),
          if (hasPersonality && personalityCode != null) ...[
            const SizedBox(width: 4),
            PersonalityIcon(
              code: personalityCode!,
              size: dense ? 14 : 16,
              color: colors.accentClass,
            ),
          ],
        ],
      ),
      Row(
        children: [
          Expanded(
            child: Text(
              speciesBreed.isEmpty ? '未分类' : speciesBreed,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: dense ? 11 : 12,
                color: colors.textMuted,
                height: compact ? 1.2 : 1.1,
              ),
            ),
          ),
          const SizedBox(width: 4),
          _GenderMark(genderCode: genderCode, size: dense ? 15 : 17),
        ],
      ),
    ];

    if (compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rows[0],
          const SizedBox(height: 2),
          rows[1],
          const SizedBox(height: 2),
          rows[2],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: rows,
    );
  }
}

/// 5 颗爱心：按 affinity/100 点亮（整 / 半 / 空）
class AffinityHearts extends StatelessWidget {
  const AffinityHearts({
    super.key,
    required this.affinity,
    this.size = 12,
  });

  final int affinity;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final filled = (affinity.clamp(0, 100) / 20).clamp(0.0, 5.0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 1),
            child: Icon(
              filled >= i + 1
                  ? Icons.favorite
                  : filled >= i + 0.5
                      ? Icons.favorite
                      : Icons.favorite_border,
              size: size,
              color: filled >= i + 1
                  ? colors.accentSeal
                  : filled >= i + 0.5
                      ? colors.accentSeal.withValues(alpha: 0.45)
                      : colors.textMuted.withValues(alpha: 0.55),
            ),
          ),
      ],
    );
  }
}

class _GenderMark extends StatelessWidget {
  const _GenderMark({required this.genderCode, this.size = 18});

  final String? genderCode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final code = genderCode ?? 'unknown';
    final (IconData icon, Color color) = switch (code) {
      'male' => (Icons.male, const Color(0xFF3D6F8C)),
      'female' => (Icons.female, colors.accentSeal),
      _ => (Icons.question_mark, colors.textMuted),
    };

    return Icon(icon, size: size, color: color);
  }
}
