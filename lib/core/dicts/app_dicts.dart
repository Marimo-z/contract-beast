export 'dict_item.dart';

import 'dict_item.dart';

/// 系统预置物种种子（不含「其他」；写入 DB 后可在「我的」中增删改）
abstract final class SpeciesDict {
  static const items = <DictItem>[
    DictItem(code: 'cat', label: '猫', sort: 10),
    DictItem(code: 'dog', label: '狗', sort: 20),
    DictItem(code: 'snake', label: '蛇', sort: 30),
    DictItem(code: 'gecko', label: '守宫', sort: 40),
    DictItem(code: 'bird', label: '鸟', sort: 50),
    DictItem(code: 'turtle', label: '龟', sort: 60),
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
      code: 'gecko_shed',
      name: '蜕皮',
      speciesCode: 'gecko',
      icon: 'autorenew',
    ),
    SpeciesEventTypeSeed(
      code: 'bird_molt',
      name: '换羽',
      speciesCode: 'bird',
      icon: 'spa',
    ),
    SpeciesEventTypeSeed(
      code: 'turtle_bask',
      name: '晒背',
      speciesCode: 'turtle',
      icon: 'wb_sunny',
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

  static const items = <DictItem>[
    DictItem(
      code: active,
      label: '在养',
      colorToken: 'stamp.safe',
      sort: 10,
    ),
    DictItem(
      code: archived,
      label: '已归档',
      colorToken: 'stamp.archived',
      sort: 20,
    ),
  ];
}

/// 通用系统事件类型（speciesCode 为空）；不含旧的「自定义」
abstract final class EventTypeDict {
  static const feed = 'feed';
  static const weight = 'weight';
  static const care = 'care';
  static const medical = 'medical';
  static const observe = 'observe';
  static const other = 'other';

  static const items = <DictItem>[
    DictItem(code: feed, label: '喂食', colorToken: 'accent.class', icon: 'restaurant', sort: 10),
    DictItem(code: weight, label: '体重', colorToken: 'accent.class', icon: 'monitor_weight', sort: 20),
    DictItem(code: care, label: '护理', colorToken: 'accent.class', icon: 'spa', sort: 30),
    DictItem(code: medical, label: '医疗', colorToken: 'accent.seal', icon: 'medical_services', sort: 40),
    DictItem(code: observe, label: '观察', colorToken: 'accent.class', icon: 'visibility', sort: 50),
    DictItem(code: other, label: '其他', colorToken: 'stamp.archived', icon: 'more_horiz', sort: 90),
  ];

  static bool isCommon(String code) => items.any((e) => e.code == code);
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
    DictItem(code: light, label: '明亮（纸质档案）', sort: 10),
    DictItem(code: dark, label: '暗色（夜档）', sort: 20),
  ];
}
