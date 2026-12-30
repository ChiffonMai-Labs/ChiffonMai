import 'package:flutter/material.dart';

import '../../constant/AppLinks.dart';
import '../../entity/Home/FeatureModels.dart';
import '../../l10n/FeatureLocalizations.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../manager/AppUpdate/LZYCheckUpdateManager.dart';
import '../../service/GuessChartGame/GuessAudioService.dart';
import '../../service/RankingList/AvgRankingListService.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../utils/FeatureRegistry.dart';
import '../../widgets/ErrorMessageDialog.dart';
import '../../widgets/RefreshDataDialog.dart' show launchUrlFallback;
import '../../widgets/SyncScoreDialogs.dart';
import '../About/AboutAppPage.dart';
import '../About/AnnouncementsPage.dart';
import '../About/FriendLinksPage.dart';
import '../About/SupportDeveloperPage.dart';
import '../Account/DeleteAccountPage.dart';
import '../Attendance/AttendanceWheelPage.dart';
import '../Attendance/FavoriteFolderPage.dart';
import '../Attendance/GlobalArcadeMapPage.dart';
import '../Attendance/NextPlayQueuePage.dart';
import '../Awmc/AwmcCabinetPage.dart';
import '../Awmc/AwmcCommunityPage.dart';
import '../Awmc/AwmcOfficialPage.dart';
import '../Best50/Best50Page.dart';
import '../Best50/CustomBest50Page.dart';
import '../Best50/DiffBest50Page.dart';
import '../Best50/IdealBest50Page.dart';
import '../Best50/PersonalizedBest50Page.dart';
import '../Best50/PersonalizedDiffBest50Page.dart';
import '../Calculator/AchievementFullReverseCalculatorPage.dart';
import '../Calculator/AchievementRateCalculatorPage.dart';
import '../Calculator/SingleRatingCalculatorPage.dart';
import '../ChartPlay/PersonalizedChartPlayConfigure.dart';
import '../ChartPlay/SlideRiskPage.dart';
import '../Collection/CollectionProgressPage.dart';
import '../Collection/CollectionSearchPage.dart';
import '../Collection/SubMonitorPreviewPage.dart';
import '../Collection/TrackStartPreviewPage.dart';
import '../Community/IssuesBoardPage.dart';
import '../Community/RecentCommentsPage.dart';
import '../Community/RecentRatingsPage.dart';
import '../Community/SongBottlePage.dart';
import '../Community/SurveysHubPage.dart';
import '../GuessChartGame/GuessChartByAliaPage.dart';
import '../GuessChartGame/GuessChartByBlurredCoverPage.dart';
import '../GuessChartGame/GuessChartByChartPeekPage.dart';
import '../GuessChartGame/GuessChartByCoverPage.dart';
import '../GuessChartGame/GuessChartByFlashCoverPage.dart';
import '../GuessChartGame/GuessChartByInfoPage.dart';
import '../GuessChartGame/GuessChartBySongExcerptPage.dart';
import '../GuessChartGame/GuessChartByTileRevealPage.dart';
import '../GuessChartGame/GuessGameSettingsPage.dart';
import '../GuessChartGame/GuessSongByOpenLettersPage.dart';
import '../GuessChartGame/LocalSongQuizPage.dart';
import '../History/RatingHistoryPage.dart';
import '../History/RecentPlayPage.dart';
import '../History/ScoreImprovementHistoryPage.dart';
import '../KaleidXScope/KaleidXScopeSelectPage.dart';
import '../Library/CustomTagsPage.dart';
import '../Library/DifficultyDistributionPage.dart';
import '../Library/SongSearchPage.dart';
import '../Library/UnionUpdateComparePage.dart';
import '../Library/UpdateCalendarPage.dart';
import '../Library/VersionViewPage.dart';
import '../Multiplayer/MultiplayerLobbyPage.dart';
import '../Portable/PortablePlayerPage.dart';
import '../RankTable/RankTablePage.dart';
import '../RankingList/AvgScoreRankingListPage.dart';
import '../RankingList/FittedRatingRankingListPage.dart';
import '../RankingList/RatingRankListPage.dart';
import '../RankingList/SpecialRankingListPage.dart';
import '../Recognition/CoverRecognitionPage.dart';
import '../Recognition/ScoreOcrPage.dart';
import '../Recommend/DailyRecommendPage.dart';
import '../Recommend/DsRangeRecommendPage.dart';
import '../Recommend/GainRecommendPage.dart';
import '../Recommend/RandomChartPage.dart';
import '../Recommend/RatingRecommendPage.dart';
import '../Recommend/RecommendByTagsPage.dart';
import '../Score/FriendComparePage.dart';
import '../Score/PaiziProgressPage.dart';
import '../Score/PersonalizedScorePage.dart';
import '../Score/ScoreInsightsPage.dart';
import '../Score/UserScoreSearchPage.dart';
import '../System/DataBackupPage.dart';
import '../System/LoadingTipsPage.dart';
import '../System/MaimaiServerStatusPage.dart';

/// 首页路由宿主回调，承载少量依赖首页状态的弹窗与系统动作。
class HomeFeatureRouteHost {
  final bool Function() isAnyBusy;
  final SyncCallbacks syncCallbacks;
  final Future<void> Function() onShowAccountSwitch;
  final Future<void> Function(ButtonItem item) onSystemFeatureTap;
  final Future<void> Function() onOpenRefreshData;
  final VoidCallback onShowThemeDialog;
  final Future<void> Function() onShowRegistrationGuide;
  final Future<void> Function() onLogoutDivingFish;
  final Future<void> Function() onRefreshMaidata;
  final VoidCallback onAfterIssuesReturn;

  const HomeFeatureRouteHost({
    required this.isAnyBusy,
    required this.syncCallbacks,
    required this.onShowAccountSwitch,
    required this.onSystemFeatureTap,
    required this.onOpenRefreshData,
    required this.onShowThemeDialog,
    required this.onShowRegistrationGuide,
    required this.onLogoutDivingFish,
    required this.onRefreshMaidata,
    required this.onAfterIssuesReturn,
  });
}

/// 基于强类型 [FeatureId] 的首页统一路由表。
///
/// 使用 Dart 3 穷举 `switch` 覆盖全部枚举成员，避免改名或多语言导致漏跳。
class HomeFeatureRouter {
  HomeFeatureRouter._();

  static Future<void> open(
    BuildContext context, {
    required ButtonItem item,
    required HomeFeatureRouteHost host,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (host.isAnyBusy() &&
        FeatureRegistry.taskRestrictedFeatures.contains(item.title)) {
      return;
    }
    debugPrint('点击了：${item.title}');
    final featureId = FeatureRegistry.idForTitle(item.title);
    if (featureId == null) {
      debugPrint('[HomeFeatureRouter] 未注册的功能标题: ${item.title}');
      return;
    }

    Future<void> pushPage(Widget page) {
      return Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page),
      );
    }

    switch (featureId) {
      // 曲库
      case FeatureId.songSearch:
        await pushPage(const SongSearchPage(extraOnly: false));
      case FeatureId.extraSongSearch:
        await pushPage(const SongSearchPage(extraOnly: true));
      case FeatureId.customTags:
        await pushPage(const CustomTagsPage());
      case FeatureId.updateCalendar:
        await pushPage(const UpdateCalendarPage());
      case FeatureId.collectionSearch:
        await pushPage(const CollectionSearchPage());
      case FeatureId.subMonitorPreview:
        await pushPage(const SubMonitorPreviewPage());
      case FeatureId.trackStartPreview:
        await pushPage(const TrackStartPreviewPage());
      case FeatureId.unionUpdateCompare:
        await pushPage(const UnionUpdateComparePage());
      case FeatureId.versionView:
        await pushPage(const VersionView());
      case FeatureId.difficultyDistribution:
        await pushPage(const DifficultyDistributionPage());
      case FeatureId.coverRecognition:
        await pushPage(const CoverRecognitionPage());
      case FeatureId.scoreOcr:
        await pushPage(const ScoreOcrPage());

      // 成绩
      case FeatureId.userScoreSearch:
        await pushPage(const UserScoreSearchPage());
      case FeatureId.personalizedScore:
        await pushPage(const PersonalizedScorePage());
      case FeatureId.recentPlay:
        await pushPage(const RecentPlayPage());
      case FeatureId.scoreImprovementHistory:
        await pushPage(const ScoreImprovementHistoryPage());
      case FeatureId.ratingHistory:
        await pushPage(const RatingHistoryPage());
      case FeatureId.scoreInsights:
        await pushPage(const ScoreInsightsPage());
      case FeatureId.friendCompare:
        await pushPage(const FriendComparePage());
      case FeatureId.best50:
        await pushPage(const B50Page());
      case FeatureId.diffBest50:
        await pushPage(const DiffBest50Page());
      case FeatureId.personalizedBest50:
        await pushPage(const PersonalizedBest50Page());
      case FeatureId.personalizedDiffBest50:
        await pushPage(const PersonalizedDiffBest50Page());
      case FeatureId.idealBest50:
        await pushPage(const IdealBest50Page());
      case FeatureId.customBest50:
        await pushPage(const CustomBest50Page());
      case FeatureId.ratingRankList:
        await pushPage(const RatingRankListPage());
      case FeatureId.fittedRatingRankList:
        await pushPage(const FittedRatingRankingListPage());
      case FeatureId.avgAchievementRankList:
        await pushPage(
          const AvgScoreRankingListPage(initialMetric: AvgMetric.achievement),
        );
      case FeatureId.avgDxScoreRankList:
        await pushPage(
          const AvgScoreRankingListPage(initialMetric: AvgMetric.dx),
        );
      case FeatureId.specialRankList:
        await pushPage(const SpecialRankingListPage());
      case FeatureId.paiziProgress:
        await pushPage(const PaiziProgressPage());
      case FeatureId.collectionProgress:
        await pushPage(const CollectionProgressPage());
      case FeatureId.rankTable:
        await pushPage(const RankListPage());
      case FeatureId.kaleidXScope:
        await pushPage(const KaleidXScopeSelectPage());
      case FeatureId.singleRatingCalculator:
        await pushPage(const SingleRatingCalculator());
      case FeatureId.achievementRateCalculator:
        await pushPage(const AchievementRateCalculator());
      case FeatureId.achievementReverseCalculator:
        await pushPage(const AchievementFullReverseCalculator());

      // 出勤
      case FeatureId.favoriteFolders:
        await pushPage(const FavoriteFolderPage());
      case FeatureId.nextPlayQueue:
        await pushPage(const NextPlayQueuePage());
      case FeatureId.dailyRecommend:
        await pushPage(const DailyRecommendPage());
      case FeatureId.gainRecommend:
        await pushPage(const GainRecommendPage());
      case FeatureId.randomChart:
        await pushPage(const RandomChartPage());
      case FeatureId.attendanceWheel:
        await pushPage(const AttendanceWheelPage());
      case FeatureId.songBottle:
        await pushPage(const SongBottlePage());
      case FeatureId.recommendByTags:
        await pushPage(const RecommendByTags());
      case FeatureId.ratingRecommend:
        await pushPage(const RatingRecommendPage());
      case FeatureId.dsRangeRecommend:
        await pushPage(const DsRangeRecommendPage());
      case FeatureId.chinaArcadeMap:
        await _openExternal(
          context,
          'https://map.bemanicn.com/',
          logLabel: '打开全国音游地图失败',
        );
      case FeatureId.globalArcadeMap:
        await pushPage(const GlobalArcadeMapPage());

      // 休闲
      case FeatureId.portablePlayer:
        await pushPage(const PortablePlayerPage());
      case FeatureId.customChartPlay:
        await pushPage(const PersonalizedChartPlayConfigure());
      case FeatureId.slideRisk:
        await pushPage(const SlideRiskLibrary());
      case FeatureId.guessGameSettings:
        await pushPage(const GuessGameSettingsPage());
      case FeatureId.guessByInfo:
        await pushPage(const GuessChartByInfoPage());
      case FeatureId.guessByAlias:
        await pushPage(const GuessChartByAliaPage());
      case FeatureId.guessByOpenLetters:
        await pushPage(const GuessSongByOpenLettersPage());
      case FeatureId.localSongQuiz:
        await pushPage(const LocalSongQuizPage());
      case FeatureId.guessByPartialCover:
        await pushPage(const GuessChartByCoverPage());
      case FeatureId.guessByPixelCover:
        await pushPage(const GuessChartByBlurredCoverPage(pixelated: true));
      case FeatureId.guessByBlurredCover:
        await pushPage(const GuessChartByBlurredCoverPage());
      case FeatureId.guessByFlashCover:
        await pushPage(const GuessChartByFlashCoverPage());
      case FeatureId.guessByTileReveal:
        await pushPage(const GuessChartByTileRevealPage());
      case FeatureId.guessBySongExcerpt:
        await pushPage(const GuessChartBySongExcerptPage());
      case FeatureId.guessByReverseAudio:
        await pushPage(
          const GuessChartBySongExcerptPage(mode: GuessAudioMode.reverseAudio),
        );
      case FeatureId.guessByPitchAudio:
        await pushPage(
          const GuessChartBySongExcerptPage(mode: GuessAudioMode.pitchAudio),
        );
      case FeatureId.guessByChartPeek:
        await pushPage(const GuessChartByChartPeekPage());
      case FeatureId.multiplayerGame:
        await pushPage(const MultiplayerLobbyPage());

      // 我的
      case FeatureId.accountRegistrationGuide:
        await host.onShowRegistrationGuide();
      case FeatureId.switchAccount:
        await host.onShowAccountSwitch();
      case FeatureId.deleteAccount:
        await pushPage(const DeleteAccountPage());
      case FeatureId.accountBindings:
      case FeatureId.autoSync:
      case FeatureId.exportLogs:
      case FeatureId.cacheManagement:
      case FeatureId.refreshPlayCount:
      case FeatureId.cabinetAppearance:
      case FeatureId.syncToDivingFish:
      case FeatureId.syncToLuoXue:
      case FeatureId.syncToAwmcNet:
      case FeatureId.syncToMulti:
        await host.onSystemFeatureTap(item);
      case FeatureId.refreshData:
        await host.onOpenRefreshData();
      case FeatureId.awmcOfficial:
        await pushPage(const AwmcOfficialPage());
      case FeatureId.awmcResourceSearch:
        await pushPage(const AwmcOfficialPage.search());
      case FeatureId.awmcGatewayStatus:
        await pushPage(const AwmcStatusPage());
      case FeatureId.awmcCommunity:
        await pushPage(const AwmcCommunityPage());
      case FeatureId.awmcCabinet:
        await pushPage(const AwmcCabinetPage());
      case FeatureId.settings:
        host.onShowThemeDialog();
      case FeatureId.dataBackup:
        await pushPage(const DataBackupPage());
      case FeatureId.loadingTips:
        await pushPage(const LoadingTipsPage());
      case FeatureId.serverStatus:
        await pushPage(const MaimaiServerStatusPage());
      case FeatureId.recentComments:
        await pushPage(const RecentCommentsPage());
      case FeatureId.recentRatings:
        await pushPage(const RecentRatingsPage());
      case FeatureId.checkUpdate:
        await _checkUpdate(context);
      case FeatureId.announcements:
        await pushPage(const AnnouncementsPage());
      case FeatureId.aboutApp:
        await pushPage(const AboutAppPage());
      case FeatureId.officialSite:
        await _openExternal(
          context,
          AppLinks.officialSite,
          logLabel: '打开官网失败',
          message: context.l10n.flowCouldNotOpenABrowserWebsiteLink(
            AppLinks.officialSite,
          ),
        );
      case FeatureId.friendLinks:
        await pushPage(const FriendLinksPage());
      case FeatureId.issuesBoard:
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const IssuesBoardPage()),
        ).then((_) => host.onAfterIssuesReturn());
      case FeatureId.qqGroup:
        await _openExternal(
          context,
          AppLinks.qqGroupJoinUrl,
          logLabel: '跳转 QQ 群失败',
          copyText: AppLinks.qqGroupNumber,
          message: context.l10n.flowCouldNotOpenQQGroupIDP0(
            AppLinks.qqGroupNumber,
          ),
        );
      case FeatureId.surveys:
        await pushPage(const SurveysHubPage());
      case FeatureId.supportDeveloper:
        if (!FeatureRegistry.allowsExternalSupport) return;
        await pushPage(const SupportDeveloperPage());

      // 历史/动态兼容入口
      case FeatureId.refreshMaidata:
        await host.onRefreshMaidata();
      case FeatureId.divingFishLogin:
        await SyncScoreDialogs.showDivingFishLoginDialog(
          context,
          host.syncCallbacks,
        );
      case FeatureId.divingFishLogout:
        await host.onLogoutDivingFish();
    }
  }

  static Future<void> _openExternal(
    BuildContext context,
    String rawUrl, {
    required String logLabel,
    String? copyText,
    String? message,
  }) async {
    final uri = Uri.parse(rawUrl);
    try {
      if (await ExternalLaunchUtil.open(uri)) {
        return;
      }
    } catch (e) {
      debugPrint('$logLabel: $e');
    }
    if (!context.mounted) return;
    launchUrlFallback(
      uri.toString(),
      context,
      copyText: copyText,
      message: message,
    );
  }

  static Future<void> _checkUpdate(BuildContext context) async {
    final updateManager = LZYCheckUpdateManager();
    if (LZYCheckUpdateManager.usesAppStore) {
      await updateManager.showUpdateDialog(context, force: true);
      return;
    }
    try {
      await updateManager.showUpdateDialog(context, force: true);
    } catch (e, stack) {
      if (!context.mounted) return;
      await showErrorMessageDialog(
        context,
        title: context.featureText('检查更新失败'),
        error: e,
        stack: stack,
        stage: '检查应用更新',
      );
    }
  }
}
