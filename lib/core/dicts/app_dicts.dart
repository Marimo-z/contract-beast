export 'dict_item.dart';

import 'dict_item.dart';

/// 系统预置物种种子（不含「其他」；写入 DB 后可在「我的」中增删改）
abstract final class SpeciesDict {
  /// 常用哺乳 → 鸟 → 水生 → 爬行 → 节肢，便于建档挑选
  static const items = <DictItem>[
    DictItem(code: 'cat', label: '猫', sort: 10),
    DictItem(code: 'dog', label: '狗', sort: 20),
    DictItem(code: 'rabbit', label: '兔', sort: 30),
    DictItem(code: 'hamster', label: '仓鼠', sort: 40),
    DictItem(code: 'guinea_pig', label: '豚鼠', sort: 50),
    DictItem(code: 'hedgehog', label: '刺猬', sort: 60),
    DictItem(code: 'bird', label: '鸟', sort: 70),
    DictItem(code: 'fish', label: '鱼', sort: 80),
    DictItem(code: 'turtle', label: '龟', sort: 90),
    DictItem(code: 'axolotl', label: '美西螈', sort: 100),
    DictItem(code: 'frog', label: '蛙', sort: 110),
    DictItem(code: 'snake', label: '蛇', sort: 120),
    DictItem(code: 'gecko', label: '守宫', sort: 130),
    DictItem(code: 'lizard', label: '蜥蜴', sort: 140),
    DictItem(code: 'spider', label: '蜘蛛', sort: 150),
    DictItem(code: 'hermit_crab', label: '寄居蟹', sort: 160),
  ];
}

/// 按物种预置的默认「自定义」事件类型（isSystem=false，绑定 speciesCode）
abstract final class SpeciesEventTypeDict {
  static const items = <SpeciesEventTypeSeed>[
    SpeciesEventTypeSeed(
      code: 'cat_groom',
      name: '梳毛',
      speciesCode: 'cat',
      icon: 'spa',
    ),
    SpeciesEventTypeSeed(
      code: 'cat_deworm',
      name: '驱虫',
      speciesCode: 'cat',
      icon: 'medical_services',
    ),
    SpeciesEventTypeSeed(
      code: 'dog_walk',
      name: '遛狗',
      speciesCode: 'dog',
      icon: 'directions_walk',
    ),
    SpeciesEventTypeSeed(
      code: 'dog_deworm',
      name: '驱虫',
      speciesCode: 'dog',
      icon: 'medical_services',
    ),
    SpeciesEventTypeSeed(
      code: 'snake_shed',
      name: '蜕皮',
      speciesCode: 'snake',
      icon: 'autorenew',
    ),
    SpeciesEventTypeSeed(
      code: 'snake_sanitize',
      name: '消毒',
      speciesCode: 'snake',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'snake_bedding',
      name: '换垫料',
      speciesCode: 'snake',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'gecko_shed',
      name: '蜕皮',
      speciesCode: 'gecko',
      icon: 'autorenew',
    ),
    SpeciesEventTypeSeed(
      code: 'gecko_sanitize',
      name: '消毒',
      speciesCode: 'gecko',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'gecko_bedding',
      name: '换垫料',
      speciesCode: 'gecko',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'bird_molt',
      name: '换羽',
      speciesCode: 'bird',
      icon: 'spa',
    ),
    SpeciesEventTypeSeed(
      code: 'bird_cage',
      name: '清笼',
      speciesCode: 'bird',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'turtle_bask',
      name: '晒背',
      speciesCode: 'turtle',
      icon: 'wb_sunny',
    ),
    SpeciesEventTypeSeed(
      code: 'turtle_sanitize',
      name: '消毒',
      speciesCode: 'turtle',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'turtle_bedding',
      name: '换垫料',
      speciesCode: 'turtle',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'hamster_bedding',
      name: '换垫料',
      speciesCode: 'hamster',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'hamster_nail',
      name: '剪甲',
      speciesCode: 'hamster',
      icon: 'content_cut',
    ),
    SpeciesEventTypeSeed(
      code: 'rabbit_groom',
      name: '梳毛',
      speciesCode: 'rabbit',
      icon: 'spa',
    ),
    SpeciesEventTypeSeed(
      code: 'rabbit_bedding',
      name: '换垫料',
      speciesCode: 'rabbit',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'guinea_pig_nail',
      name: '剪甲',
      speciesCode: 'guinea_pig',
      icon: 'content_cut',
    ),
    SpeciesEventTypeSeed(
      code: 'guinea_pig_bedding',
      name: '换垫料',
      speciesCode: 'guinea_pig',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'hedgehog_bath',
      name: '清洁',
      speciesCode: 'hedgehog',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'hedgehog_bedding',
      name: '换垫料',
      speciesCode: 'hedgehog',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'fish_water',
      name: '换水',
      speciesCode: 'fish',
      icon: 'water_drop',
    ),
    SpeciesEventTypeSeed(
      code: 'axolotl_water',
      name: '换水',
      speciesCode: 'axolotl',
      icon: 'water_drop',
    ),
    SpeciesEventTypeSeed(
      code: 'frog_water',
      name: '换水',
      speciesCode: 'frog',
      icon: 'water_drop',
    ),
    SpeciesEventTypeSeed(
      code: 'lizard_shed',
      name: '蜕皮',
      speciesCode: 'lizard',
      icon: 'autorenew',
    ),
    SpeciesEventTypeSeed(
      code: 'lizard_sanitize',
      name: '消毒',
      speciesCode: 'lizard',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'lizard_bedding',
      name: '换垫料',
      speciesCode: 'lizard',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'spider_shed',
      name: '蜕皮',
      speciesCode: 'spider',
      icon: 'autorenew',
    ),
    SpeciesEventTypeSeed(
      code: 'spider_bedding',
      name: '换垫料',
      speciesCode: 'spider',
      icon: 'cleaning_services',
    ),
    SpeciesEventTypeSeed(
      code: 'hermit_crab_shell',
      name: '换壳',
      speciesCode: 'hermit_crab',
      icon: 'home',
    ),
    SpeciesEventTypeSeed(
      code: 'hermit_crab_water',
      name: '换水',
      speciesCode: 'hermit_crab',
      icon: 'water_drop',
    ),
    SpeciesEventTypeSeed(
      code: 'cat_nail',
      name: '剪甲',
      speciesCode: 'cat',
      icon: 'content_cut',
    ),
    SpeciesEventTypeSeed(
      code: 'dog_bath',
      name: '洗澡',
      speciesCode: 'dog',
      icon: 'cleaning_services',
    ),
  ];
}

class SpeciesEventTypeSeed {
  const SpeciesEventTypeSeed({
    required this.code,
    required this.name,
    required this.speciesCode,
    this.icon,
  });

  final String code;
  final String name;
  final String speciesCode;
  final String? icon;
}

abstract final class GenderDict {
  static const items = <DictItem>[
    DictItem(code: 'unknown', label: '未知', sort: 10),
    DictItem(code: 'male', label: '公', shortLabel: '♂', sort: 20),
    DictItem(code: 'female', label: '母', shortLabel: '♀', sort: 30),
  ];
}

abstract final class PetStatusDict {
  static const active = 'active';
  static const archived = 'archived';
  static const dead = 'dead';

  static const items = <DictItem>[
    DictItem(
      code: active,
      label: '存活',
      colorToken: 'stamp.safe',
      sort: 10,
    ),
    DictItem(
      code: archived,
      label: '归档',
      colorToken: 'stamp.archived',
      sort: 20,
    ),
    DictItem(
      code: dead,
      label: '死亡',
      colorToken: 'stamp.seal',
      sort: 30,
    ),
  ];

  static bool isListedByDefault(String status) => status == active;
}

/// 通用系统事件类型（speciesCode 为空）
abstract final class EventTypeDict {
  static const feed = 'feed';
  static const weight = 'weight';
  static const care = 'care';
  static const medical = 'medical';
  static const observe = 'observe';
  static const breed = 'breed';
  /// 历史遗留，不再出现在快捷记录/新建下拉里
  static const other = 'other';

  static const items = <DictItem>[
    DictItem(code: feed, label: '喂食', colorToken: 'accent.class', icon: 'restaurant', sort: 10),
    DictItem(code: weight, label: '体重', colorToken: 'accent.class', icon: 'monitor_weight', sort: 20),
    DictItem(code: care, label: '护理', colorToken: 'accent.class', icon: 'spa', sort: 30),
    DictItem(code: medical, label: '医疗', colorToken: 'accent.seal', icon: 'medical_services', sort: 40),
    DictItem(code: breed, label: '繁殖', colorToken: 'accent.class', icon: 'favorite', sort: 50),
    DictItem(code: observe, label: '观察', colorToken: 'accent.class', icon: 'visibility', sort: 60),
  ];

  static bool isCommon(String code) => items.any((e) => e.code == code);
}

/// 宠物性格（统一 Lucide 线框镂空图标，见 assets/personality_icons/）
/// leaf / zap / cloud / heart / search / flame / eye-off / utensils / moon / smile / activity
abstract final class PersonalityDict {
  static const _dir = 'assets/personality_icons';

  static String? assetOf(String? code) {
    final item = findDict(items, code);
    return item?.icon;
  }

  static const items = <DictItem>[
    DictItem(code: 'gentle', label: '温柔', icon: '$_dir/gentle.svg', sort: 10),
    DictItem(code: 'lively', label: '活泼', icon: '$_dir/lively.svg', sort: 20),
    DictItem(code: 'aloof', label: '高冷', icon: '$_dir/aloof.svg', sort: 30),
    DictItem(code: 'clingy', label: '粘人', icon: '$_dir/clingy.svg', sort: 40),
    DictItem(code: 'curious', label: '好奇', icon: '$_dir/curious.svg', sort: 50),
    DictItem(code: 'brave', label: '胆大', icon: '$_dir/brave.svg', sort: 60),
    DictItem(code: 'shy', label: '害羞', icon: '$_dir/shy.svg', sort: 70),
    DictItem(code: 'foodie', label: '吃货', icon: '$_dir/foodie.svg', sort: 80),
    DictItem(code: 'sleepy', label: '嗜睡', icon: '$_dir/sleepy.svg', sort: 90),
    DictItem(
      code: 'mischief',
      label: '调皮',
      icon: '$_dir/mischief.svg',
      sort: 100,
    ),
    DictItem(
      code: 'neurotic',
      label: '神经',
      icon: '$_dir/neurotic.svg',
      sort: 110,
    ),
  ];
}

/// 记事件时的好感加分（系统类型按表；其余含自定义固定 +2）
abstract final class AffinityGainDict {
  static const defaultGain = 2;
  static const maxAffinity = 100;

  static const bySystemCode = <String, int>{
    EventTypeDict.feed: 3,
    EventTypeDict.weight: 1,
    EventTypeDict.care: 2,
    EventTypeDict.medical: 2,
    EventTypeDict.breed: 1,
    EventTypeDict.observe: 2,
  };

  static int gainFor(String eventTypeCode) =>
      bySystemCode[eventTypeCode] ?? defaultGain;
}

abstract final class WeightUnitDict {
  static const items = <DictItem>[
    DictItem(code: 'g', label: '克 (g)', shortLabel: 'g', sort: 10),
    DictItem(code: 'kg', label: '千克 (kg)', shortLabel: 'kg', sort: 20),
  ];
}

abstract final class DateFormatDict {
  static const items = <DictItem>[
    DictItem(code: 'yyyy-MM-dd', label: '2026-08-04', sort: 10),
    DictItem(code: 'yyyy/MM/dd', label: '2026/08/04', sort: 20),
    DictItem(code: 'MM-dd', label: '08-04', sort: 30),
  ];
}

abstract final class ThemeModeDict {
  static const light = 'light';
  static const dark = 'dark';

  static const items = <DictItem>[
    DictItem(code: light, label: '明亮', sort: 10),
    DictItem(code: dark, label: '暗色', sort: 20),
  ];
}

/// 账本花销分类
abstract final class ExpenseCategoryDict {
  static const food = 'food';
  static const medical = 'medical';
  static const supplies = 'supplies';
  static const grooming = 'grooming';
  static const boarding = 'boarding';
  static const other = 'other';

  static const items = <DictItem>[
    DictItem(code: food, label: '粮食', sort: 10),
    DictItem(code: medical, label: '医疗', sort: 20),
    DictItem(code: supplies, label: '用品', sort: 30),
    DictItem(code: grooming, label: '美容护理', sort: 40),
    DictItem(code: boarding, label: '寄养/托运', sort: 50),
    DictItem(code: other, label: '其他', sort: 60),
  ];
}

