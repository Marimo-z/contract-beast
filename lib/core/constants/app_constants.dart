abstract final class AppConstants {
  static const appName = '契约兽';

  /// 与 pubspec.yaml `version` 的名称段保持一致（用于关于页与发包命名）
  static const appVersion = '1.4.0';
  static const appBuild = '10';

  /// 开发者署名与主页
  static const developerName = 'Marimo';
  static const developerGitHubUrl = 'https://github.com/Marimo-z';

  static const settingThemeMode = 'theme_mode';
  static const settingWeightUnit = 'weight_unit';
  static const settingDateFormat = 'date_format';

  /// '1' = 已同意隐私政策（首次进入签署）
  static const settingPrivacyAccepted = 'privacy_accepted';

  /// '1' = 已完成首次物种选择引导
  static const settingSpeciesOnboardingDone = 'species_onboarding_done';

  /// JSON 字符串数组：统计页**隐藏**的图表 id；空字符串表示默认全部显示
  static const settingStatsHiddenCharts = 'stats_hidden_charts';
}
