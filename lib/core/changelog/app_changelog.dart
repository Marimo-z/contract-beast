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
      version: '1.6.0',
      build: '12',
      date: '2026-08-07',
      title: '性格 · 好感度 · 宠物相册 · 物种事件扩充',
      highlights: [
        '建档可选性格（Lucide 线框图标），新增「神经」；记事件按类型加好感，可在「我的」关闭',
        '首页/宠物卡片：文字靠左、图标靠右；详情封条头像；列表按存活/归档/死亡筛选',
        '宠物相册：全部 / 按宠 / 按物种浏览，支持上传删除，纳入 zip 备份',
        '物种默认事件扩充；宣传站 site/ 可下载最新 APK',
      ],
    ),
    AppReleaseNote(
      version: '1.5.0',
      build: '11',
      date: '2026-08-06',
      title: '隐私签署 · 关于打赏 · 首页精简',
      highlights: [
        '首次进入须签署隐私政策（声明不收集用户数据），之后可在「我的 → 关于」查阅',
        '关于页新增支付宝轻量打赏，可选金额后跳转付款',
        '物种选择引导文案简化',
        '首页去掉「查看全部时间线」按钮（仍可用「全部」进入）',
      ],
    ),
    AppReleaseNote(
      version: '1.4.0',
      build: '10',
      date: '2026-08-06',
      title: '头像搭配 · 统计分类 · 备份 zip 化',
      highlights: [
        '头像：物种/宠物图标库 + 底色搭配，上传照片带头像框；库可折叠展开',
        '统计：档案 / 记录 / 花销；区间改为周 / 月 / 年 / 历史；多宠体重折线；趋势折线',
        '备份仅支持 zip（含头像），去掉裸 JSON 导入',
        '「我的」：物种镂空分类图标；关于署名 Marimo + GitHub',
        '清除缓存更干净：临时目录、图片缓存、残留备份包',
      ],
    ),
    AppReleaseNote(
      version: '1.3.0',
      build: '8',
      date: '2026-08-06',
      title: '账本记账 · 统计图表可关 · 待办一天一提醒',
      highlights: [
        '统计页可进「账本」：按宠物记花销，支持分类筛选与合计',
        '统计「图表」开关：自行决定显示哪些区块，默认全部打开',
        '待办提醒：同一天设定时刻只通知一次（修好了反复弹）',
        '宠物页：昵称搜索与物种下拉同行等宽，物种仅显示未隐藏',
        '新建待办：间隔天数加减改为等高方钮',
      ],
    ),
    AppReleaseNote(
      version: '1.2.0',
      build: '7',
      date: '2026-08-05',
      title: '首次选物种 · 记事带上次 · 待办更好改',
      highlights: [
        '第一次打开可挑选常用物种，其余隐藏；物种可拖排序、可隐藏',
        '记事选好宠物+类型后，自动带上上次填写内容',
        '新建待办默认间隔 0（一次性），右侧有加减按钮',
        '预置更多物种：仓鼠、蜘蛛、鱼、兔等',
        '「我的」可清缓存；主题与体重单位同一行',
      ],
    ),
    AppReleaseNote(
      version: '1.1.0',
      build: '6',
      date: '2026-08-05',
      title: '中间宠物凸起 · 存活/归档/死亡 · 可删档',
      highlights: [
        '底部导航中间「宠物」圆形凸起，选中颜色对比更清楚',
        '状态改为：存活（绿）/ 归档（灰）/ 死亡（红）',
        '归档或死亡后可删除档案（含事件与待办）',
        '顶栏按钮加高；首页「建档」带边框与图标',
        '编辑档案时可改状态',
      ],
    ),
    AppReleaseNote(
      version: '1.0.2',
      build: '5',
      date: '2026-08-05',
      title: '修好宠物列表 · 顶栏更齐 · 日程更好滑',
      highlights: [
        '修复宠物页档案卡不显示（列表高度布局错误）',
        '宠物 / 日程去掉悬浮按钮，新建入口挪到顶栏',
        '日程整页可滚，月历不再占死底部列表',
        '首页顶栏补上 Logo；切 Tab 会清掉二级页',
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
        '数据可导出备份，主题可明可暗',
        '没有账号，档案只住在你手机里',
      ],
    ),
  ];

  static AppReleaseNote get latest => releases.first;
}
