/// 自定义 / 系统事件类型本地 SVG 图标库（Lucide 线框，见 assets/event_icons/）
class EventIconDef {
  const EventIconDef({required this.id, required this.label});

  final String id;
  final String label;
}

abstract final class EventIconCatalog {
  static const defaultIconId = 'clipboard_pen';
  static const gridColumns = 6;
  static const collapsedRows = 3;

  static int get collapsedIconCount => collapsedRows * gridColumns;

  static const _dir = 'assets/event_icons';

  /// 36 枚 = 6×6 满格；前 18 枚为折叠默认可见
  static const icons = <EventIconDef>[
    EventIconDef(id: 'spray_can', label: '消毒喷雾'),
    EventIconDef(id: 'brush_cleaning', label: '清扫'),
    EventIconDef(id: 'shower_head', label: '淋浴'),
    EventIconDef(id: 'bath', label: '泡澡'),
    EventIconDef(id: 'bubbles', label: '泡沫'),
    EventIconDef(id: 'sparkles', label: '焕新'),
    EventIconDef(id: 'droplet', label: '水滴'),
    EventIconDef(id: 'droplets', label: '水珠'),
    EventIconDef(id: 'brush', label: '梳刷'),
    EventIconDef(id: 'scissors', label: '剪刀'),
    EventIconDef(id: 'footprints', label: '足迹'),
    EventIconDef(id: 'sun', label: '日照'),
    EventIconDef(id: 'refresh_cw', label: '循环'),
    EventIconDef(id: 'home', label: '居所'),
    EventIconDef(id: 'pill', label: '药片'),
    EventIconDef(id: 'syringe', label: '针剂'),
    EventIconDef(id: 'stethoscope', label: '听诊'),
    EventIconDef(id: 'utensils', label: '餐具'),
    EventIconDef(id: 'weight', label: '体重'),
    EventIconDef(id: 'leaf', label: '叶片'),
    EventIconDef(id: 'flower_2', label: '花朵'),
    EventIconDef(id: 'eye', label: '观察'),
    EventIconDef(id: 'heart', label: '爱心'),
    EventIconDef(id: 'layers', label: '垫层'),
    EventIconDef(id: 'thermometer', label: '温度'),
    EventIconDef(id: 'clipboard_pen', label: '记录'),
    EventIconDef(id: 'paw_print', label: '爪印'),
    EventIconDef(id: 'bone', label: '骨头'),
    EventIconDef(id: 'fish', label: '鱼'),
    EventIconDef(id: 'shield', label: '防护'),
    EventIconDef(id: 'wind', label: '通风'),
    EventIconDef(id: 'bug', label: '虫'),
    EventIconDef(id: 'egg', label: '卵'),
    EventIconDef(id: 'flame', label: '加热'),
    EventIconDef(id: 'sticky_note', label: '便签'),
    EventIconDef(id: 'feather', label: '羽毛'),
  ];

  static final _ids = {for (final i in icons) i.id};

  /// 历史 Material 图标名 → 本地 SVG id
  static const legacyMaterialMap = <String, String>{
    'restaurant': 'utensils',
    'monitor_weight': 'weight',
    'spa': 'flower_2',
    'medical_services': 'syringe',
    'visibility': 'eye',
    'more_horiz': 'sticky_note',
    'autorenew': 'refresh_cw',
    'directions_walk': 'footprints',
    'wb_sunny': 'sun',
    'favorite': 'heart',
    'cleaning_services': 'brush_cleaning',
    'content_cut': 'scissors',
    'water_drop': 'droplet',
    'home': 'home',
    'edit_note': 'clipboard_pen',
  };

  /// 按事件类型 code 的精确覆盖（消毒不再与清扫共用拖把图标）
  static const codeOverrides = <String, String>{
    'snake_sanitize': 'spray_can',
    'gecko_sanitize': 'spray_can',
    'turtle_sanitize': 'spray_can',
    'lizard_sanitize': 'spray_can',
    'snake_bedding': 'layers',
    'gecko_bedding': 'layers',
    'turtle_bedding': 'layers',
    'lizard_bedding': 'layers',
    'hamster_bedding': 'layers',
    'rabbit_bedding': 'layers',
    'guinea_pig_bedding': 'layers',
    'hedgehog_bedding': 'layers',
    'spider_bedding': 'layers',
    'dog_bath': 'shower_head',
    'hedgehog_bath': 'bubbles',
    'bird_cage': 'brush_cleaning',
    'cat_groom': 'brush',
    'rabbit_groom': 'brush',
    'bird_molt': 'feather',
    'cat_deworm': 'bug',
    'dog_deworm': 'bug',
    'cat_nail': 'scissors',
    'hamster_nail': 'scissors',
    'guinea_pig_nail': 'scissors',
    'dog_walk': 'footprints',
    'turtle_bask': 'sun',
    'snake_shed': 'refresh_cw',
    'gecko_shed': 'refresh_cw',
    'lizard_shed': 'refresh_cw',
    'spider_shed': 'refresh_cw',
    'fish_water': 'droplet',
    'axolotl_water': 'droplet',
    'frog_water': 'droplet',
    'hermit_crab_shell': 'home',
    'hermit_crab_water': 'droplet',
  };

  static String assetPath(String iconId) => '$_dir/$iconId.svg';

  static bool hasIcon(String? id) => id != null && _ids.contains(id);

  static String? normalizeIconId(String? id) {
    if (id == null || id.isEmpty) return null;
    if (hasIcon(id)) return id;
    final mapped = legacyMaterialMap[id];
    if (mapped != null && hasIcon(mapped)) return mapped;
    return null;
  }

  /// 解析展示 / 入库用的最终图标 id
  static String resolve({String? icon, String? code}) {
    if (hasIcon(icon)) return icon!;
    if (code != null) {
      final byCode = codeOverrides[code];
      if (byCode != null && hasIcon(byCode)) return byCode;
    }
    return normalizeIconId(icon) ?? defaultIconId;
  }

  static int iconIndex(String? id) {
    final n = normalizeIconId(id) ?? id;
    if (n == null) return -1;
    return icons.indexWhere((i) => i.id == n);
  }
}
