import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 常用世界时区（IANA id + 中文说明）。默认 Asia/Shanghai。
abstract final class TimezoneOptions {
  static const defaultId = 'Asia/Shanghai';

  static bool _dbReady = false;

  static void ensureInitialized() {
    if (_dbReady) return;
    tzdata.initializeTimeZones();
    _dbReady = true;
  }

  /// 下拉展示用；[id] 必须能被 timezone 包识别。
  static const items = <TimezoneOption>[
    TimezoneOption('Asia/Shanghai', '中国 · 北京 / 上海'),
    TimezoneOption('Asia/Hong_Kong', '中国香港'),
    TimezoneOption('Asia/Macau', '中国澳门'),
    TimezoneOption('Asia/Taipei', '中国台湾 · 台北'),
    TimezoneOption('Asia/Tokyo', '日本 · 东京'),
    TimezoneOption('Asia/Seoul', '韩国 · 首尔'),
    TimezoneOption('Asia/Singapore', '新加坡'),
    TimezoneOption('Asia/Kuching', '马来西亚 · 古晋 / 吉隆坡同区'),
    TimezoneOption('Asia/Bangkok', '泰国 · 曼谷'),
    TimezoneOption('Asia/Jakarta', '印尼 · 雅加达'),
    TimezoneOption('Asia/Manila', '菲律宾 · 马尼拉'),
    TimezoneOption('Asia/Ho_Chi_Minh', '越南 · 胡志明市'),
    TimezoneOption('Asia/Kolkata', '印度 · 加尔各答'),
    TimezoneOption('Asia/Dubai', '阿联酋 · 迪拜'),
    TimezoneOption('Asia/Riyadh', '沙特 · 利雅得'),
    TimezoneOption('Asia/Tehran', '伊朗 · 德黑兰'),
    TimezoneOption('Asia/Jerusalem', '以色列 · 耶路撒冷'),
    TimezoneOption('Europe/Moscow', '俄罗斯 · 莫斯科'),
    TimezoneOption('Europe/Istanbul', '土耳其 · 伊斯坦布尔'),
    TimezoneOption('Europe/London', '英国 · 伦敦'),
    TimezoneOption('Europe/Paris', '法国 · 巴黎'),
    TimezoneOption('Europe/Berlin', '德国 · 柏林'),
    TimezoneOption('Europe/Brussels', '西欧 · 布鲁塞尔'),
    TimezoneOption('Europe/Zurich', '瑞士 · 苏黎世'),
    TimezoneOption('Europe/Rome', '意大利 · 罗马'),
    TimezoneOption('Europe/Madrid', '西班牙 · 马德里'),
    TimezoneOption('Europe/Warsaw', '波兰 · 华沙'),
    TimezoneOption('Europe/Athens', '希腊 · 雅典'),
    TimezoneOption('Africa/Cairo', '埃及 · 开罗'),
    TimezoneOption('Africa/Johannesburg', '南非 · 约翰内斯堡'),
    TimezoneOption('Africa/Nairobi', '肯尼亚 · 内罗毕'),
    TimezoneOption('America/Sao_Paulo', '巴西 · 圣保罗'),
    TimezoneOption('America/Argentina/Buenos_Aires', '阿根廷 · 布宜诺斯艾利斯'),
    TimezoneOption('America/Mexico_City', '墨西哥 · 墨西哥城'),
    TimezoneOption('America/New_York', '美国 · 纽约（东）'),
    TimezoneOption('America/Chicago', '美国 · 芝加哥（中）'),
    TimezoneOption('America/Denver', '美国 · 丹佛（山）'),
    TimezoneOption('America/Los_Angeles', '美国 · 洛杉矶（西）'),
    TimezoneOption('America/Toronto', '加拿大 · 多伦多'),
    TimezoneOption('America/Vancouver', '加拿大 · 温哥华'),
    TimezoneOption('Pacific/Honolulu', '美国 · 檀香山'),
    TimezoneOption('Pacific/Auckland', '新西兰 · 奥克兰'),
    TimezoneOption('Australia/Sydney', '澳大利亚 · 悉尼'),
    TimezoneOption('Australia/Melbourne', '澳大利亚 · 墨尔本'),
    TimezoneOption('Australia/Perth', '澳大利亚 · 珀斯'),
    TimezoneOption('Etc/UTC', '协调世界时 UTC'),
  ];

  static TimezoneOption? find(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static String labelOf(String id) => find(id)?.label ?? id;

  /// 解析并校验；无效则回退默认。
  static String resolve(String? id) {
    ensureInitialized();
    final raw = (id ?? '').trim();
    if (raw.isEmpty) return defaultId;
    // 旧/别名兼容
    final normalized = switch (raw) {
      'UTC' || 'GMT' => 'Etc/UTC',
      'Asia/Kuala_Lumpur' => 'Asia/Kuching',
      'Europe/Amsterdam' => 'Europe/Brussels',
      'America/Buenos_Aires' => 'America/Argentina/Buenos_Aires',
      _ => raw,
    };
    try {
      tz.getLocation(normalized);
      return normalized;
    } catch (_) {
      return defaultId;
    }
  }

  /// 当前相对 UTC 的偏移文案，如 UTC+08:00
  static String utcOffsetLabel(String id, [DateTime? at]) {
    ensureInitialized();
    try {
      final location = tz.getLocation(resolve(id));
      final instant = at ?? DateTime.now().toUtc();
      final local = tz.TZDateTime.from(instant, location);
      final minutes = local.timeZoneOffset.inMinutes;
      final sign = minutes >= 0 ? '+' : '-';
      final abs = minutes.abs();
      final hh = (abs ~/ 60).toString().padLeft(2, '0');
      final mm = (abs % 60).toString().padLeft(2, '0');
      return 'UTC$sign$hh:$mm';
    } catch (_) {
      return 'UTC';
    }
  }
}

class TimezoneOption {
  const TimezoneOption(this.id, this.label);

  final String id;
  final String label;
}
