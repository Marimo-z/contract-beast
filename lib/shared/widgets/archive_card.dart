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
    this.speciesCode,
    this.speciesDefaultPath,
    this.iconId,
    this.bgId,
    this.speciesIconId,
    this.speciesBgId,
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
  /// 年龄行文案；固定占位，缺省显示「未登记」
  final String? ageLabel;
  final String? avatarPath;
  final String? speciesCode;
  final String? speciesDefaultPath;
  final String? iconId;
  final String? bgId;
  final String? speciesIconId;
  final String? speciesBgId;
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

    final Widget content = height != null
        ? _HomeCardBody(
            code: code,
            name: name,
            genderCode: genderCode,
            speciesBreed: speciesBreed,
            ageText: ageText,
            avatarPath: avatarPath,
            speciesCode: speciesCode,
            speciesDefaultPath: speciesDefaultPath,
            iconId: iconId,
            bgId: bgId,
            speciesIconId: speciesIconId,
            speciesBgId: speciesBgId,
          )
        : _ListCardBody(
            code: code,
            name: name,
            genderCode: genderCode,
            speciesBreed: speciesBreed,
            ageText: ageLabel,
            avatarPath: avatarPath,
            speciesCode: speciesCode,
            speciesDefaultPath: speciesDefaultPath,
            iconId: iconId,
            bgId: bgId,
            speciesIconId: speciesIconId,
            speciesBgId: speciesBgId,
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
        // 列表在无界高度中 stretch 必须包 IntrinsicHeight，否则卡死闪退
        child: height != null ? stripeRow : IntrinsicHeight(child: stripeRow),
      ),
    );

    if (width == null && height == null) return card;
    return SizedBox(width: width, height: height, child: card);
  }
}

/// 首页：无「存活」章；头像边长 = 右侧文字区高度
class _HomeCardBody extends StatelessWidget {
  const _HomeCardBody({
    required this.code,
    required this.name,
    required this.genderCode,
    required this.speciesBreed,
    required this.ageText,
    required this.avatarPath,
    required this.speciesCode,
    required this.speciesDefaultPath,
    required this.iconId,
    required this.bgId,
    required this.speciesIconId,
    required this.speciesBgId,
  });

  final String code;
  final String name;
  final String? genderCode;
  final String speciesBreed;
  final String ageText;
  final String? avatarPath;
  final String? speciesCode;
  final String? speciesDefaultPath;
  final String? iconId;
  final String? bgId;
  final String? speciesIconId;
  final String? speciesBgId;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.all(ArchiveCard.homePad),
      child: Row(
        children: [
          PetAvatar(
            path: avatarPath,
            speciesCode: speciesCode,
            speciesDefaultPath: speciesDefaultPath,
            iconId: iconId,
            bgId: bgId,
            speciesIconId: speciesIconId,
            speciesBgId: speciesBgId,
            size: ArchiveCard.homeAvatar,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: ArchiveCard.homeAvatar,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.ibmPlexMono(
                      color: colors.textMuted,
                      fontSize: 10,
                      letterSpacing: 0.8,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.libreBaskerville(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _GenderMark(genderCode: genderCode),
                    ],
                  ),
                  const SizedBox(height: 2),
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

/// 宠物页：分割线上头像与文案对齐；线下左年龄/收养，右状态章
class _ListCardBody extends StatelessWidget {
  const _ListCardBody({
    required this.code,
    required this.name,
    required this.genderCode,
    required this.speciesBreed,
    required this.ageText,
    required this.avatarPath,
    required this.speciesCode,
    required this.speciesDefaultPath,
    required this.iconId,
    required this.bgId,
    required this.speciesIconId,
    required this.speciesBgId,
    required this.statusLabel,
    required this.statusTone,
    required this.facts,
    required this.summaryLines,
  });

  final String code;
  final String name;
  final String? genderCode;
  final String speciesBreed;
  final String? ageText;
  final String? avatarPath;
  final String? speciesCode;
  final String? speciesDefaultPath;
  final String? iconId;
  final String? bgId;
  final String? speciesIconId;
  final String? speciesBgId;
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
                path: avatarPath,
                speciesCode: speciesCode,
                speciesDefaultPath: speciesDefaultPath,
                iconId: iconId,
                bgId: bgId,
                speciesIconId: speciesIconId,
                speciesBgId: speciesBgId,
                size: ArchiveCard.listAvatar,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: ArchiveCard.listAvatar,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        code,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.ibmPlexMono(
                          color: colors.textMuted,
                          fontSize: 10,
                          letterSpacing: 0.8,
                          height: 1.2,
                        ),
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
                                height: 1.15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _GenderMark(genderCode: genderCode),
                        ],
                      ),
                      const SizedBox(height: 4),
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
                    ],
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
