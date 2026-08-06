abstract final class AppConstants {
  static const appName = '契约兽';
  /// 与 pubspec.yaml `version` 的名称段保持一致（用于关于页与发包命名）
  static const appVersion = '1.3.0';
  static const appBuild = '8';

  /// 开发者署名与主页
  static const developerName = 'Marimo';
  static const developerGitHubUrl = 'https://github.com/Marimo-z';

  static const settingThemeMode = 'theme_mode';
  static const settingWeightUnit = 'weight_unit';
  static const settingDateFormat = 'date_format';
  /// '1' = 已完成首次物种选择引导
  static const settingSpeciesOnboardingDone = 'species_onboarding_done';
  /// JSON 字符串数组：统计页可见图表 id；空字符串表示默认全部显示
  static const settingStatsVisibleCharts = 'stats_visible_charts';
}
