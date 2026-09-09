abstract final class AppConstants {
  static const appName = '契约兽';

  /// 与 pubspec.yaml `version` 的名称段保持一致（用于关于页与发包命名）
  static const appVersion = '1.8.0';
  static const appBuild = '14';

  /// 开发者署名与主页
  static const developerName = 'Marimo';
  static const developerGitHubUrl = 'https://github.com/Marimo-z';

  /// 公开分发仓（APK / 官网）
  static const releasesRepoUrl =
      'https://github.com/Marimo-z/contract-beast-releases';
  static const releasesLatestUrl =
      'https://github.com/Marimo-z/contract-beast-releases/releases/latest';
  static const siteUrl =
      'https://marimo-z.github.io/contract-beast-releases/';

  /// 轻量打赏：支付宝收款方 UID / PID（2088 开头）
  static const alipayPayeeUid = '2088032318835205';
  static const alipayTipMemo = '契约兽打赏';

  static const settingThemeMode = 'theme_mode';
  static const settingWeightUnit = 'weight_unit';
  static const settingDateFormat = 'date_format';

  /// IANA 时区 id，默认 Asia/Shanghai；用于待办本地通知排程
  static const settingTimezone = 'timezone';

  /// '1' = 已同意隐私政策（首次进入签署）
  static const settingPrivacyAccepted = 'privacy_accepted';

  /// '1' = 已完成首次物种选择引导
  static const settingSpeciesOnboardingDone = 'species_onboarding_done';

  /// '1' = 开启好感度（记事件累计 + 卡片爱心）；'0' 关闭
  static const settingAffinityEnabled = 'affinity_enabled';

  /// JSON 字符串数组：统计页**隐藏**的图表 id；空字符串表示默认全部显示
  static const settingStatsHiddenCharts = 'stats_hidden_charts';
}
