/// App 内更新公告（发版时在列表顶部追加；面向用户说明「能做什么」）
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
      version: '1.8.1',
      build: '15',
      date: '2026-12-10',
      title: '源码开源，更新通道合一',
      highlights: [
        '项目开源：检查更新与安装包都走同一个公开仓库',
        '官网与 Releases 集中在 contract-beast',
        '建议从官网重装本版，旧包会连不上已下线的分发仓',
      ],
    ),
    AppReleaseNote(
      version: '1.8.0',
      build: '14',
      date: '2026-09-09',
      title: '底部选择器、时区与更稳的待办提醒',
      highlights: [
        '所有下拉改为底部弹出选择，选项再多也不会把页面撑很高',
        '「我的」可配置时区（默认北京时间），待办提醒按所选时区触发',
        '修好待办通知：按设定时刻提醒，避免一天内反复打扰，也减少漏提醒',
        '兼容新版系统选图接口，选头像/相册更稳',
      ],
    ),
    AppReleaseNote(
      version: '1.7.0',
      build: '13',
      date: '2026-08-08',
      title: '事件图标库与真正的检查更新',
      highlights: [
        '自定义事件可选本地镂空图标；消毒改用喷雾图标，更好区分清扫类操作',
        '「检查更新」会查询 GitHub 最新正式版，有新包可直接去下载',
        '关于介绍和更新说明改成更好懂的说法',
        '宠物详情空信息显示为「-」；头像和状态条不再挤在一起',
        '物种头像库把警戒、爪印放到最前面，方便选用',
      ],
    ),
    AppReleaseNote(
      version: '1.6.0',
      build: '12',
      date: '2026-08-07',
      title: '性格、好感度与宠物相册',
      highlights: [
        '建档时可为宠物选择性格，卡片和详情里会显示对应图标',
        '记一笔日常会慢慢攒好感度；不想用可在「我的」关掉',
        '宠物相册上线：可按全部 / 宠物 / 物种浏览，备份时一并带走',
        '首页和宠物列表更好找：状态筛选更清楚，详情信息更整齐',
        '更多物种自带常用事件（如换垫料、消毒），开箱就能记',
      ],
    ),
    AppReleaseNote(
      version: '1.5.0',
      build: '11',
      date: '2026-08-06',
      title: '隐私说明与可选打赏',
      highlights: [
        '第一次打开会请你阅读隐私政策：我们不收集你的数据',
        '「我的 → 关于」可随时再看隐私政策',
        '如果愿意支持开发，关于页可选择金额跳转支付宝打赏',
        '首次挑选物种的引导文案更短、更好懂',
      ],
    ),
    AppReleaseNote(
      version: '1.4.0',
      build: '10',
      date: '2026-08-06',
      title: '头像搭配、统计升级与备份加强',
      highlights: [
        '物种和宠物可选用图标 + 底色搭配头像，也可以继续上传照片',
        '统计页分成档案 / 记录 / 花销，还能按周月年或全部查看',
        '多只宠物的体重变化、记录与花销趋势一眼能看清',
        '备份改为压缩包，头像等图片也会一起导出导入',
        '清除缓存更干净，临时文件和残留备份包一并清掉',
      ],
    ),
    AppReleaseNote(
      version: '1.3.0',
      build: '8',
      date: '2026-08-06',
      title: '账本记账与更安静的提醒',
      highlights: [
        '统计页可记花销：粮食、医疗、用品等分类都有，还能看合计',
        '统计图表可自行开关，只留你关心的内容',
        '修好了待办通知：同一天设定时刻只会提醒一次',
        '宠物页搜索和物种筛选并排，更好找档案',
      ],
    ),
    AppReleaseNote(
      version: '1.2.0',
      build: '7',
      date: '2026-08-05',
      title: '首次选物种，记事更省事',
      highlights: [
        '第一次使用可勾选常养的物种，其余先藏起来，之后还能改',
        '记事件时自动带上上次填写的内容，少打很多字',
        '待办可设成一次性（间隔 0 天），做完就结束',
        '预置更多物种：仓鼠、兔、鱼、蜘蛛等',
        '「我的」可清理缓存，主题和体重单位更好找',
      ],
    ),
    AppReleaseNote(
      version: '1.1.0',
      build: '6',
      date: '2026-08-05',
      title: '宠物状态更清楚，也能删档',
      highlights: [
        '底部中间的「宠物」入口更醒目',
        '档案状态分为存活 / 归档 / 死亡，颜色一眼能分清',
        '归档或标记死亡后，可彻底删除档案及相关记录',
        '编辑档案时可以直接改状态',
      ],
    ),
    AppReleaseNote(
      version: '1.0.2',
      build: '5',
      date: '2026-08-05',
      title: '修好宠物列表，日程更好滑',
      highlights: [
        '修复宠物页档案有时不显示的问题',
        '新建入口挪到顶栏，页面更清爽',
        '日程整页可滑动，月历和当天详情一起看',
        '切到别的底部标签时，会回到该分区首页',
      ],
    ),
    AppReleaseNote(
      version: '1.0.1',
      build: '3',
      date: '2026-08-05',
      title: '统计上线，日程更靠谱',
      highlights: [
        '新增「统计」：记录趋势、事件类型、物种构成、体重变化等',
        '延期待办后，红点和手机通知会跟着新日期走',
        '完成待办时会打开记事页，方便补全当天内容',
        '首页卡片更整齐：名字、性别和物种信息排得更清楚',
      ],
    ),
    AppReleaseNote(
      version: '1.0.0',
      build: '1',
      date: '2026-08-05',
      title: '契约兽正式上线',
      highlights: [
        '为宠物建档，记录喂食、护理、体重等日常',
        '日程月历 + 循环待办，到点手机提醒',
        '数据可导出备份，支持明亮 / 暗色主题',
        '不用注册账号，档案只保存在你自己的手机里',
      ],
    ),
  ];

  static AppReleaseNote get latest => releases.first;
}
