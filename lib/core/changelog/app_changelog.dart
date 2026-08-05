/// App 内更新公告（发版时在列表顶部追加；与 README「更新公告」保持同步）
class AppReleaseNote {
  const AppReleaseNote({
    required this.version,
    required this.build,
    required this.date,
    required this.title,
    required this.highlights,
  });

  final String version;
  final String build;
  final String date;
  final String title;
  final List<String> highlights;
}

abstract final class AppChangelog {
  /// 最新在前
  static const releases = <AppReleaseNote>[
    AppReleaseNote(
      version: '1.0.2',
      build: '4',
      date: '2026-08-05',
      title: '顶栏更齐 · 日程更好滑 · 切 Tab 不卡二级页',
      highlights: [
        '宠物 / 日程去掉悬浮按钮，新建入口挪到顶栏',
        '日程整页可滚，月历不再占死底部列表',
        '首页顶栏补上 Logo；各页顶栏副标题高度对齐',
        '离开宠物 / 我的 Tab 会清掉二级页，回来更干净',
        '修了「我的」页列表点击水波纹的调试警告',
      ],
    ),
    AppReleaseNote(
      version: '1.0.1',
      build: '3',
      date: '2026-08-05',
      title: '统计上线 · 日程修好了 ·「我的」更顺手',
      highlights: [
        '多了「统计」页：趋势、类型、物种、年龄、体重一看便知',
        '延期待办：红点会挪地方，通知也会跟过来',
        '完成待办要填内容啦（喂食就得写吃了啥）',
        '首页收容卡片：性别图标、统一高度，不再参差不齐',
        '「我的」页重排：检查更新、更新公告，关于文案更口语',
      ],
    ),
    AppReleaseNote(
      version: '1.0.0',
      build: '1',
      date: '2026-08-05',
      title: '契约兽正式开档',
      highlights: [
        '宠物建档、记事、快捷记录都齐了',
        '日程月历 + 循环待办 + 手机通知',
        '数据可导出 JSON，主题可明可暗',
        '没有账号，档案只住在你手机里',
      ],
    ),
  ];

  static AppReleaseNote get latest => releases.first;
}
