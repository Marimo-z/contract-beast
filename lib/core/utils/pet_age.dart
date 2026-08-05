/// 根据生日计算展示用年龄文案；无生日返回 null。
String? formatPetAge(DateTime? birthday, [DateTime? now]) {
  if (birthday == null) return null;
  final today = DateTime(now?.year ?? DateTime.now().year,
      now?.month ?? DateTime.now().month, now?.day ?? DateTime.now().day);
  final birth = DateTime(birthday.year, birthday.month, birthday.day);
  if (birth.isAfter(today)) return null;

  var years = today.year - birth.year;
  var months = today.month - birth.month;
  var days = today.day - birth.day;
  if (days < 0) months -= 1;
  if (months < 0) {
    years -= 1;
    months += 12;
  }

  if (years <= 0 && months <= 0) return '不足 1 个月';
  if (years <= 0) return '$months 个月';
  if (months <= 0) return '$years 岁';
  return '$years 岁 $months 个月';
}

/// 年龄（月），用于分桶；无生日返回 null。
int? petAgeMonths(DateTime? birthday, [DateTime? now]) {
  if (birthday == null) return null;
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final birth = DateTime(birthday.year, birthday.month, birthday.day);
  if (birth.isAfter(today)) return null;
  var months = (today.year - birth.year) * 12 + (today.month - birth.month);
  if (today.day < birth.day) months -= 1;
  return months < 0 ? 0 : months;
}

enum PetAgeBucket { unknown, under1, y1to3, y3to5, over5 }

extension PetAgeBucketX on PetAgeBucket {
  String get label => switch (this) {
        PetAgeBucket.unknown => '未登记',
        PetAgeBucket.under1 => '不满 1 岁',
        PetAgeBucket.y1to3 => '1–3 岁',
        PetAgeBucket.y3to5 => '3–5 岁',
        PetAgeBucket.over5 => '5 岁以上',
      };
}

PetAgeBucket petAgeBucket(DateTime? birthday, [DateTime? now]) {
  final months = petAgeMonths(birthday, now);
  if (months == null) return PetAgeBucket.unknown;
  if (months < 12) return PetAgeBucket.under1;
  if (months < 36) return PetAgeBucket.y1to3;
  if (months < 60) return PetAgeBucket.y3to5;
  return PetAgeBucket.over5;
}
