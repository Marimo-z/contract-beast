import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class AvatarIconDef {
  const AvatarIconDef({required this.id, required this.label});

  final String id;
  final String label;
}

class AvatarBgDef {
  const AvatarBgDef({
    required this.id,
    required this.label,
    required this.light,
    required this.dark,
    this.inkOnLight,
    this.inkOnDark,
  });

  final String id;
  final String label;
  final Color light;
  final Color dark;
  final Color? inkOnLight;
  final Color? inkOnDark;

  Color background(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  Color ink(Brightness brightness, AppColors colors) {
    if (brightness == Brightness.dark) {
      return inkOnDark ?? colors.textPrimary.withValues(alpha: 0.92);
    }
    return inkOnLight ?? colors.accentClass.withValues(alpha: 0.92);
  }
}

/// 本地 SVG 图标库 + 主题配色（网格 6 列）
abstract final class AvatarCatalog {
  static const defaultBgId = 'parchment';
  static const warningIconId = 'warning';
  static const gridColumns = 6;

  /// 默认折叠展示行数（更多需展开）
  static const collapsedRows = 3;

  static int get collapsedIconCount => collapsedRows * gridColumns;

  /// 36 个 = 6×6；前 18 个为折叠态，语义与 game-icons 对应
  static const icons = <AvatarIconDef>[
    AvatarIconDef(id: 'cat', label: '猫'),
    AvatarIconDef(id: 'dog', label: '狗'),
    AvatarIconDef(id: 'rabbit', label: '兔'),
    AvatarIconDef(id: 'hamster', label: '仓鼠'),
    AvatarIconDef(id: 'guinea_pig', label: '豚鼠'),
    AvatarIconDef(id: 'hedgehog', label: '刺猬'),
    AvatarIconDef(id: 'bird', label: '鸟'),
    AvatarIconDef(id: 'fish', label: '鱼'),
    AvatarIconDef(id: 'turtle', label: '龟'),
    AvatarIconDef(id: 'axolotl', label: '美西螈'),
    AvatarIconDef(id: 'frog', label: '蛙'),
    AvatarIconDef(id: 'snake', label: '蛇'),
    AvatarIconDef(id: 'gecko', label: '守宫'),
    AvatarIconDef(id: 'lizard', label: '蜥蜴'),
    AvatarIconDef(id: 'spider', label: '蜘蛛'),
    AvatarIconDef(id: 'hermit_crab', label: '寄居蟹'),
    AvatarIconDef(id: 'paw', label: '爪印'),
    AvatarIconDef(id: warningIconId, label: '警戒'),
    AvatarIconDef(id: 'fox', label: '狐'),
    AvatarIconDef(id: 'deer', label: '鹿'),
    AvatarIconDef(id: 'duck', label: '鸭'),
    AvatarIconDef(id: 'chicken', label: '鸡'),
    AvatarIconDef(id: 'owl', label: '猫头鹰'),
    AvatarIconDef(id: 'parrot', label: '鹦鹉'),
    AvatarIconDef(id: 'penguin', label: '企鹅'),
    AvatarIconDef(id: 'dolphin', label: '海豚'),
    AvatarIconDef(id: 'octopus', label: '章鱼'),
    AvatarIconDef(id: 'bee', label: '蜂'),
    AvatarIconDef(id: 'butterfly', label: '蝶'),
    AvatarIconDef(id: 'snail', label: '蜗牛'),
    AvatarIconDef(id: 'cow', label: '牛'),
    AvatarIconDef(id: 'horse', label: '马'),
    AvatarIconDef(id: 'goat', label: '羊'),
    AvatarIconDef(id: 'sheep', label: '绵羊'),
    AvatarIconDef(id: 'panda', label: '熊猫'),
    AvatarIconDef(id: 'koala', label: '考拉'),
  ];

  /// 6 个 = 1×6，与图标列宽对齐
  static const backgrounds = <AvatarBgDef>[
    AvatarBgDef(
      id: 'parchment',
      label: '羊皮',
      light: Color(0xFFF3EDE2),
      dark: Color(0xFF2A241E),
    ),
    AvatarBgDef(
      id: 'moss',
      label: '苔绿',
      light: Color(0xFFD5E0D6),
      dark: Color(0xFF1E2A24),
      inkOnLight: Color(0xFF2F5D50),
    ),
    AvatarBgDef(
      id: 'seal',
      label: '封印',
      light: Color(0xFFE8D4CE),
      dark: Color(0xFF2C1C1A),
      inkOnLight: Color(0xFFA33B2B),
    ),
    AvatarBgDef(
      id: 'slate',
      label: '石板',
      light: Color(0xFFD8DCE0),
      dark: Color(0xFF1C2024),
      inkOnLight: Color(0xFF3D4A55),
    ),
    AvatarBgDef(
      id: 'sand',
      label: '沙色',
      light: Color(0xFFE8DFC8),
      dark: Color(0xFF2A2618),
      inkOnLight: Color(0xFF6B5A3A),
    ),
    AvatarBgDef(
      id: 'ink',
      label: '墨底',
      light: Color(0xFF2B2622),
      dark: Color(0xFF0F0D0B),
      inkOnLight: Color(0xFFF3EDE2),
      inkOnDark: Color(0xFFE8E0D4),
    ),
  ];

  /// 旧备份色板仍可解析
  static const _legacyBackgrounds = <AvatarBgDef>[
    AvatarBgDef(
      id: 'olive',
      label: '橄榄',
      light: Color(0xFFD9DCC8),
      dark: Color(0xFF22261C),
      inkOnLight: Color(0xFF4A5530),
    ),
    AvatarBgDef(
      id: 'dusk',
      label: '暮色',
      light: Color(0xFFD9D0DC),
      dark: Color(0xFF221C28),
      inkOnLight: Color(0xFF5A4568),
    ),
    AvatarBgDef(
      id: 'sky',
      label: '灰蓝',
      light: Color(0xFFD2DCE4),
      dark: Color(0xFF1A2228),
      inkOnLight: Color(0xFF3D6F8C),
    ),
  ];

  static final _iconIds = {for (final i in icons) i.id};
  static final _bgById = {
    for (final b in [...backgrounds, ..._legacyBackgrounds]) b.id: b,
  };

  static String assetPath(String iconId) => 'assets/avatar_icons/$iconId.svg';

  static bool hasIcon(String? id) => id != null && _iconIds.contains(id);

  static AvatarBgDef bgOf(String? id) =>
      _bgById[id] ?? _bgById[defaultBgId]!;

  static String? normalizeIconId(String? id) =>
      hasIcon(id) ? id : null;

  static int iconIndex(String? id) {
    if (id == null) return -1;
    return icons.indexWhere((i) => i.id == id);
  }

  static ({String iconId, String bgId}) resolveMark({
    String? petIconId,
    String? petBgId,
    String? speciesIconId,
    String? speciesBgId,
    String? speciesCode,
  }) {
    final icon = normalizeIconId(petIconId) ??
        normalizeIconId(speciesIconId) ??
        (hasIcon(speciesCode) ? speciesCode! : warningIconId);
    final bg = (petBgId != null && _bgById.containsKey(petBgId)
            ? petBgId
            : null) ??
        (speciesBgId != null && _bgById.containsKey(speciesBgId)
            ? speciesBgId
            : null) ??
        defaultBgId;
    return (iconId: icon, bgId: bg);
  }
}
