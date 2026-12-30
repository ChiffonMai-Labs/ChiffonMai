import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import '../entity/Home/FeatureModels.dart';

/// Hub 分组与首页搜索共用的分类定义；标题同时是现有收藏的键。
class FeatureSection {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> titles;

  const FeatureSection(
      {required this.title,
      required this.subtitle,
      required this.icon,
      required this.titles});
}

/// 五个功能 Hub 与首页路由共用的稳定功能标识。
///
/// 新增功能时在此补充成员并同步 [FeatureRegistry.titlesById] 与
/// `HomeFeatureRouter`，借助穷举 `switch` 在编译期拦截漏配跳转。
enum FeatureId {
  // 曲库
  songSearch,
  extraSongSearch,
  customTags,
  updateCalendar,
  collectionSearch,
  subMonitorPreview,
  trackStartPreview,
  unionUpdateCompare,
  versionView,
  difficultyDistribution,
  coverRecognition,
  scoreOcr,

  // 成绩
  userScoreSearch,
  personalizedScore,
  recentPlay,
  scoreImprovementHistory,
  ratingHistory,
  scoreInsights,
  friendCompare,
  best50,
  diffBest50,
  personalizedBest50,
  personalizedDiffBest50,
  idealBest50,
  customBest50,
  ratingRankList,
  fittedRatingRankList,
  avgAchievementRankList,
  avgDxScoreRankList,
  specialRankList,
  paiziProgress,
  collectionProgress,
  rankTable,
  kaleidXScope,
  singleRatingCalculator,
  achievementRateCalculator,
  achievementReverseCalculator,

  // 出勤
  favoriteFolders,
  nextPlayQueue,
  dailyRecommend,
  gainRecommend,
  randomChart,
  attendanceWheel,
  songBottle,
  recommendByTags,
  ratingRecommend,
  dsRangeRecommend,
  chinaArcadeMap,
  globalArcadeMap,

  // 休闲
  portablePlayer,
  customChartPlay,
  slideRisk,
  guessGameSettings,
  guessByInfo,
  guessByAlias,
  guessByOpenLetters,
  localSongQuiz,
  guessByPartialCover,
  guessByPixelCover,
  guessByBlurredCover,
  guessByFlashCover,
  guessByTileReveal,
  guessBySongExcerpt,
  guessByReverseAudio,
  guessByPitchAudio,
  guessByChartPeek,
  multiplayerGame,

  // 我的
  accountBindings,
  switchAccount,
  accountRegistrationGuide,
  deleteAccount,
  syncToAwmcNet,
  syncToDivingFish,
  syncToLuoXue,
  syncToMulti,
  autoSync,
  refreshData,
  refreshPlayCount,
  cabinetAppearance,
  awmcOfficial,
  awmcResourceSearch,
  awmcGatewayStatus,
  awmcCommunity,
  awmcCabinet,
  settings,
  dataBackup,
  cacheManagement,
  loadingTips,
  serverStatus,
  exportLogs,
  recentComments,
  recentRatings,
  checkUpdate,
  announcements,
  aboutApp,
  officialSite,
  friendLinks,
  issuesBoard,
  qqGroup,
  surveys,
  supportDeveloper,

  // 兼容历史/动态入口
  refreshMaidata,
  divingFishLogin,
  divingFishLogout,
}

/// 五个功能 Hub 的统一目录；首页保留收藏与快捷访问。
class FeatureRegistry {
  /// 稳定功能标识到规范中文标题（收藏键 / 分类键）的完整映射。
  static const Map<FeatureId, String> titlesById = {
    // 曲库
    FeatureId.songSearch: '乐曲查询',
    FeatureId.extraSongSearch: '非国服乐曲查询',
    FeatureId.customTags: '自定义标签',
    FeatureId.updateCalendar: '更新日历',
    FeatureId.collectionSearch: '收藏品查询',
    FeatureId.subMonitorPreview: '副屏搭配预览',
    FeatureId.trackStartPreview: '主屏开场预览',
    FeatureId.unionUpdateCompare: '国服更新对照',
    FeatureId.versionView: '版本对照',
    FeatureId.difficultyDistribution: '定数分布',
    FeatureId.coverRecognition: '曲绘识别',
    FeatureId.scoreOcr: '结算画面识别',

    // 成绩
    FeatureId.userScoreSearch: '成绩查询',
    FeatureId.personalizedScore: '个性化成绩查询',
    FeatureId.recentPlay: '最近游玩',
    FeatureId.scoreImprovementHistory: '成绩提升历史',
    FeatureId.ratingHistory: 'Rating 历史',
    FeatureId.scoreInsights: '成绩分析',
    FeatureId.friendCompare: '好友对比',
    FeatureId.best50: 'Best50',
    FeatureId.diffBest50: '拟合 Best50',
    FeatureId.personalizedBest50: '个性化 Best50',
    FeatureId.personalizedDiffBest50: '个性化拟合 Best50',
    FeatureId.idealBest50: '理想 Best50',
    FeatureId.customBest50: '自定义 Best50',
    FeatureId.ratingRankList: 'Rating 排行榜',
    FeatureId.fittedRatingRankList: '拟合总Rating排行榜',
    FeatureId.avgAchievementRankList: '平均达成率排行榜',
    FeatureId.avgDxScoreRankList: '平均DX分数达成率排行榜',
    FeatureId.specialRankList: '特殊排行榜',
    FeatureId.paiziProgress: '牌子进度',
    FeatureId.collectionProgress: '收藏品进度',
    FeatureId.rankTable: '段位表',
    FeatureId.kaleidXScope: 'KALEIDXSCOPE',
    FeatureId.singleRatingCalculator: '单曲 Rating 计算',
    FeatureId.achievementRateCalculator: '达成率计算',
    FeatureId.achievementReverseCalculator: '达成率反推',

    // 出勤
    FeatureId.favoriteFolders: '收藏夹',
    FeatureId.nextPlayQueue: '下次想玩',
    FeatureId.dailyRecommend: '每日推荐',
    FeatureId.gainRecommend: '吃分推荐',
    FeatureId.randomChart: '随机乐曲',
    FeatureId.attendanceWheel: '出勤转盘',
    FeatureId.songBottle: '乐曲漂流瓶',
    FeatureId.recommendByTags: '基于标签推荐',
    FeatureId.ratingRecommend: '基于目标 Rating 推荐',
    FeatureId.dsRangeRecommend: '基于定数区间推荐',
    FeatureId.chinaArcadeMap: '全国音游地图',
    FeatureId.globalArcadeMap: '全球音游街机地图',

    // 休闲
    FeatureId.portablePlayer: '随身听',
    FeatureId.customChartPlay: '自定义谱面播放',
    FeatureId.slideRisk: '谱面风险分析',
    FeatureId.guessGameSettings: '单人猜歌游戏设置',
    FeatureId.guessByInfo: '无提示猜歌',
    FeatureId.guessByAlias: '根据别名猜歌',
    FeatureId.guessByOpenLetters: '舞萌开字母',
    FeatureId.localSongQuiz: '离线挑战',
    FeatureId.guessByPartialCover: '根据部分曲绘猜歌',
    FeatureId.guessByPixelCover: '像素曲绘猜歌',
    FeatureId.guessByBlurredCover: '根据模糊曲绘猜歌',
    FeatureId.guessByFlashCover: '曲绘快闪猜歌',
    FeatureId.guessByTileReveal: '曲绘拼图猜歌',
    FeatureId.guessBySongExcerpt: '根据歌曲片段猜歌',
    FeatureId.guessByReverseAudio: '倒放音频猜歌',
    FeatureId.guessByPitchAudio: '变速变调猜歌',
    FeatureId.guessByChartPeek: '谱面片段猜歌',
    FeatureId.multiplayerGame: '多人猜歌游戏',

    // 我的
    FeatureId.accountBindings: '绑定与授权管理',
    FeatureId.switchAccount: '切换账号',
    FeatureId.accountRegistrationGuide: '账号注册引导',
    FeatureId.deleteAccount: '删除账号',
    FeatureId.syncToAwmcNet: '同步成绩到 AWMC NET',
    FeatureId.syncToDivingFish: '同步成绩到水鱼',
    FeatureId.syncToLuoXue: '同步成绩到落雪',
    FeatureId.syncToMulti: '同步成绩到多端',
    FeatureId.autoSync: '自动同步',
    FeatureId.refreshData: '拉取成绩并更新数据',
    FeatureId.refreshPlayCount: '刷新机台游玩次数',
    FeatureId.cabinetAppearance: cabinetAppearanceTitle,
    FeatureId.awmcOfficial: '官方赛事与活动',
    FeatureId.awmcResourceSearch: '跨分类资源搜索',
    FeatureId.awmcGatewayStatus: 'AWMC 网关状态',
    FeatureId.awmcCommunity: '社团与 Festa',
    FeatureId.awmcCabinet: '机台足迹与道具',
    FeatureId.settings: '系统设置',
    FeatureId.dataBackup: '数据备份',
    FeatureId.cacheManagement: '缓存管理',
    FeatureId.loadingTips: '加载语录管理',
    FeatureId.serverStatus: '服务器状态',
    FeatureId.exportLogs: '打印日志',
    FeatureId.recentComments: '最近评论',
    FeatureId.recentRatings: '最近评分',
    FeatureId.checkUpdate: '检查更新',
    FeatureId.announcements: '公告中心',
    FeatureId.aboutApp: '关于 APP',
    FeatureId.officialSite: '访问官方网站',
    FeatureId.friendLinks: '查看友情链接',
    FeatureId.issuesBoard: '问题反馈',
    FeatureId.qqGroup: '加入 QQ 群',
    FeatureId.surveys: '问卷调查',
    FeatureId.supportDeveloper: '支持开发者',

    // 兼容历史/动态入口
    FeatureId.refreshMaidata: '刷新 maidata',
    FeatureId.divingFishLogin: '登录水鱼',
    FeatureId.divingFishLogout: '登出水鱼账号',
  };

  static final Map<String, FeatureId> _idsByTitle = {
    for (final entry in titlesById.entries) entry.value: entry.key,
    'AWMC 机台查询': FeatureId.awmcCabinet,
    '发现新版本': FeatureId.checkUpdate,
    '登出账号': FeatureId.divingFishLogout,
    '刷新数据': FeatureId.refreshData,
    '主题与背景': FeatureId.settings,
    '主题与交互偏好': FeatureId.settings,
  };

  /// 按功能标题解析稳定 [FeatureId]；优先匹配原始标题以保留登录/登出等动态动作，
  /// 未命中时再经 [canonicalTitle] 兼容历史别名。
  static FeatureId? idForTitle(String title) =>
      _idsByTitle[title] ?? _idsByTitle[canonicalTitle(title)];

  /// 获取稳定 [FeatureId] 对应的规范中文标题。
  static String titleForId(FeatureId id) => titlesById[id]!;

  /// 按稳定 [FeatureId] 获取对应的 [ButtonItem]。
  static ButtonItem? itemForId(
    FeatureId id, {
    bool isDivingFishLoggedIn = false,
  }) {
    final targetTitle = titleForId(id);
    for (final category in allCategories(isDivingFishLoggedIn)) {
      for (final item in category.items) {
        if (item.title == targetTitle) return item;
      }
    }
    return null;
  }

  /// 与成绩、账号或基础缓存任务互斥的功能。
  static const taskRestrictedFeatures = {
    '切换账号',
    '绑定与授权管理',
    '登录水鱼',
    '登出水鱼账号',
    '登录 maimai Score Hub',
    '落雪账号授权',
    '绑定 AWMC NET 账号',
    '绑定机台身份',
    '同步成绩到水鱼',
    '同步成绩到落雪',
    '同步成绩到 AWMC NET',
    '同步成绩到多端',
    '自动同步',
    '拉取成绩并更新数据',
    '刷新机台游玩次数',
    cabinetAppearanceTitle,
    '缓存管理',
  };

  FeatureRegistry._();

  static const cabinetAppearanceTitle = '同步机台装扮';
  static const cabinetAppearanceSubtitle = '扫码读取机台当前选中的装扮';

  // iOS 不提供站外赞助。搜索、收藏管理和小组件共用同一目录。
  static bool get allowsExternalSupport => !Platform.isIOS;

  static final Map<String, List<FeatureSection>> sections = {
    '曲库': [
      FeatureSection(
          title: '乐曲检索',
          subtitle: '搜索国服与非国服曲库',
          icon: Icons.search_rounded,
          titles: ['乐曲查询', '非国服乐曲查询', '自定义标签']),
      FeatureSection(
          title: '图鉴与资料',
          subtitle: '更新日历、收藏品与定数分析',
          icon: Icons.library_books_outlined,
          titles: ['更新日历', '收藏品查询', '副屏搭配预览', '主屏开场预览', '国服更新对照', '版本对照', '定数分布']),
      FeatureSection(
          title: '图像识别',
          subtitle: '通过曲绘找歌，识别结算成绩',
          icon: Icons.image_search_outlined,
          titles: ['曲绘识别', '结算画面识别']),
    ],
    '成绩': [
      FeatureSection(
          title: '查询与筛选',
          subtitle: '浏览成绩，按条件查找谱面表现',
          icon: Icons.search_rounded,
          titles: ['成绩查询', '个性化成绩查询']),
      FeatureSection(
          title: 'Best50',
          subtitle: '当前表现、拟合上限、标签筛选与制图',
          icon: Icons.analytics_outlined,
          titles: [
            'Best50',
            '拟合 Best50',
            '个性化 Best50',
            '个性化拟合 Best50',
            '理想 Best50',
            '自定义 Best50',
          ]),
      FeatureSection(
          title: '成长与对比',
          subtitle: '回顾提升记录，对比好友成绩',
          icon: Icons.auto_graph_rounded,
          titles: ['最近游玩', '成绩提升历史', 'Rating 历史', '成绩分析', '好友对比']),
      FeatureSection(
          title: '排行榜',
          subtitle: 'Rating、达成率与特殊玩家榜单',
          icon: Icons.leaderboard_outlined,
          titles: [
            'Rating 排行榜',
            '拟合总Rating排行榜',
            '平均达成率排行榜',
            '平均DX分数达成率排行榜',
            '特殊排行榜',
          ]),
      FeatureSection(
          title: '进度与挑战',
          subtitle: '牌子、段位与 KALEIDXSCOPE',
          icon: Icons.flag_outlined,
          titles: ['牌子进度', '收藏品进度', '段位表', 'KALEIDXSCOPE']),
      FeatureSection(
          title: '数值计算',
          subtitle: 'Rating、达成率与判定反推',
          icon: Icons.calculate_outlined,
          titles: ['单曲 Rating 计算', '达成率计算', '达成率反推']),
    ],
    '出勤': [
      FeatureSection(
          title: '收藏与待玩',
          subtitle: '整理谱面，准备下次出勤',
          icon: Icons.queue_music_rounded,
          titles: ['收藏夹', '下次想玩']),
      FeatureSection(
          title: '选曲与推荐',
          subtitle: '每日推荐、吃分与定向挑谱',
          icon: Icons.trending_up_rounded,
          titles: [
            '每日推荐',
            '吃分推荐',
            '随机乐曲',
            '出勤转盘',
            '乐曲漂流瓶',
            '基于标签推荐',
            '基于目标 Rating 推荐',
            '基于定数区间推荐',
          ]),
      FeatureSection(
          title: '机厅地图',
          subtitle: '查找国内与全球音游机厅',
          icon: Icons.map_outlined,
          titles: ['全国音游地图', '全球音游街机地图']),
    ],
    '休闲': [
      FeatureSection(
          title: '音乐与谱面播放',
          subtitle: '听舞萌歌曲，播放自定义谱面',
          icon: Icons.play_circle_outline_rounded,
          titles: ['随身听', '自定义谱面播放', '谱面风险分析']),
      FeatureSection(
          title: '单人游戏设置',
          subtitle: '统一管理各模式的规则与偏好',
          icon: Icons.tune_rounded,
          titles: ['单人猜歌游戏设置']),
      FeatureSection(
          title: '文字线索',
          subtitle: '凭记忆、别名与字母线索猜歌',
          icon: Icons.text_fields_rounded,
          titles: ['无提示猜歌', '根据别名猜歌', '舞萌开字母', '离线挑战']),
      FeatureSection(
          title: '曲绘辨识',
          subtitle: '观察局部、像素、模糊、快闪与拼图曲绘',
          icon: Icons.image_outlined,
          titles: ['根据部分曲绘猜歌', '像素曲绘猜歌', '根据模糊曲绘猜歌', '曲绘快闪猜歌', '曲绘拼图猜歌']),
      FeatureSection(
          title: '音频辨识',
          subtitle: '通过原速、倒放或变调片段辨认歌曲',
          icon: Icons.headphones_outlined,
          titles: ['根据歌曲片段猜歌', '倒放音频猜歌', '变速变调猜歌']),
      FeatureSection(
          title: '谱面辨识',
          subtitle: '根据无声谱面片段猜歌',
          icon: Icons.graphic_eq_rounded,
          titles: ['谱面片段猜歌']),
      FeatureSection(
          title: '多人联机',
          subtitle: '与朋友一起挑战曲库',
          icon: Icons.groups_outlined,
          titles: ['多人猜歌游戏']),
    ],
    '我的': [
      FeatureSection(
          title: '账号与授权',
          subtitle: '管理账号与数据源登录状态',
          icon: Icons.manage_accounts_outlined,
          titles: ['绑定与授权管理', '切换账号', '账号注册引导', '删除账号']),
      FeatureSection(
          title: '成绩同步',
          subtitle: '查看各平台同步统计、多端与自动同步',
          icon: Icons.cloud_sync_outlined,
          titles: [
            '同步成绩到 AWMC NET',
            '同步成绩到水鱼',
            '同步成绩到落雪',
            '同步成绩到多端',
            '自动同步',
          ]),
      FeatureSection(
          title: '数据与机台',
          subtitle: '成绩刷新与机台数据',
          icon: Icons.refresh_rounded,
          titles: [
            '拉取成绩并更新数据',
            '刷新机台游玩次数',
            cabinetAppearanceTitle,
            '官方赛事与活动',
            '跨分类资源搜索',
            'AWMC 网关状态',
            '社团与 Festa',
            '机台足迹与道具',
          ]),
      FeatureSection(
          title: '数据与维护',
          subtitle: '数据备份 · 缓存管理 · 加载语录 · 状态与日志',
          icon: Icons.storage_outlined,
          titles: [
            '系统设置',
            '数据备份',
            '缓存管理',
            '加载语录管理',
            '服务器状态',
            '打印日志',
          ]),
      FeatureSection(
          title: '社区动态',
          subtitle: '查看最近评论与评分',
          icon: Icons.forum_outlined,
          titles: ['最近评论', '最近评分']),
      FeatureSection(
          title: '关于与支持',
          subtitle: '版本更新、公告、项目链接与反馈支持',
          icon: Icons.info_outline_rounded,
          titles: [
            '检查更新',
            '公告中心',
            '关于 APP',
            '访问官方网站',
            '查看友情链接',
            '问题反馈',
            '加入 QQ 群',
            '问卷调查',
            if (allowsExternalSupport) '支持开发者',
          ]),
    ],
  };

  /// 状态文案变化不改变功能的分类和收藏身份。
  static String canonicalTitle(String title) => switch (title) {
        '登出水鱼账号' ||
        '登出账号' ||
        '登录水鱼' ||
        '登录 maimai Score Hub' ||
        '落雪账号授权' ||
        '绑定 AWMC NET 账号' ||
        '绑定机台身份' =>
          '绑定与授权管理',
        '发现新版本' => '检查更新',
        _ => title,
      };

  static List<String> pathFor(ButtonCategory category, ButtonItem item) {
    final title = canonicalTitle(item.title);
    for (final section in sections[category.name] ?? const <FeatureSection>[]) {
      if (section.titles.contains(title)) {
        return [category.name, section.title, item.title];
      }
    }
    return [category.name, item.title];
  }

  static List<ButtonCategory> allCategories(bool isDivingFishLoggedIn) {
    final items = <String, ButtonItem>{
      '乐曲查询': const ButtonItem(
          icon: Icons.music_note, title: '乐曲查询', subtitle: '按歌名、别名、谱师和标签搜索'),
      '自定义标签': const ButtonItem(
          icon: Icons.sell_outlined, title: '自定义标签', subtitle: '自定义标签名称、颜色与谱面，接入标签筛选与统计'),
      '非国服乐曲查询': const ButtonItem(
          icon: Icons.travel_explore_rounded,
          title: '非国服乐曲查询',
          subtitle: '搜索与筛选非国服曲库'),
      '国服更新对照': const ButtonItem(
          icon: Icons.flag_rounded,
          title: '国服更新对照',
          subtitle: '看日服已上、国服还没上的曲目'),
      '更新日历': const ButtonItem(
          icon: Icons.calendar_month_rounded,
          title: '更新日历',
          subtitle: '按日期查看国服每次更新的谱面'),
      '版本对照': const ButtonItem(
          icon: Icons.compare_arrows, title: '版本对照', subtitle: '按版本整理可游玩曲目'),
      '定数分布': const ButtonItem(
          icon: Icons.bar_chart, title: '定数分布', subtitle: '查看谱面定数分布'),
      '曲绘识别': const ButtonItem(
          icon: Icons.image_search, title: '曲绘识别', subtitle: '用相机或图片快速找歌'),
      '结算画面识别': const ButtonItem(
          icon: Icons.document_scanner,
          title: '结算画面识别',
          subtitle: '拍摄结算画面，自动识别成绩'),
      '收藏品查询': const ButtonItem(
          icon: Icons.collections_bookmark,
          title: '收藏品查询',
          subtitle: '查看头像、姓名框等收藏品'),
      '副屏搭配预览': const ButtonItem(
          icon: Icons.desktop_windows_outlined,
          title: '副屏搭配预览',
          subtitle: '自定义姓名框、头像、背景、旅行伙伴与乐曲搭配'),
      '主屏开场预览': const ButtonItem(
          icon: Icons.album_outlined,
          title: '主屏开场预览',
          subtitle: '模拟主屏 Track Start 圆形画面，支持多版本主题与成绩展示'),
      '成绩查询': const ButtonItem(
          icon: Icons.score, title: '成绩查询', subtitle: '浏览全部游玩记录与筛选结果'),
      '个性化成绩查询': const ButtonItem(
          icon: Icons.grading_rounded,
          title: '个性化成绩查询',
          subtitle: '按等级或谱师查看成绩'),
      '最近游玩': const ButtonItem(
          icon: Icons.history_rounded,
          title: '最近游玩',
          subtitle: '查看落雪最近 50 局游玩记录'),
      '成绩提升历史': const ButtonItem(
          icon: Icons.auto_graph_rounded,
          title: '成绩提升历史',
          subtitle: '按日回顾最佳成绩的变化与提升'),
      'Rating 历史': const ButtonItem(
          icon: Icons.timeline_rounded,
          title: 'Rating 历史',
          subtitle: '看 Rating 随时间的变化'),
      '成绩分析': const ButtonItem(
          icon: Icons.insights_rounded,
          title: '成绩分析',
          subtitle: '成绩全景 · B50 边缘巡检 · 弱项处方'),
      '好友对比': const ButtonItem(
          icon: Icons.people, title: '好友对比', subtitle: '看看你和好友的成绩差异'),
      'Best50': const ButtonItem(
          icon: Icons.leaderboard,
          title: 'Best50',
          subtitle: '查看当前 Best35 与 Best15'),
      '拟合 Best50': const ButtonItem(
          icon: Icons.analytics,
          title: '拟合 Best50',
          subtitle: '分析潜在 Rating 上限'),
      '个性化 Best50': const ButtonItem(
          icon: Icons.person_search_outlined,
          title: '个性化 Best50',
          subtitle: '按标签筛选 Best50'),
      '个性化拟合 Best50': const ButtonItem(
          icon: Icons.analytics_outlined,
          title: '个性化拟合 Best50',
          subtitle: '按标签查看拟合 Rating 上限'),
      '理想 Best50': const ButtonItem(
          icon: Icons.auto_fix_high_rounded,
          title: '理想 Best50',
          subtitle: '全员升一档后的 Best50 模拟'),
      '自定义 Best50': const ButtonItem(
          icon: Icons.edit_note_rounded,
          title: '自定义 Best50',
          subtitle: '手动填写 50 张成绩卡片'),
      'Rating 排行榜': const ButtonItem(
          icon: Icons.leaderboard,
          title: 'Rating 排行榜',
          subtitle: '查看玩家 Rating 排行'),
      '拟合总Rating排行榜': const ButtonItem(
          icon: Icons.auto_graph_rounded,
          title: '拟合总Rating排行榜',
          subtitle: '查看拟合总 Rating 与官方 Best50 差值'),
      '平均达成率排行榜': const ButtonItem(
          icon: Icons.percent, title: '平均达成率排行榜', subtitle: '按全量成绩的平均达成率排名'),
      '平均DX分数达成率排行榜': const ButtonItem(
          icon: Icons.score_outlined,
          title: '平均DX分数达成率排行榜',
          subtitle: '按全量成绩的平均DX得分达成率排名'),
      '特殊排行榜': const ButtonItem(
          icon: Icons.leaderboard_outlined,
          title: '特殊排行榜',
          subtitle: '发现有趣的玩家数据'),
      '牌子进度': const ButtonItem(
          icon: Icons.wysiwyg_rounded, title: '牌子进度', subtitle: '查看各版本与目标牌子'),
      '收藏品进度': const ButtonItem(
          icon: Icons.fact_check_outlined,
          title: '收藏品进度',
          subtitle: '查看带歌曲要求的收藏品达成进度'),
      '段位表': const ButtonItem(
          icon: Icons.arrow_circle_up, title: '段位表', subtitle: '挑战你的下一段位'),
      'KALEIDXSCOPE': const ButtonItem(
          icon: Icons.door_back_door,
          title: 'KALEIDXSCOPE',
          subtitle: '探索独特的舞萌玩法'),
      '单曲 Rating 计算': const ButtonItem(
          icon: Icons.calculate,
          title: '单曲 Rating 计算',
          subtitle: '根据达成率计算单首 rating'),
      '达成率计算': const ButtonItem(
          icon: Icons.percent, title: '达成率计算', subtitle: '根据判定详情算出达成率'),
      '达成率反推': const ButtonItem(
          icon: Icons.replay, title: '达成率反推', subtitle: '根据判定详情推出绝赞详情'),
      '每日推荐': const ButtonItem(
          icon: Icons.today, title: '每日推荐', subtitle: '今天打什么？交给推荐'),
      '随机乐曲': const ButtonItem(
          icon: Icons.shuffle, title: '随机乐曲', subtitle: '自定义数量随机抽取歌曲'),
      '出勤转盘': const ButtonItem(
          icon: Icons.casino_outlined, title: '出勤转盘', subtitle: '等分转盘决定本次出勤选项'),
      '乐曲漂流瓶': const ButtonItem(
          icon: Icons.sailing_rounded,
          title: '乐曲漂流瓶',
          subtitle: '投递喜欢的谱面与心情，打捞陌生玩家的推荐'),
      '吃分推荐': const ButtonItem(
          icon: Icons.rocket_launch_rounded,
          title: '吃分推荐',
          subtitle: '按 B50 净收益挑谱 · AWMC 提供算法支持'),
      '基于标签推荐': const ButtonItem(
          icon: Icons.label, title: '基于标签推荐', subtitle: '基于你的游玩谱面标签推荐曲目'),
      '基于目标 Rating 推荐': const ButtonItem(
          icon: Icons.trending_up,
          title: '基于目标 Rating 推荐',
          subtitle: '寻找适合上分的谱面'),
      '基于定数区间推荐': const ButtonItem(
          icon: Icons.tune, title: '基于定数区间推荐', subtitle: '按定数范围挑选谱面'),
      '收藏夹': const ButtonItem(
          icon: Icons.favorite, title: '收藏夹', subtitle: '管理你收藏的谱面'),
      '下次想玩': const ButtonItem(
          icon: Icons.queue_music, title: '下次想玩', subtitle: '排好下次出勤想玩的歌曲'),
      '全国音游地图': const ButtonItem(
          icon: Icons.map, title: '全国音游地图', subtitle: '看看附近有哪些机厅与音游'),
      '全球音游街机地图': const ButtonItem(
          icon: Icons.public,
          title: '全球音游街机地图',
          subtitle: '查看 NearCade 全球街机店铺'),
      '单人猜歌游戏设置': const ButtonItem(
          icon: Icons.tune_rounded,
          title: '单人猜歌游戏设置',
          subtitle: '管理共用规则和各模式设置'),
      '无提示猜歌': const ButtonItem(
          icon: Icons.gamepad, title: '无提示猜歌', subtitle: '凭记忆挑战曲库'),
      '根据别名猜歌': const ButtonItem(
          icon: Icons.gamepad, title: '根据别名猜歌', subtitle: '用别名挑战你的熟悉度'),
      '舞萌开字母': const ButtonItem(
          icon: Icons.gamepad, title: '舞萌开字母', subtitle: '看首字母猜歌'),
      '离线挑战': const ButtonItem(
          icon: Icons.quiz_outlined,
          title: '离线挑战',
          subtitle: '极限二选一 · 规则版 20 问'),
      '根据部分曲绘猜歌': const ButtonItem(
          icon: Icons.gamepad, title: '根据部分曲绘猜歌', subtitle: '看一小块曲绘猜出歌曲'),
      '根据模糊曲绘猜歌': const ButtonItem(
          icon: Icons.gamepad, title: '根据模糊曲绘猜歌', subtitle: '根据模糊化处理后的曲绘猜歌'),
      '像素曲绘猜歌': const ButtonItem(
          icon: Icons.grid_view_rounded,
          title: '像素曲绘猜歌',
          subtitle: '根据像素马赛克的色块与轮廓猜歌'),
      '曲绘快闪猜歌': const ButtonItem(
          icon: Icons.flash_on_outlined,
          title: '曲绘快闪猜歌',
          subtitle: '曲绘一闪而过，凭记忆猜歌'),
      '曲绘拼图猜歌': const ButtonItem(
          icon: Icons.grid_on_outlined,
          title: '曲绘拼图猜歌',
          subtitle: '曲绘碎块随时间逐步拼合显现'),
      '根据歌曲片段猜歌': const ButtonItem(
          icon: Icons.gamepad, title: '根据歌曲片段猜歌', subtitle: '截取音源片段猜歌'),
      '倒放音频猜歌': const ButtonItem(
          icon: Icons.fast_rewind_rounded,
          title: '倒放音频猜歌',
          subtitle: '听倒放歌曲片段猜歌'),
      '变速变调猜歌': const ButtonItem(
          icon: Icons.speed_rounded, title: '变速变调猜歌', subtitle: '根据变速变调的音频猜歌'),
      '谱面片段猜歌': const ButtonItem(
          icon: Icons.graphic_eq_outlined,
          title: '谱面片段猜歌',
          subtitle: '看一段无声谱面动画猜出歌曲'),
      '多人猜歌游戏': const ButtonItem(
          icon: Icons.gamepad, title: '多人猜歌游戏', subtitle: '和朋友一起猜舞萌曲库'),
      '随身听': const ButtonItem(
          icon: Icons.headphones, title: '随身听', subtitle: '后台播放舞萌曲库，带通知栏播放器'),
      '谱面风险分析': const ButtonItem(
          icon: Icons.radar_rounded, title: '谱面风险分析', subtitle: '离线检测蹭星与内屏风险'),
      '自定义谱面播放': const ButtonItem(
          icon: Icons.play_arrow, title: '自定义谱面播放', subtitle: '播放本地自定义谱面'),
      '账号注册引导': const ButtonItem(
          icon: Icons.person_add_alt_1_outlined,
          title: '账号注册引导',
          subtitle: '水鱼注册、落雪注册与 AWMC NET 档案创建引导'),
      '切换账号': const ButtonItem(
          icon: Icons.switch_account_outlined,
          title: '切换账号',
          subtitle: '切换数据源与玩家信息，使用本地缓存'),
      '绑定与授权管理': const ButtonItem(
          icon: Icons.admin_panel_settings_outlined,
          title: '绑定与授权管理',
          subtitle: '登录、授权与绑定各数据源账号'),
      '同步成绩到水鱼': const ButtonItem(
          icon: Icons.qr_code_scanner,
          title: '同步成绩到水鱼',
          subtitle: '扫码抓取并同步最新成绩'),
      '同步成绩到落雪': const ButtonItem(
          icon: Icons.cloud_sync, title: '同步成绩到落雪', subtitle: '将本地成绩同步到落雪咖啡屋'),
      '同步成绩到 AWMC NET': const ButtonItem(
          icon: Icons.cloud_upload_outlined,
          title: '同步成绩到 AWMC NET',
          subtitle: '用机台二维码导入成绩到 AWMC NET'),
      '同步成绩到多端': const ButtonItem(
          icon: Icons.devices_other_outlined,
          title: '同步成绩到多端',
          subtitle: '一份成绩同步到多个查分器'),
      '自动同步': const ButtonItem(
          icon: Icons.schedule_outlined,
          title: '自动同步',
          subtitle: '每天北京时间 0 点和 12 点自动快速同步'),
      '拉取成绩并更新数据': const ButtonItem(
          icon: Icons.file_upload_sharp,
          title: '拉取成绩并更新数据',
          subtitle: '拉取所选账号的成绩并重算 Best50，同时更新曲目、定数与标签'),
      '刷新机台游玩次数': const ButtonItem(
          icon: Icons.numbers_outlined,
          title: '刷新机台游玩次数',
          subtitle: '单独读取当前账号的 PC 数；不会附带同步成绩'),
      cabinetAppearanceTitle: const ButtonItem(
          icon: Icons.checkroom_outlined,
          title: cabinetAppearanceTitle,
          subtitle: cabinetAppearanceSubtitle),
      '官方赛事与活动': const ButtonItem(
          icon: Icons.emoji_events_outlined,
          title: '官方赛事与活动',
          subtitle: '赛事成绩 · 游戏内排行榜 · 游戏活动'),
      '跨分类资源搜索': const ButtonItem(
          icon: Icons.manage_search_rounded,
          title: '跨分类资源搜索',
          subtitle: '按名称搜索 AWMC 资源'),
      'AWMC 网关状态': const ButtonItem(
          icon: Icons.monitor_heart_outlined,
          title: 'AWMC 网关状态',
          subtitle: '连接状态 · DX 2027 功能 · 全站失败率'),
      '社团与 Festa': const ButtonItem(
          icon: Icons.groups_outlined,
          title: '社团与 Festa',
          subtitle: '成员积分 · 上月排名 · 活动战况'),
      '机台足迹与道具': const ButtonItem(
          icon: Icons.point_of_sale_outlined,
          title: '机台足迹与道具',
          subtitle: '游玩地区 · 已拥有道具'),
      '数据备份': const ButtonItem(
          icon: Icons.backup, title: '数据备份', subtitle: '导入或导出本地数据'),
      '删除账号': const ButtonItem(
          icon: Icons.delete_forever_outlined,
          title: '删除账号',
          subtitle: '删除本机账号、成绩缓存与服务端评论/评分'),
      '缓存管理': const ButtonItem(
          icon: Icons.storage_outlined,
          title: '缓存管理',
          subtitle: '查看并清理音源、PV、maidata 缓存'),
      '系统设置': const ButtonItem(
          icon: Icons.dark_mode, title: '系统设置', subtitle: '调整主题、背景图、交互与同步选项'),
      '加载语录管理': const ButtonItem(
          icon: Icons.format_quote, title: '加载语录管理', subtitle: '选择加载时展示的语录'),
      '服务器状态': const ButtonItem(
          icon: Icons.network_check, title: '服务器状态', subtitle: '查看舞萌服务状态'),
      '打印日志': const ButtonItem(
          icon: Icons.receipt_long_outlined,
          title: '打印日志',
          subtitle: '导出最近运行日志，方便排查问题'),
      '最近评论': const ButtonItem(
          icon: Icons.comment, title: '最近评论', subtitle: '查看社区最近评论'),
      '最近评分': const ButtonItem(
          icon: Icons.star, title: '最近评分', subtitle: '查看社区最近评分'),
      '检查更新': const ButtonItem(
          icon: Icons.update, title: '检查更新', subtitle: '检查应用是否有新版本'),
      '公告中心': const ButtonItem(
          icon: Icons.campaign_outlined, title: '公告中心', subtitle: '查看服务公告与项目动态'),
      '关于 APP': const ButtonItem(
          icon: Icons.info_outline, title: '关于 APP', subtitle: '了解项目与版本信息'),
      '访问官方网站': const ButtonItem(
          icon: Icons.public,
          title: '访问官方网站',
          subtitle: '前往 chiffonmai.cloud 查看项目主页'),
      '查看友情链接': const ButtonItem(
        icon: Icons.link,
        title: '查看友情链接',
        subtitle: '发现同好项目',
      ),
      '问题反馈': const ButtonItem(
          icon: Icons.feedback_outlined,
          title: '问题反馈',
          subtitle: '上报问题、功能许愿与查看实时处理进度'),
      '加入 QQ 群': const ButtonItem(
          icon: Icons.groups_outlined, title: '加入 QQ 群', subtitle: '一键跳转官方交流群'),
      '问卷调查': const ButtonItem(
          icon: Icons.poll_outlined,
          title: '问卷调查',
          subtitle: '助力 ChiffonMai 更上一层楼'),
      '支持开发者': const ButtonItem(
          icon: Icons.volunteer_activism, title: '支持开发者', subtitle: '支持项目持续更新'),
    };
    return [
      for (final category in sections.entries)
        ButtonCategory(
          name: category.key,
          icon: switch (category.key) {
            '曲库' => Icons.library_music_rounded,
            '成绩' => Icons.analytics_rounded,
            '出勤' => Icons.explore_rounded,
            '休闲' => Icons.sports_esports_rounded,
            '我的' => Icons.person_rounded,
            _ => Icons.apps_rounded,
          },
          items: [
            for (final section in category.value)
              for (final title in section.titles) items[title]!,
          ],
        ),
    ];
  }
}
