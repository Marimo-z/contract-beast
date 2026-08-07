/// 字典项：UI 用 label，存库用 code
class DictItem {
  const DictItem({
    required this.code,
    required this.label,
    this.shortLabel,
    this.emoji,
    this.colorToken,
    this.icon,
    this.sort = 0,
    this.enabled = true,
  });

  final String code;
  final String label;
  final String? shortLabel;
  /// 性格等场景用的表情符号
  final String? emoji;
  final String? colorToken;
  final String? icon;
  final int sort;
  final bool enabled;

  String get display => shortLabel ?? label;
}

DictItem? findDict(List<DictItem> items, String? code) {
  if (code == null) return null;
  for (final item in items) {
    if (item.code == code) return item;
  }
  return null;
}
