import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('zh'),
    Locale('en'),
    Locale('ja'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
  ];

  /// No description provided for @qqPlayerMerge.
  ///
  /// In zh, this message translates to:
  /// **'将机台玩家「{arcade}」关联到已有档案「{archive}」。确认两者都是你的成绩后再导入。'**
  String qqPlayerMerge(String archive, String arcade);

  /// No description provided for @qqPlayerScoreCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条成绩'**
  String qqPlayerScoreCount(int count);

  /// No description provided for @qqPlayerResend.
  ///
  /// In zh, this message translates to:
  /// **'重新发送验证码'**
  String get qqPlayerResend;

  /// No description provided for @qqPlayerConnect.
  ///
  /// In zh, this message translates to:
  /// **'连接我的舞萌'**
  String get qqPlayerConnect;

  /// No description provided for @qqPlayerIntro.
  ///
  /// In zh, this message translates to:
  /// **'通过 AWMC 论坛（bbs.wmc.pub）OAuth 2.0 授权绑定账号。已有成绩可直接查看 Best 50，首次连接可扫码导入。'**
  String get qqPlayerIntro;

  /// No description provided for @qqPlayerLibrary.
  ///
  /// In zh, this message translates to:
  /// **'浏览曲库'**
  String get qqPlayerLibrary;

  /// No description provided for @qqPlayerBest.
  ///
  /// In zh, this message translates to:
  /// **'查看 Best50'**
  String get qqPlayerBest;

  /// No description provided for @qqPlayerSend.
  ///
  /// In zh, this message translates to:
  /// **'前往 AWMC 论坛授权'**
  String get qqPlayerSend;

  /// No description provided for @qqPlayerCode.
  ///
  /// In zh, this message translates to:
  /// **'邮箱验证码'**
  String get qqPlayerCode;

  /// No description provided for @qqPlayerVerified.
  ///
  /// In zh, this message translates to:
  /// **'读取我的成绩'**
  String get qqPlayerVerified;

  /// No description provided for @qqPlayerSwitch.
  ///
  /// In zh, this message translates to:
  /// **'切换授权账号'**
  String get qqPlayerSwitch;

  /// No description provided for @qqPlayerImport.
  ///
  /// In zh, this message translates to:
  /// **'从舞萌二维码导入'**
  String get qqPlayerImport;

  /// No description provided for @qqPlayerPreview.
  ///
  /// In zh, this message translates to:
  /// **'读取机台昵称'**
  String get qqPlayerPreview;

  /// No description provided for @qqPlayerConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认导入成绩'**
  String get qqPlayerConfirm;

  /// No description provided for @qqPlayerQrHelp.
  ///
  /// In zh, this message translates to:
  /// **'打开微信「舞萌DX／中二节奏」的玩家二维码，保存图片后从相册选择。'**
  String get qqPlayerQrHelp;

  /// No description provided for @qqPlayerBusy.
  ///
  /// In zh, this message translates to:
  /// **'正在处理，请稍候…'**
  String get qqPlayerBusy;

  /// No description provided for @qqPlayerOffline.
  ///
  /// In zh, this message translates to:
  /// **'连接服务暂不可用，请稍后重试。'**
  String get qqPlayerOffline;

  /// No description provided for @qqPlayerInvalid.
  ///
  /// In zh, this message translates to:
  /// **'验证码有误或已过期。'**
  String get qqPlayerInvalid;

  /// No description provided for @qqPlayerLimited.
  ///
  /// In zh, this message translates to:
  /// **'操作过于频繁，请稍后重试。'**
  String get qqPlayerLimited;

  /// No description provided for @qqPlayerExpired.
  ///
  /// In zh, this message translates to:
  /// **'授权已过期，请重新通过 AWMC 论坛授权。'**
  String get qqPlayerExpired;

  /// No description provided for @qqPlayerOAuthWaiting.
  ///
  /// In zh, this message translates to:
  /// **'正在等待 AWMC 论坛授权完成…完成授权后返回本应用即可自动继续。'**
  String get qqPlayerOAuthWaiting;

  /// No description provided for @qqPlayerOAuthReopen.
  ///
  /// In zh, this message translates to:
  /// **'重新打开授权页面'**
  String get qqPlayerOAuthReopen;

  /// No description provided for @qqPlayerOAuthCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消本次授权'**
  String get qqPlayerOAuthCancel;

  /// No description provided for @qqPlayerQrError.
  ///
  /// In zh, this message translates to:
  /// **'二维码读取失败，请使用新的舞萌二维码。'**
  String get qqPlayerQrError;

  /// No description provided for @qqPlayerConflict.
  ///
  /// In zh, this message translates to:
  /// **'这张二维码属于另一个机台账号，已保留原档案。'**
  String get qqPlayerConflict;

  /// No description provided for @qqPlayerEmpty.
  ///
  /// In zh, this message translates to:
  /// **'尚未读到可导入的游玩成绩。'**
  String get qqPlayerEmpty;

  /// No description provided for @qqPlayerTicket.
  ///
  /// In zh, this message translates to:
  /// **'导入预览已过期，请重新读取二维码。'**
  String get qqPlayerTicket;

  /// No description provided for @qqPlayerConsent.
  ///
  /// In zh, this message translates to:
  /// **'先阅读并确认以下协议，即可浏览曲库或连接舞萌。'**
  String get qqPlayerConsent;

  /// No description provided for @autoUpdateSuccessTitle.
  ///
  /// In zh, this message translates to:
  /// **'自动更新成功'**
  String get autoUpdateSuccessTitle;

  /// No description provided for @autoUpdateSuccessBody.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 已在后台完成更新，可以继续使用啦。'**
  String get autoUpdateSuccessBody;

  /// No description provided for @autoUpdateChangesTitle.
  ///
  /// In zh, this message translates to:
  /// **'本次更新内容'**
  String get autoUpdateChangesTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统设置'**
  String get settingsTitle;

  /// No description provided for @appearance.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get appearance;

  /// No description provided for @interaction.
  ///
  /// In zh, this message translates to:
  /// **'交互'**
  String get interaction;

  /// No description provided for @effects.
  ///
  /// In zh, this message translates to:
  /// **'特效'**
  String get effects;

  /// No description provided for @other.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get other;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get language;

  /// No description provided for @followSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get followSystem;

  /// No description provided for @languageDescription.
  ///
  /// In zh, this message translates to:
  /// **'界面、提示与系统通知均已支持多语言；歌曲资料、服务端原文和用户内容保持原文。切换后立即生效。'**
  String get languageDescription;

  /// No description provided for @languageSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'语言偏好未能保存。请检查剩余空间，再选择一次语言。'**
  String get languageSaveFailed;

  /// No description provided for @homeSearchScope.
  ///
  /// In zh, this message translates to:
  /// **'首页搜索范围'**
  String get homeSearchScope;

  /// No description provided for @searchFeatures.
  ///
  /// In zh, this message translates to:
  /// **'功能'**
  String get searchFeatures;

  /// No description provided for @searchSongs.
  ///
  /// In zh, this message translates to:
  /// **'歌曲'**
  String get searchSongs;

  /// No description provided for @searchBoth.
  ///
  /// In zh, this message translates to:
  /// **'功能+歌曲'**
  String get searchBoth;

  /// No description provided for @searchMode.
  ///
  /// In zh, this message translates to:
  /// **'搜索方式'**
  String get searchMode;

  /// No description provided for @searchInline.
  ///
  /// In zh, this message translates to:
  /// **'原位输入'**
  String get searchInline;

  /// No description provided for @searchOverlay.
  ///
  /// In zh, this message translates to:
  /// **'展开搜索'**
  String get searchOverlay;

  /// No description provided for @searchOverlayHint.
  ///
  /// In zh, this message translates to:
  /// **'首页功能和歌曲搜索使用展开搜索界面（当前默认）'**
  String get searchOverlayHint;

  /// No description provided for @searchInlineHint.
  ///
  /// In zh, this message translates to:
  /// **'直接在原搜索框输入，歌曲搜索历史显示在搜索框下方'**
  String get searchInlineHint;

  /// No description provided for @showMatchInfo.
  ///
  /// In zh, this message translates to:
  /// **'显示匹配字段'**
  String get showMatchInfo;

  /// No description provided for @showMatchInfoHint.
  ///
  /// In zh, this message translates to:
  /// **'在歌曲搜索结果里显示命中的定数、BPM、标签等信息'**
  String get showMatchInfoHint;

  /// No description provided for @themeMode.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get themeMode;

  /// No description provided for @themeColor.
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get themeColor;

  /// No description provided for @backgroundImage.
  ///
  /// In zh, this message translates to:
  /// **'背景图'**
  String get backgroundImage;

  /// No description provided for @decorationImage.
  ///
  /// In zh, this message translates to:
  /// **'装饰图'**
  String get decorationImage;

  /// No description provided for @pureBlackBackgroundDisabled.
  ///
  /// In zh, this message translates to:
  /// **'纯黑模式下背景图与装饰图调节不可用'**
  String get pureBlackBackgroundDisabled;

  /// No description provided for @reading.
  ///
  /// In zh, this message translates to:
  /// **'读取中…'**
  String get reading;

  /// No description provided for @useSystemWallpaperColor.
  ///
  /// In zh, this message translates to:
  /// **'使用系统壁纸配色'**
  String get useSystemWallpaperColor;

  /// No description provided for @systemWallpaperHint.
  ///
  /// In zh, this message translates to:
  /// **'Android 12 及以上可用，点击后将当前系统配色应用为主题色。'**
  String get systemWallpaperHint;

  /// No description provided for @wallpaperColorUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'系统壁纸配色需要 Android 12 或更新版本'**
  String get wallpaperColorUnsupported;

  /// No description provided for @wallpaperColorApplied.
  ///
  /// In zh, this message translates to:
  /// **'已应用系统壁纸配色'**
  String get wallpaperColorApplied;

  /// No description provided for @wallpaperColorFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时读不到系统壁纸配色。可以先手动选择主题色，稍后再试。'**
  String get wallpaperColorFailed;

  /// No description provided for @wallpaperApplied.
  ///
  /// In zh, this message translates to:
  /// **'壁纸已设置'**
  String get wallpaperApplied;

  /// No description provided for @wallpaperAndThemeApplied.
  ///
  /// In zh, this message translates to:
  /// **'壁纸已设置，主题色已更新'**
  String get wallpaperAndThemeApplied;

  /// No description provided for @backgroundReset.
  ///
  /// In zh, this message translates to:
  /// **'已恢复默认背景'**
  String get backgroundReset;

  /// No description provided for @themeColorUpdated.
  ///
  /// In zh, this message translates to:
  /// **'主题色已更新'**
  String get themeColorUpdated;

  /// No description provided for @themeColorReset.
  ///
  /// In zh, this message translates to:
  /// **'已恢复默认主题色'**
  String get themeColorReset;

  /// No description provided for @navigationExperience.
  ///
  /// In zh, this message translates to:
  /// **'导航体验'**
  String get navigationExperience;

  /// No description provided for @searchInteraction.
  ///
  /// In zh, this message translates to:
  /// **'搜索框交互'**
  String get searchInteraction;

  /// No description provided for @confetti.
  ///
  /// In zh, this message translates to:
  /// **'纸屑特效'**
  String get confetti;

  /// No description provided for @appUpdate.
  ///
  /// In zh, this message translates to:
  /// **'应用更新'**
  String get appUpdate;

  /// No description provided for @featureGuide.
  ///
  /// In zh, this message translates to:
  /// **'功能引导'**
  String get featureGuide;

  /// No description provided for @featureGuideHint.
  ///
  /// In zh, this message translates to:
  /// **'想再看一遍各个功能在哪里，可以随时重新打开。'**
  String get featureGuideHint;

  /// No description provided for @reopenGuide.
  ///
  /// In zh, this message translates to:
  /// **'重新查看功能引导'**
  String get reopenGuide;

  /// No description provided for @preview.
  ///
  /// In zh, this message translates to:
  /// **'预览效果'**
  String get preview;

  /// No description provided for @primaryButton.
  ///
  /// In zh, this message translates to:
  /// **'主要按钮'**
  String get primaryButton;

  /// No description provided for @primaryColor.
  ///
  /// In zh, this message translates to:
  /// **'主色'**
  String get primaryColor;

  /// No description provided for @secondaryColor.
  ///
  /// In zh, this message translates to:
  /// **'辅助色'**
  String get secondaryColor;

  /// No description provided for @tertiaryColor.
  ///
  /// In zh, this message translates to:
  /// **'强调色'**
  String get tertiaryColor;

  /// No description provided for @surfaceColor.
  ///
  /// In zh, this message translates to:
  /// **'背景色'**
  String get surfaceColor;

  /// No description provided for @customColor.
  ///
  /// In zh, this message translates to:
  /// **'自定义颜色'**
  String get customColor;

  /// No description provided for @restoreDefaults.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get restoreDefaults;

  /// No description provided for @builtInBackground.
  ///
  /// In zh, this message translates to:
  /// **'当前：内置背景'**
  String get builtInBackground;

  /// No description provided for @customBackground.
  ///
  /// In zh, this message translates to:
  /// **'当前：自定义图片'**
  String get customBackground;

  /// No description provided for @processing.
  ///
  /// In zh, this message translates to:
  /// **'处理中…'**
  String get processing;

  /// No description provided for @chooseFromGallery.
  ///
  /// In zh, this message translates to:
  /// **'从相册选择'**
  String get chooseFromGallery;

  /// No description provided for @decorationOpacity.
  ///
  /// In zh, this message translates to:
  /// **'chiffon 装饰图透明度'**
  String get decorationOpacity;

  /// No description provided for @decorationOpacityHint.
  ///
  /// In zh, this message translates to:
  /// **'默认 40%。纯黑模式下自动隐藏；深浅模式共用同一透明度。'**
  String get decorationOpacityHint;

  /// No description provided for @hide.
  ///
  /// In zh, this message translates to:
  /// **'隐藏'**
  String get hide;

  /// No description provided for @favoriteExportExtension.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹导出后缀'**
  String get favoriteExportExtension;

  /// No description provided for @syncAndGateway.
  ///
  /// In zh, this message translates to:
  /// **'同步与服务连接'**
  String get syncAndGateway;

  /// No description provided for @gatewayTimeout.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 连接等待时间'**
  String get gatewayTimeout;

  /// No description provided for @gatewayTimeoutHint.
  ///
  /// In zh, this message translates to:
  /// **'线路1 同步前会先请求 GET /v1/health 探活；超过这个时间就取消同步。'**
  String get gatewayTimeoutHint;

  /// No description provided for @gatewayTimeoutDialogHint.
  ///
  /// In zh, this message translates to:
  /// **'线路 1 在同步前会先检查能否连接 AWMC。超过设定时间仍未收到回复，本次同步就不会开始。网络较慢时可适当延长等待时间。'**
  String get gatewayTimeoutDialogHint;

  /// No description provided for @enterIntegerSeconds.
  ///
  /// In zh, this message translates to:
  /// **'请输入整数秒数'**
  String get enterIntegerSeconds;

  /// No description provided for @timeout.
  ///
  /// In zh, this message translates to:
  /// **'超时时间'**
  String get timeout;

  /// No description provided for @secondsUnit.
  ///
  /// In zh, this message translates to:
  /// **'秒'**
  String get secondsUnit;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get confirm;

  /// No description provided for @backgroundOpacity.
  ///
  /// In zh, this message translates to:
  /// **'背景透明度'**
  String get backgroundOpacity;

  /// No description provided for @backgroundDarkHint.
  ///
  /// In zh, this message translates to:
  /// **'数值越高背景越暗，0% 为原始背景图'**
  String get backgroundDarkHint;

  /// No description provided for @backgroundLightHint.
  ///
  /// In zh, this message translates to:
  /// **'数值越高背景越淡，0% 为原始背景图'**
  String get backgroundLightHint;

  /// No description provided for @lightMode.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get lightMode;

  /// No description provided for @darkMode.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get darkMode;

  /// No description provided for @pureBlack.
  ///
  /// In zh, this message translates to:
  /// **'纯黑背景'**
  String get pureBlack;

  /// No description provided for @pureBlackHint.
  ///
  /// In zh, this message translates to:
  /// **'使用真正的纯黑背景，隐藏背景图'**
  String get pureBlackHint;

  /// No description provided for @navigationStyle.
  ///
  /// In zh, this message translates to:
  /// **'导航栏样式'**
  String get navigationStyle;

  /// No description provided for @navigationClassic.
  ///
  /// In zh, this message translates to:
  /// **'经典悬浮'**
  String get navigationClassic;

  /// No description provided for @navigationGlass.
  ///
  /// In zh, this message translates to:
  /// **'液态玻璃'**
  String get navigationGlass;

  /// No description provided for @navigationPill.
  ///
  /// In zh, this message translates to:
  /// **'伸缩胶囊'**
  String get navigationPill;

  /// No description provided for @navigationClassicHint.
  ///
  /// In zh, this message translates to:
  /// **'图标与文字上下排列，常驻显示全部分类名称'**
  String get navigationClassicHint;

  /// No description provided for @navigationGlassHint.
  ///
  /// In zh, this message translates to:
  /// **'通透的玻璃质感，选中项带柔和高光'**
  String get navigationGlassHint;

  /// No description provided for @navigationPillHint.
  ///
  /// In zh, this message translates to:
  /// **'选中项展开文字，其余项保留图标，切换时平滑伸缩'**
  String get navigationPillHint;

  /// No description provided for @navigationAnimation.
  ///
  /// In zh, this message translates to:
  /// **'导航栏切换动画'**
  String get navigationAnimation;

  /// No description provided for @navigationAnimationHint.
  ///
  /// In zh, this message translates to:
  /// **'切换主界面时使用淡入滑动过渡，并淡化图标状态'**
  String get navigationAnimationHint;

  /// No description provided for @swipeNavigation.
  ///
  /// In zh, this message translates to:
  /// **'左右滑动切换主界面'**
  String get swipeNavigation;

  /// No description provided for @swipeNavigationHint.
  ///
  /// In zh, this message translates to:
  /// **'在主界面内容区域左右滑动即可切换底部导航项'**
  String get swipeNavigationHint;

  /// No description provided for @immersiveStatusBar.
  ///
  /// In zh, this message translates to:
  /// **'沉浸式状态栏'**
  String get immersiveStatusBar;

  /// No description provided for @immersiveStatusBarHint.
  ///
  /// In zh, this message translates to:
  /// **'隐藏顶部时间、电量等状态信息，保留底部系统导航'**
  String get immersiveStatusBarHint;

  /// No description provided for @busyHint.
  ///
  /// In zh, this message translates to:
  /// **'任务进行中提示'**
  String get busyHint;

  /// No description provided for @busyHintDescription.
  ///
  /// In zh, this message translates to:
  /// **'同步、刷新等任务进行中时，在不可用入口下方用红字说明原因'**
  String get busyHintDescription;

  /// No description provided for @customHarmonyColor.
  ///
  /// In zh, this message translates to:
  /// **'自定义调和颜色'**
  String get customHarmonyColor;

  /// No description provided for @confettiHint.
  ///
  /// In zh, this message translates to:
  /// **'刷新数据或同步成绩成功后播放彩纸礼炮'**
  String get confettiHint;

  /// No description provided for @gravityEffect.
  ///
  /// In zh, this message translates to:
  /// **'重力效果'**
  String get gravityEffect;

  /// No description provided for @gravityEffectHint.
  ///
  /// In zh, this message translates to:
  /// **'纸屑沿弧线飘落，向上喷出的纸屑会回落'**
  String get gravityEffectHint;

  /// No description provided for @harmonyColor.
  ///
  /// In zh, this message translates to:
  /// **'调和颜色'**
  String get harmonyColor;

  /// No description provided for @harmonyLevel.
  ///
  /// In zh, this message translates to:
  /// **'调和等级'**
  String get harmonyLevel;

  /// No description provided for @harmonyHint.
  ///
  /// In zh, this message translates to:
  /// **'数值越高，彩纸颜色越接近调和颜色；0% 保留鲜艳的多彩效果'**
  String get harmonyHint;

  /// No description provided for @paperType.
  ///
  /// In zh, this message translates to:
  /// **'彩纸类型'**
  String get paperType;

  /// No description provided for @paperMixed.
  ///
  /// In zh, this message translates to:
  /// **'缤纷混彩'**
  String get paperMixed;

  /// No description provided for @paperSquare.
  ///
  /// In zh, this message translates to:
  /// **'方形纸片'**
  String get paperSquare;

  /// No description provided for @paperCircle.
  ///
  /// In zh, this message translates to:
  /// **'圆润纸片'**
  String get paperCircle;

  /// No description provided for @paperRibbon.
  ///
  /// In zh, this message translates to:
  /// **'轻盈彩带'**
  String get paperRibbon;

  /// No description provided for @burstPosition.
  ///
  /// In zh, this message translates to:
  /// **'播放位置'**
  String get burstPosition;

  /// No description provided for @burstTopBottom.
  ///
  /// In zh, this message translates to:
  /// **'上下星落'**
  String get burstTopBottom;

  /// No description provided for @burstLeftRight.
  ///
  /// In zh, this message translates to:
  /// **'左右流彩'**
  String get burstLeftRight;

  /// No description provided for @burstAllEdges.
  ///
  /// In zh, this message translates to:
  /// **'四方礼花'**
  String get burstAllEdges;

  /// No description provided for @previewNow.
  ///
  /// In zh, this message translates to:
  /// **'立即播放预览'**
  String get previewNow;

  /// No description provided for @defaultDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'歌曲详情默认难度'**
  String get defaultDifficulty;

  /// No description provided for @defaultDifficultyHint.
  ///
  /// In zh, this message translates to:
  /// **'打开歌曲时，若入口未指定难度且没有可用的难度记忆，则显示所选难度。'**
  String get defaultDifficultyHint;

  /// No description provided for @defaultDifficultyNote.
  ///
  /// In zh, this message translates to:
  /// **'首次使用默认为 MASTER。成绩、谱面等已指定难度的跳转保持原有难度。'**
  String get defaultDifficultyNote;

  /// No description provided for @songDifficultyMemory.
  ///
  /// In zh, this message translates to:
  /// **'记住歌曲详情难度'**
  String get songDifficultyMemory;

  /// No description provided for @songDifficultyMemoryHint.
  ///
  /// In zh, this message translates to:
  /// **'开启后，每首歌会记住离开详情时的难度。关闭后保留已有记录。'**
  String get songDifficultyMemoryHint;

  /// No description provided for @songDifficultyMemoryManage.
  ///
  /// In zh, this message translates to:
  /// **'管理难度记忆'**
  String get songDifficultyMemoryManage;

  /// No description provided for @songDifficultyMemoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有保存的难度记忆'**
  String get songDifficultyMemoryEmpty;

  /// No description provided for @songDifficultyMemoryClearSelected.
  ///
  /// In zh, this message translates to:
  /// **'清除所选'**
  String get songDifficultyMemoryClearSelected;

  /// No description provided for @songDifficultyMemoryClearAllConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定清除所有歌曲的难度记忆吗？'**
  String get songDifficultyMemoryClearAllConfirm;

  /// No description provided for @settingSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'设置未能保存。请检查剩余空间，重新打开设置核对。'**
  String get settingSaveFailed;

  /// No description provided for @autoInstall.
  ///
  /// In zh, this message translates to:
  /// **'自动安装更新'**
  String get autoInstall;

  /// No description provided for @experimental.
  ///
  /// In zh, this message translates to:
  /// **'测试性'**
  String get experimental;

  /// No description provided for @autoInstallHint.
  ///
  /// In zh, this message translates to:
  /// **'默认关闭，不会自动下载。仅对你主动选择的 App 内下载生效。安装包校验通过后：前台会先提示，确认后退到后台尝试安装；后台没有同步、刷新、导入导出或下载等任务持续 8 秒后自动尝试安装。任务开始或回到前台会重新计时。'**
  String get autoInstallHint;

  /// No description provided for @autoInstallNote.
  ///
  /// In zh, this message translates to:
  /// **'需要 Android 12 及以上，并允许此来源安装应用。正在播放音乐或通话时会等待，无需锁屏。实际执行仍可能受系统调度影响，部分系统需要手动确认；延迟或失败时可手动安装。安装会结束旧进程，下次打开即为新版；关闭开关不能撤回系统已开始执行的安装。'**
  String get autoInstallNote;

  /// No description provided for @autoInstallUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前系统不支持此测试功能，请手动安装更新。'**
  String get autoInstallUnsupported;

  /// No description provided for @allowInstallSource.
  ///
  /// In zh, this message translates to:
  /// **'允许此来源安装应用'**
  String get allowInstallSource;

  /// No description provided for @autoInstallSettingsError.
  ///
  /// In zh, this message translates to:
  /// **'无法应用自动安装设置，请重试或检查系统安装权限'**
  String get autoInstallSettingsError;

  /// No description provided for @reloadSettings.
  ///
  /// In zh, this message translates to:
  /// **'重新读取设置'**
  String get reloadSettings;

  /// No description provided for @hexFormatError.
  ///
  /// In zh, this message translates to:
  /// **'格式应为 #RRGGBB 或 #AARRGGBB'**
  String get hexFormatError;

  /// No description provided for @enterHexColor.
  ///
  /// In zh, this message translates to:
  /// **'输入十六进制颜色'**
  String get enterHexColor;

  /// No description provided for @hexColorHint.
  ///
  /// In zh, this message translates to:
  /// **'#RRGGBB 或 #AARRGGBB'**
  String get hexColorHint;

  /// No description provided for @hue.
  ///
  /// In zh, this message translates to:
  /// **'色相'**
  String get hue;

  /// No description provided for @colorPickerHint.
  ///
  /// In zh, this message translates to:
  /// **'拖动上方方块选色，或直接输入十六进制'**
  String get colorPickerHint;

  /// No description provided for @enterHex.
  ///
  /// In zh, this message translates to:
  /// **'输入十六进制'**
  String get enterHex;

  /// No description provided for @wallpaperCropHint.
  ///
  /// In zh, this message translates to:
  /// **'双指缩放、拖动，选择壁纸显示的范围'**
  String get wallpaperCropHint;

  /// No description provided for @wallpaperReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取这张图片，当前系统可能不支持它的格式'**
  String get wallpaperReadFailed;

  /// No description provided for @wallpaperCropFailed.
  ///
  /// In zh, this message translates to:
  /// **'裁剪失败。请换用已下载到手机的 JPG 或 PNG 图片再试。'**
  String get wallpaperCropFailed;

  /// No description provided for @setWallpaper.
  ///
  /// In zh, this message translates to:
  /// **'设为壁纸'**
  String get setWallpaper;

  /// No description provided for @picturePickFailed.
  ///
  /// In zh, this message translates to:
  /// **'选择图片失败：{error}'**
  String picturePickFailed(String error);

  /// No description provided for @exportDescription.
  ///
  /// In zh, this message translates to:
  /// **'导出收藏夹会生成 <名字>{extension} 文件，放在 Download/ChiffonMai/收藏夹/ 下，文件管理器可以直接找到。\n后缀已固定：自定义后缀会把常见格式的默认打开方式抢过来，所以不再开放。\n导入按文件内容识别、与后缀无关，以前用别的后缀导出的备份照样能导回来。'**
  String exportDescription(String extension);

  /// No description provided for @secondsValue.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒'**
  String secondsValue(int seconds);

  /// No description provided for @gatewayTimeoutSemantics.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 连接等待时间，当前 {seconds} 秒'**
  String gatewayTimeoutSemantics(int seconds);

  /// No description provided for @gatewayTimeoutSaved.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 连接等待时间已设为 {seconds} 秒'**
  String gatewayTimeoutSaved(int seconds);

  /// No description provided for @allowedSeconds.
  ///
  /// In zh, this message translates to:
  /// **'允许 {min}–{max} 秒'**
  String allowedSeconds(int min, int max);

  /// No description provided for @defaultSecondsHint.
  ///
  /// In zh, this message translates to:
  /// **'默认 {defaultSeconds} 秒，允许 {min}–{max} 秒'**
  String defaultSecondsHint(int defaultSeconds, int min, int max);

  /// No description provided for @foregroundUpdateTitle.
  ///
  /// In zh, this message translates to:
  /// **'更新已准备好'**
  String get foregroundUpdateTitle;

  /// No description provided for @foregroundUpdateBody.
  ///
  /// In zh, this message translates to:
  /// **'安装包已校验完成。选择“退出并更新”后，App 将退到后台并尝试安装。安装会关闭当前 App，请先保存操作；完成后请重新打开。'**
  String get foregroundUpdateBody;

  /// No description provided for @foregroundUpdateLaterHint.
  ///
  /// In zh, this message translates to:
  /// **'选择“稍后”可继续使用；退到后台且无任务持续 8 秒后，仍会尝试自动安装。部分系统可能需要手动确认。'**
  String get foregroundUpdateLaterHint;

  /// No description provided for @foregroundUpdateBusy.
  ///
  /// In zh, this message translates to:
  /// **'正在执行任务或播放内容，请结束后再更新。'**
  String get foregroundUpdateBusy;

  /// No description provided for @foregroundUpdateChanged.
  ///
  /// In zh, this message translates to:
  /// **'下载状态或当前任务已变化，请重新查看后再更新。'**
  String get foregroundUpdateChanged;

  /// No description provided for @foregroundUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法开始更新，请稍后重试或在更新窗口手动安装。'**
  String get foregroundUpdateFailed;

  /// No description provided for @updateLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后'**
  String get updateLater;

  /// No description provided for @exitAndUpdate.
  ///
  /// In zh, this message translates to:
  /// **'退出并更新'**
  String get exitAndUpdate;

  /// No description provided for @featureSongSearch.
  ///
  /// In zh, this message translates to:
  /// **'乐曲检索'**
  String get featureSongSearch;

  /// No description provided for @featureSearchTheChinaAndInternationalLibraries.
  ///
  /// In zh, this message translates to:
  /// **'搜索国服与非国服曲库'**
  String get featureSearchTheChinaAndInternationalLibraries;

  /// No description provided for @featureVersionsAndLibraryAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'版本与曲库分析'**
  String get featureVersionsAndLibraryAnalysis;

  /// No description provided for @featureVersionDetailsUpdateComparisonsAndChartConstants.
  ///
  /// In zh, this message translates to:
  /// **'版本资料、更新对照与谱面定数'**
  String get featureVersionDetailsUpdateComparisonsAndChartConstants;

  /// No description provided for @featureImageRecognition.
  ///
  /// In zh, this message translates to:
  /// **'图像识别'**
  String get featureImageRecognition;

  /// No description provided for @featureFindSongsByCoverArtAndRead.
  ///
  /// In zh, this message translates to:
  /// **'通过曲绘找歌，识别结算成绩'**
  String get featureFindSongsByCoverArtAndRead;

  /// No description provided for @featureCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'收藏品图鉴'**
  String get featureCollectibles;

  /// No description provided for @featureBrowseIconsNameplatesAndOtherCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'浏览头像、姓名框等游戏收藏品'**
  String get featureBrowseIconsNameplatesAndOtherCollectibles;

  /// No description provided for @featureSearchAndFilter.
  ///
  /// In zh, this message translates to:
  /// **'查询与筛选'**
  String get featureSearchAndFilter;

  /// No description provided for @featureBrowseScoresAndFilterChartResults.
  ///
  /// In zh, this message translates to:
  /// **'浏览成绩，按条件查找谱面表现'**
  String get featureBrowseScoresAndFilterChartResults;

  /// No description provided for @featureGrowthAndComparison.
  ///
  /// In zh, this message translates to:
  /// **'成长与对比'**
  String get featureGrowthAndComparison;

  /// No description provided for @featureReviewImprovementsAndCompareWithFriends.
  ///
  /// In zh, this message translates to:
  /// **'回顾提升记录，对比好友成绩'**
  String get featureReviewImprovementsAndCompareWithFriends;

  /// No description provided for @featureBest50Overview.
  ///
  /// In zh, this message translates to:
  /// **'Best50 概览'**
  String get featureBest50Overview;

  /// No description provided for @featureCurrentPerformanceAndFittedPotential.
  ///
  /// In zh, this message translates to:
  /// **'当前表现与拟合潜力'**
  String get featureCurrentPerformanceAndFittedPotential;

  /// No description provided for @featurePersonalizedAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'个性化分析'**
  String get featurePersonalizedAnalysis;

  /// No description provided for @featureFilterBest50ByTagsAndConditions.
  ///
  /// In zh, this message translates to:
  /// **'按标签和条件筛选 Best50'**
  String get featureFilterBest50ByTagsAndConditions;

  /// No description provided for @featureGoalsAndScoreCards.
  ///
  /// In zh, this message translates to:
  /// **'目标与制图'**
  String get featureGoalsAndScoreCards;

  /// No description provided for @featureSimulateIdealScoresAndCreateCustomScore.
  ///
  /// In zh, this message translates to:
  /// **'模拟理想成绩，制作自定义成绩图'**
  String get featureSimulateIdealScoresAndCreateCustomScore;

  /// No description provided for @featureRatingRankings.
  ///
  /// In zh, this message translates to:
  /// **'Rating 排名'**
  String get featureRatingRankings;

  /// No description provided for @featureOfficialAndFittedRatingRankings.
  ///
  /// In zh, this message translates to:
  /// **'官方 Rating 与拟合 Rating 排行'**
  String get featureOfficialAndFittedRatingRankings;

  /// No description provided for @featureAchievementRankings.
  ///
  /// In zh, this message translates to:
  /// **'达成率排名'**
  String get featureAchievementRankings;

  /// No description provided for @featureCompareAveragePerformanceAcrossAllScores.
  ///
  /// In zh, this message translates to:
  /// **'比较全量成绩的平均表现'**
  String get featureCompareAveragePerformanceAcrossAllScores;

  /// No description provided for @featureSpecialRankings.
  ///
  /// In zh, this message translates to:
  /// **'特殊排名'**
  String get featureSpecialRankings;

  /// No description provided for @featureExplorePlayerStatisticsFromDifferentAngles.
  ///
  /// In zh, this message translates to:
  /// **'探索不同角度的玩家数据'**
  String get featureExplorePlayerStatisticsFromDifferentAngles;

  /// No description provided for @featureProgressAndChallenges.
  ///
  /// In zh, this message translates to:
  /// **'进度与挑战'**
  String get featureProgressAndChallenges;

  /// No description provided for @featureVersionTitlesRanksAndKALEIDXSCOPE.
  ///
  /// In zh, this message translates to:
  /// **'牌子、段位与 KALEIDXSCOPE'**
  String get featureVersionTitlesRanksAndKALEIDXSCOPE;

  /// No description provided for @featureCalculators.
  ///
  /// In zh, this message translates to:
  /// **'数值计算'**
  String get featureCalculators;

  /// No description provided for @featureRatingAchievementAndJudgementAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'Rating、达成率与判定反推'**
  String get featureRatingAchievementAndJudgementAnalysis;

  /// No description provided for @featureRandomPicks.
  ///
  /// In zh, this message translates to:
  /// **'随机选曲'**
  String get featureRandomPicks;

  /// No description provided for @featureDecideWhatToPlayToday.
  ///
  /// In zh, this message translates to:
  /// **'决定今天玩什么'**
  String get featureDecideWhatToPlayToday;

  /// No description provided for @featurePracticeRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'练习推荐'**
  String get featurePracticeRecommendations;

  /// No description provided for @featureChooseChartsByGainTagsGoalsOr.
  ///
  /// In zh, this message translates to:
  /// **'围绕收益、标签、目标与定数挑谱'**
  String get featureChooseChartsByGainTagsGoalsOr;

  /// No description provided for @featureFavoritesAndPlayQueue.
  ///
  /// In zh, this message translates to:
  /// **'收藏与待玩'**
  String get featureFavoritesAndPlayQueue;

  /// No description provided for @featureOrganizeChartsForYourNextArcadeVisit.
  ///
  /// In zh, this message translates to:
  /// **'整理谱面，准备下次出勤'**
  String get featureOrganizeChartsForYourNextArcadeVisit;

  /// No description provided for @featureArcadeMaps.
  ///
  /// In zh, this message translates to:
  /// **'机厅地图'**
  String get featureArcadeMaps;

  /// No description provided for @featureFindRhythmGameArcadesInChinaAnd.
  ///
  /// In zh, this message translates to:
  /// **'查找国内与全球音游机厅'**
  String get featureFindRhythmGameArcadesInChinaAnd;

  /// No description provided for @featureSoloGameSettings.
  ///
  /// In zh, this message translates to:
  /// **'单人游戏设置'**
  String get featureSoloGameSettings;

  /// No description provided for @featureManageSharedRulesAndModePreferences.
  ///
  /// In zh, this message translates to:
  /// **'统一管理各模式的规则与偏好'**
  String get featureManageSharedRulesAndModePreferences;

  /// No description provided for @featureTextClues.
  ///
  /// In zh, this message translates to:
  /// **'文字线索'**
  String get featureTextClues;

  /// No description provided for @featureGuessSongsFromMemoryAliasesAndLetters.
  ///
  /// In zh, this message translates to:
  /// **'凭记忆、别名与字母线索猜歌'**
  String get featureGuessSongsFromMemoryAliasesAndLetters;

  /// No description provided for @featureCoverArtChallenges.
  ///
  /// In zh, this message translates to:
  /// **'曲绘辨识'**
  String get featureCoverArtChallenges;

  /// No description provided for @featureTryCroppedPixelatedBlurredFlashAndPuzzle.
  ///
  /// In zh, this message translates to:
  /// **'观察局部、像素、模糊、快闪与拼图曲绘'**
  String get featureTryCroppedPixelatedBlurredFlashAndPuzzle;

  /// No description provided for @featureAudioChallenges.
  ///
  /// In zh, this message translates to:
  /// **'音频辨识'**
  String get featureAudioChallenges;

  /// No description provided for @featureIdentifyNormalReversedOrPitchShiftedClips.
  ///
  /// In zh, this message translates to:
  /// **'通过原速、倒放或变调片段辨认歌曲'**
  String get featureIdentifyNormalReversedOrPitchShiftedClips;

  /// No description provided for @featureChartChallenges.
  ///
  /// In zh, this message translates to:
  /// **'谱面辨识'**
  String get featureChartChallenges;

  /// No description provided for @featureGuessSongsFromSilentChartClips.
  ///
  /// In zh, this message translates to:
  /// **'根据无声谱面片段猜歌'**
  String get featureGuessSongsFromSilentChartClips;

  /// No description provided for @featureMultiplayer.
  ///
  /// In zh, this message translates to:
  /// **'多人联机'**
  String get featureMultiplayer;

  /// No description provided for @featureChallengeTheSongLibraryWithFriends.
  ///
  /// In zh, this message translates to:
  /// **'与朋友一起挑战曲库'**
  String get featureChallengeTheSongLibraryWithFriends;

  /// No description provided for @featureMusicAndChartPlayback.
  ///
  /// In zh, this message translates to:
  /// **'音乐与谱面播放'**
  String get featureMusicAndChartPlayback;

  /// No description provided for @featureListenToMaimaiSongsAndPlayCustom.
  ///
  /// In zh, this message translates to:
  /// **'听舞萌歌曲，播放自定义谱面'**
  String get featureListenToMaimaiSongsAndPlayCustom;

  /// No description provided for @featureAccountsAndAuthorization.
  ///
  /// In zh, this message translates to:
  /// **'账号与授权'**
  String get featureAccountsAndAuthorization;

  /// No description provided for @featureManageAccountsAndDataSourceSignIns.
  ///
  /// In zh, this message translates to:
  /// **'管理账号与数据源登录状态'**
  String get featureManageAccountsAndDataSourceSignIns;

  /// No description provided for @featureSinglePlatformSync.
  ///
  /// In zh, this message translates to:
  /// **'单平台同步'**
  String get featureSinglePlatformSync;

  /// No description provided for @featureSyncScoresToEachScoreTracker.
  ///
  /// In zh, this message translates to:
  /// **'分别同步成绩到各查分器'**
  String get featureSyncScoresToEachScoreTracker;

  /// No description provided for @featureBatchAndScheduledSync.
  ///
  /// In zh, this message translates to:
  /// **'批量与定时同步'**
  String get featureBatchAndScheduledSync;

  /// No description provided for @featureSyncToMultiplePlatformsOrAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'多端同步与自动同步'**
  String get featureSyncToMultiplePlatformsOrAutomatically;

  /// No description provided for @featureRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'数据刷新'**
  String get featureRefreshData;

  /// No description provided for @featureUpdateCachedScoresAndCabinetPlayCounts.
  ///
  /// In zh, this message translates to:
  /// **'更新成绩缓存与机台游玩次数'**
  String get featureUpdateCachedScoresAndCabinetPlayCounts;

  /// No description provided for @featureLocalData.
  ///
  /// In zh, this message translates to:
  /// **'本地数据管理'**
  String get featureLocalData;

  /// No description provided for @featureBackUpDataAndManageLocalCaches.
  ///
  /// In zh, this message translates to:
  /// **'备份数据，管理本地缓存'**
  String get featureBackUpDataAndManageLocalCaches;

  /// No description provided for @featureAppPreferences.
  ///
  /// In zh, this message translates to:
  /// **'应用偏好'**
  String get featureAppPreferences;

  /// No description provided for @featureThemeInteractionsAndLoadingQuotes.
  ///
  /// In zh, this message translates to:
  /// **'主题、交互与加载语录'**
  String get featureThemeInteractionsAndLoadingQuotes;

  /// No description provided for @featureDiagnostics.
  ///
  /// In zh, this message translates to:
  /// **'运行诊断'**
  String get featureDiagnostics;

  /// No description provided for @featureCheckServicesAndExportLogs.
  ///
  /// In zh, this message translates to:
  /// **'检查服务状态，导出运行日志'**
  String get featureCheckServicesAndExportLogs;

  /// No description provided for @featureCommunityActivity.
  ///
  /// In zh, this message translates to:
  /// **'社区动态'**
  String get featureCommunityActivity;

  /// No description provided for @featureBrowseRecentCommentsAndRatings.
  ///
  /// In zh, this message translates to:
  /// **'查看最近评论与评分'**
  String get featureBrowseRecentCommentsAndRatings;

  /// No description provided for @featureVersionAndProject.
  ///
  /// In zh, this message translates to:
  /// **'版本与项目'**
  String get featureVersionAndProject;

  /// No description provided for @featureUpdatesProjectInformationAndLinks.
  ///
  /// In zh, this message translates to:
  /// **'版本更新、项目介绍与相关链接'**
  String get featureUpdatesProjectInformationAndLinks;

  /// No description provided for @featureFeedbackAndSupport.
  ///
  /// In zh, this message translates to:
  /// **'反馈与支持'**
  String get featureFeedbackAndSupport;

  /// No description provided for @featureReportIssuesShareIdeasAndSupportDevelopment.
  ///
  /// In zh, this message translates to:
  /// **'反馈问题、交流建议与支持开发'**
  String get featureReportIssuesShareIdeasAndSupportDevelopment;

  /// No description provided for @featureSongLookup.
  ///
  /// In zh, this message translates to:
  /// **'乐曲查询'**
  String get featureSongLookup;

  /// No description provided for @featureSearchByTitleAliasCharterOrTag.
  ///
  /// In zh, this message translates to:
  /// **'按歌名、别名、谱师和标签搜索'**
  String get featureSearchByTitleAliasCharterOrTag;

  /// No description provided for @featureInternationalSongLookup.
  ///
  /// In zh, this message translates to:
  /// **'非国服乐曲查询'**
  String get featureInternationalSongLookup;

  /// No description provided for @featureSearchAndFilterTheInternationalLibrary.
  ///
  /// In zh, this message translates to:
  /// **'搜索与筛选非国服曲库'**
  String get featureSearchAndFilterTheInternationalLibrary;

  /// No description provided for @featureChinaUpdateComparison.
  ///
  /// In zh, this message translates to:
  /// **'国服更新对照'**
  String get featureChinaUpdateComparison;

  /// No description provided for @featureFindSongsReleasedInJapanButNot.
  ///
  /// In zh, this message translates to:
  /// **'看日服已上、国服还没上的曲目'**
  String get featureFindSongsReleasedInJapanButNot;

  /// No description provided for @featureUpdateCalendar.
  ///
  /// In zh, this message translates to:
  /// **'更新日历'**
  String get featureUpdateCalendar;

  /// No description provided for @featureBrowseChinaChartUpdatesByDate.
  ///
  /// In zh, this message translates to:
  /// **'按日期查看国服每次更新的谱面'**
  String get featureBrowseChinaChartUpdatesByDate;

  /// No description provided for @featureVersionComparison.
  ///
  /// In zh, this message translates to:
  /// **'版本对照'**
  String get featureVersionComparison;

  /// No description provided for @featureBrowsePlayableSongsByVersion.
  ///
  /// In zh, this message translates to:
  /// **'按版本整理可游玩曲目'**
  String get featureBrowsePlayableSongsByVersion;

  /// No description provided for @featureChartConstantDistribution.
  ///
  /// In zh, this message translates to:
  /// **'定数分布'**
  String get featureChartConstantDistribution;

  /// No description provided for @featureViewTheDistributionOfChartConstants.
  ///
  /// In zh, this message translates to:
  /// **'查看谱面定数分布'**
  String get featureViewTheDistributionOfChartConstants;

  /// No description provided for @featureCoverRecognition.
  ///
  /// In zh, this message translates to:
  /// **'曲绘识别'**
  String get featureCoverRecognition;

  /// No description provided for @featureFindSongsUsingYourCameraOrAn.
  ///
  /// In zh, this message translates to:
  /// **'用相机或图片快速找歌'**
  String get featureFindSongsUsingYourCameraOrAn;

  /// No description provided for @featureResultScreenRecognition.
  ///
  /// In zh, this message translates to:
  /// **'结算画面识别'**
  String get featureResultScreenRecognition;

  /// No description provided for @featurePhotographAResultScreenToReadScores.
  ///
  /// In zh, this message translates to:
  /// **'拍摄结算画面，自动识别成绩'**
  String get featurePhotographAResultScreenToReadScores;

  /// No description provided for @featureCollectibleLookup.
  ///
  /// In zh, this message translates to:
  /// **'收藏品查询'**
  String get featureCollectibleLookup;

  /// No description provided for @featureViewIconsNameplatesAndOtherCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'查看头像、姓名框等收藏品'**
  String get featureViewIconsNameplatesAndOtherCollectibles;

  /// No description provided for @featureScoreLookup.
  ///
  /// In zh, this message translates to:
  /// **'成绩查询'**
  String get featureScoreLookup;

  /// No description provided for @featureBrowseAndFilterAllPlayRecords.
  ///
  /// In zh, this message translates to:
  /// **'浏览全部游玩记录与筛选结果'**
  String get featureBrowseAndFilterAllPlayRecords;

  /// No description provided for @featureCustomScoreLookup.
  ///
  /// In zh, this message translates to:
  /// **'个性化成绩查询'**
  String get featureCustomScoreLookup;

  /// No description provided for @featureViewScoresByLevelOrCharter.
  ///
  /// In zh, this message translates to:
  /// **'按等级或谱师查看成绩'**
  String get featureViewScoresByLevelOrCharter;

  /// No description provided for @featureScoreImprovementHistory.
  ///
  /// In zh, this message translates to:
  /// **'成绩提升历史'**
  String get featureScoreImprovementHistory;

  /// No description provided for @featureReviewDailyChangesToYourBestScores.
  ///
  /// In zh, this message translates to:
  /// **'按日回顾最佳成绩的变化与提升'**
  String get featureReviewDailyChangesToYourBestScores;

  /// No description provided for @featureRatingHistory.
  ///
  /// In zh, this message translates to:
  /// **'Rating 历史'**
  String get featureRatingHistory;

  /// No description provided for @featureTrackRatingOverTime.
  ///
  /// In zh, this message translates to:
  /// **'看 Rating 随时间的变化'**
  String get featureTrackRatingOverTime;

  /// No description provided for @featureFriendComparison.
  ///
  /// In zh, this message translates to:
  /// **'好友对比'**
  String get featureFriendComparison;

  /// No description provided for @featureCompareYourScoresWithAFriend.
  ///
  /// In zh, this message translates to:
  /// **'看看你和好友的成绩差异'**
  String get featureCompareYourScoresWithAFriend;

  /// No description provided for @featureViewYourCurrentBest35AndBest15.
  ///
  /// In zh, this message translates to:
  /// **'查看当前 Best35 与 Best15'**
  String get featureViewYourCurrentBest35AndBest15;

  /// No description provided for @featureFittedBest50.
  ///
  /// In zh, this message translates to:
  /// **'拟合 Best50'**
  String get featureFittedBest50;

  /// No description provided for @featureAnalyzeYourPotentialRatingCeiling.
  ///
  /// In zh, this message translates to:
  /// **'分析潜在 Rating 上限'**
  String get featureAnalyzeYourPotentialRatingCeiling;

  /// No description provided for @featureCustomBest50Analysis.
  ///
  /// In zh, this message translates to:
  /// **'个性化 Best50'**
  String get featureCustomBest50Analysis;

  /// No description provided for @featureFilterBest50ByTag.
  ///
  /// In zh, this message translates to:
  /// **'按标签筛选 Best50'**
  String get featureFilterBest50ByTag;

  /// No description provided for @featureCustomFittedBest50.
  ///
  /// In zh, this message translates to:
  /// **'个性化拟合 Best50'**
  String get featureCustomFittedBest50;

  /// No description provided for @featureViewFittedRatingPotentialByTag.
  ///
  /// In zh, this message translates to:
  /// **'按标签查看拟合 Rating 上限'**
  String get featureViewFittedRatingPotentialByTag;

  /// No description provided for @featureIdealBest50.
  ///
  /// In zh, this message translates to:
  /// **'理想 Best50'**
  String get featureIdealBest50;

  /// No description provided for @featureSimulateBest50WithEveryScoreRaisedOne.
  ///
  /// In zh, this message translates to:
  /// **'全员升一档后的 Best50 模拟'**
  String get featureSimulateBest50WithEveryScoreRaisedOne;

  /// No description provided for @featureCreateBest50.
  ///
  /// In zh, this message translates to:
  /// **'自定义 Best50'**
  String get featureCreateBest50;

  /// No description provided for @featureFillIn50ScoreCardsManually.
  ///
  /// In zh, this message translates to:
  /// **'手动填写 50 张成绩卡片'**
  String get featureFillIn50ScoreCardsManually;

  /// No description provided for @featureRatingLeaderboard.
  ///
  /// In zh, this message translates to:
  /// **'Rating 排行榜'**
  String get featureRatingLeaderboard;

  /// No description provided for @featureViewPlayerRatingRankings.
  ///
  /// In zh, this message translates to:
  /// **'查看玩家 Rating 排行'**
  String get featureViewPlayerRatingRankings;

  /// No description provided for @featureTotalFittedRatingLeaderboard.
  ///
  /// In zh, this message translates to:
  /// **'拟合总Rating排行榜'**
  String get featureTotalFittedRatingLeaderboard;

  /// No description provided for @featureCompareFittedTotalRatingWithOfficialBest50.
  ///
  /// In zh, this message translates to:
  /// **'查看拟合总 Rating 与官方 Best50 差值'**
  String get featureCompareFittedTotalRatingWithOfficialBest50;

  /// No description provided for @featureAverageAchievementLeaderboard.
  ///
  /// In zh, this message translates to:
  /// **'平均达成率排行榜'**
  String get featureAverageAchievementLeaderboard;

  /// No description provided for @featureRankByAverageAchievementAcrossAllScores.
  ///
  /// In zh, this message translates to:
  /// **'按全量成绩的平均达成率排名'**
  String get featureRankByAverageAchievementAcrossAllScores;

  /// No description provided for @featureAverageDXScoreRateLeaderboard.
  ///
  /// In zh, this message translates to:
  /// **'平均DX分数达成率排行榜'**
  String get featureAverageDXScoreRateLeaderboard;

  /// No description provided for @featureRankByAverageDXScoreRateAcross.
  ///
  /// In zh, this message translates to:
  /// **'按全量成绩的平均DX得分达成率排名'**
  String get featureRankByAverageDXScoreRateAcross;

  /// No description provided for @featureSpecialLeaderboards.
  ///
  /// In zh, this message translates to:
  /// **'特殊排行榜'**
  String get featureSpecialLeaderboards;

  /// No description provided for @featureDiscoverInterestingPlayerStatistics.
  ///
  /// In zh, this message translates to:
  /// **'发现有趣的玩家数据'**
  String get featureDiscoverInterestingPlayerStatistics;

  /// No description provided for @featureVersionTitleProgress.
  ///
  /// In zh, this message translates to:
  /// **'牌子进度'**
  String get featureVersionTitleProgress;

  /// No description provided for @featureViewVersionsAndTargetTitles.
  ///
  /// In zh, this message translates to:
  /// **'查看各版本与目标牌子'**
  String get featureViewVersionsAndTargetTitles;

  /// No description provided for @featureRankTable.
  ///
  /// In zh, this message translates to:
  /// **'段位表'**
  String get featureRankTable;

  /// No description provided for @featureChallengeYourNextRank.
  ///
  /// In zh, this message translates to:
  /// **'挑战你的下一段位'**
  String get featureChallengeYourNextRank;

  /// No description provided for @featureExploreAUniqueMaimaiMode.
  ///
  /// In zh, this message translates to:
  /// **'探索独特的舞萌玩法'**
  String get featureExploreAUniqueMaimaiMode;

  /// No description provided for @featureSongRatingCalculator.
  ///
  /// In zh, this message translates to:
  /// **'单曲 Rating 计算'**
  String get featureSongRatingCalculator;

  /// No description provided for @featureCalculateASongRatingFromAchievement.
  ///
  /// In zh, this message translates to:
  /// **'根据达成率计算单首 rating'**
  String get featureCalculateASongRatingFromAchievement;

  /// No description provided for @featureAchievementCalculator.
  ///
  /// In zh, this message translates to:
  /// **'达成率计算'**
  String get featureAchievementCalculator;

  /// No description provided for @featureCalculateAchievementFromJudgements.
  ///
  /// In zh, this message translates to:
  /// **'根据判定详情算出达成率'**
  String get featureCalculateAchievementFromJudgements;

  /// No description provided for @featureReverseAchievementCalculator.
  ///
  /// In zh, this message translates to:
  /// **'达成率反推'**
  String get featureReverseAchievementCalculator;

  /// No description provided for @featureInferBREAKDetailsFromJudgements.
  ///
  /// In zh, this message translates to:
  /// **'根据判定详情推出绝赞详情'**
  String get featureInferBREAKDetailsFromJudgements;

  /// No description provided for @featureDailyRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'每日推荐'**
  String get featureDailyRecommendations;

  /// No description provided for @featureLetRecommendationsPickYourNextSong.
  ///
  /// In zh, this message translates to:
  /// **'今天打什么？交给推荐'**
  String get featureLetRecommendationsPickYourNextSong;

  /// No description provided for @featureRandomSongs.
  ///
  /// In zh, this message translates to:
  /// **'随机乐曲'**
  String get featureRandomSongs;

  /// No description provided for @featureDrawACustomNumberOfRandomSongs.
  ///
  /// In zh, this message translates to:
  /// **'自定义数量随机抽取歌曲'**
  String get featureDrawACustomNumberOfRandomSongs;

  /// No description provided for @hubAmwcSupport.
  ///
  /// In zh, this message translates to:
  /// **'AMWC算法支持'**
  String get hubAmwcSupport;

  /// No description provided for @hubSyncSummary.
  ///
  /// In zh, this message translates to:
  /// **'刷新成绩、重算 Best50，更新曲库与标签'**
  String get hubSyncSummary;

  /// No description provided for @wheelSettings.
  ///
  /// In zh, this message translates to:
  /// **'转盘个性化设置'**
  String get wheelSettings;

  /// No description provided for @wheelName.
  ///
  /// In zh, this message translates to:
  /// **'选项名称'**
  String get wheelName;

  /// No description provided for @wheelAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加选项'**
  String get wheelAdd;

  /// No description provided for @wheelEqual.
  ///
  /// In zh, this message translates to:
  /// **'均分概率'**
  String get wheelEqual;

  /// No description provided for @wheelSum.
  ///
  /// In zh, this message translates to:
  /// **'概率合计'**
  String get wheelSum;

  /// No description provided for @wheelInvalid.
  ///
  /// In zh, this message translates to:
  /// **'名称不能为空或重复，每项概率须大于 0，合计为 100%。'**
  String get wheelInvalid;

  /// No description provided for @wheelHint.
  ///
  /// In zh, this message translates to:
  /// **'右上角可编辑选项与概率。调整格数只改变排布。'**
  String get wheelHint;

  /// No description provided for @wheelProbability.
  ///
  /// In zh, this message translates to:
  /// **'概率'**
  String get wheelProbability;

  /// No description provided for @wheelDuration.
  ///
  /// In zh, this message translates to:
  /// **'旋转时长'**
  String get wheelDuration;

  /// No description provided for @featureArcadeRoulette.
  ///
  /// In zh, this message translates to:
  /// **'出勤转盘'**
  String get featureArcadeRoulette;

  /// No description provided for @featureLetARouletteWheelChooseYourSession.
  ///
  /// In zh, this message translates to:
  /// **'自定义选项和概率，转一转做决定'**
  String get featureLetARouletteWheelChooseYourSession;

  /// No description provided for @featureRatingGainRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'吃分推荐'**
  String get featureRatingGainRecommendations;

  /// No description provided for @featureChooseChartsByNetB50GainAlgorithm.
  ///
  /// In zh, this message translates to:
  /// **'按 B50 净收益挑谱 · AWMC 提供算法支持'**
  String get featureChooseChartsByNetB50GainAlgorithm;

  /// No description provided for @featureTagRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'基于标签推荐'**
  String get featureTagRecommendations;

  /// No description provided for @featureFindSongsBasedOnTagsFromYour.
  ///
  /// In zh, this message translates to:
  /// **'基于你的游玩谱面标签推荐曲目'**
  String get featureFindSongsBasedOnTagsFromYour;

  /// No description provided for @featureTargetRatingRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'基于目标 Rating 推荐'**
  String get featureTargetRatingRecommendations;

  /// No description provided for @featureFindChartsThatCanRaiseYourRating.
  ///
  /// In zh, this message translates to:
  /// **'寻找适合上分的谱面'**
  String get featureFindChartsThatCanRaiseYourRating;

  /// No description provided for @featureConstantRangeRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'基于定数区间推荐'**
  String get featureConstantRangeRecommendations;

  /// No description provided for @featureChooseChartsWithinAConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'按定数范围挑选谱面'**
  String get featureChooseChartsWithinAConstantRange;

  /// No description provided for @featureFavoriteFolders.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹'**
  String get featureFavoriteFolders;

  /// No description provided for @featureManageYourFavoriteCharts.
  ///
  /// In zh, this message translates to:
  /// **'管理你收藏的谱面'**
  String get featureManageYourFavoriteCharts;

  /// No description provided for @featurePlayNext.
  ///
  /// In zh, this message translates to:
  /// **'下次想玩'**
  String get featurePlayNext;

  /// No description provided for @featureQueueSongsForYourNextArcadeVisit.
  ///
  /// In zh, this message translates to:
  /// **'安排下次曲目'**
  String get featureQueueSongsForYourNextArcadeVisit;

  /// No description provided for @featureChinaRhythmGameMap.
  ///
  /// In zh, this message translates to:
  /// **'全国音游地图'**
  String get featureChinaRhythmGameMap;

  /// No description provided for @featureFindArcadesWithTheGamesYouWant.
  ///
  /// In zh, this message translates to:
  /// **'看看附近有哪些机厅与音游'**
  String get featureFindArcadesWithTheGamesYouWant;

  /// No description provided for @featureWorldwideArcadeMap.
  ///
  /// In zh, this message translates to:
  /// **'全球音游街机地图'**
  String get featureWorldwideArcadeMap;

  /// No description provided for @featureBrowseArcadesWorldwideOnNearCade.
  ///
  /// In zh, this message translates to:
  /// **'查看 NearCade 全球街机店铺'**
  String get featureBrowseArcadesWorldwideOnNearCade;

  /// No description provided for @featureSoloSongGameSettings.
  ///
  /// In zh, this message translates to:
  /// **'单人猜歌游戏设置'**
  String get featureSoloSongGameSettings;

  /// No description provided for @featureManageSharedAndModeSpecificRules.
  ///
  /// In zh, this message translates to:
  /// **'管理共用规则和各模式设置'**
  String get featureManageSharedAndModeSpecificRules;

  /// No description provided for @featureNoClueSongQuiz.
  ///
  /// In zh, this message translates to:
  /// **'无提示猜歌'**
  String get featureNoClueSongQuiz;

  /// No description provided for @featureChallengeTheSongLibraryFromMemory.
  ///
  /// In zh, this message translates to:
  /// **'凭记忆挑战曲库'**
  String get featureChallengeTheSongLibraryFromMemory;

  /// No description provided for @featureAliasSongQuiz.
  ///
  /// In zh, this message translates to:
  /// **'根据别名猜歌'**
  String get featureAliasSongQuiz;

  /// No description provided for @featureTestYourKnowledgeOfSongAliases.
  ///
  /// In zh, this message translates to:
  /// **'用别名挑战你的熟悉度'**
  String get featureTestYourKnowledgeOfSongAliases;

  /// No description provided for @featureMaimaiLetterReveal.
  ///
  /// In zh, this message translates to:
  /// **'舞萌开字母'**
  String get featureMaimaiLetterReveal;

  /// No description provided for @featureGuessSongsFromRevealedLetters.
  ///
  /// In zh, this message translates to:
  /// **'看首字母猜歌'**
  String get featureGuessSongsFromRevealedLetters;

  /// No description provided for @featureCroppedCoverQuiz.
  ///
  /// In zh, this message translates to:
  /// **'根据部分曲绘猜歌'**
  String get featureCroppedCoverQuiz;

  /// No description provided for @featureGuessTheSongFromASmallPart.
  ///
  /// In zh, this message translates to:
  /// **'看一小块曲绘猜出歌曲'**
  String get featureGuessTheSongFromASmallPart;

  /// No description provided for @featureBlurredCoverQuiz.
  ///
  /// In zh, this message translates to:
  /// **'根据模糊曲绘猜歌'**
  String get featureBlurredCoverQuiz;

  /// No description provided for @featureGuessSongsFromBlurredCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'根据模糊化处理后的曲绘猜歌'**
  String get featureGuessSongsFromBlurredCoverArt;

  /// No description provided for @featurePixelCoverQuiz.
  ///
  /// In zh, this message translates to:
  /// **'像素曲绘猜歌'**
  String get featurePixelCoverQuiz;

  /// No description provided for @featureGuessSongsFromPixelatedColorsAndShapes.
  ///
  /// In zh, this message translates to:
  /// **'根据像素马赛克的色块与轮廓猜歌'**
  String get featureGuessSongsFromPixelatedColorsAndShapes;

  /// No description provided for @featureFlashCoverQuiz.
  ///
  /// In zh, this message translates to:
  /// **'曲绘快闪猜歌'**
  String get featureFlashCoverQuiz;

  /// No description provided for @featureRememberABrieflyFlashedCover.
  ///
  /// In zh, this message translates to:
  /// **'曲绘一闪而过，凭记忆猜歌'**
  String get featureRememberABrieflyFlashedCover;

  /// No description provided for @featureCoverPuzzleQuiz.
  ///
  /// In zh, this message translates to:
  /// **'曲绘拼图猜歌'**
  String get featureCoverPuzzleQuiz;

  /// No description provided for @featureWatchCoverPiecesAppearOverTime.
  ///
  /// In zh, this message translates to:
  /// **'曲绘碎块随时间逐步拼合显现'**
  String get featureWatchCoverPiecesAppearOverTime;

  /// No description provided for @featureAudioClipQuiz.
  ///
  /// In zh, this message translates to:
  /// **'根据歌曲片段猜歌'**
  String get featureAudioClipQuiz;

  /// No description provided for @featureGuessSongsFromShortAudioClips.
  ///
  /// In zh, this message translates to:
  /// **'截取音源片段猜歌'**
  String get featureGuessSongsFromShortAudioClips;

  /// No description provided for @featureReversedAudioQuiz.
  ///
  /// In zh, this message translates to:
  /// **'倒放音频猜歌'**
  String get featureReversedAudioQuiz;

  /// No description provided for @featureGuessSongsFromReversedClips.
  ///
  /// In zh, this message translates to:
  /// **'听倒放歌曲片段猜歌'**
  String get featureGuessSongsFromReversedClips;

  /// No description provided for @featureSpeedAndPitchQuiz.
  ///
  /// In zh, this message translates to:
  /// **'变速变调猜歌'**
  String get featureSpeedAndPitchQuiz;

  /// No description provided for @featureGuessSongsFromSpeedAndPitchChanges.
  ///
  /// In zh, this message translates to:
  /// **'根据变速变调的音频猜歌'**
  String get featureGuessSongsFromSpeedAndPitchChanges;

  /// No description provided for @featureChartClipQuiz.
  ///
  /// In zh, this message translates to:
  /// **'谱面片段猜歌'**
  String get featureChartClipQuiz;

  /// No description provided for @featureGuessSongsFromSilentChartAnimations.
  ///
  /// In zh, this message translates to:
  /// **'看一段无声谱面动画猜出歌曲'**
  String get featureGuessSongsFromSilentChartAnimations;

  /// No description provided for @featureMultiplayerSongQuiz.
  ///
  /// In zh, this message translates to:
  /// **'多人猜歌游戏'**
  String get featureMultiplayerSongQuiz;

  /// No description provided for @featureGuessMaimaiSongsWithFriends.
  ///
  /// In zh, this message translates to:
  /// **'和朋友一起猜舞萌曲库'**
  String get featureGuessMaimaiSongsWithFriends;

  /// No description provided for @featureMusicPlayer.
  ///
  /// In zh, this message translates to:
  /// **'随身听'**
  String get featureMusicPlayer;

  /// No description provided for @featurePlayMaimaiMusicInTheBackgroundWith.
  ///
  /// In zh, this message translates to:
  /// **'后台播放舞萌曲库，带通知栏播放器'**
  String get featurePlayMaimaiMusicInTheBackgroundWith;

  /// No description provided for @featureCustomChartPlayback.
  ///
  /// In zh, this message translates to:
  /// **'自定义谱面播放'**
  String get featureCustomChartPlayback;

  /// No description provided for @featurePlayLocalCustomCharts.
  ///
  /// In zh, this message translates to:
  /// **'播放本地自定义谱面'**
  String get featurePlayLocalCustomCharts;

  /// No description provided for @featureAccountManagement.
  ///
  /// In zh, this message translates to:
  /// **'成绩导入凭据'**
  String get featureAccountManagement;

  /// No description provided for @featureViewYourLinkedDivingFishAccount.
  ///
  /// In zh, this message translates to:
  /// **'管理水鱼、落雪与 AWMC NET 的成绩导入 Token'**
  String get featureViewYourLinkedDivingFishAccount;

  /// No description provided for @featureAccountSetupGuide.
  ///
  /// In zh, this message translates to:
  /// **'账号注册引导'**
  String get featureAccountSetupGuide;

  /// No description provided for @featureSetUpDivingFishLXNSAndAWMC.
  ///
  /// In zh, this message translates to:
  /// **'水鱼注册、落雪注册与 AWMC NET 档案创建引导'**
  String get featureSetUpDivingFishLXNSAndAWMC;

  /// No description provided for @featureSignInToMaimaiScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'登录 maimai Score Hub'**
  String get featureSignInToMaimaiScoreHub;

  /// No description provided for @featureSignInForOCRAndScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'仅登录，不同步成绩；用于 OCR 与 maimai Score Hub 功能'**
  String get featureSignInForOCRAndScoreHub;

  /// No description provided for @featureSignOutOfDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'登出水鱼账号'**
  String get featureSignOutOfDivingFish;

  /// No description provided for @featureClearYourDivingFishSignIn.
  ///
  /// In zh, this message translates to:
  /// **'清除水鱼登录状态'**
  String get featureClearYourDivingFishSignIn;

  /// No description provided for @featureSignInToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'登录水鱼'**
  String get featureSignInToDivingFish;

  /// No description provided for @featureGetAnImportTokenToEnableScoreSync.
  ///
  /// In zh, this message translates to:
  /// **'获取 ImportToken 以使用同步功能'**
  String get featureGetAnImportTokenToEnableScoreSync;

  /// No description provided for @featureSyncToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'同步成绩到水鱼'**
  String get featureSyncToDivingFish;

  /// No description provided for @featureScanACodeToFetchAndSync.
  ///
  /// In zh, this message translates to:
  /// **'扫码抓取并同步最新成绩'**
  String get featureScanACodeToFetchAndSync;

  /// No description provided for @featureSyncToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'同步成绩到落雪'**
  String get featureSyncToLXNS;

  /// No description provided for @featureSyncLocalScoresToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'将本地成绩同步到落雪咖啡屋'**
  String get featureSyncLocalScoresToLXNS;

  /// No description provided for @featureSyncToAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'同步成绩到 AWMC NET'**
  String get featureSyncToAWMCNET;

  /// No description provided for @featureImportScoresToAWMCNETUsingA.
  ///
  /// In zh, this message translates to:
  /// **'用机台二维码导入成绩到 AWMC NET'**
  String get featureImportScoresToAWMCNETUsingA;

  /// No description provided for @featureSyncToMultiplePlatforms.
  ///
  /// In zh, this message translates to:
  /// **'同步成绩到多端'**
  String get featureSyncToMultiplePlatforms;

  /// No description provided for @featureSendTheSameScoresToMultipleTrackers.
  ///
  /// In zh, this message translates to:
  /// **'一份成绩同步到多个查分器'**
  String get featureSendTheSameScoresToMultipleTrackers;

  /// No description provided for @autoSyncKeepaliveAction.
  ///
  /// In zh, this message translates to:
  /// **'手动保活'**
  String get autoSyncKeepaliveAction;

  /// No description provided for @autoSyncKeepaliveDeadline.
  ///
  /// In zh, this message translates to:
  /// **'保活截止（北京时间）'**
  String get autoSyncKeepaliveDeadline;

  /// No description provided for @autoSyncKeepaliveSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已续期 7 天'**
  String get autoSyncKeepaliveSuccess;

  /// No description provided for @autoSyncKeepaliveExpired.
  ///
  /// In zh, this message translates to:
  /// **'自动同步已过期，请重新开启'**
  String get autoSyncKeepaliveExpired;

  /// No description provided for @autoSyncKeepaliveDisabled.
  ///
  /// In zh, this message translates to:
  /// **'服务端暂未开放手动保活。'**
  String get autoSyncKeepaliveDisabled;

  /// No description provided for @autoSyncKeepalivePolicy.
  ///
  /// In zh, this message translates to:
  /// **'手动保活成功后，保活时间会更新为本次操作的 7 天后。'**
  String get autoSyncKeepalivePolicy;

  /// No description provided for @featureAutoSync.
  ///
  /// In zh, this message translates to:
  /// **'自动同步'**
  String get featureAutoSync;

  /// No description provided for @featureQuickSyncDailyAt0000And.
  ///
  /// In zh, this message translates to:
  /// **'每天北京时间 0 点和 12 点自动快速同步'**
  String get featureQuickSyncDailyAt0000And;

  /// No description provided for @featureRefreshCachedData.
  ///
  /// In zh, this message translates to:
  /// **'拉取成绩并更新数据'**
  String get featureRefreshCachedData;

  /// No description provided for @featureFetchAndInitializeAllLocalCachesAgain.
  ///
  /// In zh, this message translates to:
  /// **'拉取所选账号的成绩并重算 Best50，同时更新曲目、定数与标签'**
  String get featureFetchAndInitializeAllLocalCachesAgain;

  /// No description provided for @featureAdvancedRefresh.
  ///
  /// In zh, this message translates to:
  /// **'拉取成绩并更新数据（高级）'**
  String get featureAdvancedRefresh;

  /// No description provided for @featureChooseCachesToRefreshAndTestAPI.
  ///
  /// In zh, this message translates to:
  /// **'按数据类型选择是否强制重新下载，并测试各接口连通性'**
  String get featureChooseCachesToRefreshAndTestAPI;

  /// No description provided for @featureRefreshCabinetPlayCount.
  ///
  /// In zh, this message translates to:
  /// **'同步曲目游玩次数'**
  String get featureRefreshCabinetPlayCount;

  /// No description provided for @featureReadOnlyTheCurrentAccountPlayCount.
  ///
  /// In zh, this message translates to:
  /// **'单独读取当前账号的 PC 数；不会附带同步成绩'**
  String get featureReadOnlyTheCurrentAccountPlayCount;

  /// No description provided for @featureDataBackup.
  ///
  /// In zh, this message translates to:
  /// **'数据备份'**
  String get featureDataBackup;

  /// No description provided for @featureImportOrExportLocalData.
  ///
  /// In zh, this message translates to:
  /// **'导入或导出本地数据'**
  String get featureImportOrExportLocalData;

  /// No description provided for @featureCacheManagement.
  ///
  /// In zh, this message translates to:
  /// **'缓存管理'**
  String get featureCacheManagement;

  /// No description provided for @featureViewAndClearAudioPVAndMaidata.
  ///
  /// In zh, this message translates to:
  /// **'查看并清理音源、PV、maidata 缓存'**
  String get featureViewAndClearAudioPVAndMaidata;

  /// No description provided for @featureSystemSettings.
  ///
  /// In zh, this message translates to:
  /// **'系统设置'**
  String get featureSystemSettings;

  /// No description provided for @featureAdjustThemeBackgroundInteractionsAndSync.
  ///
  /// In zh, this message translates to:
  /// **'调整主题、背景图、交互与同步选项'**
  String get featureAdjustThemeBackgroundInteractionsAndSync;

  /// No description provided for @featureLoadingQuotes.
  ///
  /// In zh, this message translates to:
  /// **'加载语录管理'**
  String get featureLoadingQuotes;

  /// No description provided for @featureChooseQuotesShownWhileLoading.
  ///
  /// In zh, this message translates to:
  /// **'选择加载时展示的语录'**
  String get featureChooseQuotesShownWhileLoading;

  /// No description provided for @featureServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'服务器状态'**
  String get featureServerStatus;

  /// No description provided for @featureViewMaimaiServiceStatus.
  ///
  /// In zh, this message translates to:
  /// **'查看舞萌服务状态'**
  String get featureViewMaimaiServiceStatus;

  /// No description provided for @featureExportLogs.
  ///
  /// In zh, this message translates to:
  /// **'打印日志'**
  String get featureExportLogs;

  /// No description provided for @featureExportRecentLogsForTroubleshooting.
  ///
  /// In zh, this message translates to:
  /// **'导出最近运行日志，方便排查问题'**
  String get featureExportRecentLogsForTroubleshooting;

  /// No description provided for @featureRecentComments.
  ///
  /// In zh, this message translates to:
  /// **'最近评论'**
  String get featureRecentComments;

  /// No description provided for @featureViewRecentCommunityComments.
  ///
  /// In zh, this message translates to:
  /// **'查看社区最近评论'**
  String get featureViewRecentCommunityComments;

  /// No description provided for @featureRecentRatings.
  ///
  /// In zh, this message translates to:
  /// **'最近评分'**
  String get featureRecentRatings;

  /// No description provided for @featureViewRecentCommunityRatings.
  ///
  /// In zh, this message translates to:
  /// **'查看社区最近评分'**
  String get featureViewRecentCommunityRatings;

  /// No description provided for @featureCheckForUpdates.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get featureCheckForUpdates;

  /// No description provided for @featureCheckForANewerAppVersion.
  ///
  /// In zh, this message translates to:
  /// **'检查应用是否有新版本'**
  String get featureCheckForANewerAppVersion;

  /// No description provided for @featureAppStoreUpdateSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'在 App Store 中管理应用更新'**
  String get featureAppStoreUpdateSubtitle;

  /// No description provided for @featureAboutTheApp.
  ///
  /// In zh, this message translates to:
  /// **'关于 APP'**
  String get featureAboutTheApp;

  /// No description provided for @featureViewProjectAndVersionInformation.
  ///
  /// In zh, this message translates to:
  /// **'了解项目与版本信息'**
  String get featureViewProjectAndVersionInformation;

  /// No description provided for @featureOfficialWebsite.
  ///
  /// In zh, this message translates to:
  /// **'访问官方网站'**
  String get featureOfficialWebsite;

  /// No description provided for @featureVisitTheProjectAtChiffonmaiCloud.
  ///
  /// In zh, this message translates to:
  /// **'前往 chiffonmai.cloud 查看项目主页'**
  String get featureVisitTheProjectAtChiffonmaiCloud;

  /// No description provided for @featureRelatedProjects.
  ///
  /// In zh, this message translates to:
  /// **'查看友情链接'**
  String get featureRelatedProjects;

  /// No description provided for @featureDiscoverCommunityProjects.
  ///
  /// In zh, this message translates to:
  /// **'发现同好项目'**
  String get featureDiscoverCommunityProjects;

  /// No description provided for @featureReportAnIssue.
  ///
  /// In zh, this message translates to:
  /// **'反馈中心'**
  String get featureReportAnIssue;

  /// No description provided for @featureReportProblemsYouEncounter.
  ///
  /// In zh, this message translates to:
  /// **'反馈使用中遇到的问题'**
  String get featureReportProblemsYouEncounter;

  /// No description provided for @featureJoinTheQQGroup.
  ///
  /// In zh, this message translates to:
  /// **'加入 QQ 群'**
  String get featureJoinTheQQGroup;

  /// No description provided for @featureOpenTheOfficialCommunityGroup.
  ///
  /// In zh, this message translates to:
  /// **'一键跳转官方交流群'**
  String get featureOpenTheOfficialCommunityGroup;

  /// No description provided for @featureSurvey.
  ///
  /// In zh, this message translates to:
  /// **'问卷调查'**
  String get featureSurvey;

  /// No description provided for @featureHelpImproveChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'助力 ChiffonMai 更上一层楼'**
  String get featureHelpImproveChiffonMai;

  /// No description provided for @featureSupportDevelopment.
  ///
  /// In zh, this message translates to:
  /// **'支持开发者'**
  String get featureSupportDevelopment;

  /// No description provided for @featureSupportContinuedProjectUpdates.
  ///
  /// In zh, this message translates to:
  /// **'支持项目持续更新'**
  String get featureSupportContinuedProjectUpdates;

  /// No description provided for @featureLibrary.
  ///
  /// In zh, this message translates to:
  /// **'曲库'**
  String get featureLibrary;

  /// No description provided for @featureSearchSongsBrowseInformationAndRecognizeImages.
  ///
  /// In zh, this message translates to:
  /// **'搜索乐曲、浏览资料与图像识别'**
  String get featureSearchSongsBrowseInformationAndRecognizeImages;

  /// No description provided for @featureSiteWideTotalFittedRatingRanking.
  ///
  /// In zh, this message translates to:
  /// **'拟合总 Rating 站内排行'**
  String get featureSiteWideTotalFittedRatingRanking;

  /// No description provided for @featureRankAllScoresByAverageDXScore.
  ///
  /// In zh, this message translates to:
  /// **'按全量成绩的平均DX分数达成率排名'**
  String get featureRankAllScoresByAverageDXScore;

  /// No description provided for @featureScores.
  ///
  /// In zh, this message translates to:
  /// **'成绩'**
  String get featureScores;

  /// No description provided for @featureBrowseScoresImprovementsRankingsAndProgress.
  ///
  /// In zh, this message translates to:
  /// **'查成绩、看提升、比排名与追踪进度'**
  String get featureBrowseScoresImprovementsRankingsAndProgress;

  /// No description provided for @featureAllFeatures.
  ///
  /// In zh, this message translates to:
  /// **'全部功能'**
  String get featureAllFeatures;

  /// No description provided for @featureStarAFeatureToAddItTo.
  ///
  /// In zh, this message translates to:
  /// **'点星标加入首页「常用」'**
  String get featureStarAFeatureToAddItTo;

  /// No description provided for @featureChallengeYourMelodyMemoryWithReversedClips.
  ///
  /// In zh, this message translates to:
  /// **'听倒放的歌曲片段，挑战旋律记忆'**
  String get featureChallengeYourMelodyMemoryWithReversedClips;

  /// No description provided for @featureChangeBothSpeedAndPitchForA.
  ///
  /// In zh, this message translates to:
  /// **'速度与音高一起变化，换个耳朵听歌'**
  String get featureChangeBothSpeedAndPitchForA;

  /// No description provided for @featureSyncScoresOnADailySchedule.
  ///
  /// In zh, this message translates to:
  /// **'每天定时同步成绩，解放双手'**
  String get featureSyncScoresOnADailySchedule;

  /// No description provided for @featureMe.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get featureMe;

  /// No description provided for @featureAccountsSyncBackupAndAppPreferences.
  ///
  /// In zh, this message translates to:
  /// **'账号、同步、备份与应用偏好'**
  String get featureAccountsSyncBackupAndAppPreferences;

  /// No description provided for @featureSharedRulesAndSettingsForEachMode.
  ///
  /// In zh, this message translates to:
  /// **'共用规则与各模式的专属设置'**
  String get featureSharedRulesAndSettingsForEachMode;

  /// No description provided for @featureHome.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get featureHome;

  /// No description provided for @featurePlay.
  ///
  /// In zh, this message translates to:
  /// **'游玩'**
  String get featurePlay;

  /// No description provided for @featureArcade.
  ///
  /// In zh, this message translates to:
  /// **'出勤'**
  String get featureArcade;

  /// No description provided for @featureCasual.
  ///
  /// In zh, this message translates to:
  /// **'休闲'**
  String get featureCasual;

  /// No description provided for @featureChooseSongsPlanPracticeAndFindArcades.
  ///
  /// In zh, this message translates to:
  /// **'选曲、安排练习与查找机厅'**
  String get featureChooseSongsPlanPracticeAndFindArcades;

  /// No description provided for @featureSongQuizzesMusicAndCustomCharts.
  ///
  /// In zh, this message translates to:
  /// **'猜歌挑战、听歌与自定义谱面播放'**
  String get featureSongQuizzesMusicAndCustomCharts;

  /// No description provided for @featureSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get featureSystem;

  /// No description provided for @featureBuildingCoverIndex.
  ///
  /// In zh, this message translates to:
  /// **'正在构建曲绘索引…'**
  String get featureBuildingCoverIndex;

  /// No description provided for @featureAnotherTaskIsRunningPleaseWait.
  ///
  /// In zh, this message translates to:
  /// **'正在处理其它任务，请稍候'**
  String get featureAnotherTaskIsRunningPleaseWait;

  /// No description provided for @featureLeaderboards.
  ///
  /// In zh, this message translates to:
  /// **'排行榜'**
  String get featureLeaderboards;

  /// No description provided for @featureTotalFittedRating.
  ///
  /// In zh, this message translates to:
  /// **'拟合总 Rating'**
  String get featureTotalFittedRating;

  /// No description provided for @featureAverageAchievement.
  ///
  /// In zh, this message translates to:
  /// **'平均达成率'**
  String get featureAverageAchievement;

  /// No description provided for @featureAverageDXScoreRate.
  ///
  /// In zh, this message translates to:
  /// **'平均DX分数达成率'**
  String get featureAverageDXScoreRate;

  /// No description provided for @featureSpecial.
  ///
  /// In zh, this message translates to:
  /// **'特殊'**
  String get featureSpecial;

  /// No description provided for @featureCalculators2.
  ///
  /// In zh, this message translates to:
  /// **'计算工具'**
  String get featureCalculators2;

  /// No description provided for @featureFindScoresTitleConstantOrSongID.
  ///
  /// In zh, this message translates to:
  /// **'查成绩：曲名、定数、曲目 ID'**
  String get featureFindScoresTitleConstantOrSongID;

  /// No description provided for @featureRefreshDataToSeeYourBest35And.
  ///
  /// In zh, this message translates to:
  /// **'刷新数据后这里会显示 Best35 与 Best15'**
  String get featureRefreshDataToSeeYourBest35And;

  /// No description provided for @featureFitted.
  ///
  /// In zh, this message translates to:
  /// **'拟合'**
  String get featureFitted;

  /// No description provided for @featureCustom.
  ///
  /// In zh, this message translates to:
  /// **'个性化'**
  String get featureCustom;

  /// No description provided for @featureCustomFitted.
  ///
  /// In zh, this message translates to:
  /// **'个性化拟合'**
  String get featureCustomFitted;

  /// No description provided for @featureIdeal.
  ///
  /// In zh, this message translates to:
  /// **'理想'**
  String get featureIdeal;

  /// No description provided for @featureCreate.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get featureCreate;

  /// No description provided for @featureScoreImprovements.
  ///
  /// In zh, this message translates to:
  /// **'成绩提升'**
  String get featureScoreImprovements;

  /// No description provided for @featureRecordsBeginAfterSyncing.
  ///
  /// In zh, this message translates to:
  /// **'同步后开始记录'**
  String get featureRecordsBeginAfterSyncing;

  /// No description provided for @featureDailyHistory.
  ///
  /// In zh, this message translates to:
  /// **'按日回顾'**
  String get featureDailyHistory;

  /// No description provided for @featureThemeAndNavigationSettings.
  ///
  /// In zh, this message translates to:
  /// **'主题与导航设置'**
  String get featureThemeAndNavigationSettings;

  /// No description provided for @featureSyncDataInMe.
  ///
  /// In zh, this message translates to:
  /// **'前往「我的」同步数据'**
  String get featureSyncDataInMe;

  /// No description provided for @featureNoMatchingFeatures.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配的功能'**
  String get featureNoMatchingFeatures;

  /// No description provided for @featureNoFeaturesFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的功能'**
  String get featureNoFeaturesFound;

  /// No description provided for @featureFavorites.
  ///
  /// In zh, this message translates to:
  /// **'常用'**
  String get featureFavorites;

  /// No description provided for @featureDragToReorderTapOrDragTo.
  ///
  /// In zh, this message translates to:
  /// **'拖动图标调整顺序；点叉号或拖到删除区域可移除收藏'**
  String get featureDragToReorderTapOrDragTo;

  /// No description provided for @featureStarFeaturesInAnyCategoryToShow.
  ///
  /// In zh, this message translates to:
  /// **'点击分类中的 ⭐ 星标即可收藏功能，收藏后直接显示在此处'**
  String get featureStarFeaturesInAnyCategoryToShow;

  /// No description provided for @featureFinishEditingFavorites.
  ///
  /// In zh, this message translates to:
  /// **'完成收藏功能编辑'**
  String get featureFinishEditingFavorites;

  /// No description provided for @featureEditFavorites.
  ///
  /// In zh, this message translates to:
  /// **'编辑收藏功能'**
  String get featureEditFavorites;

  /// No description provided for @featureDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get featureDone;

  /// No description provided for @featureEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get featureEdit;

  /// No description provided for @featureReleaseToRemove.
  ///
  /// In zh, this message translates to:
  /// **'松手移除收藏'**
  String get featureReleaseToRemove;

  /// No description provided for @featureDragHereToRemove.
  ///
  /// In zh, this message translates to:
  /// **'拖到这里移除收藏'**
  String get featureDragHereToRemove;

  /// No description provided for @featureRemoveFavorite.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get featureRemoveFavorite;

  /// No description provided for @featureFavoriteFeature.
  ///
  /// In zh, this message translates to:
  /// **'收藏功能'**
  String get featureFavoriteFeature;

  /// No description provided for @featureSearchFeaturesOrKeywords.
  ///
  /// In zh, this message translates to:
  /// **'搜索功能名称或关键词'**
  String get featureSearchFeaturesOrKeywords;

  /// No description provided for @featureSearchSongTitlesAliasesOrIDs.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌名、别名、歌曲 ID…'**
  String get featureSearchSongTitlesAliasesOrIDs;

  /// No description provided for @featureSearchFeaturesOrSongs.
  ///
  /// In zh, this message translates to:
  /// **'搜索功能或歌曲'**
  String get featureSearchFeaturesOrSongs;

  /// No description provided for @featureSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜点什么...'**
  String get featureSearch;

  /// No description provided for @featureClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get featureClear;

  /// No description provided for @featureSearch2.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get featureSearch2;

  /// No description provided for @featureCloseSearch.
  ///
  /// In zh, this message translates to:
  /// **'收起搜索'**
  String get featureCloseSearch;

  /// No description provided for @featureClearInput.
  ///
  /// In zh, this message translates to:
  /// **'清除输入'**
  String get featureClearInput;

  /// No description provided for @featureClearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get featureClearSearch;

  /// No description provided for @featureSearchHistory.
  ///
  /// In zh, this message translates to:
  /// **'搜索历史'**
  String get featureSearchHistory;

  /// No description provided for @featureLoadingSearchHistory.
  ///
  /// In zh, this message translates to:
  /// **'正在读取搜索历史…'**
  String get featureLoadingSearchHistory;

  /// No description provided for @featureNoSearchHistory.
  ///
  /// In zh, this message translates to:
  /// **'暂无搜索历史'**
  String get featureNoSearchHistory;

  /// No description provided for @featureDeleteThisSearchEntry.
  ///
  /// In zh, this message translates to:
  /// **'删除这条搜索历史'**
  String get featureDeleteThisSearchEntry;

  /// No description provided for @featureCouldNotUpdateSearchHistoryTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'搜索历史更新失败，请重试'**
  String get featureCouldNotUpdateSearchHistoryTryAgain;

  /// No description provided for @featureSearchSongTitlesOnly.
  ///
  /// In zh, this message translates to:
  /// **'只按歌名搜索'**
  String get featureSearchSongTitlesOnly;

  /// No description provided for @featureTitleBPMCharterArtistAliasID.
  ///
  /// In zh, this message translates to:
  /// **'歌名/BPM/谱师/曲师/别名/歌曲ID/...'**
  String get featureTitleBPMCharterArtistAliasID;

  /// No description provided for @featureTitleAliasIDArtistCharterBPM.
  ///
  /// In zh, this message translates to:
  /// **'曲名、别名、ID、曲师、谱师、BPM'**
  String get featureTitleAliasIDArtistCharterBPM;

  /// No description provided for @featureEnterAKeywordToFindSongs.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词搜索歌曲'**
  String get featureEnterAKeywordToFindSongs;

  /// No description provided for @featureNoMatchingSongs.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配的歌曲'**
  String get featureNoMatchingSongs;

  /// No description provided for @featureSongs.
  ///
  /// In zh, this message translates to:
  /// **'歌曲'**
  String get featureSongs;

  /// No description provided for @featureThemeSettings.
  ///
  /// In zh, this message translates to:
  /// **'主题设置'**
  String get featureThemeSettings;

  /// No description provided for @featureMoreSettings.
  ///
  /// In zh, this message translates to:
  /// **'更多设置'**
  String get featureMoreSettings;

  /// No description provided for @featureCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get featureCancel;

  /// No description provided for @featureOK.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get featureOK;

  /// No description provided for @featureClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get featureClose;

  /// No description provided for @featureGotIt.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get featureGotIt;

  /// No description provided for @featureNotice.
  ///
  /// In zh, this message translates to:
  /// **'提示'**
  String get featureNotice;

  /// No description provided for @featureOperationFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败'**
  String get featureOperationFailed;

  /// No description provided for @featureUnknownError.
  ///
  /// In zh, this message translates to:
  /// **'未知错误'**
  String get featureUnknownError;

  /// No description provided for @featureDialog.
  ///
  /// In zh, this message translates to:
  /// **'对话框'**
  String get featureDialog;

  /// No description provided for @featureNoDetailsAvailable.
  ///
  /// In zh, this message translates to:
  /// **'暂无详情'**
  String get featureNoDetailsAvailable;

  /// No description provided for @featureUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时未知'**
  String get featureUnknown;

  /// No description provided for @featureOff.
  ///
  /// In zh, this message translates to:
  /// **'未开启'**
  String get featureOff;

  /// No description provided for @featureWaitingForUpstream.
  ///
  /// In zh, this message translates to:
  /// **'等待同步服务'**
  String get featureWaitingForUpstream;

  /// No description provided for @featureSyncing.
  ///
  /// In zh, this message translates to:
  /// **'同步中'**
  String get featureSyncing;

  /// No description provided for @featureOn.
  ///
  /// In zh, this message translates to:
  /// **'已开启'**
  String get featureOn;

  /// No description provided for @featureLastRunIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'上次未完成'**
  String get featureLastRunIncomplete;

  /// No description provided for @featureUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'已是最新'**
  String get featureUpToDate;

  /// No description provided for @featureLoading.
  ///
  /// In zh, this message translates to:
  /// **'读取中…'**
  String get featureLoading;

  /// No description provided for @featureCheckingSyncStatus.
  ///
  /// In zh, this message translates to:
  /// **'正在获取同步状态'**
  String get featureCheckingSyncStatus;

  /// No description provided for @featureStatusUnknown.
  ///
  /// In zh, this message translates to:
  /// **'状态未知'**
  String get featureStatusUnknown;

  /// No description provided for @featureTemporarilyUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时读取不到'**
  String get featureTemporarilyUnavailable;

  /// No description provided for @featureTapToSetUp.
  ///
  /// In zh, this message translates to:
  /// **'点这里设置'**
  String get featureTapToSetUp;

  /// No description provided for @featureUnavailableRetryingShortly.
  ///
  /// In zh, this message translates to:
  /// **'暂时读取不到，稍后自动重试'**
  String get featureUnavailableRetryingShortly;

  /// No description provided for @featureCheckingServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'正在获取服务器状态'**
  String get featureCheckingServerStatus;

  /// No description provided for @featureSyncing2.
  ///
  /// In zh, this message translates to:
  /// **'正在同步…'**
  String get featureSyncing2;

  /// No description provided for @featureReadingCabinetScores.
  ///
  /// In zh, this message translates to:
  /// **'读取机台成绩…'**
  String get featureReadingCabinetScores;

  /// No description provided for @featureCheckingForUpdates.
  ///
  /// In zh, this message translates to:
  /// **'正在检查更新...'**
  String get featureCheckingForUpdates;

  /// No description provided for @featureCouldNotCheckForUpdates.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败'**
  String get featureCouldNotCheckForUpdates;

  /// No description provided for @featureCheckYourConnectionAndTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'请检查网络连接后重试'**
  String get featureCheckYourConnectionAndTryAgain;

  /// No description provided for @featureCopyDownloadLink.
  ///
  /// In zh, this message translates to:
  /// **'复制下载链接'**
  String get featureCopyDownloadLink;

  /// No description provided for @featureDownloadLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'下载链接已复制到剪贴板'**
  String get featureDownloadLinkCopied;

  /// No description provided for @featureUpdateAvailable.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get featureUpdateAvailable;

  /// No description provided for @featureNewVersion.
  ///
  /// In zh, this message translates to:
  /// **'新版本'**
  String get featureNewVersion;

  /// No description provided for @featureSignedInForOCRAndMaimaiScore.
  ///
  /// In zh, this message translates to:
  /// **'已登录，可用于 OCR 与 maimai Score Hub 功能'**
  String get featureSignedInForOCRAndMaimaiScore;

  /// No description provided for @featureSignedInOCRAndMaimaiScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'登录成功，可用于 OCR 与 maimai Score Hub 功能'**
  String get featureSignedInOCRAndMaimaiScoreHub;

  /// No description provided for @featureRainbow.
  ///
  /// In zh, this message translates to:
  /// **'彩'**
  String get featureRainbow;

  /// No description provided for @featurePlatinum.
  ///
  /// In zh, this message translates to:
  /// **'白金'**
  String get featurePlatinum;

  /// No description provided for @featureGold.
  ///
  /// In zh, this message translates to:
  /// **'金'**
  String get featureGold;

  /// No description provided for @featureSilver.
  ///
  /// In zh, this message translates to:
  /// **'银'**
  String get featureSilver;

  /// No description provided for @featureBronze.
  ///
  /// In zh, this message translates to:
  /// **'铜'**
  String get featureBronze;

  /// No description provided for @featurePurple.
  ///
  /// In zh, this message translates to:
  /// **'紫'**
  String get featurePurple;

  /// No description provided for @featureRed.
  ///
  /// In zh, this message translates to:
  /// **'红'**
  String get featureRed;

  /// No description provided for @featureOrange.
  ///
  /// In zh, this message translates to:
  /// **'橙'**
  String get featureOrange;

  /// No description provided for @featureGreen.
  ///
  /// In zh, this message translates to:
  /// **'绿'**
  String get featureGreen;

  /// No description provided for @featureBlue.
  ///
  /// In zh, this message translates to:
  /// **'蓝'**
  String get featureBlue;

  /// No description provided for @featureWhite.
  ///
  /// In zh, this message translates to:
  /// **'白'**
  String get featureWhite;

  /// No description provided for @homeWelcome.
  ///
  /// In zh, this message translates to:
  /// **'欢迎回来，{name}'**
  String homeWelcome(String name);

  /// No description provided for @homeSwitchSource.
  ///
  /// In zh, this message translates to:
  /// **'切换数据源，当前 {source}'**
  String homeSwitchSource(String source);

  /// No description provided for @homeTotalRatingAction.
  ///
  /// In zh, this message translates to:
  /// **'总 Rating {rating}，拉取成绩并更新数据'**
  String homeTotalRatingAction(String rating);

  /// No description provided for @homeFeatureCount.
  ///
  /// In zh, this message translates to:
  /// **'功能（{count}）'**
  String homeFeatureCount(int count);

  /// No description provided for @homeAllFeatureCount.
  ///
  /// In zh, this message translates to:
  /// **'全部功能（{count}）'**
  String homeAllFeatureCount(int count);

  /// No description provided for @homeResultCount.
  ///
  /// In zh, this message translates to:
  /// **'搜索结果（{count}）'**
  String homeResultCount(int count);

  /// No description provided for @homeSongCount.
  ///
  /// In zh, this message translates to:
  /// **'歌曲（{count}）'**
  String homeSongCount(int count);

  /// No description provided for @homeSongCountLimited.
  ///
  /// In zh, this message translates to:
  /// **'歌曲（{count}，显示前 {limit} 首）'**
  String homeSongCountLimited(int count, int limit);

  /// No description provided for @homeRemoveFavorite.
  ///
  /// In zh, this message translates to:
  /// **'移除收藏：{name}'**
  String homeRemoveFavorite(String name);

  /// No description provided for @hubRatingRecords.
  ///
  /// In zh, this message translates to:
  /// **'最新 {rating} · 共 {count} 次记录'**
  String hubRatingRecords(int rating, int count);

  /// No description provided for @hubFeaturesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个功能'**
  String hubFeaturesCount(int count);

  /// No description provided for @hubCoverIndexFailed.
  ///
  /// In zh, this message translates to:
  /// **'曲绘索引构建失败：{error}'**
  String hubCoverIndexFailed(String error);

  /// No description provided for @hubOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'打开失败：{error}'**
  String hubOpenFailed(String error);

  /// No description provided for @hubLinkUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接：{name}'**
  String hubLinkUnavailable(String name);

  /// No description provided for @hubJoinGroup.
  ///
  /// In zh, this message translates to:
  /// **'一键跳转官方交流群（{number}）'**
  String hubJoinGroup(String number);

  /// No description provided for @hubUpdateReleased.
  ///
  /// In zh, this message translates to:
  /// **'{version} 已发布，点击查看更新内容'**
  String hubUpdateReleased(String version);

  /// No description provided for @homeSyncSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'提交 {count} 条'**
  String homeSyncSubmitted(int count);

  /// No description provided for @homeSyncIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个未完成'**
  String homeSyncIncomplete(int count);

  /// No description provided for @homeSyncSources.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个数据源'**
  String homeSyncSources(int count);

  /// No description provided for @homeSyncSourcesWaiting.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个数据源 · 等待执行'**
  String homeSyncSourcesWaiting(int count);

  /// No description provided for @homeSyncUpload.
  ///
  /// In zh, this message translates to:
  /// **'上传 {completed}/{total} 条'**
  String homeSyncUpload(int completed, int total);

  /// No description provided for @homeSyncReadPage.
  ///
  /// In zh, this message translates to:
  /// **'读取机台成绩 · 第 {page} 页'**
  String homeSyncReadPage(int page);

  /// No description provided for @homeServerHealthy.
  ///
  /// In zh, this message translates to:
  /// **'{healthy}/{total} 正常'**
  String homeServerHealthy(int healthy, int total);

  /// No description provided for @homeTodayAt.
  ///
  /// In zh, this message translates to:
  /// **'今天 {time}'**
  String homeTodayAt(String time);

  /// No description provided for @homeInitWorking.
  ///
  /// In zh, this message translates to:
  /// **'正在初始化应用数据，请稍候...'**
  String get homeInitWorking;

  /// No description provided for @homeInitFinished.
  ///
  /// In zh, this message translates to:
  /// **'数据初始化完成！总耗时 {duration}'**
  String homeInitFinished(String duration);

  /// No description provided for @homeInitFailed.
  ///
  /// In zh, this message translates to:
  /// **'初始化失败：{error}\n建议检查网络连接后重启应用'**
  String homeInitFailed(String error);

  /// No description provided for @featureHubSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'已登录，可直接使用 OCR；点击可重新登录'**
  String get featureHubSignedIn;

  /// No description provided for @featureFish.
  ///
  /// In zh, this message translates to:
  /// **'水鱼'**
  String get featureFish;

  /// No description provided for @featureLxns.
  ///
  /// In zh, this message translates to:
  /// **'落雪'**
  String get featureLxns;

  /// No description provided for @featureServerNormal.
  ///
  /// In zh, this message translates to:
  /// **'服务正常'**
  String get featureServerNormal;

  /// No description provided for @featureServerAbnormal.
  ///
  /// In zh, this message translates to:
  /// **'服务异常'**
  String get featureServerAbnormal;

  /// No description provided for @featureTapCommunityAppearance.
  ///
  /// In zh, this message translates to:
  /// **'点击选择社区装扮'**
  String get featureTapCommunityAppearance;

  /// No description provided for @featureManageAccountBelow.
  ///
  /// In zh, this message translates to:
  /// **'可按需在下方管理账号数据'**
  String get featureManageAccountBelow;

  /// No description provided for @featureCollapseProfile.
  ///
  /// In zh, this message translates to:
  /// **'切换为简略信息'**
  String get featureCollapseProfile;

  /// No description provided for @featureExpandProfile.
  ///
  /// In zh, this message translates to:
  /// **'展开详细信息'**
  String get featureExpandProfile;

  /// No description provided for @featureSynced.
  ///
  /// In zh, this message translates to:
  /// **'已同步'**
  String get featureSynced;

  /// No description provided for @featureSyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'同步失败'**
  String get featureSyncFailed;

  /// No description provided for @featurePendingSync.
  ///
  /// In zh, this message translates to:
  /// **'待同步'**
  String get featurePendingSync;

  /// No description provided for @featureLocalOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅本机'**
  String get featureLocalOnly;

  /// No description provided for @featureLoadingGrowth.
  ///
  /// In zh, this message translates to:
  /// **'正在读取成长记录…'**
  String get featureLoadingGrowth;

  /// No description provided for @featureGrowthRules.
  ///
  /// In zh, this message translates to:
  /// **'成长规则'**
  String get featureGrowthRules;

  /// No description provided for @featureSyncProgress.
  ///
  /// In zh, this message translates to:
  /// **'同步进行中，请稍候…'**
  String get featureSyncProgress;

  /// No description provided for @featurePreparing.
  ///
  /// In zh, this message translates to:
  /// **'正在准备…'**
  String get featurePreparing;

  /// No description provided for @homeStreak.
  ///
  /// In zh, this message translates to:
  /// **'连续签到 {days} 天'**
  String homeStreak(int days);

  /// No description provided for @homeTrophyId.
  ///
  /// In zh, this message translates to:
  /// **'称号 #{id}'**
  String homeTrophyId(String id);

  /// No description provided for @xpCenter.
  ///
  /// In zh, this message translates to:
  /// **'成长中心'**
  String get xpCenter;

  /// No description provided for @xpToday.
  ///
  /// In zh, this message translates to:
  /// **'今日经验'**
  String get xpToday;

  /// No description provided for @xpHistory.
  ///
  /// In zh, this message translates to:
  /// **'最近 40 笔'**
  String get xpHistory;

  /// No description provided for @xpPost.
  ///
  /// In zh, this message translates to:
  /// **'首次发表评论'**
  String get xpPost;

  /// No description provided for @xpRate.
  ///
  /// In zh, this message translates to:
  /// **'首次给谱面评分'**
  String get xpRate;

  /// No description provided for @xpCheckin.
  ///
  /// In zh, this message translates to:
  /// **'每日签到'**
  String get xpCheckin;

  /// No description provided for @xpSync.
  ///
  /// In zh, this message translates to:
  /// **'首次刷新成绩'**
  String get xpSync;

  /// No description provided for @xpBest.
  ///
  /// In zh, this message translates to:
  /// **'刷新谱面纪录'**
  String get xpBest;

  /// No description provided for @xpRating.
  ///
  /// In zh, this message translates to:
  /// **'Rating 提升'**
  String get xpRating;

  /// No description provided for @xpQuiz.
  ///
  /// In zh, this message translates to:
  /// **'单人猜对'**
  String get xpQuiz;

  /// No description provided for @xpMulti.
  ///
  /// In zh, this message translates to:
  /// **'多人完赛'**
  String get xpMulti;

  /// No description provided for @xpBug.
  ///
  /// In zh, this message translates to:
  /// **'问题已解决'**
  String get xpBug;

  /// No description provided for @xpFeature.
  ///
  /// In zh, this message translates to:
  /// **'建议已实现'**
  String get xpFeature;

  /// No description provided for @xpFailed.
  ///
  /// In zh, this message translates to:
  /// **'经验暂时无法确认。请检查网络和登录状态，再打开成长中心核对记录。'**
  String get xpFailed;

  /// No description provided for @xpReceived.
  ///
  /// In zh, this message translates to:
  /// **'本次额外获得 {points} 经验'**
  String xpReceived(String points);

  /// No description provided for @xpSubmit.
  ///
  /// In zh, this message translates to:
  /// **'登录后首次提交'**
  String get xpSubmit;

  /// No description provided for @xpWeek.
  ///
  /// In zh, this message translates to:
  /// **'每周委托'**
  String get xpWeek;

  /// No description provided for @xpDays.
  ///
  /// In zh, this message translates to:
  /// **'累计签到（可核实）'**
  String get xpDays;

  /// No description provided for @xpChallenge.
  ///
  /// In zh, this message translates to:
  /// **'在线猜歌练习（不计经验）'**
  String get xpChallenge;

  /// No description provided for @xpLeft.
  ///
  /// In zh, this message translates to:
  /// **'今日剩余题数'**
  String get xpLeft;

  /// No description provided for @xpArtist.
  ///
  /// In zh, this message translates to:
  /// **'哪首歌的艺术家是'**
  String get xpArtist;

  /// No description provided for @xpGenre.
  ///
  /// In zh, this message translates to:
  /// **'哪首歌属于'**
  String get xpGenre;

  /// No description provided for @xpBpm.
  ///
  /// In zh, this message translates to:
  /// **'哪首歌的 BPM 是'**
  String get xpBpm;

  /// No description provided for @xpCorrect.
  ///
  /// In zh, this message translates to:
  /// **'答对了'**
  String get xpCorrect;

  /// No description provided for @xpMiss.
  ///
  /// In zh, this message translates to:
  /// **'本题未答对，答案为'**
  String get xpMiss;

  /// No description provided for @xpWait.
  ///
  /// In zh, this message translates to:
  /// **'请稍后再试，每题限时 90 秒。'**
  String get xpWait;

  /// No description provided for @xpSurvey.
  ///
  /// In zh, this message translates to:
  /// **'官方问卷'**
  String get xpSurvey;

  /// No description provided for @xpAttendance.
  ///
  /// In zh, this message translates to:
  /// **'签到里程碑'**
  String get xpAttendance;

  /// No description provided for @xpExplore.
  ///
  /// In zh, this message translates to:
  /// **'新增谱面成绩'**
  String get xpExplore;

  /// No description provided for @xpJump.
  ///
  /// In zh, this message translates to:
  /// **'Rating 提升 50'**
  String get xpJump;

  /// No description provided for @xpPlan.
  ///
  /// In zh, this message translates to:
  /// **'想玩谱面进步'**
  String get xpPlan;

  /// No description provided for @xpGoal.
  ///
  /// In zh, this message translates to:
  /// **'达成想玩目标'**
  String get xpGoal;

  /// No description provided for @xpLongGoal.
  ///
  /// In zh, this message translates to:
  /// **'长期目标'**
  String get xpLongGoal;

  /// No description provided for @xpLibrary.
  ///
  /// In zh, this message translates to:
  /// **'游玩谱面里程碑'**
  String get xpLibrary;

  /// No description provided for @xpBand.
  ///
  /// In zh, this message translates to:
  /// **'定数档全 SSS'**
  String get xpBand;

  /// No description provided for @xpStreak.
  ///
  /// In zh, this message translates to:
  /// **'猜歌连胜'**
  String get xpStreak;

  /// No description provided for @xpVariety.
  ///
  /// In zh, this message translates to:
  /// **'三种线索全答对'**
  String get xpVariety;

  /// No description provided for @xpWin.
  ///
  /// In zh, this message translates to:
  /// **'多人独胜'**
  String get xpWin;

  /// No description provided for @xpGroup.
  ///
  /// In zh, this message translates to:
  /// **'四人完赛'**
  String get xpGroup;

  /// No description provided for @xpReview.
  ///
  /// In zh, this message translates to:
  /// **'首次有效评分'**
  String get xpReview;

  /// No description provided for @xpComment.
  ///
  /// In zh, this message translates to:
  /// **'精选评论'**
  String get xpComment;

  /// No description provided for @xpEvent.
  ///
  /// In zh, this message translates to:
  /// **'官方活动'**
  String get xpEvent;

  /// No description provided for @xpGrant.
  ///
  /// In zh, this message translates to:
  /// **'特别贡献'**
  String get xpGrant;

  /// No description provided for @xpPlate.
  ///
  /// In zh, this message translates to:
  /// **'牌子成就'**
  String get xpPlate;

  /// No description provided for @xpCollection.
  ///
  /// In zh, this message translates to:
  /// **'收藏成就'**
  String get xpCollection;

  /// No description provided for @xpCorrection.
  ///
  /// In zh, this message translates to:
  /// **'资料纠错'**
  String get xpCorrection;

  /// No description provided for @xpBonus.
  ///
  /// In zh, this message translates to:
  /// **'每周加成'**
  String get xpBonus;

  /// No description provided for @xpRules.
  ///
  /// In zh, this message translates to:
  /// **'每天自动签到 +50，首次成功刷新本人成绩 +20。每项每天结算一次，无需额外操作。\n\n累计签到 7、30、60、100、180、365、730 天分别额外获得 30、100、150、300、500、1000、2000 经验，中断签到不减经验也不清零累计天数。关联账号的官方问卷每份 30～100，在提交设备结算一次。'**
  String get xpRules;

  /// No description provided for @xpTabHistory.
  ///
  /// In zh, this message translates to:
  /// **'经验明细'**
  String get xpTabHistory;

  /// No description provided for @xpNeedToLevelUp.
  ///
  /// In zh, this message translates to:
  /// **'还差 {points} EXP 升级'**
  String xpNeedToLevelUp(String points);

  /// No description provided for @xpTotalCheckinDays.
  ///
  /// In zh, this message translates to:
  /// **'累计签到 {days} 天'**
  String xpTotalCheckinDays(String days);

  /// No description provided for @xpNextMilestoneTitle.
  ///
  /// In zh, this message translates to:
  /// **'下一里程碑 · 累计 {days} 天'**
  String xpNextMilestoneTitle(String days);

  /// No description provided for @xpNextMilestoneProgress.
  ///
  /// In zh, this message translates to:
  /// **'{current} / {target} 天 · +{reward} EXP'**
  String xpNextMilestoneProgress(String current, String target, String reward);

  /// No description provided for @xpTodayEarned.
  ///
  /// In zh, this message translates to:
  /// **'今日已获 +{points} EXP'**
  String xpTodayEarned(String points);

  /// No description provided for @xpTodayEmpty.
  ///
  /// In zh, this message translates to:
  /// **'今日暂无经验入账'**
  String get xpTodayEmpty;

  /// No description provided for @xpCollapseDetails.
  ///
  /// In zh, this message translates to:
  /// **'收起明细'**
  String get xpCollapseDetails;

  /// No description provided for @xpExpandDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看明细'**
  String get xpExpandDetails;

  /// No description provided for @xpHistoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有经验记录，签到或刷新成绩后会显示在这里。'**
  String get xpHistoryEmpty;

  /// No description provided for @xpHistorySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'最近 40 笔经验记录（按天分组）'**
  String get xpHistorySubtitle;

  /// No description provided for @xpRulesTitle.
  ///
  /// In zh, this message translates to:
  /// **'成长规则'**
  String get xpRulesTitle;

  /// No description provided for @xpRulesSecDailyTitle.
  ///
  /// In zh, this message translates to:
  /// **'日常获取'**
  String get xpRulesSecDailyTitle;

  /// No description provided for @xpRulesSecMilestoneTitle.
  ///
  /// In zh, this message translates to:
  /// **'累计里程碑与问卷'**
  String get xpRulesSecMilestoneTitle;

  /// No description provided for @xpRulesSecResetTitle.
  ///
  /// In zh, this message translates to:
  /// **'重置与升级'**
  String get xpRulesSecResetTitle;

  /// No description provided for @growthRulesBody.
  ///
  /// In zh, this message translates to:
  /// **'按北京时间每天零点重置，各数据源账号分别记录。无需上榜、涨分或参加游戏。Lv.1 升级需 100 经验，之后每级多需 20 点。'**
  String get growthRulesBody;

  /// No description provided for @hubOpenRelatedProject.
  ///
  /// In zh, this message translates to:
  /// **'打开友情链接：{name}'**
  String hubOpenRelatedProject(String name);

  /// No description provided for @hubBusyTask.
  ///
  /// In zh, this message translates to:
  /// **'{task}正在进行中，不能使用本功能'**
  String hubBusyTask(String task);

  /// No description provided for @flowEnterYourAWMCNETTokenFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先输入 AWMC NET Token'**
  String get flowEnterYourAWMCNETTokenFirst;

  /// No description provided for @flowCouldNotSaveYourPersonalKeyTry.
  ///
  /// In zh, this message translates to:
  /// **'密钥未能保存。请核对账号并检查手机剩余空间，再重新粘贴完整密钥。反馈时请勿发送密钥。'**
  String get flowCouldNotSaveYourPersonalKeyTry;

  /// No description provided for @flowCouldNotDisableAutoSyncYourKey.
  ///
  /// In zh, this message translates to:
  /// **'未能关闭自动同步，密钥仍保留。请刷新任务状态，确认关闭成功后再移除密钥。'**
  String get flowCouldNotDisableAutoSyncYourKey;

  /// No description provided for @flowAWMCNETScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 成绩导入 Token'**
  String get flowAWMCNETScoreImportToken;

  /// No description provided for @flowSet.
  ///
  /// In zh, this message translates to:
  /// **'已设置'**
  String get flowSet;

  /// No description provided for @flowNotSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置'**
  String get flowNotSet;

  /// No description provided for @flowVisit.
  ///
  /// In zh, this message translates to:
  /// **'访问'**
  String get flowVisit;

  /// No description provided for @flowToGenerateOrRotateYourTokenAt.
  ///
  /// In zh, this message translates to:
  /// **'，在页面底部生成或轮换Token。'**
  String get flowToGenerateOrRotateYourTokenAt;

  /// No description provided for @flowPasteYourAWMCNETScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'在此粘贴 AWMC NET 成绩导入 Token...'**
  String get flowPasteYourAWMCNETScoreImportToken;

  /// No description provided for @flowClearToken.
  ///
  /// In zh, this message translates to:
  /// **'清除 Token'**
  String get flowClearToken;

  /// No description provided for @flowSignOutFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'登出失败：{p0}'**
  String flowSignOutFailedP0(String p0);

  /// No description provided for @flowSignedOutOfDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'已登出水鱼账号'**
  String get flowSignedOutOfDivingFish;

  /// No description provided for @flowLinkDivingFishAccount.
  ///
  /// In zh, this message translates to:
  /// **'绑定水鱼账号'**
  String get flowLinkDivingFishAccount;

  /// No description provided for @flowRequestAndOpenALoginQRCode.
  ///
  /// In zh, this message translates to:
  /// **'在舞萌|中二公众号请求并打开二维码，扫描后将字符串粘贴到下方：'**
  String get flowRequestAndOpenALoginQRCode;

  /// No description provided for @flowMaimaiDXCHUNITHMLoginQRSGWCMAID.
  ///
  /// In zh, this message translates to:
  /// **'舞萌DX | 中二节奏 登入二维码(SGWCMAID...)'**
  String get flowMaimaiDXCHUNITHMLoginQRSGWCMAID;

  /// No description provided for @flowJoinLeaderboards.
  ///
  /// In zh, this message translates to:
  /// **'参与排行榜'**
  String get flowJoinLeaderboards;

  /// No description provided for @flowRankingDivingFishMasked.
  ///
  /// In zh, this message translates to:
  /// **'你的水鱼账号开启了「对非网页查询的成绩使用掩码」，App 读到的水鱼成绩不准确，暂不能用水鱼数据参与排行榜。可在水鱼查分器网页的个人资料里关闭后再试。'**
  String get flowRankingDivingFishMasked;

  /// No description provided for @songScoreIllegalWarning.
  ///
  /// In zh, this message translates to:
  /// **'这条成绩数据异常：{p0}，不会上传到排行榜。'**
  String songScoreIllegalWarning(String p0);

  /// No description provided for @songScoreIllegalAchievement.
  ///
  /// In zh, this message translates to:
  /// **'达成率超过上限 {p0}%'**
  String songScoreIllegalAchievement(String p0);

  /// No description provided for @songScoreIllegalDx.
  ///
  /// In zh, this message translates to:
  /// **'DX 分数超过谱面上限 {p0}'**
  String songScoreIllegalDx(String p0);

  /// No description provided for @songScoreIllegalUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'谱面尚未在国服上线（{p0}）'**
  String songScoreIllegalUnreleased(String p0);

  /// No description provided for @flowDXScoreMAXOverP0.
  ///
  /// In zh, this message translates to:
  /// **'DX分数（MAX +{p0}）'**
  String flowDXScoreMAXOverP0(String p0);

  /// No description provided for @rankingUploadIncompleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'排行榜上传未完成'**
  String get rankingUploadIncompleteTitle;

  /// No description provided for @rankingUploadIncompleteLead.
  ///
  /// In zh, this message translates to:
  /// **'成绩已刷新并保存。本次排行榜上传未全部完成。'**
  String get rankingUploadIncompleteLead;

  /// No description provided for @participationTitle.
  ///
  /// In zh, this message translates to:
  /// **'账号参与权限'**
  String get participationTitle;

  /// No description provided for @participationNormal.
  ///
  /// In zh, this message translates to:
  /// **'当前账号没有参与限制。'**
  String get participationNormal;

  /// No description provided for @participationLogin.
  ///
  /// In zh, this message translates to:
  /// **'请先登录当前数据源账号，再试一次。'**
  String get participationLogin;

  /// No description provided for @participationUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法核实账号状态，请稍后重新打开。'**
  String get participationUnknown;

  /// No description provided for @participationAppeal.
  ///
  /// In zh, this message translates to:
  /// **'反馈或申请复核'**
  String get participationAppeal;

  /// No description provided for @participationHelp.
  ///
  /// In zh, this message translates to:
  /// **'如有疑问，请前往系统设置的「账号参与权限」申请复核。'**
  String get participationHelp;

  /// No description provided for @participationPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'标题、正文和图片会公开。账号已填入仅开发者可见的联系方式，请勿在公开内容中附上账号、登录凭证或二维码。'**
  String get participationPrivacy;

  /// No description provided for @participationFrozen.
  ///
  /// In zh, this message translates to:
  /// **'账号正在审核，暂时隐藏排名与公开资料，暂停上榜、经验和奖励。仍可同步成绩、评论、评分和联机。'**
  String get participationFrozen;

  /// No description provided for @participationBlocked.
  ///
  /// In zh, this message translates to:
  /// **'管理员已停用该账号的上榜、公开资料、评论、评分、装扮修改、经验与奖励、联机、自动同步和功能许愿。仍可手动同步、查分、浏览和反馈。'**
  String get participationBlocked;

  /// No description provided for @participationDenied.
  ///
  /// In zh, this message translates to:
  /// **'管理员已限制该账号的公共参与和自动同步。仍可手动查分，可在系统设置的「账号参与权限」申请复核。'**
  String get participationDenied;

  /// No description provided for @participationSince.
  ///
  /// In zh, this message translates to:
  /// **'限制开始时间'**
  String get participationSince;

  /// No description provided for @participationUntil.
  ///
  /// In zh, this message translates to:
  /// **'解除时间由管理员复核决定。'**
  String get participationUntil;

  /// No description provided for @rankingGuardFrozen.
  ///
  /// In zh, this message translates to:
  /// **'排行榜上传资格已暂停，正在人工审核。审核期间你在排行榜上的数据会暂时隐藏。'**
  String get rankingGuardFrozen;

  /// No description provided for @rankingGuardBlacklisted.
  ///
  /// In zh, this message translates to:
  /// **'该账号已被禁止参与排行榜。'**
  String get rankingGuardBlacklisted;

  /// No description provided for @rankingGuardUpgradeRequired.
  ///
  /// In zh, this message translates to:
  /// **'请更新到最新版本后再上传排行榜。'**
  String get rankingGuardUpgradeRequired;

  /// No description provided for @rankingGuardRejected.
  ///
  /// In zh, this message translates to:
  /// **'本次排行榜上传已全部拒绝：{p0}。剩余 {p1} 次警告机会，用完后上传资格会被暂停并转人工审核。'**
  String rankingGuardRejected(String p0, String p1);

  /// No description provided for @rankingGuardReasonRating.
  ///
  /// In zh, this message translates to:
  /// **'Rating 超过当前理论值'**
  String get rankingGuardReasonRating;

  /// No description provided for @rankingGuardReasonUnknownSong.
  ///
  /// In zh, this message translates to:
  /// **'包含曲库中不存在的歌曲（{p0}）'**
  String rankingGuardReasonUnknownSong(String p0);

  /// No description provided for @rankingGuardReasonUnreleased.
  ///
  /// In zh, this message translates to:
  /// **'包含尚未上线的歌曲（{p0}）'**
  String rankingGuardReasonUnreleased(String p0);

  /// No description provided for @rankingGuardReasonLevel.
  ///
  /// In zh, this message translates to:
  /// **'难度不存在（{p0}）'**
  String rankingGuardReasonLevel(String p0);

  /// No description provided for @rankingGuardReasonAchievement.
  ///
  /// In zh, this message translates to:
  /// **'达成率超出上限（{p0}）'**
  String rankingGuardReasonAchievement(String p0);

  /// No description provided for @rankingGuardReasonDx.
  ///
  /// In zh, this message translates to:
  /// **'DX 分数超出谱面上限（{p0}）'**
  String rankingGuardReasonDx(String p0);

  /// No description provided for @rankingGuardReasonInvalid.
  ///
  /// In zh, this message translates to:
  /// **'成绩数据无效'**
  String get rankingGuardReasonInvalid;

  /// No description provided for @flowShowNicknameOtherwiseShownAsAnonymous.
  ///
  /// In zh, this message translates to:
  /// **'展示昵称（不勾选则显示为匿名用户）'**
  String get flowShowNicknameOtherwiseShownAsAnonymous;

  /// No description provided for @flowScoresFetchedLinkYourDivingFishAccount.
  ///
  /// In zh, this message translates to:
  /// **'成绩已抓取成功！但要推送到水鱼，需要先绑定你的水鱼账号：'**
  String get flowScoresFetchedLinkYourDivingFishAccount;

  /// No description provided for @flowDivingFishUsername.
  ///
  /// In zh, this message translates to:
  /// **'水鱼用户名'**
  String get flowDivingFishUsername;

  /// No description provided for @flowEnterDivingFishUsername.
  ///
  /// In zh, this message translates to:
  /// **'输入 Diving-Fish 用户名'**
  String get flowEnterDivingFishUsername;

  /// No description provided for @flowDivingFishPassword.
  ///
  /// In zh, this message translates to:
  /// **'水鱼密码'**
  String get flowDivingFishPassword;

  /// No description provided for @flowEnterDivingFishPassword.
  ///
  /// In zh, this message translates to:
  /// **'输入 Diving-Fish 密码'**
  String get flowEnterDivingFishPassword;

  /// No description provided for @flowSyncInProgressPleaseWaitAndAvoid.
  ///
  /// In zh, this message translates to:
  /// **'同步进行中，请耐心等待，不要进行其他操作'**
  String get flowSyncInProgressPleaseWaitAndAvoid;

  /// No description provided for @flowScoresSyncedViewThemOnDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'成绩已同步！可前往水鱼查看'**
  String get flowScoresSyncedViewThemOnDivingFish;

  /// No description provided for @flowOKP0.
  ///
  /// In zh, this message translates to:
  /// **'确定 ({p0})'**
  String flowOKP0(String p0);

  /// No description provided for @flowSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳过'**
  String get flowSkip;

  /// No description provided for @flowLinking.
  ///
  /// In zh, this message translates to:
  /// **'绑定中...'**
  String get flowLinking;

  /// No description provided for @flowLinkAndSync.
  ///
  /// In zh, this message translates to:
  /// **'绑定并同步'**
  String get flowLinkAndSync;

  /// No description provided for @flowDoneP0ScoresSyncedAndLocalData.
  ///
  /// In zh, this message translates to:
  /// **'全部完成！{p0} 条成绩已同步，本地数据已刷新'**
  String flowDoneP0ScoresSyncedAndLocalData(String p0);

  /// No description provided for @flowStartSync.
  ///
  /// In zh, this message translates to:
  /// **'开始同步'**
  String get flowStartSync;

  /// No description provided for @flowPasteTheMaimaiCHUNITHMLoginQRString.
  ///
  /// In zh, this message translates to:
  /// **'请先粘贴舞萌|中二登入二维码字符串'**
  String get flowPasteTheMaimaiCHUNITHMLoginQRString;

  /// No description provided for @flowSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'已登录'**
  String get flowSignedIn;

  /// No description provided for @flowEnterYourDivingFishCredentialsToObtain.
  ///
  /// In zh, this message translates to:
  /// **'输入你的 Diving-Fish 水鱼账号密码以获取 ImportToken：'**
  String get flowEnterYourDivingFishCredentialsToObtain;

  /// No description provided for @flowUsername.
  ///
  /// In zh, this message translates to:
  /// **'用户名'**
  String get flowUsername;

  /// No description provided for @flowDivingFishUsername2.
  ///
  /// In zh, this message translates to:
  /// **'Diving-Fish 用户名'**
  String get flowDivingFishUsername2;

  /// No description provided for @flowPassword.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get flowPassword;

  /// No description provided for @flowDivingFishPassword2.
  ///
  /// In zh, this message translates to:
  /// **'Diving-Fish 密码'**
  String get flowDivingFishPassword2;

  /// No description provided for @flowImportTokenRetrievedAndSaved.
  ///
  /// In zh, this message translates to:
  /// **'ImportToken 已获取并缓存'**
  String get flowImportTokenRetrievedAndSaved;

  /// No description provided for @flowYouCanNowSyncScoresToDiving.
  ///
  /// In zh, this message translates to:
  /// **'现在可以使用\"同步成绩\"功能一键同步到水鱼了'**
  String get flowYouCanNowSyncScoresToDiving;

  /// No description provided for @flowSigningIn.
  ///
  /// In zh, this message translates to:
  /// **'登录中...'**
  String get flowSigningIn;

  /// No description provided for @flowSignIn.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get flowSignIn;

  /// No description provided for @flowDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'数据刷新成功!'**
  String get flowDataRefreshed;

  /// No description provided for @flowDivingFishProfile.
  ///
  /// In zh, this message translates to:
  /// **'水鱼 成绩导入Token'**
  String get flowDivingFishProfile;

  /// No description provided for @flowNotSignedInToDivingFishOnly.
  ///
  /// In zh, this message translates to:
  /// **'未登录水鱼账号，仅显示落雪相关设置'**
  String get flowNotSignedInToDivingFishOnly;

  /// No description provided for @flowNoQQIDFoundRefreshDataOr.
  ///
  /// In zh, this message translates to:
  /// **'未读取到绑定的 QQ 号，请先在水鱼网站绑定 QQ 后重新 OAuth 授权'**
  String get flowNoQQIDFoundRefreshDataOr;

  /// No description provided for @flowAuthorized.
  ///
  /// In zh, this message translates to:
  /// **'已授权'**
  String get flowAuthorized;

  /// No description provided for @flowNotAuthorized.
  ///
  /// In zh, this message translates to:
  /// **'未授权'**
  String get flowNotAuthorized;

  /// No description provided for @flowReadingDivingFishScoresRequiresBrowserAuthorization.
  ///
  /// In zh, this message translates to:
  /// **'读取你的水鱼成绩需要先在浏览器里授权本应用。点下方按钮打开授权链接，登录水鱼并同意即可。'**
  String get flowReadingDivingFishScoresRequiresBrowserAuthorization;

  /// No description provided for @flowDivingFishAuthorization.
  ///
  /// In zh, this message translates to:
  /// **'水鱼授权'**
  String get flowDivingFishAuthorization;

  /// No description provided for @flowAuthorizationOpenedCompleteItInYourBrowser.
  ///
  /// In zh, this message translates to:
  /// **'已打开授权链接，请在浏览器中完成授权后返回查看'**
  String get flowAuthorizationOpenedCompleteItInYourBrowser;

  /// No description provided for @flowCouldNotStartAuthorizationTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'发起授权失败，请稍后重试'**
  String get flowCouldNotStartAuthorizationTryAgain;

  /// No description provided for @flowAuthorizeAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新授权'**
  String get flowAuthorizeAgain;

  /// No description provided for @flowOpenAuthorizationLink.
  ///
  /// In zh, this message translates to:
  /// **'打开授权链接'**
  String get flowOpenAuthorizationLink;

  /// No description provided for @flowLXNSPersonalAPIKey.
  ///
  /// In zh, this message translates to:
  /// **'落雪 API 密钥'**
  String get flowLXNSPersonalAPIKey;

  /// No description provided for @flowVisit2.
  ///
  /// In zh, this message translates to:
  /// **'访问 '**
  String get flowVisit2;

  /// No description provided for @flowAndScrollToTheBottomToGet.
  ///
  /// In zh, this message translates to:
  /// **'，滑到最底部获取密钥。'**
  String get flowAndScrollToTheBottomToGet;

  /// No description provided for @flowPasteYourLXNSPersonalAPIKey.
  ///
  /// In zh, this message translates to:
  /// **'在此粘贴落雪个人 API 密钥...'**
  String get flowPasteYourLXNSPersonalAPIKey;

  /// No description provided for @flowEnterYourAPIKeyFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先输入 API 密钥'**
  String get flowEnterYourAPIKeyFirst;

  /// No description provided for @flowClearKey.
  ///
  /// In zh, this message translates to:
  /// **'清除密钥'**
  String get flowClearKey;

  /// No description provided for @flowRefreshImportToken.
  ///
  /// In zh, this message translates to:
  /// **'刷新 ImportToken'**
  String get flowRefreshImportToken;

  /// No description provided for @flowCouldNotRefreshImportTokenTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'ImportToken 刷新失败，请稍后重试'**
  String get flowCouldNotRefreshImportTokenTryAgain;

  /// No description provided for @flowCopyImportToken.
  ///
  /// In zh, this message translates to:
  /// **'复制 ImportToken'**
  String get flowCopyImportToken;

  /// No description provided for @flowImportTokenCopied.
  ///
  /// In zh, this message translates to:
  /// **'ImportToken 已复制到剪贴板'**
  String get flowImportTokenCopied;

  /// No description provided for @flowConfirmRefresh.
  ///
  /// In zh, this message translates to:
  /// **'确认刷新'**
  String get flowConfirmRefresh;

  /// No description provided for @flowThisClearsAllMaidataCachesAndDownloads.
  ///
  /// In zh, this message translates to:
  /// **'将清除所有已缓存的 maidata 并重新拉取轻量谱面目录，之后单曲将在使用时按需下载。\n\n确定要刷新吗？'**
  String get flowThisClearsAllMaidataCachesAndDownloads;

  /// No description provided for @flowMaidataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'Maidata刷新成功'**
  String get flowMaidataRefreshed;

  /// No description provided for @flowRefreshFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败: {p0}'**
  String flowRefreshFailedP0(String p0);

  /// No description provided for @flowCouldNotOpenABrowserWebsiteLink.
  ///
  /// In zh, this message translates to:
  /// **'无法打开浏览器，官网链接已复制到剪贴板，请粘贴到浏览器访问 {p0}'**
  String flowCouldNotOpenABrowserWebsiteLink(String p0);

  /// No description provided for @flowConfirmSignOut.
  ///
  /// In zh, this message translates to:
  /// **'确认登出'**
  String get flowConfirmSignOut;

  /// No description provided for @flowSigningOutClearsSavedLoginDetailsAnd.
  ///
  /// In zh, this message translates to:
  /// **'登出后将清除当前水鱼账号的 OAuth 授权会话、本地成绩缓存与旧凭据（不影响同源其他已添加账号），确定要登出吗？'**
  String get flowSigningOutClearsSavedLoginDetailsAnd;

  /// No description provided for @flowSignOut.
  ///
  /// In zh, this message translates to:
  /// **'登出'**
  String get flowSignOut;

  /// No description provided for @flowAccountChangedChooseYourAppearanceAgain.
  ///
  /// In zh, this message translates to:
  /// **'账号已切换，请重新选择装扮'**
  String get flowAccountChangedChooseYourAppearanceAgain;

  /// No description provided for @flowCouldNotSaveYourAppearanceChooseAgain.
  ///
  /// In zh, this message translates to:
  /// **'装扮未保存。请先确认当前账号，再重新选择装扮并保存。'**
  String get flowCouldNotSaveYourAppearanceChooseAgain;

  /// No description provided for @flowChooseWhereToSaveLogs.
  ///
  /// In zh, this message translates to:
  /// **'选择日志保存位置'**
  String get flowChooseWhereToSaveLogs;

  /// No description provided for @flowLogsExported.
  ///
  /// In zh, this message translates to:
  /// **'日志已导出'**
  String get flowLogsExported;

  /// No description provided for @flowCouldNotExportLogsP0.
  ///
  /// In zh, this message translates to:
  /// **'导出日志失败：{p0}'**
  String flowCouldNotExportLogsP0(String p0);

  /// No description provided for @flowCouldNotOpenABrowserP0Copied.
  ///
  /// In zh, this message translates to:
  /// **'无法打开浏览器，{p0}已复制到剪贴板，请手动粘贴打开'**
  String flowCouldNotOpenABrowserP0Copied(String p0);

  /// No description provided for @flowBaseNoteMaidataDownloadedAgain.
  ///
  /// In zh, this message translates to:
  /// **'基础量 maidata 已重新拉取'**
  String get flowBaseNoteMaidataDownloadedAgain;

  /// No description provided for @flowDownloadFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'重新拉取失败：{p0}'**
  String flowDownloadFailedP0(String p0);

  /// No description provided for @flowPlayCountsUpdatedP0Records.
  ///
  /// In zh, this message translates to:
  /// **'游玩次数已更新（{p0} 条）'**
  String flowPlayCountsUpdatedP0Records(String p0);

  /// No description provided for @flowCouldNotReadPlayCountsP0.
  ///
  /// In zh, this message translates to:
  /// **'游玩次数读取失败：{p0}'**
  String flowCouldNotReadPlayCountsP0(String p0);

  /// No description provided for @flowNoConnectionConnectAndTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'当前无网络连接，请联网后重试'**
  String get flowNoConnectionConnectAndTryAgain;

  /// No description provided for @flowMaimaiScoreHubSignInSavedOCR.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub 登录状态已保存，现在可以使用 OCR 了'**
  String get flowMaimaiScoreHubSignInSavedOCR;

  /// No description provided for @flowSignOutOfDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'确认登出水鱼账号'**
  String get flowSignOutOfDivingFish;

  /// No description provided for @flowCouldNotSignOutOfDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'登出水鱼账号失败：{p0}'**
  String flowCouldNotSignOutOfDivingFish(String p0);

  /// No description provided for @flowCannotSave.
  ///
  /// In zh, this message translates to:
  /// **'无法保存'**
  String get flowCannotSave;

  /// No description provided for @flowEnterYourAWMCNETScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'请输入 AWMC NET 成绩导入 Token。'**
  String get flowEnterYourAWMCNETScoreImportToken;

  /// No description provided for @flowAWMCNETScoreImportTokenSaved.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 成绩导入 Token 已保存'**
  String get flowAWMCNETScoreImportTokenSaved;

  /// No description provided for @flowAWMCNETScoreImportTokenCleared.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 成绩导入 Token 已清除'**
  String get flowAWMCNETScoreImportTokenCleared;

  /// No description provided for @flowSignedInToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'水鱼账号登录成功'**
  String get flowSignedInToDivingFish;

  /// No description provided for @flowScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'成绩导入 Token'**
  String get flowScoreImportToken;

  /// No description provided for @flowPasteATokenGeneratedInAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'粘贴 AWMC NET 设置页生成的 Token'**
  String get flowPasteATokenGeneratedInAWMCNET;

  /// No description provided for @flowSaveToken.
  ///
  /// In zh, this message translates to:
  /// **'保存 Token'**
  String get flowSaveToken;

  /// No description provided for @flowP0AutoSyncEnabledScheduledDailyBetween.
  ///
  /// In zh, this message translates to:
  /// **'已开启{p0}自动同步，每天北京时间 08:00–24:00 分时处理'**
  String flowP0AutoSyncEnabledScheduledDailyBetween(String p0);

  /// No description provided for @flowP0AutoSyncDisabledHostedCredentialsDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已关闭{p0}自动同步，并删除服务端托管凭据'**
  String flowP0AutoSyncDisabledHostedCredentialsDeleted(String p0);

  /// No description provided for @flowAutoSyncTemporarilyLimited.
  ///
  /// In zh, this message translates to:
  /// **'自动同步暂时受限'**
  String get flowAutoSyncTemporarilyLimited;

  /// No description provided for @flowCouldNotConfigureAutoSyncCheckYour.
  ///
  /// In zh, this message translates to:
  /// **'自动同步设置失败，请检查账号状态后重试'**
  String get flowCouldNotConfigureAutoSyncCheckYour;

  /// No description provided for @flowRefreshStatus.
  ///
  /// In zh, this message translates to:
  /// **'刷新状态'**
  String get flowRefreshStatus;

  /// No description provided for @flowQueueStatus.
  ///
  /// In zh, this message translates to:
  /// **'排队情况'**
  String get flowQueueStatus;

  /// No description provided for @flowSyncSources.
  ///
  /// In zh, this message translates to:
  /// **'同步数据源'**
  String get flowSyncSources;

  /// No description provided for @flowLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取…'**
  String get flowLoading;

  /// No description provided for @flowSourcesEnabled.
  ///
  /// In zh, this message translates to:
  /// **'个数据源已开启'**
  String get flowSourcesEnabled;

  /// No description provided for @flowScheduledQueueWindow.
  ///
  /// In zh, this message translates to:
  /// **'分时排队窗口'**
  String get flowScheduledQueueWindow;

  /// No description provided for @officialTitle.
  ///
  /// In zh, this message translates to:
  /// **'官方赛事与活动'**
  String get officialTitle;

  /// No description provided for @officialCompetition.
  ///
  /// In zh, this message translates to:
  /// **'我的赛事成绩'**
  String get officialCompetition;

  /// No description provided for @officialRanking.
  ///
  /// In zh, this message translates to:
  /// **'游戏内排行榜'**
  String get officialRanking;

  /// No description provided for @officialEvents.
  ///
  /// In zh, this message translates to:
  /// **'游戏活动'**
  String get officialEvents;

  /// No description provided for @officialCompetitionId.
  ///
  /// In zh, this message translates to:
  /// **'赛事编号（留空使用默认赛事）'**
  String get officialCompetitionId;

  /// No description provided for @officialType.
  ///
  /// In zh, this message translates to:
  /// **'排行榜类型编号'**
  String get officialType;

  /// No description provided for @officialParams.
  ///
  /// In zh, this message translates to:
  /// **'请输入 AWMC 提供的数字编号。'**
  String get officialParams;

  /// No description provided for @officialHint.
  ///
  /// In zh, this message translates to:
  /// **'仅查看机台返回的官方数据，不参与 App 排行榜。'**
  String get officialHint;

  /// No description provided for @officialTotal.
  ///
  /// In zh, this message translates to:
  /// **'总分'**
  String get officialTotal;

  /// No description provided for @officialKnowledge.
  ///
  /// In zh, this message translates to:
  /// **'跨分类资源搜索'**
  String get officialKnowledge;

  /// No description provided for @officialSearch.
  ///
  /// In zh, this message translates to:
  /// **'资源名称'**
  String get officialSearch;

  /// No description provided for @officialSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'按名称搜索各类资源，无需扫码。下次打开时会显示上次搜索结果。'**
  String get officialSearchHint;

  /// No description provided for @officialSearchAction.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get officialSearchAction;

  /// No description provided for @officialInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的名称或编号。'**
  String get officialInvalid;

  /// No description provided for @officialGateway.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 服务状态'**
  String get officialGateway;

  /// No description provided for @officialGatewayHint.
  ///
  /// In zh, this message translates to:
  /// **'连接状态 · DX 2027 功能 · 全站失败率'**
  String get officialGatewayHint;

  /// No description provided for @officialUp.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 连接正常'**
  String get officialUp;

  /// No description provided for @officialDown.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认 AWMC 连接是否正常'**
  String get officialDown;

  /// No description provided for @officialHold.
  ///
  /// In zh, this message translates to:
  /// **'暂缓扫码，等待服务恢复。'**
  String get officialHold;

  /// No description provided for @officialScanNote.
  ///
  /// In zh, this message translates to:
  /// **'仅在查询通过可用性检查后扫码。'**
  String get officialScanNote;

  /// No description provided for @officialEnabled.
  ///
  /// In zh, this message translates to:
  /// **'已开放'**
  String get officialEnabled;

  /// No description provided for @officialDisabled.
  ///
  /// In zh, this message translates to:
  /// **'暂不可用'**
  String get officialDisabled;

  /// No description provided for @officialStats.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 全站失败率'**
  String get officialStats;

  /// No description provided for @officialHour.
  ///
  /// In zh, this message translates to:
  /// **'最近 1 小时'**
  String get officialHour;

  /// No description provided for @officialWeek.
  ///
  /// In zh, this message translates to:
  /// **'最近 7 天'**
  String get officialWeek;

  /// No description provided for @officialCalls.
  ///
  /// In zh, this message translates to:
  /// **'请求'**
  String get officialCalls;

  /// No description provided for @officialBusiness.
  ///
  /// In zh, this message translates to:
  /// **'业务失败'**
  String get officialBusiness;

  /// No description provided for @officialServer.
  ///
  /// In zh, this message translates to:
  /// **'服务器错误'**
  String get officialServer;

  /// No description provided for @officialAsOf.
  ///
  /// In zh, this message translates to:
  /// **'统计截至'**
  String get officialAsOf;

  /// No description provided for @officialNoSamples.
  ///
  /// In zh, this message translates to:
  /// **'暂无请求样本'**
  String get officialNoSamples;

  /// No description provided for @officialUnknown.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 未公布此编号的含义，请使用已知编号查询。'**
  String get officialUnknown;

  /// No description provided for @cabinetFriends.
  ///
  /// In zh, this message translates to:
  /// **'机台好友'**
  String get cabinetFriends;

  /// No description provided for @cabinetRivals.
  ///
  /// In zh, this message translates to:
  /// **'收藏对手'**
  String get cabinetRivals;

  /// No description provided for @cabinetPoints.
  ///
  /// In zh, this message translates to:
  /// **'好友点数'**
  String get cabinetPoints;

  /// No description provided for @cabinetBenchmark.
  ///
  /// In zh, this message translates to:
  /// **'机台谱面基准'**
  String get cabinetBenchmark;

  /// No description provided for @cabinetMe.
  ///
  /// In zh, this message translates to:
  /// **'本人'**
  String get cabinetMe;

  /// No description provided for @cabinetRival.
  ///
  /// In zh, this message translates to:
  /// **'对手'**
  String get cabinetRival;

  /// No description provided for @cabinetAchievement.
  ///
  /// In zh, this message translates to:
  /// **'达成率'**
  String get cabinetAchievement;

  /// No description provided for @cabinetGap.
  ///
  /// In zh, this message translates to:
  /// **'差值（本人 − 基准）'**
  String get cabinetGap;

  /// No description provided for @cabinetCompareHint.
  ///
  /// In zh, this message translates to:
  /// **'使用当前数据源的本地成绩，仅比较共同普通谱面的达成率和 DX 分。胜负按达成率统计。无需扫码。'**
  String get cabinetCompareHint;

  /// No description provided for @cabinetNext.
  ///
  /// In zh, this message translates to:
  /// **'读取下一页'**
  String get cabinetNext;

  /// No description provided for @cabinetPartial.
  ///
  /// In zh, this message translates to:
  /// **'尚有未读取的成绩，当前统计仅包含已读取部分。'**
  String get cabinetPartial;

  /// No description provided for @cabinetNoMine.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新本人成绩。'**
  String get cabinetNoMine;

  /// No description provided for @cabinetUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未取得可确认的基准数据，不推算平均值或排名。'**
  String get cabinetUnknown;

  /// No description provided for @cabinetDataTitle.
  ///
  /// In zh, this message translates to:
  /// **'机台个人数据'**
  String get cabinetDataTitle;

  /// No description provided for @cabinetDataGates.
  ///
  /// In zh, this message translates to:
  /// **'万花镜个人进度'**
  String get cabinetDataGates;

  /// No description provided for @cabinetDataFavorites.
  ///
  /// In zh, this message translates to:
  /// **'机台收藏乐曲'**
  String get cabinetDataFavorites;

  /// No description provided for @cabinetDataRating.
  ///
  /// In zh, this message translates to:
  /// **'官方 Rating 推荐'**
  String get cabinetDataRating;

  /// No description provided for @cabinetDataSelect.
  ///
  /// In zh, this message translates to:
  /// **'官方推荐选曲'**
  String get cabinetDataSelect;

  /// No description provided for @cabinetDataCards.
  ///
  /// In zh, this message translates to:
  /// **'旅行卡'**
  String get cabinetDataCards;

  /// No description provided for @cabinetDataTickets.
  ///
  /// In zh, this message translates to:
  /// **'已持有票券'**
  String get cabinetDataTickets;

  /// No description provided for @cabinetDataProgress.
  ///
  /// In zh, this message translates to:
  /// **'进度'**
  String get cabinetDataProgress;

  /// No description provided for @cabinetDataStatus.
  ///
  /// In zh, this message translates to:
  /// **'状态'**
  String get cabinetDataStatus;

  /// No description provided for @cabinetDataCleared.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get cabinetDataCleared;

  /// No description provided for @cabinetDataNotCleared.
  ///
  /// In zh, this message translates to:
  /// **'未完成'**
  String get cabinetDataNotCleared;

  /// No description provided for @cabinetDataCount.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get cabinetDataCount;

  /// No description provided for @cabinetDataExpires.
  ///
  /// In zh, this message translates to:
  /// **'有效期至'**
  String get cabinetDataExpires;

  /// No description provided for @cabinetDataGateHint.
  ///
  /// In zh, this message translates to:
  /// **'个人进度来自一键全面同步。未返回的门不推断为未完成。'**
  String get cabinetDataGateHint;

  /// No description provided for @cabinetDataLocalHint.
  ///
  /// In zh, this message translates to:
  /// **'点开歌曲可查看成绩。选择难度后可将匹配的谱面合并至本地「机台收藏乐曲」，不会修改机台。'**
  String get cabinetDataLocalHint;

  /// No description provided for @cabinetDataDirect.
  ///
  /// In zh, this message translates to:
  /// **'本次单独查询'**
  String get cabinetDataDirect;

  /// No description provided for @cabinetDataBoth.
  ///
  /// In zh, this message translates to:
  /// **'两项推荐均有'**
  String get cabinetDataBoth;

  /// No description provided for @cabinetDataCopy.
  ///
  /// In zh, this message translates to:
  /// **'按难度复制到本地收藏夹'**
  String get cabinetDataCopy;

  /// No description provided for @cabinetDataCopied.
  ///
  /// In zh, this message translates to:
  /// **'新增谱面'**
  String get cabinetDataCopied;

  /// No description provided for @communityTitle.
  ///
  /// In zh, this message translates to:
  /// **'社团与 Festa'**
  String get communityTitle;

  /// No description provided for @communityCircle.
  ///
  /// In zh, this message translates to:
  /// **'我的社团与成员榜'**
  String get communityCircle;

  /// No description provided for @communityPoints.
  ///
  /// In zh, this message translates to:
  /// **'成员积分明细'**
  String get communityPoints;

  /// No description provided for @communityRanking.
  ///
  /// In zh, this message translates to:
  /// **'上月积分与排名'**
  String get communityRanking;

  /// No description provided for @communityFesta.
  ///
  /// In zh, this message translates to:
  /// **'社团 Festa'**
  String get communityFesta;

  /// No description provided for @communityGame.
  ///
  /// In zh, this message translates to:
  /// **'活动与阵营战况'**
  String get communityGame;

  /// No description provided for @communitySummary.
  ///
  /// In zh, this message translates to:
  /// **'全面同步摘要'**
  String get communitySummary;

  /// No description provided for @communityNotice.
  ///
  /// In zh, this message translates to:
  /// **'只读查询。每次更新需使用新的本人二维码。上次查询结果保存在本机，二维码不会保存。'**
  String get communityNotice;

  /// No description provided for @awmcQueryCacheSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'已获取结果，但未能保存到本机。可先在本页查看，稍后再次查询以更新缓存。'**
  String get awmcQueryCacheSaveFailed;

  /// No description provided for @communityNeedId.
  ///
  /// In zh, this message translates to:
  /// **'请先查询「我的社团与成员榜」获取社团编号。'**
  String get communityNeedId;

  /// No description provided for @communityOffline.
  ///
  /// In zh, this message translates to:
  /// **'此查询暂不可用，无需扫码。'**
  String get communityOffline;

  /// No description provided for @communityEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无可展示的数据，已保留上次结果。'**
  String get communityEmpty;

  /// No description provided for @communityMembers.
  ///
  /// In zh, this message translates to:
  /// **'成员数'**
  String get communityMembers;

  /// No description provided for @communityReward.
  ///
  /// In zh, this message translates to:
  /// **'奖励状态'**
  String get communityReward;

  /// No description provided for @communityReceived.
  ///
  /// In zh, this message translates to:
  /// **'已领取'**
  String get communityReceived;

  /// No description provided for @communityPending.
  ///
  /// In zh, this message translates to:
  /// **'未领取'**
  String get communityPending;

  /// No description provided for @communityStart.
  ///
  /// In zh, this message translates to:
  /// **'开始'**
  String get communityStart;

  /// No description provided for @communityEnd.
  ///
  /// In zh, this message translates to:
  /// **'结束'**
  String get communityEnd;

  /// No description provided for @communityResult.
  ///
  /// In zh, this message translates to:
  /// **'查询结果'**
  String get communityResult;

  /// No description provided for @communityFailed.
  ///
  /// In zh, this message translates to:
  /// **'查询未完成，请勿重复使用二维码。'**
  String get communityFailed;

  /// No description provided for @fullSyncTitle.
  ///
  /// In zh, this message translates to:
  /// **'一键全面同步'**
  String get fullSyncTitle;

  /// No description provided for @fullSyncDescription.
  ///
  /// In zh, this message translates to:
  /// **'扫码一次，成绩同步到所选平台。资料、道具、地区、社团、Festa、万花镜进度、收藏、推荐、旅行卡和票券按返回内容在本机更新。机台数据只读。全面同步返回的好友和收藏对手仅保存在本机安全存储中。'**
  String get fullSyncDescription;

  /// No description provided for @fullSyncUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'全面同步暂不可用，请改用普通成绩同步。'**
  String get fullSyncUnavailable;

  /// No description provided for @fullSyncKept.
  ///
  /// In zh, this message translates to:
  /// **'未更新的资料会保留原缓存。'**
  String get fullSyncKept;

  /// No description provided for @fullSyncMissing.
  ///
  /// In zh, this message translates to:
  /// **'未更新'**
  String get fullSyncMissing;

  /// No description provided for @fullSyncProfile.
  ///
  /// In zh, this message translates to:
  /// **'个人资料'**
  String get fullSyncProfile;

  /// No description provided for @fullSyncItems.
  ///
  /// In zh, this message translates to:
  /// **'道具'**
  String get fullSyncItems;

  /// No description provided for @fullSyncRegions.
  ///
  /// In zh, this message translates to:
  /// **'地区'**
  String get fullSyncRegions;

  /// No description provided for @fullSyncCircle.
  ///
  /// In zh, this message translates to:
  /// **'社团'**
  String get fullSyncCircle;

  /// No description provided for @fullSyncPlays.
  ///
  /// In zh, this message translates to:
  /// **'游玩次数'**
  String get fullSyncPlays;

  /// No description provided for @fullSyncPoints.
  ///
  /// In zh, this message translates to:
  /// **'积分'**
  String get fullSyncPoints;

  /// No description provided for @fullSyncRank.
  ///
  /// In zh, this message translates to:
  /// **'排名'**
  String get fullSyncRank;

  /// No description provided for @fullSyncApHint.
  ///
  /// In zh, this message translates to:
  /// **'新 AP 可能影响 DX 2027 Rating，请扫码同步，快速同步无法读取新 AP。'**
  String get fullSyncApHint;

  /// No description provided for @fullSyncTimeout.
  ///
  /// In zh, this message translates to:
  /// **'全面同步超时，结果尚未确认，请先刷新成绩，勿重复提交二维码。'**
  String get fullSyncTimeout;

  /// No description provided for @fullSyncChanged.
  ///
  /// In zh, this message translates to:
  /// **'身份已变化，已停止本地同步。'**
  String get fullSyncChanged;

  /// No description provided for @flowChinaTimeUTC8OnceDailyQuick.
  ///
  /// In zh, this message translates to:
  /// **'北京时间（UTC+8） · 每天一次 · 仅快速同步'**
  String get flowChinaTimeUTC8OnceDailyQuick;

  /// No description provided for @flowCredentialsAreEncryptedAndHostedWhileEnabled.
  ///
  /// In zh, this message translates to:
  /// **'开启后按需加密托管自动同步所需凭据，关闭即删除。'**
  String get flowCredentialsAreEncryptedAndHostedWhileEnabled;

  /// No description provided for @flowAboutSync.
  ///
  /// In zh, this message translates to:
  /// **'同步说明'**
  String get flowAboutSync;

  /// No description provided for @flowUsersAreProcessedInDailyBatchesNew.
  ///
  /// In zh, this message translates to:
  /// **'每天分批处理。新加入的玩家先排在当前批次末尾，下一轮再一起随机排序。服务繁忙或排队人数较多时，会顺延到后续时段。'**
  String get flowUsersAreProcessedInDailyBatchesNew;

  /// No description provided for @flowEachUserBatchHasAProcessingLimit.
  ///
  /// In zh, this message translates to:
  /// **'每轮处理都有时间限制，排队时间不算在内。读取成绩过慢、暂时没有可用的同步次数或上传量过大时，本轮可能提前结束。请查看上轮结果，任务会在次日继续。'**
  String get flowEachUserBatchHasAProcessingLimit;

  /// No description provided for @flowAfterReadingCabinetScoresEachUserHas.
  ///
  /// In zh, this message translates to:
  /// **'机台成绩读取完成后，单个用户最多处理 {p0} 分钟；读取前的排队和额度等待不计入。超出处理时限或当天服务窗口会结束本轮，次日窗口继续。'**
  String flowAfterReadingCabinetScoresEachUserHas(String p0);

  /// No description provided for @flowLinkYourCabinetIdentityUsingAQR.
  ///
  /// In zh, this message translates to:
  /// **'输入二维码绑定机台身份后，同步凭据可供三个数据源共用；也可以通过一次普通二维码同步自动完成绑定。水鱼需完成包含读写权限的 OAuth 授权、AWMC NET 需绑定 QQ（两者均免导入 Token），仅落雪自动同步需在本页填写个人 API 密钥。\n\n每天在北京时间 08:00–24:00 分时安排快速同步：同一用户的三个数据源共用一份机台成绩读取结果，再分别读取目标成绩并上传变化。\n\n执行中会显示当前阶段、已读取页数、上传与已提交条数、已用时长；等待成绩服务恢复时会显示原因和预计重试时间。上轮结果会给出耗时、机台数据采集时间和下次重试时间。\n\n自动同步可用次数有限。遇到维护、次数用完或网络异常会暂停并显示原因，不会连续重试。\n\n正在执行时关闭，会停止后续批次，已经提交的成绩会保留；上传结果不确定时会先核对，不盲目重复提交。'**
  String get flowLinkYourCabinetIdentityUsingAQR;

  /// No description provided for @flowSaving.
  ///
  /// In zh, this message translates to:
  /// **'正在保存…'**
  String get flowSaving;

  /// No description provided for @flowP0AutoSync.
  ///
  /// In zh, this message translates to:
  /// **'{p0}自动同步'**
  String flowP0AutoSync(String p0);

  /// No description provided for @flowRoundStartedP0.
  ///
  /// In zh, this message translates to:
  /// **'本轮开始：{p0}'**
  String flowRoundStartedP0(String p0);

  /// No description provided for @flowNextRunP0.
  ///
  /// In zh, this message translates to:
  /// **'下次执行：{p0}'**
  String flowNextRunP0(String p0);

  /// No description provided for @flowLoadingSyncStatus.
  ///
  /// In zh, this message translates to:
  /// **'正在读取同步状态…'**
  String get flowLoadingSyncStatus;

  /// No description provided for @flowOffEnableAnytime.
  ///
  /// In zh, this message translates to:
  /// **'未开启 · 可随时开启'**
  String get flowOffEnableAnytime;

  /// No description provided for @flowSyncSucceededButLocalRefreshWasIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'同步已成功，本地刷新未完成：{p0}'**
  String flowSyncSucceededButLocalRefreshWasIncomplete(String p0);

  /// No description provided for @flowTheQueueIsBusyYourRunMay.
  ///
  /// In zh, this message translates to:
  /// **'当前排队人数较多，可能顺延到后续处理窗口'**
  String get flowTheQueueIsBusyYourRunMay;

  /// No description provided for @flowLastProgressP0.
  ///
  /// In zh, this message translates to:
  /// **'上次进度：{p0}'**
  String flowLastProgressP0(String p0);

  /// No description provided for @flowP0NoExecutionSlotIsUsedWhile.
  ///
  /// In zh, this message translates to:
  /// **'{p0}；等待期间不占用执行名额'**
  String flowP0NoExecutionSlotIsUsedWhile(String p0);

  /// No description provided for @flowRunTimeP0.
  ///
  /// In zh, this message translates to:
  /// **'执行时间：{p0}'**
  String flowRunTimeP0(String p0);

  /// No description provided for @flowCabinetDataCollectedP0.
  ///
  /// In zh, this message translates to:
  /// **'机台数据采集：{p0}'**
  String flowCabinetDataCollectedP0(String p0);

  /// No description provided for @flowTheRoundExceededItsTimeLimitAnd.
  ///
  /// In zh, this message translates to:
  /// **'已超过单轮处理时限，被自动结束；未完成的部分会在下次定时时间继续。'**
  String get flowTheRoundExceededItsTimeLimitAnd;

  /// No description provided for @flowTheRoundExceededItsP0MinuteLimit.
  ///
  /// In zh, this message translates to:
  /// **'已超过单轮 {p0} 分钟处理上限，被自动结束；未完成的部分会在下次定时时间继续。'**
  String flowTheRoundExceededItsP0MinuteLimit(String p0);

  /// No description provided for @flowNextAutomaticRetry.
  ///
  /// In zh, this message translates to:
  /// **'下次自动重试'**
  String get flowNextAutomaticRetry;

  /// No description provided for @flowNextRun.
  ///
  /// In zh, this message translates to:
  /// **'下次执行'**
  String get flowNextRun;

  /// No description provided for @flowP0Queue.
  ///
  /// In zh, this message translates to:
  /// **'{p0}队列'**
  String flowP0Queue(String p0);

  /// No description provided for @flowNextRound.
  ///
  /// In zh, this message translates to:
  /// **'下轮'**
  String get flowNextRound;

  /// No description provided for @flowThisRound.
  ///
  /// In zh, this message translates to:
  /// **'本轮'**
  String get flowThisRound;

  /// No description provided for @flowChinaTimeUTC8.
  ///
  /// In zh, this message translates to:
  /// **'北京时间（UTC+8）'**
  String get flowChinaTimeUTC8;

  /// No description provided for @flowLimitP0MinutesPerRound.
  ///
  /// In zh, this message translates to:
  /// **' · 单轮上限 {p0} 分钟'**
  String flowLimitP0MinutesPerRound(String p0);

  /// No description provided for @flowWaitingForUpstreamRecovery.
  ///
  /// In zh, this message translates to:
  /// **'等待同步服务恢复'**
  String get flowWaitingForUpstreamRecovery;

  /// No description provided for @flowPreviousRoundQueue.
  ///
  /// In zh, this message translates to:
  /// **'上一批次处理结果'**
  String get flowPreviousRoundQueue;

  /// No description provided for @autoSyncCurrentBatchResults.
  ///
  /// In zh, this message translates to:
  /// **'当前批次处理结果'**
  String get autoSyncCurrentBatchResults;

  /// No description provided for @autoSyncCompleteSuccess.
  ///
  /// In zh, this message translates to:
  /// **'全部成功'**
  String get autoSyncCompleteSuccess;

  /// No description provided for @autoSyncPartialSuccess.
  ///
  /// In zh, this message translates to:
  /// **'部分成功'**
  String get autoSyncPartialSuccess;

  /// No description provided for @autoSyncCompleteFailure.
  ///
  /// In zh, this message translates to:
  /// **'全部失败'**
  String get autoSyncCompleteFailure;

  /// No description provided for @flowLoadingPreviousRoundStatistics.
  ///
  /// In zh, this message translates to:
  /// **'上轮统计读取中…'**
  String get flowLoadingPreviousRoundStatistics;

  /// No description provided for @flowStatisticsUnavailableRetryingAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'统计暂不可用，将自动重试'**
  String get flowStatisticsUnavailableRetryingAutomatically;

  /// No description provided for @flowNoPreviousRound.
  ///
  /// In zh, this message translates to:
  /// **'暂无上轮记录'**
  String get flowNoPreviousRound;

  /// No description provided for @flowSubmittedP0SkippedP1P2.
  ///
  /// In zh, this message translates to:
  /// **'提交 {p0} 条 · 跳过 {p1} 条 · {p2}'**
  String flowSubmittedP0SkippedP1P2(String p0, String p1, String p2);

  /// No description provided for @flowCabinetIdentityLinked.
  ///
  /// In zh, this message translates to:
  /// **'机台身份已绑定'**
  String get flowCabinetIdentityLinked;

  /// No description provided for @flowLinkCabinetIdentityFirst.
  ///
  /// In zh, this message translates to:
  /// **'先绑定机台身份'**
  String get flowLinkCabinetIdentityFirst;

  /// No description provided for @flowRequestAndOpenALoginQRCode2.
  ///
  /// In zh, this message translates to:
  /// **'在舞萌 | 中二公众号请求并打开登入二维码，扫描后把 SGWCMAID 开头的字符串填到下面。三个数据源共用这一次绑定，二维码本身不会保存；完成一次普通二维码同步也会自动绑定。'**
  String get flowRequestAndOpenALoginQRCode2;

  /// No description provided for @flowCabinetLoginQRCode.
  ///
  /// In zh, this message translates to:
  /// **'机台登入二维码'**
  String get flowCabinetLoginQRCode;

  /// No description provided for @flowLinking2.
  ///
  /// In zh, this message translates to:
  /// **'正在绑定…'**
  String get flowLinking2;

  /// No description provided for @flowLinkCabinetIdentity.
  ///
  /// In zh, this message translates to:
  /// **'绑定机台身份'**
  String get flowLinkCabinetIdentity;

  /// No description provided for @flowEnterYourP0PersonalKeyToo.
  ///
  /// In zh, this message translates to:
  /// **'还需填写{p0}个人 key'**
  String flowEnterYourP0PersonalKeyToo(String p0);

  /// No description provided for @flowOpenDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'打开水鱼查分器'**
  String get flowOpenDivingFish;

  /// No description provided for @flowOpenKeyPage.
  ///
  /// In zh, this message translates to:
  /// **'打开获取页面'**
  String get flowOpenKeyPage;

  /// No description provided for @flowPersonalKey.
  ///
  /// In zh, this message translates to:
  /// **'个人 key'**
  String get flowPersonalKey;

  /// No description provided for @flowPasteImportToken.
  ///
  /// In zh, this message translates to:
  /// **'在此粘贴 ImportToken...'**
  String get flowPasteImportToken;

  /// No description provided for @flowSavePersonalKey.
  ///
  /// In zh, this message translates to:
  /// **'保存个人 key'**
  String get flowSavePersonalKey;

  /// No description provided for @flowInvalidCabinetLoginQRCode.
  ///
  /// In zh, this message translates to:
  /// **'无效的机台登入二维码'**
  String get flowInvalidCabinetLoginQRCode;

  /// No description provided for @flowSyncFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'同步失败：{p0}'**
  String flowSyncFailedP0(String p0);

  /// No description provided for @flowAWMCGatewayUnavailableP0.
  ///
  /// In zh, this message translates to:
  /// **'暂时连不上 AWMC 成绩服务。请先检查网络，稍后再试。{p0}'**
  String flowAWMCGatewayUnavailableP0(String p0);

  /// No description provided for @flowThisReadsOnlyTheActiveAccountPlay.
  ///
  /// In zh, this message translates to:
  /// **'只读取当前账号的游玩次数。请用刚生成的二维码，本次只会查询一次。'**
  String get flowThisReadsOnlyTheActiveAccountPlay;

  /// No description provided for @flowMaimaiDXCHUNITHMLoginQRSGWCMAID2.
  ///
  /// In zh, this message translates to:
  /// **'舞萌DX | 中二节奏登入二维码（SGWCMAID...）'**
  String get flowMaimaiDXCHUNITHMLoginQRSGWCMAID2;

  /// No description provided for @flowEnterAValidSGWCMAIDCabinetLoginQR.
  ///
  /// In zh, this message translates to:
  /// **'请使用舞萌公众号刚生成的机台登录二维码，保留完整图片。'**
  String get flowEnterAValidSGWCMAIDCabinetLoginQR;

  /// No description provided for @flowReadPlayCount.
  ///
  /// In zh, this message translates to:
  /// **'开始读取'**
  String get flowReadPlayCount;

  /// No description provided for @flowNone.
  ///
  /// In zh, this message translates to:
  /// **'（无）'**
  String get flowNone;

  /// No description provided for @flowViewFullData.
  ///
  /// In zh, this message translates to:
  /// **'查看完整数据'**
  String get flowViewFullData;

  /// No description provided for @flowDataIsShownOnlyOnThisDevice.
  ///
  /// In zh, this message translates to:
  /// **'数据仅在本机展示，不会上传到任何第三方。'**
  String get flowDataIsShownOnlyOnThisDevice;

  /// No description provided for @flowSetGatewayToken.
  ///
  /// In zh, this message translates to:
  /// **'设置网关令牌'**
  String get flowSetGatewayToken;

  /// No description provided for @flowQRCodeContent.
  ///
  /// In zh, this message translates to:
  /// **'二维码内容'**
  String get flowQRCodeContent;

  /// No description provided for @flowInvalidQRFormatMustStartWithSGWCMAID.
  ///
  /// In zh, this message translates to:
  /// **'二维码格式不正确（应以 SGWCMAID 开头）'**
  String get flowInvalidQRFormatMustStartWithSGWCMAID;

  /// No description provided for @flowConfirmAction.
  ///
  /// In zh, this message translates to:
  /// **'确认执行'**
  String get flowConfirmAction;

  /// No description provided for @flowNoCharge.
  ///
  /// In zh, this message translates to:
  /// **'不计费'**
  String get flowNoCharge;

  /// No description provided for @flowShow.
  ///
  /// In zh, this message translates to:
  /// **'显示'**
  String get flowShow;

  /// No description provided for @flowFullData.
  ///
  /// In zh, this message translates to:
  /// **'完整数据'**
  String get flowFullData;

  /// No description provided for @flowP0P1CharactersP2LinesShownOnly.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 共 {p1} 字符 / {p2} 行\n数据仅在本机展示，不会上传到任何第三方。'**
  String flowP0P1CharactersP2LinesShownOnly(String p0, String p1, String p2);

  /// No description provided for @flowEnterYourAWMCNETScoreImportToken2.
  ///
  /// In zh, this message translates to:
  /// **'请输入 AWMC NET 成绩导入 Token'**
  String get flowEnterYourAWMCNETScoreImportToken2;

  /// No description provided for @flowImportTokenSaved.
  ///
  /// In zh, this message translates to:
  /// **'导入 Token 已保存'**
  String get flowImportTokenSaved;

  /// No description provided for @flowPasteOrScanACabinetLoginQR.
  ///
  /// In zh, this message translates to:
  /// **'请先粘贴或扫描机台登入二维码（SGWCMAID 开头）'**
  String get flowPasteOrScanACabinetLoginQR;

  /// No description provided for @flowSetYourAWMCNETScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'请先设置 AWMC NET 成绩导入 Token'**
  String get flowSetYourAWMCNETScoreImportToken;

  /// No description provided for @flowRequestAndOpenALoginQRIn.
  ///
  /// In zh, this message translates to:
  /// **'在「舞萌|中二」公众号请求登入二维码并打开，再粘贴到下方；也可直接用「扫描」或「从图片识别」。'**
  String get flowRequestAndOpenALoginQRIn;

  /// No description provided for @flowMaimaiDXCHUNITHMLoginQRSGWCMAID3.
  ///
  /// In zh, this message translates to:
  /// **'舞萌DX | 中二节奏 登入二维码（SGWCMAID...）'**
  String get flowMaimaiDXCHUNITHMLoginQRSGWCMAID3;

  /// No description provided for @flowScoreImportTokenSet.
  ///
  /// In zh, this message translates to:
  /// **'成绩导入 Token 已设置'**
  String get flowScoreImportTokenSet;

  /// No description provided for @flowSetAWMCNETScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'设置 AWMC NET 成绩导入 Token'**
  String get flowSetAWMCNETScoreImportToken;

  /// No description provided for @flowChange.
  ///
  /// In zh, this message translates to:
  /// **'更换'**
  String get flowChange;

  /// No description provided for @flowPasteScoreImportToken.
  ///
  /// In zh, this message translates to:
  /// **'在此粘贴成绩导入 Token…'**
  String get flowPasteScoreImportToken;

  /// No description provided for @flowGenerateYourOwnTokenOnAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'导入需要在 AWMC NET 官网生成一次 Token（项目自带的密钥在这里用不了）：'**
  String get flowGenerateYourOwnTokenOnAWMCNET;

  /// No description provided for @flow1OpenTheAWMCNETSettingsLink.
  ///
  /// In zh, this message translates to:
  /// **'① 点击下面的链接打开 AWMC NET 设置页'**
  String get flow1OpenTheAWMCNETSettingsLink;

  /// No description provided for @flow2ScrollToTheBottomAndGenerate.
  ///
  /// In zh, this message translates to:
  /// **'② 滑到页面最底部，点「生成/轮换Token」'**
  String get flow2ScrollToTheBottomAndGenerate;

  /// No description provided for @flow3CopyTheTokenAndPasteIt.
  ///
  /// In zh, this message translates to:
  /// **'③ 复制生成的 Token，然后粘贴到此处'**
  String get flow3CopyTheTokenAndPasteIt;

  /// No description provided for @flowCabinetScoresTakePriorityAndOverwriteMatching.
  ///
  /// In zh, this message translates to:
  /// **'以机台为准，会覆盖 AWMC NET 上已存在的对应成绩。'**
  String get flowCabinetScoresTakePriorityAndOverwriteMatching;

  /// No description provided for @flowCouldNotOpenABrowserVisitP0.
  ///
  /// In zh, this message translates to:
  /// **'打不开浏览器，请手动访问 {p0}'**
  String flowCouldNotOpenABrowserVisitP0(String p0);

  /// No description provided for @flowClearP0AccountData.
  ///
  /// In zh, this message translates to:
  /// **'清除{p0}账号数据'**
  String flowClearP0AccountData(String p0);

  /// No description provided for @flowThisDeletesLocalP0CachesScoresBest50.
  ///
  /// In zh, this message translates to:
  /// **'将删除 {p0} 账号的本地缓存（成绩、Best50、玩家信息、推荐结果等），不影响登录状态。\n\n下次使用该账号需要重新刷新数据，确定清除？'**
  String flowThisDeletesLocalP0CachesScoresBest50(String p0);

  /// No description provided for @flowClear.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get flowClear;

  /// No description provided for @flowCouldNotClearP0.
  ///
  /// In zh, this message translates to:
  /// **'清除失败：{p0}'**
  String flowCouldNotClearP0(String p0);

  /// No description provided for @flowClearedP0AccountData.
  ///
  /// In zh, this message translates to:
  /// **'已清除{p0}账号数据'**
  String flowClearedP0AccountData(String p0);

  /// No description provided for @flowSwitchedToP0Account.
  ///
  /// In zh, this message translates to:
  /// **'已切换到{p0}账号'**
  String flowSwitchedToP0Account(String p0);

  /// No description provided for @flowAccountSwitchFailedAttemptedToRestoreThe.
  ///
  /// In zh, this message translates to:
  /// **'账号切换失败，已尝试恢复原账号'**
  String get flowAccountSwitchFailedAttemptedToRestoreThe;

  /// No description provided for @flowSwitchingPleaseWait.
  ///
  /// In zh, this message translates to:
  /// **'正在切换，请稍候'**
  String get flowSwitchingPleaseWait;

  /// No description provided for @accountSwitchSheetBusy.
  ///
  /// In zh, this message translates to:
  /// **'正在切换账号，请稍候。切换完成后可关闭此面板。'**
  String get accountSwitchSheetBusy;

  /// No description provided for @flowNoCachedDataForThisAccount.
  ///
  /// In zh, this message translates to:
  /// **'该账号暂无缓存'**
  String get flowNoCachedDataForThisAccount;

  /// No description provided for @flowNoDataHasBeenCachedForP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0}账号还没有缓存过数据，去刷新数据？'**
  String flowNoDataHasBeenCachedForP0(String p0);

  /// No description provided for @flowRefreshNow.
  ///
  /// In zh, this message translates to:
  /// **'去刷新'**
  String get flowRefreshNow;

  /// No description provided for @flowSwitchAccount.
  ///
  /// In zh, this message translates to:
  /// **'切换账号'**
  String get flowSwitchAccount;

  /// No description provided for @flowSwitchingToP0.
  ///
  /// In zh, this message translates to:
  /// **'正在切换到{p0}账号…'**
  String flowSwitchingToP0(String p0);

  /// No description provided for @flowTapAnAccountToSwitchSourceAnd.
  ///
  /// In zh, this message translates to:
  /// **'点击账号即可切换数据源与玩家信息（使用本地缓存，不联网）'**
  String get flowTapAnAccountToSwitchSourceAnd;

  /// No description provided for @flowRefreshToUpdateTheActiveAccountDiving.
  ///
  /// In zh, this message translates to:
  /// **'支持同一数据源绑定并切换多个账号，各账号本地缓存与授权凭据相互独立；点击「添加账号」可新增同源账号，刷新数据仅更新当前选中账号。'**
  String get flowRefreshToUpdateTheActiveAccountDiving;

  /// No description provided for @flowCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get flowCurrent;

  /// No description provided for @flowNoCache.
  ///
  /// In zh, this message translates to:
  /// **'暂无缓存'**
  String get flowNoCache;

  /// No description provided for @flowCopiedP0.
  ///
  /// In zh, this message translates to:
  /// **'已复制：{p0}'**
  String flowCopiedP0(String p0);

  /// No description provided for @flowAWMCBOTQQIDCopiedP0.
  ///
  /// In zh, this message translates to:
  /// **'已复制 AWMC BOT QQ 号：{p0}'**
  String flowAWMCBOTQQIDCopiedP0(String p0);

  /// No description provided for @flowCopyP0.
  ///
  /// In zh, this message translates to:
  /// **'复制 {p0}'**
  String flowCopyP0(String p0);

  /// No description provided for @flowOpenLXNS.
  ///
  /// In zh, this message translates to:
  /// **'打开落雪咖啡屋'**
  String get flowOpenLXNS;

  /// No description provided for @flowSendMymaiFirstIfNoAccountRecord.
  ///
  /// In zh, this message translates to:
  /// **'先发送 mymai。尚未建立账号记录时，机器人会回复操作步骤。'**
  String get flowSendMymaiFirstIfNoAccountRecord;

  /// No description provided for @flowThenSendMaiAndFollowTheInstructions.
  ///
  /// In zh, this message translates to:
  /// **'再发送 mai绑定，按提示创建档案。'**
  String get flowThenSendMaiAndFollowTheInstructions;

  /// No description provided for @flowOpenAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'打开 AWMC NET'**
  String get flowOpenAWMCNET;

  /// No description provided for @flowTapAnImageToEnlargeIt.
  ///
  /// In zh, this message translates to:
  /// **'点开图片可以放大查看哦'**
  String get flowTapAnImageToEnlargeIt;

  /// No description provided for @flowEnlargeImage.
  ///
  /// In zh, this message translates to:
  /// **'放大查看图片'**
  String get flowEnlargeImage;

  /// No description provided for @flowNotSignedInToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'还没登录水鱼账号'**
  String get flowNotSignedInToDivingFish;

  /// No description provided for @flowYourDivingFishAccountHasNoLinked.
  ///
  /// In zh, this message translates to:
  /// **'你的水鱼账号还没绑定 QQ 号'**
  String get flowYourDivingFishAccountHasNoLinked;

  /// No description provided for @flowLinkQQOnDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'去水鱼官网绑定'**
  String get flowLinkQQOnDivingFish;

  /// No description provided for @flowISavedItReadAgain.
  ///
  /// In zh, this message translates to:
  /// **'我已填好，重新读取'**
  String get flowISavedItReadAgain;

  /// No description provided for @flowAccount.
  ///
  /// In zh, this message translates to:
  /// **'账号'**
  String get flowAccount;

  /// No description provided for @flowCheckingAuthorization.
  ///
  /// In zh, this message translates to:
  /// **'正在检查授权状态...'**
  String get flowCheckingAuthorization;

  /// No description provided for @flowAuthorizationOpenedFinishInYourBrowserThen.
  ///
  /// In zh, this message translates to:
  /// **'已打开授权页，请在浏览器中完成授权后点右侧重新检测'**
  String get flowAuthorizationOpenedFinishInYourBrowserThen;

  /// No description provided for @flowReadingScoresRequiresAuthorizationRefreshWillFail.
  ///
  /// In zh, this message translates to:
  /// **'读取成绩需先授权本应用，未授权时刷新会失败'**
  String get flowReadingScoresRequiresAuthorizationRefreshWillFail;

  /// No description provided for @flowAuthorizedCheckAgain.
  ///
  /// In zh, this message translates to:
  /// **'我已授权，重新检测'**
  String get flowAuthorizedCheckAgain;

  /// No description provided for @flowAuthorize.
  ///
  /// In zh, this message translates to:
  /// **'去授权'**
  String get flowAuthorize;

  /// No description provided for @flowCouldNotOpenABrowserLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'无法打开浏览器，链接已复制到剪贴板，请手动粘贴打开'**
  String get flowCouldNotOpenABrowserLinkCopied;

  /// No description provided for @flowP0ReusesThisDeviceSMaimaiScore.
  ///
  /// In zh, this message translates to:
  /// **'{p0}会复用本机保存的 maimai Score Hub 登录状态。\n\n当前没有可用登录态：请先用一张新的机台二维码完成登录；登录成功后，本次同步还会再要求一张新的二维码用于抓取成绩——同一张二维码不能同时用于登录和同步。\n\n登录状态会保存在本机，之后使用线路2不需要重复登录。'**
  String flowP0ReusesThisDeviceSMaimaiScore(String p0);

  /// No description provided for @flowRoute2Sync.
  ///
  /// In zh, this message translates to:
  /// **'线路2 同步'**
  String get flowRoute2Sync;

  /// No description provided for @flowP0Sync.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 同步'**
  String flowP0Sync(String p0);

  /// No description provided for @flowTipGenerateTwoDifferentLoginQRCodes.
  ///
  /// In zh, this message translates to:
  /// **'提示：扫码前先在公众号/机台生成两张不同的登入二维码。'**
  String get flowTipGenerateTwoDifferentLoginQRCodes;

  /// No description provided for @flowSignInFirst.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get flowSignInFirst;

  /// No description provided for @flowSignedInToMaimaiScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub 登录成功'**
  String get flowSignedInToMaimaiScoreHub;

  /// No description provided for @flowSignInSavedForOCRAndRoute.
  ///
  /// In zh, this message translates to:
  /// **'登录状态已保存，可直接用于 OCR 识别，\n不需要再重复扫码登录。'**
  String get flowSignInSavedForOCRAndRoute;

  /// No description provided for @flowAuthenticatesWithMaimaiScoreHubOnlyNo.
  ///
  /// In zh, this message translates to:
  /// **'只进行 maimai Score Hub 认证，不会抓取或同步成绩。'**
  String get flowAuthenticatesWithMaimaiScoreHubOnlyNo;

  /// No description provided for @flowInvalidQRCodeUseALoginQR.
  ///
  /// In zh, this message translates to:
  /// **'无效的二维码，请使用舞萌|中二公众号生成的登入二维码'**
  String get flowInvalidQRCodeUseALoginQR;

  /// No description provided for @flowSetLXNSPersonalAPIKey.
  ///
  /// In zh, this message translates to:
  /// **'设置落雪个人 API 密钥'**
  String get flowSetLXNSPersonalAPIKey;

  /// No description provided for @flowExportingToLXNSRequiresYourPersonalAPI.
  ///
  /// In zh, this message translates to:
  /// **'落雪导出需要你本人的个人 API 密钥（不是账号密码）：'**
  String get flowExportingToLXNSRequiresYourPersonalAPI;

  /// No description provided for @flow1OpenTheLXNSProfileLinkBelow.
  ///
  /// In zh, this message translates to:
  /// **'① 点击下面的链接打开落雪个人主页'**
  String get flow1OpenTheLXNSProfileLinkBelow;

  /// No description provided for @flow2ScrollToTheBottomAndCopy.
  ///
  /// In zh, this message translates to:
  /// **'② 滑到页面最底部，找到「个人 API 密钥」并复制'**
  String get flow2ScrollToTheBottomAndCopy;

  /// No description provided for @flow3ReturnToAccountManagementLXNSAPI.
  ///
  /// In zh, this message translates to:
  /// **'③ 回到 App，打开「成绩导入凭据 → 落雪 API 密钥」粘贴并保存'**
  String get flow3ReturnToAccountManagementLXNSAPI;

  /// No description provided for @flowReopenThisDialogAfterSavingToSync.
  ///
  /// In zh, this message translates to:
  /// **'保存后重新打开本对话框即可同步。'**
  String get flowReopenThisDialogAfterSavingToSync;

  /// No description provided for @flowLinkYourDivingFishAccountToObtain.
  ///
  /// In zh, this message translates to:
  /// **'需要绑定你的水鱼账号以获取 ImportToken：'**
  String get flowLinkYourDivingFishAccountToObtain;

  /// No description provided for @flowSyncSucceededButDataRefreshFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'同步成功，但刷新数据失败：{p0}'**
  String flowSyncSucceededButDataRefreshFailedP0(String p0);

  /// No description provided for @flowSignInToYourDivingFishAccount.
  ///
  /// In zh, this message translates to:
  /// **'请先登录你的水鱼账号，再使用同步功能。'**
  String get flowSignInToYourDivingFishAccount;

  /// No description provided for @flowAccountMismatch.
  ///
  /// In zh, this message translates to:
  /// **'账号不匹配'**
  String get flowAccountMismatch;

  /// No description provided for @flowTheSignedInDivingFishQQP0.
  ///
  /// In zh, this message translates to:
  /// **'当前登录水鱼账号绑定的 QQ（{p0}）与本机缓存的 QQ（{p1}）不一致。\n\n请先登出当前水鱼账号，登录正确的账号后再同步。'**
  String flowTheSignedInDivingFishQQP0(String p0, String p1);

  /// No description provided for @flowSyncCompleteP0ScoresSyncedAndLocal.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！{p0} 条成绩已同步，本地数据已刷新'**
  String flowSyncCompleteP0ScoresSyncedAndLocal(String p0);

  /// No description provided for @flowSyncCompleteP0ScoresSentToDiving.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！{p0} 条成绩已推送到水鱼'**
  String flowSyncCompleteP0ScoresSentToDiving(String p0);

  /// No description provided for @flowSyncCompleteP0ScoresExportedToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！共 {p0} 条成绩已导出到落雪'**
  String flowSyncCompleteP0ScoresExportedToLXNS(String p0);

  /// No description provided for @flowEnterANewQRCodeForP0.
  ///
  /// In zh, this message translates to:
  /// **'为{p0}输入新的二维码'**
  String flowEnterANewQRCodeForP0(String p0);

  /// No description provided for @flowMultiPlatformSyncCompleteP0.
  ///
  /// In zh, this message translates to:
  /// **'多端同步完成：{p0}'**
  String flowMultiPlatformSyncCompleteP0(String p0);

  /// No description provided for @flowSyncCompleteP0P1P2.
  ///
  /// In zh, this message translates to:
  /// **'同步已完成：{p0}{p1}{p2}'**
  String flowSyncCompleteP0P1P2(String p0, String p1, String p2);

  /// No description provided for @flowNone2.
  ///
  /// In zh, this message translates to:
  /// **'无'**
  String get flowNone2;

  /// No description provided for @flowSyncFailedP02.
  ///
  /// In zh, this message translates to:
  /// **'\n\n同步失败：\n{p0}'**
  String flowSyncFailedP02(String p0);

  /// No description provided for @flowSyncSucceededButRefreshFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'\n\n同步成功，但刷新数据失败：\n{p0}'**
  String flowSyncSucceededButRefreshFailedP0(String p0);

  /// No description provided for @flowCouldNotSaveCredentialsTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'凭据保存失败，请重试。'**
  String get flowCouldNotSaveCredentialsTryAgain;

  /// No description provided for @flowCouldNotOpenTheWebsiteVisitP0.
  ///
  /// In zh, this message translates to:
  /// **'无法打开网站，请在浏览器中访问：{p0}'**
  String flowCouldNotOpenTheWebsiteVisitP0(String p0);

  /// No description provided for @flowRoute1.
  ///
  /// In zh, this message translates to:
  /// **'线路1'**
  String get flowRoute1;

  /// No description provided for @flowRoute2.
  ///
  /// In zh, this message translates to:
  /// **'线路2'**
  String get flowRoute2;

  /// No description provided for @flowCurrentP0P1.
  ///
  /// In zh, this message translates to:
  /// **'当前：{p0} · {p1}'**
  String flowCurrentP0P1(String p0, String p1);

  /// No description provided for @flowQuickSyncAlwaysUsesRoute1.
  ///
  /// In zh, this message translates to:
  /// **'快速同步已固定使用线路1'**
  String get flowQuickSyncAlwaysUsesRoute1;

  /// No description provided for @flowAvailable.
  ///
  /// In zh, this message translates to:
  /// **'已存在'**
  String get flowAvailable;

  /// No description provided for @flowMissing.
  ///
  /// In zh, this message translates to:
  /// **'未填写'**
  String get flowMissing;

  /// No description provided for @flowFillInCredentialsToSelectThisSource.
  ///
  /// In zh, this message translates to:
  /// **'补齐凭据后即可勾选'**
  String get flowFillInCredentialsToSelectThisSource;

  /// No description provided for @flowCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get flowCollapse;

  /// No description provided for @flowFillInMissingCredentials.
  ///
  /// In zh, this message translates to:
  /// **'填写缺少的凭据'**
  String get flowFillInMissingCredentials;

  /// No description provided for @flowGetYourImportTokenFromTheDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'在水鱼官网登录后获取 ImportToken；通过 App 的「登录水鱼」保存过的凭据也会自动识别。'**
  String get flowGetYourImportTokenFromTheDivingFish;

  /// No description provided for @flowSignInToLXNSAndGetYour.
  ///
  /// In zh, this message translates to:
  /// **'登录落雪咖啡屋，在账号设置中获取个人 API 密钥。'**
  String get flowSignInToLXNSAndGetYour;

  /// No description provided for @flowEnterTheQQLinkedToAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'填写 AWMC NET 账号绑定的 QQ；导入还需在官网设置页底部生成的 Import-Token。'**
  String get flowEnterTheQQLinkedToAWMCNET;

  /// No description provided for @flowOpenWebsite.
  ///
  /// In zh, this message translates to:
  /// **'打开官网'**
  String get flowOpenWebsite;

  /// No description provided for @flowAWMCNETQQID.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET QQ 号'**
  String get flowAWMCNETQQID;

  /// No description provided for @flowSaveAndSelect.
  ///
  /// In zh, this message translates to:
  /// **'保存并选中'**
  String get flowSaveAndSelect;

  /// No description provided for @flowNormalSyncRequiresANewCabinetQR.
  ///
  /// In zh, this message translates to:
  /// **'普通同步会在每个目标开始前分别要求一张新的机台二维码；同一张二维码不会用于第二个请求。快速同步不需要二维码。'**
  String get flowNormalSyncRequiresANewCabinetQR;

  /// No description provided for @flowSourcesWithSavedCredentialsAreSelectedBy.
  ///
  /// In zh, this message translates to:
  /// **'凭据存在的端默认勾选；水鱼 → 落雪 → AWMC NET 依次同步。'**
  String get flowSourcesWithSavedCredentialsAreSelectedBy;

  /// No description provided for @flowReloadCredentials.
  ///
  /// In zh, this message translates to:
  /// **'重新读取凭据'**
  String get flowReloadCredentials;

  /// No description provided for @flowAWMCNETOverwritesMatchingRecordsWithCabinet.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 将以机台成绩为准覆盖已有对应成绩。'**
  String get flowAWMCNETOverwritesMatchingRecordsWithCabinet;

  /// No description provided for @flowStartSyncP0.
  ///
  /// In zh, this message translates to:
  /// **'开始同步（{p0}）'**
  String flowStartSyncP0(String p0);

  /// No description provided for @flowRefreshDataAfterSync.
  ///
  /// In zh, this message translates to:
  /// **'同步成功后刷新数据'**
  String get flowRefreshDataAfterSync;

  /// No description provided for @flowRefreshAutomaticallyAfterUploadRefreshErrorsAre.
  ///
  /// In zh, this message translates to:
  /// **'成绩上传成功后自动刷新；刷新失败会单独提示。'**
  String get flowRefreshAutomaticallyAfterUploadRefreshErrorsAre;

  /// No description provided for @flowCouldNotReadRefreshSettingsUploadCan.
  ///
  /// In zh, this message translates to:
  /// **'刷新配置读取失败，上传可继续，刷新错误将单独提示。'**
  String get flowCouldNotReadRefreshSettingsUploadCan;

  /// No description provided for @flowReloadRefreshSettings.
  ///
  /// In zh, this message translates to:
  /// **'重新读取刷新配置'**
  String get flowReloadRefreshSettings;

  /// No description provided for @flowQuickSync.
  ///
  /// In zh, this message translates to:
  /// **'快速同步'**
  String get flowQuickSync;

  /// No description provided for @flowCheckingCachedUserCredentials.
  ///
  /// In zh, this message translates to:
  /// **'正在检查用户凭据缓存…'**
  String get flowCheckingCachedUserCredentials;

  /// No description provided for @flowCabinetIdentityLinkedNoQRNeededThis.
  ///
  /// In zh, this message translates to:
  /// **'已绑定机台身份，本次无需二维码'**
  String get flowCabinetIdentityLinkedNoQRNeededThis;

  /// No description provided for @flowChooseASyncSourceFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先选择同步数据源'**
  String get flowChooseASyncSourceFirst;

  /// No description provided for @flowEnterAQRToLinkCabinetIdentity.
  ///
  /// In zh, this message translates to:
  /// **'可直接输入二维码绑定机台身份'**
  String get flowEnterAQRToLinkCabinetIdentity;

  /// No description provided for @flowUserCredentialsCached.
  ///
  /// In zh, this message translates to:
  /// **'用户凭据已缓存'**
  String get flowUserCredentialsCached;

  /// No description provided for @flowUserCredentialsNotCached.
  ///
  /// In zh, this message translates to:
  /// **'用户凭据未缓存'**
  String get flowUserCredentialsNotCached;

  /// No description provided for @flowValidatingQRCode.
  ///
  /// In zh, this message translates to:
  /// **'正在验证二维码…'**
  String get flowValidatingQRCode;

  /// No description provided for @flowLinkCabinetIdentityUsingQR.
  ///
  /// In zh, this message translates to:
  /// **'输入二维码绑定机台身份'**
  String get flowLinkCabinetIdentityUsingQR;

  /// No description provided for @flowUpdatesAchievementAndDXScoresComboAnd.
  ///
  /// In zh, this message translates to:
  /// **'更新达成率与 DX 分数；连击、同步分别沿用各目标账号现有的标记。暂不更新宴谱和游玩次数。'**
  String get flowUpdatesAchievementAndDXScoresComboAnd;

  /// No description provided for @flowCouldNotDeleteCredentialsTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'未能删除同步凭据。请先核对当前账号和自动同步状态，确认后再操作。'**
  String get flowCouldNotDeleteCredentialsTryAgain;

  /// No description provided for @flowDeleteUserCredentials.
  ///
  /// In zh, this message translates to:
  /// **'删除用户凭据'**
  String get flowDeleteUserCredentials;

  /// No description provided for @flowAllThreeSourcesShareTheseCredentialsDeleting.
  ///
  /// In zh, this message translates to:
  /// **'三个数据源共用此凭据，删除时会关闭全部自动同步。'**
  String get flowAllThreeSourcesShareTheseCredentialsDeleting;

  /// No description provided for @flowCabinetIdentityCachedQuickSyncIsReady.
  ///
  /// In zh, this message translates to:
  /// **'机台身份已缓存，现在可以使用快速同步'**
  String get flowCabinetIdentityCachedQuickSyncIsReady;

  /// No description provided for @flowCouldNotLinkCabinetIdentityP0.
  ///
  /// In zh, this message translates to:
  /// **'绑定机台身份失败：{p0}'**
  String flowCouldNotLinkCabinetIdentityP0(String p0);

  /// No description provided for @flowReadsOnlyUserIdForQuickSyncDoes.
  ///
  /// In zh, this message translates to:
  /// **'只读取 userId 用于快速同步，不读取成绩，也不会执行普通同步。'**
  String get flowReadsOnlyUserIdForQuickSyncDoes;

  /// No description provided for @flowVerifyAndSave.
  ///
  /// In zh, this message translates to:
  /// **'验证并缓存'**
  String get flowVerifyAndSave;

  /// No description provided for @flowValidQRStringDetectedAndFilledIn.
  ///
  /// In zh, this message translates to:
  /// **'已识别到有效二维码字符串，已自动填入'**
  String get flowValidQRStringDetectedAndFilledIn;

  /// No description provided for @flowClipboardIsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板为空'**
  String get flowClipboardIsEmpty;

  /// No description provided for @flowClipboardContentIsNotAValidLogin.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板内容不是有效的登入二维码，仍要填入吗？'**
  String get flowClipboardContentIsNotAValidLogin;

  /// No description provided for @flowFillIn.
  ///
  /// In zh, this message translates to:
  /// **'填入'**
  String get flowFillIn;

  /// No description provided for @flowNoQRCodeFoundInTheImage.
  ///
  /// In zh, this message translates to:
  /// **'未在图片中检测到二维码'**
  String get flowNoQRCodeFoundInTheImage;

  /// No description provided for @flowCouldNotReadQRContentFromThe.
  ///
  /// In zh, this message translates to:
  /// **'未能从图片中识别到二维码内容'**
  String get flowCouldNotReadQRContentFromThe;

  /// No description provided for @flowQRCodeDetectedAndFilledIn.
  ///
  /// In zh, this message translates to:
  /// **'已识别到二维码，已自动填入'**
  String get flowQRCodeDetectedAndFilledIn;

  /// No description provided for @flowRecognitionFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'识别失败: {p0}'**
  String flowRecognitionFailedP0(String p0);

  /// No description provided for @flowScanFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'扫描失败: {p0}'**
  String flowScanFailedP0(String p0);

  /// No description provided for @flowReadClipboard.
  ///
  /// In zh, this message translates to:
  /// **'读取剪贴板'**
  String get flowReadClipboard;

  /// No description provided for @flowReadFromGallery.
  ///
  /// In zh, this message translates to:
  /// **'从相册识别'**
  String get flowReadFromGallery;

  /// No description provided for @flowScanQRCode.
  ///
  /// In zh, this message translates to:
  /// **'扫描二维码'**
  String get flowScanQRCode;

  /// No description provided for @flowCameraErrorP0.
  ///
  /// In zh, this message translates to:
  /// **'摄像头错误: {p0}'**
  String flowCameraErrorP0(String p0);

  /// No description provided for @flowBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get flowBack;

  /// No description provided for @flowCouldNotOpenTheLinkCopiedTo.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接，链接已复制到剪贴板，请手动粘贴到浏览器打开'**
  String get flowCouldNotOpenTheLinkCopiedTo;

  /// No description provided for @flowStillNoQQIDFoundCheckThat.
  ///
  /// In zh, this message translates to:
  /// **'还是没读到 QQ 号。请确认已在水鱼官网保存，或重新登录一次水鱼账号'**
  String get flowStillNoQQIDFoundCheckThat;

  /// No description provided for @flowLinkedQQFoundP0.
  ///
  /// In zh, this message translates to:
  /// **'已读到绑定 QQ：{p0}'**
  String flowLinkedQQFoundP0(String p0);

  /// No description provided for @flowNoQQIDFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到 QQ 号'**
  String get flowNoQQIDFound;

  /// No description provided for @flowAuthorizationOpenedReturnAfterAuthorizingAndTap.
  ///
  /// In zh, this message translates to:
  /// **'已打开授权页，完成授权后回到这里点「我已授权，重新检测」'**
  String get flowAuthorizationOpenedReturnAfterAuthorizingAndTap;

  /// No description provided for @flowAuthorizedYouCanNowRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'授权成功，现在可以刷新数据了'**
  String get flowAuthorizedYouCanNowRefreshData;

  /// No description provided for @flowAuthorizationNotDetectedApproveAccessInYour.
  ///
  /// In zh, this message translates to:
  /// **'还没检测到授权，请确认在浏览器里点了「同意」'**
  String get flowAuthorizationNotDetectedApproveAccessInYour;

  /// No description provided for @flowCheckFailedVerifyYourConnectionAndTry.
  ///
  /// In zh, this message translates to:
  /// **'检测失败，请检查网络后重试'**
  String get flowCheckFailedVerifyYourConnectionAndTry;

  /// No description provided for @flowCurrentDataSource.
  ///
  /// In zh, this message translates to:
  /// **'当前数据源：'**
  String get flowCurrentDataSource;

  /// No description provided for @flowConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get flowConfirm;

  /// No description provided for @flowLXNSAuthorizationSavedItRenewsAutomaticallyNo.
  ///
  /// In zh, this message translates to:
  /// **'已保存落雪 OAuth 授权，后续将自动续期。'**
  String get flowLXNSAuthorizationSavedItRenewsAutomaticallyNo;

  /// No description provided for @flowAuthorize2.
  ///
  /// In zh, this message translates to:
  /// **'点击授权'**
  String get flowAuthorize2;

  /// No description provided for @flowAuthorizationButtonNotWorking.
  ///
  /// In zh, this message translates to:
  /// **'点击授权没反应？'**
  String get flowAuthorizationButtonNotWorking;

  /// No description provided for @flowCopyThisLinkAndOpenItManually.
  ///
  /// In zh, this message translates to:
  /// **'请复制链接后在浏览器中手动打开完成授权：'**
  String get flowCopyThisLinkAndOpenItManually;

  /// No description provided for @flowCopyAuthorizationLink.
  ///
  /// In zh, this message translates to:
  /// **'复制授权链接'**
  String get flowCopyAuthorizationLink;

  /// No description provided for @flowAuthorizationLinkCopiedPasteItIntoYour.
  ///
  /// In zh, this message translates to:
  /// **'授权链接已复制，请在浏览器中粘贴打开'**
  String get flowAuthorizationLinkCopiedPasteItIntoYour;

  /// No description provided for @flowAfterAuthorizingCopyTheCodeShownOn.
  ///
  /// In zh, this message translates to:
  /// **'授权后复制页面上显示的授权码，粘贴到下方输入框'**
  String get flowAfterAuthorizingCopyTheCodeShownOn;

  /// No description provided for @flowEnterAuthorizationCode.
  ///
  /// In zh, this message translates to:
  /// **'请输入授权码'**
  String get flowEnterAuthorizationCode;

  /// No description provided for @flowPasteAuthorizationCode.
  ///
  /// In zh, this message translates to:
  /// **'粘贴授权码'**
  String get flowPasteAuthorizationCode;

  /// No description provided for @flowQQID.
  ///
  /// In zh, this message translates to:
  /// **'QQ 号'**
  String get flowQQID;

  /// No description provided for @flowEnterAQQIDAlreadyLinkedOn.
  ///
  /// In zh, this message translates to:
  /// **'输入已在 AWMC NET 绑定过的 QQ 号'**
  String get flowEnterAQQIDAlreadyLinkedOn;

  /// No description provided for @flowNoSignInNeeded.
  ///
  /// In zh, this message translates to:
  /// **'无需登录'**
  String get flowNoSignInNeeded;

  /// No description provided for @flowAWMCNETIsAThirdPartyScore.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET（net.wmc.pub）是第三方查分器，需通过绑定了 QQ 邮箱（数字@qq.com）的 AWMC 论坛账号完成 OAuth 2.0 授权绑定。\n首次使用若尚无档案或成绩，授权后可直接扫码同步自动建档，也可用已绑定的水鱼/落雪成绩一键初始化档案。'**
  String get flowAWMCNETIsAThirdPartyScore;

  /// No description provided for @flowLinkQQUploadScoresOnAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'去 AWMC NET 绑定 / 上传成绩'**
  String get flowLinkQQUploadScoresOnAWMCNET;

  /// No description provided for @flowForceFullRefreshIgnoreStaticCaches.
  ///
  /// In zh, this message translates to:
  /// **'强制完整刷新（忽略静态数据缓存）'**
  String get flowForceFullRefreshIgnoreStaticCaches;

  /// No description provided for @flowMaidataStillUpdatesAsASeparateBackground.
  ///
  /// In zh, this message translates to:
  /// **'maidata 仍作为独立后台辅助任务更新'**
  String get flowMaidataStillUpdatesAsASeparateBackground;

  /// No description provided for @flowSignInThroughMeSignInTo.
  ///
  /// In zh, this message translates to:
  /// **'请先在「我的 → 账号与授权 → 绑定与授权管理」完成水鱼 OAuth 授权'**
  String get flowSignInThroughMeSignInTo;

  /// No description provided for @flowYourDivingFishAccountHasNoQQ.
  ///
  /// In zh, this message translates to:
  /// **'你的水鱼账号还没绑定 QQ 号，请先到水鱼官网「编辑个人资料」里填上'**
  String get flowYourDivingFishAccountHasNoQQ;

  /// No description provided for @flowEnterYourLXNSAuthorizationCodeFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先填写落雪授权码'**
  String get flowEnterYourLXNSAuthorizationCodeFirst;

  /// No description provided for @flowEnterYourAWMCNETQQID.
  ///
  /// In zh, this message translates to:
  /// **'请输入 AWMC NET 的 QQ 号'**
  String get flowEnterYourAWMCNETQQID;

  /// No description provided for @flowInvalidQQID512DigitsRequired.
  ///
  /// In zh, this message translates to:
  /// **'QQ 号格式不对（应为 5–12 位数字）'**
  String get flowInvalidQQID512DigitsRequired;

  /// No description provided for @flowCannotRefreshWithoutAConnectionConnectAnd.
  ///
  /// In zh, this message translates to:
  /// **'当前无网络连接，无法刷新数据。请联网后重试。'**
  String get flowCannotRefreshWithoutAConnectionConnectAnd;

  /// No description provided for @flowCouldNotOpenABrowserLinkCopied2.
  ///
  /// In zh, this message translates to:
  /// **'无法打开浏览器，链接已复制到剪贴板，请手动粘贴到浏览器打开'**
  String get flowCouldNotOpenABrowserLinkCopied2;

  /// No description provided for @flowAWMCNETOffersPublicScoreLookupBy.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 按 QQ 号公开查询成绩，无需登录或授权。\n前提是该 QQ 已在 net.wmc.pub 绑定并上传过成绩。'**
  String get flowAWMCNETOffersPublicScoreLookupBy;

  /// No description provided for @flowForceRefreshCachedData.
  ///
  /// In zh, this message translates to:
  /// **'强制刷新缓存数据'**
  String get flowForceRefreshCachedData;

  /// No description provided for @flowDeselectAll.
  ///
  /// In zh, this message translates to:
  /// **'全不选'**
  String get flowDeselectAll;

  /// No description provided for @flowSelectAll.
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get flowSelectAll;

  /// No description provided for @flowSelectedCachesAreIgnoredAndFetchedFrom.
  ///
  /// In zh, this message translates to:
  /// **'勾选 = 在本次刷新中忽略该缓存，强制走网络；未勾选 = 命中缓存则跳过。'**
  String get flowSelectedCachesAreIgnoredAndFetchedFrom;

  /// No description provided for @flowLoading2.
  ///
  /// In zh, this message translates to:
  /// **'加载中…'**
  String get flowLoading2;

  /// No description provided for @flowConnectedP0P1Ms.
  ///
  /// In zh, this message translates to:
  /// **'连通：{p0} · {p1}ms'**
  String flowConnectedP0P1Ms(String p0, String p1);

  /// No description provided for @flowFailedP0P1Ms.
  ///
  /// In zh, this message translates to:
  /// **'失败：{p0} ({p1}ms)'**
  String flowFailedP0P1Ms(String p0, String p1);

  /// No description provided for @flowTest.
  ///
  /// In zh, this message translates to:
  /// **'测试'**
  String get flowTest;

  /// No description provided for @flowRoute.
  ///
  /// In zh, this message translates to:
  /// **'线路'**
  String get flowRoute;

  /// No description provided for @flowP0LastRefreshFailedShowingOlderData.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 上次刷新失败，显示的是旧数据'**
  String flowP0LastRefreshFailedShowingOlderData(String p0);

  /// No description provided for @flowP0Last100P1SamplesAvgP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}近100次 / {p1}样本 / 平均{p2} / 成功{p3}%'**
  String flowP0Last100P1SamplesAvgP2(
      String p0, String p1, String p2, String p3);

  /// No description provided for @flowSyncStatistics.
  ///
  /// In zh, this message translates to:
  /// **'同步统计'**
  String get flowSyncStatistics;

  /// No description provided for @flowTracksDurationAndOutcomeForTheLatest.
  ///
  /// In zh, this message translates to:
  /// **'记录最近 {p0} 次同步的耗时与成败（所有使用者共享，仅含耗时/成败，不含二维码与账号信息）。'**
  String flowTracksDurationAndOutcomeForTheLatest(String p0);

  /// No description provided for @flowNormalSyncP0.
  ///
  /// In zh, this message translates to:
  /// **'普通同步 · {p0}'**
  String flowNormalSyncP0(String p0);

  /// No description provided for @flowStatisticsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'统计不可用'**
  String get flowStatisticsUnavailable;

  /// No description provided for @flowNoRecordsYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无记录'**
  String get flowNoRecordsYet;

  /// No description provided for @flowFailed.
  ///
  /// In zh, this message translates to:
  /// **'失败'**
  String get flowFailed;

  /// No description provided for @flowP0P1UsersQueuedP2ItemsProcessing.
  ///
  /// In zh, this message translates to:
  /// **'{p0}排队用户 {p1} 人 · 处理中 {p2} 项'**
  String flowP0P1UsersQueuedP2ItemsProcessing(String p0, String p1, String p2);

  /// No description provided for @flowP0P1ChinaTime.
  ///
  /// In zh, this message translates to:
  /// **'\n{p0}：{p1}（北京时间）'**
  String flowP0P1ChinaTime(String p0, String p1);

  /// No description provided for @flowDifficultyFilter.
  ///
  /// In zh, this message translates to:
  /// **'难度筛选'**
  String get flowDifficultyFilter;

  /// No description provided for @flowRecentSearches.
  ///
  /// In zh, this message translates to:
  /// **'最近搜索'**
  String get flowRecentSearches;

  /// No description provided for @flowEG137Or134.
  ///
  /// In zh, this message translates to:
  /// **'如 13.7 或 13.4-14'**
  String get flowEG137Or134;

  /// No description provided for @flowClearP0Constant.
  ///
  /// In zh, this message translates to:
  /// **'清空{p0}定数'**
  String flowClearP0Constant(String p0);

  /// No description provided for @flowEveryEnteredDifficultyMustMatchBlankFields.
  ///
  /// In zh, this message translates to:
  /// **'填写的难度须全部满足，留空不限制。与上方「难度」及其它筛选条件取交集。'**
  String get flowEveryEnteredDifficultyMustMatchBlankFields;

  /// No description provided for @flowUTAGEIsFilledInSoNormalDifficulties.
  ///
  /// In zh, this message translates to:
  /// **'已填写 UTAGE，普通难度暂不可用；清空后恢复。'**
  String get flowUTAGEIsFilledInSoNormalDifficulties;

  /// No description provided for @flowNormalDifficultiesAreFilledInSoUTAGE.
  ///
  /// In zh, this message translates to:
  /// **'已填写普通难度，UTAGE 暂不可用；全部清空后恢复。'**
  String get flowNormalDifficultiesAreFilledInSoUTAGE;

  /// No description provided for @flowConstantFilter.
  ///
  /// In zh, this message translates to:
  /// **'定数筛选'**
  String get flowConstantFilter;

  /// No description provided for @flowAnyDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'任意难度'**
  String get flowAnyDifficulty;

  /// No description provided for @flowDifficultyCombination.
  ///
  /// In zh, this message translates to:
  /// **'按难度组合'**
  String get flowDifficultyCombination;

  /// No description provided for @flowClearConstants.
  ///
  /// In zh, this message translates to:
  /// **'清空定数'**
  String get flowClearConstants;

  /// No description provided for @flowMinimum.
  ///
  /// In zh, this message translates to:
  /// **'最小值'**
  String get flowMinimum;

  /// No description provided for @flowMaximum.
  ///
  /// In zh, this message translates to:
  /// **'最大值'**
  String get flowMaximum;

  /// No description provided for @flowNoteCountFilter.
  ///
  /// In zh, this message translates to:
  /// **'物量筛选'**
  String get flowNoteCountFilter;

  /// No description provided for @flowMinimumNotes.
  ///
  /// In zh, this message translates to:
  /// **'最少物量'**
  String get flowMinimumNotes;

  /// No description provided for @flowMaximumNotes.
  ///
  /// In zh, this message translates to:
  /// **'最多物量'**
  String get flowMaximumNotes;

  /// No description provided for @flowBPMFilter.
  ///
  /// In zh, this message translates to:
  /// **'BPM筛选'**
  String get flowBPMFilter;

  /// No description provided for @flowMinimumBPM.
  ///
  /// In zh, this message translates to:
  /// **'最小 BPM'**
  String get flowMinimumBPM;

  /// No description provided for @flowMaximumBPM.
  ///
  /// In zh, this message translates to:
  /// **'最大 BPM'**
  String get flowMaximumBPM;

  /// No description provided for @flowVersionFilter.
  ///
  /// In zh, this message translates to:
  /// **'版本筛选'**
  String get flowVersionFilter;

  /// No description provided for @flowGenreFilter.
  ///
  /// In zh, this message translates to:
  /// **'流派筛选'**
  String get flowGenreFilter;

  /// No description provided for @flowTagFilter.
  ///
  /// In zh, this message translates to:
  /// **'标签筛选'**
  String get flowTagFilter;

  /// No description provided for @flowNoTagData.
  ///
  /// In zh, this message translates to:
  /// **'暂无标签数据'**
  String get flowNoTagData;

  /// No description provided for @charterNew.
  ///
  /// In zh, this message translates to:
  /// **'提交谱师提案'**
  String get charterNew;

  /// No description provided for @charterEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配的谱师提案'**
  String get charterEmpty;

  /// No description provided for @charterProfile.
  ///
  /// In zh, this message translates to:
  /// **'谱师档案'**
  String get charterProfile;

  /// No description provided for @charterAlias.
  ///
  /// In zh, this message translates to:
  /// **'马甲'**
  String get charterAlias;

  /// No description provided for @charterNickname.
  ///
  /// In zh, this message translates to:
  /// **'玩家俗称'**
  String get charterNickname;

  /// No description provided for @charterKeyword.
  ///
  /// In zh, this message translates to:
  /// **'搜索词'**
  String get charterKeyword;

  /// No description provided for @charterCredit.
  ///
  /// In zh, this message translates to:
  /// **'原署名'**
  String get charterCredit;

  /// No description provided for @charterHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史署名'**
  String get charterHistory;

  /// No description provided for @charterPartners.
  ///
  /// In zh, this message translates to:
  /// **'合作谱师'**
  String get charterPartners;

  /// No description provided for @charterWorks.
  ///
  /// In zh, this message translates to:
  /// **'参与谱面'**
  String get charterWorks;

  /// No description provided for @charterSources.
  ///
  /// In zh, this message translates to:
  /// **'归属依据'**
  String get charterSources;

  /// No description provided for @charterOfficial.
  ///
  /// In zh, this message translates to:
  /// **'官方公开'**
  String get charterOfficial;

  /// No description provided for @charterCommunity.
  ///
  /// In zh, this message translates to:
  /// **'社区资料收录'**
  String get charterCommunity;

  /// No description provided for @charterCommunityHint.
  ///
  /// In zh, this message translates to:
  /// **'依据公开作品表整理，尚未核实官方声明。'**
  String get charterCommunityHint;

  /// No description provided for @charterListed.
  ///
  /// In zh, this message translates to:
  /// **'按原署名整理'**
  String get charterListed;

  /// No description provided for @charterPending.
  ///
  /// In zh, this message translates to:
  /// **'归属待核实'**
  String get charterPending;

  /// No description provided for @charterPendingHint.
  ///
  /// In zh, this message translates to:
  /// **'暂未关联到个人档案，不计入个人作品。'**
  String get charterPendingHint;

  /// No description provided for @charterHistoryHint.
  ///
  /// In zh, this message translates to:
  /// **'按原署名筛选，可查看对应谱面和归属依据。'**
  String get charterHistoryHint;

  /// No description provided for @charterSearchOnly.
  ///
  /// In zh, this message translates to:
  /// **'俗称和搜索词仅用于检索，不作为谱面署名。'**
  String get charterSearchOnly;

  /// No description provided for @charterSeeAll.
  ///
  /// In zh, this message translates to:
  /// **'查看全部成员'**
  String get charterSeeAll;

  /// No description provided for @charterEntry.
  ///
  /// In zh, this message translates to:
  /// **'查看谱师档案'**
  String get charterEntry;

  /// No description provided for @charterData.
  ///
  /// In zh, this message translates to:
  /// **'当前曲库署名'**
  String get charterData;

  /// No description provided for @charterSolo.
  ///
  /// In zh, this message translates to:
  /// **'独作'**
  String get charterSolo;

  /// No description provided for @charterCollaboration.
  ///
  /// In zh, this message translates to:
  /// **'合作'**
  String get charterCollaboration;

  /// No description provided for @charterExact.
  ///
  /// In zh, this message translates to:
  /// **'仅主名署名'**
  String get charterExact;

  /// No description provided for @charterContribute.
  ///
  /// In zh, this message translates to:
  /// **'谱师资料纠错与投票'**
  String get charterContribute;

  /// No description provided for @charterProposalTitle.
  ///
  /// In zh, this message translates to:
  /// **'谱师名与建议改动'**
  String get charterProposalTitle;

  /// No description provided for @charterEvidence.
  ///
  /// In zh, this message translates to:
  /// **'请写明原署名、曲名、谱面类型、难度及可核对的出处。'**
  String get charterEvidence;

  /// No description provided for @charterReview.
  ///
  /// In zh, this message translates to:
  /// **'提案将公开展示。玩家可投票和补充证据，管理员核实后更新资料。请只使用公开署名。'**
  String get charterReview;

  /// No description provided for @flowCharterFilter.
  ///
  /// In zh, this message translates to:
  /// **'谱师筛选'**
  String get flowCharterFilter;

  /// No description provided for @flowArtistFilter.
  ///
  /// In zh, this message translates to:
  /// **'曲师筛选'**
  String get flowArtistFilter;

  /// No description provided for @flowClearSelection.
  ///
  /// In zh, this message translates to:
  /// **'清除选择'**
  String get flowClearSelection;

  /// No description provided for @flowLevelP0.
  ///
  /// In zh, this message translates to:
  /// **'等级 {p0}'**
  String flowLevelP0(String p0);

  /// No description provided for @flowDXChartsOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅 DX 谱面'**
  String get flowDXChartsOnly;

  /// No description provided for @flowTitlesOnly.
  ///
  /// In zh, this message translates to:
  /// **'只搜歌名'**
  String get flowTitlesOnly;

  /// No description provided for @flowSearching.
  ///
  /// In zh, this message translates to:
  /// **'正在搜索...'**
  String get flowSearching;

  /// No description provided for @flowEnterASearchKeyword.
  ///
  /// In zh, this message translates to:
  /// **'请输入搜索关键词'**
  String get flowEnterASearchKeyword;

  /// No description provided for @flowP0SongsInTheLibraryEnterA.
  ///
  /// In zh, this message translates to:
  /// **'曲库共 {p0} 首，请输入搜索关键词'**
  String flowP0SongsInTheLibraryEnterA(String p0);

  /// No description provided for @flowP0SongsFound15PerPage.
  ///
  /// In zh, this message translates to:
  /// **'找到 {p0} 首乐曲，每页 15 首'**
  String flowP0SongsFound15PerPage(String p0);

  /// No description provided for @flowReset.
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get flowReset;

  /// No description provided for @flowNoSongsMatchTheseFilters.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的歌曲'**
  String get flowNoSongsMatchTheseFilters;

  /// No description provided for @flowTryAWiderConstantRangeOrClear.
  ///
  /// In zh, this message translates to:
  /// **'试试放宽定数或清空筛选'**
  String get flowTryAWiderConstantRangeOrClear;

  /// No description provided for @flowPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一页'**
  String get flowPrevious;

  /// No description provided for @flowNext.
  ///
  /// In zh, this message translates to:
  /// **'下一页'**
  String get flowNext;

  /// No description provided for @flowCoverIndexReadyProcessedP0Covers.
  ///
  /// In zh, this message translates to:
  /// **'曲绘索引建立完成！共处理 {p0} 张曲绘'**
  String flowCoverIndexReadyProcessedP0Covers(String p0);

  /// No description provided for @flowCouldNotBuildIndexP0.
  ///
  /// In zh, this message translates to:
  /// **'索引建立失败: {p0}'**
  String flowCouldNotBuildIndexP0(String p0);

  /// No description provided for @flowChooseImageSource.
  ///
  /// In zh, this message translates to:
  /// **'选择图片来源'**
  String get flowChooseImageSource;

  /// No description provided for @flowTakePhoto.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get flowTakePhoto;

  /// No description provided for @flowPhotographCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'使用相机拍摄曲绘'**
  String get flowPhotographCoverArt;

  /// No description provided for @flowChooseACoverScreenshotFromYourGallery.
  ///
  /// In zh, this message translates to:
  /// **'从相册中选取曲绘截图'**
  String get flowChooseACoverScreenshotFromYourGallery;

  /// No description provided for @flowCameraPermissionRequired.
  ///
  /// In zh, this message translates to:
  /// **'需要相机权限'**
  String get flowCameraPermissionRequired;

  /// No description provided for @flowCouldNotSelectImageP0.
  ///
  /// In zh, this message translates to:
  /// **'选取图片失败: {p0}'**
  String flowCouldNotSelectImageP0(String p0);

  /// No description provided for @flowRecognitionFailedTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'识别失败，请重试'**
  String get flowRecognitionFailedTryAgain;

  /// No description provided for @flowRecognitionErrorP0.
  ///
  /// In zh, this message translates to:
  /// **'识别出错: {p0}'**
  String flowRecognitionErrorP0(String p0);

  /// No description provided for @flowRebuildCoverIndex.
  ///
  /// In zh, this message translates to:
  /// **'重建曲绘索引'**
  String get flowRebuildCoverIndex;

  /// No description provided for @flowThisClearsTheIndexAndRecalculatesHashes.
  ///
  /// In zh, this message translates to:
  /// **'将清除现有索引并重新为全部曲绘计算哈希。这可能需要数十秒，确定继续吗？'**
  String get flowThisClearsTheIndexAndRecalculatesHashes;

  /// No description provided for @flowRebuild.
  ///
  /// In zh, this message translates to:
  /// **'确定重建'**
  String get flowRebuild;

  /// No description provided for @flowLoading3.
  ///
  /// In zh, this message translates to:
  /// **'正在加载...'**
  String get flowLoading3;

  /// No description provided for @flowBuildingCoverIndex.
  ///
  /// In zh, this message translates to:
  /// **'正在建立曲绘索引...'**
  String get flowBuildingCoverIndex;

  /// No description provided for @flowComputingFeaturesForP0Covers.
  ///
  /// In zh, this message translates to:
  /// **'为 {p0} 张曲绘计算特征'**
  String flowComputingFeaturesForP0Covers(String p0);

  /// No description provided for @flowNeededOnlyOncePleaseWait.
  ///
  /// In zh, this message translates to:
  /// **'仅首次需要，请耐心等待'**
  String get flowNeededOnlyOncePleaseWait;

  /// No description provided for @flowTakeOrChooseACoverImage.
  ///
  /// In zh, this message translates to:
  /// **'拍摄或选择一张曲绘图片'**
  String get flowTakeOrChooseACoverImage;

  /// No description provided for @flowCropTheCoverRegionAfterSelectingFor.
  ///
  /// In zh, this message translates to:
  /// **'选取后可手动框选曲绘区域，提高识别准确率'**
  String get flowCropTheCoverRegionAfterSelectingFor;

  /// No description provided for @flowImageReady.
  ///
  /// In zh, this message translates to:
  /// **'图片已就绪'**
  String get flowImageReady;

  /// No description provided for @flowMatchConfidenceIsTooLowThisMay.
  ///
  /// In zh, this message translates to:
  /// **'匹配度过低，可能不是曲绘照片，请重新框选裁剪区域后再试'**
  String get flowMatchConfidenceIsTooLowThisMay;

  /// No description provided for @flowInputImage.
  ///
  /// In zh, this message translates to:
  /// **'输入图片'**
  String get flowInputImage;

  /// No description provided for @flowMatchedCover.
  ///
  /// In zh, this message translates to:
  /// **'匹配曲绘'**
  String get flowMatchedCover;

  /// No description provided for @flowCombinedMatchUnreliable.
  ///
  /// In zh, this message translates to:
  /// **'综合匹配（不可靠）'**
  String get flowCombinedMatchUnreliable;

  /// No description provided for @flowCombinedMatch.
  ///
  /// In zh, this message translates to:
  /// **'综合匹配'**
  String get flowCombinedMatch;

  /// No description provided for @flowTop10Matches.
  ///
  /// In zh, this message translates to:
  /// **'识别结果 Top 10'**
  String get flowTop10Matches;

  /// No description provided for @flowSongP0.
  ///
  /// In zh, this message translates to:
  /// **'歌曲 #{p0}'**
  String flowSongP0(String p0);

  /// No description provided for @flowChooseImage.
  ///
  /// In zh, this message translates to:
  /// **'选择图片'**
  String get flowChooseImage;

  /// No description provided for @flowRecognizing.
  ///
  /// In zh, this message translates to:
  /// **'识别中...'**
  String get flowRecognizing;

  /// No description provided for @flowStartRecognition.
  ///
  /// In zh, this message translates to:
  /// **'开始识别'**
  String get flowStartRecognition;

  /// No description provided for @flowCropAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新裁剪'**
  String get flowCropAgain;

  /// No description provided for @flowChooseAgain.
  ///
  /// In zh, this message translates to:
  /// **'重选'**
  String get flowChooseAgain;

  /// No description provided for @flowRecognizeAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新识别'**
  String get flowRecognizeAgain;

  /// No description provided for @flowChooseAnother.
  ///
  /// In zh, this message translates to:
  /// **'再选一张'**
  String get flowChooseAnother;

  /// No description provided for @flowCoverIndexReady.
  ///
  /// In zh, this message translates to:
  /// **'曲绘索引就绪'**
  String get flowCoverIndexReady;

  /// No description provided for @flowIndexNotBuilt.
  ///
  /// In zh, this message translates to:
  /// **'索引未建立'**
  String get flowIndexNotBuilt;

  /// No description provided for @flowRebuildIndex.
  ///
  /// In zh, this message translates to:
  /// **'重建索引'**
  String get flowRebuildIndex;

  /// No description provided for @flowCannotReadThisImageTryAnother.
  ///
  /// In zh, this message translates to:
  /// **'图片无法读取，请换一张图片重试'**
  String get flowCannotReadThisImageTryAnother;

  /// No description provided for @flowCropFailedContinuingWithTheOriginalImage.
  ///
  /// In zh, this message translates to:
  /// **'裁剪失败，将使用原图继续'**
  String get flowCropFailedContinuingWithTheOriginalImage;

  /// No description provided for @flowDragTheCornersToSelectCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'拖动角点框选曲绘区域'**
  String get flowDragTheCornersToSelectCoverArt;

  /// No description provided for @flowProcessing.
  ///
  /// In zh, this message translates to:
  /// **'处理中...'**
  String get flowProcessing;

  /// No description provided for @flowDragCornersToResizeDragInsideTo.
  ///
  /// In zh, this message translates to:
  /// **'拖拽四角调整范围  |  拖拽框内移动位置'**
  String get flowDragCornersToResizeDragInsideTo;

  /// No description provided for @flowNoDivingFishImportTokenSignIn.
  ///
  /// In zh, this message translates to:
  /// **'单曲 OCR 上传需要水鱼 Import-Token，请先在水鱼网页「编辑个人资料」复制并在自动同步个人密钥处保存'**
  String get flowNoDivingFishImportTokenSignIn;

  /// No description provided for @flowAddedToDivingFishP0.
  ///
  /// In zh, this message translates to:
  /// **'已新增到水鱼：{p0}'**
  String flowAddedToDivingFishP0(String p0);

  /// No description provided for @flowDivingFishScoreUpdatedP0.
  ///
  /// In zh, this message translates to:
  /// **'已更新水鱼成绩：{p0}'**
  String flowDivingFishScoreUpdatedP0(String p0);

  /// No description provided for @flowCannotParseSongIDForLXNSSync.
  ///
  /// In zh, this message translates to:
  /// **'无法解析曲目 ID，不能同步到落雪'**
  String get flowCannotParseSongIDForLXNSSync;

  /// No description provided for @flowNoLXNSPersonalAPIKeySetIt.
  ///
  /// In zh, this message translates to:
  /// **'尚未授权落雪账号，请先到「绑定与授权管理」完成落雪 OAuth 授权'**
  String get flowNoLXNSPersonalAPIKeySetIt;

  /// No description provided for @flowPhotographTheCabinetResultScreen.
  ///
  /// In zh, this message translates to:
  /// **'对着结算页面拍一张'**
  String get flowPhotographTheCabinetResultScreen;

  /// No description provided for @flowChooseAPhotographedResultScreen.
  ///
  /// In zh, this message translates to:
  /// **'选取已经拍好的结算画面'**
  String get flowChooseAPhotographedResultScreen;

  /// No description provided for @flowNoScoreRecognizedCropCloserToThe.
  ///
  /// In zh, this message translates to:
  /// **'没有识别出成绩，可裁剪得更贴近结算区域后重试'**
  String get flowNoScoreRecognizedCropCloserToThe;

  /// No description provided for @flowCorrectRecognitionResults.
  ///
  /// In zh, this message translates to:
  /// **'修正识别结果'**
  String get flowCorrectRecognitionResults;

  /// No description provided for @flowRecognitionIsNotAlwaysAccurateEditedValues.
  ///
  /// In zh, this message translates to:
  /// **'识别不可能百分百准确，这里改过的值会直接替换卡片上的显示'**
  String get flowRecognitionIsNotAlwaysAccurateEditedValues;

  /// No description provided for @flowDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'难度'**
  String get flowDifficulty;

  /// No description provided for @flowSelectASongFirstToListIts.
  ///
  /// In zh, this message translates to:
  /// **'先选定一首歌曲，才能列出它实际有的难度'**
  String get flowSelectASongFirstToListIts;

  /// No description provided for @flowConstantP0.
  ///
  /// In zh, this message translates to:
  /// **'定数 {p0}'**
  String flowConstantP0(String p0);

  /// No description provided for @flowConstantP02.
  ///
  /// In zh, this message translates to:
  /// **' · 定数 {p0}'**
  String flowConstantP02(String p0);

  /// No description provided for @flowAchievement.
  ///
  /// In zh, this message translates to:
  /// **'达成率 (%)'**
  String get flowAchievement;

  /// No description provided for @flowDXScore.
  ///
  /// In zh, this message translates to:
  /// **'DX 分数'**
  String get flowDXScore;

  /// No description provided for @flowCombo.
  ///
  /// In zh, this message translates to:
  /// **'连击'**
  String get flowCombo;

  /// No description provided for @flowSync.
  ///
  /// In zh, this message translates to:
  /// **'同步'**
  String get flowSync;

  /// No description provided for @flowEmptyMeansNoMarkerSyncMarkersUse.
  ///
  /// In zh, this message translates to:
  /// **'「空」表示不设置该标记。同步标记会按水鱼的值域提交（FS / FS+ / FDX / FDX+ / SYNC）。'**
  String get flowEmptyMeansNoMarkerSyncMarkersUse;

  /// No description provided for @flowRestoreRecognizedValues.
  ///
  /// In zh, this message translates to:
  /// **'恢复为识别结果'**
  String get flowRestoreRecognizedValues;

  /// No description provided for @flowEmpty.
  ///
  /// In zh, this message translates to:
  /// **'空'**
  String get flowEmpty;

  /// No description provided for @flowNoSongData.
  ///
  /// In zh, this message translates to:
  /// **'暂无歌曲数据'**
  String get flowNoSongData;

  /// No description provided for @flowNoMatchingSong.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的歌曲'**
  String get flowNoMatchingSong;

  /// No description provided for @flowRecognizingScores.
  ///
  /// In zh, this message translates to:
  /// **'正在识别成绩'**
  String get flowRecognizingScores;

  /// No description provided for @flowMatchingCoverArtAndTitlesUsuallyTakes.
  ///
  /// In zh, this message translates to:
  /// **'曲绘 + 标题双路匹配，通常需要几秒'**
  String get flowMatchingCoverArtAndTitlesUsuallyTakes;

  /// No description provided for @flowPhotographACabinetResultScreen.
  ///
  /// In zh, this message translates to:
  /// **'对着结算页面拍一张照片'**
  String get flowPhotographACabinetResultScreen;

  /// No description provided for @flowRecognizesTitleAchievementDXScoreDifficultyAnd.
  ///
  /// In zh, this message translates to:
  /// **'自动识别曲名、达成率、DX 分数、难度与 FC/FS'**
  String get flowRecognizesTitleAchievementDXScoreDifficultyAnd;

  /// No description provided for @flowImageReadyTapStartRecognitionBelow.
  ///
  /// In zh, this message translates to:
  /// **'图片已就绪，点击下方「开始识别」'**
  String get flowImageReadyTapStartRecognitionBelow;

  /// No description provided for @flowRecognitionCompleteP0P1Succeeded.
  ///
  /// In zh, this message translates to:
  /// **'识别完成 · {p0}/{p1} 张成功'**
  String flowRecognitionCompleteP0P1Succeeded(String p0, String p1);

  /// No description provided for @flowCouldNotRecognizeAScore.
  ///
  /// In zh, this message translates to:
  /// **'未能识别出成绩'**
  String get flowCouldNotRecognizeAScore;

  /// No description provided for @flowSongTitleNotRecognized.
  ///
  /// In zh, this message translates to:
  /// **'未识别出曲名'**
  String get flowSongTitleNotRecognized;

  /// No description provided for @flowAchievement2.
  ///
  /// In zh, this message translates to:
  /// **'达成率'**
  String get flowAchievement2;

  /// No description provided for @flowMatchSourceP0.
  ///
  /// In zh, this message translates to:
  /// **'命中来源：{p0}'**
  String flowMatchSourceP0(String p0);

  /// No description provided for @flowEditThisResult.
  ///
  /// In zh, this message translates to:
  /// **'编辑此项'**
  String get flowEditThisResult;

  /// No description provided for @flowSyncing.
  ///
  /// In zh, this message translates to:
  /// **'同步中...'**
  String get flowSyncing;

  /// No description provided for @flowSyncToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'同步到水鱼'**
  String get flowSyncToDivingFish;

  /// No description provided for @flowSyncToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'同步到落雪'**
  String get flowSyncToLXNS;

  /// No description provided for @flowCannotSyncYetP0.
  ///
  /// In zh, this message translates to:
  /// **'暂不能同步：{p0}'**
  String flowCannotSyncYetP0(String p0);

  /// No description provided for @flowOtherCandidatesP0.
  ///
  /// In zh, this message translates to:
  /// **'其它候选：{p0}'**
  String flowOtherCandidatesP0(String p0);

  /// No description provided for @flowRecognizeAgain2.
  ///
  /// In zh, this message translates to:
  /// **'再次识别'**
  String get flowRecognizeAgain2;

  /// No description provided for @flowUseAnotherImage.
  ///
  /// In zh, this message translates to:
  /// **'换一张'**
  String get flowUseAnotherImage;

  /// No description provided for @flowClearAndChooseAgain.
  ///
  /// In zh, this message translates to:
  /// **'清除重选'**
  String get flowClearAndChooseAgain;

  /// No description provided for @flowSignInToMaimaiScoreHubFirst.
  ///
  /// In zh, this message translates to:
  /// **'先登录 maimai Score Hub'**
  String get flowSignInToMaimaiScoreHubFirst;

  /// No description provided for @flowResultRecognitionRequiresSignInRequestA.
  ///
  /// In zh, this message translates to:
  /// **'识别结算画面需要登录。在舞萌 | 中二公众号请求并打开登入二维码，扫描后把字符串填到下面。只用来认证，不会抓取或同步成绩；登录状态保存在本机，之后不用重复登录。'**
  String get flowResultRecognitionRequiresSignInRequestA;

  /// No description provided for @flowSigningIn2.
  ///
  /// In zh, this message translates to:
  /// **'登录中…'**
  String get flowSigningIn2;

  /// No description provided for @flowDragCornersToSelectTheResultArea.
  ///
  /// In zh, this message translates to:
  /// **'拖动角点框选成绩区域'**
  String get flowDragCornersToSelectTheResultArea;

  /// No description provided for @flowStoragePermissionIsNeededToSaveVersion.
  ///
  /// In zh, this message translates to:
  /// **'需要存储权限才能保存版本图，请在设置中开启权限'**
  String get flowStoragePermissionIsNeededToSaveVersion;

  /// No description provided for @flowImageSavedToGallery.
  ///
  /// In zh, this message translates to:
  /// **'图片已保存到相册'**
  String get flowImageSavedToGallery;

  /// No description provided for @flowPhotoLibraryAddPermissionRequired.
  ///
  /// In zh, this message translates to:
  /// **'请在系统设置中允许 ChiffonMai 添加照片。'**
  String get flowPhotoLibraryAddPermissionRequired;

  /// No description provided for @flowCouldNotSaveToPhotoLibrary.
  ///
  /// In zh, this message translates to:
  /// **'无法将图片保存到相册。'**
  String get flowCouldNotSaveToPhotoLibrary;

  /// No description provided for @flowSaveFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'未能保存「{p0}」。请检查剩余空间，重新打开页面核对后再试。'**
  String flowSaveFailedP0(String p0);

  /// No description provided for @flowSaveImage.
  ///
  /// In zh, this message translates to:
  /// **'保存图片'**
  String get flowSaveImage;

  /// No description provided for @flowJapan.
  ///
  /// In zh, this message translates to:
  /// **'日服'**
  String get flowJapan;

  /// No description provided for @flowChina.
  ///
  /// In zh, this message translates to:
  /// **'国服'**
  String get flowChina;

  /// No description provided for @flowJapanVersion.
  ///
  /// In zh, this message translates to:
  /// **'日服版本'**
  String get flowJapanVersion;

  /// No description provided for @flowChinaVersion.
  ///
  /// In zh, this message translates to:
  /// **'国服版本'**
  String get flowChinaVersion;

  /// No description provided for @flowP0VersionsInReleaseOrderTapAn.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 个版本，按发行顺序排列。点击版本图可放大查看或保存。'**
  String flowP0VersionsInReleaseOrderTapAn(String p0);

  /// No description provided for @flowP0VersionImageNotAvailableYet.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，版本图待补充'**
  String flowP0VersionImageNotAvailableYet(String p0);

  /// No description provided for @flowP0ViewVersionImage.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，点击查看版本图'**
  String flowP0ViewVersionImage(String p0);

  /// No description provided for @flowImagePending.
  ///
  /// In zh, this message translates to:
  /// **'图片待补'**
  String get flowImagePending;

  /// No description provided for @flowVersionImageNotAvailableYet.
  ///
  /// In zh, this message translates to:
  /// **'等待补充版本图'**
  String get flowVersionImageNotAvailableYet;

  /// No description provided for @flowTapToEnlarge.
  ///
  /// In zh, this message translates to:
  /// **'点击查看大图'**
  String get flowTapToEnlarge;

  /// No description provided for @flowAboutThisComparison.
  ///
  /// In zh, this message translates to:
  /// **'口径说明'**
  String get flowAboutThisComparison;

  /// No description provided for @flowNoSongsInThisSection.
  ///
  /// In zh, this message translates to:
  /// **'这一段里没有曲目'**
  String get flowNoSongsInThisSection;

  /// No description provided for @flowChinaDivingFishUpdateFrontier.
  ///
  /// In zh, this message translates to:
  /// **'国服（水鱼）更新前沿'**
  String get flowChinaDivingFishUpdateFrontier;

  /// No description provided for @flowJapanDebutP0P1.
  ///
  /// In zh, this message translates to:
  /// **'日服首发 {p0} · {p1}'**
  String flowJapanDebutP0P1(String p0, String p1);

  /// No description provided for @flowFirstReleaseMeansTheJapanReleaseDate.
  ///
  /// In zh, this message translates to:
  /// **'「首次上线」显示的是日服首发时间，不是国服上线时间。候选按首发日期识别，并从已确认待补批次补齐遗漏；日期缺失时才参考 ID，较小 ID 的新曲也会纳入。'**
  String get flowFirstReleaseMeansTheJapanReleaseDate;

  /// No description provided for @flowExcludedP0SongsReleasedEarlyInChina.
  ///
  /// In zh, this message translates to:
  /// **'已排除 {p0} 首国服超前上线曲目（{p1}）—— 它们会把前沿顶高，让真正待补的曲子排不进候选。'**
  String flowExcludedP0SongsReleasedEarlyInChina(String p0, String p1);

  /// No description provided for @flowP0P1JapanP2.
  ///
  /// In zh, this message translates to:
  /// **'#{p0} · {p1} · 日服 {p2}'**
  String flowP0P1JapanP2(String p0, String p1, String p2);

  /// No description provided for @flowNoCachedLibraryYet.
  ///
  /// In zh, this message translates to:
  /// **'曲库还没有缓存'**
  String get flowNoCachedLibraryYet;

  /// No description provided for @flowThisPageUsesTheLocalDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'本页的数据来自本地曲库（水鱼 + union）。\n请先在首页执行一次「拉取成绩并更新数据」，把曲库拉下来后再回来查看。'**
  String get flowThisPageUsesTheLocalDivingFish;

  /// No description provided for @flowHowThisPageWorks.
  ///
  /// In zh, this message translates to:
  /// **'这个页面的口径'**
  String get flowHowThisPageWorks;

  /// No description provided for @flow1DataSources.
  ///
  /// In zh, this message translates to:
  /// **'1. 数据来源'**
  String get flow1DataSources;

  /// No description provided for @flowTheLocalLibraryCombinesDivingFishAll.
  ///
  /// In zh, this message translates to:
  /// **'本地曲库 = 水鱼（国服全量歌曲）+ union（全量歌曲）。合并时 union 独有的那批会打上 isExtra 标记，本页据此区分来源；已确认的国服超前上线名单优先于这个标记。所以整个页面离线可用，与网络无关。'**
  String get flowTheLocalLibraryCombinesDivingFishAll;

  /// No description provided for @flow2DefiningTheUpdateFrontier.
  ///
  /// In zh, this message translates to:
  /// **'2. 更新前沿怎么定'**
  String get flow2DefiningTheUpdateFrontier;

  /// No description provided for @flowRegularChinaSongsInDivingFishAre.
  ///
  /// In zh, this message translates to:
  /// **'先筛出水鱼曲库里的国服常规曲，再按首发日期从新到旧排列，第一首作为「国服最新」。日期缺失或格式异常时参考 ID，所以这条前沿近似等于「国服已经追到哪」。\n宴会场（6 位 id）与 maidata 追加曲不参与判定。\n国服**超前上线**的曲目（国服先于日服上，id 却排最新）也不参与 —— 它们会把前沿顶高，让真正待补的曲子排不进候选。'**
  String get flowRegularChinaSongsInDivingFishAre;

  /// No description provided for @flow3CompletingTheCandidateList.
  ///
  /// In zh, this message translates to:
  /// **'3. 候选怎么补齐'**
  String get flow3CompletingTheCandidateList;

  /// No description provided for @flowStartWithUnionOnlyRegularSongsUsing.
  ///
  /// In zh, this message translates to:
  /// **'先取 union 独有的常规曲，以前沿的日服首发日期作为参考起点；如果已确认待补批次中仍有更早的未收录曲目，起点下移至该批最早日期。\n· 首发不早于起点的曲目都纳入，包含同一天以及 ID 较小的歌曲；\n· 日期缺失或异常时才按 ID 判断，已确认待补曲始终保留；\n· 早于起点的旧曲单独列出，不据此断定区域独占；候选只是参考，实际更新以官方公告为准。'**
  String get flowStartWithUnionOnlyRegularSongsUsing;

  /// No description provided for @flow4WhatFirstReleaseMeans.
  ///
  /// In zh, this message translates to:
  /// **'4. 「首次上线」是什么时间'**
  String get flow4WhatFirstReleaseMeans;

  /// No description provided for @flowTheDebutDatesFromDivingFishAnd.
  ///
  /// In zh, this message translates to:
  /// **'水鱼与 union 提供的首发日期都是**日服**时间，不是国服上线时间 —— 这也是「曲目详情页显示首次上线、却看不出国服上没上」的原因。'**
  String get flowTheDebutDatesFromDivingFishAnd;

  /// No description provided for @flowUpdateDataTemporarilyUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时读不到更新数据'**
  String get flowUpdateDataTemporarilyUnavailable;

  /// No description provided for @flowRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get flowRetry;

  /// No description provided for @flowReleaseContents.
  ///
  /// In zh, this message translates to:
  /// **'配信内容'**
  String get flowReleaseContents;

  /// No description provided for @flowCouldNotLoadReleaseDataRetry.
  ///
  /// In zh, this message translates to:
  /// **'配信数据读取失败，重试'**
  String get flowCouldNotLoadReleaseDataRetry;

  /// No description provided for @flowNoContentDetails.
  ///
  /// In zh, this message translates to:
  /// **'暂无内容明细'**
  String get flowNoContentDetails;

  /// No description provided for @flowP0OtherItemsNotShown.
  ///
  /// In zh, this message translates to:
  /// **'其余 {p0} 项未列出'**
  String flowP0OtherItemsNotShown(String p0);

  /// No description provided for @flowLXNSMaimaiDXScoreTracker.
  ///
  /// In zh, this message translates to:
  /// **'落雪咖啡屋 maimai DX 查分器'**
  String get flowLXNSMaimaiDXScoreTracker;

  /// No description provided for @flowPreviousMonthWithUpdates.
  ///
  /// In zh, this message translates to:
  /// **'上一个有更新的月份'**
  String get flowPreviousMonthWithUpdates;

  /// No description provided for @flowChooseYearAndMonthCurrentP0P1.
  ///
  /// In zh, this message translates to:
  /// **'选择年月，当前 {p0} 年 {p1} 月'**
  String flowChooseYearAndMonthCurrentP0P1(String p0, String p1);

  /// No description provided for @flowP0P1.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 年 {p1} 月'**
  String flowP0P1(String p0, String p1);

  /// No description provided for @flowReleaseRecordOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅有配信记录'**
  String get flowReleaseRecordOnly;

  /// No description provided for @flowP0UpdatesP1Songs.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 次更新 {p1} 首歌曲'**
  String flowP0UpdatesP1Songs(String p0, String p1);

  /// No description provided for @flowNextMonthWithUpdates.
  ///
  /// In zh, this message translates to:
  /// **'下一个有更新的月份'**
  String get flowNextMonthWithUpdates;

  /// No description provided for @flowRelease.
  ///
  /// In zh, this message translates to:
  /// **'配信'**
  String get flowRelease;

  /// No description provided for @flowP0P1P2P3.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 月 {p1} 日{p2}{p3}'**
  String flowP0P1P2P3(String p0, String p1, String p2, String p3);

  /// No description provided for @flowP0Songs.
  ///
  /// In zh, this message translates to:
  /// **'，{p0} 首歌曲'**
  String flowP0Songs(String p0);

  /// No description provided for @flowReleaseRecorded.
  ///
  /// In zh, this message translates to:
  /// **'，有配信记录'**
  String get flowReleaseRecorded;

  /// No description provided for @flowNotReleasedYet.
  ///
  /// In zh, this message translates to:
  /// **'  尚未上线'**
  String get flowNotReleasedYet;

  /// No description provided for @flowReleaseRecord.
  ///
  /// In zh, this message translates to:
  /// **'配信记录'**
  String get flowReleaseRecord;

  /// No description provided for @flowP0SongsP1Charts.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 首歌曲 {p1} 张谱面'**
  String flowP0SongsP1Charts(String p0, String p1);

  /// No description provided for @flowMonthP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 月'**
  String flowMonthP0(String p0);

  /// No description provided for @flowChooseYearAndMonth.
  ///
  /// In zh, this message translates to:
  /// **'选择年月'**
  String get flowChooseYearAndMonth;

  /// No description provided for @flowYearP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 年'**
  String flowYearP0(String p0);

  /// No description provided for @flowNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get flowNoData;

  /// No description provided for @flowLvP0P1SongsP2Played.
  ///
  /// In zh, this message translates to:
  /// **'Lv.{p0}\n共 {p1} 首\n已玩 {p2} 首'**
  String flowLvP0P1SongsP2Played(String p0, String p1, String p2);

  /// No description provided for @flowLvP0P1P2Songs.
  ///
  /// In zh, this message translates to:
  /// **'Lv.{p0} {p1} (共 {p2} 首)'**
  String flowLvP0P1P2Songs(String p0, String p1, String p2);

  /// No description provided for @flowFilterTitleBackgroundColors.
  ///
  /// In zh, this message translates to:
  /// **'筛选称号底色'**
  String get flowFilterTitleBackgroundColors;

  /// No description provided for @flowChooseMultipleColors.
  ///
  /// In zh, this message translates to:
  /// **'可同时选择多个底色'**
  String get flowChooseMultipleColors;

  /// No description provided for @flowApply.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get flowApply;

  /// No description provided for @flowCacheClearedReloading.
  ///
  /// In zh, this message translates to:
  /// **'缓存已清除，重新加载数据中...'**
  String get flowCacheClearedReloading;

  /// No description provided for @flowCouldNotClearCache.
  ///
  /// In zh, this message translates to:
  /// **'未能清理缓存。等下载完成后再试，无需清除应用数据。'**
  String get flowCouldNotClearCache;

  /// No description provided for @flowSearchCollectibleNamesDescriptionsOrIDs.
  ///
  /// In zh, this message translates to:
  /// **'搜索收藏品名称、描述或 ID'**
  String get flowSearchCollectibleNamesDescriptionsOrIDs;

  /// No description provided for @flowSongRequirements.
  ///
  /// In zh, this message translates to:
  /// **'有歌曲要求'**
  String get flowSongRequirements;

  /// No description provided for @flowBackgroundColor.
  ///
  /// In zh, this message translates to:
  /// **'底色'**
  String get flowBackgroundColor;

  /// No description provided for @flowIDDescending.
  ///
  /// In zh, this message translates to:
  /// **'ID 倒序'**
  String get flowIDDescending;

  /// No description provided for @flowIDAscending.
  ///
  /// In zh, this message translates to:
  /// **'ID 正序'**
  String get flowIDAscending;

  /// No description provided for @flowP0Items.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 个'**
  String flowP0Items(String p0);

  /// No description provided for @flowHasUnlockRequirements.
  ///
  /// In zh, this message translates to:
  /// **'有达成条件'**
  String get flowHasUnlockRequirements;

  /// No description provided for @flowNoMatchingCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的收藏品'**
  String get flowNoMatchingCollectibles;

  /// No description provided for @flowClearCacheAndReload.
  ///
  /// In zh, this message translates to:
  /// **'清除缓存并重新加载'**
  String get flowClearCacheAndReload;

  /// No description provided for @flowPermissionRequired.
  ///
  /// In zh, this message translates to:
  /// **'权限不足'**
  String get flowPermissionRequired;

  /// No description provided for @flowStoragePermissionIsNeededToSaveImages.
  ///
  /// In zh, this message translates to:
  /// **'需要存储权限才能保存图片到相册，请在设置中开启权限'**
  String get flowStoragePermissionIsNeededToSaveImages;

  /// No description provided for @flowExcludedSongs.
  ///
  /// In zh, this message translates to:
  /// **'条件外排除曲目'**
  String get flowExcludedSongs;

  /// No description provided for @flowP0SongsExcludedFromRequirements.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 首，不计入所需条件'**
  String flowP0SongsExcludedFromRequirements(String p0);

  /// No description provided for @flowSongList.
  ///
  /// In zh, this message translates to:
  /// **'歌曲列表'**
  String get flowSongList;

  /// No description provided for @flowP0SongsTotal.
  ///
  /// In zh, this message translates to:
  /// **'总计 {p0} 首歌曲'**
  String flowP0SongsTotal(String p0);

  /// No description provided for @flowTranslatedFromP0ByBaiduSLanguage.
  ///
  /// In zh, this message translates to:
  /// **'由大模型翻译自{p0}'**
  String flowTranslatedFromP0ByBaiduSLanguage(String p0);

  /// No description provided for @flowTranslateToChinese.
  ///
  /// In zh, this message translates to:
  /// **'翻译为中文'**
  String get flowTranslateToChinese;

  /// No description provided for @flowSaving2.
  ///
  /// In zh, this message translates to:
  /// **'保存中'**
  String get flowSaving2;

  /// No description provided for @flowSaveToGallery.
  ///
  /// In zh, this message translates to:
  /// **'保存到相册'**
  String get flowSaveToGallery;

  /// No description provided for @flowCopyLink.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get flowCopyLink;

  /// No description provided for @flowDescription.
  ///
  /// In zh, this message translates to:
  /// **'描述'**
  String get flowDescription;

  /// No description provided for @flowUnlockRequirements.
  ///
  /// In zh, this message translates to:
  /// **'所需条件'**
  String get flowUnlockRequirements;

  /// No description provided for @flowP0Details.
  ///
  /// In zh, this message translates to:
  /// **'{p0}详情'**
  String flowP0Details(String p0);

  /// No description provided for @flowCollectibleNotFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到收藏品信息'**
  String get flowCollectibleNotFound;

  /// No description provided for @flowCouldNotRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'刷新数据失败'**
  String get flowCouldNotRefreshData;

  /// No description provided for @flowQQP0HasNotAuthorizedThisApp.
  ///
  /// In zh, this message translates to:
  /// **'QQ {p0} 尚未授权本应用，请稍后在「账号与同步」中完成授权'**
  String flowQQP0HasNotAuthorizedThisApp(String p0);

  /// No description provided for @flowAuthorizationNeeded.
  ///
  /// In zh, this message translates to:
  /// **'需要完成授权'**
  String get flowAuthorizationNeeded;

  /// No description provided for @flowThisQQHasNotAuthorizedTheApp.
  ///
  /// In zh, this message translates to:
  /// **'该 QQ 尚未授权本应用，已打开授权页；授权完成后请重新刷新'**
  String get flowThisQQHasNotAuthorizedTheApp;

  /// No description provided for @flowThisQQHasNotAuthorizedTheApp2.
  ///
  /// In zh, this message translates to:
  /// **'该 QQ 尚未授权本应用，请在浏览器中打开授权页完成绑定'**
  String get flowThisQQHasNotAuthorizedTheApp2;

  /// No description provided for @flowCouldNotRefreshDataP0.
  ///
  /// In zh, this message translates to:
  /// **'刷新数据失败：{p0}'**
  String flowCouldNotRefreshDataP0(String p0);

  /// No description provided for @flowSigningOutOfDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'正在登出水鱼账号…'**
  String get flowSigningOutOfDivingFish;

  /// No description provided for @flowEnterYourDivingFishUsernameAndPassword.
  ///
  /// In zh, this message translates to:
  /// **'请输入水鱼用户名和密码'**
  String get flowEnterYourDivingFishUsernameAndPassword;

  /// No description provided for @flowCouldNotLinkDivingFishTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'绑定水鱼账号失败，请稍后重试'**
  String get flowCouldNotLinkDivingFishTryAgain;

  /// No description provided for @flowSyncSucceededRefreshingLocalData.
  ///
  /// In zh, this message translates to:
  /// **'同步成功！正在刷新本地数据...'**
  String get flowSyncSucceededRefreshingLocalData;

  /// No description provided for @flowExportFailedTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'导出失败，请稍后重试'**
  String get flowExportFailedTryAgain;

  /// No description provided for @flowPreparingSync.
  ///
  /// In zh, this message translates to:
  /// **'准备同步...'**
  String get flowPreparingSync;

  /// No description provided for @flowP0ScoresSentToDivingFishSign.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！{p0} 条成绩已推送到水鱼\n（需先登录水鱼才能自动刷新本地数据）'**
  String flowP0ScoresSentToDivingFishSign(String p0);

  /// No description provided for @flowSyncCancelled.
  ///
  /// In zh, this message translates to:
  /// **'同步已取消'**
  String get flowSyncCancelled;

  /// No description provided for @flowEnterUsernameAndPassword.
  ///
  /// In zh, this message translates to:
  /// **'请输入用户名和密码'**
  String get flowEnterUsernameAndPassword;

  /// No description provided for @flowWelcomeP0P1.
  ///
  /// In zh, this message translates to:
  /// **'欢迎，{p0}{p1}'**
  String flowWelcomeP0P1(String p0, String p1);

  /// No description provided for @flowAdvancedDataRefreshInProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在刷新数据（高级）...'**
  String get flowAdvancedDataRefreshInProgress;

  /// No description provided for @flowRefreshingData.
  ///
  /// In zh, this message translates to:
  /// **'正在刷新数据...'**
  String get flowRefreshingData;

  /// No description provided for @flowCouldNotLoadAccountDetailsP0.
  ///
  /// In zh, this message translates to:
  /// **'获取账号信息失败 ({p0})'**
  String flowCouldNotLoadAccountDetailsP0(String p0);

  /// No description provided for @flowNickname.
  ///
  /// In zh, this message translates to:
  /// **'昵称'**
  String get flowNickname;

  /// No description provided for @flowVersionTitle.
  ///
  /// In zh, this message translates to:
  /// **'牌子'**
  String get flowVersionTitle;

  /// No description provided for @flowRatingRank.
  ///
  /// In zh, this message translates to:
  /// **'Rating段位'**
  String get flowRatingRank;

  /// No description provided for @flowLinkedQQ.
  ///
  /// In zh, this message translates to:
  /// **'绑定QQ'**
  String get flowLinkedQQ;

  /// No description provided for @flowChannelID.
  ///
  /// In zh, this message translates to:
  /// **'频道ID'**
  String get flowChannelID;

  /// No description provided for @flowBeginner.
  ///
  /// In zh, this message translates to:
  /// **'初学者'**
  String get flowBeginner;

  /// No description provided for @flow1stDan.
  ///
  /// In zh, this message translates to:
  /// **'一段'**
  String get flow1stDan;

  /// No description provided for @flow2ndDan.
  ///
  /// In zh, this message translates to:
  /// **'二段'**
  String get flow2ndDan;

  /// No description provided for @flow3rdDan.
  ///
  /// In zh, this message translates to:
  /// **'三段'**
  String get flow3rdDan;

  /// No description provided for @flow4thDan.
  ///
  /// In zh, this message translates to:
  /// **'四段'**
  String get flow4thDan;

  /// No description provided for @flow5thDan.
  ///
  /// In zh, this message translates to:
  /// **'五段'**
  String get flow5thDan;

  /// No description provided for @flow6thDan.
  ///
  /// In zh, this message translates to:
  /// **'六段'**
  String get flow6thDan;

  /// No description provided for @flow7thDan.
  ///
  /// In zh, this message translates to:
  /// **'七段'**
  String get flow7thDan;

  /// No description provided for @flow8thDan.
  ///
  /// In zh, this message translates to:
  /// **'八段'**
  String get flow8thDan;

  /// No description provided for @flow9thDan.
  ///
  /// In zh, this message translates to:
  /// **'九段'**
  String get flow9thDan;

  /// No description provided for @flow10thDan.
  ///
  /// In zh, this message translates to:
  /// **'十段'**
  String get flow10thDan;

  /// No description provided for @flowShin1stDan.
  ///
  /// In zh, this message translates to:
  /// **'真初段'**
  String get flowShin1stDan;

  /// No description provided for @flowShin2ndDan.
  ///
  /// In zh, this message translates to:
  /// **'真二段'**
  String get flowShin2ndDan;

  /// No description provided for @flowShin3rdDan.
  ///
  /// In zh, this message translates to:
  /// **'真三段'**
  String get flowShin3rdDan;

  /// No description provided for @flowShin4thDan.
  ///
  /// In zh, this message translates to:
  /// **'真四段'**
  String get flowShin4thDan;

  /// No description provided for @flowShin5thDan.
  ///
  /// In zh, this message translates to:
  /// **'真五段'**
  String get flowShin5thDan;

  /// No description provided for @flowShin6thDan.
  ///
  /// In zh, this message translates to:
  /// **'真六段'**
  String get flowShin6thDan;

  /// No description provided for @flowShin7thDan.
  ///
  /// In zh, this message translates to:
  /// **'真七段'**
  String get flowShin7thDan;

  /// No description provided for @flowShin8thDan.
  ///
  /// In zh, this message translates to:
  /// **'真八段'**
  String get flowShin8thDan;

  /// No description provided for @flowShin9thDan.
  ///
  /// In zh, this message translates to:
  /// **'真九段'**
  String get flowShin9thDan;

  /// No description provided for @flowShin10thDan.
  ///
  /// In zh, this message translates to:
  /// **'真十段'**
  String get flowShin10thDan;

  /// No description provided for @flowShinKaiden.
  ///
  /// In zh, this message translates to:
  /// **'真皆传'**
  String get flowShinKaiden;

  /// No description provided for @flowUraKaiden.
  ///
  /// In zh, this message translates to:
  /// **'里皆传'**
  String get flowUraKaiden;

  /// No description provided for @flowRefreshingMaidata.
  ///
  /// In zh, this message translates to:
  /// **'正在刷新maidata...'**
  String get flowRefreshingMaidata;

  /// No description provided for @flowCouldNotOpenQQGroupIDP0.
  ///
  /// In zh, this message translates to:
  /// **'没能跳转到 QQ，群号 {p0} 已复制到剪贴板，可在 QQ 里搜索加入'**
  String flowCouldNotOpenQQGroupIDP0(String p0);

  /// No description provided for @flowSongSearchFailedTheLibraryMayNot.
  ///
  /// In zh, this message translates to:
  /// **'歌曲搜索失败，曲库可能还没加载好'**
  String get flowSongSearchFailedTheLibraryMayNot;

  /// No description provided for @flowPreparingToReadCabinetPlayCount.
  ///
  /// In zh, this message translates to:
  /// **'准备读取机台游玩次数…'**
  String get flowPreparingToReadCabinetPlayCount;

  /// No description provided for @flowSigningOutOfDivingFish2.
  ///
  /// In zh, this message translates to:
  /// **'正在登出水鱼账号...'**
  String get flowSigningOutOfDivingFish2;

  /// No description provided for @flowStartQRSyncFromHome.
  ///
  /// In zh, this message translates to:
  /// **'请从首页的同步入口开始扫码同步'**
  String get flowStartQRSyncFromHome;

  /// No description provided for @flowStartSyncFromHome.
  ///
  /// In zh, this message translates to:
  /// **'请从首页的同步入口开始同步'**
  String get flowStartSyncFromHome;

  /// No description provided for @flowEnterYourPersonalKeyAboveToEnable.
  ///
  /// In zh, this message translates to:
  /// **'填好上面的个人 key 后就可以开启'**
  String get flowEnterYourPersonalKeyAboveToEnable;

  /// No description provided for @flowNoP0AccountYetSignInThrough.
  ///
  /// In zh, this message translates to:
  /// **'还没有{p0}账号，请先到「绑定与授权管理」登录并刷新数据'**
  String flowNoP0AccountYetSignInThrough(String p0);

  /// No description provided for @flowSyncCredentialsReady.
  ///
  /// In zh, this message translates to:
  /// **'同步凭据已就绪'**
  String get flowSyncCredentialsReady;

  /// No description provided for @flowLinkTheCabinetIdentityAboveToEnable.
  ///
  /// In zh, this message translates to:
  /// **'绑定上方的机台身份后就可以开启'**
  String get flowLinkTheCabinetIdentityAboveToEnable;

  /// No description provided for @flowCouldNotReadSyncCredentialsTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'同步凭据读取失败，请重试'**
  String get flowCouldNotReadSyncCredentialsTryAgain;

  /// No description provided for @flowCouldNotReadAutoSyncStatusTry.
  ///
  /// In zh, this message translates to:
  /// **'自动同步状态读取失败，请重试'**
  String get flowCouldNotReadAutoSyncStatusTry;

  /// No description provided for @flowLinkCabinetIdentityAboveFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先在上方绑定机台身份'**
  String get flowLinkCabinetIdentityAboveFirst;

  /// No description provided for @flowSyncSetupIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'同步配置待完善'**
  String get flowSyncSetupIncomplete;

  /// No description provided for @flowAccountEndingInP0.
  ///
  /// In zh, this message translates to:
  /// **'账号尾号 {p0}'**
  String flowAccountEndingInP0(String p0);

  /// No description provided for @flowStatusNotConfirmedYet.
  ///
  /// In zh, this message translates to:
  /// **'状态暂未确认'**
  String get flowStatusNotConfirmedYet;

  /// No description provided for @flowP0QueueUserPositionP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}排队 · 用户第 {p1} 位'**
  String flowP0QueueUserPositionP1(String p0, String p1);

  /// No description provided for @flowEnabledWaitingForSchedule.
  ///
  /// In zh, this message translates to:
  /// **'已开启 · 等待定时执行'**
  String get flowEnabledWaitingForSchedule;

  /// No description provided for @flowSyncing2.
  ///
  /// In zh, this message translates to:
  /// **'正在同步'**
  String get flowSyncing2;

  /// No description provided for @flowPreviousRoundNoRunYet.
  ///
  /// In zh, this message translates to:
  /// **'上轮 · 暂无执行记录'**
  String get flowPreviousRoundNoRunYet;

  /// No description provided for @flowPreviousRoundUpToDateNoUpload.
  ///
  /// In zh, this message translates to:
  /// **'上轮已是最新 · 无需上传'**
  String get flowPreviousRoundUpToDateNoUpload;

  /// No description provided for @flowPreviousRoundCompleteSubmittedP0.
  ///
  /// In zh, this message translates to:
  /// **'上轮已完成 · 提交 {p0} 条'**
  String flowPreviousRoundCompleteSubmittedP0(String p0);

  /// No description provided for @flowPreviousRoundIncompleteP0.
  ///
  /// In zh, this message translates to:
  /// **'上轮未完成{p0}'**
  String flowPreviousRoundIncompleteP0(String p0);

  /// No description provided for @flowSubmittedP0.
  ///
  /// In zh, this message translates to:
  /// **' · 已提交 {p0} 条'**
  String flowSubmittedP0(String p0);

  /// No description provided for @flowPreviousRoundP0.
  ///
  /// In zh, this message translates to:
  /// **'上轮 · {p0}'**
  String flowPreviousRoundP0(String p0);

  /// No description provided for @flowLoadingStatistics.
  ///
  /// In zh, this message translates to:
  /// **'统计加载中'**
  String get flowLoadingStatistics;

  /// No description provided for @flowUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'更新失败'**
  String get flowUpdateFailed;

  /// No description provided for @flowUpdatesEvery3Seconds.
  ///
  /// In zh, this message translates to:
  /// **'每 3 秒更新'**
  String get flowUpdatesEvery3Seconds;

  /// No description provided for @flowQueuedUsers.
  ///
  /// In zh, this message translates to:
  /// **'排队人数'**
  String get flowQueuedUsers;

  /// No description provided for @flowPendingTasks.
  ///
  /// In zh, this message translates to:
  /// **'待处理任务'**
  String get flowPendingTasks;

  /// No description provided for @flowProcessing2.
  ///
  /// In zh, this message translates to:
  /// **'处理中'**
  String get flowProcessing2;

  /// No description provided for @flowProcessedUsers.
  ///
  /// In zh, this message translates to:
  /// **'已处理用户'**
  String get flowProcessedUsers;

  /// No description provided for @flowSuccessfulUsers.
  ///
  /// In zh, this message translates to:
  /// **'成功用户'**
  String get flowSuccessfulUsers;

  /// No description provided for @flowFailedUsers.
  ///
  /// In zh, this message translates to:
  /// **'失败用户'**
  String get flowFailedUsers;

  /// No description provided for @flowSubmittedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'已提交 {p0} 条{p1}'**
  String flowSubmittedP0P1(String p0, String p1);

  /// No description provided for @flowSkippedP0UnsupportedCharts.
  ///
  /// In zh, this message translates to:
  /// **'，跳过 {p0} 条不支持的谱面'**
  String flowSkippedP0UnsupportedCharts(String p0);

  /// No description provided for @flowConfirmedP0Submitted.
  ///
  /// In zh, this message translates to:
  /// **'（已确认提交 {p0} 条）'**
  String flowConfirmedP0Submitted(String p0);

  /// No description provided for @flowWaitingForScheduledRun.
  ///
  /// In zh, this message translates to:
  /// **'等待定时执行'**
  String get flowWaitingForScheduledRun;

  /// No description provided for @flowWaitingToBeScheduled.
  ///
  /// In zh, this message translates to:
  /// **'等待安排'**
  String get flowWaitingToBeScheduled;

  /// No description provided for @flowEnterACabinetLoginQRCodeFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先填写机台登入二维码'**
  String get flowEnterACabinetLoginQRCodeFirst;

  /// No description provided for @flowLinkFailedCheckTheQRHasNot.
  ///
  /// In zh, this message translates to:
  /// **'请先查看机台身份是否已绑定。若未绑定，检查网络后用新生成的二维码再试。'**
  String get flowLinkFailedCheckTheQRHasNot;

  /// No description provided for @flowEnterYourPersonalKeyFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先填写个人 key'**
  String get flowEnterYourPersonalKeyFirst;

  /// No description provided for @flowAccountChangedRefreshThisPageAndEnter.
  ///
  /// In zh, this message translates to:
  /// **'账号已变化，请刷新页面后重新填写'**
  String get flowAccountChangedRefreshThisPageAndEnter;

  /// No description provided for @flow1SignInThroughMeSignIn.
  ///
  /// In zh, this message translates to:
  /// **'① 前往水鱼查分器（diving-fish.com/maimaidx/prober/）登录并打开「编辑个人资料」。\n② 生成或复制「成绩导入 Token」。\n③ 回到这里粘贴并保存（若已完成水鱼 OAuth 写入授权则无需手动填写）。'**
  String get flow1SignInThroughMeSignIn;

  /// No description provided for @flowQuickSyncing.
  ///
  /// In zh, this message translates to:
  /// **'正在快速同步…'**
  String get flowQuickSyncing;

  /// No description provided for @flowCheckingAWMCGateway.
  ///
  /// In zh, this message translates to:
  /// **'正在连接 AWMC 成绩服务…'**
  String get flowCheckingAWMCGateway;

  /// No description provided for @flowAWMCGatewayUnavailableP0SyncCancelledNo.
  ///
  /// In zh, this message translates to:
  /// **'暂时连不上 AWMC 成绩服务，本次同步尚未开始。请检查网络，稍后再试。{p0}'**
  String flowAWMCGatewayUnavailableP0SyncCancelledNo(String p0);

  /// No description provided for @flowSyncingToP0ThroughAWMCGateway.
  ///
  /// In zh, this message translates to:
  /// **'正在通过 AWMC 同步到{p0}…'**
  String flowSyncingToP0ThroughAWMCGateway(String p0);

  /// No description provided for @flowP0ScoresAreUpToDateNo.
  ///
  /// In zh, this message translates to:
  /// **'{p0}成绩已是最新，无需上传'**
  String flowP0ScoresAreUpToDateNo(String p0);

  /// No description provided for @flowQuickSyncCompleteSubmittedP1ChangedScores.
  ///
  /// In zh, this message translates to:
  /// **'快速同步完成，已向{p0}提交 {p1} 条变化成绩'**
  String flowQuickSyncCompleteSubmittedP1ChangedScores(String p0, String p1);

  /// No description provided for @flowP0ScoresTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 条成绩'**
  String flowP0ScoresTotal(String p0);

  /// No description provided for @flowSentToDivingFishThroughAWMCGateway.
  ///
  /// In zh, this message translates to:
  /// **'已通过 AWMC 将成绩同步到水鱼'**
  String get flowSentToDivingFishThroughAWMCGateway;

  /// No description provided for @flowExportedToLXNSThroughAWMCGateway.
  ///
  /// In zh, this message translates to:
  /// **'已通过 AWMC 将成绩同步到落雪'**
  String get flowExportedToLXNSThroughAWMCGateway;

  /// No description provided for @flowSyncCompleteP0P1.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！{p0}{p1}'**
  String flowSyncCompleteP0P1(String p0, String p1);

  /// No description provided for @flowNoCachedDivingFishImportTokenSignIn.
  ///
  /// In zh, this message translates to:
  /// **'本机还没有缓存水鱼 ImportToken：请先用线路2（maimai Score Hub）登录并同步一次，它会自动把 ImportToken 存到本机。'**
  String get flowNoCachedDivingFishImportTokenSignIn;

  /// No description provided for @flowNoCachedLXNSPersonalAPIKeySync.
  ///
  /// In zh, this message translates to:
  /// **'本机还没有缓存落雪个人 API 密钥：请先同步一次并填好密钥（会保存在本机）。'**
  String get flowNoCachedLXNSPersonalAPIKeySync;

  /// No description provided for @flowReadingCabinetPlayCount.
  ///
  /// In zh, this message translates to:
  /// **'正在读取机台游玩次数…'**
  String get flowReadingCabinetPlayCount;

  /// No description provided for @flowEndpoint.
  ///
  /// In zh, this message translates to:
  /// **'接口'**
  String get flowEndpoint;

  /// No description provided for @flowResult.
  ///
  /// In zh, this message translates to:
  /// **'结果'**
  String get flowResult;

  /// No description provided for @flowBusinessOperationSucceeded.
  ///
  /// In zh, this message translates to:
  /// **'业务成功'**
  String get flowBusinessOperationSucceeded;

  /// No description provided for @flowUpstreamMessageTruncatedFullLengthP0Characters.
  ///
  /// In zh, this message translates to:
  /// **'回复较长，只显示部分内容（共 {p0} 字符）'**
  String flowUpstreamMessageTruncatedFullLengthP0Characters(String p0);

  /// No description provided for @flowDuration.
  ///
  /// In zh, this message translates to:
  /// **'耗时'**
  String get flowDuration;

  /// No description provided for @flowBilling.
  ///
  /// In zh, this message translates to:
  /// **'计费'**
  String get flowBilling;

  /// No description provided for @flowGetThisTokenFromTheAWMCConsole.
  ///
  /// In zh, this message translates to:
  /// **'令牌来自 AWMC 控制台（api.wmc.pub），形如 gw_xxxx。\n\n⚠️ 令牌等同于你的账户操作权限与余额，请勿截图、勿粘贴到聊天/公开仓库。若怀疑泄露，请立即到控制台吊销并重新生成。'**
  String get flowGetThisTokenFromTheAWMCConsole;

  /// No description provided for @flowTokenStaysOnThisDeviceCanBe.
  ///
  /// In zh, this message translates to:
  /// **'令牌保存在本机（可随时清除），不会随备份导出。'**
  String get flowTokenStaysOnThisDeviceCanBe;

  /// No description provided for @flowEnterCabinetQRCode.
  ///
  /// In zh, this message translates to:
  /// **'输入机台二维码'**
  String get flowEnterCabinetQRCode;

  /// No description provided for @flowUsedOnlyForThisOperationThenDiscarded.
  ///
  /// In zh, this message translates to:
  /// **'本次输入只用于这一次操作，用完即弃：不保存、不缓存；下一次操作会重新问你一次。'**
  String get flowUsedOnlyForThisOperationThenDiscarded;

  /// No description provided for @flowUse.
  ///
  /// In zh, this message translates to:
  /// **'使用'**
  String get flowUse;

  /// No description provided for @flowThisKeyIsSentOnlyWithThis.
  ///
  /// In zh, this message translates to:
  /// **'本次同步会通过 AWMC 转交该密钥，不会保存在本机。'**
  String get flowThisKeyIsSentOnlyWithThis;

  /// No description provided for @flowContinue.
  ///
  /// In zh, this message translates to:
  /// **'继续'**
  String get flowContinue;

  /// No description provided for @flowReversible.
  ///
  /// In zh, this message translates to:
  /// **'可撤销'**
  String get flowReversible;

  /// No description provided for @flowYesUploadAgainToOverwrite.
  ///
  /// In zh, this message translates to:
  /// **'可以（重新上传即可覆盖）'**
  String get flowYesUploadAgainToOverwrite;

  /// No description provided for @flowNo.
  ///
  /// In zh, this message translates to:
  /// **'不可以'**
  String get flowNo;

  /// No description provided for @flowIUnderstandTheEffectsAboveAndConfirm.
  ///
  /// In zh, this message translates to:
  /// **'我已确认上述影响，并确认这是我自己账号的二维码'**
  String get flowIUnderstandTheEffectsAboveAndConfirm;

  /// No description provided for @flowWrite.
  ///
  /// In zh, this message translates to:
  /// **'写入'**
  String get flowWrite;

  /// No description provided for @flowImportingScoresWaitingP0Seconds.
  ///
  /// In zh, this message translates to:
  /// **'正在导入成绩…已等待 {p0} 秒'**
  String flowImportingScoresWaitingP0Seconds(String p0);

  /// No description provided for @flowImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入失败'**
  String get flowImportFailed;

  /// No description provided for @flowScoresAreUpToDateNoUpload.
  ///
  /// In zh, this message translates to:
  /// **'成绩已是最新，无需上传'**
  String get flowScoresAreUpToDateNoUpload;

  /// No description provided for @flowQuickSyncCompleteSubmittedP0ChangedScores.
  ///
  /// In zh, this message translates to:
  /// **'快速同步完成，已提交 {p0} 条变化成绩'**
  String flowQuickSyncCompleteSubmittedP0ChangedScores(String p0);

  /// No description provided for @flowImportCompleteAddedP0UpdatedP1.
  ///
  /// In zh, this message translates to:
  /// **'导入完成！新增 {p0} / 更新 {p1}'**
  String flowImportCompleteAddedP0UpdatedP1(String p0, String p1);

  /// No description provided for @flowSkippedP0.
  ///
  /// In zh, this message translates to:
  /// **' / 跳过 {p0}'**
  String flowSkippedP0(String p0);

  /// No description provided for @flowP0Seconds.
  ///
  /// In zh, this message translates to:
  /// **'（{p0} 秒）'**
  String flowP0Seconds(String p0);

  /// No description provided for @flowP0ChartsAreNotYetInAWMC.
  ///
  /// In zh, this message translates to:
  /// **'；{p0} 条谱面 AWMC NET 暂未收录'**
  String flowP0ChartsAreNotYetInAWMC(String p0);

  /// No description provided for @flowP0Account.
  ///
  /// In zh, this message translates to:
  /// **'{p0}账号'**
  String flowP0Account(String p0);

  /// No description provided for @flowNotLinked.
  ///
  /// In zh, this message translates to:
  /// **'未绑定'**
  String get flowNotLinked;

  /// No description provided for @flowThenChooseRegisterUnderQuickActionsOn.
  ///
  /// In zh, this message translates to:
  /// **'，点击右侧“快捷操作”区域的“注册”。'**
  String get flowThenChooseRegisterUnderQuickActionsOn;

  /// No description provided for @flowFollowThePageInstructionsToRegisterA.
  ///
  /// In zh, this message translates to:
  /// **'随页面引导填写信息，即可注册水鱼账号。'**
  String get flowFollowThePageInstructionsToRegisterA;

  /// No description provided for @flowAfterSigningInOpenEditProfileAt.
  ///
  /// In zh, this message translates to:
  /// **'登录后点页面右上角的“编辑个人资料”，按下面的说明设置：'**
  String get flowAfterSigningInOpenEditProfileAt;

  /// No description provided for @flowScoreImportTokenRotateItUsingThe.
  ///
  /// In zh, this message translates to:
  /// **'成绩导入 Token：普通查分已改用 OAuth 免密授权登录，无需填写或轮换；仅在手动 OCR 上传等旧场景需要时再生成。'**
  String get flowScoreImportTokenRotateItUsingThe;

  /// No description provided for @flowLinkedQQRequiredAvoidUsingTheSame.
  ///
  /// In zh, this message translates to:
  /// **'绑定 QQ 号：必须填写。如果有小号，尽量不要和小号重复。'**
  String get flowLinkedQQRequiredAvoidUsingTheSame;

  /// No description provided for @flowNicknameRecommendedWithoutOneTheAppSaves.
  ///
  /// In zh, this message translates to:
  /// **'昵称：建议填写。不填的话，App 内会默认以“shuiyu:QQ 号”的形式保存。'**
  String get flowNicknameRecommendedWithoutOneTheAppSaves;

  /// No description provided for @flowChannelIDAndRankNoSpecificRequirements.
  ///
  /// In zh, this message translates to:
  /// **'绑定频道 ID 和段位：没有特别要求。'**
  String get flowChannelIDAndRankNoSpecificRequirements;

  /// No description provided for @flowDisablePreventPublicAPIsFromUsingMy.
  ///
  /// In zh, this message translates to:
  /// **'“禁止公开接口使用我的成绩”：必须关闭。'**
  String get flowDisablePreventPublicAPIsFromUsingMy;

  /// No description provided for @flowDisableMaskingScoresForNonWebQueries.
  ///
  /// In zh, this message translates to:
  /// **'“对非网页查询的成绩使用掩码”：建议关闭，开启掩码会影响排行榜排名。'**
  String get flowDisableMaskingScoresForNonWebQueries;

  /// No description provided for @flowRememberToSaveAfterMakingChanges.
  ///
  /// In zh, this message translates to:
  /// **'全部改好后，记得点“保存”。'**
  String get flowRememberToSaveAfterMakingChanges;

  /// No description provided for @flowThenChooseNewUserRegistrationInThe.
  ///
  /// In zh, this message translates to:
  /// **'，点击左侧边栏的“新用户注册”或页面中间处的“注册 maimai DX 查分器账号”。'**
  String get flowThenChooseNewUserRegistrationInThe;

  /// No description provided for @flowFollowThePageInstructionsToRegisterAn.
  ///
  /// In zh, this message translates to:
  /// **'随页面引导填写信息，即可注册落雪咖啡屋账号。'**
  String get flowFollowThePageInstructionsToRegisterAn;

  /// No description provided for @flowAfterSigningInOpenAccountDetailsIn.
  ///
  /// In zh, this message translates to:
  /// **'登录后在侧边栏点“账号详情”，再点页面上方的“第三方应用”：'**
  String get flowAfterSigningInOpenAccountDetailsIn;

  /// No description provided for @flowOAuthInMeRefreshDataChooseLXNS.
  ///
  /// In zh, this message translates to:
  /// **'OAuth 授权：在 App 的「我的 → 账号与授权 → 绑定与授权管理」中选择落雪一键授权，并按引导完成。授权后，这里的 OAuth 应用列表会出现 ChiffonMai。'**
  String get flowOAuthInMeRefreshDataChooseLXNS;

  /// No description provided for @flowPersonalAPIKeyResetItThenPaste.
  ///
  /// In zh, this message translates to:
  /// **'个人 API 密钥：仅开启落雪自动同步时需要，点“重置 API 密钥”后到“自动同步”页面粘贴保存；手动同步完成上方 OAuth 授权即可。'**
  String get flowPersonalAPIKeyResetItThenPaste;

  /// No description provided for @flowYouCanAlsoVisitChiffonChuFromThe.
  ///
  /// In zh, this message translates to:
  /// **'也欢迎支持一下中二查歌，在“首页游玩 → 出勤”的轮播图里可以跳转过去。'**
  String get flowYouCanAlsoVisitChiffonChuFromThe;

  /// No description provided for @flowMessage.
  ///
  /// In zh, this message translates to:
  /// **'私聊 '**
  String get flowMessage;

  /// No description provided for @flowPrivatelyOrFollowTheseStepsInA.
  ///
  /// In zh, this message translates to:
  /// **'，或在有机器人的群中，依次完成以下步骤：'**
  String get flowPrivatelyOrFollowTheseStepsInA;

  /// No description provided for @flowSendTheSGWCMAIDStringOrMaimaiQR.
  ///
  /// In zh, this message translates to:
  /// **'按提示发送 SGWCMAID 字符串或舞萌二维码，等机器人回复上传完成就好了。'**
  String get flowSendTheSGWCMAIDStringOrMaimaiQR;

  /// No description provided for @flowAndConfigureTheseSettings.
  ///
  /// In zh, this message translates to:
  /// **'，按下面的说明设置：'**
  String get flowAndConfigureTheseSettings;

  /// No description provided for @flowEnableMakeMyScoresPublicOrScores.
  ///
  /// In zh, this message translates to:
  /// **'“公开我的成绩”：必须开启，否则无法获取成绩。'**
  String get flowEnableMakeMyScoresPublicOrScores;

  /// No description provided for @flowImportTokenRegenerateItThenPasteIt.
  ///
  /// In zh, this message translates to:
  /// **'同步说明：AWMC NET 已支持免导入 Token 同步成绩，只需在 App 的“我的 → 账号与授权 → 绑定与授权管理”绑定 QQ 即可，无需手动填写 Import-Token。'**
  String get flowImportTokenRegenerateItThenPasteIt;

  /// No description provided for @flowRotatingATokenReplacesTheOldOne.
  ///
  /// In zh, this message translates to:
  /// **'注意：已有 Token 时，轮换会覆盖之前的 Token。轮换后请在 App 内手动更新，否则无法同步成绩。'**
  String get flowRotatingATokenReplacesTheOldOne;

  /// No description provided for @flowJoin.
  ///
  /// In zh, this message translates to:
  /// **'加入 '**
  String get flowJoin;

  /// No description provided for @flowCouldNotOpenQQAWMCGroup1.
  ///
  /// In zh, this message translates to:
  /// **'无法打开 QQ，已复制 AWMC 交流 1 群的群号，请在 QQ 中搜索加入'**
  String get flowCouldNotOpenQQAWMCGroup1;

  /// No description provided for @flowCouldNotOpenQQAWMCGroup2.
  ///
  /// In zh, this message translates to:
  /// **'无法打开 QQ，已复制 AWMC 交流 2 群的群号，请在 QQ 中搜索加入'**
  String get flowCouldNotOpenQQAWMCGroup2;

  /// No description provided for @flowCloseImage.
  ///
  /// In zh, this message translates to:
  /// **'关闭图片'**
  String get flowCloseImage;

  /// No description provided for @flowTheAppNeedsYourLinkedQQBefore.
  ///
  /// In zh, this message translates to:
  /// **'读取水鱼成绩前，需先通过水鱼账号中心完成 OAuth 授权登录并读取你绑定的 QQ 号。'**
  String get flowTheAppNeedsYourLinkedQQBefore;

  /// No description provided for @flowTheAppIdentifiesYourDivingFishAccount.
  ///
  /// In zh, this message translates to:
  /// **'App 用 QQ 号来识别你的水鱼账号，而你账号里的「绑定 QQ 号」是空的，\n所以现在读不到成绩。这不是登录出了问题，只是少填了一个字段。'**
  String get flowTheAppIdentifiesYourDivingFishAccount;

  /// No description provided for @flow1OpenDivingFishAndSignIn.
  ///
  /// In zh, this message translates to:
  /// **'① 打开水鱼查分器官网并登录'**
  String get flow1OpenDivingFishAndSignIn;

  /// No description provided for @flow2OpenEditProfileEnterLinkedQQ.
  ///
  /// In zh, this message translates to:
  /// **'② 进入「编辑个人资料」→ 填上「绑定 QQ 号」并保存'**
  String get flow2OpenEditProfileEnterLinkedQQ;

  /// No description provided for @flow3ReturnAndTapISavedIt.
  ///
  /// In zh, this message translates to:
  /// **'③ 回到这里点「我已填好，重新读取」'**
  String get flow3ReturnAndTapISavedIt;

  /// No description provided for @flowSignInToMaimaiScoreHubFirst2.
  ///
  /// In zh, this message translates to:
  /// **'需要先登录 maimai Score Hub'**
  String get flowSignInToMaimaiScoreHubFirst2;

  /// No description provided for @flowPasteOrScanALoginQRCode.
  ///
  /// In zh, this message translates to:
  /// **'请粘贴或扫描登入二维码'**
  String get flowPasteOrScanALoginQRCode;

  /// No description provided for @flowUseALoginQRFromTheMaimai.
  ///
  /// In zh, this message translates to:
  /// **'请使用舞萌|中二公众号生成的登入二维码'**
  String get flowUseALoginQRFromTheMaimai;

  /// No description provided for @flowMaimaiScoreHubSignInFailedThe.
  ///
  /// In zh, this message translates to:
  /// **'登录失败。请重新获取舞萌登录二维码，用最新一张登录 maimai Score Hub。'**
  String get flowMaimaiScoreHubSignInFailedThe;

  /// No description provided for @flowSignInFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'登录失败：{p0}'**
  String flowSignInFailedP0(String p0);

  /// No description provided for @flowNoLXNSPersonalAPIKeySetConfigure.
  ///
  /// In zh, this message translates to:
  /// **'尚未完成落雪账号授权，请先前往「绑定与授权管理」完成落雪 OAuth 授权'**
  String get flowNoLXNSPersonalAPIKeySetConfigure;

  /// No description provided for @flowQuickSyncSupportsRoute1Only.
  ///
  /// In zh, this message translates to:
  /// **'快速同步仅支持线路1'**
  String get flowQuickSyncSupportsRoute1Only;

  /// No description provided for @flowMaimaiScoreHubSessionExpiredSignIn.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub 登录状态已失效，请重新登录后再使用线路2'**
  String get flowMaimaiScoreHubSessionExpiredSignIn;

  /// No description provided for @flowSyncCompleteRefreshingLocalData.
  ///
  /// In zh, this message translates to:
  /// **'同步完成，正在刷新本地数据...'**
  String get flowSyncCompleteRefreshingLocalData;

  /// No description provided for @flowLinkDivingFishToObtainAnImportToken.
  ///
  /// In zh, this message translates to:
  /// **'需要先绑定水鱼账号以获取 ImportToken，请重新点击「同步成绩到水鱼」完成绑定'**
  String get flowLinkDivingFishToObtainAnImportToken;

  /// No description provided for @flowDoneLocalDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'全部完成！本地数据已刷新'**
  String get flowDoneLocalDataRefreshed;

  /// No description provided for @flowSyncComplete.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！'**
  String get flowSyncComplete;

  /// No description provided for @flowP0ScoresSentToDivingFishData.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！{p0} 条成绩已推送到水鱼\n刷新数据失败：{p1}'**
  String flowP0ScoresSentToDivingFishData(String p0, String p1);

  /// No description provided for @flowDivingFishRoute2.
  ///
  /// In zh, this message translates to:
  /// **'水鱼线路2'**
  String get flowDivingFishRoute2;

  /// No description provided for @flowSyncingScores.
  ///
  /// In zh, this message translates to:
  /// **'正在同步成绩...'**
  String get flowSyncingScores;

  /// No description provided for @flowLXNSRoute2.
  ///
  /// In zh, this message translates to:
  /// **'落雪线路2'**
  String get flowLXNSRoute2;

  /// No description provided for @flowPreparingSync2.
  ///
  /// In zh, this message translates to:
  /// **'准备同步…'**
  String get flowPreparingSync2;

  /// No description provided for @flowMultiPlatformRoute2.
  ///
  /// In zh, this message translates to:
  /// **'多端同步的线路2'**
  String get flowMultiPlatformRoute2;

  /// No description provided for @flowEnterANewQRForP0P1.
  ///
  /// In zh, this message translates to:
  /// **'请为{p0}（{p1}）输入新的二维码…'**
  String flowEnterANewQRForP0P1(String p0, String p1);

  /// No description provided for @flowThisQRIsUsedOnlyForThis.
  ///
  /// In zh, this message translates to:
  /// **'这张二维码只用于{p0}（{p1}）的这一次请求；不能和其它目标用过的二维码相同。'**
  String flowThisQRIsUsedOnlyForThis(String p0, String p1);

  /// No description provided for @flowDirectQRUpload.
  ///
  /// In zh, this message translates to:
  /// **'二维码直传'**
  String get flowDirectQRUpload;

  /// No description provided for @flowSyncingToP0P1.
  ///
  /// In zh, this message translates to:
  /// **'正在同步到{p0}（{p1}）…'**
  String flowSyncingToP0P1(String p0, String p1);

  /// No description provided for @flowP0UpToDate.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（成绩已是最新）'**
  String flowP0UpToDate(String p0);

  /// No description provided for @flowP0QuickSyncUpdatedP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（快速同步，更新 {p1} 条）'**
  String flowP0QuickSyncUpdatedP1(String p0, String p1);

  /// No description provided for @flowP0Route1P1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（线路1）：{p1}'**
  String flowP0Route1P1(String p0, String p1);

  /// No description provided for @flowP0Route1P1P2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（线路1）：{p1} {p2}%'**
  String flowP0Route1P1P2(String p0, String p1, String p2);

  /// No description provided for @flowP0Route1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（线路1）'**
  String flowP0Route1(String p0);

  /// No description provided for @flowNotSignedInToMaimaiScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'未登录 maimai Score Hub，已跳过水鱼线路2同步'**
  String get flowNotSignedInToMaimaiScoreHub;

  /// No description provided for @flowDivingFishRoute2P0P1.
  ///
  /// In zh, this message translates to:
  /// **'水鱼（线路2）：{p0} {p1}%'**
  String flowDivingFishRoute2P0P1(String p0, String p1);

  /// No description provided for @flowDivingFishP0.
  ///
  /// In zh, this message translates to:
  /// **'水鱼：{p0}'**
  String flowDivingFishP0(String p0);

  /// No description provided for @flowDivingFishRoute2P0Scores.
  ///
  /// In zh, this message translates to:
  /// **'水鱼（线路2，{p0} 条）'**
  String flowDivingFishRoute2P0Scores(String p0);

  /// No description provided for @flowNotSignedInToMaimaiScoreHub2.
  ///
  /// In zh, this message translates to:
  /// **'未登录 maimai Score Hub，已跳过落雪线路2同步'**
  String get flowNotSignedInToMaimaiScoreHub2;

  /// No description provided for @flowLXNSP0.
  ///
  /// In zh, this message translates to:
  /// **'落雪：{p0}'**
  String flowLXNSP0(String p0);

  /// No description provided for @flowLXNSRoute2P0P1.
  ///
  /// In zh, this message translates to:
  /// **'落雪（线路2）：{p0} {p1}%'**
  String flowLXNSRoute2P0P1(String p0, String p1);

  /// No description provided for @flowLXNSRoute2P0Scores.
  ///
  /// In zh, this message translates to:
  /// **'落雪（线路2，{p0} 条）'**
  String flowLXNSRoute2P0Scores(String p0);

  /// No description provided for @flowAWMCNETScoreImportTokenNotSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置 AWMC NET 成绩导入 Token'**
  String get flowAWMCNETScoreImportTokenNotSet;

  /// No description provided for @flowCouldNotReadSavedCredentialsTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'无法读取已保存的凭据，请重试。'**
  String get flowCouldNotReadSavedCredentialsTryAgain;

  /// No description provided for @flowEnterP0.
  ///
  /// In zh, this message translates to:
  /// **'请填写{p0}'**
  String flowEnterP0(String p0);

  /// No description provided for @flowPersonalAPIKey.
  ///
  /// In zh, this message translates to:
  /// **'个人 API 密钥'**
  String get flowPersonalAPIKey;

  /// No description provided for @flowEnterA512DigitQQID.
  ///
  /// In zh, this message translates to:
  /// **'请填写 5～12 位 QQ 号'**
  String get flowEnterA512DigitQQID;

  /// No description provided for @flowCouldNotSaveQQID.
  ///
  /// In zh, this message translates to:
  /// **'保存 QQ 失败'**
  String get flowCouldNotSaveQQID;

  /// No description provided for @flowSelectAtLeastOneSourceWithCredentials.
  ///
  /// In zh, this message translates to:
  /// **'请至少选择一个已具备凭据的数据源'**
  String get flowSelectAtLeastOneSourceWithCredentials;

  /// No description provided for @flowLXNSAuthorizationCodeMissing.
  ///
  /// In zh, this message translates to:
  /// **'请先完成落雪 OAuth 授权'**
  String get flowLXNSAuthorizationCodeMissing;

  /// No description provided for @flowNoLookupIDObtainedForP0.
  ///
  /// In zh, this message translates to:
  /// **'未拿到{p0}的查询标识'**
  String flowNoLookupIDObtainedForP0(String p0);

  /// No description provided for @flowStartingDataRefresh.
  ///
  /// In zh, this message translates to:
  /// **'开始刷新数据...'**
  String get flowStartingDataRefresh;

  /// No description provided for @flowDataRefreshComplete.
  ///
  /// In zh, this message translates to:
  /// **'数据刷新完成'**
  String get flowDataRefreshComplete;

  /// No description provided for @flowClearingCaches.
  ///
  /// In zh, this message translates to:
  /// **'正在清除缓存...'**
  String get flowClearingCaches;

  /// No description provided for @flowRefreshingDataInParallel.
  ///
  /// In zh, this message translates to:
  /// **'正在并行刷新数据...'**
  String get flowRefreshingDataInParallel;

  /// No description provided for @flowSongDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'歌曲数据已刷新'**
  String get flowSongDataRefreshed;

  /// No description provided for @flowDifficultyDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'难度数据已刷新'**
  String get flowDifficultyDataRefreshed;

  /// No description provided for @flowTagDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'标签数据已刷新'**
  String get flowTagDataRefreshed;

  /// No description provided for @flowUserDataRetrieved.
  ///
  /// In zh, this message translates to:
  /// **'用户数据已获取'**
  String get flowUserDataRetrieved;

  /// No description provided for @flowCollectibleDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'收藏品数据已刷新'**
  String get flowCollectibleDataRefreshed;

  /// No description provided for @flowAliasDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'别名数据已刷新'**
  String get flowAliasDataRefreshed;

  /// No description provided for @flowUnionDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'Union 数据已刷新'**
  String get flowUnionDataRefreshed;

  /// No description provided for @flowCouldNotFetchDivingFishScores.
  ///
  /// In zh, this message translates to:
  /// **'水鱼成绩获取失败'**
  String get flowCouldNotFetchDivingFishScores;

  /// No description provided for @flowCalculatingRating.
  ///
  /// In zh, this message translates to:
  /// **'正在计算Rating...'**
  String get flowCalculatingRating;

  /// No description provided for @flowSavingData.
  ///
  /// In zh, this message translates to:
  /// **'正在保存数据...'**
  String get flowSavingData;

  /// No description provided for @flowUploadingSongRankingsP0P1.
  ///
  /// In zh, this message translates to:
  /// **'上传单曲排行榜 {p0}/{p1}...'**
  String flowUploadingSongRankingsP0P1(String p0, String p1);

  /// No description provided for @flowCouldNotRemoveLeaderboardEntries.
  ///
  /// In zh, this message translates to:
  /// **'排行榜删除失败'**
  String get flowCouldNotRemoveLeaderboardEntries;

  /// No description provided for @flowAWMCNETScoresRetrieved.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 成绩已获取'**
  String get flowAWMCNETScoresRetrieved;

  /// No description provided for @flowObtainingAccessToken.
  ///
  /// In zh, this message translates to:
  /// **'正在换取访问令牌...'**
  String get flowObtainingAccessToken;

  /// No description provided for @flowRenewingAccessToken.
  ///
  /// In zh, this message translates to:
  /// **'正在续期访问令牌...'**
  String get flowRenewingAccessToken;

  /// No description provided for @flowAuthorizationFailedCheckYourCode.
  ///
  /// In zh, this message translates to:
  /// **'授权失败，请检查授权码是否正确'**
  String get flowAuthorizationFailedCheckYourCode;

  /// No description provided for @flowLXNSAuthorizationExpiredEnterANewAuthorization.
  ///
  /// In zh, this message translates to:
  /// **'落雪授权已过期，请重新完成落雪授权后再试'**
  String get flowLXNSAuthorizationExpiredEnterANewAuthorization;

  /// No description provided for @flowAuthorizedRefreshingDataInParallel.
  ///
  /// In zh, this message translates to:
  /// **'授权成功，正在并行刷新数据...'**
  String get flowAuthorizedRefreshingDataInParallel;

  /// No description provided for @flowPreparingLXNSData.
  ///
  /// In zh, this message translates to:
  /// **'准备落雪数据'**
  String get flowPreparingLXNSData;

  /// No description provided for @flowLXNSProfileRetrieved.
  ///
  /// In zh, this message translates to:
  /// **'落雪玩家信息已获取'**
  String get flowLXNSProfileRetrieved;

  /// No description provided for @flowLXNSScoresRetrieved.
  ///
  /// In zh, this message translates to:
  /// **'落雪成绩已获取'**
  String get flowLXNSScoresRetrieved;

  /// No description provided for @flowCouldNotFetchLXNSProfileOrScores.
  ///
  /// In zh, this message translates to:
  /// **'落雪玩家信息或成绩获取失败'**
  String get flowCouldNotFetchLXNSProfileOrScores;

  /// No description provided for @flowCouldNotConvertLXNSScores.
  ///
  /// In zh, this message translates to:
  /// **'落雪成绩转换失败'**
  String get flowCouldNotConvertLXNSScores;

  /// No description provided for @flowCalculatingBest50.
  ///
  /// In zh, this message translates to:
  /// **'正在计算 Best50 数据...'**
  String get flowCalculatingBest50;

  /// No description provided for @flowMissingSongDataCannotCalculateLXNSRating.
  ///
  /// In zh, this message translates to:
  /// **'缺少歌曲数据，无法计算落雪 Rating'**
  String get flowMissingSongDataCannotCalculateLXNSRating;

  /// No description provided for @flowInvalidBest50Data.
  ///
  /// In zh, this message translates to:
  /// **'Best50 数据异常'**
  String get flowInvalidBest50Data;

  /// No description provided for @flowInvalidBest35Data.
  ///
  /// In zh, this message translates to:
  /// **'Best35 数据异常'**
  String get flowInvalidBest35Data;

  /// No description provided for @flowInvalidBest15Data.
  ///
  /// In zh, this message translates to:
  /// **'Best15 数据异常'**
  String get flowInvalidBest15Data;

  /// No description provided for @flowP0CheckForInvalidData.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，可能存在非法数据，请检查'**
  String flowP0CheckForInvalidData(String p0);

  /// No description provided for @flowCouldNotUpdateLeaderboardDataP0.
  ///
  /// In zh, this message translates to:
  /// **'排行榜数据更新失败：{p0}'**
  String flowCouldNotUpdateLeaderboardDataP0(String p0);

  /// No description provided for @flowLeaderboardUpdateErrorP0.
  ///
  /// In zh, this message translates to:
  /// **'排行榜数据更新异常: {p0}'**
  String flowLeaderboardUpdateErrorP0(String p0);

  /// No description provided for @flowSongsAndCharts.
  ///
  /// In zh, this message translates to:
  /// **'歌曲与谱面'**
  String get flowSongsAndCharts;

  /// No description provided for @flowTagsAndAliases.
  ///
  /// In zh, this message translates to:
  /// **'标签与别名'**
  String get flowTagsAndAliases;

  /// No description provided for @flowCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'收藏品'**
  String get flowCollectibles;

  /// No description provided for @flowMetadataAndExtras.
  ///
  /// In zh, this message translates to:
  /// **'元数据与辅助'**
  String get flowMetadataAndExtras;

  /// No description provided for @flowNormal.
  ///
  /// In zh, this message translates to:
  /// **'普通'**
  String get flowNormal;

  /// No description provided for @flowQuick.
  ///
  /// In zh, this message translates to:
  /// **'快速'**
  String get flowQuick;

  /// No description provided for @flowLoadingP0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'{p0}统计加载中…'**
  String flowLoadingP0Statistics(String p0);

  /// No description provided for @flowP0StatisticsUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'{p0}统计不可用'**
  String flowP0StatisticsUnavailable(String p0);

  /// No description provided for @flowP0Last100NoRecords.
  ///
  /// In zh, this message translates to:
  /// **'{p0}近100次 / 暂无记录'**
  String flowP0Last100NoRecords(String p0);

  /// No description provided for @flowP0Last100P1SamplesAvgP22.
  ///
  /// In zh, this message translates to:
  /// **'{p0}近100次 / {p1}样本 / 平均{p2} / 成功{p3}'**
  String flowP0Last100P1SamplesAvgP22(
      String p0, String p1, String p2, String p3);

  /// No description provided for @flowAverageDuration.
  ///
  /// In zh, this message translates to:
  /// **'平均时长'**
  String get flowAverageDuration;

  /// No description provided for @flowSuccessRate.
  ///
  /// In zh, this message translates to:
  /// **'成功率'**
  String get flowSuccessRate;

  /// No description provided for @flowSuccessfulSamples.
  ///
  /// In zh, this message translates to:
  /// **'成功样本'**
  String get flowSuccessfulSamples;

  /// No description provided for @flowLatestRun.
  ///
  /// In zh, this message translates to:
  /// **'最近一次'**
  String get flowLatestRun;

  /// No description provided for @flowStatusUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'状态未确认'**
  String get flowStatusUnconfirmed;

  /// No description provided for @flowExpectedRetry.
  ///
  /// In zh, this message translates to:
  /// **'预计重试'**
  String get flowExpectedRetry;

  /// No description provided for @flowLastRun.
  ///
  /// In zh, this message translates to:
  /// **'最近执行'**
  String get flowLastRun;

  /// No description provided for @flowRefreshPending.
  ///
  /// In zh, this message translates to:
  /// **'待刷新'**
  String get flowRefreshPending;

  /// No description provided for @flowStatusRefreshFailedTapToViewOr.
  ///
  /// In zh, this message translates to:
  /// **'状态刷新失败，请点击查看或重试；此前结果不代表本次查询已确认'**
  String get flowStatusRefreshFailedTapToViewOr;

  /// No description provided for @flowSyncStatusNotReadYet.
  ///
  /// In zh, this message translates to:
  /// **'尚未读取到同步状态'**
  String get flowSyncStatusNotReadYet;

  /// No description provided for @flowP0UserP1OfP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}用户第 {p1} 位 / {p2} 人'**
  String flowP0UserP1OfP2(String p0, String p1, String p2);

  /// No description provided for @flowPreviousRoundP02.
  ///
  /// In zh, this message translates to:
  /// **'上轮：{p0}'**
  String flowPreviousRoundP02(String p0);

  /// No description provided for @flowSuccessP0P1.
  ///
  /// In zh, this message translates to:
  /// **'成功 · {p0} · {p1}'**
  String flowSuccessP0P1(String p0, String p1);

  /// No description provided for @flowFailedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'失败 · {p0} · {p1}'**
  String flowFailedP0P1(String p0, String p1);

  /// No description provided for @flowP0UserPositionP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}用户第{p1}位'**
  String flowP0UserPositionP1(String p0, String p1);

  /// No description provided for @flowSyncFailedP03.
  ///
  /// In zh, this message translates to:
  /// **'同步失败·{p0}'**
  String flowSyncFailedP03(String p0);

  /// No description provided for @flowSyncSucceeded.
  ///
  /// In zh, this message translates to:
  /// **'同步成功'**
  String get flowSyncSucceeded;

  /// No description provided for @flowSyncSucceededP0.
  ///
  /// In zh, this message translates to:
  /// **'同步成功·{p0}'**
  String flowSyncSucceededP0(String p0);

  /// No description provided for @flowCorrectTheDifficultyCombinationConstantsFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先修正按难度组合的定数输入'**
  String get flowCorrectTheDifficultyCombinationConstantsFirst;

  /// No description provided for @flowSearchFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'搜索失败：{p0}'**
  String flowSearchFailedP0(String p0);

  /// No description provided for @flowAny.
  ///
  /// In zh, this message translates to:
  /// **'不限'**
  String get flowAny;

  /// No description provided for @flowChooseACharter.
  ///
  /// In zh, this message translates to:
  /// **'请选择谱师'**
  String get flowChooseACharter;

  /// No description provided for @flowSelectCharter.
  ///
  /// In zh, this message translates to:
  /// **'选择谱师'**
  String get flowSelectCharter;

  /// No description provided for @flowSearchCharters.
  ///
  /// In zh, this message translates to:
  /// **'搜索谱师'**
  String get flowSearchCharters;

  /// No description provided for @flowFilterByCharterName.
  ///
  /// In zh, this message translates to:
  /// **'输入谱师名称筛选...'**
  String get flowFilterByCharterName;

  /// No description provided for @flowChooseAnArtist.
  ///
  /// In zh, this message translates to:
  /// **'请选择曲师'**
  String get flowChooseAnArtist;

  /// No description provided for @flowSelectArtist.
  ///
  /// In zh, this message translates to:
  /// **'选择曲师'**
  String get flowSelectArtist;

  /// No description provided for @flowSearchArtists.
  ///
  /// In zh, this message translates to:
  /// **'搜索曲师'**
  String get flowSearchArtists;

  /// No description provided for @flowFilterByArtistName.
  ///
  /// In zh, this message translates to:
  /// **'输入曲师名称筛选...'**
  String get flowFilterByArtistName;

  /// No description provided for @flowP0Items2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 项'**
  String flowP0Items2(String p0);

  /// No description provided for @flowByDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'按难度'**
  String get flowByDifficulty;

  /// No description provided for @flowConstant.
  ///
  /// In zh, this message translates to:
  /// **'定数'**
  String get flowConstant;

  /// No description provided for @flowVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get flowVersion;

  /// No description provided for @flowGenre.
  ///
  /// In zh, this message translates to:
  /// **'流派'**
  String get flowGenre;

  /// No description provided for @flowNotes.
  ///
  /// In zh, this message translates to:
  /// **'物量'**
  String get flowNotes;

  /// No description provided for @flowTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get flowTags;

  /// No description provided for @flowCharter.
  ///
  /// In zh, this message translates to:
  /// **'谱师'**
  String get flowCharter;

  /// No description provided for @flowArtist.
  ///
  /// In zh, this message translates to:
  /// **'曲师'**
  String get flowArtist;

  /// No description provided for @flowSongID.
  ///
  /// In zh, this message translates to:
  /// **'歌曲ID'**
  String get flowSongID;

  /// No description provided for @flowSongTitle.
  ///
  /// In zh, this message translates to:
  /// **'歌名'**
  String get flowSongTitle;

  /// No description provided for @flowArtist2.
  ///
  /// In zh, this message translates to:
  /// **'艺术家'**
  String get flowArtist2;

  /// No description provided for @flowAlias.
  ///
  /// In zh, this message translates to:
  /// **'别名'**
  String get flowAlias;

  /// No description provided for @flowTakeAPhotoOrChooseAnImage.
  ///
  /// In zh, this message translates to:
  /// **'拍照或从相册选择图片'**
  String get flowTakeAPhotoOrChooseAnImage;

  /// No description provided for @flowCropTheCoverArtInTheImage.
  ///
  /// In zh, this message translates to:
  /// **'框选图片里的曲绘区域'**
  String get flowCropTheCoverArtInTheImage;

  /// No description provided for @flowRecognizeAndViewTheClosestSongs.
  ///
  /// In zh, this message translates to:
  /// **'开始识别，查看最接近的曲目'**
  String get flowRecognizeAndViewTheClosestSongs;

  /// No description provided for @flowTexture.
  ///
  /// In zh, this message translates to:
  /// **'纹理'**
  String get flowTexture;

  /// No description provided for @flowColor.
  ///
  /// In zh, this message translates to:
  /// **'颜色'**
  String get flowColor;

  /// No description provided for @flowEnterANumber.
  ///
  /// In zh, this message translates to:
  /// **'请输入数字'**
  String get flowEnterANumber;

  /// No description provided for @flowCannotBeNegative.
  ///
  /// In zh, this message translates to:
  /// **'不能为负数'**
  String get flowCannotBeNegative;

  /// No description provided for @flowMustNotExceedP0.
  ///
  /// In zh, this message translates to:
  /// **'不得超过 {p0}'**
  String flowMustNotExceedP0(String p0);

  /// No description provided for @flowDifficultyP0.
  ///
  /// In zh, this message translates to:
  /// **'难度 {p0}'**
  String flowDifficultyP0(String p0);

  /// No description provided for @flowLocalLibraryIsEmptyRefreshItFrom.
  ///
  /// In zh, this message translates to:
  /// **'本地曲库为空，无法定位曲目。请先到首页刷新曲库'**
  String get flowLocalLibraryIsEmptyRefreshItFrom;

  /// No description provided for @flowNoSongMatchedTapEditThisResult.
  ///
  /// In zh, this message translates to:
  /// **'没匹配到曲目，点「编辑此项」手动指定'**
  String get flowNoSongMatchedTapEditThisResult;

  /// No description provided for @flowDifficultyNotRecognizedUTAGESyncIsUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'难度识别不出来（宴会场谱面不支持同步）'**
  String get flowDifficultyNotRecognizedUTAGESyncIsUnsupported;

  /// No description provided for @flowNoChartInformationForThisSongIn.
  ///
  /// In zh, this message translates to:
  /// **'曲库里这首歌没有谱面信息'**
  String get flowNoChartInformationForThisSongIn;

  /// No description provided for @flowDifficultyP0DoesNotExistOnlyP1.
  ///
  /// In zh, this message translates to:
  /// **'这首歌没有第 {p0} 个难度（只有 {p1} 个谱面）'**
  String flowDifficultyP0DoesNotExistOnlyP1(String p0, String p1);

  /// No description provided for @flowAchievementMissingTapEditThisResultTo.
  ///
  /// In zh, this message translates to:
  /// **'缺少达成率，点「编辑此项」补上'**
  String get flowAchievementMissingTapEditThisResultTo;

  /// No description provided for @flowUpdatedOnLXNSP0.
  ///
  /// In zh, this message translates to:
  /// **'已更新到落雪：{p0}'**
  String flowUpdatedOnLXNSP0(String p0);

  /// No description provided for @flowSyncedToLXNSUnchangedP0.
  ///
  /// In zh, this message translates to:
  /// **'已同步到落雪（无变化）：{p0}'**
  String flowSyncedToLXNSUnchangedP0(String p0);

  /// No description provided for @flowAchievementP0P1.
  ///
  /// In zh, this message translates to:
  /// **'达成率 {p0}% → {p1}%'**
  String flowAchievementP0P1(String p0, String p1);

  /// No description provided for @flowAchievementP0.
  ///
  /// In zh, this message translates to:
  /// **'达成率 {p0}%'**
  String flowAchievementP0(String p0);

  /// No description provided for @flowDXScoreP0P1.
  ///
  /// In zh, this message translates to:
  /// **'DX分数 {p0} → {p1}'**
  String flowDXScoreP0P1(String p0, String p1);

  /// No description provided for @flowDXScoreP0.
  ///
  /// In zh, this message translates to:
  /// **'DX分数 {p0}'**
  String flowDXScoreP0(String p0);

  /// No description provided for @flowMaximumP0.
  ///
  /// In zh, this message translates to:
  /// **'上限 {p0}%'**
  String flowMaximumP0(String p0);

  /// No description provided for @flowMaximumP02.
  ///
  /// In zh, this message translates to:
  /// **'上限 {p0}'**
  String flowMaximumP02(String p0);

  /// No description provided for @flowPhotographOrChooseAResultScreen.
  ///
  /// In zh, this message translates to:
  /// **'拍照或从相册选择结算画面'**
  String get flowPhotographOrChooseAResultScreen;

  /// No description provided for @flowPhotographStraightAndClearlyForBetterRecognition.
  ///
  /// In zh, this message translates to:
  /// **'尽量拍正、拍清，识别更准'**
  String get flowPhotographStraightAndClearlyForBetterRecognition;

  /// No description provided for @flowCheckResultsThenSyncToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'核对结果后可同步到水鱼或落雪'**
  String get flowCheckResultsThenSyncToDivingFish;

  /// No description provided for @flowStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get flowStandard;

  /// No description provided for @flowConfidence.
  ///
  /// In zh, this message translates to:
  /// **'置信度 —'**
  String get flowConfidence;

  /// No description provided for @flowConfidenceP0.
  ///
  /// In zh, this message translates to:
  /// **'置信度 {p0}%'**
  String flowConfidenceP0(String p0);

  /// No description provided for @flowCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'曲绘'**
  String get flowCoverArt;

  /// No description provided for @flowTitle.
  ///
  /// In zh, this message translates to:
  /// **'标题'**
  String get flowTitle;

  /// No description provided for @flowSignInFailedTheQRMayHave.
  ///
  /// In zh, this message translates to:
  /// **'登录失败。请重新获取登录二维码，使用最新一张，勿与他人分享。'**
  String get flowSignInFailedTheQRMayHave;

  /// No description provided for @flowAllSongs.
  ///
  /// In zh, this message translates to:
  /// **'全量'**
  String get flowAllSongs;

  /// No description provided for @flowInChina.
  ///
  /// In zh, this message translates to:
  /// **'国服已上'**
  String get flowInChina;

  /// No description provided for @flowPendingRelease.
  ///
  /// In zh, this message translates to:
  /// **'待上线'**
  String get flowPendingRelease;

  /// No description provided for @flowNotIncluded.
  ///
  /// In zh, this message translates to:
  /// **'未收录'**
  String get flowNotIncluded;

  /// No description provided for @flowNextUpdateCandidates.
  ///
  /// In zh, this message translates to:
  /// **'下次更新候选'**
  String get flowNextUpdateCandidates;

  /// No description provided for @flowOlderSongsMissingInChina.
  ///
  /// In zh, this message translates to:
  /// **'国服未收录旧曲'**
  String get flowOlderSongsMissingInChina;

  /// No description provided for @flowUTAGE.
  ///
  /// In zh, this message translates to:
  /// **'宴会场'**
  String get flowUTAGE;

  /// No description provided for @flowChinaRegularSongs.
  ///
  /// In zh, this message translates to:
  /// **'国服常规曲'**
  String get flowChinaRegularSongs;

  /// No description provided for @flowEarlyChinaReleases.
  ///
  /// In zh, this message translates to:
  /// **'国服超前上线'**
  String get flowEarlyChinaReleases;

  /// No description provided for @flowNoMissingRegularSongsInTheCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前参考范围内没有未收录的常规曲。'**
  String get flowNoMissingRegularSongsInTheCurrent;

  /// No description provided for @flowSortedByIDNotReleaseOrderOfficial.
  ///
  /// In zh, this message translates to:
  /// **'按 ID 升序展示，顺序不代表上线先后；实际更新以官方公告为准。{p0}'**
  String flowSortedByIDNotReleaseOrderOfficial(String p0);

  /// No description provided for @flowTheseSongsPredateTheReferenceStartOr.
  ///
  /// In zh, this message translates to:
  /// **'这些曲早于候选参考起点，或缺少日期且 ID 较小，可能是区域限定、联动独占或尚未补入的旧曲；不代表以后不会上线。'**
  String get flowTheseSongsPredateTheReferenceStartOr;

  /// No description provided for @flowUTAGEDoesNotFollowVersionUpdatesListed.
  ///
  /// In zh, this message translates to:
  /// **'宴会场不随版本更新，列在这里仅供参考。'**
  String get flowUTAGEDoesNotFollowVersionUpdatesListed;

  /// No description provided for @flowRegularDivingFishChinaSongsNewestDebut.
  ///
  /// In zh, this message translates to:
  /// **'水鱼（国服）的常规曲，按首发日期从新到旧排列 —— 第一首就是本页的「更新前沿」。'**
  String get flowRegularDivingFishChinaSongsNewestDebut;

  /// No description provided for @flowTheseSongsReachedChinaBeforeJapanTheir.
  ///
  /// In zh, this message translates to:
  /// **'这些是**国服先于日服**上线的曲子：国服已经有了，id 却排在最新。它们不能当前沿（会把真正待补的那批顶出候选），所以单独列在这里。'**
  String get flowTheseSongsReachedChinaBeforeJapanTheir;

  /// No description provided for @flowVersionsInvolvedP0.
  ///
  /// In zh, this message translates to:
  /// **'\n涉及版本：{p0}'**
  String flowVersionsInvolvedP0(String p0);

  /// No description provided for @flowP0P1Songs.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1} 首'**
  String flowP0P1Songs(String p0, String p1);

  /// No description provided for @flowChartDateSource.
  ///
  /// In zh, this message translates to:
  /// **'谱面日期来源：'**
  String get flowChartDateSource;

  /// No description provided for @flowReleaseDataSource.
  ///
  /// In zh, this message translates to:
  /// **'配信数据来源：'**
  String get flowReleaseDataSource;

  /// No description provided for @flowUpdatesOnThisDay.
  ///
  /// In zh, this message translates to:
  /// **'当天更新'**
  String get flowUpdatesOnThisDay;

  /// No description provided for @flowP0P1P2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 月 {p1} 日 周{p2}'**
  String flowP0P1P2(String p0, String p1, String p2);

  /// No description provided for @flowAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get flowAll;

  /// No description provided for @flowPlayed.
  ///
  /// In zh, this message translates to:
  /// **'已游玩'**
  String get flowPlayed;

  /// No description provided for @flowUnplayed.
  ///
  /// In zh, this message translates to:
  /// **'未游玩'**
  String get flowUnplayed;

  /// No description provided for @flowP0Types.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 种'**
  String flowP0Types(String p0);

  /// No description provided for @flowThisCollectibleHasNoImage.
  ///
  /// In zh, this message translates to:
  /// **'该收藏品没有图片'**
  String get flowThisCollectibleHasNoImage;

  /// No description provided for @flowCouldNotSaveImageP0.
  ///
  /// In zh, this message translates to:
  /// **'保存图片失败: {p0}'**
  String flowCouldNotSaveImageP0(String p0);

  /// No description provided for @flowThisCollectibleHasNoImageLink.
  ///
  /// In zh, this message translates to:
  /// **'该收藏品没有图片链接'**
  String get flowThisCollectibleHasNoImageLink;

  /// No description provided for @flowLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'链接已复制到剪贴板'**
  String get flowLinkCopied;

  /// No description provided for @flowCouldNotCopyLink.
  ///
  /// In zh, this message translates to:
  /// **'复制链接失败'**
  String get flowCouldNotCopyLink;

  /// No description provided for @flowRequiredDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'所需难度'**
  String get flowRequiredDifficulty;

  /// No description provided for @flowMinimumAchievement.
  ///
  /// In zh, this message translates to:
  /// **'所需最低达成率'**
  String get flowMinimumAchievement;

  /// No description provided for @flowRequiredNoteSpeed.
  ///
  /// In zh, this message translates to:
  /// **'所需游玩流速'**
  String get flowRequiredNoteSpeed;

  /// No description provided for @flowRequiredCombo.
  ///
  /// In zh, this message translates to:
  /// **'所需连击'**
  String get flowRequiredCombo;

  /// No description provided for @flowRequiredSync.
  ///
  /// In zh, this message translates to:
  /// **'所需同步'**
  String get flowRequiredSync;

  /// No description provided for @flowJapaneseEnglish.
  ///
  /// In zh, this message translates to:
  /// **'日语+英语'**
  String get flowJapaneseEnglish;

  /// No description provided for @flowEnglish.
  ///
  /// In zh, this message translates to:
  /// **'英语'**
  String get flowEnglish;

  /// No description provided for @flowJapanese.
  ///
  /// In zh, this message translates to:
  /// **'日语'**
  String get flowJapanese;

  /// No description provided for @flowP0Seconds2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 秒'**
  String flowP0Seconds2(String p0);

  /// No description provided for @flowP0Minutes.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 分钟'**
  String flowP0Minutes(String p0);

  /// No description provided for @flowP0MinP1Sec.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 分 {p1} 秒'**
  String flowP0MinP1Sec(String p0, String p1);

  /// No description provided for @flowP0Hours.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 小时'**
  String flowP0Hours(String p0);

  /// No description provided for @flowP0HoursP1Min.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 小时 {p1} 分'**
  String flowP0HoursP1Min(String p0, String p1);

  /// No description provided for @flowJustNow.
  ///
  /// In zh, this message translates to:
  /// **'刚刚'**
  String get flowJustNow;

  /// No description provided for @flowWaitingForUpstreamQuota.
  ///
  /// In zh, this message translates to:
  /// **'等待可用的同步次数'**
  String get flowWaitingForUpstreamQuota;

  /// No description provided for @flowWaitingForUpstreamService.
  ///
  /// In zh, this message translates to:
  /// **'等待成绩服务恢复'**
  String get flowWaitingForUpstreamService;

  /// No description provided for @flowWaitingForUpstreamGateway.
  ///
  /// In zh, this message translates to:
  /// **'等待重新连接成绩服务'**
  String get flowWaitingForUpstreamGateway;

  /// No description provided for @flowWaitingForUpstreamProcessing.
  ///
  /// In zh, this message translates to:
  /// **'等待成绩处理完成'**
  String get flowWaitingForUpstreamProcessing;

  /// No description provided for @flowP0RetryAroundP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，预计 {p1} 重试'**
  String flowP0RetryAroundP1(String p0, String p1);

  /// No description provided for @flowP0RetryingSoon.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，即将重试'**
  String flowP0RetryingSoon(String p0);

  /// No description provided for @flowProcessingTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'处理超时'**
  String get flowProcessingTimedOut;

  /// No description provided for @flowQuotaInsufficient.
  ///
  /// In zh, this message translates to:
  /// **'暂时没有可用的同步次数'**
  String get flowQuotaInsufficient;

  /// No description provided for @flowUpstreamUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'成绩服务暂时不可用'**
  String get flowUpstreamUnavailable;

  /// No description provided for @flowUploadIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'上传未完成'**
  String get flowUploadIncomplete;

  /// No description provided for @flowUploadCredentialsExpired.
  ///
  /// In zh, this message translates to:
  /// **'上传凭据失效'**
  String get flowUploadCredentialsExpired;

  /// No description provided for @flowCouldNotReadTargetScores.
  ///
  /// In zh, this message translates to:
  /// **'目标成绩读取失败'**
  String get flowCouldNotReadTargetScores;

  /// No description provided for @flowCouldNotReadLibrary.
  ///
  /// In zh, this message translates to:
  /// **'曲库读取失败'**
  String get flowCouldNotReadLibrary;

  /// No description provided for @flowCouldNotReadCabinetData.
  ///
  /// In zh, this message translates to:
  /// **'机台读取失败'**
  String get flowCouldNotReadCabinetData;

  /// No description provided for @flowNoScoresToSync.
  ///
  /// In zh, this message translates to:
  /// **'没有可同步成绩'**
  String get flowNoScoresToSync;

  /// No description provided for @flowInterruptedByServiceRestart.
  ///
  /// In zh, this message translates to:
  /// **'服务重启中断'**
  String get flowInterruptedByServiceRestart;

  /// No description provided for @flowProcessingWindowEnded.
  ///
  /// In zh, this message translates to:
  /// **'处理窗口已结束'**
  String get flowProcessingWindowEnded;

  /// No description provided for @flowRoundDataExpired.
  ///
  /// In zh, this message translates to:
  /// **'本轮数据已失效'**
  String get flowRoundDataExpired;

  /// No description provided for @flowTaskCancelled.
  ///
  /// In zh, this message translates to:
  /// **'任务已取消'**
  String get flowTaskCancelled;

  /// No description provided for @flowPreparingQuickSync.
  ///
  /// In zh, this message translates to:
  /// **'正在准备快速同步…'**
  String get flowPreparingQuickSync;

  /// No description provided for @flowElapsedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'处理已用 {p0}{p1}'**
  String flowElapsedP0P1(String p0, String p1);

  /// No description provided for @flowLimitP0Min.
  ///
  /// In zh, this message translates to:
  /// **' / 上限 {p0} 分钟'**
  String flowLimitP0Min(String p0);

  /// No description provided for @flowWaitingForProcessingToStart.
  ///
  /// In zh, this message translates to:
  /// **'等待开始处理'**
  String get flowWaitingForProcessingToStart;

  /// No description provided for @flowCabinetDataCollectedP02.
  ///
  /// In zh, this message translates to:
  /// **'机台数据采集 {p0}'**
  String flowCabinetDataCollectedP02(String p0);

  /// No description provided for @flowUploadingP0P1P2.
  ///
  /// In zh, this message translates to:
  /// **'上传 {p0}/{p1} 条{p2}'**
  String flowUploadingP0P1P2(String p0, String p1, String p2);

  /// No description provided for @flowReadingCabinetScoresPageP0.
  ///
  /// In zh, this message translates to:
  /// **'读取机台成绩 · 第 {p0} 页'**
  String flowReadingCabinetScoresPageP0(String p0);

  /// No description provided for @flowSubmittedP02.
  ///
  /// In zh, this message translates to:
  /// **'提交 {p0} 条'**
  String flowSubmittedP02(String p0);

  /// No description provided for @flowSkippedP0UnsupportedCharts2.
  ///
  /// In zh, this message translates to:
  /// **'跳过 {p0} 条不支持的谱面'**
  String flowSkippedP0UnsupportedCharts2(String p0);

  /// No description provided for @flowUnchangedP0.
  ///
  /// In zh, this message translates to:
  /// **'未变化 {p0} 条'**
  String flowUnchangedP0(String p0);

  /// No description provided for @flowP0TookP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 耗时 {p1}'**
  String flowP0TookP1(String p0, String p1);

  /// No description provided for @flowAccountAndSync.
  ///
  /// In zh, this message translates to:
  /// **'账号与同步'**
  String get flowAccountAndSync;

  /// No description provided for @flowAccountAndSyncHint.
  ///
  /// In zh, this message translates to:
  /// **'管理账号、授权状态与成绩同步'**
  String get flowAccountAndSyncHint;

  /// No description provided for @flowFishAccount.
  ///
  /// In zh, this message translates to:
  /// **'水鱼账号'**
  String get flowFishAccount;

  /// No description provided for @flowReadingAccountState.
  ///
  /// In zh, this message translates to:
  /// **'正在读取账号状态'**
  String get flowReadingAccountState;

  /// No description provided for @flowNotSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'未登录'**
  String get flowNotSignedIn;

  /// No description provided for @flowSignInFishAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新登录水鱼'**
  String get flowSignInFishAgain;

  /// No description provided for @flowUseFishForToken.
  ///
  /// In zh, this message translates to:
  /// **'使用水鱼账号获取 ImportToken'**
  String get flowUseFishForToken;

  /// No description provided for @flowScoreSync.
  ///
  /// In zh, this message translates to:
  /// **'成绩同步'**
  String get flowScoreSync;

  /// No description provided for @flowSyncSourcesHint.
  ///
  /// In zh, this message translates to:
  /// **'从舞萌数据源同步到第三方服务'**
  String get flowSyncSourcesHint;

  /// No description provided for @flowImportTokenNotSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置成绩导入 Token'**
  String get flowImportTokenNotSet;

  /// No description provided for @flowTitleCollectible.
  ///
  /// In zh, this message translates to:
  /// **'称号'**
  String get flowTitleCollectible;

  /// No description provided for @flowIconCollectible.
  ///
  /// In zh, this message translates to:
  /// **'头像'**
  String get flowIconCollectible;

  /// No description provided for @flowPlateCollectible.
  ///
  /// In zh, this message translates to:
  /// **'姓名框'**
  String get flowPlateCollectible;

  /// No description provided for @flowFrameCollectible.
  ///
  /// In zh, this message translates to:
  /// **'背景'**
  String get flowFrameCollectible;

  /// No description provided for @flowTravelBuddyCollectible.
  ///
  /// In zh, this message translates to:
  /// **'旅行伙伴'**
  String get flowTravelBuddyCollectible;

  /// No description provided for @flowPartnerCollectible.
  ///
  /// In zh, this message translates to:
  /// **'搭档'**
  String get flowPartnerCollectible;

  /// No description provided for @flowAwmcGateway.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 成绩服务'**
  String get flowAwmcGateway;

  /// No description provided for @flowNormalSource.
  ///
  /// In zh, this message translates to:
  /// **'国服曲库'**
  String get flowNormalSource;

  /// No description provided for @flowExtraSource.
  ///
  /// In zh, this message translates to:
  /// **'非国服曲库'**
  String get flowExtraSource;

  /// No description provided for @flowQrPrivateNotice.
  ///
  /// In zh, this message translates to:
  /// **'与「同步成绩」用的是同一串二维码内容（SGWCMAID 开头），可直接从微信/相机识别结果里复制。\n\n⚠️ 该二维码等同于机台登录凭据，只能用于你自己的账号。'**
  String get flowQrPrivateNotice;

  /// No description provided for @flowReadingExistingScoresOnTheTargetAccount.
  ///
  /// In zh, this message translates to:
  /// **'正在读取目标账号已有成绩…'**
  String get flowReadingExistingScoresOnTheTargetAccount;

  /// No description provided for @flowCheckingChartsSupportedByTheTarget.
  ///
  /// In zh, this message translates to:
  /// **'正在核对目标源支持的谱面…'**
  String get flowCheckingChartsSupportedByTheTarget;

  /// No description provided for @flowReadingCabinetScoresP0PagesRead.
  ///
  /// In zh, this message translates to:
  /// **'正在读取机台成绩，已读取 {p0} 页'**
  String flowReadingCabinetScoresP0PagesRead(String p0);

  /// No description provided for @flowReadingCabinetScores.
  ///
  /// In zh, this message translates to:
  /// **'正在读取机台成绩…'**
  String get flowReadingCabinetScores;

  /// No description provided for @flowPreparingChartsComboAndSyncMarkers.
  ///
  /// In zh, this message translates to:
  /// **'正在整理谱面与连击、同步标记…'**
  String get flowPreparingChartsComboAndSyncMarkers;

  /// No description provided for @flowUploadingScoresP0P1P2.
  ///
  /// In zh, this message translates to:
  /// **'正在上传成绩（{p0} / {p1} 条{p2}）'**
  String flowUploadingScoresP0P1P2(String p0, String p1, String p2);

  /// No description provided for @flowP0Submitted.
  ///
  /// In zh, this message translates to:
  /// **'，已提交 {p0} 条'**
  String flowP0Submitted(String p0);

  /// No description provided for @flowSyncComplete2.
  ///
  /// In zh, this message translates to:
  /// **'同步完成'**
  String get flowSyncComplete2;

  /// No description provided for @flowWaitingForUpstreamQuota2.
  ///
  /// In zh, this message translates to:
  /// **'等待可用的同步次数…'**
  String get flowWaitingForUpstreamQuota2;

  /// No description provided for @flowWaitingForUpstreamService2.
  ///
  /// In zh, this message translates to:
  /// **'等待成绩服务恢复…'**
  String get flowWaitingForUpstreamService2;

  /// No description provided for @flowReadingExistingScoresOnP0.
  ///
  /// In zh, this message translates to:
  /// **'正在读取 {p0} 已有成绩…'**
  String flowReadingExistingScoresOnP0(String p0);

  /// No description provided for @flowCheckingChartsSupportedByP0.
  ///
  /// In zh, this message translates to:
  /// **'正在核对 {p0} 支持的谱面…'**
  String flowCheckingChartsSupportedByP0(String p0);

  /// No description provided for @flowComparingChangesAndPreparingUploads.
  ///
  /// In zh, this message translates to:
  /// **'正在比对差异并整理上传内容…'**
  String get flowComparingChangesAndPreparingUploads;

  /// No description provided for @flowUploadingToP0P1P2P3.
  ///
  /// In zh, this message translates to:
  /// **'正在上传到{p0}：{p1} / {p2} 条{p3}'**
  String flowUploadingToP0P1P2P3(String p0, String p1, String p2, String p3);

  /// No description provided for @flowValidatingQRCode2.
  ///
  /// In zh, this message translates to:
  /// **'正在验证二维码...'**
  String get flowValidatingQRCode2;

  /// No description provided for @flowCreatingScoreFetchTask.
  ///
  /// In zh, this message translates to:
  /// **'正在创建抓取任务...'**
  String get flowCreatingScoreFetchTask;

  /// No description provided for @flowBotIsSendingAFriendRequest.
  ///
  /// In zh, this message translates to:
  /// **'Bot 正在发送好友申请...'**
  String get flowBotIsSendingAFriendRequest;

  /// No description provided for @flowFriendAddedCreatingScoreFetchTask.
  ///
  /// In zh, this message translates to:
  /// **'好友已添加，正在创建抓取任务...'**
  String get flowFriendAddedCreatingScoreFetchTask;

  /// No description provided for @flowSyncingToDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'正在同步到水鱼...'**
  String get flowSyncingToDivingFish;

  /// No description provided for @flowSyncCompleteP0ScoresSynced.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！共同步 {p0} 条成绩'**
  String flowSyncCompleteP0ScoresSynced(String p0);

  /// No description provided for @flowSubmittingQRCode.
  ///
  /// In zh, this message translates to:
  /// **'正在提交二维码...'**
  String get flowSubmittingQRCode;

  /// No description provided for @flowSyncingToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'正在同步到落雪...'**
  String get flowSyncingToLXNS;

  /// No description provided for @flowSyncCompleteP0ScoresSyncedToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'同步完成！共同步 {p0} 条成绩到落雪'**
  String flowSyncCompleteP0ScoresSyncedToLXNS(String p0);

  /// No description provided for @flowAcceptTheFriendRequestOnNETOr.
  ///
  /// In zh, this message translates to:
  /// **'等待你在 NET / 机台上通过好友申请'**
  String get flowAcceptTheFriendRequestOnNETOr;

  /// No description provided for @flowFetchingScoresP0P1.
  ///
  /// In zh, this message translates to:
  /// **'正在抓取成绩... ({p0}/{p1})'**
  String flowFetchingScoresP0P1(String p0, String p1);

  /// No description provided for @flowFetchingScores.
  ///
  /// In zh, this message translates to:
  /// **'正在抓取成绩...'**
  String get flowFetchingScores;

  /// No description provided for @flowFetchingFriendList.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取好友列表...'**
  String get flowFetchingFriendList;

  /// No description provided for @flowTaskQueuedWaitingForProcessing.
  ///
  /// In zh, this message translates to:
  /// **'任务已排队，等待处理...'**
  String get flowTaskQueuedWaitingForProcessing;

  /// No description provided for @flowPreviewingData.
  ///
  /// In zh, this message translates to:
  /// **'正在预览数据...'**
  String get flowPreviewingData;

  /// No description provided for @flowSigningIn3.
  ///
  /// In zh, this message translates to:
  /// **'正在登录...'**
  String get flowSigningIn3;

  /// No description provided for @flowReadingChartScoresP0Records.
  ///
  /// In zh, this message translates to:
  /// **'正在获取谱面成绩... ({p0} 条)'**
  String flowReadingChartScoresP0Records(String p0);

  /// No description provided for @flowReadingChartScores.
  ///
  /// In zh, this message translates to:
  /// **'正在获取谱面成绩...'**
  String get flowReadingChartScores;

  /// No description provided for @flowSigningOut.
  ///
  /// In zh, this message translates to:
  /// **'正在登出...'**
  String get flowSigningOut;

  /// No description provided for @flowCleaningUp.
  ///
  /// In zh, this message translates to:
  /// **'正在清理...'**
  String get flowCleaningUp;

  /// No description provided for @flowSavingScoresP0Records.
  ///
  /// In zh, this message translates to:
  /// **'正在保存成绩... ({p0} 条)'**
  String flowSavingScoresP0Records(String p0);

  /// No description provided for @flowSavingScores.
  ///
  /// In zh, this message translates to:
  /// **'正在保存成绩...'**
  String get flowSavingScores;

  /// No description provided for @flowReadingComboAndSyncMarkersFromP0.
  ///
  /// In zh, this message translates to:
  /// **'正在读取{p0}已有的连击与同步标记…'**
  String flowReadingComboAndSyncMarkersFromP0(String p0);

  /// No description provided for @flowCheckingChartsSupportedByP02.
  ///
  /// In zh, this message translates to:
  /// **'正在核对{p0}支持的谱面…'**
  String flowCheckingChartsSupportedByP02(String p0);

  /// No description provided for @flowReadingCabinetScoresForThisRound.
  ///
  /// In zh, this message translates to:
  /// **'正在读取本轮机台成绩…'**
  String get flowReadingCabinetScoresForThisRound;

  /// No description provided for @flowUpdatingP0ScoresP1P2.
  ///
  /// In zh, this message translates to:
  /// **'正在更新{p0}成绩（{p1}/{p2}）…'**
  String flowUpdatingP0ScoresP1P2(String p0, String p1, String p2);

  /// No description provided for @flowQuickSyncCompleteUpdatedP0Scores.
  ///
  /// In zh, this message translates to:
  /// **'快速同步完成：更新 {p0} 条成绩'**
  String flowQuickSyncCompleteUpdatedP0Scores(String p0);

  /// No description provided for @flowSkippedP0UnchangedScores.
  ///
  /// In zh, this message translates to:
  /// **'，跳过 {p0} 条未变化成绩'**
  String flowSkippedP0UnchangedScores(String p0);

  /// No description provided for @flowP0ChartsUnmatchedOrUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'，{p0} 条谱面未匹配或目标源不支持'**
  String flowP0ChartsUnmatchedOrUnsupported(String p0);

  /// No description provided for @flowCheckingAWMCGateway2.
  ///
  /// In zh, this message translates to:
  /// **'正在连接 AWMC 成绩服务…'**
  String get flowCheckingAWMCGateway2;

  /// No description provided for @flowQuicklyReadingCabinetScores.
  ///
  /// In zh, this message translates to:
  /// **'正在快速读取机台成绩…'**
  String get flowQuicklyReadingCabinetScores;

  /// No description provided for @flowClearSignIn.
  ///
  /// In zh, this message translates to:
  /// **'清除当前登录状态'**
  String get flowClearSignIn;

  /// No description provided for @flowBoundQq.
  ///
  /// In zh, this message translates to:
  /// **'当前绑定 QQ：{qq}'**
  String flowBoundQq(String qq);

  /// No description provided for @flowStatsNotUpdated.
  ///
  /// In zh, this message translates to:
  /// **'尚未更新'**
  String get flowStatsNotUpdated;

  /// No description provided for @flowStatsJustUpdated.
  ///
  /// In zh, this message translates to:
  /// **'刚刚更新'**
  String get flowStatsJustUpdated;

  /// No description provided for @flowStatsSecondsAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 秒前更新'**
  String flowStatsSecondsAgo(String count);

  /// No description provided for @flowStatsMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟前更新'**
  String flowStatsMinutesAgo(String count);

  /// No description provided for @flowStatsHoursAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 小时前更新'**
  String flowStatsHoursAgo(String count);

  /// No description provided for @flowCacheNeverExpires.
  ///
  /// In zh, this message translates to:
  /// **'永不过期'**
  String get flowCacheNeverExpires;

  /// No description provided for @flowCacheNoTimestamp.
  ///
  /// In zh, this message translates to:
  /// **'无缓存时间戳'**
  String get flowCacheNoTimestamp;

  /// No description provided for @flowCacheAbsent.
  ///
  /// In zh, this message translates to:
  /// **'无缓存'**
  String get flowCacheAbsent;

  /// No description provided for @flowCacheExpiredPrefix.
  ///
  /// In zh, this message translates to:
  /// **'已过期'**
  String get flowCacheExpiredPrefix;

  /// No description provided for @flowCacheExpired.
  ///
  /// In zh, this message translates to:
  /// **'已过期 {duration}'**
  String flowCacheExpired(String duration);

  /// No description provided for @flowCacheRemaining.
  ///
  /// In zh, this message translates to:
  /// **'剩余 {duration}'**
  String flowCacheRemaining(String duration);

  /// No description provided for @flowCacheDaysHours.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天 {hours} 小时'**
  String flowCacheDaysHours(String days, String hours);

  /// No description provided for @flowCacheDays.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天'**
  String flowCacheDays(String days);

  /// No description provided for @flowCacheHoursMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{hours} 小时 {minutes} 分钟'**
  String flowCacheHoursMinutes(String hours, String minutes);

  /// No description provided for @flowCacheHours.
  ///
  /// In zh, this message translates to:
  /// **'{hours} 小时'**
  String flowCacheHours(String hours);

  /// No description provided for @flowCacheMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{minutes} 分钟'**
  String flowCacheMinutes(String minutes);

  /// No description provided for @flowRankingShowIdentity.
  ///
  /// In zh, this message translates to:
  /// **'展示昵称与头像'**
  String get flowRankingShowIdentity;

  /// No description provided for @flowRankingIdentityHint.
  ///
  /// In zh, this message translates to:
  /// **'关闭时显示匿名用户和默认头像；自选头像仍会保存并同步。'**
  String get flowRankingIdentityHint;

  /// No description provided for @flowRankingShowBrief.
  ///
  /// In zh, this message translates to:
  /// **'展示排行榜简要信息'**
  String get flowRankingShowBrief;

  /// No description provided for @flowRankingBriefHint.
  ///
  /// In zh, this message translates to:
  /// **'公开称号、装扮、旅行伙伴、搭档、等级与 Best 成绩。需登录或完成账号身份验证，默认关闭。'**
  String get flowRankingBriefHint;

  /// No description provided for @flowCacheFishSongs.
  ///
  /// In zh, this message translates to:
  /// **'歌曲数据（水鱼）'**
  String get flowCacheFishSongs;

  /// No description provided for @flowCacheUnionSongs.
  ///
  /// In zh, this message translates to:
  /// **'歌曲数据（Union）'**
  String get flowCacheUnionSongs;

  /// No description provided for @flowCacheDifficulties.
  ///
  /// In zh, this message translates to:
  /// **'难度数据'**
  String get flowCacheDifficulties;

  /// No description provided for @flowCacheTags.
  ///
  /// In zh, this message translates to:
  /// **'标签数据'**
  String get flowCacheTags;

  /// No description provided for @flowCacheAlias1.
  ///
  /// In zh, this message translates to:
  /// **'别名数据源1'**
  String get flowCacheAlias1;

  /// No description provided for @flowCacheAlias2.
  ///
  /// In zh, this message translates to:
  /// **'别名数据源2'**
  String get flowCacheAlias2;

  /// No description provided for @flowCacheAlias3.
  ///
  /// In zh, this message translates to:
  /// **'别名数据源3'**
  String get flowCacheAlias3;

  /// No description provided for @flowCacheTitles.
  ///
  /// In zh, this message translates to:
  /// **'收藏品-称号'**
  String get flowCacheTitles;

  /// No description provided for @flowCacheIcons.
  ///
  /// In zh, this message translates to:
  /// **'收藏品-头像'**
  String get flowCacheIcons;

  /// No description provided for @flowCachePlates.
  ///
  /// In zh, this message translates to:
  /// **'收藏品-姓名框'**
  String get flowCachePlates;

  /// No description provided for @flowCacheFrames.
  ///
  /// In zh, this message translates to:
  /// **'收藏品-背景'**
  String get flowCacheFrames;

  /// No description provided for @flowCacheTravelBuddies.
  ///
  /// In zh, this message translates to:
  /// **'收藏品-旅行伙伴'**
  String get flowCacheTravelBuddies;

  /// No description provided for @flowCachePartners.
  ///
  /// In zh, this message translates to:
  /// **'收藏品-搭档'**
  String get flowCachePartners;

  /// No description provided for @flowCacheUnionMetadata.
  ///
  /// In zh, this message translates to:
  /// **'Union 元数据'**
  String get flowCacheUnionMetadata;

  /// No description provided for @flowCacheFishDescription.
  ///
  /// In zh, this message translates to:
  /// **'全量歌曲主库（diving-fish）'**
  String get flowCacheFishDescription;

  /// No description provided for @flowCacheUnionDescription.
  ///
  /// In zh, this message translates to:
  /// **'补充独有歌曲（godserver）'**
  String get flowCacheUnionDescription;

  /// No description provided for @flowCacheConstantDescription.
  ///
  /// In zh, this message translates to:
  /// **'谱面定数（diving-fish chart_stats）'**
  String get flowCacheConstantDescription;

  /// No description provided for @flowCacheTagDescription.
  ///
  /// In zh, this message translates to:
  /// **'DXRating 谱面标签'**
  String get flowCacheTagDescription;

  /// No description provided for @flowCacheTitleDescription.
  ///
  /// In zh, this message translates to:
  /// **'落雪称号'**
  String get flowCacheTitleDescription;

  /// No description provided for @flowCacheIconDescription.
  ///
  /// In zh, this message translates to:
  /// **'落雪头像'**
  String get flowCacheIconDescription;

  /// No description provided for @flowCachePlateDescription.
  ///
  /// In zh, this message translates to:
  /// **'落雪姓名框'**
  String get flowCachePlateDescription;

  /// No description provided for @flowCacheFrameDescription.
  ///
  /// In zh, this message translates to:
  /// **'落雪背景'**
  String get flowCacheFrameDescription;

  /// No description provided for @flowCacheTravelBuddyDescription.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 旅行伙伴'**
  String get flowCacheTravelBuddyDescription;

  /// No description provided for @flowCachePartnerDescription.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 搭档'**
  String get flowCachePartnerDescription;

  /// No description provided for @flowCacheMetadataDescription.
  ///
  /// In zh, this message translates to:
  /// **'cn/jp 可游玩地区等'**
  String get flowCacheMetadataDescription;

  /// No description provided for @flowCacheMaidataDescription.
  ///
  /// In zh, this message translates to:
  /// **'谱面目录索引（单曲谱面按需缓存）'**
  String get flowCacheMaidataDescription;

  /// No description provided for @flowSongDetails.
  ///
  /// In zh, this message translates to:
  /// **'歌曲详情'**
  String get flowSongDetails;

  /// No description provided for @flowExpandOrCollapseSongInformation.
  ///
  /// In zh, this message translates to:
  /// **'展开或收起歌曲信息'**
  String get flowExpandOrCollapseSongInformation;

  /// No description provided for @flowFavorited.
  ///
  /// In zh, this message translates to:
  /// **'已收藏'**
  String get flowFavorited;

  /// No description provided for @flowAddToAFavoritesFolder.
  ///
  /// In zh, this message translates to:
  /// **'收藏到收藏夹'**
  String get flowAddToAFavoritesFolder;

  /// No description provided for @flowCreatedP0AndAddedThisChart.
  ///
  /// In zh, this message translates to:
  /// **'已创建收藏夹「{p0}」并将当前谱面加入'**
  String flowCreatedP0AndAddedThisChart(String p0);

  /// No description provided for @flowNoFavoritesFoldersYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏夹'**
  String get flowNoFavoritesFoldersYet;

  /// No description provided for @flowCreateAFavoritesFolderFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先创建收藏夹'**
  String get flowCreateAFavoritesFolderFirst;

  /// No description provided for @flowP0Charts.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 个谱面'**
  String flowP0Charts(String p0);

  /// No description provided for @flowNewFavoritesFolder.
  ///
  /// In zh, this message translates to:
  /// **'新建收藏夹'**
  String get flowNewFavoritesFolder;

  /// No description provided for @flowEnterAFolderName.
  ///
  /// In zh, this message translates to:
  /// **'请输入收藏夹名称'**
  String get flowEnterAFolderName;

  /// No description provided for @flowCreate.
  ///
  /// In zh, this message translates to:
  /// **'创建'**
  String get flowCreate;

  /// No description provided for @flowPause.
  ///
  /// In zh, this message translates to:
  /// **'暂停'**
  String get flowPause;

  /// No description provided for @flowPlay.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get flowPlay;

  /// No description provided for @flowP0P1SBufferedAhead.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 已向前缓冲 {p1} 秒'**
  String flowP0P1SBufferedAhead(String p0, String p1);

  /// No description provided for @flowCouldNotLoadThePVCheckYour.
  ///
  /// In zh, this message translates to:
  /// **'PV 加载失败，请检查网络后重试'**
  String get flowCouldNotLoadThePVCheckYour;

  /// No description provided for @flowBackToSongDetails.
  ///
  /// In zh, this message translates to:
  /// **'返回歌曲详情'**
  String get flowBackToSongDetails;

  /// No description provided for @flowCopiedToClipboard.
  ///
  /// In zh, this message translates to:
  /// **'已复制到剪贴板'**
  String get flowCopiedToClipboard;

  /// No description provided for @flowExportZIPZip.
  ///
  /// In zh, this message translates to:
  /// **'导出压缩包 (.zip)'**
  String get flowExportZIPZip;

  /// No description provided for @flowMaidataTxtCoverArtAndAudioIn.
  ///
  /// In zh, this message translates to:
  /// **'maidata.txt + 曲绘 + 音源（可选 pv.mp4），通用谱面包'**
  String get flowMaidataTxtCoverArtAndAudioIn;

  /// No description provided for @flowExportAstroDXChartAdx.
  ///
  /// In zh, this message translates to:
  /// **'导出 AstroDX 谱面 (.adx)'**
  String get flowExportAstroDXChartAdx;

  /// No description provided for @flowOpenInAstroDXToInstallTheChart.
  ///
  /// In zh, this message translates to:
  /// **'用 AstroDX 打开即可自动安装谱面'**
  String get flowOpenInAstroDXToInstallTheChart;

  /// No description provided for @flowChooseWhereToSaveTheChartPackage.
  ///
  /// In zh, this message translates to:
  /// **'选择谱面包保存位置'**
  String get flowChooseWhereToSaveTheChartPackage;

  /// No description provided for @flowChooseWhereToSaveTheAstroDXChart.
  ///
  /// In zh, this message translates to:
  /// **'选择 AstroDX 谱面保存位置'**
  String get flowChooseWhereToSaveTheAstroDXChart;

  /// No description provided for @flowExportFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'导出失败: {p0}'**
  String flowExportFailedP0(String p0);

  /// No description provided for @flowSelectDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'选择难度'**
  String get flowSelectDifficulty;

  /// No description provided for @flowRenderedChartsAreForReferenceAndMay.
  ///
  /// In zh, this message translates to:
  /// **'渲染出的谱面仅供参考，不代表官方谱面。对于高密度谱面，请勿频繁拖动进度条，以免造成应用闪退或卡死。'**
  String get flowRenderedChartsAreForReferenceAndMay;

  /// No description provided for @flowLoadAudio.
  ///
  /// In zh, this message translates to:
  /// **'加载音频'**
  String get flowLoadAudio;

  /// No description provided for @flowTurnOffToLoadTheChartWithout.
  ///
  /// In zh, this message translates to:
  /// **'取消勾选可直接加载谱面，跳过音源下载'**
  String get flowTurnOffToLoadTheChartWithout;

  /// No description provided for @flowFetchingChartConstants.
  ///
  /// In zh, this message translates to:
  /// **'获取定数中...'**
  String get flowFetchingChartConstants;

  /// No description provided for @flowSongIDP0.
  ///
  /// In zh, this message translates to:
  /// **'歌曲ID {p0}'**
  String flowSongIDP0(String p0);

  /// No description provided for @flowChartCode.
  ///
  /// In zh, this message translates to:
  /// **'谱面代码'**
  String get flowChartCode;

  /// No description provided for @flowCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get flowCopy;

  /// No description provided for @flowExporting.
  ///
  /// In zh, this message translates to:
  /// **'导出中'**
  String get flowExporting;

  /// No description provided for @flowExport.
  ///
  /// In zh, this message translates to:
  /// **'导出'**
  String get flowExport;

  /// No description provided for @flowRender.
  ///
  /// In zh, this message translates to:
  /// **'渲染'**
  String get flowRender;

  /// No description provided for @flowVideoGeneratedTapSaveToPhotosOn.
  ///
  /// In zh, this message translates to:
  /// **'视频已生成，请在导出页点击“保存到相册”：{p0}×{p1} · {p2} MB'**
  String flowVideoGeneratedTapSaveToPhotosOn(String p0, String p1, String p2);

  /// No description provided for @flowLoadedMaidataWithP0Difficulties.
  ///
  /// In zh, this message translates to:
  /// **'已加载maidata，解析到 {p0} 个难度'**
  String flowLoadedMaidataWithP0Difficulties(String p0);

  /// No description provided for @flowUnsupportedEncodingUseUTF8OrShift.
  ///
  /// In zh, this message translates to:
  /// **'读取失败: 文件编码不受支持，请使用UTF-8或Shift-JIS编码'**
  String get flowUnsupportedEncodingUseUTF8OrShift;

  /// No description provided for @flowCouldNotOpenTheFilePickerP0.
  ///
  /// In zh, this message translates to:
  /// **'无法打开文件选择器: {p0}'**
  String flowCouldNotOpenTheFilePickerP0(String p0);

  /// No description provided for @flowCoverArtSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选择曲绘'**
  String get flowCoverArtSelected;

  /// No description provided for @flowCoverArtSelectedUsingItsOriginalPath.
  ///
  /// In zh, this message translates to:
  /// **'已选择曲绘（使用原始路径）'**
  String get flowCoverArtSelectedUsingItsOriginalPath;

  /// No description provided for @flowCouldNotOpenTheImagePickerP0.
  ///
  /// In zh, this message translates to:
  /// **'无法打开图片选择器: {p0}'**
  String flowCouldNotOpenTheImagePickerP0(String p0);

  /// No description provided for @flowAudioSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选择音源'**
  String get flowAudioSelected;

  /// No description provided for @flowAudioSelectedUsingItsOriginalPath.
  ///
  /// In zh, this message translates to:
  /// **'已选择音源（使用原始路径）'**
  String get flowAudioSelectedUsingItsOriginalPath;

  /// No description provided for @flowCouldNotOpenTheAudioPickerP0.
  ///
  /// In zh, this message translates to:
  /// **'无法打开音频选择器: {p0}'**
  String flowCouldNotOpenTheAudioPickerP0(String p0);

  /// No description provided for @flowTheFileForP0IsMissingAnd.
  ///
  /// In zh, this message translates to:
  /// **'「{p0}」的文件已不存在，已从列表移除'**
  String flowTheFileForP0IsMissingAnd(String p0);

  /// No description provided for @flowCouldNotParseAgainP0.
  ///
  /// In zh, this message translates to:
  /// **'重新解析失败：{p0}'**
  String flowCouldNotParseAgainP0(String p0);

  /// No description provided for @flowDeleteThisRecord.
  ///
  /// In zh, this message translates to:
  /// **'删除这条记录'**
  String get flowDeleteThisRecord;

  /// No description provided for @flowRemoveP0FromRecentlyParsedChartsAnd.
  ///
  /// In zh, this message translates to:
  /// **'将从「最近解析」中移除「{p0}」，并删除它的存档文件。'**
  String flowRemoveP0FromRecentlyParsedChartsAnd(String p0);

  /// No description provided for @flowDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get flowDelete;

  /// No description provided for @flowCouldNotReadThisFileTryAnother.
  ///
  /// In zh, this message translates to:
  /// **'读不到这个文件的内容，请换一个来源重试'**
  String get flowCouldNotReadThisFileTryAnother;

  /// No description provided for @flowImportFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'导入失败：{p0}'**
  String flowImportFailedP0(String p0);

  /// No description provided for @flowNoMaidataTxtFoundThisIsNot.
  ///
  /// In zh, this message translates to:
  /// **'找不到 maidata.txt。请确认选择的是完整谱面包，解压检查文件是否缺失后再导入。'**
  String get flowNoMaidataTxtFoundThisIsNot;

  /// No description provided for @flowUnsupportedMaidataTxtEncodingUseAUTF.
  ///
  /// In zh, this message translates to:
  /// **'maidata.txt 编码不受支持，请使用 UTF-8 或 Shift-JIS 编码的谱面包'**
  String get flowUnsupportedMaidataTxtEncodingUseAUTF;

  /// No description provided for @flowImportedAllThreeFilesFromP0Found.
  ///
  /// In zh, this message translates to:
  /// **'已从 {p0} 导入三件套，解析到 {p1} 个难度'**
  String flowImportedAllThreeFilesFromP0Found(String p0, String p1);

  /// No description provided for @flowImportedMaidataP0DifficultiesNoP1In.
  ///
  /// In zh, this message translates to:
  /// **'已导入 maidata（{p0} 个难度）；包内没有{p1}，可手动补选'**
  String flowImportedMaidataP0DifficultiesNoP1In(String p0, String p1);

  /// No description provided for @flowRecentlyParsed.
  ///
  /// In zh, this message translates to:
  /// **'最近解析'**
  String get flowRecentlyParsed;

  /// No description provided for @flowTapToParseTheArchivedFilesAgain.
  ///
  /// In zh, this message translates to:
  /// **'点击即可按存档重新解析；长按可删除'**
  String get flowTapToParseTheArchivedFilesAgain;

  /// No description provided for @flowSelectAMaidataFileFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先选择maidata文件'**
  String get flowSelectAMaidataFileFirst;

  /// No description provided for @flowNoValidDifficultiesFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到有效难度'**
  String get flowNoValidDifficultiesFound;

  /// No description provided for @flowTurnOffToLoadTheChartWithout2.
  ///
  /// In zh, this message translates to:
  /// **'取消勾选可直接加载谱面，跳过音源加载'**
  String get flowTurnOffToLoadTheChartWithout2;

  /// No description provided for @flowSelectionCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清除选择'**
  String get flowSelectionCleared;

  /// No description provided for @flowCustomChart.
  ///
  /// In zh, this message translates to:
  /// **'上传自定义谱面'**
  String get flowCustomChart;

  /// No description provided for @flowImportAChartPackage.
  ///
  /// In zh, this message translates to:
  /// **'从谱面包导入'**
  String get flowImportAChartPackage;

  /// No description provided for @flowSelectAnAdxOrZipPackageTo.
  ///
  /// In zh, this message translates to:
  /// **'选择一个 .adx 或 .zip 谱面包，自动解出 maidata.txt / 曲绘 / 音源'**
  String get flowSelectAnAdxOrZipPackageTo;

  /// No description provided for @flowExtracting.
  ///
  /// In zh, this message translates to:
  /// **'正在解压...'**
  String get flowExtracting;

  /// No description provided for @flowSelectChartPackage.
  ///
  /// In zh, this message translates to:
  /// **'选择谱面包'**
  String get flowSelectChartPackage;

  /// No description provided for @flowOrSelectTheThreeFilesSeparately.
  ///
  /// In zh, this message translates to:
  /// **'或分别选择下面三个文件'**
  String get flowOrSelectTheThreeFilesSeparately;

  /// No description provided for @flowSelectMaidataTxt.
  ///
  /// In zh, this message translates to:
  /// **'选择maidata.txt'**
  String get flowSelectMaidataTxt;

  /// No description provided for @flowRequiredATextFileContainingChartData.
  ///
  /// In zh, this message translates to:
  /// **'必须选择，包含谱面数据的txt文件'**
  String get flowRequiredATextFileContainingChartData;

  /// No description provided for @flowSelectCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'选择曲绘图片'**
  String get flowSelectCoverArt;

  /// No description provided for @flowOptionalChartBackgroundImagePNGJPG.
  ///
  /// In zh, this message translates to:
  /// **'可选，谱面背景图片（png/jpg）'**
  String get flowOptionalChartBackgroundImagePNGJPG;

  /// No description provided for @flowSelectAudio.
  ///
  /// In zh, this message translates to:
  /// **'选择音源文件'**
  String get flowSelectAudio;

  /// No description provided for @flowOptionalChartMusicMP3WAVOGG.
  ///
  /// In zh, this message translates to:
  /// **'可选，谱面背景音乐（mp3/wav/ogg）'**
  String get flowOptionalChartMusicMP3WAVOGG;

  /// No description provided for @flowParsedDifficulties.
  ///
  /// In zh, this message translates to:
  /// **'解析到的难度:'**
  String get flowParsedDifficulties;

  /// No description provided for @flowStartPlayback.
  ///
  /// In zh, this message translates to:
  /// **'开始播放'**
  String get flowStartPlayback;

  /// No description provided for @flowInstructions.
  ///
  /// In zh, this message translates to:
  /// **'使用说明:'**
  String get flowInstructions;

  /// No description provided for @flowOption1SelectAnAdxOrZip.
  ///
  /// In zh, this message translates to:
  /// **'方式一：点「选择谱面包」直接选一个 .adx / .zip，三件套一次填好'**
  String get flowOption1SelectAnAdxOrZip;

  /// No description provided for @flowOption2TapARecentlyParsedEntry.
  ///
  /// In zh, this message translates to:
  /// **'方式二：点「最近解析」里的记录，一键重新解析之前用过的谱面包'**
  String get flowOption2TapARecentlyParsedEntry;

  /// No description provided for @flowOption3SelectMaidataTxtCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'方式三：分别选择 maidata.txt、曲绘、音源三个文件'**
  String get flowOption3SelectMaidataTxtCoverArt;

  /// No description provided for @flow1MaidataTxtIsRequiredTheOther.
  ///
  /// In zh, this message translates to:
  /// **'1. maidata.txt 为必选，其余两个可留空'**
  String get flow1MaidataTxtIsRequiredTheOther;

  /// No description provided for @flow2DifficultiesAreDetectedAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'2. 系统会自动解析谱面中的难度'**
  String get flow2DifficultiesAreDetectedAutomatically;

  /// No description provided for @flow3SelectADifficultyThenStartPlayback.
  ///
  /// In zh, this message translates to:
  /// **'3. 选择想要渲染的难度后即可开始播放'**
  String get flow3SelectADifficultyThenStartPlayback;

  /// No description provided for @flowSelectedP0.
  ///
  /// In zh, this message translates to:
  /// **'已选择: {p0}'**
  String flowSelectedP0(String p0);

  /// No description provided for @flowChooseAgain2.
  ///
  /// In zh, this message translates to:
  /// **'重新选择'**
  String get flowChooseAgain2;

  /// No description provided for @flowChooseFile.
  ///
  /// In zh, this message translates to:
  /// **'选择文件'**
  String get flowChooseFile;

  /// No description provided for @flowChooseWhereToSaveTheSong.
  ///
  /// In zh, this message translates to:
  /// **'选择歌曲保存位置'**
  String get flowChooseWhereToSaveTheSong;

  /// No description provided for @flowDownloaded.
  ///
  /// In zh, this message translates to:
  /// **'下载成功'**
  String get flowDownloaded;

  /// No description provided for @flowGoToCurrentSong.
  ///
  /// In zh, this message translates to:
  /// **'定位到正在播放'**
  String get flowGoToCurrentSong;

  /// No description provided for @flowRebuildLibrary.
  ///
  /// In zh, this message translates to:
  /// **'重建曲库'**
  String get flowRebuildLibrary;

  /// No description provided for @flowMusicPlayerSettings.
  ///
  /// In zh, this message translates to:
  /// **'随身听设置'**
  String get flowMusicPlayerSettings;

  /// No description provided for @flowShowFloatingPlayerAfterLeavingThisPage.
  ///
  /// In zh, this message translates to:
  /// **'退出随身听页面时显示悬浮球'**
  String get flowShowFloatingPlayerAfterLeavingThisPage;

  /// No description provided for @flowWhenOffLeavingTheMusicPlayerWill.
  ///
  /// In zh, this message translates to:
  /// **'关闭后，离开随身听页面也不会重新显示悬浮球'**
  String get flowWhenOffLeavingTheMusicPlayerWill;

  /// No description provided for @flowSearchTitleArtistGenreAliasBPMID.
  ///
  /// In zh, this message translates to:
  /// **'搜索曲名 / 艺术家 / 流派 / 别名 / BPM / id'**
  String get flowSearchTitleArtistGenreAliasBPMID;

  /// No description provided for @flowNowPlaying.
  ///
  /// In zh, this message translates to:
  /// **'正在播放'**
  String get flowNowPlaying;

  /// No description provided for @flowPaused.
  ///
  /// In zh, this message translates to:
  /// **'已暂停'**
  String get flowPaused;

  /// No description provided for @flowUnknownArtist.
  ///
  /// In zh, this message translates to:
  /// **'未知艺术家'**
  String get flowUnknownArtist;

  /// No description provided for @flowDownloadSong.
  ///
  /// In zh, this message translates to:
  /// **'下载歌曲'**
  String get flowDownloadSong;

  /// No description provided for @flowAddToPlayNext.
  ///
  /// In zh, this message translates to:
  /// **'加入下次想玩'**
  String get flowAddToPlayNext;

  /// No description provided for @flowAddedToPlayNext.
  ///
  /// In zh, this message translates to:
  /// **'已加入下次想玩'**
  String get flowAddedToPlayNext;

  /// No description provided for @flowPlayMusic.
  ///
  /// In zh, this message translates to:
  /// **'播放音乐'**
  String get flowPlayMusic;

  /// No description provided for @flowNothingPlayingYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有在放的音乐'**
  String get flowNothingPlayingYet;

  /// No description provided for @flowPreparingAudio.
  ///
  /// In zh, this message translates to:
  /// **'正在准备音源…'**
  String get flowPreparingAudio;

  /// No description provided for @flowPrevious2.
  ///
  /// In zh, this message translates to:
  /// **'上一首'**
  String get flowPrevious2;

  /// No description provided for @flowNext2.
  ///
  /// In zh, this message translates to:
  /// **'下一首'**
  String get flowNext2;

  /// No description provided for @flowChooseSortOrder.
  ///
  /// In zh, this message translates to:
  /// **'选择排序方式'**
  String get flowChooseSortOrder;

  /// No description provided for @flowDXScoreRate.
  ///
  /// In zh, this message translates to:
  /// **'DX分数达成率'**
  String get flowDXScoreRate;

  /// No description provided for @flowAchievementFilter.
  ///
  /// In zh, this message translates to:
  /// **'达成率筛选'**
  String get flowAchievementFilter;

  /// No description provided for @flowComboSyncFilter.
  ///
  /// In zh, this message translates to:
  /// **'连击/同步筛选'**
  String get flowComboSyncFilter;

  /// No description provided for @flowAnyOptionWithinAGroupMatchesWhen.
  ///
  /// In zh, this message translates to:
  /// **'同组内满足任意一项，连击和同步都选时需同时满足'**
  String get flowAnyOptionWithinAGroupMatchesWhen;

  /// No description provided for @flowCloseSearch.
  ///
  /// In zh, this message translates to:
  /// **'关闭搜索'**
  String get flowCloseSearch;

  /// No description provided for @flowSearchSongTitleOrConstant.
  ///
  /// In zh, this message translates to:
  /// **'搜索曲名或定数'**
  String get flowSearchSongTitleOrConstant;

  /// No description provided for @flowNoCachedDataFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到缓存数据'**
  String get flowNoCachedDataFound;

  /// No description provided for @flowTapASegmentOrStatisticToFilter.
  ///
  /// In zh, this message translates to:
  /// **'点色块或统计项筛选 · 共 '**
  String get flowTapASegmentOrStatisticToFilter;

  /// No description provided for @flowEntries.
  ///
  /// In zh, this message translates to:
  /// **' 条'**
  String get flowEntries;

  /// No description provided for @flowFilteredByP0TapAgainToClear.
  ///
  /// In zh, this message translates to:
  /// **'已筛选 {p0} · 再点取消'**
  String flowFilteredByP0TapAgainToClear(String p0);

  /// No description provided for @flowP0P1EntriesTapToFilter.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1} 条，点按筛选'**
  String flowP0P1EntriesTapToFilter(String p0, String p1);

  /// No description provided for @flowComboSync.
  ///
  /// In zh, this message translates to:
  /// **'连击/同步'**
  String get flowComboSync;

  /// No description provided for @flowPerPage.
  ///
  /// In zh, this message translates to:
  /// **'每页显示'**
  String get flowPerPage;

  /// No description provided for @flowP0Entries.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 条'**
  String flowP0Entries(String p0);

  /// No description provided for @flowList.
  ///
  /// In zh, this message translates to:
  /// **'列表'**
  String get flowList;

  /// No description provided for @flowUnknownSong.
  ///
  /// In zh, this message translates to:
  /// **'未知歌曲'**
  String get flowUnknownSong;

  /// No description provided for @flowSelectMultipleAnySelectedOptionMatches.
  ///
  /// In zh, this message translates to:
  /// **'可多选，满足任意一项即可'**
  String get flowSelectMultipleAnySelectedOptionMatches;

  /// No description provided for @flowClearP0.
  ///
  /// In zh, this message translates to:
  /// **'清除{p0}'**
  String flowClearP0(String p0);

  /// No description provided for @flowQuickOptions.
  ///
  /// In zh, this message translates to:
  /// **'快捷选项'**
  String get flowQuickOptions;

  /// No description provided for @flowCustomRange.
  ///
  /// In zh, this message translates to:
  /// **'自定义范围'**
  String get flowCustomRange;

  /// No description provided for @flowExportAsImage.
  ///
  /// In zh, this message translates to:
  /// **'导出为图片'**
  String get flowExportAsImage;

  /// No description provided for @flowSelectCategory.
  ///
  /// In zh, this message translates to:
  /// **'选择种类'**
  String get flowSelectCategory;

  /// No description provided for @flowLevel.
  ///
  /// In zh, this message translates to:
  /// **'等级'**
  String get flowLevel;

  /// No description provided for @flowNoChartDesignerDataFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到谱师数据'**
  String get flowNoChartDesignerDataFound;

  /// No description provided for @flowSelectVersion.
  ///
  /// In zh, this message translates to:
  /// **'选择版本'**
  String get flowSelectVersion;

  /// No description provided for @flowNoComposerDataFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到曲师数据'**
  String get flowNoComposerDataFound;

  /// No description provided for @flowNoGenreDataFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到流派数据'**
  String get flowNoGenreDataFound;

  /// No description provided for @flowSelectGenre.
  ///
  /// In zh, this message translates to:
  /// **'选择流派'**
  String get flowSelectGenre;

  /// No description provided for @flowP0P1Songs2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} ({p1}首)'**
  String flowP0P1Songs2(String p0, String p1);

  /// No description provided for @flowSelectLevel.
  ///
  /// In zh, this message translates to:
  /// **'选择等级'**
  String get flowSelectLevel;

  /// No description provided for @flowNoCompletedSongsYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无已完成歌曲'**
  String get flowNoCompletedSongsYet;

  /// No description provided for @flowNoIncompleteSongs.
  ///
  /// In zh, this message translates to:
  /// **'暂无未完成歌曲'**
  String get flowNoIncompleteSongs;

  /// No description provided for @flowStoragePermissionIsRequiredToExportImages.
  ///
  /// In zh, this message translates to:
  /// **'需要存储权限才能导出图片到相册，请在设置中开启权限'**
  String get flowStoragePermissionIsRequiredToExportImages;

  /// No description provided for @flowPersonalizedScores.
  ///
  /// In zh, this message translates to:
  /// **'个性化成绩'**
  String get flowPersonalizedScores;

  /// No description provided for @flowExportFailedP02.
  ///
  /// In zh, this message translates to:
  /// **'导出失败：{p0}'**
  String flowExportFailedP02(String p0);

  /// No description provided for @flowCouldNotOpenTheAuthorizationPageLink.
  ///
  /// In zh, this message translates to:
  /// **'无法打开授权页，链接已复制到剪贴板'**
  String get flowCouldNotOpenTheAuthorizationPageLink;

  /// No description provided for @flowFetchingFriendDataAndComparing.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取好友数据并对比…'**
  String get flowFetchingFriendDataAndComparing;

  /// No description provided for @flowCompareMyP0ScoresWithMyFriend.
  ///
  /// In zh, this message translates to:
  /// **'用我的{p0}成绩，对比好友在这里的成绩'**
  String flowCompareMyP0ScoresWithMyFriend(String p0);

  /// No description provided for @flowEnterYourFriendSP0.
  ///
  /// In zh, this message translates to:
  /// **'输入好友的{p0}'**
  String flowEnterYourFriendSP0(String p0);

  /// No description provided for @flowCompare.
  ///
  /// In zh, this message translates to:
  /// **'开始对比'**
  String get flowCompare;

  /// No description provided for @flowCompareWithAFriend.
  ///
  /// In zh, this message translates to:
  /// **'和好友比比看'**
  String get flowCompareWithAFriend;

  /// No description provided for @flowEnterYourFriendSP0ToCompare.
  ///
  /// In zh, this message translates to:
  /// **'输入好友的{p0}开始对比\n好友需要在{p1}有数据'**
  String flowEnterYourFriendSP0ToCompare(String p0, String p1);

  /// No description provided for @flowClearHistory.
  ///
  /// In zh, this message translates to:
  /// **'清空历史'**
  String get flowClearHistory;

  /// No description provided for @flowClearAllHistory.
  ///
  /// In zh, this message translates to:
  /// **'确定要清空全部历史记录吗？'**
  String get flowClearAllHistory;

  /// No description provided for @flowPastComparisons.
  ///
  /// In zh, this message translates to:
  /// **'历史对比'**
  String get flowPastComparisons;

  /// No description provided for @flowP0P1P2SongsInCommon.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · {p1} · 共同 {p2} 首'**
  String flowP0P1P2SongsInCommon(String p0, String p1, String p2);

  /// No description provided for @flowPrivate.
  ///
  /// In zh, this message translates to:
  /// **'未公开'**
  String get flowPrivate;

  /// No description provided for @flowSameScore.
  ///
  /// In zh, this message translates to:
  /// **'同分'**
  String get flowSameScore;

  /// No description provided for @flowMyCharts.
  ///
  /// In zh, this message translates to:
  /// **'我的谱面'**
  String get flowMyCharts;

  /// No description provided for @flowFriendSCharts.
  ///
  /// In zh, this message translates to:
  /// **'好友谱面'**
  String get flowFriendSCharts;

  /// No description provided for @flowSharedCharts.
  ///
  /// In zh, this message translates to:
  /// **'共同谱面'**
  String get flowSharedCharts;

  /// No description provided for @flowAllDifficulties.
  ///
  /// In zh, this message translates to:
  /// **'全部难度'**
  String get flowAllDifficulties;

  /// No description provided for @flowConstantHighToLowShowingP0P1.
  ///
  /// In zh, this message translates to:
  /// **'按定数从高到低 · 显示 {p0} / {p1}'**
  String flowConstantHighToLowShowingP0P1(String p0, String p1);

  /// No description provided for @flowNoMatchingCharts.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的谱面'**
  String get flowNoMatchingCharts;

  /// No description provided for @flowLoadMoreP0P1.
  ///
  /// In zh, this message translates to:
  /// **'加载更多（{p0} / {p1}）'**
  String flowLoadMoreP0P1(String p0, String p1);

  /// No description provided for @flowTie.
  ///
  /// In zh, this message translates to:
  /// **'平局'**
  String get flowTie;

  /// No description provided for @flowSelectFirstCharacter.
  ///
  /// In zh, this message translates to:
  /// **'选择首字'**
  String get flowSelectFirstCharacter;

  /// No description provided for @flowP0SongsExcludedFromPlateProgress.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 首，不计入牌子进度'**
  String flowP0SongsExcludedFromPlateProgress(String p0);

  /// No description provided for @flowP0P1P2Statistics.
  ///
  /// In zh, this message translates to:
  /// **'{p0}{p1}({p2})统计'**
  String flowP0P1P2Statistics(String p0, String p1, String p2);

  /// No description provided for @flowRecommendationSettings.
  ///
  /// In zh, this message translates to:
  /// **'推荐参数'**
  String get flowRecommendationSettings;

  /// No description provided for @flowConstantsP0P1P2Results.
  ///
  /// In zh, this message translates to:
  /// **'定数范围 {p0} ~ {p1} · 共 {p2} 条结果'**
  String flowConstantsP0P1P2Results(String p0, String p1, String p2);

  /// No description provided for @flowTargetRating.
  ///
  /// In zh, this message translates to:
  /// **'目标 Rating'**
  String get flowTargetRating;

  /// No description provided for @flowRecommend.
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get flowRecommend;

  /// No description provided for @flowLoadingRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'正在加载推荐结果...'**
  String get flowLoadingRecommendations;

  /// No description provided for @flowNoRecommendationsCheckTheRatingYouEntered.
  ///
  /// In zh, this message translates to:
  /// **'暂无推荐结果，请检查Rating输入是否正确'**
  String get flowNoRecommendationsCheckTheRatingYouEntered;

  /// No description provided for @flowCouldNotSaveHistoryP0.
  ///
  /// In zh, this message translates to:
  /// **'保存历史失败：{p0}'**
  String flowCouldNotSaveHistoryP0(String p0);

  /// No description provided for @flowCouldNotDeleteDataPointP0.
  ///
  /// In zh, this message translates to:
  /// **'删除记录点失败：{p0}'**
  String flowCouldNotDeleteDataPointP0(String p0);

  /// No description provided for @flowLinkYourQQThroughSyncScoresTo.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 尚未绑定，请先在「我的 → 账号与授权 → 绑定与授权管理」通过 AWMC 论坛完成授权绑定'**
  String get flowLinkYourQQThroughSyncScoresTo;

  /// No description provided for @flowNoRatingRecordsForQQP0On.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 上 QQ {p0} 近 90 天没有任何 Rating 记录'**
  String flowNoRatingRecordsForQQP0On(String p0);

  /// No description provided for @flowSyncedRatingHistoryFromAWMCNETAdded.
  ///
  /// In zh, this message translates to:
  /// **'已从 AWMC NET 同步 Rating 趋势，新增 {p0} 条'**
  String flowSyncedRatingHistoryFromAWMCNETAdded(String p0);

  /// No description provided for @flowNoNewAWMCNETPointsP0Already.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 没有新数据点（{p0} 条都已记录过）'**
  String flowNoNewAWMCNETPointsP0Already(String p0);

  /// No description provided for @flowSyncRatingHistoryFromAWMCNET.
  ///
  /// In zh, this message translates to:
  /// **'从 AWMC NET 同步 Rating 趋势'**
  String get flowSyncRatingHistoryFromAWMCNET;

  /// No description provided for @flowAddHistoryRecord.
  ///
  /// In zh, this message translates to:
  /// **'添加历史记录'**
  String get flowAddHistoryRecord;

  /// No description provided for @flowCurrentSourceP0.
  ///
  /// In zh, this message translates to:
  /// **'当前数据源：{p0}'**
  String flowCurrentSourceP0(String p0);

  /// No description provided for @flowBaselinesForP0ChartsP1ScoreChanges.
  ///
  /// In zh, this message translates to:
  /// **'已记录 {p0} 张谱面的成绩基线 · {p1} 次成绩变化（曲目详情页里，单谱的达成率 / DX分数曲线就画在这些变化上）'**
  String flowBaselinesForP0ChartsP1ScoreChanges(String p0, String p1);

  /// No description provided for @flowDivingFishLXNSAWMCNETHistoryIs.
  ///
  /// In zh, this message translates to:
  /// **'水鱼 / 落雪 / AWMC NET 按账号分别记录历史。{p0}（AWMC NET 数据源下可点右上角「云同步」按钮回填历史趋势）'**
  String flowDivingFishLXNSAWMCNETHistoryIs(String p0);

  /// No description provided for @flowDivingFishLXNSAWMCNETHistoryIs2.
  ///
  /// In zh, this message translates to:
  /// **'水鱼 / 落雪 / AWMC NET 按账号分别记录历史。{p0}（历史只能从现在开始攒：水鱼与落雪都不提供历史成绩接口）'**
  String flowDivingFishLXNSAWMCNETHistoryIs2(String p0);

  /// No description provided for @flowHighest.
  ///
  /// In zh, this message translates to:
  /// **'最高'**
  String get flowHighest;

  /// No description provided for @flowDataPoints.
  ///
  /// In zh, this message translates to:
  /// **'记录点'**
  String get flowDataPoints;

  /// No description provided for @flowP0EntriesShowingTheLatest30.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 条，显示最近 30 条'**
  String flowP0EntriesShowingTheLatest30(String p0);

  /// No description provided for @flowNoHistoryYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有历史数据'**
  String get flowNoHistoryYet;

  /// No description provided for @flowEachDataRefreshRecordsAPointAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'每次「拉取成绩并更新数据」都会顺手记一笔，不需要额外操作。\n时间精确到秒；同一秒重复刷新会更新该点，不同时间的变化会分别保留。'**
  String get flowEachDataRefreshRecordsAPointAutomatically;

  /// No description provided for @flowAddRatingHistory.
  ///
  /// In zh, this message translates to:
  /// **'添加 Rating 历史'**
  String get flowAddRatingHistory;

  /// No description provided for @flowCurrentTheoreticalRating.
  ///
  /// In zh, this message translates to:
  /// **'当前理论 Rating'**
  String get flowCurrentTheoreticalRating;

  /// No description provided for @flowBest35Optional.
  ///
  /// In zh, this message translates to:
  /// **'Best35（可选）'**
  String get flowBest35Optional;

  /// No description provided for @flowCurrentTheoreticalB35.
  ///
  /// In zh, this message translates to:
  /// **'当前理论 B35'**
  String get flowCurrentTheoreticalB35;

  /// No description provided for @flowBest15Optional.
  ///
  /// In zh, this message translates to:
  /// **'Best15（可选）'**
  String get flowBest15Optional;

  /// No description provided for @flowCurrentTheoreticalB15.
  ///
  /// In zh, this message translates to:
  /// **'当前理论 B15'**
  String get flowCurrentTheoreticalB15;

  /// No description provided for @flowAboutScoreImprovementHistory.
  ///
  /// In zh, this message translates to:
  /// **'关于成绩提升历史'**
  String get flowAboutScoreImprovementHistory;

  /// No description provided for @flowLocalScoreHistoryForThisAccount.
  ///
  /// In zh, this message translates to:
  /// **'当前账号的本地成绩历史'**
  String get flowLocalScoreHistoryForThisAccount;

  /// No description provided for @flowRecordingStartsAfterADataRefreshThe.
  ///
  /// In zh, this message translates to:
  /// **'刷新数据后开始记录；首次无旧成绩时仅建立基线。'**
  String get flowRecordingStartsAfterADataRefreshThe;

  /// No description provided for @flowRecordedSinceP0SameDayChangesTo.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 起记录 · 同日同谱面自动合并'**
  String flowRecordedSinceP0SameDayChangesTo(String p0);

  /// No description provided for @flowCharts.
  ///
  /// In zh, this message translates to:
  /// **'谱面'**
  String get flowCharts;

  /// No description provided for @flowImprovement.
  ///
  /// In zh, this message translates to:
  /// **'提升'**
  String get flowImprovement;

  /// No description provided for @flowChanges.
  ///
  /// In zh, this message translates to:
  /// **'变化次数'**
  String get flowChanges;

  /// No description provided for @flowRecordingRules.
  ///
  /// In zh, this message translates to:
  /// **'记录规则'**
  String get flowRecordingRules;

  /// No description provided for @flowLoadMoreFromThisDayP0Charts.
  ///
  /// In zh, this message translates to:
  /// **'加载当天更多记录（剩余 {p0} 张）'**
  String flowLoadMoreFromThisDayP0Charts(String p0);

  /// No description provided for @flowNoRatingsYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无评分记录'**
  String get flowNoRatingsYet;

  /// No description provided for @flowNoCommentsYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无评论'**
  String get flowNoCommentsYet;

  /// No description provided for @flowNoBest50DataYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无Best50数据'**
  String get flowNoBest50DataYet;

  /// No description provided for @flowReturnHomeAndTapRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'请返回首页点击“拉取成绩并更新数据”按钮获取'**
  String get flowReturnHomeAndTapRefreshData;

  /// No description provided for @flowTheoreticalRatingBest50.
  ///
  /// In zh, this message translates to:
  /// **'理论Rating Best50'**
  String get flowTheoreticalRatingBest50;

  /// No description provided for @flowSaveCurrentRecord.
  ///
  /// In zh, this message translates to:
  /// **'保存当前记录'**
  String get flowSaveCurrentRecord;

  /// No description provided for @flowHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史记录'**
  String get flowHistory;

  /// No description provided for @flowAccountDataChangedReopenBest50BeforeSaving.
  ///
  /// In zh, this message translates to:
  /// **'账号数据已更新，请重新打开 Best50 后保存'**
  String get flowAccountDataChangedReopenBest50BeforeSaving;

  /// No description provided for @flowBest50RecordSavedP0.
  ///
  /// In zh, this message translates to:
  /// **'Best50 记录已保存 ({p0})'**
  String flowBest50RecordSavedP0(String p0);

  /// No description provided for @flowBest50History.
  ///
  /// In zh, this message translates to:
  /// **'Best50 历史记录'**
  String get flowBest50History;

  /// No description provided for @flowNoSavedRecordsTapSaveCurrentRecord.
  ///
  /// In zh, this message translates to:
  /// **'暂无保存的记录，点击\"保存当前记录\"按钮保存'**
  String get flowNoSavedRecordsTapSaveCurrentRecord;

  /// No description provided for @flowTheoreticalRatingAverageP0.
  ///
  /// In zh, this message translates to:
  /// **'理论 Rating（平均 {p0}）'**
  String flowTheoreticalRatingAverageP0(String p0);

  /// No description provided for @flowCurrentRatingAverageP0.
  ///
  /// In zh, this message translates to:
  /// **'当前 Rating（平均 {p0}）'**
  String flowCurrentRatingAverageP0(String p0);

  /// No description provided for @flowTheoretical.
  ///
  /// In zh, this message translates to:
  /// **'理论值'**
  String get flowTheoretical;

  /// No description provided for @flowAverageAchievementDXScoreRate.
  ///
  /// In zh, this message translates to:
  /// **'平均达成率 / DX 分数达成率'**
  String get flowAverageAchievementDXScoreRate;

  /// No description provided for @flowTagStatistics.
  ///
  /// In zh, this message translates to:
  /// **'标签统计'**
  String get flowTagStatistics;

  /// No description provided for @flowTheoreticalBest50.
  ///
  /// In zh, this message translates to:
  /// **'理论 Best50'**
  String get flowTheoreticalBest50;

  /// No description provided for @flowCalculatingFittedBest50.
  ///
  /// In zh, this message translates to:
  /// **'正在计算拟合Best50...'**
  String get flowCalculatingFittedBest50;

  /// No description provided for @flowNoFittedBest50DataYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无拟合Best50数据'**
  String get flowNoFittedBest50DataYet;

  /// No description provided for @flowFittedTotalRatingDifferenceFromBest50Average.
  ///
  /// In zh, this message translates to:
  /// **'拟合总 Rating · 较 Best50（平均 {p0}）'**
  String flowFittedTotalRatingDifferenceFromBest50Average(String p0);

  /// No description provided for @flowModeP0.
  ///
  /// In zh, this message translates to:
  /// **'模式 {p0}'**
  String flowModeP0(String p0);

  /// No description provided for @flowNoDataToExport.
  ///
  /// In zh, this message translates to:
  /// **'没有数据可导出'**
  String get flowNoDataToExport;

  /// No description provided for @flowCategoryChartDesigner50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 谱师50 - {p0}'**
  String flowCategoryChartDesigner50P0(String p0);

  /// No description provided for @flowCategoryVersion50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 版本50 - {p0}'**
  String flowCategoryVersion50P0(String p0);

  /// No description provided for @flowCategoryGenre50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 流派50 - {p0}'**
  String flowCategoryGenre50P0(String p0);

  /// No description provided for @flowCategoryStar50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 星数50 - {p0}'**
  String flowCategoryStar50P0(String p0);

  /// No description provided for @flowCategoryTag50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 标签50 - {p0}'**
  String flowCategoryTag50P0(String p0);

  /// No description provided for @flowCategoryRandom50.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 随机50'**
  String get flowCategoryRandom50;

  /// No description provided for @flowCategoryOverreach50.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 越级50'**
  String get flowCategoryOverreach50;

  /// No description provided for @flowCategoryDifficulty50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 难度50 - {p0}'**
  String flowCategoryDifficulty50P0(String p0);

  /// No description provided for @flowCategoryBestP0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: Best {p0}'**
  String flowCategoryBestP0(String p0);

  /// No description provided for @flowCategoryP0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: {p0}'**
  String flowCategoryP0(String p0);

  /// No description provided for @flowChooseCategory.
  ///
  /// In zh, this message translates to:
  /// **'选择类型'**
  String get flowChooseCategory;

  /// No description provided for @flowNoVersionDataFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到版本数据'**
  String get flowNoVersionDataFound;

  /// No description provided for @flowSelectStars.
  ///
  /// In zh, this message translates to:
  /// **'选择星数'**
  String get flowSelectStars;

  /// No description provided for @flowGenerateBestN.
  ///
  /// In zh, this message translates to:
  /// **'生成 Best N'**
  String get flowGenerateBestN;

  /// No description provided for @flowEnterAnIntegerOf1OrMore.
  ///
  /// In zh, this message translates to:
  /// **'请输入 ≥ 1 的整数'**
  String get flowEnterAnIntegerOf1OrMore;

  /// No description provided for @flowNoTagDataFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到标签数据'**
  String get flowNoTagDataFound;

  /// No description provided for @flowSelectTag.
  ///
  /// In zh, this message translates to:
  /// **'选择标签'**
  String get flowSelectTag;

  /// No description provided for @flowNoMatchingChartDesigners.
  ///
  /// In zh, this message translates to:
  /// **'没有找到符合条件的谱师数据'**
  String get flowNoMatchingChartDesigners;

  /// No description provided for @flowP0P1Charts.
  ///
  /// In zh, this message translates to:
  /// **'{p0} ({p1}谱面)'**
  String flowP0P1Charts(String p0, String p1);

  /// No description provided for @flowTotalCharts.
  ///
  /// In zh, this message translates to:
  /// **'总谱面数'**
  String get flowTotalCharts;

  /// No description provided for @flowAverageRA.
  ///
  /// In zh, this message translates to:
  /// **'平均RA值'**
  String get flowAverageRA;

  /// No description provided for @flowInclusionMode.
  ///
  /// In zh, this message translates to:
  /// **'包含关系模式'**
  String get flowInclusionMode;

  /// No description provided for @flowDrawAgain.
  ///
  /// In zh, this message translates to:
  /// **'再抽一次'**
  String get flowDrawAgain;

  /// No description provided for @flowNoChartDesigner50DataForP0.
  ///
  /// In zh, this message translates to:
  /// **'暂无谱师50 - {p0} 数据'**
  String flowNoChartDesigner50DataForP0(String p0);

  /// No description provided for @flowNoVersion50DataForP0.
  ///
  /// In zh, this message translates to:
  /// **'暂无版本50 - {p0} 数据'**
  String flowNoVersion50DataForP0(String p0);

  /// No description provided for @flowNoGenre50DataForP0.
  ///
  /// In zh, this message translates to:
  /// **'暂无流派50 - {p0} 数据'**
  String flowNoGenre50DataForP0(String p0);

  /// No description provided for @flowNoStar50DataForP0.
  ///
  /// In zh, this message translates to:
  /// **'暂无星数50 - {p0} 数据'**
  String flowNoStar50DataForP0(String p0);

  /// No description provided for @flowNoP0DataYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无{p0}数据'**
  String flowNoP0DataYet(String p0);

  /// No description provided for @flowRefreshArcadePlayCountsFromMeBefore.
  ///
  /// In zh, this message translates to:
  /// **'请先在「我的」页「同步曲目游玩次数」，再查看 PC50'**
  String get flowRefreshArcadePlayCountsFromMeBefore;

  /// No description provided for @flowSelectTagP0.
  ///
  /// In zh, this message translates to:
  /// **'选择标签: {p0}'**
  String flowSelectTagP0(String p0);

  /// No description provided for @flowCalculatingPersonalizedFittedBest50.
  ///
  /// In zh, this message translates to:
  /// **'正在计算个性化拟合Best50...'**
  String get flowCalculatingPersonalizedFittedBest50;

  /// No description provided for @flowSelectATagFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先选择一个标签'**
  String get flowSelectATagFirst;

  /// No description provided for @flowSelectATagToShowYourTop.
  ///
  /// In zh, this message translates to:
  /// **'选择标签后，将显示包含该标签且有游玩记录\n在拟合定数下RA前50的谱面'**
  String get flowSelectATagToShowYourTop;

  /// No description provided for @flowNoFittedBest50DataForTagP0.
  ///
  /// In zh, this message translates to:
  /// **'暂无标签\"{p0}\"的拟合Best50数据'**
  String flowNoFittedBest50DataForTagP0(String p0);

  /// No description provided for @flowNoMatchingPlayRecordsMayExistTry.
  ///
  /// In zh, this message translates to:
  /// **'该标签可能没有对应的游玩记录\n可尝试更换其他标签'**
  String get flowNoMatchingPlayRecordsMayExistTry;

  /// No description provided for @flowChangeTag.
  ///
  /// In zh, this message translates to:
  /// **'更换标签'**
  String get flowChangeTag;

  /// No description provided for @flowFittedTotalRatingDifferenceFromThisTag.
  ///
  /// In zh, this message translates to:
  /// **'拟合总 Rating · 较该标签 Best50（平均 {p0}）'**
  String flowFittedTotalRatingDifferenceFromThisTag(String p0);

  /// No description provided for @flowNoCachedPlayData.
  ///
  /// In zh, this message translates to:
  /// **'暂无游玩数据缓存'**
  String get flowNoCachedPlayData;

  /// No description provided for @flowIdealRatingRaiseNonSSSScoresTo.
  ///
  /// In zh, this message translates to:
  /// **'理想 Rating · 非 SSS+ 成绩升到上一档的下限'**
  String get flowIdealRatingRaiseNonSSSScoresTo;

  /// No description provided for @flowOriginalRating.
  ///
  /// In zh, this message translates to:
  /// **'原 Rating'**
  String get flowOriginalRating;

  /// No description provided for @flowNewEntries.
  ///
  /// In zh, this message translates to:
  /// **'新进榜'**
  String get flowNewEntries;

  /// No description provided for @flowNewEntriesThisTimeP0Songs.
  ///
  /// In zh, this message translates to:
  /// **'本次新进榜（{p0} 首）'**
  String flowNewEntriesThisTimeP0Songs(String p0);

  /// No description provided for @flowNoNewEntriesTheSameChartsRemain.
  ///
  /// In zh, this message translates to:
  /// **'无新歌进榜（升档后榜单成员不变）'**
  String get flowNoNewEntriesTheSameChartsRemain;

  /// No description provided for @flowConstantP0RAP1P2.
  ///
  /// In zh, this message translates to:
  /// **'定数 {p0} · RA {p1} → {p2}'**
  String flowConstantP0RAP1P2(String p0, String p1, String p2);

  /// No description provided for @flowNoData2.
  ///
  /// In zh, this message translates to:
  /// **'无数据'**
  String get flowNoData2;

  /// No description provided for @flowSlotP0.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 格'**
  String flowSlotP0(String p0);

  /// No description provided for @flowNotSelected.
  ///
  /// In zh, this message translates to:
  /// **'未选择'**
  String get flowNotSelected;

  /// No description provided for @flowP0P1ConstantP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · {p1} · 定数 {p2}'**
  String flowP0P1ConstantP2(String p0, String p1, String p2);

  /// No description provided for @flowSelectASongFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先选择歌曲'**
  String get flowSelectASongFirst;

  /// No description provided for @flowInvalidAchievementExceedsP0.
  ///
  /// In zh, this message translates to:
  /// **'非法数据：达成率超过 {p0}%'**
  String flowInvalidAchievementExceedsP0(String p0);

  /// No description provided for @flowInvalidDXScoreExceedsTheChartMaximum.
  ///
  /// In zh, this message translates to:
  /// **'非法数据：DX 分数超过谱面上限 {p0}'**
  String flowInvalidDXScoreExceedsTheChartMaximum(String p0);

  /// No description provided for @flowClearThisCard.
  ///
  /// In zh, this message translates to:
  /// **'清空本卡'**
  String get flowClearThisCard;

  /// No description provided for @flowNoCardsFilledInYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有填写任何卡片'**
  String get flowNoCardsFilledInYet;

  /// No description provided for @flowByP0.
  ///
  /// In zh, this message translates to:
  /// **'按{p0}'**
  String flowByP0(String p0);

  /// No description provided for @flowClearAll.
  ///
  /// In zh, this message translates to:
  /// **'清空全部'**
  String get flowClearAll;

  /// No description provided for @flowClearAll50SlotsThisCannotBe.
  ///
  /// In zh, this message translates to:
  /// **'确定要清空全部 50 个卡位吗？此操作不可撤销。'**
  String get flowClearAll50SlotsThisCannotBe;

  /// No description provided for @flowCustomBest50TotalRA.
  ///
  /// In zh, this message translates to:
  /// **'自定义 Best50 总 RA'**
  String get flowCustomBest50TotalRA;

  /// No description provided for @flowCurrentOrderP0ClearedWhenCardsChange.
  ///
  /// In zh, this message translates to:
  /// **'当前排序：{p0}（卡片变动后自动清除）'**
  String flowCurrentOrderP0ClearedWhenCardsChange(String p0);

  /// No description provided for @flowAutoSort.
  ///
  /// In zh, this message translates to:
  /// **'一键排序'**
  String get flowAutoSort;

  /// No description provided for @flowTapToFillIn.
  ///
  /// In zh, this message translates to:
  /// **'点击填写'**
  String get flowTapToFillIn;

  /// No description provided for @flowP0Passed.
  ///
  /// In zh, this message translates to:
  /// **'/ {p0} 已合格'**
  String flowP0Passed(String p0);

  /// No description provided for @flowRedPassP0.
  ///
  /// In zh, this message translates to:
  /// **'赤合格 {p0}'**
  String flowRedPassP0(String p0);

  /// No description provided for @flowFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'不合格 {p0}'**
  String flowFailedP0(String p0);

  /// No description provided for @flowDanCourseSongs.
  ///
  /// In zh, this message translates to:
  /// **'段位曲目'**
  String get flowDanCourseSongs;

  /// No description provided for @flowDanCertification.
  ///
  /// In zh, this message translates to:
  /// **'段位认定'**
  String get flowDanCertification;

  /// No description provided for @flowMyChallenges.
  ///
  /// In zh, this message translates to:
  /// **'我的挑战'**
  String get flowMyChallenges;

  /// No description provided for @flowEstimatedResult.
  ///
  /// In zh, this message translates to:
  /// **'预计结果'**
  String get flowEstimatedResult;

  /// No description provided for @flowFailed2.
  ///
  /// In zh, this message translates to:
  /// **'不合格'**
  String get flowFailed2;

  /// No description provided for @flowPassed.
  ///
  /// In zh, this message translates to:
  /// **'合格'**
  String get flowPassed;

  /// No description provided for @flowTotalAchievement.
  ///
  /// In zh, this message translates to:
  /// **'总达成率'**
  String get flowTotalAchievement;

  /// No description provided for @flowRemainingLife.
  ///
  /// In zh, this message translates to:
  /// **'剩余血量'**
  String get flowRemainingLife;

  /// No description provided for @flowSongP02.
  ///
  /// In zh, this message translates to:
  /// **'曲目 {p0}'**
  String flowSongP02(String p0);

  /// No description provided for @flowEstimatedMinimumLifeLoss.
  ///
  /// In zh, this message translates to:
  /// **'预计最低扣血'**
  String get flowEstimatedMinimumLifeLoss;

  /// No description provided for @flowLifeSettings.
  ///
  /// In zh, this message translates to:
  /// **'血量设置'**
  String get flowLifeSettings;

  /// No description provided for @flowStartingLife.
  ///
  /// In zh, this message translates to:
  /// **'初始血量'**
  String get flowStartingLife;

  /// No description provided for @flowClearRecovery.
  ///
  /// In zh, this message translates to:
  /// **'通关回复'**
  String get flowClearRecovery;

  /// No description provided for @flowNoDanDataFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到段位数据'**
  String get flowNoDanDataFound;

  /// No description provided for @flowYouAreOutsideTheTop100.
  ///
  /// In zh, this message translates to:
  /// **'抱歉，您不在前100名内'**
  String get flowYouAreOutsideTheTop100;

  /// No description provided for @flowP0Entries2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}条'**
  String flowP0Entries2(String p0);

  /// No description provided for @flowNoRankingDataYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无排行数据'**
  String get flowNoRankingDataYet;

  /// No description provided for @flowRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get flowRefresh;

  /// No description provided for @flowGoToMyRank.
  ///
  /// In zh, this message translates to:
  /// **'跳转到我的排名'**
  String get flowGoToMyRank;

  /// No description provided for @flowDifferenceFromBest50P0P1.
  ///
  /// In zh, this message translates to:
  /// **'与Best50差值 {p0}{p1}'**
  String flowDifferenceFromBest50P0P1(String p0, String p1);

  /// No description provided for @flowModeP02.
  ///
  /// In zh, this message translates to:
  /// **'模式{p0}'**
  String flowModeP02(String p0);

  /// No description provided for @flowDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'免责声明'**
  String get flowDisclaimer;

  /// No description provided for @flowThisLeaderboardIsForReferenceAndEntertainment.
  ///
  /// In zh, this message translates to:
  /// **'本排行榜数据仅供参考和娱乐使用，不代表任何官方立场或权威性排名。排名数据基于玩家自愿上传的游戏数据，可能存在误差或延迟。请理性看待排名结果，享受游戏乐趣。'**
  String get flowThisLeaderboardIsForReferenceAndEntertainment;

  /// No description provided for @flowDoNotShowAgain.
  ///
  /// In zh, this message translates to:
  /// **'不再提示'**
  String get flowDoNotShowAgain;

  /// No description provided for @flowDXScoreDisplayP0TapToSwitch.
  ///
  /// In zh, this message translates to:
  /// **'DX分数显示方式：{p0}（点击切换）'**
  String flowDXScoreDisplayP0TapToSwitch(String p0);

  /// No description provided for @flowDXScoreRanking.
  ///
  /// In zh, this message translates to:
  /// **'DX分数榜'**
  String get flowDXScoreRanking;

  /// No description provided for @flowAchievementRanking.
  ///
  /// In zh, this message translates to:
  /// **'达成率榜'**
  String get flowAchievementRanking;

  /// No description provided for @flowNoOneIsRankedYetBeThe.
  ///
  /// In zh, this message translates to:
  /// **'榜上无人哦，快来抢沙发！'**
  String get flowNoOneIsRankedYetBeThe;

  /// No description provided for @flowYourPlayDataForThisChartAppears.
  ///
  /// In zh, this message translates to:
  /// **'您的此谱面游玩数据存在异常，请检查!'**
  String get flowYourPlayDataForThisChartAppears;

  /// No description provided for @flowChooseRankingType.
  ///
  /// In zh, this message translates to:
  /// **'选择排行榜类型'**
  String get flowChooseRankingType;

  /// No description provided for @flowReverse.
  ///
  /// In zh, this message translates to:
  /// **'反向'**
  String get flowReverse;

  /// No description provided for @flowForward.
  ///
  /// In zh, this message translates to:
  /// **'正向'**
  String get flowForward;

  /// No description provided for @flowShowingPreviouslySavedDataRefreshWhenConnected.
  ///
  /// In zh, this message translates to:
  /// **'当前展示上次保存的数据，联网后可刷新。'**
  String get flowShowingPreviouslySavedDataRefreshWhenConnected;

  /// No description provided for @flowNoLeaderboardDataYetTryRefreshingLater.
  ///
  /// In zh, this message translates to:
  /// **'暂无排行榜数据，稍后刷新试试吧'**
  String get flowNoLeaderboardDataYetTryRefreshingLater;

  /// No description provided for @flowBilibiliChartVideoViews.
  ///
  /// In zh, this message translates to:
  /// **'B站谱面确认播放量'**
  String get flowBilibiliChartVideoViews;

  /// No description provided for @flowDifficultyP02.
  ///
  /// In zh, this message translates to:
  /// **'难度: {p0}'**
  String flowDifficultyP02(String p0);

  /// No description provided for @flowCurrentViewsP0.
  ///
  /// In zh, this message translates to:
  /// **'当前播放量: {p0}'**
  String flowCurrentViewsP0(String p0);

  /// No description provided for @flowBVIDP0.
  ///
  /// In zh, this message translates to:
  /// **'BV号: {p0}'**
  String flowBVIDP0(String p0);

  /// No description provided for @flowSourceP0.
  ///
  /// In zh, this message translates to:
  /// **'来源: {p0}'**
  String flowSourceP0(String p0);

  /// No description provided for @flowLoadingViews.
  ///
  /// In zh, this message translates to:
  /// **'正在加载播放量...'**
  String get flowLoadingViews;

  /// No description provided for @flowNoViewDataYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无播放量数据'**
  String get flowNoViewDataYet;

  /// No description provided for @flowEnterBVIDManually.
  ///
  /// In zh, this message translates to:
  /// **'手动上传 BV 号'**
  String get flowEnterBVIDManually;

  /// No description provided for @flowIfViewsCannotBeFetchedAutomaticallyEnter.
  ///
  /// In zh, this message translates to:
  /// **'当自动获取播放量失败时，可手动输入该歌曲谱面确认视频的 BV 号'**
  String get flowIfViewsCannotBeFetchedAutomaticallyEnter;

  /// No description provided for @flowExampleBV1xx411c7mD.
  ///
  /// In zh, this message translates to:
  /// **'例如: BV1xx411c7mD'**
  String get flowExampleBV1xx411c7mD;

  /// No description provided for @flowViewsP0.
  ///
  /// In zh, this message translates to:
  /// **'播放量: {p0}'**
  String flowViewsP0(String p0);

  /// No description provided for @flowP010000.
  ///
  /// In zh, this message translates to:
  /// **'{p0}万'**
  String flowP010000(String p0);

  /// No description provided for @flowCheckBVID.
  ///
  /// In zh, this message translates to:
  /// **'校验 BV 号'**
  String get flowCheckBVID;

  /// No description provided for @flowBVIDUploaded.
  ///
  /// In zh, this message translates to:
  /// **'BV 号已上传'**
  String get flowBVIDUploaded;

  /// No description provided for @flowConfirmUpload.
  ///
  /// In zh, this message translates to:
  /// **'确认上传'**
  String get flowConfirmUpload;

  /// No description provided for @flowChartScoreCard.
  ///
  /// In zh, this message translates to:
  /// **'谱面成绩卡'**
  String get flowChartScoreCard;

  /// No description provided for @flowScoreShareCard.
  ///
  /// In zh, this message translates to:
  /// **'成绩分享卡片'**
  String get flowScoreShareCard;

  /// No description provided for @flowSongInformation.
  ///
  /// In zh, this message translates to:
  /// **'歌曲信息'**
  String get flowSongInformation;

  /// No description provided for @flowSongInformationImage.
  ///
  /// In zh, this message translates to:
  /// **'曲目信息图片'**
  String get flowSongInformationImage;

  /// No description provided for @flowStoragePermissionIsRequiredToSaveImages.
  ///
  /// In zh, this message translates to:
  /// **'需要存储权限才能保存图片'**
  String get flowStoragePermissionIsRequiredToSaveImages;

  /// No description provided for @flowCouldNotLoadCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'无法加载封面图片'**
  String get flowCouldNotLoadCoverArt;

  /// No description provided for @flowCoverArtSavedToPhotos.
  ///
  /// In zh, this message translates to:
  /// **'曲绘已保存到相册'**
  String get flowCoverArtSavedToPhotos;

  /// No description provided for @flowSaveFailedP02.
  ///
  /// In zh, this message translates to:
  /// **'保存失败: {p0}'**
  String flowSaveFailedP02(String p0);

  /// No description provided for @flowPlayPV.
  ///
  /// In zh, this message translates to:
  /// **'播放 PV'**
  String get flowPlayPV;

  /// No description provided for @flowChooseHowToPlayThePV.
  ///
  /// In zh, this message translates to:
  /// **'请选择 PV 的播放方式'**
  String get flowChooseHowToPlayThePV;

  /// No description provided for @flowOpenBilibili.
  ///
  /// In zh, this message translates to:
  /// **'前往 B 站'**
  String get flowOpenBilibili;

  /// No description provided for @flowPlayInApp.
  ///
  /// In zh, this message translates to:
  /// **'APP 内播放'**
  String get flowPlayInApp;

  /// No description provided for @flowPleaseWait.
  ///
  /// In zh, this message translates to:
  /// **'请稍候'**
  String get flowPleaseWait;

  /// No description provided for @flowLoadingRelatedCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'正在加载相关收藏品...'**
  String get flowLoadingRelatedCollectibles;

  /// No description provided for @flowError.
  ///
  /// In zh, this message translates to:
  /// **'错误'**
  String get flowError;

  /// No description provided for @flowCouldNotLoadRelatedCollectiblesTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'获取相关收藏品时出错，请稍后重试'**
  String get flowCouldNotLoadRelatedCollectiblesTryAgain;

  /// No description provided for @flowChartNotes.
  ///
  /// In zh, this message translates to:
  /// **'谱面笔记'**
  String get flowChartNotes;

  /// No description provided for @flowAddChartNotes.
  ///
  /// In zh, this message translates to:
  /// **'添加谱面笔记'**
  String get flowAddChartNotes;

  /// No description provided for @flowWriteYourNotesForThisChartHere.
  ///
  /// In zh, this message translates to:
  /// **'在这里写下你对这个谱面的笔记...\n例如：结尾的滑星要注意手顺'**
  String get flowWriteYourNotesForThisChartHere;

  /// No description provided for @flowCreatedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'创建于: {p0}{p1}'**
  String flowCreatedP0P1(String p0, String p1);

  /// No description provided for @flowUpdatedP0.
  ///
  /// In zh, this message translates to:
  /// **'\n更新于: {p0}'**
  String flowUpdatedP0(String p0);

  /// No description provided for @flowConfirmDeletion.
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get flowConfirmDeletion;

  /// No description provided for @flowDeleteTheNotesForThisChartThis.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除这个谱面的笔记吗？此操作不可撤销。'**
  String get flowDeleteTheNotesForThisChartThis;

  /// No description provided for @flowRelatedCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'相关收藏品'**
  String get flowRelatedCollectibles;

  /// No description provided for @flowNoCollectiblesLinkedToThisSong.
  ///
  /// In zh, this message translates to:
  /// **'未找到与该歌曲相关的收藏品'**
  String get flowNoCollectiblesLinkedToThisSong;

  /// No description provided for @flowRefreshDataOnTheHomePageTo.
  ///
  /// In zh, this message translates to:
  /// **'请先在首页刷新数据以获取用户身份'**
  String get flowRefreshDataOnTheHomePageTo;

  /// No description provided for @flowRatingSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'评分提交成功'**
  String get flowRatingSubmitted;

  /// No description provided for @flowCouldNotSubmitRating.
  ///
  /// In zh, this message translates to:
  /// **'评分提交失败'**
  String get flowCouldNotSubmitRating;

  /// No description provided for @flowDeleteYourRating.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除您的评分吗？'**
  String get flowDeleteYourRating;

  /// No description provided for @flowRatingDeleted.
  ///
  /// In zh, this message translates to:
  /// **'评分删除成功'**
  String get flowRatingDeleted;

  /// No description provided for @flowCouldNotDeleteRating.
  ///
  /// In zh, this message translates to:
  /// **'评分删除失败'**
  String get flowCouldNotDeleteRating;

  /// No description provided for @flowChartRating.
  ///
  /// In zh, this message translates to:
  /// **'谱面评分'**
  String get flowChartRating;

  /// No description provided for @flowP0Ratings.
  ///
  /// In zh, this message translates to:
  /// **'({p0}人评分)'**
  String flowP0Ratings(String p0);

  /// No description provided for @flowDistribution.
  ///
  /// In zh, this message translates to:
  /// **'分布'**
  String get flowDistribution;

  /// No description provided for @flowRatingsAreForReferencePleaseRateObjectively.
  ///
  /// In zh, this message translates to:
  /// **'评分仅供参考，请客观评价'**
  String get flowRatingsAreForReferencePleaseRateObjectively;

  /// No description provided for @flowRefreshRatings.
  ///
  /// In zh, this message translates to:
  /// **'刷新评分'**
  String get flowRefreshRatings;

  /// No description provided for @flowMyRecentRatings.
  ///
  /// In zh, this message translates to:
  /// **'我的最近评分'**
  String get flowMyRecentRatings;

  /// No description provided for @flowMyRatingTapToEdit.
  ///
  /// In zh, this message translates to:
  /// **'我的评分（点击修改）'**
  String get flowMyRatingTapToEdit;

  /// No description provided for @flowRateThisChart.
  ///
  /// In zh, this message translates to:
  /// **'为这个谱面评分'**
  String get flowRateThisChart;

  /// No description provided for @flowDeleteRating.
  ///
  /// In zh, this message translates to:
  /// **'删除评分'**
  String get flowDeleteRating;

  /// No description provided for @flowUpdate.
  ///
  /// In zh, this message translates to:
  /// **'更新'**
  String get flowUpdate;

  /// No description provided for @flowSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get flowSubmit;

  /// No description provided for @flowRefreshDataOnTheHomePageTo2.
  ///
  /// In zh, this message translates to:
  /// **'请在首页刷新数据以获取身份后再评分'**
  String get flowRefreshDataOnTheHomePageTo2;

  /// No description provided for @flowNoRatingsYet2.
  ///
  /// In zh, this message translates to:
  /// **'暂无评分数据'**
  String get flowNoRatingsYet2;

  /// No description provided for @flowRatingDistribution.
  ///
  /// In zh, this message translates to:
  /// **'评分分布'**
  String get flowRatingDistribution;

  /// No description provided for @flowP0Ratings2.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 人评分'**
  String flowP0Ratings2(String p0);

  /// No description provided for @flowAverageP0.
  ///
  /// In zh, this message translates to:
  /// **'均分 {p0}'**
  String flowAverageP0(String p0);

  /// No description provided for @flowSetYourIdentityFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先设置身份信息'**
  String get flowSetYourIdentityFirst;

  /// No description provided for @flowCommentPosted.
  ///
  /// In zh, this message translates to:
  /// **'评论发布成功'**
  String get flowCommentPosted;

  /// No description provided for @flowCouldNotPostComment.
  ///
  /// In zh, this message translates to:
  /// **'评论发布失败'**
  String get flowCouldNotPostComment;

  /// No description provided for @flowCouldNotPostCommentP0.
  ///
  /// In zh, this message translates to:
  /// **'评论发布失败：{p0}'**
  String flowCouldNotPostCommentP0(String p0);

  /// No description provided for @flowCannotDeleteIdentityInformationIsMissing.
  ///
  /// In zh, this message translates to:
  /// **'无法删除：身份信息缺失'**
  String get flowCannotDeleteIdentityInformationIsMissing;

  /// No description provided for @flowDeleteThisComment.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除这条评论吗？'**
  String get flowDeleteThisComment;

  /// No description provided for @flowCommentDeleted.
  ///
  /// In zh, this message translates to:
  /// **'评论删除成功'**
  String get flowCommentDeleted;

  /// No description provided for @flowCouldNotDeleteComment.
  ///
  /// In zh, this message translates to:
  /// **'评论删除失败'**
  String get flowCouldNotDeleteComment;

  /// No description provided for @flowComments.
  ///
  /// In zh, this message translates to:
  /// **'评论'**
  String get flowComments;

  /// No description provided for @flowP0Comments.
  ///
  /// In zh, this message translates to:
  /// **'({p0}条评论)'**
  String flowP0Comments(String p0);

  /// No description provided for @flowCommentsRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'已刷新评论'**
  String get flowCommentsRefreshed;

  /// No description provided for @flowRefreshComments.
  ///
  /// In zh, this message translates to:
  /// **'刷新评论'**
  String get flowRefreshComments;

  /// No description provided for @flowCommentsAreForReferencePleaseBeRespectful.
  ///
  /// In zh, this message translates to:
  /// **'评论仅供参考，请文明发言'**
  String get flowCommentsAreForReferencePleaseBeRespectful;

  /// No description provided for @flowRefreshDataOnTheHomePageTo3.
  ///
  /// In zh, this message translates to:
  /// **'请在首页刷新数据以获取评论身份'**
  String get flowRefreshDataOnTheHomePageTo3;

  /// No description provided for @flowEnterYourComment.
  ///
  /// In zh, this message translates to:
  /// **'输入您的评论内容...'**
  String get flowEnterYourComment;

  /// No description provided for @flowPost.
  ///
  /// In zh, this message translates to:
  /// **'发表'**
  String get flowPost;

  /// No description provided for @flowNoCommentsYetBeTheFirstTo.
  ///
  /// In zh, this message translates to:
  /// **'暂无评论，快来发表第一条评论吧！'**
  String get flowNoCommentsYetBeTheFirstTo;

  /// No description provided for @flowMe.
  ///
  /// In zh, this message translates to:
  /// **'我'**
  String get flowMe;

  /// No description provided for @flowViewNotes.
  ///
  /// In zh, this message translates to:
  /// **'查看笔记'**
  String get flowViewNotes;

  /// No description provided for @flowAddNotes.
  ///
  /// In zh, this message translates to:
  /// **'添加笔记'**
  String get flowAddNotes;

  /// No description provided for @flowExportSongInformation.
  ///
  /// In zh, this message translates to:
  /// **'导出歌曲信息'**
  String get flowExportSongInformation;

  /// No description provided for @flowShareScore.
  ///
  /// In zh, this message translates to:
  /// **'分享成绩'**
  String get flowShareScore;

  /// No description provided for @flowEnlargeCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'放大曲绘'**
  String get flowEnlargeCoverArt;

  /// No description provided for @flowSwitchToDX.
  ///
  /// In zh, this message translates to:
  /// **'切换 DX'**
  String get flowSwitchToDX;

  /// No description provided for @flowSwitchToST.
  ///
  /// In zh, this message translates to:
  /// **'切换 ST'**
  String get flowSwitchToST;

  /// No description provided for @flowP0LevelP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 等级 {p1}'**
  String flowP0LevelP1(String p0, String p1);

  /// No description provided for @flowNoScoreForP0Yet.
  ///
  /// In zh, this message translates to:
  /// **'还没有 {p0} 的成绩'**
  String flowNoScoreForP0Yet(String p0);

  /// No description provided for @flowPlayAndSyncToSeeYourScore.
  ///
  /// In zh, this message translates to:
  /// **'打完同步一下就会显示在这里'**
  String get flowPlayAndSyncToSeeYourScore;

  /// No description provided for @flowDXScoreMAXP0.
  ///
  /// In zh, this message translates to:
  /// **'DX分数（MAX -{p0}）'**
  String flowDXScoreMAXP0(String p0);

  /// No description provided for @flowShowStarBonus.
  ///
  /// In zh, this message translates to:
  /// **'显示星级加成'**
  String get flowShowStarBonus;

  /// No description provided for @flowShowPointsNeededForTheNextStar.
  ///
  /// In zh, this message translates to:
  /// **'显示距下一星还差多少'**
  String get flowShowPointsNeededForTheNextStar;

  /// No description provided for @flowRatingPotential.
  ///
  /// In zh, this message translates to:
  /// **'上分潜力'**
  String get flowRatingPotential;

  /// No description provided for @flowBasicInformation.
  ///
  /// In zh, this message translates to:
  /// **'基础信息'**
  String get flowBasicInformation;

  /// No description provided for @flowNoteDistribution.
  ///
  /// In zh, this message translates to:
  /// **'物量分布'**
  String get flowNoteDistribution;

  /// No description provided for @flowBREAKDistribution.
  ///
  /// In zh, this message translates to:
  /// **'绝赞分布'**
  String get flowBREAKDistribution;

  /// No description provided for @flowNoGlobalGradeOrComboDistributionData.
  ///
  /// In zh, this message translates to:
  /// **'这张谱面暂时没有全站评级与连击分布数据'**
  String get flowNoGlobalGradeOrComboDistributionData;

  /// No description provided for @flowTAPGREATsAllBREAKsCriticalPerfect.
  ///
  /// In zh, this message translates to:
  /// **'个 TAP GREAT（绝赞全 CP）'**
  String get flowTAPGREATsAllBREAKsCriticalPerfect;

  /// No description provided for @flowOpenCalculatorWithThisChartSNotes.
  ///
  /// In zh, this message translates to:
  /// **'带上这张谱面的物量与成绩打开计算器'**
  String get flowOpenCalculatorWithThisChartSNotes;

  /// No description provided for @flowNoTagsYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无标签'**
  String get flowNoTagsYet;

  /// No description provided for @flowTagDataFrom.
  ///
  /// In zh, this message translates to:
  /// **'标签数据来源自 '**
  String get flowTagDataFrom;

  /// No description provided for @flowUnknownTag.
  ///
  /// In zh, this message translates to:
  /// **'未知标签'**
  String get flowUnknownTag;

  /// No description provided for @flowConstantHistory.
  ///
  /// In zh, this message translates to:
  /// **'定数历史'**
  String get flowConstantHistory;

  /// No description provided for @flowStarsDXScoreTable.
  ///
  /// In zh, this message translates to:
  /// **'星数-DX分数对照表'**
  String get flowStarsDXScoreTable;

  /// No description provided for @flowStars.
  ///
  /// In zh, this message translates to:
  /// **'星数'**
  String get flowStars;

  /// No description provided for @flowDXScore2.
  ///
  /// In zh, this message translates to:
  /// **'DX分数'**
  String get flowDXScore2;

  /// No description provided for @flowPlayers.
  ///
  /// In zh, this message translates to:
  /// **'玩家'**
  String get flowPlayers;

  /// No description provided for @flowAchievementScoreTable.
  ///
  /// In zh, this message translates to:
  /// **'达成率-得分对照表'**
  String get flowAchievementScoreTable;

  /// No description provided for @flowScore.
  ///
  /// In zh, this message translates to:
  /// **'得分'**
  String get flowScore;

  /// No description provided for @flowJudgmentAllowance.
  ///
  /// In zh, this message translates to:
  /// **'容错计算'**
  String get flowJudgmentAllowance;

  /// No description provided for @flowNoteType.
  ///
  /// In zh, this message translates to:
  /// **'音符类型:'**
  String get flowNoteType;

  /// No description provided for @flowShareOfTotalWeight.
  ///
  /// In zh, this message translates to:
  /// **'占总权重比例:'**
  String get flowShareOfTotalWeight;

  /// No description provided for @flowBREAKLossSoFar.
  ///
  /// In zh, this message translates to:
  /// **'已打出的BREAK损失'**
  String get flowBREAKLossSoFar;

  /// No description provided for @flow50PointLosses.
  ///
  /// In zh, this message translates to:
  /// **'50落数量'**
  String get flow50PointLosses;

  /// No description provided for @flowInvalid.
  ///
  /// In zh, this message translates to:
  /// **'无效'**
  String get flowInvalid;

  /// No description provided for @flow100PointLosses.
  ///
  /// In zh, this message translates to:
  /// **'100落数量'**
  String get flow100PointLosses;

  /// No description provided for @flow80GREATCount.
  ///
  /// In zh, this message translates to:
  /// **'80%GREAT数量'**
  String get flow80GREATCount;

  /// No description provided for @flow60GREATCount.
  ///
  /// In zh, this message translates to:
  /// **'60%GREAT数量'**
  String get flow60GREATCount;

  /// No description provided for @flow50GREATCount.
  ///
  /// In zh, this message translates to:
  /// **'50%GREAT数量'**
  String get flow50GREATCount;

  /// No description provided for @flowGOODCount.
  ///
  /// In zh, this message translates to:
  /// **'GOOD数量'**
  String get flowGOODCount;

  /// No description provided for @flowMISSCount.
  ///
  /// In zh, this message translates to:
  /// **'MISS数量'**
  String get flowMISSCount;

  /// No description provided for @flowTotalBREAKLoss.
  ///
  /// In zh, this message translates to:
  /// **'BREAK总损失: '**
  String get flowTotalBREAKLoss;

  /// No description provided for @flowRemainingBudgetSSS.
  ///
  /// In zh, this message translates to:
  /// **'剩余预算(SSS+): '**
  String get flowRemainingBudgetSSS;

  /// No description provided for @flowRemainingBudgetSSS2.
  ///
  /// In zh, this message translates to:
  /// **'剩余预算(SSS): '**
  String get flowRemainingBudgetSSS2;

  /// No description provided for @flowRemainingBudgetSS.
  ///
  /// In zh, this message translates to:
  /// **'剩余预算(SS+): '**
  String get flowRemainingBudgetSS;

  /// No description provided for @flowRemainingBudgetSS2.
  ///
  /// In zh, this message translates to:
  /// **'剩余预算(SS): '**
  String get flowRemainingBudgetSS2;

  /// No description provided for @flowGREATLoss.
  ///
  /// In zh, this message translates to:
  /// **'GREAT损失'**
  String get flowGREATLoss;

  /// No description provided for @flowGOODLoss.
  ///
  /// In zh, this message translates to:
  /// **'GOOD损失'**
  String get flowGOODLoss;

  /// No description provided for @flowMISSLoss.
  ///
  /// In zh, this message translates to:
  /// **'MISS损失'**
  String get flowMISSLoss;

  /// No description provided for @flowSSSGREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SSS+容错(GREAT)'**
  String get flowSSSGREATAllowance;

  /// No description provided for @flowSSSGOODAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SSS+容错(GOOD)'**
  String get flowSSSGOODAllowance;

  /// No description provided for @flowSSSMISSAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SSS+容错(MISS)'**
  String get flowSSSMISSAllowance;

  /// No description provided for @flowP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0}个'**
  String flowP0(String p0);

  /// No description provided for @flowSSSGREATAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SSS容错(GREAT)'**
  String get flowSSSGREATAllowance2;

  /// No description provided for @flowSSSGOODAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SSS容错(GOOD)'**
  String get flowSSSGOODAllowance2;

  /// No description provided for @flowSSSMISSAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SSS容错(MISS)'**
  String get flowSSSMISSAllowance2;

  /// No description provided for @flowSSGREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SS+容错(GREAT)'**
  String get flowSSGREATAllowance;

  /// No description provided for @flowSSGOODAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SS+容错(GOOD)'**
  String get flowSSGOODAllowance;

  /// No description provided for @flowSSMISSAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SS+容错(MISS)'**
  String get flowSSMISSAllowance;

  /// No description provided for @flowSSGREATAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SS容错(GREAT)'**
  String get flowSSGREATAllowance2;

  /// No description provided for @flowSSGOODAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SS容错(GOOD)'**
  String get flowSSGOODAllowance2;

  /// No description provided for @flowSSMISSAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SS容错(MISS)'**
  String get flowSSMISSAllowance2;

  /// No description provided for @flow50PointLoss.
  ///
  /// In zh, this message translates to:
  /// **'50落损失'**
  String get flow50PointLoss;

  /// No description provided for @flow100PointLoss.
  ///
  /// In zh, this message translates to:
  /// **'100落损失'**
  String get flow100PointLoss;

  /// No description provided for @flow80GREATLoss.
  ///
  /// In zh, this message translates to:
  /// **'80%GREAT损失'**
  String get flow80GREATLoss;

  /// No description provided for @flow60GREATLoss.
  ///
  /// In zh, this message translates to:
  /// **'60%GREAT损失'**
  String get flow60GREATLoss;

  /// No description provided for @flow50GREATLoss.
  ///
  /// In zh, this message translates to:
  /// **'50%GREAT损失'**
  String get flow50GREATLoss;

  /// No description provided for @flow0580GREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'-0.5%容错80%GREAT'**
  String get flow0580GREATAllowance;

  /// No description provided for @flow0560GREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'-0.5%容错60%GREAT'**
  String get flow0560GREATAllowance;

  /// No description provided for @flow0550GREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'-0.5%容错50%GREAT'**
  String get flow0550GREATAllowance;

  /// No description provided for @flow05Allowance.
  ///
  /// In zh, this message translates to:
  /// **'-0.5%容错'**
  String get flow05Allowance;

  /// No description provided for @flow180GREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'-1%容错80%GREAT'**
  String get flow180GREATAllowance;

  /// No description provided for @flow160GREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'-1%容错60%GREAT'**
  String get flow160GREATAllowance;

  /// No description provided for @flow150GREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'-1%容错50%GREAT'**
  String get flow150GREATAllowance;

  /// No description provided for @flow1Allowance.
  ///
  /// In zh, this message translates to:
  /// **'-1%容错'**
  String get flow1Allowance;

  /// No description provided for @flowGradeDistributionReferenceOnly.
  ///
  /// In zh, this message translates to:
  /// **'评级分布(仅供参考)'**
  String get flowGradeDistributionReferenceOnly;

  /// No description provided for @flowComboDistributionReferenceOnly.
  ///
  /// In zh, this message translates to:
  /// **'连击分布(仅供参考)'**
  String get flowComboDistributionReferenceOnly;

  /// No description provided for @flowInTheOrderBPMMarkersAppearIn.
  ///
  /// In zh, this message translates to:
  /// **'按当前谱面中 BPM 标记的出现顺序'**
  String get flowInTheOrderBPMMarkersAppearIn;

  /// No description provided for @chartBpmTimeRange.
  ///
  /// In zh, this message translates to:
  /// **'谱面时间段'**
  String get chartBpmTimeRange;

  /// No description provided for @chartMetronome.
  ///
  /// In zh, this message translates to:
  /// **'节拍器'**
  String get chartMetronome;

  /// No description provided for @chartMetronomeSound.
  ///
  /// In zh, this message translates to:
  /// **'节拍音'**
  String get chartMetronomeSound;

  /// No description provided for @chartMetronomeSoundUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'节拍音暂不可用'**
  String get chartMetronomeSoundUnavailable;

  /// No description provided for @chartPlayerCreditDetails.
  ///
  /// In zh, this message translates to:
  /// **'提供谱面解析和播放器，采用 MIT 许可证'**
  String get chartPlayerCreditDetails;

  /// No description provided for @flowChangeIndex.
  ///
  /// In zh, this message translates to:
  /// **'变化序号'**
  String get flowChangeIndex;

  /// No description provided for @flowPlayOnBilibili.
  ///
  /// In zh, this message translates to:
  /// **'B站播放'**
  String get flowPlayOnBilibili;

  /// No description provided for @flowPlayableRegions.
  ///
  /// In zh, this message translates to:
  /// **'可游玩地区'**
  String get flowPlayableRegions;

  /// No description provided for @flowParsingDataUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂缺解析数据'**
  String get flowParsingDataUnavailable;

  /// No description provided for @flowExcludesSLIDETOUCHAndBREAKStars.
  ///
  /// In zh, this message translates to:
  /// **'不含 SLIDE、TOUCH 和绝赞星星。'**
  String get flowExcludesSLIDETOUCHAndBREAKStars;

  /// No description provided for @flowAliasesNone.
  ///
  /// In zh, this message translates to:
  /// **'别名: 无'**
  String get flowAliasesNone;

  /// No description provided for @flowAliasesForP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0}的别名'**
  String flowAliasesForP0(String p0);

  /// No description provided for @flowTapAnyAliasToCopy.
  ///
  /// In zh, this message translates to:
  /// **'点击任意别名即可复制'**
  String get flowTapAnyAliasToCopy;

  /// No description provided for @flowViewAliasesP0.
  ///
  /// In zh, this message translates to:
  /// **'查看别名 ({p0})'**
  String flowViewAliasesP0(String p0);

  /// No description provided for @flowDXScoreP02.
  ///
  /// In zh, this message translates to:
  /// **'DX分数 {p0}%'**
  String flowDXScoreP02(String p0);

  /// No description provided for @flowRankP0P1RatingP2.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 名，{p1}，Rating {p2}'**
  String flowRankP0P1RatingP2(String p0, String p1, String p2);

  /// No description provided for @flowRatingHeadroom.
  ///
  /// In zh, this message translates to:
  /// **'推分空间'**
  String get flowRatingHeadroom;

  /// No description provided for @flowRaiseToP0P1.
  ///
  /// In zh, this message translates to:
  /// **'推到 {p0}（{p1}%）'**
  String flowRaiseToP0P1(String p0, String p1);

  /// No description provided for @flowDXScoreP0P12.
  ///
  /// In zh, this message translates to:
  /// **'DX分数 {p0} / {p1}'**
  String flowDXScoreP0P12(String p0, String p1);

  /// No description provided for @flowViewSongDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看歌曲详情'**
  String get flowViewSongDetails;

  /// No description provided for @flowP0SongsRemaining.
  ///
  /// In zh, this message translates to:
  /// **'剩余 {p0} 首'**
  String flowP0SongsRemaining(String p0);

  /// No description provided for @flowP0EqualToTheLastChartOn.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，和榜单最后一首相同'**
  String flowP0EqualToTheLastChartOn(String p0);

  /// No description provided for @flowP0ConstantP1RAP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 定数 {p1} · RA {p2}'**
  String flowP0ConstantP1RAP2(String p0, String p1, String p2);

  /// No description provided for @flowAddScoreHistory.
  ///
  /// In zh, this message translates to:
  /// **'添加成绩历史'**
  String get flowAddScoreHistory;

  /// No description provided for @flowScoreHistoryP0.
  ///
  /// In zh, this message translates to:
  /// **'成绩历史（{p0}）'**
  String flowScoreHistoryP0(String p0);

  /// No description provided for @flowTheCurveDropsInGameScoresKeep.
  ///
  /// In zh, this message translates to:
  /// **'曲线出现下降：游戏里成绩取最高，这多半是切换数据源/账号造成的记录差异'**
  String get flowTheCurveDropsInGameScoresKeep;

  /// No description provided for @flowUnknownDate.
  ///
  /// In zh, this message translates to:
  /// **'日期未知'**
  String get flowUnknownDate;

  /// No description provided for @flowShowAllP0Entries.
  ///
  /// In zh, this message translates to:
  /// **'展开全部（{p0} 条）'**
  String flowShowAllP0Entries(String p0);

  /// No description provided for @flowAddChartScoreHistory.
  ///
  /// In zh, this message translates to:
  /// **'添加谱面成绩历史'**
  String get flowAddChartScoreHistory;

  /// No description provided for @flowAchievement3.
  ///
  /// In zh, this message translates to:
  /// **'达成率（%）'**
  String get flowAchievement3;

  /// No description provided for @flowSumOfUTAGESubcharts.
  ///
  /// In zh, this message translates to:
  /// **'宴会场子谱相加'**
  String get flowSumOfUTAGESubcharts;

  /// No description provided for @flowNormalChartLimit.
  ///
  /// In zh, this message translates to:
  /// **'普通谱面上限'**
  String get flowNormalChartLimit;

  /// No description provided for @flowDXScoreOptional.
  ///
  /// In zh, this message translates to:
  /// **'DX 分数（可选）'**
  String get flowDXScoreOptional;

  /// No description provided for @flowChartMaximumScore.
  ///
  /// In zh, this message translates to:
  /// **'谱面满分'**
  String get flowChartMaximumScore;

  /// No description provided for @flowSelectTime.
  ///
  /// In zh, this message translates to:
  /// **'选择时间'**
  String get flowSelectTime;

  /// No description provided for @flowSeconds059.
  ///
  /// In zh, this message translates to:
  /// **'秒（0-59）'**
  String get flowSeconds059;

  /// No description provided for @flowDeleteThisDataPoint.
  ///
  /// In zh, this message translates to:
  /// **'删除这个记录点？'**
  String get flowDeleteThisDataPoint;

  /// No description provided for @flowThisCannotBeUndoneIfThisIs.
  ///
  /// In zh, this message translates to:
  /// **'删除后无法恢复。如果它是自动采集到的当前成绩，下次刷新可能会重新记录。'**
  String get flowThisCannotBeUndoneIfThisIs;

  /// No description provided for @flowDataVoluntarilyUploadedByPlayersForReference.
  ///
  /// In zh, this message translates to:
  /// **'数据来自玩家自愿上传，仅供参考和娱乐'**
  String get flowDataVoluntarilyUploadedByPlayersForReference;

  /// No description provided for @flowBriefProfilesAreHiddenForAnonymousPlayers.
  ///
  /// In zh, this message translates to:
  /// **'匿名用户不展示简要信息'**
  String get flowBriefProfilesAreHiddenForAnonymousPlayers;

  /// No description provided for @flowCouldNotLoadTheBriefProfileTry.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取简要信息，请稍后重试'**
  String get flowCouldNotLoadTheBriefProfileTry;

  /// No description provided for @flowReload.
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get flowReload;

  /// No description provided for @flowUnknownPlayer.
  ///
  /// In zh, this message translates to:
  /// **'未知玩家'**
  String get flowUnknownPlayer;

  /// No description provided for @flowNoTitleSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置称号'**
  String get flowNoTitleSet;

  /// No description provided for @flowB1IsTheChartWithTheHighest.
  ///
  /// In zh, this message translates to:
  /// **'B1 为对应 Best 列表中单曲 Rating 最高的谱面。'**
  String get flowB1IsTheChartWithTheHighest;

  /// No description provided for @flowNoScoresYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无成绩'**
  String get flowNoScoresYet;

  /// No description provided for @flowDanCompletion.
  ///
  /// In zh, this message translates to:
  /// **'段位完成情况'**
  String get flowDanCompletion;

  /// No description provided for @flowTotalAchievementUpTo4040000.
  ///
  /// In zh, this message translates to:
  /// **'总达成率（最高 404.0000%）'**
  String get flowTotalAchievementUpTo4040000;

  /// No description provided for @flowCompletionRate.
  ///
  /// In zh, this message translates to:
  /// **'完成率'**
  String get flowCompletionRate;

  /// No description provided for @flowP0Songs2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 首'**
  String flowP0Songs2(String p0);

  /// No description provided for @flowExcluded.
  ///
  /// In zh, this message translates to:
  /// **'不计入'**
  String get flowExcluded;

  /// No description provided for @flowCompleted.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get flowCompleted;

  /// No description provided for @flowIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'未完成'**
  String get flowIncomplete;

  /// No description provided for @flowLoading4.
  ///
  /// In zh, this message translates to:
  /// **'正在加载'**
  String get flowLoading4;

  /// No description provided for @flowFirstRecord.
  ///
  /// In zh, this message translates to:
  /// **'首次记录'**
  String get flowFirstRecord;

  /// No description provided for @flowP0P1Changes.
  ///
  /// In zh, this message translates to:
  /// **'–{p0} · {p1} 次变化'**
  String flowP0P1Changes(String p0, String p1);

  /// No description provided for @flowRecorded.
  ///
  /// In zh, this message translates to:
  /// **' 记录'**
  String get flowRecorded;

  /// No description provided for @flowTheScoreChangedDuringTheDayBut.
  ///
  /// In zh, this message translates to:
  /// **'日内成绩有过变化，最新值已回到当日初值。'**
  String get flowTheScoreChangedDuringTheDayBut;

  /// No description provided for @flowNoChange.
  ///
  /// In zh, this message translates to:
  /// **'无变化'**
  String get flowNoChange;

  /// No description provided for @flowPlaybackProgressDragTheOuterRingTo.
  ///
  /// In zh, this message translates to:
  /// **'播放进度，拖动外环调整，左右滑动曲绘切歌'**
  String get flowPlaybackProgressDragTheOuterRingTo;

  /// No description provided for @flowElapsed.
  ///
  /// In zh, this message translates to:
  /// **'已播放'**
  String get flowElapsed;

  /// No description provided for @flowDuration2.
  ///
  /// In zh, this message translates to:
  /// **'总时长'**
  String get flowDuration2;

  /// No description provided for @flowQueue.
  ///
  /// In zh, this message translates to:
  /// **'队列'**
  String get flowQueue;

  /// No description provided for @flowLoadingAudio.
  ///
  /// In zh, this message translates to:
  /// **'正在加载音源'**
  String get flowLoadingAudio;

  /// No description provided for @flowOpenPlaybackQueue.
  ///
  /// In zh, this message translates to:
  /// **'打开播放队列'**
  String get flowOpenPlaybackQueue;

  /// No description provided for @flowPlaybackQueue.
  ///
  /// In zh, this message translates to:
  /// **'播放队列'**
  String get flowPlaybackQueue;

  /// No description provided for @flowPlaybackModeP0TapToSwitchAnd.
  ///
  /// In zh, this message translates to:
  /// **'播放模式：{p0}（点一下切换并展开）'**
  String flowPlaybackModeP0TapToSwitchAnd(String p0);

  /// No description provided for @flowRepeatCount.
  ///
  /// In zh, this message translates to:
  /// **'循环次数'**
  String get flowRepeatCount;

  /// No description provided for @flowNotSet2.
  ///
  /// In zh, this message translates to:
  /// **'不设置'**
  String get flowNotSet2;

  /// No description provided for @flowP0Times.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 次'**
  String flowP0Times(String p0);

  /// No description provided for @flowUnlimited.
  ///
  /// In zh, this message translates to:
  /// **'不设置次数'**
  String get flowUnlimited;

  /// No description provided for @flowRepeatTheCurrentSongIndefinitely.
  ///
  /// In zh, this message translates to:
  /// **'一直循环当前曲目'**
  String get flowRepeatTheCurrentSongIndefinitely;

  /// No description provided for @flowSetCount.
  ///
  /// In zh, this message translates to:
  /// **'设置次数'**
  String get flowSetCount;

  /// No description provided for @flowDecreaseCount.
  ///
  /// In zh, this message translates to:
  /// **'减少次数'**
  String get flowDecreaseCount;

  /// No description provided for @flowIncreaseCount.
  ///
  /// In zh, this message translates to:
  /// **'增加次数'**
  String get flowIncreaseCount;

  /// No description provided for @flowHideFloatingPlayer.
  ///
  /// In zh, this message translates to:
  /// **'隐藏悬浮球'**
  String get flowHideFloatingPlayer;

  /// No description provided for @flowPlaylist.
  ///
  /// In zh, this message translates to:
  /// **'播放列表'**
  String get flowPlaylist;

  /// No description provided for @flowKeepPlayingAndReopenTheFloatingPlayer.
  ///
  /// In zh, this message translates to:
  /// **'可以继续播放并稍后回到随身听重新唤起，或同时暂停播放并移除通知栏音乐。'**
  String get flowKeepPlayingAndReopenTheFloatingPlayer;

  /// No description provided for @flowKeepPlaying.
  ///
  /// In zh, this message translates to:
  /// **'继续播放'**
  String get flowKeepPlaying;

  /// No description provided for @flowPauseAndRemove.
  ///
  /// In zh, this message translates to:
  /// **'暂停并移除'**
  String get flowPauseAndRemove;

  /// No description provided for @flowSongTitle2.
  ///
  /// In zh, this message translates to:
  /// **'歌曲标题'**
  String get flowSongTitle2;

  /// No description provided for @flowTranslatedByBaiduSLanguageModel.
  ///
  /// In zh, this message translates to:
  /// **'由大模型翻译'**
  String get flowTranslatedByBaiduSLanguageModel;

  /// No description provided for @flowTranslating.
  ///
  /// In zh, this message translates to:
  /// **'翻译中…'**
  String get flowTranslating;

  /// No description provided for @flowDifficultiesToPlayMultipleSelections.
  ///
  /// In zh, this message translates to:
  /// **'想玩的难度（可多选）'**
  String get flowDifficultiesToPlayMultipleSelections;

  /// No description provided for @flowNotesOptional.
  ///
  /// In zh, this message translates to:
  /// **'备注（可选）'**
  String get flowNotesOptional;

  /// No description provided for @flowExamplePlayWithFriends.
  ///
  /// In zh, this message translates to:
  /// **'例如：和朋友一起玩'**
  String get flowExamplePlayWithFriends;

  /// No description provided for @flowAdd.
  ///
  /// In zh, this message translates to:
  /// **'加入'**
  String get flowAdd;

  /// No description provided for @flowTotalSongs.
  ///
  /// In zh, this message translates to:
  /// **'总歌曲数'**
  String get flowTotalSongs;

  /// No description provided for @flowPathCopiedToClipboard.
  ///
  /// In zh, this message translates to:
  /// **'路径已复制到剪贴板'**
  String get flowPathCopiedToClipboard;

  /// No description provided for @flowNoAppAvailableToViewImages.
  ///
  /// In zh, this message translates to:
  /// **'请打开系统相册或文件管理器，在刚才的保存位置查看图片。'**
  String get flowNoAppAvailableToViewImages;

  /// No description provided for @flowCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get flowCopied;

  /// No description provided for @flowCopyPath.
  ///
  /// In zh, this message translates to:
  /// **'复制路径'**
  String get flowCopyPath;

  /// No description provided for @flowOpenExportFolder.
  ///
  /// In zh, this message translates to:
  /// **'打开文件夹'**
  String get flowOpenExportFolder;

  /// No description provided for @flowCouldNotOpenExportFolder.
  ///
  /// In zh, this message translates to:
  /// **'无法打开文件夹，请复制路径后在文件管理器中查找。'**
  String get flowCouldNotOpenExportFolder;

  /// No description provided for @flowPublicDirectoryIsNotWritableSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'公开目录不可写，文件已保存到备用路径：{p0}'**
  String flowPublicDirectoryIsNotWritableSavedTo(String p0);

  /// No description provided for @flowViewImage.
  ///
  /// In zh, this message translates to:
  /// **'查看图片'**
  String get flowViewImage;

  /// No description provided for @flowPerRow.
  ///
  /// In zh, this message translates to:
  /// **'每行'**
  String get flowPerRow;

  /// No description provided for @flowFewerAvatarsPerRow.
  ///
  /// In zh, this message translates to:
  /// **'减少每行头像数'**
  String get flowFewerAvatarsPerRow;

  /// No description provided for @flowMoreAvatarsPerRow.
  ///
  /// In zh, this message translates to:
  /// **'增加每行头像数'**
  String get flowMoreAvatarsPerRow;

  /// No description provided for @flowChooseAppearance.
  ///
  /// In zh, this message translates to:
  /// **'选择装扮'**
  String get flowChooseAppearance;

  /// No description provided for @flowSearchP0ByNameDescriptionOrID.
  ///
  /// In zh, this message translates to:
  /// **'搜索{p0}名称、描述或编号'**
  String flowSearchP0ByNameDescriptionOrID(String p0);

  /// No description provided for @flowP0Items3.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 项'**
  String flowP0Items3(String p0);

  /// No description provided for @flowLoadingP0.
  ///
  /// In zh, this message translates to:
  /// **'正在加载{p0}…'**
  String flowLoadingP0(String p0);

  /// No description provided for @flowNoP0YetRefreshCollectibleDataFirst.
  ///
  /// In zh, this message translates to:
  /// **'暂无{p0}，请先刷新收藏品数据'**
  String flowNoP0YetRefreshCollectibleDataFirst(String p0);

  /// No description provided for @flowNoMatchingP0.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的{p0}'**
  String flowNoMatchingP0(String p0);

  /// No description provided for @flowPNGLosslessOriginalQuality.
  ///
  /// In zh, this message translates to:
  /// **'PNG 无损（原始画质）'**
  String get flowPNGLosslessOriginalQuality;

  /// No description provided for @flowJPEGHighQuality.
  ///
  /// In zh, this message translates to:
  /// **'JPEG 高质量'**
  String get flowJPEGHighQuality;

  /// No description provided for @flowJPEGStandard.
  ///
  /// In zh, this message translates to:
  /// **'JPEG 标准'**
  String get flowJPEGStandard;

  /// No description provided for @flowJPEGCompressed.
  ///
  /// In zh, this message translates to:
  /// **'JPEG 压缩'**
  String get flowJPEGCompressed;

  /// No description provided for @flowChooseExportQuality.
  ///
  /// In zh, this message translates to:
  /// **'选择导出质量'**
  String get flowChooseExportQuality;

  /// No description provided for @flowExportingP0.
  ///
  /// In zh, this message translates to:
  /// **'当前正在导出：{p0}'**
  String flowExportingP0(String p0);

  /// No description provided for @flowImageTheme.
  ///
  /// In zh, this message translates to:
  /// **'图片主题'**
  String get flowImageTheme;

  /// No description provided for @exportImageBackground.
  ///
  /// In zh, this message translates to:
  /// **'图片背景'**
  String get exportImageBackground;

  /// No description provided for @exportNoBackground.
  ///
  /// In zh, this message translates to:
  /// **'无背景'**
  String get exportNoBackground;

  /// No description provided for @flowThunderMode.
  ///
  /// In zh, this message translates to:
  /// **'雷霆模式'**
  String get flowThunderMode;

  /// No description provided for @flowArrangeCardsIn50RowsOr50.
  ///
  /// In zh, this message translates to:
  /// **'将歌曲卡片改为单列 50 行或单行 50 列，适合超长图片'**
  String get flowArrangeCardsIn50RowsOr50;

  /// No description provided for @flowExportPreview.
  ///
  /// In zh, this message translates to:
  /// **'导出效果图'**
  String get flowExportPreview;

  /// No description provided for @flowConfirmExport.
  ///
  /// In zh, this message translates to:
  /// **'确认导出'**
  String get flowConfirmExport;

  /// No description provided for @flowCouldNotGeneratePreviewP0.
  ///
  /// In zh, this message translates to:
  /// **'预览生成失败：{p0}'**
  String flowCouldNotGeneratePreviewP0(String p0);

  /// No description provided for @flowP0P1EstimatedP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，{p1}，预计 {p2}'**
  String flowP0P1EstimatedP2(String p0, String p1, String p2);

  /// No description provided for @flowAboutP0.
  ///
  /// In zh, this message translates to:
  /// **'约 {p0}'**
  String flowAboutP0(String p0);

  /// No description provided for @flowQuestionPool.
  ///
  /// In zh, this message translates to:
  /// **'题库范围'**
  String get flowQuestionPool;

  /// No description provided for @flowGameRules.
  ///
  /// In zh, this message translates to:
  /// **'对局规则'**
  String get flowGameRules;

  /// No description provided for @flowMaximumGuesses.
  ///
  /// In zh, this message translates to:
  /// **'最大猜测次数'**
  String get flowMaximumGuesses;

  /// No description provided for @flowTimeLimit.
  ///
  /// In zh, this message translates to:
  /// **'时间限制'**
  String get flowTimeLimit;

  /// No description provided for @flowTo.
  ///
  /// In zh, this message translates to:
  /// **'至'**
  String get flowTo;

  /// No description provided for @flowEnter10150ThenTap.
  ///
  /// In zh, this message translates to:
  /// **'可填 1.0 至 15.0，点其它位置或按回车生效'**
  String get flowEnter10150ThenTap;

  /// No description provided for @flowBest35ConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'Best35 定数区间'**
  String get flowBest35ConstantRange;

  /// No description provided for @flowBest15ConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'Best15 定数区间'**
  String get flowBest15ConstantRange;

  /// No description provided for @flowBest50Average.
  ///
  /// In zh, this message translates to:
  /// **'Best 50 平均'**
  String get flowBest50Average;

  /// No description provided for @flowBest35Average.
  ///
  /// In zh, this message translates to:
  /// **'Best 35 平均'**
  String get flowBest35Average;

  /// No description provided for @flowBest15Average.
  ///
  /// In zh, this message translates to:
  /// **'Best 15 平均'**
  String get flowBest15Average;

  /// No description provided for @flowSSSCountIn50Charts.
  ///
  /// In zh, this message translates to:
  /// **'50首 SSS+ 数量'**
  String get flowSSSCountIn50Charts;

  /// No description provided for @flowSSSCountIn50Charts2.
  ///
  /// In zh, this message translates to:
  /// **'50首 SSS 数量'**
  String get flowSSSCountIn50Charts2;

  /// No description provided for @flowPotentialConstantRATable.
  ///
  /// In zh, this message translates to:
  /// **'可提升定数 RA 对照'**
  String get flowPotentialConstantRATable;

  /// No description provided for @flowFittedTotalRating.
  ///
  /// In zh, this message translates to:
  /// **'拟合总Rating'**
  String get flowFittedTotalRating;

  /// No description provided for @flowDifferenceFromBest50.
  ///
  /// In zh, this message translates to:
  /// **'与Best50差值'**
  String get flowDifferenceFromBest50;

  /// No description provided for @flowAverageAchievementDXScoreRate2.
  ///
  /// In zh, this message translates to:
  /// **'平均达成率 / DX分数达成率'**
  String get flowAverageAchievementDXScoreRate2;

  /// No description provided for @flowCurrentOrderP0.
  ///
  /// In zh, this message translates to:
  /// **'当前排序：{p0}'**
  String flowCurrentOrderP0(String p0);

  /// No description provided for @flowTotalRA.
  ///
  /// In zh, this message translates to:
  /// **'总RA'**
  String get flowTotalRA;

  /// No description provided for @flowSongs.
  ///
  /// In zh, this message translates to:
  /// **'歌曲数'**
  String get flowSongs;

  /// No description provided for @flowComparedWithThisTagSBest50.
  ///
  /// In zh, this message translates to:
  /// **'较该标签 Best50'**
  String get flowComparedWithThisTagSBest50;

  /// No description provided for @flowSongAchievement.
  ///
  /// In zh, this message translates to:
  /// **'单曲达成率'**
  String get flowSongAchievement;

  /// No description provided for @flowTotalRatingP0.
  ///
  /// In zh, this message translates to:
  /// **'总 Rating {p0}'**
  String flowTotalRatingP0(String p0);

  /// No description provided for @flowP0ConstantP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0} (定数 {p1})'**
  String flowP0ConstantP1(String p0, String p1);

  /// No description provided for @flowNoteStatistics.
  ///
  /// In zh, this message translates to:
  /// **'物量统计'**
  String get flowNoteStatistics;

  /// No description provided for @flowBREAKStatistics.
  ///
  /// In zh, this message translates to:
  /// **'绝赞统计'**
  String get flowBREAKStatistics;

  /// No description provided for @flowP0P1P2Statistics2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1}({p2})统计'**
  String flowP0P1P2Statistics2(String p0, String p1, String p2);

  /// No description provided for @flowChartDesignerP0.
  ///
  /// In zh, this message translates to:
  /// **'谱师:{p0}'**
  String flowChartDesignerP0(String p0);

  /// No description provided for @flowVersionP0.
  ///
  /// In zh, this message translates to:
  /// **'版本:{p0}'**
  String flowVersionP0(String p0);

  /// No description provided for @flowGenreP0.
  ///
  /// In zh, this message translates to:
  /// **'流派:{p0}'**
  String flowGenreP0(String p0);

  /// No description provided for @flowComposerP0.
  ///
  /// In zh, this message translates to:
  /// **'曲师:{p0}'**
  String flowComposerP0(String p0);

  /// No description provided for @flowP0P1P2SongsTotal.
  ///
  /// In zh, this message translates to:
  /// **'{p0}{p1} | 共 {p2} 首歌曲'**
  String flowP0P1P2SongsTotal(String p0, String p1, String p2);

  /// No description provided for @flowFolderNameCannotBeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹名称不能为空'**
  String get flowFolderNameCannotBeEmpty;

  /// No description provided for @flowNoAudioIsAvailableForThisSong.
  ///
  /// In zh, this message translates to:
  /// **'这首歌暂时没有可用的音源'**
  String get flowNoAudioIsAvailableForThisSong;

  /// No description provided for @flowCouldNotLoadAudioTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'音源加载失败，请稍后重试'**
  String get flowCouldNotLoadAudioTryAgainLater;

  /// No description provided for @flowReadingLocalVideo.
  ///
  /// In zh, this message translates to:
  /// **'正在读取本地视频…'**
  String get flowReadingLocalVideo;

  /// No description provided for @pvFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'横屏全屏'**
  String get pvFullscreen;

  /// No description provided for @pvExitFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'退出全屏'**
  String get pvExitFullscreen;

  /// No description provided for @pvAudioDelay.
  ///
  /// In zh, this message translates to:
  /// **'音频延迟'**
  String get pvAudioDelay;

  /// No description provided for @pvAudioDelayHint.
  ///
  /// In zh, this message translates to:
  /// **'正值让声音晚一点，负值让声音早一点。设置按歌曲保存。'**
  String get pvAudioDelayHint;

  /// No description provided for @flowBufferingVideo.
  ///
  /// In zh, this message translates to:
  /// **'正在缓冲视频…'**
  String get flowBufferingVideo;

  /// No description provided for @flowNoMatchingChartCodeFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的谱面代码'**
  String get flowNoMatchingChartCodeFound;

  /// No description provided for @flowCouldNotFetchChartCodeP0.
  ///
  /// In zh, this message translates to:
  /// **'获取谱面代码失败: {p0}'**
  String flowCouldNotFetchChartCodeP0(String p0);

  /// No description provided for @flowExporting2.
  ///
  /// In zh, this message translates to:
  /// **'正在导出...'**
  String get flowExporting2;

  /// No description provided for @flowNoChartCodeAvailable.
  ///
  /// In zh, this message translates to:
  /// **'暂无谱面代码数据'**
  String get flowNoChartCodeAvailable;

  /// No description provided for @flowAudio.
  ///
  /// In zh, this message translates to:
  /// **'音源'**
  String get flowAudio;

  /// No description provided for @flowCouldNotFetchP0ThePackageOnly.
  ///
  /// In zh, this message translates to:
  /// **'未能获取{p0}，压缩包里只有谱面数据，导入后需要自行补齐才能正常游玩。'**
  String flowCouldNotFetchP0ThePackageOnly(String p0);

  /// No description provided for @flowPreparingChart.
  ///
  /// In zh, this message translates to:
  /// **'正在准备谱面…'**
  String get flowPreparingChart;

  /// No description provided for @flowReadingChartSettings.
  ///
  /// In zh, this message translates to:
  /// **'正在读取谱面设置…'**
  String get flowReadingChartSettings;

  /// No description provided for @flowFindingAudio.
  ///
  /// In zh, this message translates to:
  /// **'正在查找音频文件…'**
  String get flowFindingAudio;

  /// No description provided for @flowPreparingCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'正在准备曲绘…'**
  String get flowPreparingCoverArt;

  /// No description provided for @flowParsingChartData.
  ///
  /// In zh, this message translates to:
  /// **'正在解析谱面数据…'**
  String get flowParsingChartData;

  /// No description provided for @flowAudioLoadedFromLocalCache.
  ///
  /// In zh, this message translates to:
  /// **'已从本地缓存读取音频'**
  String get flowAudioLoadedFromLocalCache;

  /// No description provided for @flowAnd.
  ///
  /// In zh, this message translates to:
  /// **'和'**
  String get flowAnd;

  /// No description provided for @flowP0MinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 分钟前'**
  String flowP0MinutesAgo(String p0);

  /// No description provided for @flowP0HoursAgo.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 小时前'**
  String flowP0HoursAgo(String p0);

  /// No description provided for @flowP0DaysAgo.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 天前'**
  String flowP0DaysAgo(String p0);

  /// No description provided for @flowCustomChart2.
  ///
  /// In zh, this message translates to:
  /// **'自定义谱面'**
  String get flowCustomChart2;

  /// No description provided for @flowMaidataFileSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选择maidata文件'**
  String get flowMaidataFileSelected;

  /// No description provided for @flowTheLibraryIsNotReadyRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'曲库还没准备好。请先回首页「拉取成绩并更新数据」，或检查网络后重试。'**
  String get flowTheLibraryIsNotReadyRefreshData;

  /// No description provided for @flowCouldNotLoadLibraryP0.
  ///
  /// In zh, this message translates to:
  /// **'加载曲库失败：{p0}'**
  String flowCouldNotLoadLibraryP0(String p0);

  /// No description provided for @flowNotificationPermissionWasNotGrantedBackgroundPlayback.
  ///
  /// In zh, this message translates to:
  /// **'未授予通知权限：音乐仍可后台播放，但不会显示通知栏播放器'**
  String get flowNotificationPermissionWasNotGrantedBackgroundPlayback;

  /// No description provided for @flowDownloaded2.
  ///
  /// In zh, this message translates to:
  /// **'已下载'**
  String get flowDownloaded2;

  /// No description provided for @flowDownloadFailedP02.
  ///
  /// In zh, this message translates to:
  /// **'下载失败：{p0}'**
  String flowDownloadFailedP02(String p0);

  /// No description provided for @flowTheCurrentSongIsNotInThis.
  ///
  /// In zh, this message translates to:
  /// **'当前播放的曲目不在列表里'**
  String get flowTheCurrentSongIsNotInThis;

  /// No description provided for @flowNoPlayableSongs.
  ///
  /// In zh, this message translates to:
  /// **'没有可播放的歌曲'**
  String get flowNoPlayableSongs;

  /// No description provided for @flowNoMatchingSongs.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的歌曲'**
  String get flowNoMatchingSongs;

  /// No description provided for @flowP0PlayableSongs.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 首可播放'**
  String flowP0PlayableSongs(String p0);

  /// No description provided for @flowExcludedP0UTAGESongs.
  ///
  /// In zh, this message translates to:
  /// **'已排除宴会场 {p0} 首'**
  String flowExcludedP0UTAGESongs(String p0);

  /// No description provided for @flowP0SongsHaveNoDivingFishEntry.
  ///
  /// In zh, this message translates to:
  /// **'水鱼无对应条目 {p0} 首'**
  String flowP0SongsHaveNoDivingFishEntry(String p0);

  /// No description provided for @flowCalculating.
  ///
  /// In zh, this message translates to:
  /// **'计算中'**
  String get flowCalculating;

  /// No description provided for @flowSwitchingSongs.
  ///
  /// In zh, this message translates to:
  /// **'正在切换歌曲…'**
  String get flowSwitchingSongs;

  /// No description provided for @flowThisIsTheLastSong.
  ///
  /// In zh, this message translates to:
  /// **'已经是最后一首啦'**
  String get flowThisIsTheLastSong;

  /// No description provided for @flowUpNext.
  ///
  /// In zh, this message translates to:
  /// **'接下来'**
  String get flowUpNext;

  /// No description provided for @flowUpToOneDecimalPlaceLeaveBlank.
  ///
  /// In zh, this message translates to:
  /// **'最多一位小数，留空表示默认值'**
  String get flowUpToOneDecimalPlaceLeaveBlank;

  /// No description provided for @flowUpToFourDecimalPlacesLeaveBlank.
  ///
  /// In zh, this message translates to:
  /// **'最多四位小数，留空表示默认值'**
  String get flowUpToFourDecimalPlacesLeaveBlank;

  /// No description provided for @flowGrade.
  ///
  /// In zh, this message translates to:
  /// **'评级'**
  String get flowGrade;

  /// No description provided for @flowLowerBound.
  ///
  /// In zh, this message translates to:
  /// **'下界'**
  String get flowLowerBound;

  /// No description provided for @flowUpperBound.
  ///
  /// In zh, this message translates to:
  /// **'上界'**
  String get flowUpperBound;

  /// No description provided for @flowCategory.
  ///
  /// In zh, this message translates to:
  /// **'种类'**
  String get flowCategory;

  /// No description provided for @flowSelectALevel.
  ///
  /// In zh, this message translates to:
  /// **'请选择等级'**
  String get flowSelectALevel;

  /// No description provided for @flowSelectAVersion.
  ///
  /// In zh, this message translates to:
  /// **'请选择版本'**
  String get flowSelectAVersion;

  /// No description provided for @flowSelectAGenre.
  ///
  /// In zh, this message translates to:
  /// **'请选择流派'**
  String get flowSelectAGenre;

  /// No description provided for @flowTitleType.
  ///
  /// In zh, this message translates to:
  /// **'称号类型'**
  String get flowTitleType;

  /// No description provided for @flowNoMatchingChartDesigners2.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的谱师'**
  String get flowNoMatchingChartDesigners2;

  /// No description provided for @flowNoMatchingComposers.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的曲师'**
  String get flowNoMatchingComposers;

  /// No description provided for @flowSongs2.
  ///
  /// In zh, this message translates to:
  /// **'首'**
  String get flowSongs2;

  /// No description provided for @flowNoSongsMatchThisLevel.
  ///
  /// In zh, this message translates to:
  /// **'当前等级没有匹配的歌曲'**
  String get flowNoSongsMatchThisLevel;

  /// No description provided for @flowNoSongsMatchThisChartDesigner.
  ///
  /// In zh, this message translates to:
  /// **'当前谱师没有匹配的歌曲'**
  String get flowNoSongsMatchThisChartDesigner;

  /// No description provided for @flowNoSongsMatchThisVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本没有匹配的歌曲'**
  String get flowNoSongsMatchThisVersion;

  /// No description provided for @flowNoSongsMatchThisGenre.
  ///
  /// In zh, this message translates to:
  /// **'当前流派没有匹配的歌曲'**
  String get flowNoSongsMatchThisGenre;

  /// No description provided for @flowNoSongsMatchThisComposer.
  ///
  /// In zh, this message translates to:
  /// **'当前曲师没有匹配的歌曲'**
  String get flowNoSongsMatchThisComposer;

  /// No description provided for @flowLvP0P1P2TitleStatistics.
  ///
  /// In zh, this message translates to:
  /// **'Lv.{p0}({p1})的{p2}称号统计'**
  String flowLvP0P1P2TitleStatistics(String p0, String p1, String p2);

  /// No description provided for @flowChartDesignerP0P1P2TitleStatistics.
  ///
  /// In zh, this message translates to:
  /// **'谱师{p0}({p1})的{p2}称号统计'**
  String flowChartDesignerP0P1P2TitleStatistics(
      String p0, String p1, String p2);

  /// No description provided for @flowVersionP0P1P2TitleStatistics.
  ///
  /// In zh, this message translates to:
  /// **'版本{p0}({p1})的{p2}称号统计'**
  String flowVersionP0P1P2TitleStatistics(String p0, String p1, String p2);

  /// No description provided for @flowGenreP0P1P2TitleStatistics.
  ///
  /// In zh, this message translates to:
  /// **'流派{p0}({p1})的{p2}称号统计'**
  String flowGenreP0P1P2TitleStatistics(String p0, String p1, String p2);

  /// No description provided for @flowComposerP0P1P2TitleStatistics.
  ///
  /// In zh, this message translates to:
  /// **'曲师{p0}({p1})的{p2}称号统计'**
  String flowComposerP0P1P2TitleStatistics(String p0, String p1, String p2);

  /// No description provided for @flowFriendCode.
  ///
  /// In zh, this message translates to:
  /// **'好友码'**
  String get flowFriendCode;

  /// No description provided for @flowEnterYourFriendSP02.
  ///
  /// In zh, this message translates to:
  /// **'请输入好友的{p0}'**
  String flowEnterYourFriendSP02(String p0);

  /// No description provided for @flowMeP0.
  ///
  /// In zh, this message translates to:
  /// **'我 · {p0}'**
  String flowMeP0(String p0);

  /// No description provided for @flowMyWins.
  ///
  /// In zh, this message translates to:
  /// **'我赢'**
  String get flowMyWins;

  /// No description provided for @flowFriendSWins.
  ///
  /// In zh, this message translates to:
  /// **'好友赢'**
  String get flowFriendSWins;

  /// No description provided for @flowFriend.
  ///
  /// In zh, this message translates to:
  /// **'好友'**
  String get flowFriend;

  /// No description provided for @flowFirstCharacter.
  ///
  /// In zh, this message translates to:
  /// **'首字'**
  String get flowFirstCharacter;

  /// No description provided for @flowSelectAFirstCharacter.
  ///
  /// In zh, this message translates to:
  /// **'请选择首字'**
  String get flowSelectAFirstCharacter;

  /// No description provided for @flowNoSongsMatchThisDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'当前难度没有匹配的歌曲'**
  String get flowNoSongsMatchThisDifficulty;

  /// No description provided for @flowByAverageAchievement.
  ///
  /// In zh, this message translates to:
  /// **'平均达成率推荐'**
  String get flowByAverageAchievement;

  /// No description provided for @flowByConstantDifference.
  ///
  /// In zh, this message translates to:
  /// **'定数差值推荐'**
  String get flowByConstantDifference;

  /// No description provided for @flowAvgAchievement.
  ///
  /// In zh, this message translates to:
  /// **'平均达成'**
  String get flowAvgAchievement;

  /// No description provided for @flowConstantDifference.
  ///
  /// In zh, this message translates to:
  /// **'定数差值'**
  String get flowConstantDifference;

  /// No description provided for @flowPersonalBestP0.
  ///
  /// In zh, this message translates to:
  /// **'个人最佳 {p0}%'**
  String flowPersonalBestP0(String p0);

  /// No description provided for @flowLast30Days.
  ///
  /// In zh, this message translates to:
  /// **'近 30 天'**
  String get flowLast30Days;

  /// No description provided for @flowLast90Days.
  ///
  /// In zh, this message translates to:
  /// **'近 90 天'**
  String get flowLast90Days;

  /// No description provided for @flowLimitP0TheoreticalValueUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'上限 {p0}（理论值未取到）'**
  String flowLimitP0TheoreticalValueUnavailable(String p0);

  /// No description provided for @flowCouldNotLoadImprovementHistoryP0.
  ///
  /// In zh, this message translates to:
  /// **'读取提升历史失败：{p0}'**
  String flowCouldNotLoadImprovementHistoryP0(String p0);

  /// No description provided for @flowChangesAreRecordedAutomaticallyAfterYourScores.
  ///
  /// In zh, this message translates to:
  /// **'成功刷新自己的成绩时自动记录，水鱼、落雪和 AWMC NET 按数据源与账号分别保存。\n\n首次没有旧成绩可比时仅建立基线；刷新无变化不新增记录。当天同一谱面的多次变化合成一张卡，展示首次变化前到最新值。\n\n按刷新时的本地日期归档，时间代表发现变化的时间，并非实际游玩时间。卡片按前后值标为成绩提升、成绩回退、成绩无变化，或有升有降的成绩变化；首次出现的谱面另注明首次记录。\n\nRating 是该谱面的 Rating，不代表总 Rating 的增量。历史仅在本机保存，不会自动回填启用前的旧成绩。'**
  String get flowChangesAreRecordedAutomaticallyAfterYourScores;

  /// No description provided for @flowNoScoreImprovementRecordsYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有成绩提升记录'**
  String get flowNoScoreImprovementRecordsYet;

  /// No description provided for @flowNoMatchingRecords.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的记录'**
  String get flowNoMatchingRecords;

  /// No description provided for @flowBestScoresThatChangeAfterASuccessful.
  ///
  /// In zh, this message translates to:
  /// **'成功刷新后，发生变化的最佳成绩会出现在这里。'**
  String get flowBestScoresThatChangeAfterASuccessful;

  /// No description provided for @flowTryAnotherKeywordOrDate.
  ///
  /// In zh, this message translates to:
  /// **'试试其他关键词或日期。'**
  String get flowTryAnotherKeywordOrDate;

  /// No description provided for @flowCouldNotLoad.
  ///
  /// In zh, this message translates to:
  /// **'加载失败'**
  String get flowCouldNotLoad;

  /// No description provided for @flowRequestFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'请求失败 ({p0})'**
  String flowRequestFailedP0(String p0);

  /// No description provided for @flowNetworkErrorP0.
  ///
  /// In zh, this message translates to:
  /// **'网络错误: {p0}'**
  String flowNetworkErrorP0(String p0);

  /// No description provided for @flowP0MinutesAgo2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}分钟前'**
  String flowP0MinutesAgo2(String p0);

  /// No description provided for @flowP0HoursAgo2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}小时前'**
  String flowP0HoursAgo2(String p0);

  /// No description provided for @flowP0DaysAgo2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}天前'**
  String flowP0DaysAgo2(String p0);

  /// No description provided for @flowP0User.
  ///
  /// In zh, this message translates to:
  /// **'{p0}用户'**
  String flowP0User(String p0);

  /// No description provided for @flowCouldNotSaveSnapshotP0.
  ///
  /// In zh, this message translates to:
  /// **'保存快照失败: {p0}'**
  String flowCouldNotSaveSnapshotP0(String p0);

  /// No description provided for @flowHighestConstantsFromOlderVersions.
  ///
  /// In zh, this message translates to:
  /// **'非当前版本最高定数'**
  String get flowHighestConstantsFromOlderVersions;

  /// No description provided for @flowBestScoresFromOlderVersions.
  ///
  /// In zh, this message translates to:
  /// **'非当前版本最好成绩'**
  String get flowBestScoresFromOlderVersions;

  /// No description provided for @flowHighestConstantsFromThisVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本最高定数'**
  String get flowHighestConstantsFromThisVersion;

  /// No description provided for @flowBestScoresFromThisVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本最好成绩'**
  String get flowBestScoresFromThisVersion;

  /// No description provided for @flowPattern.
  ///
  /// In zh, this message translates to:
  /// **'配置'**
  String get flowPattern;

  /// No description provided for @flowEvaluation.
  ///
  /// In zh, this message translates to:
  /// **'评价'**
  String get flowEvaluation;

  /// No description provided for @flowModeATakeTheTop50Charts.
  ///
  /// In zh, this message translates to:
  /// **'模式A：不分类Best35和Best15，直接获取拟合定数下的Rating前50的谱面'**
  String get flowModeATakeTheTop50Charts;

  /// No description provided for @flowModeBReplaceConstantsInYourOfficial.
  ///
  /// In zh, this message translates to:
  /// **'模式B：将您的Best35和Best15中的所有谱面的定数都替换为其拟合定数，然后计算Rating并降序排序'**
  String get flowModeBReplaceConstantsInYourOfficial;

  /// No description provided for @flowModeCTakeTheTop35Older.
  ///
  /// In zh, this message translates to:
  /// **'模式C：在非当前版本中取拟合定数下的Rating前35的谱面，在当前版本中取拟合定数下Rating前15的谱面'**
  String get flowModeCTakeTheTop35Older;

  /// No description provided for @flowTop35FromOlderVersions.
  ///
  /// In zh, this message translates to:
  /// **'非当前版本前 35'**
  String get flowTop35FromOlderVersions;

  /// No description provided for @flowTop15FromThisVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本前 15'**
  String get flowTop15FromThisVersion;

  /// No description provided for @flowP0ChartsHaveNoFittedConstantOfficial.
  ///
  /// In zh, this message translates to:
  /// **'{p0}首暂无拟合定数，按照官方定数计算'**
  String flowP0ChartsHaveNoFittedConstantOfficial(String p0);

  /// No description provided for @flowIncludesP0.
  ///
  /// In zh, this message translates to:
  /// **'包含: {p0}'**
  String flowIncludesP0(String p0);

  /// No description provided for @flowChartDesigner50P0.
  ///
  /// In zh, this message translates to:
  /// **'谱师50 - {p0}'**
  String flowChartDesigner50P0(String p0);

  /// No description provided for @flowVersion50P0.
  ///
  /// In zh, this message translates to:
  /// **'版本50 - {p0}'**
  String flowVersion50P0(String p0);

  /// No description provided for @flowGenre50P0.
  ///
  /// In zh, this message translates to:
  /// **'流派50 - {p0}'**
  String flowGenre50P0(String p0);

  /// No description provided for @flowStar50P0.
  ///
  /// In zh, this message translates to:
  /// **'星数50 - {p0}'**
  String flowStar50P0(String p0);

  /// No description provided for @flowTag50P0.
  ///
  /// In zh, this message translates to:
  /// **'标签50 - {p0}'**
  String flowTag50P0(String p0);

  /// No description provided for @flowPersonalizedBest50P0.
  ///
  /// In zh, this message translates to:
  /// **'个性化Best50 - {p0}'**
  String flowPersonalizedBest50P0(String p0);

  /// No description provided for @flowChartDesigner50P0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'谱师50 - {p0} 统计'**
  String flowChartDesigner50P0Statistics(String p0);

  /// No description provided for @flowVersion50P0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'版本50 - {p0} 统计'**
  String flowVersion50P0Statistics(String p0);

  /// No description provided for @flowGenre50P0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'流派50 - {p0} 统计'**
  String flowGenre50P0Statistics(String p0);

  /// No description provided for @flowStar50P0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'星数50 - {p0} 统计'**
  String flowStar50P0Statistics(String p0);

  /// No description provided for @flowTag50P0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'标签50 - {p0} 统计'**
  String flowTag50P0Statistics(String p0);

  /// No description provided for @flowP0Statistics.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 统计'**
  String flowP0Statistics(String p0);

  /// No description provided for @flowPersonalizedFittedBest50P0.
  ///
  /// In zh, this message translates to:
  /// **'个性化拟合Best50 - {p0}'**
  String flowPersonalizedFittedBest50P0(String p0);

  /// No description provided for @flowTagP0P1ChartsTop50By.
  ///
  /// In zh, this message translates to:
  /// **'标签：{p0} · 共{p1}张谱面 · 在拟合定数下计算单曲Rating，取前50的谱面'**
  String flowTagP0P1ChartsTop50By(String p0, String p1);

  /// No description provided for @flowAverage.
  ///
  /// In zh, this message translates to:
  /// **'平均'**
  String get flowAverage;

  /// No description provided for @flowOlderVersions.
  ///
  /// In zh, this message translates to:
  /// **'非当前版本'**
  String get flowOlderVersions;

  /// No description provided for @flowCurrentVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本'**
  String get flowCurrentVersion;

  /// No description provided for @flowP0InvalidEntriesAchievementOrDXScore.
  ///
  /// In zh, this message translates to:
  /// **'⚠ 存在 {p0} 条非法数据（达成率或 DX 分数超过谱面上限）'**
  String flowP0InvalidEntriesAchievementOrDXScore(String p0);

  /// No description provided for @flowEG1005.
  ///
  /// In zh, this message translates to:
  /// **'如 100.5'**
  String get flowEG1005;

  /// No description provided for @flowEG3000.
  ///
  /// In zh, this message translates to:
  /// **'如 3000'**
  String get flowEG3000;

  /// No description provided for @flowEnterAchievement.
  ///
  /// In zh, this message translates to:
  /// **'请输入达成率'**
  String get flowEnterAchievement;

  /// No description provided for @flowDifficultyP03.
  ///
  /// In zh, this message translates to:
  /// **'难度{p0}'**
  String flowDifficultyP03(String p0);

  /// No description provided for @flowRADescending.
  ///
  /// In zh, this message translates to:
  /// **'RA 降序'**
  String get flowRADescending;

  /// No description provided for @flowRAAscending.
  ///
  /// In zh, this message translates to:
  /// **'RA 升序'**
  String get flowRAAscending;

  /// No description provided for @flowConstantDescending.
  ///
  /// In zh, this message translates to:
  /// **'定数 降序'**
  String get flowConstantDescending;

  /// No description provided for @flowConstantAscending.
  ///
  /// In zh, this message translates to:
  /// **'定数 升序'**
  String get flowConstantAscending;

  /// No description provided for @flowFilled.
  ///
  /// In zh, this message translates to:
  /// **'已填写'**
  String get flowFilled;

  /// No description provided for @flowCouldNotLoadP0.
  ///
  /// In zh, this message translates to:
  /// **'加载失败: {p0}'**
  String flowCouldNotLoadP0(String p0);

  /// No description provided for @flowModeATop50ByFittedRating.
  ///
  /// In zh, this message translates to:
  /// **'模式A：不分类，按拟合 Rating 取前50'**
  String get flowModeATop50ByFittedRating;

  /// No description provided for @flowModeBRecalculateOfficialBest35Best15Using.
  ///
  /// In zh, this message translates to:
  /// **'模式B：按官方 Best35/Best15 替换拟合定数重算'**
  String get flowModeBRecalculateOfficialBest35Best15Using;

  /// No description provided for @flowModeCTop35OlderChartsAnd.
  ///
  /// In zh, this message translates to:
  /// **'模式C：非新曲取前35，新曲取前15'**
  String get flowModeCTop35OlderChartsAnd;

  /// No description provided for @flow6MaximumReached.
  ///
  /// In zh, this message translates to:
  /// **'✦ 6 已满'**
  String get flow6MaximumReached;

  /// No description provided for @flowCouldNotLoadLeaderboardData.
  ///
  /// In zh, this message translates to:
  /// **'加载排行榜数据失败'**
  String get flowCouldNotLoadLeaderboardData;

  /// No description provided for @flowAchievementRanking2.
  ///
  /// In zh, this message translates to:
  /// **'达成率排行榜'**
  String get flowAchievementRanking2;

  /// No description provided for @flowDXScoreRanking2.
  ///
  /// In zh, this message translates to:
  /// **'DX分数排行榜'**
  String get flowDXScoreRanking2;

  /// No description provided for @flowCouldNotFetchLeaderboardP0.
  ///
  /// In zh, this message translates to:
  /// **'获取排行榜失败: {p0}'**
  String flowCouldNotFetchLeaderboardP0(String p0);

  /// No description provided for @flowBREAKShareRanking.
  ///
  /// In zh, this message translates to:
  /// **'绝赞占比排行榜'**
  String get flowBREAKShareRanking;

  /// No description provided for @flowSameSongDifficultyGapRanking.
  ///
  /// In zh, this message translates to:
  /// **'同曲难度跨度排行榜'**
  String get flowSameSongDifficultyGapRanking;

  /// No description provided for @flowSLIDEShareRanking.
  ///
  /// In zh, this message translates to:
  /// **'SLIDE 占比排行榜'**
  String get flowSLIDEShareRanking;

  /// No description provided for @flowTOUCHShareRanking.
  ///
  /// In zh, this message translates to:
  /// **'TOUCH 占比排行榜'**
  String get flowTOUCHShareRanking;

  /// No description provided for @flowTAPShareRanking.
  ///
  /// In zh, this message translates to:
  /// **'TAP 占比排行榜'**
  String get flowTAPShareRanking;

  /// No description provided for @flowHOLDShareRanking.
  ///
  /// In zh, this message translates to:
  /// **'HOLD 占比排行榜'**
  String get flowHOLDShareRanking;

  /// No description provided for @flowBREAKCountRanking.
  ///
  /// In zh, this message translates to:
  /// **'绝赞数排行榜'**
  String get flowBREAKCountRanking;

  /// No description provided for @flowNormalChartBREAKCountRanking.
  ///
  /// In zh, this message translates to:
  /// **'常规谱绝赞数排行榜'**
  String get flowNormalChartBREAKCountRanking;

  /// No description provided for @flowConstantDifferenceRanking.
  ///
  /// In zh, this message translates to:
  /// **'定数差值排行榜'**
  String get flowConstantDifferenceRanking;

  /// No description provided for @flowMASTERReMASTERConstantDifferenceRanking.
  ///
  /// In zh, this message translates to:
  /// **'MASTER/Re:MASTER定数差值排行榜'**
  String get flowMASTERReMASTERConstantDifferenceRanking;

  /// No description provided for @flowEXPERTConstantDifferenceRanking.
  ///
  /// In zh, this message translates to:
  /// **'EXPERT定数差值排行榜'**
  String get flowEXPERTConstantDifferenceRanking;

  /// No description provided for @flowSampleCountRanking.
  ///
  /// In zh, this message translates to:
  /// **'样本总数排行榜'**
  String get flowSampleCountRanking;

  /// No description provided for @flowNoteCountRanking.
  ///
  /// In zh, this message translates to:
  /// **'物量排行榜'**
  String get flowNoteCountRanking;

  /// No description provided for @flowMASTERReMASTERAverageAchievementRanking.
  ///
  /// In zh, this message translates to:
  /// **'MASTER/Re:MASTER平均达成率排行榜'**
  String get flowMASTERReMASTERAverageAchievementRanking;

  /// No description provided for @flowEXPERTAverageAchievementRanking.
  ///
  /// In zh, this message translates to:
  /// **'EXPERT平均达成率排行榜'**
  String get flowEXPERTAverageAchievementRanking;

  /// No description provided for @flowBPMRanking.
  ///
  /// In zh, this message translates to:
  /// **'BPM排行榜'**
  String get flowBPMRanking;

  /// No description provided for @flowBREAKShare.
  ///
  /// In zh, this message translates to:
  /// **'绝赞占比'**
  String get flowBREAKShare;

  /// No description provided for @flowConstantGap.
  ///
  /// In zh, this message translates to:
  /// **'定数跨度'**
  String get flowConstantGap;

  /// No description provided for @flowSLIDEShare.
  ///
  /// In zh, this message translates to:
  /// **'SLIDE 占比'**
  String get flowSLIDEShare;

  /// No description provided for @flowTOUCHShare.
  ///
  /// In zh, this message translates to:
  /// **'TOUCH 占比'**
  String get flowTOUCHShare;

  /// No description provided for @flowTAPShare.
  ///
  /// In zh, this message translates to:
  /// **'TAP 占比'**
  String get flowTAPShare;

  /// No description provided for @flowHOLDShare.
  ///
  /// In zh, this message translates to:
  /// **'HOLD 占比'**
  String get flowHOLDShare;

  /// No description provided for @flowBREAKCount.
  ///
  /// In zh, this message translates to:
  /// **'绝赞数'**
  String get flowBREAKCount;

  /// No description provided for @flowSampleCount.
  ///
  /// In zh, this message translates to:
  /// **'样本总数'**
  String get flowSampleCount;

  /// No description provided for @flowRankByBREAKCountOrderCanBe.
  ///
  /// In zh, this message translates to:
  /// **'按谱面绝赞数量排名（可切换正反向）'**
  String get flowRankByBREAKCountOrderCanBe;

  /// No description provided for @flowRankByBREAKCountExcludingUTAGEOrder.
  ///
  /// In zh, this message translates to:
  /// **'绝赞数排行榜，但宴会场不参与（可切换正反向）'**
  String get flowRankByBREAKCountExcludingUTAGEOrder;

  /// No description provided for @flowBREAKCountTotalNotesRankedAsA.
  ///
  /// In zh, this message translates to:
  /// **'绝赞数 ÷ 总物量，以百分比排名（可切换正反向）'**
  String get flowBREAKCountTotalNotesRankedAsA;

  /// No description provided for @flowTAPCountTotalNotesIncludesSTDX.
  ///
  /// In zh, this message translates to:
  /// **'TAP 数 ÷ 总物量，ST/DX/UT 均参与（可切换正反向）'**
  String get flowTAPCountTotalNotesIncludesSTDX;

  /// No description provided for @flowHOLDCountTotalNotesIncludesSTDX.
  ///
  /// In zh, this message translates to:
  /// **'HOLD 数 ÷ 总物量，ST/DX/UT 均参与（可切换正反向）'**
  String get flowHOLDCountTotalNotesIncludesSTDX;

  /// No description provided for @flowSLIDECountTotalNotesIncludesSTDX.
  ///
  /// In zh, this message translates to:
  /// **'SLIDE 数 ÷ 总物量，ST/DX/UT 均参与（可切换正反向）'**
  String get flowSLIDECountTotalNotesIncludesSTDX;

  /// No description provided for @flowTOUCHCountTotalNotesIncludesDXUT.
  ///
  /// In zh, this message translates to:
  /// **'TOUCH 数 ÷ 总物量，DX/UT 参与，ST 不参与（可切换正反向）'**
  String get flowTOUCHCountTotalNotesIncludesDXUT;

  /// No description provided for @flowOfficialConstantGapForEXPERTMASTERAnd.
  ///
  /// In zh, this message translates to:
  /// **'同曲 EXPERT→MASTER、MASTER→Re:MASTER 的官方定数差（后者减前者，可切换正反向）'**
  String get flowOfficialConstantGapForEXPERTMASTERAnd;

  /// No description provided for @flowRankByFittedMinusOfficialConstantOrder.
  ///
  /// In zh, this message translates to:
  /// **'拟合定数与官方定数差值排名（可切换正反向）'**
  String get flowRankByFittedMinusOfficialConstantOrder;

  /// No description provided for @flowMASTERReMASTEROnlyOrderCanBe.
  ///
  /// In zh, this message translates to:
  /// **'只统计MASTER/Re:MASTER难度（可切换正反向）'**
  String get flowMASTERReMASTEROnlyOrderCanBe;

  /// No description provided for @flowEXPERTOnlyOrderCanBeReversed.
  ///
  /// In zh, this message translates to:
  /// **'只统计EXPERT难度（可切换正反向）'**
  String get flowEXPERTOnlyOrderCanBeReversed;

  /// No description provided for @flowRankByTotalPlayerSamplesOrderCan.
  ///
  /// In zh, this message translates to:
  /// **'玩家样本总量排名（可切换正反向）'**
  String get flowRankByTotalPlayerSamplesOrderCan;

  /// No description provided for @flowRankByTheTotalOfAllFive.
  ///
  /// In zh, this message translates to:
  /// **'五种note总数排名（可切换正反向）'**
  String get flowRankByTheTotalOfAllFive;

  /// No description provided for @flowRankByAverageAchievementOrderCanBe.
  ///
  /// In zh, this message translates to:
  /// **'按平均达成率排名（可切换正反向）'**
  String get flowRankByAverageAchievementOrderCanBe;

  /// No description provided for @flowRankBySongBPMOrderCanBe.
  ///
  /// In zh, this message translates to:
  /// **'按歌曲BPM排名（可切换正反向）'**
  String get flowRankBySongBPMOrderCanBe;

  /// No description provided for @flowEnterABVID.
  ///
  /// In zh, this message translates to:
  /// **'请输入 BV 号'**
  String get flowEnterABVID;

  /// No description provided for @flowInvalidBVIDExpectedBVFollowedBy.
  ///
  /// In zh, this message translates to:
  /// **'BV 号格式不正确（应为 BV + 10位字符）'**
  String get flowInvalidBVIDExpectedBVFollowedBy;

  /// No description provided for @flowCheckFailedVideoInformationUnavailableTheBV.
  ///
  /// In zh, this message translates to:
  /// **'校验失败: 无法获取视频信息（BV 号可能不存在）'**
  String get flowCheckFailedVideoInformationUnavailableTheBV;

  /// No description provided for @flowVerifiedVideoTitleP0.
  ///
  /// In zh, this message translates to:
  /// **'校验通过！视频标题: \"{p0}\"'**
  String flowVerifiedVideoTitleP0(String p0);

  /// No description provided for @flowCheckFailedVideoTitleP0DoesNot.
  ///
  /// In zh, this message translates to:
  /// **'校验失败: 视频标题 \"{p0}\" 不包含歌曲名 \"{p1}\"'**
  String flowCheckFailedVideoTitleP0DoesNot(String p0, String p1);

  /// No description provided for @flowVerificationErrorP0.
  ///
  /// In zh, this message translates to:
  /// **'校验异常: {p0}'**
  String flowVerificationErrorP0(String p0);

  /// No description provided for @flowSongPV.
  ///
  /// In zh, this message translates to:
  /// **'歌曲 PV'**
  String get flowSongPV;

  /// No description provided for @flowPlayThisChartAtLeastOnceBefore.
  ///
  /// In zh, this message translates to:
  /// **'至少游玩过一次该谱面才能参与打分'**
  String get flowPlayThisChartAtLeastOnceBefore;

  /// No description provided for @flowInvalidScorePleaseCheckIt.
  ///
  /// In zh, this message translates to:
  /// **'成绩不合法，请检查'**
  String get flowInvalidScorePleaseCheckIt;

  /// No description provided for @flowContentCannotBeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'内容不能为空'**
  String get flowContentCannotBeEmpty;

  /// No description provided for @flowCommentsCannotExceed500Characters.
  ///
  /// In zh, this message translates to:
  /// **'评论内容不能超过500字'**
  String get flowCommentsCannotExceed500Characters;

  /// No description provided for @flowSending.
  ///
  /// In zh, this message translates to:
  /// **'发送中...'**
  String get flowSending;

  /// No description provided for @songChartConfirmationBilibili.
  ///
  /// In zh, this message translates to:
  /// **'跳转到B站查看谱面确认'**
  String get songChartConfirmationBilibili;

  /// No description provided for @songChartPlaybackInApp.
  ///
  /// In zh, this message translates to:
  /// **'渲染谱面'**
  String get songChartPlaybackInApp;

  /// No description provided for @announcementCenter.
  ///
  /// In zh, this message translates to:
  /// **'公告中心'**
  String get announcementCenter;

  /// No description provided for @announcementCenterSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看服务公告与项目动态'**
  String get announcementCenterSubtitle;

  /// No description provided for @announcementDetail.
  ///
  /// In zh, this message translates to:
  /// **'公告详情'**
  String get announcementDetail;

  /// No description provided for @announcementEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无公告'**
  String get announcementEmpty;

  /// No description provided for @announcementLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'公告加载失败'**
  String get announcementLoadFailed;

  /// No description provided for @announcementLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get announcementLoadMore;

  /// No description provided for @flowOpenBilibili2.
  ///
  /// In zh, this message translates to:
  /// **'跳转到B站'**
  String get flowOpenBilibili2;

  /// No description provided for @flowRelatedCollectiblesP0.
  ///
  /// In zh, this message translates to:
  /// **'相关收藏品 {p0}'**
  String flowRelatedCollectiblesP0(String p0);

  /// No description provided for @flowMyScoreP0.
  ///
  /// In zh, this message translates to:
  /// **'我的成绩 · {p0}'**
  String flowMyScoreP0(String p0);

  /// No description provided for @flowPlayedP0Times.
  ///
  /// In zh, this message translates to:
  /// **'游玩 {p0} 次'**
  String flowPlayedP0Times(String p0);

  /// No description provided for @flowFittedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'拟合 {p0}{p1}'**
  String flowFittedP0P1(String p0, String p1);

  /// No description provided for @flowDuration3.
  ///
  /// In zh, this message translates to:
  /// **'时长'**
  String get flowDuration3;

  /// No description provided for @flowScoreHistory.
  ///
  /// In zh, this message translates to:
  /// **'成绩历史'**
  String get flowScoreHistory;

  /// No description provided for @flowData.
  ///
  /// In zh, this message translates to:
  /// **'数据'**
  String get flowData;

  /// No description provided for @flowCommunity.
  ///
  /// In zh, this message translates to:
  /// **'社区'**
  String get flowCommunity;

  /// No description provided for @flowTools.
  ///
  /// In zh, this message translates to:
  /// **'工具'**
  String get flowTools;

  /// No description provided for @flowTrueBREAKTAP.
  ///
  /// In zh, this message translates to:
  /// **'真绝赞TAP'**
  String get flowTrueBREAKTAP;

  /// No description provided for @flowTrueBREAKHOLD.
  ///
  /// In zh, this message translates to:
  /// **'真绝赞HOLD'**
  String get flowTrueBREAKHOLD;

  /// No description provided for @flowProtectedBREAK.
  ///
  /// In zh, this message translates to:
  /// **'保护套绝赞'**
  String get flowProtectedBREAK;

  /// No description provided for @flowBREAKStar.
  ///
  /// In zh, this message translates to:
  /// **'绝赞星星'**
  String get flowBREAKStar;

  /// No description provided for @flowCategory2.
  ///
  /// In zh, this message translates to:
  /// **'类别'**
  String get flowCategory2;

  /// No description provided for @flowTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 '**
  String get flowTotal;

  /// No description provided for @flowSSSAllowance.
  ///
  /// In zh, this message translates to:
  /// **'SSS+ 容错'**
  String get flowSSSAllowance;

  /// No description provided for @flowSSSAllowance2.
  ///
  /// In zh, this message translates to:
  /// **'SSS 容错'**
  String get flowSSSAllowance2;

  /// No description provided for @flowChartTagsReferenceOnly.
  ///
  /// In zh, this message translates to:
  /// **'谱面标签(仅供参考)'**
  String get flowChartTagsReferenceOnly;

  /// No description provided for @flowPreview.
  ///
  /// In zh, this message translates to:
  /// **'试听'**
  String get flowPreview;

  /// No description provided for @flowMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get flowMore;

  /// No description provided for @flowViewChartCode.
  ///
  /// In zh, this message translates to:
  /// **'查看谱面代码'**
  String get flowViewChartCode;

  /// No description provided for @flowUTAGESongsAreExcludedFromBest50.
  ///
  /// In zh, this message translates to:
  /// **'宴会场歌曲不参与Best50'**
  String get flowUTAGESongsAreExcludedFromBest50;

  /// No description provided for @flowThisChartIsAlreadyWithinP0With.
  ///
  /// In zh, this message translates to:
  /// **'该谱面已在{p0}区间内且无提升空间'**
  String flowThisChartIsAlreadyWithinP0With(String p0);

  /// No description provided for @flowThisChartCannotEnterP0.
  ///
  /// In zh, this message translates to:
  /// **'该谱面无法进入{p0}'**
  String flowThisChartCannotEnterP0(String p0);

  /// No description provided for @flowReachP0ToP1P2.
  ///
  /// In zh, this message translates to:
  /// **'推到 {p0}% 可{p1} {p2}'**
  String flowReachP0ToP1P2(String p0, String p1, String p2);

  /// No description provided for @flowEnter.
  ///
  /// In zh, this message translates to:
  /// **'进入'**
  String get flowEnter;

  /// No description provided for @flowThisChartHasRAP0ReachingThe.
  ///
  /// In zh, this message translates to:
  /// **'这张谱面当前 RA {p0}，推到下面的达成率时 {p1} 总分能加：'**
  String flowThisChartHasRAP0ReachingThe(String p0, String p1);

  /// No description provided for @flowThisChartIsNotInP0The.
  ///
  /// In zh, this message translates to:
  /// **'这张谱面还不在 {p0}，末位是 RA {p1}。推到下面的达成率替换末位后，总分能加：'**
  String flowThisChartIsNotInP0The(String p0, String p1);

  /// No description provided for @flowP0BaseP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}(基准 {p1})'**
  String flowP0BaseP1(String p0, String p1);

  /// No description provided for @flowUserUpload.
  ///
  /// In zh, this message translates to:
  /// **'用户上传'**
  String get flowUserUpload;

  /// No description provided for @flowRedisCache.
  ///
  /// In zh, this message translates to:
  /// **'Redis 缓存'**
  String get flowRedisCache;

  /// No description provided for @flowAutomaticLookup.
  ///
  /// In zh, this message translates to:
  /// **'自动获取'**
  String get flowAutomaticLookup;

  /// No description provided for @flowUnknownType.
  ///
  /// In zh, this message translates to:
  /// **'未知类型'**
  String get flowUnknownType;

  /// No description provided for @flowCountCannotBeNegative.
  ///
  /// In zh, this message translates to:
  /// **'数量不能为负数'**
  String get flowCountCannotBeNegative;

  /// No description provided for @flowPlayedCountP0CannotExceedTheTotal.
  ///
  /// In zh, this message translates to:
  /// **'已打出总数（{p0}）不能超过BREAK总数（{p1}）'**
  String flowPlayedCountP0CannotExceedTheTotal(String p0, String p1);

  /// No description provided for @flowBREAKLossIsP0BeyondTheSS.
  ///
  /// In zh, this message translates to:
  /// **'BREAK损失已达{p0}%，超过SS(-2%)上限，无法继续容错'**
  String flowBREAKLossIsP0BeyondTheSS(String p0);

  /// No description provided for @flowP0DaysApart.
  ///
  /// In zh, this message translates to:
  /// **'(相差{p0}天)'**
  String flowP0DaysApart(String p0);

  /// No description provided for @flowFirstReleaseP0.
  ///
  /// In zh, this message translates to:
  /// **'首次上线{p0}'**
  String flowFirstReleaseP0(String p0);

  /// No description provided for @flowBase.
  ///
  /// In zh, this message translates to:
  /// **'基准'**
  String get flowBase;

  /// No description provided for @flowProtectedNOTEDistribution.
  ///
  /// In zh, this message translates to:
  /// **'保护套 NOTE 分布'**
  String get flowProtectedNOTEDistribution;

  /// No description provided for @flowProtectedTAP.
  ///
  /// In zh, this message translates to:
  /// **'保护套TAP'**
  String get flowProtectedTAP;

  /// No description provided for @flowProtectedHOLD.
  ///
  /// In zh, this message translates to:
  /// **'保护套HOLD'**
  String get flowProtectedHOLD;

  /// No description provided for @flowUnprotectedNOTEDistribution.
  ///
  /// In zh, this message translates to:
  /// **'无保护套 NOTE 分布'**
  String get flowUnprotectedNOTEDistribution;

  /// No description provided for @flowUnprotectedTAP.
  ///
  /// In zh, this message translates to:
  /// **'无保护套TAP'**
  String get flowUnprotectedTAP;

  /// No description provided for @flowUnprotectedHOLD.
  ///
  /// In zh, this message translates to:
  /// **'无保护套HOLD'**
  String get flowUnprotectedHOLD;

  /// No description provided for @flowTwoColumns.
  ///
  /// In zh, this message translates to:
  /// **'双列'**
  String get flowTwoColumns;

  /// No description provided for @flowOneColumn.
  ///
  /// In zh, this message translates to:
  /// **'单列'**
  String get flowOneColumn;

  /// No description provided for @flowP00Songs.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 0 首'**
  String flowP00Songs(String p0);

  /// No description provided for @flowP0P1SongsMinP2AvgP3.
  ///
  /// In zh, this message translates to:
  /// **'{p0} {p1} 首 · 最低 {p2} · 平均 {p3} · 点卡片看推分空间'**
  String flowP0P1SongsMinP2AvgP3(String p0, String p1, String p2, String p3);

  /// No description provided for @flowSongLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'已到单曲上限'**
  String get flowSongLimitReached;

  /// No description provided for @flowChartHistoryCouldNotReadChartHistoryIgnored.
  ///
  /// In zh, this message translates to:
  /// **'[ChartHistory] 读取谱面历史失败（忽略）: {p0}'**
  String flowChartHistoryCouldNotReadChartHistoryIgnored(String p0);

  /// No description provided for @flowP0AchievementP1P2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}\n达成率 {p1}%{p2}'**
  String flowP0AchievementP1P2(String p0, String p1, String p2);

  /// No description provided for @flowDXScoreP03.
  ///
  /// In zh, this message translates to:
  /// **' · DX分数 {p0}'**
  String flowDXScoreP03(String p0);

  /// No description provided for @flow1DataPoint.
  ///
  /// In zh, this message translates to:
  /// **'1 个记录点'**
  String get flow1DataPoint;

  /// No description provided for @flowP0Changes.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 次变化'**
  String flowP0Changes(String p0);

  /// No description provided for @flowDXScoreOfMaximum.
  ///
  /// In zh, this message translates to:
  /// **'DX分数（占满分%）'**
  String get flowDXScoreOfMaximum;

  /// No description provided for @flowP0AchievementP1DXScoreP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}\n达成率 {p1}%\nDX分数 {p2}'**
  String flowP0AchievementP1DXScoreP2(String p0, String p1, String p2);

  /// No description provided for @flowChartLimit.
  ///
  /// In zh, this message translates to:
  /// **'谱面上限'**
  String get flowChartLimit;

  /// No description provided for @flowDeleteThisDataPoint2.
  ///
  /// In zh, this message translates to:
  /// **'删除这个记录点'**
  String get flowDeleteThisDataPoint2;

  /// No description provided for @flowPlayerBriefProfile.
  ///
  /// In zh, this message translates to:
  /// **'玩家简要信息'**
  String get flowPlayerBriefProfile;

  /// No description provided for @flowBriefProfileUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取简要信息'**
  String get flowBriefProfileUnavailable;

  /// No description provided for @flowLoadingBriefProfile.
  ///
  /// In zh, this message translates to:
  /// **'正在读取简要信息…'**
  String get flowLoadingBriefProfile;

  /// No description provided for @flowNoBackgroundSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置背景'**
  String get flowNoBackgroundSet;

  /// No description provided for @flowLoadingBackground.
  ///
  /// In zh, this message translates to:
  /// **'背景加载中'**
  String get flowLoadingBackground;

  /// No description provided for @flowBackgroundUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'背景暂不可用'**
  String get flowBackgroundUnavailable;

  /// No description provided for @flowNoNameplateSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置姓名框'**
  String get flowNoNameplateSet;

  /// No description provided for @flowLoadingNameplate.
  ///
  /// In zh, this message translates to:
  /// **'姓名框加载中'**
  String get flowLoadingNameplate;

  /// No description provided for @flowNameplateUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'姓名框暂不可用'**
  String get flowNameplateUnavailable;

  /// No description provided for @flowTitleP0.
  ///
  /// In zh, this message translates to:
  /// **'称号 #{p0}'**
  String flowTitleP0(String p0);

  /// No description provided for @flowNotAttempted.
  ///
  /// In zh, this message translates to:
  /// **'未挑战'**
  String get flowNotAttempted;

  /// No description provided for @flowRedPass.
  ///
  /// In zh, this message translates to:
  /// **'赤合格'**
  String get flowRedPass;

  /// No description provided for @flowEnterAValidTotalAchievement.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的总达成率'**
  String get flowEnterAValidTotalAchievement;

  /// No description provided for @flowTotalAchievementMustBeBetween0And.
  ///
  /// In zh, this message translates to:
  /// **'总达成率必须在 0～404% 之间'**
  String get flowTotalAchievementMustBeBetween0And;

  /// No description provided for @flowTotalAchievementSupportsUpToFourDecimal.
  ///
  /// In zh, this message translates to:
  /// **'总达成率最多保留 4 位小数'**
  String get flowTotalAchievementSupportsUpToFourDecimal;

  /// No description provided for @flowTotal2.
  ///
  /// In zh, this message translates to:
  /// **'总数'**
  String get flowTotal2;

  /// No description provided for @flowByLevel.
  ///
  /// In zh, this message translates to:
  /// **'按等级'**
  String get flowByLevel;

  /// No description provided for @flowByConstant.
  ///
  /// In zh, this message translates to:
  /// **'按定数'**
  String get flowByConstant;

  /// No description provided for @flowRegression.
  ///
  /// In zh, this message translates to:
  /// **'回退'**
  String get flowRegression;

  /// No description provided for @flowChange2.
  ///
  /// In zh, this message translates to:
  /// **'变化'**
  String get flowChange2;

  /// No description provided for @flowClosePlaybackModeSelection.
  ///
  /// In zh, this message translates to:
  /// **'关闭播放模式选择'**
  String get flowClosePlaybackModeSelection;

  /// No description provided for @flowSequential.
  ///
  /// In zh, this message translates to:
  /// **'顺序播放'**
  String get flowSequential;

  /// No description provided for @flowShuffle.
  ///
  /// In zh, this message translates to:
  /// **'随机播放'**
  String get flowShuffle;

  /// No description provided for @flowRepeatOne.
  ///
  /// In zh, this message translates to:
  /// **'单曲循环'**
  String get flowRepeatOne;

  /// No description provided for @flowTranslationIsUnavailableTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法翻译，请稍后重试'**
  String get flowTranslationIsUnavailableTryAgainLater;

  /// No description provided for @flowTranslationFailedTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'暂时翻译不了。请检查网络，稍后重新打开歌名翻译。'**
  String get flowTranslationFailedTryAgainLater;

  /// No description provided for @flowNumberOfEntries.
  ///
  /// In zh, this message translates to:
  /// **'添加次数'**
  String get flowNumberOfEntries;

  /// No description provided for @flowSourceP02.
  ///
  /// In zh, this message translates to:
  /// **'数据源 {p0}'**
  String flowSourceP02(String p0);

  /// No description provided for @flowGeneratedByChiffonMaiCommunityGroupP0.
  ///
  /// In zh, this message translates to:
  /// **'Generated by ChiffonMai · 交流群 {p0}'**
  String flowGeneratedByChiffonMaiCommunityGroupP0(String p0);

  /// No description provided for @flowExportSuccessful.
  ///
  /// In zh, this message translates to:
  /// **'导出成功'**
  String get flowExportSuccessful;

  /// No description provided for @flowExported.
  ///
  /// In zh, this message translates to:
  /// **'已导出'**
  String get flowExported;

  /// No description provided for @flow50Rows1Column.
  ///
  /// In zh, this message translates to:
  /// **'单列 50 行'**
  String get flow50Rows1Column;

  /// No description provided for @flow1Row50Columns.
  ///
  /// In zh, this message translates to:
  /// **'单行 50 列'**
  String get flow1Row50Columns;

  /// No description provided for @flowZoomOut.
  ///
  /// In zh, this message translates to:
  /// **'缩小'**
  String get flowZoomOut;

  /// No description provided for @flowZoomIn.
  ///
  /// In zh, this message translates to:
  /// **'放大'**
  String get flowZoomIn;

  /// No description provided for @flowFitToWindow.
  ///
  /// In zh, this message translates to:
  /// **'适应窗口'**
  String get flowFitToWindow;

  /// No description provided for @flowMustBeGreaterThan0.
  ///
  /// In zh, this message translates to:
  /// **'必须大于 0'**
  String get flowMustBeGreaterThan0;

  /// No description provided for @flowMustNotExceedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'不得超过 {p0}{p1}'**
  String flowMustNotExceedP0P1(String p0, String p1);

  /// No description provided for @flowLimitP0P1.
  ///
  /// In zh, this message translates to:
  /// **'上限 {p0}（{p1}）'**
  String flowLimitP0P1(String p0, String p1);

  /// No description provided for @flowRatingP0Best35P1Best15P2Average.
  ///
  /// In zh, this message translates to:
  /// **'Rating {p0}\nBest35 {p1} · Best15 {p2}\n平均达成率 {p3}%\n平均DX分数达成率 {p4}%'**
  String flowRatingP0Best35P1Best15P2Average(
      String p0, String p1, String p2, String p3, String p4);

  /// No description provided for @flowTheoreticalBest35HighestConstantsFromOlderVersions.
  ///
  /// In zh, this message translates to:
  /// **'理论Best35 | 非当前版本最高定数'**
  String get flowTheoreticalBest35HighestConstantsFromOlderVersions;

  /// No description provided for @flowBest35BestScoresFromOlderVersions.
  ///
  /// In zh, this message translates to:
  /// **'Best35 | 非当前版本最好成绩'**
  String get flowBest35BestScoresFromOlderVersions;

  /// No description provided for @flowTheoreticalBest15HighestConstantsFromThisVersion.
  ///
  /// In zh, this message translates to:
  /// **'理论Best15 | 当前版本最高定数'**
  String get flowTheoreticalBest15HighestConstantsFromThisVersion;

  /// No description provided for @flowBest15BestScoresFromThisVersion.
  ///
  /// In zh, this message translates to:
  /// **'Best15 | 当前版本最好成绩'**
  String get flowBest15BestScoresFromThisVersion;

  /// No description provided for @flowAverageP02.
  ///
  /// In zh, this message translates to:
  /// **'平均 {p0}'**
  String flowAverageP02(String p0);

  /// No description provided for @flowFittedRatingP0AverageRatingP1Average.
  ///
  /// In zh, this message translates to:
  /// **'拟合 Rating {p0}\n平均 Rating {p1}\n平均达成率 {p2}%\n平均DX分数达成率 {p3}%'**
  String flowFittedRatingP0AverageRatingP1Average(
      String p0, String p1, String p2, String p3);

  /// No description provided for @flowBest50BasedOnFittedConstants.
  ///
  /// In zh, this message translates to:
  /// **'基于拟合难度的Best50'**
  String get flowBest50BasedOnFittedConstants;

  /// No description provided for @flowP0ChartsTotalRatingP1AverageDX.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 张谱面\nRating 合计 {p1}\n平均DX分数达成率 {p2}%'**
  String flowP0ChartsTotalRatingP1AverageDX(String p0, String p1, String p2);

  /// No description provided for @flowAverageRAP0.
  ///
  /// In zh, this message translates to:
  /// **'平均RA {p0}'**
  String flowAverageRAP0(String p0);

  /// No description provided for @flowFittedRatingP0VsThisTagS.
  ///
  /// In zh, this message translates to:
  /// **'拟合 Rating {p0}（较该标签 Best50 {p1}{p2}）\n平均 Rating {p3}\n平均达成率 {p4}%\n平均DX分数达成率 {p5}%'**
  String flowFittedRatingP0VsThisTagS(
      String p0, String p1, String p2, String p3, String p4, String p5);

  /// No description provided for @flowChartType.
  ///
  /// In zh, this message translates to:
  /// **'谱面类型'**
  String get flowChartType;

  /// No description provided for @flowReferenceDuration.
  ///
  /// In zh, this message translates to:
  /// **'参考时长'**
  String get flowReferenceDuration;

  /// No description provided for @flowNOTECountsAndTotalNotes.
  ///
  /// In zh, this message translates to:
  /// **'NOTE 数量与总物量'**
  String get flowNOTECountsAndTotalNotes;

  /// No description provided for @flowBREAKCounts.
  ///
  /// In zh, this message translates to:
  /// **'绝赞数量'**
  String get flowBREAKCounts;

  /// No description provided for @flowTotalNotes.
  ///
  /// In zh, this message translates to:
  /// **'总物量'**
  String get flowTotalNotes;

  /// No description provided for @flowOfficialConstant.
  ///
  /// In zh, this message translates to:
  /// **'官方定数'**
  String get flowOfficialConstant;

  /// No description provided for @flowFittedConstant.
  ///
  /// In zh, this message translates to:
  /// **'拟合定数'**
  String get flowFittedConstant;

  /// No description provided for @flowTotal3.
  ///
  /// In zh, this message translates to:
  /// **'总计'**
  String get flowTotal3;

  /// No description provided for @flowRequestingStoragePermission.
  ///
  /// In zh, this message translates to:
  /// **'请求存储权限...'**
  String get flowRequestingStoragePermission;

  /// No description provided for @flowBuildingExportContent.
  ///
  /// In zh, this message translates to:
  /// **'正在构建导出内容...'**
  String get flowBuildingExportContent;

  /// No description provided for @flowPreloadingImages.
  ///
  /// In zh, this message translates to:
  /// **'正在预加载图片...'**
  String get flowPreloadingImages;

  /// No description provided for @flowRenderingExportContent.
  ///
  /// In zh, this message translates to:
  /// **'正在渲染导出内容...'**
  String get flowRenderingExportContent;

  /// No description provided for @flowGeneratingImage.
  ///
  /// In zh, this message translates to:
  /// **'正在生成图片...'**
  String get flowGeneratingImage;

  /// No description provided for @flowSavingImage.
  ///
  /// In zh, this message translates to:
  /// **'正在保存图片...'**
  String get flowSavingImage;

  /// No description provided for @flowExportComplete.
  ///
  /// In zh, this message translates to:
  /// **'导出完成'**
  String get flowExportComplete;

  /// No description provided for @flowBPMRange.
  ///
  /// In zh, this message translates to:
  /// **'BPM 范围'**
  String get flowBPMRange;

  /// No description provided for @flowBaseBPM.
  ///
  /// In zh, this message translates to:
  /// **'基准 BPM'**
  String get flowBaseBPM;

  /// No description provided for @flowSOrLower.
  ///
  /// In zh, this message translates to:
  /// **'S+以下'**
  String get flowSOrLower;

  /// No description provided for @flowNoCombo.
  ///
  /// In zh, this message translates to:
  /// **'无连击'**
  String get flowNoCombo;

  /// No description provided for @flowNoSync.
  ///
  /// In zh, this message translates to:
  /// **'无同步'**
  String get flowNoSync;

  /// No description provided for @flowCouldNotLoadDataP0.
  ///
  /// In zh, this message translates to:
  /// **'加载数据出错: {p0}'**
  String flowCouldNotLoadDataP0(String p0);

  /// No description provided for @flowUncategorized.
  ///
  /// In zh, this message translates to:
  /// **'未分类'**
  String get flowUncategorized;

  /// No description provided for @flowNarrowPass50.
  ///
  /// In zh, this message translates to:
  /// **'寸50'**
  String get flowNarrowPass50;

  /// No description provided for @flowJustShort50.
  ///
  /// In zh, this message translates to:
  /// **'名刀50/锁血50'**
  String get flowJustShort50;

  /// No description provided for @flowNarrowSSS50.
  ///
  /// In zh, this message translates to:
  /// **'寸鸟加50'**
  String get flowNarrowSSS50;

  /// No description provided for @flowJustShortOfSSS50.
  ///
  /// In zh, this message translates to:
  /// **'锁血鸟加50'**
  String get flowJustShortOfSSS50;

  /// No description provided for @flowNarrowSSS502.
  ///
  /// In zh, this message translates to:
  /// **'寸鸟50'**
  String get flowNarrowSSS502;

  /// No description provided for @flowJustShortOfSSS502.
  ///
  /// In zh, this message translates to:
  /// **'锁血鸟50'**
  String get flowJustShortOfSSS502;

  /// No description provided for @flowChartDesigner50.
  ///
  /// In zh, this message translates to:
  /// **'谱师50'**
  String get flowChartDesigner50;

  /// No description provided for @flowGenre50.
  ///
  /// In zh, this message translates to:
  /// **'流派50'**
  String get flowGenre50;

  /// No description provided for @flowVersion50.
  ///
  /// In zh, this message translates to:
  /// **'版本50'**
  String get flowVersion50;

  /// No description provided for @flowLevel50.
  ///
  /// In zh, this message translates to:
  /// **'等级50'**
  String get flowLevel50;

  /// No description provided for @flowLevel50P0.
  ///
  /// In zh, this message translates to:
  /// **'等级50 - {p0}'**
  String flowLevel50P0(String p0);

  /// No description provided for @flowCategoryLevel50P0.
  ///
  /// In zh, this message translates to:
  /// **'选择类型: 等级50 - {p0}'**
  String flowCategoryLevel50P0(String p0);

  /// No description provided for @flowStar50.
  ///
  /// In zh, this message translates to:
  /// **'星数50'**
  String get flowStar50;

  /// No description provided for @flowTag50.
  ///
  /// In zh, this message translates to:
  /// **'标签50'**
  String get flowTag50;

  /// No description provided for @flowRandom50.
  ///
  /// In zh, this message translates to:
  /// **'随机50'**
  String get flowRandom50;

  /// No description provided for @flowOverreach50.
  ///
  /// In zh, this message translates to:
  /// **'越级50'**
  String get flowOverreach50;

  /// No description provided for @flowDifficulty50.
  ///
  /// In zh, this message translates to:
  /// **'难度50'**
  String get flowDifficulty50;

  /// No description provided for @flowDan.
  ///
  /// In zh, this message translates to:
  /// **'段位'**
  String get flowDan;

  /// No description provided for @flowTrueDan.
  ///
  /// In zh, this message translates to:
  /// **'真段位'**
  String get flowTrueDan;

  /// No description provided for @flowOverallRanking.
  ///
  /// In zh, this message translates to:
  /// **'总排行榜'**
  String get flowOverallRanking;

  /// No description provided for @flowStarBonus.
  ///
  /// In zh, this message translates to:
  /// **'星+'**
  String get flowStarBonus;

  /// No description provided for @flowToNextStar.
  ///
  /// In zh, this message translates to:
  /// **'高一级星-'**
  String get flowToNextStar;

  /// No description provided for @flowPNGLossless.
  ///
  /// In zh, this message translates to:
  /// **'PNG 无损'**
  String get flowPNGLossless;

  /// No description provided for @flowOriginalQuality.
  ///
  /// In zh, this message translates to:
  /// **'原始画质'**
  String get flowOriginalQuality;

  /// No description provided for @flowClearImageSmallerFile.
  ///
  /// In zh, this message translates to:
  /// **'清晰，体积较小'**
  String get flowClearImageSmallerFile;

  /// No description provided for @flowGoodForSharing.
  ///
  /// In zh, this message translates to:
  /// **'适合发送和分享'**
  String get flowGoodForSharing;

  /// No description provided for @flowSmallestFile.
  ///
  /// In zh, this message translates to:
  /// **'体积最小'**
  String get flowSmallestFile;

  /// No description provided for @detailChartBpm.
  ///
  /// In zh, this message translates to:
  /// **'谱面'**
  String get detailChartBpm;

  /// No description provided for @bestDisplayCover.
  ///
  /// In zh, this message translates to:
  /// **'曲绘'**
  String get bestDisplayCover;

  /// No description provided for @bestDisplayTwoColumns.
  ///
  /// In zh, this message translates to:
  /// **'双列'**
  String get bestDisplayTwoColumns;

  /// No description provided for @bestDisplayOneColumn.
  ///
  /// In zh, this message translates to:
  /// **'单列'**
  String get bestDisplayOneColumn;

  /// No description provided for @rankingServiceUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'排行榜服务暂不可用（{code}）'**
  String rankingServiceUnavailable(String code);

  /// No description provided for @rankingInvalidResponse.
  ///
  /// In zh, this message translates to:
  /// **'排行榜响应格式无效'**
  String get rankingInvalidResponse;

  /// No description provided for @ratingFetchFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时看不到评分。请检查网络，稍后重新打开这张谱面。'**
  String get ratingFetchFailed;

  /// No description provided for @commentPostHttpFailed.
  ///
  /// In zh, this message translates to:
  /// **'评论创建失败 ({code})'**
  String commentPostHttpFailed(String code);

  /// No description provided for @commentDeleteHttpFailed.
  ///
  /// In zh, this message translates to:
  /// **'评论删除失败 ({code})'**
  String commentDeleteHttpFailed(String code);

  /// No description provided for @unknownDataSource.
  ///
  /// In zh, this message translates to:
  /// **'未知数据源'**
  String get unknownDataSource;

  /// No description provided for @exportBlackTheme.
  ///
  /// In zh, this message translates to:
  /// **'纯黑'**
  String get exportBlackTheme;

  /// No description provided for @songTabHistory.
  ///
  /// In zh, this message translates to:
  /// **'成绩历史'**
  String get songTabHistory;

  /// No description provided for @songTabCommunity.
  ///
  /// In zh, this message translates to:
  /// **'社区'**
  String get songTabCommunity;

  /// No description provided for @flowUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get flowUnknown;

  /// No description provided for @flowChooseDownloadMethod.
  ///
  /// In zh, this message translates to:
  /// **'选择下载方式'**
  String get flowChooseDownloadMethod;

  /// No description provided for @flowDownloadInBrowser.
  ///
  /// In zh, this message translates to:
  /// **'浏览器下载'**
  String get flowDownloadInBrowser;

  /// No description provided for @flowOpenDownloadPage.
  ///
  /// In zh, this message translates to:
  /// **'打开下载网页'**
  String get flowOpenDownloadPage;

  /// No description provided for @flowDownloadInApp.
  ///
  /// In zh, this message translates to:
  /// **'App 内下载'**
  String get flowDownloadInApp;

  /// No description provided for @flowDownloadInTheBackgroundWhileYouKeep.
  ///
  /// In zh, this message translates to:
  /// **'后台下载，不影响当前使用'**
  String get flowDownloadInTheBackgroundWhileYouKeep;

  /// No description provided for @flowChooseDownloadRoute.
  ///
  /// In zh, this message translates to:
  /// **'选择下载线路'**
  String get flowChooseDownloadRoute;

  /// No description provided for @flowCouldNotConnectToTheServerCheck.
  ///
  /// In zh, this message translates to:
  /// **'无法连接到服务器，请检查网络后重试'**
  String get flowCouldNotConnectToTheServerCheck;

  /// No description provided for @flowYouAreUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'当前已是最新版本'**
  String get flowYouAreUpToDate;

  /// No description provided for @flowCurrentVersionP0BuildP1.
  ///
  /// In zh, this message translates to:
  /// **'当前版本：{p0} (build: {p1})'**
  String flowCurrentVersionP0BuildP1(String p0, String p1);

  /// No description provided for @flowLatestVersionP0BuildP1.
  ///
  /// In zh, this message translates to:
  /// **'最新版本：{p0} (build: {p1})'**
  String flowLatestVersionP0BuildP1(String p0, String p1);

  /// No description provided for @flowLatestChangesP0.
  ///
  /// In zh, this message translates to:
  /// **'最近更新：\n{p0}'**
  String flowLatestChangesP0(String p0);

  /// No description provided for @flowHideFor3Days.
  ///
  /// In zh, this message translates to:
  /// **'3天内不提示'**
  String get flowHideFor3Days;

  /// No description provided for @flowDownloadNow.
  ///
  /// In zh, this message translates to:
  /// **'立即下载'**
  String get flowDownloadNow;

  /// No description provided for @flowCouldNotOpenLinkP0.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接：{p0}'**
  String flowCouldNotOpenLinkP0(String p0);

  /// No description provided for @flowEmailAddressCopied.
  ///
  /// In zh, this message translates to:
  /// **'邮箱已复制到剪贴板'**
  String get flowEmailAddressCopied;

  /// No description provided for @flowCreationAndSupport.
  ///
  /// In zh, this message translates to:
  /// **'创作与支持'**
  String get flowCreationAndSupport;

  /// No description provided for @flowSupporterAcknowledgments.
  ///
  /// In zh, this message translates to:
  /// **'捐献致谢'**
  String get flowSupporterAcknowledgments;

  /// No description provided for @flowDataAndServices.
  ///
  /// In zh, this message translates to:
  /// **'数据与服务'**
  String get flowDataAndServices;

  /// No description provided for @flowDesignInspiration.
  ///
  /// In zh, this message translates to:
  /// **'设计思路借鉴'**
  String get flowDesignInspiration;

  /// No description provided for @flowThankYouForEveryContributionThatHelps.
  ///
  /// In zh, this message translates to:
  /// **'感谢每一份支持，让 ChiffonMai 不断成长。'**
  String get flowThankYouForEveryContributionThatHelps;

  /// No description provided for @flowHereForEveryMaimaiVisit.
  ///
  /// In zh, this message translates to:
  /// **'陪伴每一次舞萌出勤'**
  String get flowHereForEveryMaimaiVisit;

  /// No description provided for @flowReadingVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本读取中…'**
  String get flowReadingVersion;

  /// No description provided for @flowVersionP02.
  ///
  /// In zh, this message translates to:
  /// **'版本 {p0}'**
  String flowVersionP02(String p0);

  /// No description provided for @flowAppRegistrationICP20240152563A.
  ///
  /// In zh, this message translates to:
  /// **'APP备案号：津ICP备2024015256号-3A'**
  String get flowAppRegistrationICP20240152563A;

  /// No description provided for @flowDevelopmentAndMaintenance.
  ///
  /// In zh, this message translates to:
  /// **'开发与维护'**
  String get flowDevelopmentAndMaintenance;

  /// No description provided for @flowLeadDevAndAndroidBuild.
  ///
  /// In zh, this message translates to:
  /// **'主开发与Android平台的构建'**
  String get flowLeadDevAndAndroidBuild;

  /// No description provided for @flowIosBuildAndMaintenance.
  ///
  /// In zh, this message translates to:
  /// **'iOS平台的构建与维护'**
  String get flowIosBuildAndMaintenance;

  /// No description provided for @flowInputError.
  ///
  /// In zh, this message translates to:
  /// **'输入错误'**
  String get flowInputError;

  /// No description provided for @flowTargetAchievement.
  ///
  /// In zh, this message translates to:
  /// **'目标达成率'**
  String get flowTargetAchievement;

  /// No description provided for @flowEG1005000.
  ///
  /// In zh, this message translates to:
  /// **'例如 100.5000'**
  String get flowEG1005000;

  /// No description provided for @flowJudgmentDetails.
  ///
  /// In zh, this message translates to:
  /// **'判定详情'**
  String get flowJudgmentDetails;

  /// No description provided for @flowForBREAKEnterTheMainJudgmentCounts.
  ///
  /// In zh, this message translates to:
  /// **'BREAK 只需填大类；50落 / 100落与 GREAT 细分由反推得出'**
  String get flowForBREAKEnterTheMainJudgmentCounts;

  /// No description provided for @flowCalculating2.
  ///
  /// In zh, this message translates to:
  /// **'计算中...'**
  String get flowCalculating2;

  /// No description provided for @flowCalculateBREAKDetails.
  ///
  /// In zh, this message translates to:
  /// **'计算绝赞详情'**
  String get flowCalculateBREAKDetails;

  /// No description provided for @flowSolutionFoundError00001.
  ///
  /// In zh, this message translates to:
  /// **'找到可行解（误差 ≤ 0.0001%）'**
  String get flowSolutionFoundError00001;

  /// No description provided for @flowNoExactSolutionShowingTheClosestResult.
  ///
  /// In zh, this message translates to:
  /// **'没有精确解，下面是最接近的结果'**
  String get flowNoExactSolutionShowingTheClosestResult;

  /// No description provided for @flowTargetP0BaseP1ExtraP2.
  ///
  /// In zh, this message translates to:
  /// **'目标 {p0}% · 基础 {p1}% · 额外 {p2}%'**
  String flowTargetP0BaseP1ExtraP2(String p0, String p1, String p2);

  /// No description provided for @flowTotalAchievementP0P1P2.
  ///
  /// In zh, this message translates to:
  /// **'总达成率 {p0}% · {p1} {p2}%'**
  String flowTotalAchievementP0P1P2(String p0, String p1, String p2);

  /// No description provided for @flowError2.
  ///
  /// In zh, this message translates to:
  /// **'误差'**
  String get flowError2;

  /// No description provided for @flowMinimumError.
  ///
  /// In zh, this message translates to:
  /// **'最小误差'**
  String get flowMinimumError;

  /// No description provided for @flowJudgmentLossPerNote.
  ///
  /// In zh, this message translates to:
  /// **'单个音符的判定损失'**
  String get flowJudgmentLossPerNote;

  /// No description provided for @flowP0BREAKsBaseBonusScoreRatiosBelow.
  ///
  /// In zh, this message translates to:
  /// **'BREAK 共 {p0} 个 · 每行下方是基础分 / 奖励分比例'**
  String flowP0BREAKsBaseBonusScoreRatiosBelow(String p0);

  /// No description provided for @flowP0P1NotesRedValuesShowAchievement.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 共 {p1} 个 · 红字是这一档判定丢掉的达成率'**
  String flowP0P1NotesRedValuesShowAchievement(String p0, String p1);

  /// No description provided for @flowViewPerNoteLoss.
  ///
  /// In zh, this message translates to:
  /// **'查看单音符损失'**
  String get flowViewPerNoteLoss;

  /// No description provided for @flowLiveAchievement.
  ///
  /// In zh, this message translates to:
  /// **'实时达成率'**
  String get flowLiveAchievement;

  /// No description provided for @flowEnterJudgmentCountsBelowToCalculateAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'在下方填写各档判定数量，结果会自动算出来'**
  String get flowEnterJudgmentCountsBelowToCalculateAutomatically;

  /// No description provided for @flowTotalAchievementP0GradeP1.
  ///
  /// In zh, this message translates to:
  /// **'总达成率 {p0}%，评级 {p1}'**
  String flowTotalAchievementP0GradeP1(String p0, String p1);

  /// No description provided for @flowBaseP0BonusP1.
  ///
  /// In zh, this message translates to:
  /// **'基础 {p0}% · 奖励 {p1}%'**
  String flowBaseP0BonusP1(String p0, String p1);

  /// No description provided for @flowAlreadyAtTheHighestGradeSSS.
  ///
  /// In zh, this message translates to:
  /// **'已经是最高评级 SSS+'**
  String get flowAlreadyAtTheHighestGradeSSS;

  /// No description provided for @flowP2NeededForP0P1.
  ///
  /// In zh, this message translates to:
  /// **'距 {p0}（{p1}%）还差 {p2}%'**
  String flowP2NeededForP0P1(String p0, String p1, String p2);

  /// No description provided for @flowAlternatingPlayRestSegmentsLetTheWheel.
  ///
  /// In zh, this message translates to:
  /// **'出勤和不出勤交替排布，让转盘决定今天要不要出勤吧。'**
  String get flowAlternatingPlayRestSegmentsLetTheWheel;

  /// No description provided for @flowSegments.
  ///
  /// In zh, this message translates to:
  /// **'区域数量'**
  String get flowSegments;

  /// No description provided for @flowFewerSegments.
  ///
  /// In zh, this message translates to:
  /// **'减少区域'**
  String get flowFewerSegments;

  /// No description provided for @flowMoreSegments.
  ///
  /// In zh, this message translates to:
  /// **'增加区域'**
  String get flowMoreSegments;

  /// No description provided for @flow20ByDefaultUpTo100Changes.
  ///
  /// In zh, this message translates to:
  /// **'默认 20，最多 100 区；每次增减 2 区，保持交替'**
  String get flow20ByDefaultUpTo100Changes;

  /// No description provided for @flowSpinning.
  ///
  /// In zh, this message translates to:
  /// **'转盘正在旋转…'**
  String get flowSpinning;

  /// No description provided for @flowStartWhenYouAreReady.
  ///
  /// In zh, this message translates to:
  /// **'准备好就开始吧'**
  String get flowStartWhenYouAreReady;

  /// No description provided for @flowThisSpinP0.
  ///
  /// In zh, this message translates to:
  /// **'本次：{p0}'**
  String flowThisSpinP0(String p0);

  /// No description provided for @flowSpin.
  ///
  /// In zh, this message translates to:
  /// **'转一转'**
  String get flowSpin;

  /// No description provided for @flowError3.
  ///
  /// In zh, this message translates to:
  /// **'误差 +'**
  String get flowError3;

  /// No description provided for @flowEG5.
  ///
  /// In zh, this message translates to:
  /// **'如 5'**
  String get flowEG5;

  /// No description provided for @flowNoMatchingResults.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的结果'**
  String get flowNoMatchingResults;

  /// No description provided for @flowBREAKDistributionCalculator.
  ///
  /// In zh, this message translates to:
  /// **'绝赞分布计算'**
  String get flowBREAKDistributionCalculator;

  /// No description provided for @flowTAPGREATAllowance.
  ///
  /// In zh, this message translates to:
  /// **'个 TAP GREAT 的容错'**
  String get flowTAPGREATAllowance;

  /// No description provided for @flowUserData.
  ///
  /// In zh, this message translates to:
  /// **'用户数据'**
  String get flowUserData;

  /// No description provided for @flowP0TAPGREATs.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 个 TAP GREAT'**
  String flowP0TAPGREATs(String p0);

  /// No description provided for @flowTodaySRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'今日推荐'**
  String get flowTodaySRecommendations;

  /// No description provided for @flowPreparingTodaySRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'正在准备今日推荐…'**
  String get flowPreparingTodaySRecommendations;

  /// No description provided for @flowAnotherBatch.
  ///
  /// In zh, this message translates to:
  /// **'换一批'**
  String get flowAnotherBatch;

  /// No description provided for @flowPickingTodaySRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'正在为你挑选今日推荐…'**
  String get flowPickingTodaySRecommendations;

  /// No description provided for @flowNoChartsToRecommendYetRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'暂无可推荐的谱面\n请先在首页刷新数据'**
  String get flowNoChartsToRecommendYetRefreshData;

  /// No description provided for @flowBackupsExportFavoritesChartNotesAccountProfiles.
  ///
  /// In zh, this message translates to:
  /// **'备份包含收藏夹、谱面笔记、账号资料、设置、猜歌统计、成绩与 Rating 历史、自定义背景及本地谱面包归档，导出为 JSON 文件。\n\n登录凭据、个人 key 和自动同步身份不会导出，换设备后需重新授权。曲库、maidata、音源、PV 和排行榜等可重新获取的缓存不备份。\n\n兼容旧版备份；旧备份仅能恢复其中原本包含的设置和资料。文件总大小上限为 50 MB。'**
  String get flowBackupsExportFavoritesChartNotesAccountProfiles;

  /// No description provided for @flowExportBackup.
  ///
  /// In zh, this message translates to:
  /// **'导出备份'**
  String get flowExportBackup;

  /// No description provided for @flowExportLocalDataAsAJSONFile.
  ///
  /// In zh, this message translates to:
  /// **'将当前所有本地数据导出为 JSON 文件'**
  String get flowExportLocalDataAsAJSONFile;

  /// No description provided for @flowExportedToP0.
  ///
  /// In zh, this message translates to:
  /// **'已导出到: {p0}'**
  String flowExportedToP0(String p0);

  /// No description provided for @flowImportBackup.
  ///
  /// In zh, this message translates to:
  /// **'导入备份'**
  String get flowImportBackup;

  /// No description provided for @flowRestoreDataFromAJSONBackup.
  ///
  /// In zh, this message translates to:
  /// **'从 JSON 文件恢复之前备份的数据'**
  String get flowRestoreDataFromAJSONBackup;

  /// No description provided for @flowChooseWhereToSaveTheBackup.
  ///
  /// In zh, this message translates to:
  /// **'选择备份保存位置'**
  String get flowChooseWhereToSaveTheBackup;

  /// No description provided for @flowExportCancelled.
  ///
  /// In zh, this message translates to:
  /// **'导出已取消'**
  String get flowExportCancelled;

  /// No description provided for @flowConfirmRestore.
  ///
  /// In zh, this message translates to:
  /// **'确认恢复数据'**
  String get flowConfirmRestore;

  /// No description provided for @flowRestoringOverwritesCurrentLocalSettingsAndProfiles.
  ///
  /// In zh, this message translates to:
  /// **'恢复将覆盖当前本地设置与用户资料。v3 备份还会恢复用户文件；旧版备份只能恢复它原本包含的内容。建议先导出当前备份。'**
  String get flowRestoringOverwritesCurrentLocalSettingsAndProfiles;

  /// No description provided for @flowBackupVersionVP0.
  ///
  /// In zh, this message translates to:
  /// **'备份版本: v{p0}'**
  String flowBackupVersionVP0(String p0);

  /// No description provided for @flowExportedP0.
  ///
  /// In zh, this message translates to:
  /// **'导出时间: {p0}'**
  String flowExportedP0(String p0);

  /// No description provided for @flowContainsP0DataItems.
  ///
  /// In zh, this message translates to:
  /// **'包含 {p0} 个数据项'**
  String flowContainsP0DataItems(String p0);

  /// No description provided for @flowUserFilesP0.
  ///
  /// In zh, this message translates to:
  /// **'用户文件：{p0} 个'**
  String flowUserFilesP0(String p0);

  /// No description provided for @flowExcludedP0CacheItems.
  ///
  /// In zh, this message translates to:
  /// **'已排除 {p0} 个缓存项'**
  String flowExcludedP0CacheItems(String p0);

  /// No description provided for @flowSongMaidataAndLeaderboardCachesAreExcluded.
  ///
  /// In zh, this message translates to:
  /// **'曲库、maidata、排行榜等缓存不参与备份，恢复后按需重新获取，首次加载可能稍慢。登录凭据不会从备份恢复。'**
  String get flowSongMaidataAndLeaderboardCachesAreExcluded;

  /// No description provided for @flowThisCannotBeUndoneContinue.
  ///
  /// In zh, this message translates to:
  /// **'此操作不可撤销，确定要继续吗？'**
  String get flowThisCannotBeUndoneContinue;

  /// No description provided for @flowRestore.
  ///
  /// In zh, this message translates to:
  /// **'确认恢复'**
  String get flowRestore;

  /// No description provided for @flowRestoredP0SettingsAndP1UserFiles.
  ///
  /// In zh, this message translates to:
  /// **'数据恢复成功！共恢复 {p0} 项设置和 {p1} 个用户文件。\n建议重启应用以确保完全生效。'**
  String flowRestoredP0SettingsAndP1UserFiles(String p0, String p1);

  /// No description provided for @flowImportFailedP02.
  ///
  /// In zh, this message translates to:
  /// **'导入失败: {p0}'**
  String flowImportFailedP02(String p0);

  /// No description provided for @flowMinimumConstant.
  ///
  /// In zh, this message translates to:
  /// **'最低定数'**
  String get flowMinimumConstant;

  /// No description provided for @flowMaximumConstant.
  ///
  /// In zh, this message translates to:
  /// **'最高定数'**
  String get flowMaximumConstant;

  /// No description provided for @flowNoRecommendationsCheckTheConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'暂无推荐结果，请检查定数区间输入是否正确'**
  String get flowNoRecommendationsCheckTheConstantRange;

  /// No description provided for @flowRenameFavoritesFolder.
  ///
  /// In zh, this message translates to:
  /// **'重命名收藏夹'**
  String get flowRenameFavoritesFolder;

  /// No description provided for @flowEnterANewName.
  ///
  /// In zh, this message translates to:
  /// **'请输入新名称'**
  String get flowEnterANewName;

  /// No description provided for @flowDeleteFavoritesFolder.
  ///
  /// In zh, this message translates to:
  /// **'删除收藏夹'**
  String get flowDeleteFavoritesFolder;

  /// No description provided for @flowDeleteP0ChartsWillRemainButWill.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除收藏夹「{p0}」吗？\n收藏夹内的谱面不会被删除，但将不再分组。'**
  String flowDeleteP0ChartsWillRemainButWill(String p0);

  /// No description provided for @flowDeletedP0.
  ///
  /// In zh, this message translates to:
  /// **'已删除收藏夹「{p0}」'**
  String flowDeletedP0(String p0);

  /// No description provided for @flowImportFavorites.
  ///
  /// In zh, this message translates to:
  /// **'导入收藏夹'**
  String get flowImportFavorites;

  /// No description provided for @flowAddChartsToFavoritesFoldersFromSong.
  ///
  /// In zh, this message translates to:
  /// **'在乐曲详情页中可以将谱面收藏到收藏夹'**
  String get flowAddChartsToFavoritesFoldersFromSong;

  /// No description provided for @flowOrUseImportFavoritesAboveP0.
  ///
  /// In zh, this message translates to:
  /// **'也可以点上方「导入收藏夹」按钮，{p0}'**
  String flowOrUseImportFavoritesAboveP0(String p0);

  /// No description provided for @flowRemoveChart.
  ///
  /// In zh, this message translates to:
  /// **'移除谱面'**
  String get flowRemoveChart;

  /// No description provided for @flowRemoveP1FromP0.
  ///
  /// In zh, this message translates to:
  /// **'确定从「{p0}」中移除「{p1}」吗？'**
  String flowRemoveP1FromP0(String p0, String p1);

  /// No description provided for @flowRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get flowRemove;

  /// No description provided for @flowRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移除'**
  String get flowRemoved;

  /// No description provided for @flowSortOrder.
  ///
  /// In zh, this message translates to:
  /// **'排序方式'**
  String get flowSortOrder;

  /// No description provided for @flowExportFavorites.
  ///
  /// In zh, this message translates to:
  /// **'导出收藏夹'**
  String get flowExportFavorites;

  /// No description provided for @flowFavoritesFolderIsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹为空'**
  String get flowFavoritesFolderIsEmpty;

  /// No description provided for @flowRemoveFromFavoritesFolder.
  ///
  /// In zh, this message translates to:
  /// **'从收藏夹移除'**
  String get flowRemoveFromFavoritesFolder;

  /// No description provided for @flowP0Selected.
  ///
  /// In zh, this message translates to:
  /// **'已选 {p0} 项'**
  String flowP0Selected(String p0);

  /// No description provided for @flowMove.
  ///
  /// In zh, this message translates to:
  /// **'移动'**
  String get flowMove;

  /// No description provided for @flowRemoveMultipleCharts.
  ///
  /// In zh, this message translates to:
  /// **'批量移除谱面'**
  String get flowRemoveMultipleCharts;

  /// No description provided for @flowRemoveP1ChartsFromP0.
  ///
  /// In zh, this message translates to:
  /// **'确定要从「{p0}」中移除 {p1} 个谱面吗？'**
  String flowRemoveP1ChartsFromP0(String p0, String p1);

  /// No description provided for @flowRemovedP0Charts.
  ///
  /// In zh, this message translates to:
  /// **'已移除 {p0} 个谱面'**
  String flowRemovedP0Charts(String p0);

  /// No description provided for @flowNoOtherFoldersToMoveTo.
  ///
  /// In zh, this message translates to:
  /// **'没有其他收藏夹可移动'**
  String get flowNoOtherFoldersToMoveTo;

  /// No description provided for @flowMoveTo.
  ///
  /// In zh, this message translates to:
  /// **'移动到...'**
  String get flowMoveTo;

  /// No description provided for @flowMovedP0Charts.
  ///
  /// In zh, this message translates to:
  /// **'已移动 {p0} 个谱面'**
  String flowMovedP0Charts(String p0);

  /// No description provided for @flowThisFolderIsEmptyThereAreNo.
  ///
  /// In zh, this message translates to:
  /// **'这个收藏夹还是空的，没有可导出的谱面'**
  String get flowThisFolderIsEmptyThereAreNo;

  /// No description provided for @flowChooseWhereToExportFavorites.
  ///
  /// In zh, this message translates to:
  /// **'选择收藏夹导出位置'**
  String get flowChooseWhereToExportFavorites;

  /// No description provided for @flowExportedP02.
  ///
  /// In zh, this message translates to:
  /// **'已导出 {p0}'**
  String flowExportedP02(String p0);

  /// No description provided for @flowImportItInTheAppOrOpen.
  ///
  /// In zh, this message translates to:
  /// **'可以直接在 App 内「导入收藏夹」，或在文件管理器里点开该文件一键导回'**
  String get flowImportItInTheAppOrOpen;

  /// No description provided for @flowFileSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'文件已保存到：'**
  String get flowFileSavedTo;

  /// No description provided for @flowThePublicDirectoryIsNotWritableSaved.
  ///
  /// In zh, this message translates to:
  /// **'公开目录不可写，文件已保存到应用私有目录，可能无法在系统文件管理器中直接找到。'**
  String get flowThePublicDirectoryIsNotWritableSaved;

  /// No description provided for @flowInvalidLink.
  ///
  /// In zh, this message translates to:
  /// **'链接无效'**
  String get flowInvalidLink;

  /// No description provided for @flowCouldNotOpenABrowserLinkCopied3.
  ///
  /// In zh, this message translates to:
  /// **'已复制链接。请打开浏览器，粘贴到地址栏后访问。'**
  String get flowCouldNotOpenABrowserLinkCopied3;

  /// No description provided for @flowRelatedCommunityProjectsTapACardTo.
  ///
  /// In zh, this message translates to:
  /// **'这里收录了同好/同行项目的友情链接，点击卡片即可在浏览器中打开。'**
  String get flowRelatedCommunityProjectsTapACardTo;

  /// No description provided for @flowSkippedP0ForThisSession.
  ///
  /// In zh, this message translates to:
  /// **'已跳过 {p0}（仅本次）'**
  String flowSkippedP0ForThisSession(String p0);

  /// No description provided for @flowCouldNotSaveFeedbackP0.
  ///
  /// In zh, this message translates to:
  /// **'保存反馈失败：{p0}'**
  String flowCouldNotSaveFeedbackP0(String p0);

  /// No description provided for @flowStoppedRecommendingP0UndoInFeedbackManagement.
  ///
  /// In zh, this message translates to:
  /// **'不再推荐 {p0}（可在反馈管理里撤销）'**
  String flowStoppedRecommendingP0UndoInFeedbackManagement(String p0);

  /// No description provided for @flowPausedRecommendationsForP0For14Days.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 暂停推荐 14 天'**
  String flowPausedRecommendationsForP0For14Days(String p0);

  /// No description provided for @flowUndo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get flowUndo;

  /// No description provided for @flowManageFeedback.
  ///
  /// In zh, this message translates to:
  /// **'反馈管理'**
  String get flowManageFeedback;

  /// No description provided for @flowNoChartsCanDirectlyRaiseYourRating.
  ///
  /// In zh, this message translates to:
  /// **'暂时没有能直接涨 Rating 的谱面。\n刷新成绩后再来看看吧。'**
  String get flowNoChartsCanDirectlyRaiseYourRating;

  /// No description provided for @flowNoUnseenCandidatesMatchStartOverOr.
  ///
  /// In zh, this message translates to:
  /// **'暂无符合条件的未见候选。\n可以重新开始，或在反馈管理里撤销屏蔽。'**
  String get flowNoUnseenCandidatesMatchStartOverOr;

  /// No description provided for @flowTotalGainIfAllTargetsOnThis.
  ///
  /// In zh, this message translates to:
  /// **'本页全部达成的合计（按 B50 逐步重算，已扣除互相顶替）'**
  String get flowTotalGainIfAllTargetsOnThis;

  /// No description provided for @flowBatchP0P1EntriesEachGainIs.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 批 · {p1} 条（每条为独立净收益，不可直接相加）'**
  String flowBatchP0P1EntriesEachGainIs(String p0, String p1);

  /// No description provided for @flowStartOver.
  ///
  /// In zh, this message translates to:
  /// **'重新开始'**
  String get flowStartOver;

  /// No description provided for @flowNoMore.
  ///
  /// In zh, this message translates to:
  /// **'已无更多'**
  String get flowNoMore;

  /// No description provided for @flowCurrentB50.
  ///
  /// In zh, this message translates to:
  /// **'当前 B50'**
  String get flowCurrentB50;

  /// No description provided for @flowB35CutoffP0.
  ///
  /// In zh, this message translates to:
  /// **'B35 · 底线 {p0}'**
  String flowB35CutoffP0(String p0);

  /// No description provided for @flowB15CutoffP0.
  ///
  /// In zh, this message translates to:
  /// **'B15 · 底线 {p0}'**
  String flowB15CutoffP0(String p0);

  /// No description provided for @flowCountedB35P0P1B15P2P3.
  ///
  /// In zh, this message translates to:
  /// **'已计入 B35 {p0}/{p1} · B15 {p2}/{p3}'**
  String flowCountedB35P0P1B15P2P3(String p0, String p1, String p2, String p3);

  /// No description provided for @flowNetGain.
  ///
  /// In zh, this message translates to:
  /// **'净收益'**
  String get flowNetGain;

  /// No description provided for @flowFeedback.
  ///
  /// In zh, this message translates to:
  /// **'反馈'**
  String get flowFeedback;

  /// No description provided for @flowSkipThisTime.
  ///
  /// In zh, this message translates to:
  /// **'这次跳过'**
  String get flowSkipThisTime;

  /// No description provided for @flowTemporarilyStuck14Days.
  ///
  /// In zh, this message translates to:
  /// **'暂时卡住（14 天）'**
  String get flowTemporarilyStuck14Days;

  /// No description provided for @flowDislikeThisChart.
  ///
  /// In zh, this message translates to:
  /// **'不喜欢这张谱'**
  String get flowDislikeThisChart;

  /// No description provided for @flowNoScoreRecordedReferenceTargetP0.
  ///
  /// In zh, this message translates to:
  /// **'未记录成绩 → 参考目标 {p0}%'**
  String flowNoScoreRecordedReferenceTargetP0(String p0);

  /// No description provided for @flowP0P1GainP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}% → {p1}%（提升 {p2}%）'**
  String flowP0P1GainP2(String p0, String p1, String p2);

  /// No description provided for @flowSteadyTargetImprovement020Challenge0.
  ///
  /// In zh, this message translates to:
  /// **'稳妥 = 目标提升 ≤ 0.20%，挑战 = 提升 ≤ 0.80%，探索 = 未记录成绩、按你同定数档的中位成绩估算。「稳妥」指差距小，不是成功率。\n基于本地缓存的成绩计算，刷新数据后结果会更新。'**
  String get flowSteadyTargetImprovement020Challenge0;

  /// No description provided for @flowRatingGainRecommendationsPoweredByAWMC.
  ///
  /// In zh, this message translates to:
  /// **'吃分推荐算法由 AWMC 提供支持'**
  String get flowRatingGainRecommendationsPoweredByAWMC;

  /// No description provided for @flowUndoingDoesNotInsertChartsBackInto.
  ///
  /// In zh, this message translates to:
  /// **'撤销后谱面不会插回当前这一批，换批或重新开始时才会再出现。'**
  String get flowUndoingDoesNotInsertChartsBackInto;

  /// No description provided for @flowNoFeedbackYet.
  ///
  /// In zh, this message translates to:
  /// **'还没有反馈记录'**
  String get flowNoFeedbackYet;

  /// No description provided for @flowDislikedUntilUndone.
  ///
  /// In zh, this message translates to:
  /// **'不喜欢 · 直到撤销'**
  String get flowDislikedUntilUndone;

  /// No description provided for @flowTemporarilyStuckClearsAutomaticallyOnP0.
  ///
  /// In zh, this message translates to:
  /// **'暂时卡住 · {p0} 自动解除'**
  String flowTemporarilyStuckClearsAutomaticallyOnP0(String p0);

  /// No description provided for @flowP0ArcadesTapToExpand.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 家机厅，点击展开'**
  String flowP0ArcadesTapToExpand(String p0);

  /// No description provided for @flowTurnOnDeviceLocationServicesFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先开启设备定位服务'**
  String get flowTurnOnDeviceLocationServicesFirst;

  /// No description provided for @flowLocationPermissionIsPermanentlyDeniedEnableIt.
  ///
  /// In zh, this message translates to:
  /// **'定位权限已被永久拒绝，请在系统设置中开启'**
  String get flowLocationPermissionIsPermanentlyDeniedEnableIt;

  /// No description provided for @flowCouldNotGetYourLocationCheckThat.
  ///
  /// In zh, this message translates to:
  /// **'设备暂时未返回当前位置，请稍后重试。'**
  String get flowCouldNotGetYourLocationCheckThat;

  /// No description provided for @arcadeLocationPermissionUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'当前无法使用位置权限，请在系统设置中检查。'**
  String get arcadeLocationPermissionUnavailable;

  /// No description provided for @flowLocationFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'定位失败: {p0}'**
  String flowLocationFailedP0(String p0);

  /// No description provided for @flowFiltered.
  ///
  /// In zh, this message translates to:
  /// **' (筛选)'**
  String get flowFiltered;

  /// No description provided for @flowP0ArcadesInViewNearbyPointsGrouped.
  ///
  /// In zh, this message translates to:
  /// **' 视野内 {p0} 家（邻近点自动合并）'**
  String flowP0ArcadesInViewNearbyPointsGrouped(String p0);

  /// No description provided for @flowLastUpdatedP0.
  ///
  /// In zh, this message translates to:
  /// **'上次更新: {p0}'**
  String flowLastUpdatedP0(String p0);

  /// No description provided for @flowSearchArcadeNameOrAddress.
  ///
  /// In zh, this message translates to:
  /// **'搜索店名或地址'**
  String get flowSearchArcadeNameOrAddress;

  /// No description provided for @flowMachineFilters.
  ///
  /// In zh, this message translates to:
  /// **'机种筛选'**
  String get flowMachineFilters;

  /// No description provided for @flowNoArcadeDataYet.
  ///
  /// In zh, this message translates to:
  /// **'暂无店铺数据'**
  String get flowNoArcadeDataYet;

  /// No description provided for @flowMachines.
  ///
  /// In zh, this message translates to:
  /// **'🎮 机种:'**
  String get flowMachines;

  /// No description provided for @flowCouldNotOpenTheLinkTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接。请检查默认浏览器设置，再回来打开。'**
  String get flowCouldNotOpenTheLinkTryAgain;

  /// No description provided for @flowCouldNotLoadDocumentTapToRetry.
  ///
  /// In zh, this message translates to:
  /// **'文档读取失败，点击重试'**
  String get flowCouldNotLoadDocumentTapToRetry;

  /// No description provided for @flowSubmitALoadingQuote.
  ///
  /// In zh, this message translates to:
  /// **'上传语录到云端'**
  String get flowSubmitALoadingQuote;

  /// No description provided for @flowAddALocalQuote.
  ///
  /// In zh, this message translates to:
  /// **'本地新增语录'**
  String get flowAddALocalQuote;

  /// No description provided for @flowUploadFailedTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'上传失败，请稍后重试'**
  String get flowUploadFailedTryAgainLater;

  /// No description provided for @flowSubmittedForReviewP0ShownOnlyAfter.
  ///
  /// In zh, this message translates to:
  /// **'已提交审核（{p0}），审核通过后才会展示'**
  String flowSubmittedForReviewP0ShownOnlyAfter(String p0);

  /// No description provided for @flowLocalQuoteAdded.
  ///
  /// In zh, this message translates to:
  /// **'本地语录添加成功'**
  String get flowLocalQuoteAdded;

  /// No description provided for @flowCouldNotFetchLoadingQuotesKeptThe.
  ///
  /// In zh, this message translates to:
  /// **'获取加载语录失败，已保留本地缓存'**
  String get flowCouldNotFetchLoadingQuotesKeptThe;

  /// No description provided for @flowRefreshQuotes.
  ///
  /// In zh, this message translates to:
  /// **'刷新语录'**
  String get flowRefreshQuotes;

  /// No description provided for @flowP0QuotesEnabled.
  ///
  /// In zh, this message translates to:
  /// **'/ {p0} 条已启用'**
  String flowP0QuotesEnabled(String p0);

  /// No description provided for @flowAddLocally.
  ///
  /// In zh, this message translates to:
  /// **'本地新增'**
  String get flowAddLocally;

  /// No description provided for @flowUploadToCloud.
  ///
  /// In zh, this message translates to:
  /// **'上传到云端'**
  String get flowUploadToCloud;

  /// No description provided for @flowDeleteLocalQuote.
  ///
  /// In zh, this message translates to:
  /// **'删除本地语录'**
  String get flowDeleteLocalQuote;

  /// No description provided for @flowEnterALoadingQuote.
  ///
  /// In zh, this message translates to:
  /// **'输入加载语录'**
  String get flowEnterALoadingQuote;

  /// No description provided for @flowDataFromIsMaiDownByChongxi.
  ///
  /// In zh, this message translates to:
  /// **'数据来源于 isMaiDown by Chongxi'**
  String get flowDataFromIsMaiDownByChongxi;

  /// No description provided for @flowServiceStatus.
  ///
  /// In zh, this message translates to:
  /// **'服务状态'**
  String get flowServiceStatus;

  /// No description provided for @flowReadingServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'正在读取服务器状态…'**
  String get flowReadingServerStatus;

  /// No description provided for @flowUpdatedP02.
  ///
  /// In zh, this message translates to:
  /// **'更新时间：{p0}'**
  String flowUpdatedP02(String p0);

  /// No description provided for @flowDifficultyNotSpecified.
  ///
  /// In zh, this message translates to:
  /// **'未指定难度'**
  String get flowDifficultyNotSpecified;

  /// No description provided for @flowNoteP0.
  ///
  /// In zh, this message translates to:
  /// **'备注：{p0}'**
  String flowNoteP0(String p0);

  /// No description provided for @flowRemoveThisEntry.
  ///
  /// In zh, this message translates to:
  /// **'移除这一次'**
  String get flowRemoveThisEntry;

  /// No description provided for @flowMeetChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'先认识一下 ChiffonMai'**
  String get flowMeetChiffonMai;

  /// No description provided for @flowFiveTabsKeepEverythingWithinReach.
  ///
  /// In zh, this message translates to:
  /// **'五个标签页，想找的东西都在这里。'**
  String get flowFiveTabsKeepEverythingWithinReach;

  /// No description provided for @flowRefreshDataThenStartExploring.
  ///
  /// In zh, this message translates to:
  /// **'先刷新数据，再开始探索'**
  String get flowRefreshDataThenStartExploring;

  /// No description provided for @flowARefreshPreparesSongsConstantsTagsAnd.
  ///
  /// In zh, this message translates to:
  /// **'刷新数据会准备曲库、定数、标签和成绩。\n不登录也可以先逛逛。'**
  String get flowARefreshPreparesSongsConstantsTagsAnd;

  /// No description provided for @flowMakeItFeelLikeYourApp.
  ///
  /// In zh, this message translates to:
  /// **'把体验调成你喜欢的样子'**
  String get flowMakeItFeelLikeYourApp;

  /// No description provided for @flowFindTheseOptionsInMeSettingsAnd.
  ///
  /// In zh, this message translates to:
  /// **'都在「我的」页的设置里，随时可以改。'**
  String get flowFindTheseOptionsInMeSettingsAnd;

  /// No description provided for @flowPhotosAndMedia.
  ///
  /// In zh, this message translates to:
  /// **'相册与媒体'**
  String get flowPhotosAndMedia;

  /// No description provided for @flowChooseCoverArtAndSaveExportedSong.
  ///
  /// In zh, this message translates to:
  /// **'用于选择曲绘、保存导出的歌曲信息和成绩图片。'**
  String get flowChooseCoverArtAndSaveExportedSong;

  /// No description provided for @flowCamera.
  ///
  /// In zh, this message translates to:
  /// **'相机'**
  String get flowCamera;

  /// No description provided for @flowCaptureCoverArtOrScoreImagesFor.
  ///
  /// In zh, this message translates to:
  /// **'用于拍摄曲绘或成绩截图进行识别。'**
  String get flowCaptureCoverArtOrScoreImagesFor;

  /// No description provided for @flowLocation.
  ///
  /// In zh, this message translates to:
  /// **'位置'**
  String get flowLocation;

  /// No description provided for @flowUsedForLocationFeaturesOnTheGlobal.
  ///
  /// In zh, this message translates to:
  /// **'用于全球机厅地图中的位置服务。'**
  String get flowUsedForLocationFeaturesOnTheGlobal;

  /// No description provided for @flowNotifications.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get flowNotifications;

  /// No description provided for @flowShowPlaybackControlsDuringBackgroundMusicPlayback.
  ///
  /// In zh, this message translates to:
  /// **'用于随身听后台播放时显示通知栏控制。'**
  String get flowShowPlaybackControlsDuringBackgroundMusicPlayback;

  /// No description provided for @flowCouldNotSaveConfirmationPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'确认记录未保存。请检查手机剩余空间，再点一次确认。'**
  String get flowCouldNotSaveConfirmationPleaseRetry;

  /// No description provided for @flowSeparateGuardianConsent.
  ///
  /// In zh, this message translates to:
  /// **'监护人单独同意'**
  String get flowSeparateGuardianConsent;

  /// No description provided for @flowPleaseHandTheDeviceToAGuardian.
  ///
  /// In zh, this message translates to:
  /// **'请将设备交由监护人操作。监护人应阅读以下文件，了解所处理的信息、用途，以及查询和删除信息的方式。'**
  String get flowPleaseHandTheDeviceToAGuardian;

  /// No description provided for @flowIAmThisUserSGuardianI.
  ///
  /// In zh, this message translates to:
  /// **'我是该用户的监护人，已阅读并同意《用户协议》和《隐私政策》，同意为提供相应功能处理被监护人的必要个人信息。'**
  String get flowIAmThisUserSGuardianI;

  /// No description provided for @flowAfterConsentPermissionsAndFeaturesRemainOptional.
  ///
  /// In zh, this message translates to:
  /// **'同意后，仍可按需选择权限和相关功能；也可按隐私政策说明撤回授权或申请删除信息。'**
  String get flowAfterConsentPermissionsAndFeaturesRemainOptional;

  /// No description provided for @flowGuardianConsent.
  ///
  /// In zh, this message translates to:
  /// **'监护人同意'**
  String get flowGuardianConsent;

  /// No description provided for @flowGoBackOnceMoreToExit.
  ///
  /// In zh, this message translates to:
  /// **'再返回一次退出应用'**
  String get flowGoBackOnceMoreToExit;

  /// No description provided for @flowGettingStartedWithChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 入门'**
  String get flowGettingStartedWithChiffonMai;

  /// No description provided for @flowPrevious3.
  ///
  /// In zh, this message translates to:
  /// **'上一步'**
  String get flowPrevious3;

  /// No description provided for @flowStartExploring.
  ///
  /// In zh, this message translates to:
  /// **'开始探索'**
  String get flowStartExploring;

  /// No description provided for @flowNext3.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get flowNext3;

  /// No description provided for @flowWelcomeToChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'欢迎来到 ChiffonMai'**
  String get flowWelcomeToChiffonMai;

  /// No description provided for @flowSongsChartsScoresAndUsefulToolsAll.
  ///
  /// In zh, this message translates to:
  /// **'歌曲、谱面、成绩与实用工具都在这里，\n从查一首歌到推一次分，慢慢来就好。'**
  String get flowSongsChartsScoresAndUsefulToolsAll;

  /// No description provided for @flowAllSet.
  ///
  /// In zh, this message translates to:
  /// **'准备完成！'**
  String get flowAllSet;

  /// No description provided for @flowStartExploringWithASong.
  ///
  /// In zh, this message translates to:
  /// **'接下来，就从一首歌开始探索吧。'**
  String get flowStartExploringWithASong;

  /// No description provided for @flowCouldNotRequestPermissionP0.
  ///
  /// In zh, this message translates to:
  /// **'申请权限失败：{p0}'**
  String flowCouldNotRequestPermissionP0(String p0);

  /// No description provided for @flowAgreementsAndPermissions.
  ///
  /// In zh, this message translates to:
  /// **'用户协议与隐私'**
  String get flowAgreementsAndPermissions;

  /// No description provided for @flowAgreeToTheDocumentsFirstYouCan.
  ///
  /// In zh, this message translates to:
  /// **'先确认协议即可继续。相册、相机、位置、通知等权限会在用到对应功能时再按需弹窗询问。'**
  String get flowAgreeToTheDocumentsFirstYouCan;

  /// No description provided for @flowTheSystemManagesNetworkAccessBackgroundPlayback.
  ///
  /// In zh, this message translates to:
  /// **'你可以随时在系统设置中管理或撤回已授予的权限。'**
  String get flowTheSystemManagesNetworkAccessBackgroundPlayback;

  /// No description provided for @flowIHaveReadAndAgreeTo.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意'**
  String get flowIHaveReadAndAgreeTo;

  /// No description provided for @flowUserAgreement.
  ///
  /// In zh, this message translates to:
  /// **'《用户协议》'**
  String get flowUserAgreement;

  /// No description provided for @flowPrivacyPolicy.
  ///
  /// In zh, this message translates to:
  /// **'《隐私政策》'**
  String get flowPrivacyPolicy;

  /// No description provided for @flowToProvideTheGameServiceWeProcess.
  ///
  /// In zh, this message translates to:
  /// **'为提供游戏服务，我们会处理你的游玩记录、歌曲成绩、账号及设备标识等必要信息；多人联机对战会实时传输对局通信数据，仅用于维持联机功能。'**
  String get flowToProvideTheGameServiceWeProcess;

  /// No description provided for @flowUsersUnder18ShouldUseTheApp.
  ///
  /// In zh, this message translates to:
  /// **'未满18周岁请在监护人指导下使用。未满14周岁需由监护人单独同意。'**
  String get flowUsersUnder18ShouldUseTheApp;

  /// No description provided for @flowGuardianHasGivenSeparateConsent.
  ///
  /// In zh, this message translates to:
  /// **'监护人已单独同意'**
  String get flowGuardianHasGivenSeparateConsent;

  /// No description provided for @flowUnder14GuardianMustProvideConsent.
  ///
  /// In zh, this message translates to:
  /// **'未满14周岁，由监护人完成同意'**
  String get flowUnder14GuardianMustProvideConsent;

  /// No description provided for @flowP0SelectAllowFullAccessInThe.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 请在系统弹窗中选择“允许完全访问”。'**
  String flowP0SelectAllowFullAccessInThe(String p0);

  /// No description provided for @flowAccessIsCurrentlyLimitedChangeToAllow.
  ///
  /// In zh, this message translates to:
  /// **'当前是有限访问，请在系统设置中改为“允许完全访问”。'**
  String get flowAccessIsCurrentlyLimitedChangeToAllow;

  /// No description provided for @flowNotAuthorizedYetPermissionWillBeRequested.
  ///
  /// In zh, this message translates to:
  /// **'当前未授权，使用相关功能时仍会再次请求。'**
  String get flowNotAuthorizedYetPermissionWillBeRequested;

  /// No description provided for @flowOpenSettings.
  ///
  /// In zh, this message translates to:
  /// **'去设置'**
  String get flowOpenSettings;

  /// No description provided for @flowAllow.
  ///
  /// In zh, this message translates to:
  /// **'允许'**
  String get flowAllow;

  /// No description provided for @flowDrawFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'抽取失败：{p0}'**
  String flowDrawFailedP0(String p0);

  /// No description provided for @flowNumberToDraw.
  ///
  /// In zh, this message translates to:
  /// **'抽取数量'**
  String get flowNumberToDraw;

  /// No description provided for @flowPreparing.
  ///
  /// In zh, this message translates to:
  /// **'准备中…'**
  String get flowPreparing;

  /// No description provided for @flowStop.
  ///
  /// In zh, this message translates to:
  /// **'停！'**
  String get flowStop;

  /// No description provided for @flowStartDrawing.
  ///
  /// In zh, this message translates to:
  /// **'开始抽奖'**
  String get flowStartDrawing;

  /// No description provided for @flowDrawResults.
  ///
  /// In zh, this message translates to:
  /// **'抽取结果'**
  String get flowDrawResults;

  /// No description provided for @flowP0SongsDrawn.
  ///
  /// In zh, this message translates to:
  /// **'本次抽取 {p0} 首'**
  String flowP0SongsDrawn(String p0);

  /// No description provided for @flowDrawHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史抽取记录'**
  String get flowDrawHistory;

  /// No description provided for @flowNoHistoryYet2.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史记录'**
  String get flowNoHistoryYet2;

  /// No description provided for @flowRecommendationRange.
  ///
  /// In zh, this message translates to:
  /// **'推荐范围'**
  String get flowRecommendationRange;

  /// No description provided for @flowPrioritizeChartsInRange.
  ///
  /// In zh, this message translates to:
  /// **'范围内谱面优先'**
  String get flowPrioritizeChartsInRange;

  /// No description provided for @flowRecalculateByTargetRating.
  ///
  /// In zh, this message translates to:
  /// **'按目标 Rating 重新计算'**
  String get flowRecalculateByTargetRating;

  /// No description provided for @flowRecalculateByConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'按定数区间重新计算'**
  String get flowRecalculateByConstantRange;

  /// No description provided for @flowCalculatingRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'正在计算推荐结果...'**
  String get flowCalculatingRecommendations;

  /// No description provided for @flowSongConstant.
  ///
  /// In zh, this message translates to:
  /// **'歌曲定数'**
  String get flowSongConstant;

  /// No description provided for @flowSongRating.
  ///
  /// In zh, this message translates to:
  /// **'单曲 Rating'**
  String get flowSongRating;

  /// No description provided for @flowMultiplier.
  ///
  /// In zh, this message translates to:
  /// **'乘数'**
  String get flowMultiplier;

  /// No description provided for @flowEnterConstantAndAchievementToCalculateSong.
  ///
  /// In zh, this message translates to:
  /// **'填好定数和达成率后自动计算 · 单曲 Rating = 定数 × 乘数 × 达成率（取整）'**
  String get flowEnterConstantAndAchievementToCalculateSong;

  /// No description provided for @flowSongRatingConstantMultiplierAchievementRoundedDown.
  ///
  /// In zh, this message translates to:
  /// **'单曲 Rating = 定数 × 乘数 × 达成率（取整）'**
  String get flowSongRatingConstantMultiplierAchievementRoundedDown;

  /// No description provided for @flowEquivalentConstants.
  ///
  /// In zh, this message translates to:
  /// **'等效定数对照'**
  String get flowEquivalentConstants;

  /// No description provided for @flowEquivalentToP0.
  ///
  /// In zh, this message translates to:
  /// **'相当于 {p0}'**
  String flowEquivalentToP0(String p0);

  /// No description provided for @flowMultiplierTable.
  ///
  /// In zh, this message translates to:
  /// **'乘数对照表'**
  String get flowMultiplierTable;

  /// No description provided for @flowUseTheMultiplierWhenAchievementMeetsThe.
  ///
  /// In zh, this message translates to:
  /// **'达成率不低于左列时使用对应乘数；超过 100.5% 按 100.5% 计算'**
  String get flowUseTheMultiplierWhenAchievementMeetsThe;

  /// No description provided for @flowAchievement4.
  ///
  /// In zh, this message translates to:
  /// **'达成率 ≥'**
  String get flowAchievement4;

  /// No description provided for @flowChooseWhereToSaveTheSupportQR.
  ///
  /// In zh, this message translates to:
  /// **'选择赞赏码保存位置'**
  String get flowChooseWhereToSaveTheSupportQR;

  /// No description provided for @flowSupportQRCodeSaved.
  ///
  /// In zh, this message translates to:
  /// **'赞赏码已保存'**
  String get flowSupportQRCodeSaved;

  /// No description provided for @flowThePublicDirectoryIsNotWritableSaved2.
  ///
  /// In zh, this message translates to:
  /// **'公开目录不可写，已保存到应用文档目录。可通过分享或应用文件访问。'**
  String get flowThePublicDirectoryIsNotWritableSaved2;

  /// No description provided for @flowChiffonMaiIsAFreeOpenSourceTool.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 是一款完全免费的开源工具，如果它帮到了你，欢迎支持开发者！'**
  String get flowChiffonMaiIsAFreeOpenSourceTool;

  /// No description provided for @flowWeChatSupportQRCode.
  ///
  /// In zh, this message translates to:
  /// **'微信赞赏码'**
  String get flowWeChatSupportQRCode;

  /// No description provided for @flowDownloadQRImage.
  ///
  /// In zh, this message translates to:
  /// **'下载赞赏码图片'**
  String get flowDownloadQRImage;

  /// No description provided for @flowOrSupportMeOnAfdian.
  ///
  /// In zh, this message translates to:
  /// **'或通过爱发电支持我'**
  String get flowOrSupportMeOnAfdian;

  /// No description provided for @flowOpenAfdian.
  ///
  /// In zh, this message translates to:
  /// **'前往爱发电'**
  String get flowOpenAfdian;

  /// No description provided for @flowYourSupportKeepsDevelopmentAndMaintenanceGoing.
  ///
  /// In zh, this message translates to:
  /// **'你的支持是我持续维护与开发的动力，感谢！❤️'**
  String get flowYourSupportKeepsDevelopmentAndMaintenanceGoing;

  /// No description provided for @flowYouAlreadyGuessedThisSong.
  ///
  /// In zh, this message translates to:
  /// **'已经猜过这首歌了！'**
  String get flowYouAlreadyGuessedThisSong;

  /// No description provided for @flowHowToPlay.
  ///
  /// In zh, this message translates to:
  /// **'规则说明'**
  String get flowHowToPlay;

  /// No description provided for @flowGreenTheAttributeMatchesTheTargetExactly.
  ///
  /// In zh, this message translates to:
  /// **'绿色 - 该属性与你猜的完全一致。'**
  String get flowGreenTheAttributeMatchesTheTargetExactly;

  /// No description provided for @flowOrangeTheAttributeIsCloseToThe.
  ///
  /// In zh, this message translates to:
  /// **'橙色 - 该属性与你猜的\"接近\"：'**
  String get flowOrangeTheAttributeIsCloseToThe;

  /// No description provided for @flowBPMDiffersByNoMoreThan20.
  ///
  /// In zh, this message translates to:
  /// **'BPM 相差在 ±20 范围内；'**
  String get flowBPMDiffersByNoMoreThan20;

  /// No description provided for @flowMASTEROrReMASTERDifficultyDiffersBy.
  ///
  /// In zh, this message translates to:
  /// **'MASTER 难度或 Re:MASTER 难度相差在 ±0.4范围内；'**
  String get flowMASTEROrReMASTERDifficultyDiffersBy;

  /// No description provided for @flowVersionsAreOneGenerationApartEG.
  ///
  /// In zh, this message translates to:
  /// **'版本相差一个世代（例如 maimai ← maimai PLUS → maimai GreeN）。'**
  String get flowVersionsAreOneGenerationApartEG;

  /// No description provided for @flowGrayTheAttributeIsFarFromThe.
  ///
  /// In zh, this message translates to:
  /// **'灰色 - 该属性与你猜的\"差距较大\"。'**
  String get flowGrayTheAttributeIsFarFromThe;

  /// No description provided for @flowArrows.
  ///
  /// In zh, this message translates to:
  /// **'箭头：'**
  String get flowArrows;

  /// No description provided for @flowTargetValueIsHigherThanYourGuess.
  ///
  /// In zh, this message translates to:
  /// **'↑ - 目标值比你猜的更高'**
  String get flowTargetValueIsHigherThanYourGuess;

  /// No description provided for @flowTargetValueIsLowerThanYourGuess.
  ///
  /// In zh, this message translates to:
  /// **'↓ - 目标值比你猜的更低'**
  String get flowTargetValueIsLowerThanYourGuess;

  /// No description provided for @flowDesignInspiration2.
  ///
  /// In zh, this message translates to:
  /// **'设计思路借鉴：'**
  String get flowDesignInspiration2;

  /// No description provided for @flowCouldNotOpenThisLinkLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'无法打开该链接，链接已复制到剪贴板'**
  String get flowCouldNotOpenThisLinkLinkCopied;

  /// No description provided for @flowNoSongsMatchTheseFiltersBroadenYour.
  ///
  /// In zh, this message translates to:
  /// **'当前筛选条件抽不到曲目，请放宽筛选条件'**
  String get flowNoSongsMatchTheseFiltersBroadenYour;

  /// No description provided for @flowGameSettings.
  ///
  /// In zh, this message translates to:
  /// **'游戏设置'**
  String get flowGameSettings;

  /// No description provided for @flowAppliesFromTheNextGame.
  ///
  /// In zh, this message translates to:
  /// **'保存后下局生效'**
  String get flowAppliesFromTheNextGame;

  /// No description provided for @flowSettingsSavedTheyApplyFromTheNext.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存，将在下局游戏生效'**
  String get flowSettingsSavedTheyApplyFromTheNext;

  /// No description provided for @flowLoading5.
  ///
  /// In zh, this message translates to:
  /// **'加载中...'**
  String get flowLoading5;

  /// No description provided for @flowRules.
  ///
  /// In zh, this message translates to:
  /// **'规则'**
  String get flowRules;

  /// No description provided for @flowSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get flowSettings;

  /// No description provided for @flowNewQuestion.
  ///
  /// In zh, this message translates to:
  /// **'换一题'**
  String get flowNewQuestion;

  /// No description provided for @flowYouGotIt.
  ///
  /// In zh, this message translates to:
  /// **'恭喜你猜对了！'**
  String get flowYouGotIt;

  /// No description provided for @flowThisGameSAnswer.
  ///
  /// In zh, this message translates to:
  /// **'本局答案'**
  String get flowThisGameSAnswer;

  /// No description provided for @flowSearchTitleAliasIDAndMore.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌名、别名、编号等'**
  String get flowSearchTitleAliasIDAndMore;

  /// No description provided for @flowModeSettings.
  ///
  /// In zh, this message translates to:
  /// **'本模式设置'**
  String get flowModeSettings;

  /// No description provided for @flowDestruction.
  ///
  /// In zh, this message translates to:
  /// **'破坏程度'**
  String get flowDestruction;

  /// No description provided for @flowBlur.
  ///
  /// In zh, this message translates to:
  /// **'模糊程度'**
  String get flowBlur;

  /// No description provided for @flowCoverArtIsTurnedIntoAPixel.
  ///
  /// In zh, this message translates to:
  /// **'曲绘按所选破坏程度处理为像素马赛克，请根据色块、配色和轮廓猜出歌名。0% 为原图，数值越高，像素块越大。'**
  String get flowCoverArtIsTurnedIntoAPixel;

  /// No description provided for @flowTheOriginalCoverAppearsAfterACorrect.
  ///
  /// In zh, this message translates to:
  /// **'猜中、放弃或回合结束后会显示原始曲绘。'**
  String get flowTheOriginalCoverAppearsAfterACorrect;

  /// No description provided for @flowDestructionP0.
  ///
  /// In zh, this message translates to:
  /// **'破坏程度 {p0}%'**
  String flowDestructionP0(String p0);

  /// No description provided for @flowARandomSongIsChosenFromYour.
  ///
  /// In zh, this message translates to:
  /// **'从你已缓存谱面的曲库中随机选一首，随机播放一段无声的谱面动画片段。'**
  String get flowARandomSongIsChosenFromYour;

  /// No description provided for @flowWatchNoteDensityPatternsAndReachTo.
  ///
  /// In zh, this message translates to:
  /// **'仔细观察物量密度、键型与出张方式，猜出这是哪首歌。'**
  String get flowWatchNoteDensityPatternsAndReachTo;

  /// No description provided for @flowYouMayReplayTheExcerptUpTo.
  ///
  /// In zh, this message translates to:
  /// **'片段最多可复播 {p0} 次。'**
  String flowYouMayReplayTheExcerptUpTo(String p0);

  /// No description provided for @flowTags2.
  ///
  /// In zh, this message translates to:
  /// **'标签：'**
  String get flowTags2;

  /// No description provided for @flowShowsPatternDifficultyAndEvaluationTagsFor.
  ///
  /// In zh, this message translates to:
  /// **'显示您猜测的曲目的 MASTER 难度的配置、难度和评价标签。'**
  String get flowShowsPatternDifficultyAndEvaluationTagsFor;

  /// No description provided for @flowATagTurnsGreenWhenItMatches.
  ///
  /// In zh, this message translates to:
  /// **'当一个标签与目标曲目的属性一致时，该标签会变为绿色。'**
  String get flowATagTurnsGreenWhenItMatches;

  /// No description provided for @flowSomeSongsMayNotHaveTags.
  ///
  /// In zh, this message translates to:
  /// **'注意，有些曲目可能未添加标签。'**
  String get flowSomeSongsMayNotHaveTags;

  /// No description provided for @flowNoSongsMatchBroadenTheDifficultyPool.
  ///
  /// In zh, this message translates to:
  /// **'当前筛选条件抽不到曲目，请放宽难度池 / 定数范围或筛选条件'**
  String get flowNoSongsMatchBroadenTheDifficultyPool;

  /// No description provided for @flowExcerptLength.
  ///
  /// In zh, this message translates to:
  /// **'片段时长'**
  String get flowExcerptLength;

  /// No description provided for @flowNoChartsAvailableCacheMaidataInThe.
  ///
  /// In zh, this message translates to:
  /// **'没有可用的谱面，请先在谱面库中缓存 maidata'**
  String get flowNoChartsAvailableCacheMaidataInThe;

  /// No description provided for @flowExcerptFinished.
  ///
  /// In zh, this message translates to:
  /// **'片段播放完毕'**
  String get flowExcerptFinished;

  /// No description provided for @flowLoadingAudio2.
  ///
  /// In zh, this message translates to:
  /// **'正在加载音频…'**
  String get flowLoadingAudio2;

  /// No description provided for @flowReplayExcerptAudioUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'复播片段（音频不可用）'**
  String get flowReplayExcerptAudioUnavailable;

  /// No description provided for @flowReplayExcerptWithAudio.
  ///
  /// In zh, this message translates to:
  /// **'复播片段（带音频）'**
  String get flowReplayExcerptWithAudio;

  /// No description provided for @flowReplayExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'复播片段'**
  String get flowReplayExcerpt;

  /// No description provided for @flowPlayExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'播放片段'**
  String get flowPlayExcerpt;

  /// No description provided for @flowReplayP0.
  ///
  /// In zh, this message translates to:
  /// **'复播{p0}'**
  String flowReplayP0(String p0);

  /// No description provided for @flowTheCoverFlashesBrieflyAtTheStart.
  ///
  /// In zh, this message translates to:
  /// **'开局时曲绘会闪现一瞬间（时长可在设置中调整），随后消失。'**
  String get flowTheCoverFlashesBrieflyAtTheStart;

  /// No description provided for @flowRememberTheCoverThenSearchBelowAnd.
  ///
  /// In zh, this message translates to:
  /// **'凭记忆在下方搜索并猜出这首歌曲。'**
  String get flowRememberTheCoverThenSearchBelowAnd;

  /// No description provided for @flowFlashDuration.
  ///
  /// In zh, this message translates to:
  /// **'快闪时长'**
  String get flowFlashDuration;

  /// No description provided for @flowPlaybackLength.
  ///
  /// In zh, this message translates to:
  /// **'播放时长'**
  String get flowPlaybackLength;

  /// No description provided for @flowAudioPlaybackFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'音频播放失败：{p0}'**
  String flowAudioPlaybackFailedP0(String p0);

  /// No description provided for @flowTheCoverIsSplitIntoTilesAt.
  ///
  /// In zh, this message translates to:
  /// **'曲绘被切成若干小块，每隔一段时间会随机揭示其中一批，已揭示的小块会累积保留 —— 拼图会越来越完整。'**
  String get flowTheCoverIsSplitIntoTilesAt;

  /// No description provided for @flowEarlierGuessesImproveYourScoreAverageTime.
  ///
  /// In zh, this message translates to:
  /// **'越早猜中得分越高（计入平均用时），也可以等拼图更完整后再下手。'**
  String get flowEarlierGuessesImproveYourScoreAverageTime;

  /// No description provided for @flowTileCount.
  ///
  /// In zh, this message translates to:
  /// **'切块数量'**
  String get flowTileCount;

  /// No description provided for @flowRevealInterval.
  ///
  /// In zh, this message translates to:
  /// **'揭示间隔'**
  String get flowRevealInterval;

  /// No description provided for @flowP0RevealedP1P2Tiles.
  ///
  /// In zh, this message translates to:
  /// **'已显示 {p0}%（{p1} / {p2} 块）'**
  String flowP0RevealedP1P2Tiles(String p0, String p1, String p2);

  /// No description provided for @flowRevealPaused.
  ///
  /// In zh, this message translates to:
  /// **'揭示已暂停'**
  String get flowRevealPaused;

  /// No description provided for @flowNextRevealInP0S.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 秒后揭示下一批'**
  String flowNextRevealInP0S(String p0);

  /// No description provided for @flowResumeReveal.
  ///
  /// In zh, this message translates to:
  /// **'继续揭示'**
  String get flowResumeReveal;

  /// No description provided for @flowPauseReveal.
  ///
  /// In zh, this message translates to:
  /// **'暂停揭示'**
  String get flowPauseReveal;

  /// No description provided for @flowCouldNotReloadSongsCheckYourConnection.
  ///
  /// In zh, this message translates to:
  /// **'重新拉取曲库失败，请检查网络后重试'**
  String get flowCouldNotReloadSongsCheckYourConnection;

  /// No description provided for @flowFetchingSongs.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取曲库...'**
  String get flowFetchingSongs;

  /// No description provided for @flowReloadSongs.
  ///
  /// In zh, this message translates to:
  /// **'重新拉取曲库'**
  String get flowReloadSongs;

  /// No description provided for @flowOpenSettings2.
  ///
  /// In zh, this message translates to:
  /// **'打开设置'**
  String get flowOpenSettings2;

  /// No description provided for @flowSettingsSavedLocally.
  ///
  /// In zh, this message translates to:
  /// **'设置已保存到本地'**
  String get flowSettingsSavedLocally;

  /// No description provided for @flowChangesSaveAutomaticallyAndApplyToThe.
  ///
  /// In zh, this message translates to:
  /// **'修改会自动保存，下一局生效。'**
  String get flowChangesSaveAutomaticallyAndApplyToThe;

  /// No description provided for @flowSongExcerptsReverseAndSpeedPitch.
  ///
  /// In zh, this message translates to:
  /// **'歌曲片段、倒放与变速变调'**
  String get flowSongExcerptsReverseAndSpeedPitch;

  /// No description provided for @flowChartExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'谱面片段'**
  String get flowChartExcerpt;

  /// No description provided for @flowCoverModes.
  ///
  /// In zh, this message translates to:
  /// **'曲绘玩法'**
  String get flowCoverModes;

  /// No description provided for @flow0ShowsTheOriginalHigherValuesCreate.
  ///
  /// In zh, this message translates to:
  /// **'破坏程度为 0% 时显示原图，数值越高，像素块越大。'**
  String get flow0ShowsTheOriginalHigherValuesCreate;

  /// No description provided for @flowRevealLetters.
  ///
  /// In zh, this message translates to:
  /// **'开字母'**
  String get flowRevealLetters;

  /// No description provided for @flowDefaultSettingsRestored.
  ///
  /// In zh, this message translates to:
  /// **'已恢复默认设置'**
  String get flowDefaultSettingsRestored;

  /// No description provided for @flowEnterOneCharacter.
  ///
  /// In zh, this message translates to:
  /// **'请输入一个字符！'**
  String get flowEnterOneCharacter;

  /// No description provided for @flowEnterASongTitle.
  ///
  /// In zh, this message translates to:
  /// **'请输入歌曲名称！'**
  String get flowEnterASongTitle;

  /// No description provided for @flowCorrect.
  ///
  /// In zh, this message translates to:
  /// **'猜对了！'**
  String get flowCorrect;

  /// No description provided for @flowGuessP0.
  ///
  /// In zh, this message translates to:
  /// **'猜测 #{p0}'**
  String flowGuessP0(String p0);

  /// No description provided for @flow1TheGameRandomlySelectsP0Songs.
  ///
  /// In zh, this message translates to:
  /// **'1. 游戏开始时，系统会随机从舞萌曲库中抽取{p0}首歌曲。'**
  String flow1TheGameRandomlySelectsP0Songs(String p0);

  /// No description provided for @flow2SendXWhereXIsOne.
  ///
  /// In zh, this message translates to:
  /// **'2. 玩家可以发送 \"开字母 X\"（X 为任意汉字、日文、数字或符号，只能输入一个字符）。'**
  String get flow2SendXWhereXIsOne;

  /// No description provided for @flow3IfATitleContainsThatCharacter.
  ///
  /// In zh, this message translates to:
  /// **'3. 若某首歌曲名包含该字，则揭示该字在歌名中的位置。'**
  String get flow3IfATitleContainsThatCharacter;

  /// No description provided for @flow4IfNoTitleContainsItNo.
  ///
  /// In zh, this message translates to:
  /// **'4. 若不包含，则无提示。'**
  String get flow4IfNoTitleContainsItNo;

  /// No description provided for @flow5UseTheRevealedCharactersToInfer.
  ///
  /// In zh, this message translates to:
  /// **'5. 玩家根据揭示的文字碎片，推理完整曲名，发送 \"回答 曲名/别名\" 作答。'**
  String get flow5UseTheRevealedCharactersToInfer;

  /// No description provided for @flow6GuessEverySongOrSurrenderTo.
  ///
  /// In zh, this message translates to:
  /// **'6. 猜中所有歌曲或点击投降结束游戏，会公布游戏结果。'**
  String get flow6GuessEverySongOrSurrenderTo;

  /// No description provided for @flowSongsPerGame.
  ///
  /// In zh, this message translates to:
  /// **'每次抽取歌曲数'**
  String get flowSongsPerGame;

  /// No description provided for @flowNonEnglishCharacterFilterPercentage.
  ///
  /// In zh, this message translates to:
  /// **'非英文字符过滤百分比'**
  String get flowNonEnglishCharacterFilterPercentage;

  /// No description provided for @flowEnterOneCharacter2.
  ///
  /// In zh, this message translates to:
  /// **'输入一个字符'**
  String get flowEnterOneCharacter2;

  /// No description provided for @flowSurrender.
  ///
  /// In zh, this message translates to:
  /// **'投降'**
  String get flowSurrender;

  /// No description provided for @flowNewGame.
  ///
  /// In zh, this message translates to:
  /// **'新游戏'**
  String get flowNewGame;

  /// No description provided for @flowGuessHistory.
  ///
  /// In zh, this message translates to:
  /// **'猜测历史'**
  String get flowGuessHistory;

  /// No description provided for @flowBlueGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'蓝色之门详情'**
  String get flowBlueGateDetails;

  /// No description provided for @flowWhiteGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'白门详情'**
  String get flowWhiteGateDetails;

  /// No description provided for @flowPurpleGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'紫色之门详情'**
  String get flowPurpleGateDetails;

  /// No description provided for @flowBlackGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'黑色之门详情'**
  String get flowBlackGateDetails;

  /// No description provided for @flowYellowGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'黄色之门详情'**
  String get flowYellowGateDetails;

  /// No description provided for @flowRedGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'红色之门详情'**
  String get flowRedGateDetails;

  /// No description provided for @flowPrismTowerDetails.
  ///
  /// In zh, this message translates to:
  /// **'棱镜塔详情'**
  String get flowPrismTowerDetails;

  /// No description provided for @flowGlitchGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'乱码之门详情'**
  String get flowGlitchGateDetails;

  /// No description provided for @flowHopeGateDetails.
  ///
  /// In zh, this message translates to:
  /// **'希望之门详情'**
  String get flowHopeGateDetails;

  /// No description provided for @flowFinalPhaseDetails.
  ///
  /// In zh, this message translates to:
  /// **'最终相详情'**
  String get flowFinalPhaseDetails;

  /// No description provided for @flowNoActiveChallengesCheckTheScheduleBelow.
  ///
  /// In zh, this message translates to:
  /// **'暂无进行中的挑战，可以看看下方的时间安排'**
  String get flowNoActiveChallengesCheckTheScheduleBelow;

  /// No description provided for @flowCurrentPhase.
  ///
  /// In zh, this message translates to:
  /// **'当前阶段'**
  String get flowCurrentPhase;

  /// No description provided for @flowLIFEPhase1Phase2.
  ///
  /// In zh, this message translates to:
  /// **'LIFE 一阶段 / 二阶段'**
  String get flowLIFEPhase1Phase2;

  /// No description provided for @flowInProgress.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get flowInProgress;

  /// No description provided for @flowPhase1P0.
  ///
  /// In zh, this message translates to:
  /// **'一阶段 {p0}'**
  String flowPhase1P0(String p0);

  /// No description provided for @flowPhase2P0.
  ///
  /// In zh, this message translates to:
  /// **'二阶段 {p0}'**
  String flowPhase2P0(String p0);

  /// No description provided for @flowMarkedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'已标记 {p0} / {p1}'**
  String flowMarkedP0P1(String p0, String p1);

  /// No description provided for @flowTapASongToToggleCompletion.
  ///
  /// In zh, this message translates to:
  /// **'点击歌曲可切换完成状态'**
  String get flowTapASongToToggleCompletion;

  /// No description provided for @flowEnableMarkingThenTapSongsToRecord.
  ///
  /// In zh, this message translates to:
  /// **'开启标记后点歌曲记录完成情况'**
  String get flowEnableMarkingThenTapSongsToRecord;

  /// No description provided for @flowMarkingMode.
  ///
  /// In zh, this message translates to:
  /// **'标记模式'**
  String get flowMarkingMode;

  /// No description provided for @flowCouldNotLoadTheGuideTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'攻略加载失败，请稍后重试'**
  String get flowCouldNotLoadTheGuideTryAgain;

  /// No description provided for @flowSongIDP02.
  ///
  /// In zh, this message translates to:
  /// **'歌曲 ID {p0}'**
  String flowSongIDP02(String p0);

  /// No description provided for @flowRefreshTheLibraryToShowSongInformation.
  ///
  /// In zh, this message translates to:
  /// **'刷新曲库后显示歌曲信息'**
  String get flowRefreshTheLibraryToShowSongInformation;

  /// No description provided for @flowRefreshGateList.
  ///
  /// In zh, this message translates to:
  /// **'刷新门列表'**
  String get flowRefreshGateList;

  /// No description provided for @flowEnterYourLXNSPersonalAPIKey.
  ///
  /// In zh, this message translates to:
  /// **'请输入落雪个人 API 密钥'**
  String get flowEnterYourLXNSPersonalAPIKey;

  /// No description provided for @flowLXNSAPIKeySaved.
  ///
  /// In zh, this message translates to:
  /// **'落雪 API 密钥已保存'**
  String get flowLXNSAPIKeySaved;

  /// No description provided for @flowSavedLocallyItWillBeLinkedTo.
  ///
  /// In zh, this message translates to:
  /// **'已本地保存，同步时将自动绑定到云端'**
  String get flowSavedLocallyItWillBeLinkedTo;

  /// No description provided for @flowSetYourLXNSPersonalAPIKeyFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先设置落雪个人 API 密钥'**
  String get flowSetYourLXNSPersonalAPIKeyFirst;

  /// No description provided for @flowHowDoIGetIt.
  ///
  /// In zh, this message translates to:
  /// **'如何获取？'**
  String get flowHowDoIGetIt;

  /// No description provided for @flowThenScrollToTheBottomToFind.
  ///
  /// In zh, this message translates to:
  /// **'，滑到页面最底部即可找到个人 API 密钥。'**
  String get flowThenScrollToTheBottomToFind;

  /// No description provided for @flowLXNSAPIKeyIsSet.
  ///
  /// In zh, this message translates to:
  /// **'落雪 API 密钥已设置'**
  String get flowLXNSAPIKeyIsSet;

  /// No description provided for @flowClosesAutomaticallyInP0S.
  ///
  /// In zh, this message translates to:
  /// **'{p0}s 后自动关闭'**
  String flowClosesAutomaticallyInP0S(String p0);

  /// No description provided for @flowP0GotItP1Points.
  ///
  /// In zh, this message translates to:
  /// **'🎉 {p0} 答对了! +{p1}分'**
  String flowP0GotItP1Points(String p0, String p1);

  /// No description provided for @flowNoConfirmationReceivedCheckYourConnectionAnd.
  ///
  /// In zh, this message translates to:
  /// **'操作未收到确认，请检查连接后重试'**
  String get flowNoConfirmationReceivedCheckYourConnectionAnd;

  /// No description provided for @flowTimingStartsWhenTheRoundBeginsNot.
  ///
  /// In zh, this message translates to:
  /// **'注意：计时是从「回合开始」算的，不是从「猜中上一首」算的。所以后面几首天然比第一首慢 —— 不是你的错觉。'**
  String get flowTimingStartsWhenTheRoundBeginsNot;

  /// No description provided for @flowConfirmLeaving.
  ///
  /// In zh, this message translates to:
  /// **'确认离开'**
  String get flowConfirmLeaving;

  /// No description provided for @flowLeaveThisRoom.
  ///
  /// In zh, this message translates to:
  /// **'是否离开当前房间？'**
  String get flowLeaveThisRoom;

  /// No description provided for @flowLeave.
  ///
  /// In zh, this message translates to:
  /// **'离开'**
  String get flowLeave;

  /// No description provided for @flowNoConfirmationOfLeavingReceivedPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'退出房间未收到确认，请重试'**
  String get flowNoConfirmationOfLeavingReceivedPleaseRetry;

  /// No description provided for @flowCouldNotLeaveRoomP0.
  ///
  /// In zh, this message translates to:
  /// **'退出房间失败：{p0}'**
  String flowCouldNotLeaveRoomP0(String p0);

  /// No description provided for @flowRestoringGame.
  ///
  /// In zh, this message translates to:
  /// **'正在恢复对局…'**
  String get flowRestoringGame;

  /// No description provided for @flowWaitingForTheGameToStart.
  ///
  /// In zh, this message translates to:
  /// **'等待游戏开始...'**
  String get flowWaitingForTheGameToStart;

  /// No description provided for @flowGameOver.
  ///
  /// In zh, this message translates to:
  /// **'游戏结束!'**
  String get flowGameOver;

  /// No description provided for @flowPlayAgain.
  ///
  /// In zh, this message translates to:
  /// **'再来一局'**
  String get flowPlayAgain;

  /// No description provided for @flowRoundOver.
  ///
  /// In zh, this message translates to:
  /// **'回合结束!'**
  String get flowRoundOver;

  /// No description provided for @flowNextRound2.
  ///
  /// In zh, this message translates to:
  /// **'下一轮'**
  String get flowNextRound2;

  /// No description provided for @flowYouSurrenderedWaitingForOtherPlayers.
  ///
  /// In zh, this message translates to:
  /// **'已投降，请等待其他玩家……'**
  String get flowYouSurrenderedWaitingForOtherPlayers;

  /// No description provided for @flowTimeRemainingP0S.
  ///
  /// In zh, this message translates to:
  /// **'⏱️ 剩余时间: {p0} 秒'**
  String flowTimeRemainingP0S(String p0);

  /// No description provided for @flowWaitingForServerConfirmation.
  ///
  /// In zh, this message translates to:
  /// **'正在等待服务端确认…'**
  String get flowWaitingForServerConfirmation;

  /// No description provided for @flowTimeIsUpWaitingForRoundResults.
  ///
  /// In zh, this message translates to:
  /// **'时间到，正在等待回合结算…'**
  String get flowTimeIsUpWaitingForRoundResults;

  /// No description provided for @flowSearchSongIDBPMChartDesignerAnd.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌曲、ID、BPM、谱师等'**
  String get flowSearchSongIDBPMChartDesignerAnd;

  /// No description provided for @flowTimeLeft.
  ///
  /// In zh, this message translates to:
  /// **'剩余时间'**
  String get flowTimeLeft;

  /// No description provided for @flowGuessesLeft.
  ///
  /// In zh, this message translates to:
  /// **'剩余次数'**
  String get flowGuessesLeft;

  /// No description provided for @flowP0Points.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 分'**
  String flowP0Points(String p0);

  /// No description provided for @flowThisSongHasP0Aliases.
  ///
  /// In zh, this message translates to:
  /// **'该歌曲共有 {p0} 个别名'**
  String flowThisSongHasP0Aliases(String p0);

  /// No description provided for @flowNoAliasesAvailableGuessFromTheSong.
  ///
  /// In zh, this message translates to:
  /// **'暂无别名数据，请根据歌曲信息猜歌'**
  String get flowNoAliasesAvailableGuessFromTheSong;

  /// No description provided for @flowThisRoundHasEnded.
  ///
  /// In zh, this message translates to:
  /// **'本回合已结束'**
  String get flowThisRoundHasEnded;

  /// No description provided for @flowP0P1SongsRemaining.
  ///
  /// In zh, this message translates to:
  /// **'剩余 {p0} / {p1} 首'**
  String flowP0P1SongsRemaining(String p0, String p1);

  /// No description provided for @flowRevealed.
  ///
  /// In zh, this message translates to:
  /// **'已开:'**
  String get flowRevealed;

  /// No description provided for @flowCharacters.
  ///
  /// In zh, this message translates to:
  /// **'字'**
  String get flowCharacters;

  /// No description provided for @flowPreparingCoverClue.
  ///
  /// In zh, this message translates to:
  /// **'正在准备曲绘线索…'**
  String get flowPreparingCoverClue;

  /// No description provided for @flowWaitingForPlayersToLoadTheCover.
  ///
  /// In zh, this message translates to:
  /// **'等待玩家加载曲绘…'**
  String get flowWaitingForPlayersToLoadTheCover;

  /// No description provided for @flowFlashingRememberIt.
  ///
  /// In zh, this message translates to:
  /// **'快闪中……记住它！'**
  String get flowFlashingRememberIt;

  /// No description provided for @flowTheCoverIsHiddenGuessFromMemory.
  ///
  /// In zh, this message translates to:
  /// **'曲绘已消失，凭记忆猜歌名'**
  String get flowTheCoverIsHiddenGuessFromMemory;

  /// No description provided for @flowP0P1TilesRevealedP2.
  ///
  /// In zh, this message translates to:
  /// **'已揭示 {p0} / {p1} 块{p2}'**
  String flowP0P1TilesRevealedP2(String p0, String p1, String p2);

  /// No description provided for @flowPaused2.
  ///
  /// In zh, this message translates to:
  /// **'（已暂停）'**
  String get flowPaused2;

  /// No description provided for @flowPreparingChartExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'正在准备谱面片段…'**
  String get flowPreparingChartExcerpt;

  /// No description provided for @flowNoReplaysLeft.
  ///
  /// In zh, this message translates to:
  /// **'复播次数已用完'**
  String get flowNoReplaysLeft;

  /// No description provided for @flowGuessTheSongFromThisCoverFragment.
  ///
  /// In zh, this message translates to:
  /// **'根据截取的曲绘部分猜歌名'**
  String get flowGuessTheSongFromThisCoverFragment;

  /// No description provided for @flowOriginalCover.
  ///
  /// In zh, this message translates to:
  /// **'原始曲绘'**
  String get flowOriginalCover;

  /// No description provided for @flowBlurP0.
  ///
  /// In zh, this message translates to:
  /// **'模糊程度: {p0}%'**
  String flowBlurP0(String p0);

  /// No description provided for @flowSongExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'歌曲片段'**
  String get flowSongExcerpt;

  /// No description provided for @flowTheGameHasEnded.
  ///
  /// In zh, this message translates to:
  /// **'游戏已结束'**
  String get flowTheGameHasEnded;

  /// No description provided for @flowReplay.
  ///
  /// In zh, this message translates to:
  /// **'重新播放'**
  String get flowReplay;

  /// No description provided for @flowPlaySongExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'播放歌曲片段'**
  String get flowPlaySongExcerpt;

  /// No description provided for @flowMultiplayerRoom.
  ///
  /// In zh, this message translates to:
  /// **'多人房间'**
  String get flowMultiplayerRoom;

  /// No description provided for @flowP0RoundP1P2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 第 {p1}/{p2} 轮'**
  String flowP0RoundP1P2(String p0, String p1, String p2);

  /// No description provided for @flowReconnect.
  ///
  /// In zh, this message translates to:
  /// **'重新连接'**
  String get flowReconnect;

  /// No description provided for @flowCouldNotCreateRoomP0.
  ///
  /// In zh, this message translates to:
  /// **'创建房间失败：{p0}'**
  String flowCouldNotCreateRoomP0(String p0);

  /// No description provided for @flowCouldNotJoinRoomP0.
  ///
  /// In zh, this message translates to:
  /// **'加入房间失败：{p0}'**
  String flowCouldNotJoinRoomP0(String p0);

  /// No description provided for @flowYouAreStillInRoomP0.
  ///
  /// In zh, this message translates to:
  /// **'你还在房间 {p0} 里'**
  String flowYouAreStillInRoomP0(String p0);

  /// No description provided for @flowP0P1PlayersTapToReturn.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · {p1} 人 · 点击返回'**
  String flowP0P1PlayersTapToReturn(String p0, String p1);

  /// No description provided for @flowCreateRoom.
  ///
  /// In zh, this message translates to:
  /// **'创建房间'**
  String get flowCreateRoom;

  /// No description provided for @flowChooseAModeAndRulesThenInvite.
  ///
  /// In zh, this message translates to:
  /// **'选择玩法和规则，邀请好友一起猜歌'**
  String get flowChooseAModeAndRulesThenInvite;

  /// No description provided for @flowJoinRoom.
  ///
  /// In zh, this message translates to:
  /// **'加入房间'**
  String get flowJoinRoom;

  /// No description provided for @flowEnterARoomCodeSharedByA.
  ///
  /// In zh, this message translates to:
  /// **'输入好友分享的房间码'**
  String get flowEnterARoomCodeSharedByA;

  /// No description provided for @flowCouldNotCreateRoom.
  ///
  /// In zh, this message translates to:
  /// **'创建房间失败'**
  String get flowCouldNotCreateRoom;

  /// No description provided for @flowCouldNotCreateRoomP02.
  ///
  /// In zh, this message translates to:
  /// **'创建房间失败: {p0}'**
  String flowCouldNotCreateRoomP02(String p0);

  /// No description provided for @flow0ShowsTheOriginalHigherValuesCreate2.
  ///
  /// In zh, this message translates to:
  /// **'0% 为原图，数值越高，像素块越大。房间内所有玩家使用相同破坏程度。'**
  String get flow0ShowsTheOriginalHigherValuesCreate2;

  /// No description provided for @flowSpeedPitchMultiplier.
  ///
  /// In zh, this message translates to:
  /// **'变速变调倍率'**
  String get flowSpeedPitchMultiplier;

  /// No description provided for @flowRestoreDefaults.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认设置'**
  String get flowRestoreDefaults;

  /// No description provided for @flowGameMode.
  ///
  /// In zh, this message translates to:
  /// **'游戏模式'**
  String get flowGameMode;

  /// No description provided for @flowMaximumPlayers.
  ///
  /// In zh, this message translates to:
  /// **'最大玩家数'**
  String get flowMaximumPlayers;

  /// No description provided for @flowP0Settings.
  ///
  /// In zh, this message translates to:
  /// **'{p0}设置'**
  String flowP0Settings(String p0);

  /// No description provided for @flowEnterRoomCode.
  ///
  /// In zh, this message translates to:
  /// **'输入房间码'**
  String get flowEnterRoomCode;

  /// No description provided for @flowEnterA6DigitCodeOrThe.
  ///
  /// In zh, this message translates to:
  /// **'输入 6 位房间码，也支持完整房间 ID'**
  String get flowEnterA6DigitCodeOrThe;

  /// No description provided for @flowPasteRoomCode.
  ///
  /// In zh, this message translates to:
  /// **'粘贴房间码'**
  String get flowPasteRoomCode;

  /// No description provided for @flowHowDoIGetARoomCode.
  ///
  /// In zh, this message translates to:
  /// **'如何获取房间码？'**
  String get flowHowDoIGetARoomCode;

  /// No description provided for @flowUpdateDownloadedInstallWhenConvenient.
  ///
  /// In zh, this message translates to:
  /// **'更新已下载，可在方便时安装'**
  String get flowUpdateDownloadedInstallWhenConvenient;

  /// No description provided for @flowViewInstallation.
  ///
  /// In zh, this message translates to:
  /// **'查看安装'**
  String get flowViewInstallation;

  /// No description provided for @flowView.
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get flowView;

  /// No description provided for @flowPreparingTheUpdateInTheBackgroundYou.
  ///
  /// In zh, this message translates to:
  /// **'正在后台准备更新，可以继续使用 App'**
  String get flowPreparingTheUpdateInTheBackgroundYou;

  /// No description provided for @flowExportingP0InTheBackgroundYouCan.
  ///
  /// In zh, this message translates to:
  /// **'正在后台导出{p0}，可以继续其它操作'**
  String flowExportingP0InTheBackgroundYouCan(String p0);

  /// No description provided for @flowCouldNotExportP0PleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'{p0}导出失败，请重试'**
  String flowCouldNotExportP0PleaseRetry(String p0);

  /// No description provided for @flowCouldNotExportP0CheckStoragePermission.
  ///
  /// In zh, this message translates to:
  /// **'{p0}导出失败，请检查存储权限后重试'**
  String flowCouldNotExportP0CheckStoragePermission(String p0);

  /// No description provided for @flowP0Exported.
  ///
  /// In zh, this message translates to:
  /// **'{p0}导出成功'**
  String flowP0Exported(String p0);

  /// No description provided for @flowCouldNotExportP0P1.
  ///
  /// In zh, this message translates to:
  /// **'{p0}导出失败：{p1}'**
  String flowCouldNotExportP0P1(String p0, String p1);

  /// No description provided for @flowCouldNotLoadAppearanceReopenThisPage.
  ///
  /// In zh, this message translates to:
  /// **'装扮未能读取，请重新打开此页'**
  String get flowCouldNotLoadAppearanceReopenThisPage;

  /// No description provided for @flowChiffonMaiClosedUnexpectedlyLastTime.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 上次异常退出'**
  String get flowChiffonMaiClosedUnexpectedlyLastTime;

  /// No description provided for @flowReasonP0AutomaticLogExportFailedExport.
  ///
  /// In zh, this message translates to:
  /// **'原因：{p0}。\n日志自动导出失败，可以在「我的 → 打印日志」手动导出。'**
  String flowReasonP0AutomaticLogExportFailedExport(String p0);

  /// No description provided for @flowChiffonChuAnAllInOneCHUNITHMTool.
  ///
  /// In zh, this message translates to:
  /// **'这是ChiffonChu，一站式中二工具'**
  String get flowChiffonChuAnAllInOneCHUNITHMTool;

  /// No description provided for @flowWebMiniGamesFromTheAWMCCommunity.
  ///
  /// In zh, this message translates to:
  /// **'来自AWMC社区出品的网页小游戏，持续迭代中！'**
  String get flowWebMiniGamesFromTheAWMCCommunity;

  /// No description provided for @flowAnInnovativeRhythmGameInspiredByRailways.
  ///
  /// In zh, this message translates to:
  /// **'融合铁路元素的创新音游'**
  String get flowAnInnovativeRhythmGameInspiredByRailways;

  /// No description provided for @flowAnOfflineMaimaiLibraryWithQuickCover.
  ///
  /// In zh, this message translates to:
  /// **'一个通过封面快速查询的离线本地maimai曲库'**
  String get flowAnOfflineMaimaiLibraryWithQuickCover;

  /// No description provided for @flowRefusedRequestToANonGatewayAddress.
  ///
  /// In zh, this message translates to:
  /// **'拒绝请求非网关地址: {p0}'**
  String flowRefusedRequestToANonGatewayAddress(String p0);

  /// No description provided for @flowUnsupportedMethodP0.
  ///
  /// In zh, this message translates to:
  /// **'不支持的方法: {p0}'**
  String flowUnsupportedMethodP0(String p0);

  /// No description provided for @flowRequestTimedOutP0S.
  ///
  /// In zh, this message translates to:
  /// **'请求超时（{p0}s）'**
  String flowRequestTimedOutP0S(String p0);

  /// No description provided for @flowCouldNotScheduleWriteP0.
  ///
  /// In zh, this message translates to:
  /// **'写入调度失败: {p0}'**
  String flowCouldNotScheduleWriteP0(String p0);

  /// No description provided for @flowMusicListMustContain14EntriesCurrently.
  ///
  /// In zh, this message translates to:
  /// **'musicList 长度必须为 1–4（当前 {p0}）'**
  String flowMusicListMustContain14EntriesCurrently(String p0);

  /// No description provided for @flowOnlyChargeId235IsSupported.
  ///
  /// In zh, this message translates to:
  /// **'仅支持 chargeId = 2 / 3 / 5（2 倍 / 3 倍 / 5 倍票）'**
  String get flowOnlyChargeId235IsSupported;

  /// No description provided for @flowOrderP0.
  ///
  /// In zh, this message translates to:
  /// **'排序：{p0}'**
  String flowOrderP0(String p0);

  /// No description provided for @flowSourceP0ExportedP1GeneratedByChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'数据源：{p0}\n导出时间：{p1}\nGenerated by ChiffonMai\n交流群：{p2}'**
  String flowSourceP0ExportedP1GeneratedByChiffonMai(
      String p0, String p1, String p2);

  /// No description provided for @flowCouldNotCreateRoomEnvironmentIDIs.
  ///
  /// In zh, this message translates to:
  /// **'创建房间失败: 环境ID未设置'**
  String get flowCouldNotCreateRoomEnvironmentIDIs;

  /// No description provided for @flowCouldNotCreateRoomNotSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'创建房间失败: 用户未登录'**
  String get flowCouldNotCreateRoomNotSignedIn;

  /// No description provided for @flowCouldNotJoinRoomP02.
  ///
  /// In zh, this message translates to:
  /// **'加入房间失败: {p0}'**
  String flowCouldNotJoinRoomP02(String p0);

  /// No description provided for @flowCouldNotRejoinRoomP0.
  ///
  /// In zh, this message translates to:
  /// **'重新加入房间失败: {p0}'**
  String flowCouldNotRejoinRoomP0(String p0);

  /// No description provided for @flowCouldNotChangeReadyStatusP0.
  ///
  /// In zh, this message translates to:
  /// **'设置准备状态失败: {p0}'**
  String flowCouldNotChangeReadyStatusP0(String p0);

  /// No description provided for @flowCouldNotChangeSurrenderStatusP0.
  ///
  /// In zh, this message translates to:
  /// **'设置投降状态失败: {p0}'**
  String flowCouldNotChangeSurrenderStatusP0(String p0);

  /// No description provided for @flowCouldNotStartGameP0.
  ///
  /// In zh, this message translates to:
  /// **'开始游戏失败: {p0}'**
  String flowCouldNotStartGameP0(String p0);

  /// No description provided for @flowCouldNotStartNextRoundP0.
  ///
  /// In zh, this message translates to:
  /// **'开始下一回合失败: {p0}'**
  String flowCouldNotStartNextRoundP0(String p0);

  /// No description provided for @flowCouldNotSubmitGuessP0.
  ///
  /// In zh, this message translates to:
  /// **'提交猜测失败: {p0}'**
  String flowCouldNotSubmitGuessP0(String p0);

  /// No description provided for @flowCouldNotRevealLetterP0.
  ///
  /// In zh, this message translates to:
  /// **'开字母失败: {p0}'**
  String flowCouldNotRevealLetterP0(String p0);

  /// No description provided for @flowCouldNotSurrenderP0.
  ///
  /// In zh, this message translates to:
  /// **'投降失败: {p0}'**
  String flowCouldNotSurrenderP0(String p0);

  /// No description provided for @flowCouldNotUploadSongsP0.
  ///
  /// In zh, this message translates to:
  /// **'上传歌曲失败: {p0}'**
  String flowCouldNotUploadSongsP0(String p0);

  /// No description provided for @flowCouldNotGetSongCountP0.
  ///
  /// In zh, this message translates to:
  /// **'获取歌曲数量失败: {p0}'**
  String flowCouldNotGetSongCountP0(String p0);

  /// No description provided for @flowCouldNotParseMessageP0.
  ///
  /// In zh, this message translates to:
  /// **'消息解析失败: {p0}'**
  String flowCouldNotParseMessageP0(String p0);

  /// No description provided for @flowYellow.
  ///
  /// In zh, this message translates to:
  /// **'黄'**
  String get flowYellow;

  /// No description provided for @flowCurrentSaveLocation.
  ///
  /// In zh, this message translates to:
  /// **'当前保存位置'**
  String get flowCurrentSaveLocation;

  /// No description provided for @flowUseTheDefaultPublicDirectoryOrChoose.
  ///
  /// In zh, this message translates to:
  /// **'可以使用应用默认公开目录，或选择一个自定义文件夹。'**
  String get flowUseTheDefaultPublicDirectoryOrChoose;

  /// No description provided for @flowCouldNotChooseSaveFolderP0.
  ///
  /// In zh, this message translates to:
  /// **'选择保存目录失败：{p0}'**
  String flowCouldNotChooseSaveFolderP0(String p0);

  /// No description provided for @flowChooseAnotherFolder.
  ///
  /// In zh, this message translates to:
  /// **'选择其他目录'**
  String get flowChooseAnotherFolder;

  /// No description provided for @flowUseDefaultPath.
  ///
  /// In zh, this message translates to:
  /// **'使用默认路径'**
  String get flowUseDefaultPath;

  /// No description provided for @flowThisFolderIsNotWritableChooseAnother.
  ///
  /// In zh, this message translates to:
  /// **'这个目录不可写，请换一个文件夹。'**
  String get flowThisFolderIsNotWritableChooseAnother;

  /// No description provided for @flowCannotImport.
  ///
  /// In zh, this message translates to:
  /// **'无法导入'**
  String get flowCannotImport;

  /// No description provided for @flowImportCompleteP0.
  ///
  /// In zh, this message translates to:
  /// **'导入完成：{p0}'**
  String flowImportCompleteP0(String p0);

  /// No description provided for @flowP0FoldersP1Charts.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 个收藏夹、{p1} 个谱面'**
  String flowP0FoldersP1Charts(String p0, String p1);

  /// No description provided for @flowP0P1Charts2.
  ///
  /// In zh, this message translates to:
  /// **'· {p0}（{p1} 个谱面）'**
  String flowP0P1Charts2(String p0, String p1);

  /// No description provided for @flowP0MoreFolders.
  ///
  /// In zh, this message translates to:
  /// **'· 其余 {p0} 个收藏夹…'**
  String flowP0MoreFolders(String p0);

  /// No description provided for @flowMergeWithExistingFolders.
  ///
  /// In zh, this message translates to:
  /// **'合并到现有收藏夹'**
  String get flowMergeWithExistingFolders;

  /// No description provided for @flowFoldersWithTheSameNameAreMerged.
  ///
  /// In zh, this message translates to:
  /// **'同名收藏夹会合并，重复谱面自动跳过'**
  String get flowFoldersWithTheSameNameAreMerged;

  /// No description provided for @flowReplaceExistingFavorites.
  ///
  /// In zh, this message translates to:
  /// **'覆盖导入'**
  String get flowReplaceExistingFavorites;

  /// No description provided for @flowClearAllCurrentFoldersThenImportThe.
  ///
  /// In zh, this message translates to:
  /// **'先清空当前所有收藏夹，再导入文件内容'**
  String get flowClearAllCurrentFoldersThenImportThe;

  /// No description provided for @flowImport.
  ///
  /// In zh, this message translates to:
  /// **'导入'**
  String get flowImport;

  /// No description provided for @flowP0Loading.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，加载中'**
  String flowP0Loading(String p0);

  /// No description provided for @flowUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂不可用'**
  String get flowUnavailable;

  /// No description provided for @flowIncrease.
  ///
  /// In zh, this message translates to:
  /// **'，增加'**
  String get flowIncrease;

  /// No description provided for @flowDecrease.
  ///
  /// In zh, this message translates to:
  /// **'，减少'**
  String get flowDecrease;

  /// No description provided for @flowP0P1P2BeijingTime.
  ///
  /// In zh, this message translates to:
  /// **'{p0}-{p1}-{p2} · 北京时间'**
  String flowP0P1P2BeijingTime(String p0, String p1, String p2);

  /// No description provided for @flowDoNotShowThisAnnouncementAgain.
  ///
  /// In zh, this message translates to:
  /// **'不再提示本条公告'**
  String get flowDoNotShowThisAnnouncementAgain;

  /// No description provided for @flowCouldNotLoadImageTapToRetry.
  ///
  /// In zh, this message translates to:
  /// **'图片加载失败，点击重试'**
  String get flowCouldNotLoadImageTapToRetry;

  /// No description provided for @flowEnlargeAnnouncementImage.
  ///
  /// In zh, this message translates to:
  /// **'放大公告图片'**
  String get flowEnlargeAnnouncementImage;

  /// No description provided for @flowDecreaseP0ByOne.
  ///
  /// In zh, this message translates to:
  /// **'{p0}减一'**
  String flowDecreaseP0ByOne(String p0);

  /// No description provided for @flowIncreaseP0ByOne.
  ///
  /// In zh, this message translates to:
  /// **'{p0}加一'**
  String flowIncreaseP0ByOne(String p0);

  /// No description provided for @flowInstallUpdate.
  ///
  /// In zh, this message translates to:
  /// **'安装更新'**
  String get flowInstallUpdate;

  /// No description provided for @flowDownloadUpdateInBackground.
  ///
  /// In zh, this message translates to:
  /// **'后台下载更新'**
  String get flowDownloadUpdateInBackground;

  /// No description provided for @flowNoDownloadTask.
  ///
  /// In zh, this message translates to:
  /// **'暂无下载任务'**
  String get flowNoDownloadTask;

  /// No description provided for @flowKeepUsingTheApp.
  ///
  /// In zh, this message translates to:
  /// **'继续使用 App'**
  String get flowKeepUsingTheApp;

  /// No description provided for @flowCancelInstallationTask.
  ///
  /// In zh, this message translates to:
  /// **'取消安装任务'**
  String get flowCancelInstallationTask;

  /// No description provided for @flowCancelDownload.
  ///
  /// In zh, this message translates to:
  /// **'取消下载'**
  String get flowCancelDownload;

  /// No description provided for @flowDownloadAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新下载'**
  String get flowDownloadAgain;

  /// No description provided for @flowAllowInstallation.
  ///
  /// In zh, this message translates to:
  /// **'允许安装'**
  String get flowAllowInstallation;

  /// No description provided for @flowInstallNow.
  ///
  /// In zh, this message translates to:
  /// **'立即安装'**
  String get flowInstallNow;

  /// No description provided for @flowCalculatingCacheSize.
  ///
  /// In zh, this message translates to:
  /// **'正在统计缓存占用…'**
  String get flowCalculatingCacheSize;

  /// No description provided for @flowTotalUsageP0.
  ///
  /// In zh, this message translates to:
  /// **'总占用 {p0}'**
  String flowTotalUsageP0(String p0);

  /// No description provided for @flowAudioCache.
  ///
  /// In zh, this message translates to:
  /// **'音源缓存'**
  String get flowAudioCache;

  /// No description provided for @flowCalculating3.
  ///
  /// In zh, this message translates to:
  /// **'统计中…'**
  String get flowCalculating3;

  /// No description provided for @flowP0FilesTotalP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 个文件\n共计 {p1}'**
  String flowP0FilesTotalP1(String p0, String p1);

  /// No description provided for @flowPVCache.
  ///
  /// In zh, this message translates to:
  /// **'PV缓存'**
  String get flowPVCache;

  /// No description provided for @flowMaidataCache.
  ///
  /// In zh, this message translates to:
  /// **'maidata缓存'**
  String get flowMaidataCache;

  /// No description provided for @flowReloadBaseMaidata.
  ///
  /// In zh, this message translates to:
  /// **'重新拉取基础量maidata'**
  String get flowReloadBaseMaidata;

  /// No description provided for @flowCleaningP0.
  ///
  /// In zh, this message translates to:
  /// **'正在清理… {p0}%'**
  String flowCleaningP0(String p0);

  /// No description provided for @flowCleaning.
  ///
  /// In zh, this message translates to:
  /// **'清理中…'**
  String get flowCleaning;

  /// No description provided for @flowClear2.
  ///
  /// In zh, this message translates to:
  /// **'清理'**
  String get flowClear2;

  /// No description provided for @flowNoteSpeedP0P1.
  ///
  /// In zh, this message translates to:
  /// **'流速 {p0} · {p1}'**
  String flowNoteSpeedP0P1(String p0, String p1);

  /// No description provided for @flowNoteSpeed.
  ///
  /// In zh, this message translates to:
  /// **'流速'**
  String get flowNoteSpeed;

  /// No description provided for @flowMirror.
  ///
  /// In zh, this message translates to:
  /// **'镜像'**
  String get flowMirror;

  /// No description provided for @flowRandomDifficultyPool.
  ///
  /// In zh, this message translates to:
  /// **'难度随机池'**
  String get flowRandomDifficultyPool;

  /// No description provided for @flowP0ConstantP12.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 定数 {p1}'**
  String flowP0ConstantP12(String p0, String p1);

  /// No description provided for @flowUTAGE2.
  ///
  /// In zh, this message translates to:
  /// **'宴会'**
  String get flowUTAGE2;

  /// No description provided for @flowResetTodaySStatistics.
  ///
  /// In zh, this message translates to:
  /// **'重置今日统计？'**
  String get flowResetTodaySStatistics;

  /// No description provided for @flowClearTodaySCorrectIncorrectGuessesTimes.
  ///
  /// In zh, this message translates to:
  /// **'将清空当前玩法今日的正确、错误、用时和连胜记录。'**
  String get flowClearTodaySCorrectIncorrectGuessesTimes;

  /// No description provided for @flowP0SRemaining.
  ///
  /// In zh, this message translates to:
  /// **'剩余 {p0} 秒'**
  String flowP0SRemaining(String p0);

  /// No description provided for @flowResetTodaySStatistics2.
  ///
  /// In zh, this message translates to:
  /// **'重置今日统计'**
  String get flowResetTodaySStatistics2;

  /// No description provided for @flowResetStatistics.
  ///
  /// In zh, this message translates to:
  /// **'重置统计'**
  String get flowResetStatistics;

  /// No description provided for @flowThisGameHasEnded.
  ///
  /// In zh, this message translates to:
  /// **'本局已结束'**
  String get flowThisGameHasEnded;

  /// No description provided for @flowAnswerP0.
  ///
  /// In zh, this message translates to:
  /// **'正确答案：{p0}'**
  String flowAnswerP0(String p0);

  /// No description provided for @flowOriginalAudioExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'原声片段'**
  String get flowOriginalAudioExcerpt;

  /// No description provided for @flowPreparingOriginalAudio.
  ///
  /// In zh, this message translates to:
  /// **'正在准备原声…'**
  String get flowPreparingOriginalAudio;

  /// No description provided for @flowTheSameExcerptPlayedForwardAtOriginal.
  ///
  /// In zh, this message translates to:
  /// **'本轮同一段音源，按原速正向播放'**
  String get flowTheSameExcerptPlayedForwardAtOriginal;

  /// No description provided for @flowSelectAll2.
  ///
  /// In zh, this message translates to:
  /// **'选择全部'**
  String get flowSelectAll2;

  /// No description provided for @flowCurrentAll.
  ///
  /// In zh, this message translates to:
  /// **'当前：全部'**
  String get flowCurrentAll;

  /// No description provided for @flowP0SelectedNoneMeansAll.
  ///
  /// In zh, this message translates to:
  /// **'已选 {p0} 项，不选表示全部'**
  String flowP0SelectedNoneMeansAll(String p0);

  /// No description provided for @flowMASTERTags.
  ///
  /// In zh, this message translates to:
  /// **'MASTER标签'**
  String get flowMASTERTags;

  /// No description provided for @flowGuessHistoryP0.
  ///
  /// In zh, this message translates to:
  /// **'猜测历史 ({p0})'**
  String flowGuessHistoryP0(String p0);

  /// No description provided for @flowOldestFirst.
  ///
  /// In zh, this message translates to:
  /// **'从早到晚'**
  String get flowOldestFirst;

  /// No description provided for @flowNewestFirst.
  ///
  /// In zh, this message translates to:
  /// **'从晚到早'**
  String get flowNewestFirst;

  /// No description provided for @flowCouldNotOpenTheGuideSourceLink.
  ///
  /// In zh, this message translates to:
  /// **'无法打开攻略来源，链接已复制到剪贴板'**
  String get flowCouldNotOpenTheGuideSourceLink;

  /// No description provided for @flowDataSourceAWMCKALEIDXSCOPE.
  ///
  /// In zh, this message translates to:
  /// **'数据来源：AWMC KALEIDXSCOPE'**
  String get flowDataSourceAWMCKALEIDXSCOPE;

  /// No description provided for @flowRoom.
  ///
  /// In zh, this message translates to:
  /// **'房间 '**
  String get flowRoom;

  /// No description provided for @flowP0PlayersP1.
  ///
  /// In zh, this message translates to:
  /// **' · {p0} 人 · {p1}'**
  String flowP0PlayersP1(String p0, String p1);

  /// No description provided for @flowCopyRoomCode.
  ///
  /// In zh, this message translates to:
  /// **'复制房间码'**
  String get flowCopyRoomCode;

  /// No description provided for @flowRoomCodeCopied.
  ///
  /// In zh, this message translates to:
  /// **'房间码已复制'**
  String get flowRoomCodeCopied;

  /// No description provided for @flowInviteFriendsToGuessSongsTogether.
  ///
  /// In zh, this message translates to:
  /// **'邀请好友，一起猜歌'**
  String get flowInviteFriendsToGuessSongsTogether;

  /// No description provided for @flowRoomCode.
  ///
  /// In zh, this message translates to:
  /// **'房间码'**
  String get flowRoomCode;

  /// No description provided for @flowRoomCodeCopiedSendItToA.
  ///
  /// In zh, this message translates to:
  /// **'房间码已复制，发送给好友即可加入'**
  String get flowRoomCodeCopiedSendItToA;

  /// No description provided for @flowPlayerSlots.
  ///
  /// In zh, this message translates to:
  /// **'玩家席位'**
  String get flowPlayerSlots;

  /// No description provided for @flowP0P1PlayersP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0} / {p1} 人{p2}'**
  String flowP0P1PlayersP2(String p0, String p1, String p2);

  /// No description provided for @flowP0Ready.
  ///
  /// In zh, this message translates to:
  /// **' · {p0} 人准备'**
  String flowP0Ready(String p0);

  /// No description provided for @flowWaitingForPlayers.
  ///
  /// In zh, this message translates to:
  /// **'等待加入'**
  String get flowWaitingForPlayers;

  /// No description provided for @flowMe2.
  ///
  /// In zh, this message translates to:
  /// **' · 我'**
  String get flowMe2;

  /// No description provided for @flowNotReady.
  ///
  /// In zh, this message translates to:
  /// **'取消准备'**
  String get flowNotReady;

  /// No description provided for @flowReady.
  ///
  /// In zh, this message translates to:
  /// **'准备就绪'**
  String get flowReady;

  /// No description provided for @flowStartGame.
  ///
  /// In zh, this message translates to:
  /// **'开始游戏'**
  String get flowStartGame;

  /// No description provided for @flowDecreaseCount2.
  ///
  /// In zh, this message translates to:
  /// **'减少数量'**
  String get flowDecreaseCount2;

  /// No description provided for @flowIncreaseCount2.
  ///
  /// In zh, this message translates to:
  /// **'增加数量'**
  String get flowIncreaseCount2;

  /// No description provided for @flowConnectionRestored.
  ///
  /// In zh, this message translates to:
  /// **'已恢复网络连接'**
  String get flowConnectionRestored;

  /// No description provided for @flowOfflineShowingCachedData.
  ///
  /// In zh, this message translates to:
  /// **'当前离线 - 显示缓存数据'**
  String get flowOfflineShowingCachedData;

  /// No description provided for @flowDrawingP0SongsTapStopToReveal.
  ///
  /// In zh, this message translates to:
  /// **'正在抽取 {p0} 首 · 点击“停！”揭晓'**
  String flowDrawingP0SongsTapStopToReveal(String p0);

  /// No description provided for @flowCardP0WaitingToReveal.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 张卡片，等待揭晓'**
  String flowCardP0WaitingToReveal(String p0);

  /// No description provided for @flowCyclingCoverArt.
  ///
  /// In zh, this message translates to:
  /// **'曲绘轮播中…'**
  String get flowCyclingCoverArt;

  /// No description provided for @flowSongP0WaitingForYouToStop.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 首 · 等待你按停'**
  String flowSongP0WaitingForYouToStop(String p0);

  /// No description provided for @flowChiffonMaiIsAnAllInOneMobile.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 是一款专为 舞萌DX（maimai DX）玩家打造的一站式移动端工具类应用，聚合了曲库查询、成绩统计、Rating 计算、曲目推荐等多种实用功能，助力玩家提升游玩体验。'**
  String get flowChiffonMaiIsAnAllInOneMobile;

  /// No description provided for @flowProvidedTheBackgroundArtworkAndTheLovely.
  ///
  /// In zh, this message translates to:
  /// **'为本项目提供的背景图和戚风小狐狸（真的非常可爱）'**
  String get flowProvidedTheBackgroundArtworkAndTheLovely;

  /// No description provided for @flowContributedValuableIdeasForPersonalizedChartRecommendations.
  ///
  /// In zh, this message translates to:
  /// **'为本项目的个性化谱面推荐功能提供宝贵设计思路'**
  String get flowContributedValuableIdeasForPersonalizedChartRecommendations;

  /// No description provided for @flowContributedValuableFeedbackOnPageDesign.
  ///
  /// In zh, this message translates to:
  /// **'为本项目的页面设计提供了宝贵意见'**
  String get flowContributedValuableFeedbackOnPageDesign;

  /// No description provided for @flowProvidedPersonalPlayDataForDevelopmentAnd.
  ///
  /// In zh, this message translates to:
  /// **'提供了用于测试开发的个人游玩数据'**
  String get flowProvidedPersonalPlayDataForDevelopmentAnd;

  /// No description provided for @flowProposedChiffonMaiAndHelpedSparkTheProject.
  ///
  /// In zh, this message translates to:
  /// **'提议开发 ChiffonMai，为本项目诞生提供最初契机'**
  String get flowProposedChiffonMaiAndHelpedSparkTheProject;

  /// No description provided for @flowContributedManySuggestionsOnInterfaceDetailsAnd.
  ///
  /// In zh, this message translates to:
  /// **'为本项目在前端细节与交互体验上提供了诸多宝贵建议'**
  String get flowContributedManySuggestionsOnInterfaceDetailsAnd;

  /// No description provided for @flowProvidedTechnicalAndFinancialSupportThatGreatly.
  ///
  /// In zh, this message translates to:
  /// **'为本项目的开发提供了技术支持和经济支持，为项目的推进提供了极大的帮助'**
  String get flowProvidedTechnicalAndFinancialSupportThatGreatly;

  /// No description provided for @flowEveryoneInTheChiffonMaiCommunityGroup.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai交流群的全体群友'**
  String get flowEveryoneInTheChiffonMaiCommunityGroup;

  /// No description provided for @flowContributedManySuggestionsAndFeedbackDuringDevelopment.
  ///
  /// In zh, this message translates to:
  /// **'为本项目开发提供了诸多宝贵建议和反馈'**
  String get flowContributedManySuggestionsAndFeedbackDuringDevelopment;

  /// No description provided for @flowDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'水鱼查分器'**
  String get flowDivingFish;

  /// No description provided for @flowProvidesSongAndPlayerScoreDatabases.
  ///
  /// In zh, this message translates to:
  /// **'提供曲目数据库和玩家游玩记录数据库'**
  String get flowProvidesSongAndPlayerScoreDatabases;

  /// No description provided for @flowProvidesChartTagAndAliasDatabases.
  ///
  /// In zh, this message translates to:
  /// **'提供谱面标签数据库和别名数据库'**
  String get flowProvidesChartTagAndAliasDatabases;

  /// No description provided for @flowProvidesAnAliasDatabase.
  ///
  /// In zh, this message translates to:
  /// **'提供别名数据库'**
  String get flowProvidesAnAliasDatabase;

  /// No description provided for @flowLXNS.
  ///
  /// In zh, this message translates to:
  /// **'落雪咖啡屋'**
  String get flowLXNS;

  /// No description provided for @flowProvidesCollectiblesAudioSongAndPlayerScore.
  ///
  /// In zh, this message translates to:
  /// **'提供收藏品数据库、歌曲音源支持、曲目数据库和玩家游玩记录数据库'**
  String get flowProvidesCollectiblesAudioSongAndPlayerScore;

  /// No description provided for @flowProvidesChartConversionSupport.
  ///
  /// In zh, this message translates to:
  /// **'提供谱面转换支持'**
  String get flowProvidesChartConversionSupport;

  /// No description provided for @flowProvidesMaimaiServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'提供舞萌服务器状态信息'**
  String get flowProvidesMaimaiServerStatus;

  /// No description provided for @flowProvidesDivingFishLXNSSyncAndFinancial.
  ///
  /// In zh, this message translates to:
  /// **'提供水鱼查分器同步支持、落雪查分器同步支持和对本项目开发的经济支持'**
  String get flowProvidesDivingFishLXNSSyncAndFinancial;

  /// No description provided for @flowProvidesScoreSyncToDivingFishAnd.
  ///
  /// In zh, this message translates to:
  /// **'提供水鱼查分器和落雪查分器成绩同步支持'**
  String get flowProvidesScoreSyncToDivingFishAnd;

  /// No description provided for @flowProvidesScoreSyncToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'提供落雪查分器成绩同步支持'**
  String get flowProvidesScoreSyncToLXNS;

  /// No description provided for @flowProvidesASongDatabase.
  ///
  /// In zh, this message translates to:
  /// **'提供曲目数据库'**
  String get flowProvidesASongDatabase;

  /// No description provided for @flowProvidesWorldwideArcadeData.
  ///
  /// In zh, this message translates to:
  /// **'提供全球机厅相关数据'**
  String get flowProvidesWorldwideArcadeData;

  /// No description provided for @flowProvidesHighResolutionVersionArtwork.
  ///
  /// In zh, this message translates to:
  /// **'提供高清版本图片'**
  String get flowProvidesHighResolutionVersionArtwork;

  /// No description provided for @flowThankYouForYourDonations.
  ///
  /// In zh, this message translates to:
  /// **'感谢对本项目的捐献支持'**
  String get flowThankYouForYourDonations;

  /// No description provided for @flowMaintainer.
  ///
  /// In zh, this message translates to:
  /// **'维护者'**
  String get flowMaintainer;

  /// No description provided for @flowTheDeveloperBehindChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 背后的开发者。'**
  String get flowTheDeveloperBehindChiffonMai;

  /// No description provided for @flowSpecialThanks.
  ///
  /// In zh, this message translates to:
  /// **'特别致谢'**
  String get flowSpecialThanks;

  /// No description provided for @flowThanksToEveryoneWhoHelpedInNo.
  ///
  /// In zh, this message translates to:
  /// **'感谢每一位给予帮助的伙伴，排名不分先后。'**
  String get flowThanksToEveryoneWhoHelpedInNo;

  /// No description provided for @flowBilibili.
  ///
  /// In zh, this message translates to:
  /// **'B 站'**
  String get flowBilibili;

  /// No description provided for @flowEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get flowEmail;

  /// No description provided for @flowSignInFailedTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'登录失败，请稍后再试'**
  String get flowSignInFailedTryAgainLater;

  /// No description provided for @flowEnterTargetAchievement.
  ///
  /// In zh, this message translates to:
  /// **'请输入目标达成率'**
  String get flowEnterTargetAchievement;

  /// No description provided for @flowInvalidAchievementEnterANumberSuchAs.
  ///
  /// In zh, this message translates to:
  /// **'达成率格式错误，请输入有效的数字（如100.5000）'**
  String get flowInvalidAchievementEnterANumberSuchAs;

  /// No description provided for @flowEnterAchievementBetween0And101.
  ///
  /// In zh, this message translates to:
  /// **'达成率请输入0~101之间的数值'**
  String get flowEnterAchievementBetween0And101;

  /// No description provided for @flow50PointLoss2.
  ///
  /// In zh, this message translates to:
  /// **'50落'**
  String get flow50PointLoss2;

  /// No description provided for @flow100PointLoss2.
  ///
  /// In zh, this message translates to:
  /// **'100落'**
  String get flow100PointLoss2;

  /// No description provided for @flowBase100Bonus100.
  ///
  /// In zh, this message translates to:
  /// **'基础 100% · 奖励 100%'**
  String get flowBase100Bonus100;

  /// No description provided for @flowPERFECT50PointLoss.
  ///
  /// In zh, this message translates to:
  /// **'PERFECT · 50落'**
  String get flowPERFECT50PointLoss;

  /// No description provided for @flowBase100Bonus75.
  ///
  /// In zh, this message translates to:
  /// **'基础 100% · 奖励 75%'**
  String get flowBase100Bonus75;

  /// No description provided for @flowPERFECT100PointLoss.
  ///
  /// In zh, this message translates to:
  /// **'PERFECT · 100落'**
  String get flowPERFECT100PointLoss;

  /// No description provided for @flowBase100Bonus50.
  ///
  /// In zh, this message translates to:
  /// **'基础 100% · 奖励 50%'**
  String get flowBase100Bonus50;

  /// No description provided for @flowBase80Bonus40.
  ///
  /// In zh, this message translates to:
  /// **'基础 80% · 奖励 40%'**
  String get flowBase80Bonus40;

  /// No description provided for @flowBase60Bonus40.
  ///
  /// In zh, this message translates to:
  /// **'基础 60% · 奖励 40%'**
  String get flowBase60Bonus40;

  /// No description provided for @flowBase50Bonus40.
  ///
  /// In zh, this message translates to:
  /// **'基础 50% · 奖励 40%'**
  String get flowBase50Bonus40;

  /// No description provided for @flowBase40Bonus30.
  ///
  /// In zh, this message translates to:
  /// **'基础 40% · 奖励 30%'**
  String get flowBase40Bonus30;

  /// No description provided for @flowBase0Bonus0.
  ///
  /// In zh, this message translates to:
  /// **'基础 0% · 奖励 0%'**
  String get flowBase0Bonus0;

  /// No description provided for @flowNoLoss.
  ///
  /// In zh, this message translates to:
  /// **'无损失'**
  String get flowNoLoss;

  /// No description provided for @flowStayHome.
  ///
  /// In zh, this message translates to:
  /// **'不出勤'**
  String get flowStayHome;

  /// No description provided for @flowScoreTargetsBREAKDistribution.
  ///
  /// In zh, this message translates to:
  /// **'分数线 / 绝赞分布'**
  String get flowScoreTargetsBREAKDistribution;

  /// No description provided for @flowRatingTargets.
  ///
  /// In zh, this message translates to:
  /// **'Rating 线'**
  String get flowRatingTargets;

  /// No description provided for @flowCalculationMode.
  ///
  /// In zh, this message translates to:
  /// **'计算模式'**
  String get flowCalculationMode;

  /// No description provided for @flowByAchievement.
  ///
  /// In zh, this message translates to:
  /// **'按达成率'**
  String get flowByAchievement;

  /// No description provided for @flowByRating.
  ///
  /// In zh, this message translates to:
  /// **'按 Rating'**
  String get flowByRating;

  /// No description provided for @flowResult2.
  ///
  /// In zh, this message translates to:
  /// **'计算结果'**
  String get flowResult2;

  /// No description provided for @flowTargetRating2.
  ///
  /// In zh, this message translates to:
  /// **'目标Rating'**
  String get flowTargetRating2;

  /// No description provided for @flowEG143.
  ///
  /// In zh, this message translates to:
  /// **'如 14.3'**
  String get flowEG143;

  /// No description provided for @flowEG1005667.
  ///
  /// In zh, this message translates to:
  /// **'如 100.5667'**
  String get flowEG1005667;

  /// No description provided for @flowEG321.
  ///
  /// In zh, this message translates to:
  /// **'如 321'**
  String get flowEG321;

  /// No description provided for @flowAchievementP02.
  ///
  /// In zh, this message translates to:
  /// **'达成率{p0}'**
  String flowAchievementP02(String p0);

  /// No description provided for @flowNoteDistributionEditable.
  ///
  /// In zh, this message translates to:
  /// **'物量分布（可编辑）'**
  String get flowNoteDistributionEditable;

  /// No description provided for @flowScoreLossDetails.
  ///
  /// In zh, this message translates to:
  /// **'得分 / 失分详细'**
  String get flowScoreLossDetails;

  /// No description provided for @flowP0P1P2WeekdayP3.
  ///
  /// In zh, this message translates to:
  /// **'{p0}年{p1}月{p2}日 星期{p3}'**
  String flowP0P1P2WeekdayP3(String p0, String p1, String p2, String p3);

  /// No description provided for @flowExporting3.
  ///
  /// In zh, this message translates to:
  /// **'导出中...'**
  String get flowExporting3;

  /// No description provided for @flowExportBackupFile.
  ///
  /// In zh, this message translates to:
  /// **'导出备份文件'**
  String get flowExportBackupFile;

  /// No description provided for @flowRestoringData.
  ///
  /// In zh, this message translates to:
  /// **'正在恢复数据...'**
  String get flowRestoringData;

  /// No description provided for @flowImporting.
  ///
  /// In zh, this message translates to:
  /// **'导入中...'**
  String get flowImporting;

  /// No description provided for @flowChooseBackupFile.
  ///
  /// In zh, this message translates to:
  /// **'选择备份文件'**
  String get flowChooseBackupFile;

  /// No description provided for @flowImportClearsAllCurrentLocalDataBefore.
  ///
  /// In zh, this message translates to:
  /// **'⚠ 导入会先清空当前所有本地数据，再写入备份内容；\n　 备份里没有的项目（含各类缓存）会被一并抹掉。\n　 恢复过程中请不要退出页面。'**
  String get flowImportClearsAllCurrentLocalDataBefore;

  /// No description provided for @flowBackupFile.
  ///
  /// In zh, this message translates to:
  /// **'备份文件'**
  String get flowBackupFile;

  /// No description provided for @flowFindTheFileInDownloadsChiffonMaiIn.
  ///
  /// In zh, this message translates to:
  /// **'可在文件管理器的「下载/ChiffonMai/备份」文件夹中找到该文件。'**
  String get flowFindTheFileInDownloadsChiffonMaiIn;

  /// No description provided for @flowThePublicDirectoryIsNotWritableSaved3.
  ///
  /// In zh, this message translates to:
  /// **'公开目录不可写，已保存到应用文档目录。'**
  String get flowThePublicDirectoryIsNotWritableSaved3;

  /// No description provided for @flowRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get flowRename;

  /// No description provided for @flowConstantHighLow.
  ///
  /// In zh, this message translates to:
  /// **'按定数 (高→低)'**
  String get flowConstantHighLow;

  /// No description provided for @flowConstantLowHigh.
  ///
  /// In zh, this message translates to:
  /// **'按定数 (低→高)'**
  String get flowConstantLowHigh;

  /// No description provided for @flowAddedNewOld.
  ///
  /// In zh, this message translates to:
  /// **'按添加时间 (新→旧)'**
  String get flowAddedNewOld;

  /// No description provided for @flowAddedOldNew.
  ///
  /// In zh, this message translates to:
  /// **'按添加时间 (旧→新)'**
  String get flowAddedOldNew;

  /// No description provided for @flowSongTitleAZ.
  ///
  /// In zh, this message translates to:
  /// **'按歌曲名 (A-Z)'**
  String get flowSongTitleAZ;

  /// No description provided for @flowSignOut2.
  ///
  /// In zh, this message translates to:
  /// **'登出账号'**
  String get flowSignOut2;

  /// No description provided for @flowGetAnImportTokenForScoreSync.
  ///
  /// In zh, this message translates to:
  /// **'获取ImportToken以便同步成绩'**
  String get flowGetAnImportTokenForScoreSync;

  /// No description provided for @flowOnlineLinksAreUnavailableShowingLocallyCached.
  ///
  /// In zh, this message translates to:
  /// **'在线友链暂时不可用，当前显示本地缓存'**
  String get flowOnlineLinksAreUnavailableShowingLocallyCached;

  /// No description provided for @flowCouldNotGenerateRecommendationsP0.
  ///
  /// In zh, this message translates to:
  /// **'生成推荐失败：{p0}'**
  String flowCouldNotGenerateRecommendationsP0(String p0);

  /// No description provided for @flowMixed.
  ///
  /// In zh, this message translates to:
  /// **'混合'**
  String get flowMixed;

  /// No description provided for @flowSourceRatingP0DiffersFromTheLocally.
  ///
  /// In zh, this message translates to:
  /// **'数据源 Rating {p0}，与本地按成绩重算的结果不同，以重算为准'**
  String flowSourceRatingP0DiffersFromTheLocally(String p0);

  /// No description provided for @flowP0ScoresAreMissingFromTheSong.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 条成绩在曲库里找不到，按旧曲处理；刷新曲库后更准确'**
  String flowP0ScoresAreMissingFromTheSong(String p0);

  /// No description provided for @flowP0P12.
  ///
  /// In zh, this message translates to:
  /// **'{p0}月{p1}日'**
  String flowP0P12(String p0, String p1);

  /// No description provided for @flowP0Arcades.
  ///
  /// In zh, this message translates to:
  /// **'{p0}家'**
  String flowP0Arcades(String p0);

  /// No description provided for @flowP0ArcadesTotal.
  ///
  /// In zh, this message translates to:
  /// **'共{p0}家'**
  String flowP0ArcadesTotal(String p0);

  /// No description provided for @flowDivingFishSignInFailedTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'水鱼登录失败，请稍后重试'**
  String get flowDivingFishSignInFailedTryAgain;

  /// No description provided for @flowUserAgreement2.
  ///
  /// In zh, this message translates to:
  /// **'用户协议'**
  String get flowUserAgreement2;

  /// No description provided for @flowPrivacyPolicy2.
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get flowPrivacyPolicy2;

  /// No description provided for @flowLocalQuotesP0.
  ///
  /// In zh, this message translates to:
  /// **'本地语录 {p0}'**
  String flowLocalQuotesP0(String p0);

  /// No description provided for @flowCloudQuotesP0.
  ///
  /// In zh, this message translates to:
  /// **'云端语录 {p0}'**
  String flowCloudQuotesP0(String p0);

  /// No description provided for @flowQuoteCannotBeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'语录内容不能为空'**
  String get flowQuoteCannotBeEmpty;

  /// No description provided for @flowServerStatusIsTemporarilyUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法获取第三方监控数据，无法判断机台是否正常。'**
  String get flowServerStatusIsTemporarilyUnavailable;

  /// No description provided for @flowCouldNotLoadServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'加载服务器状态失败'**
  String get flowCouldNotLoadServerStatus;

  /// No description provided for @flowHealthy.
  ///
  /// In zh, this message translates to:
  /// **'好'**
  String get flowHealthy;

  /// No description provided for @flowUnhealthy.
  ///
  /// In zh, this message translates to:
  /// **'坏'**
  String get flowUnhealthy;

  /// No description provided for @flowLatency.
  ///
  /// In zh, this message translates to:
  /// **'延迟 --'**
  String get flowLatency;

  /// No description provided for @flowLatencyP0Ms.
  ///
  /// In zh, this message translates to:
  /// **'延迟 {p0} ms'**
  String flowLatencyP0Ms(String p0);

  /// No description provided for @flowHealthyP0.
  ///
  /// In zh, this message translates to:
  /// **'正常 {p0}'**
  String flowHealthyP0(String p0);

  /// No description provided for @flowIssuesP0.
  ///
  /// In zh, this message translates to:
  /// **'异常 {p0}'**
  String flowIssuesP0(String p0);

  /// No description provided for @flowNoSongsAddedYetUseAddTo.
  ///
  /// In zh, this message translates to:
  /// **'还没有加入歌曲\n在歌曲详情或随身听中点「加入下次想玩」吧'**
  String get flowNoSongsAddedYetUseAddTo;

  /// No description provided for @flowProfileFavoriteFeaturesSyncAndServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'个人概况、常用功能、同步和服务器状态'**
  String get flowProfileFavoriteFeaturesSyncAndServerStatus;

  /// No description provided for @flowFindSongsInspectChartsAndBrowseCollectibles.
  ///
  /// In zh, this message translates to:
  /// **'查歌曲、看谱面、找收藏品'**
  String get flowFindSongsInspectChartsAndBrowseCollectibles;

  /// No description provided for @flowBest50RatingToolsAndLeaderboards.
  ///
  /// In zh, this message translates to:
  /// **'Best50、推分工具和排行榜'**
  String get flowBest50RatingToolsAndLeaderboards;

  /// No description provided for @flowFindArcadesPlayGuessingGamesAndListen.
  ///
  /// In zh, this message translates to:
  /// **'出勤找机厅，休闲猜歌和听歌'**
  String get flowFindArcadesPlayGuessingGamesAndListen;

  /// No description provided for @flowAccountsDataRefreshAndSettings.
  ///
  /// In zh, this message translates to:
  /// **'账号、刷新数据和各种设置'**
  String get flowAccountsDataRefreshAndSettings;

  /// No description provided for @flowOpenFromMeOrTapYourRating.
  ///
  /// In zh, this message translates to:
  /// **'在「我的」页，或点首页的 Rating 进入'**
  String get flowOpenFromMeOrTapYourRating;

  /// No description provided for @flowSyncScores.
  ///
  /// In zh, this message translates to:
  /// **'同步成绩'**
  String get flowSyncScores;

  /// No description provided for @flowDivingFishLXNSAndAWMCNETLink.
  ///
  /// In zh, this message translates to:
  /// **'水鱼、落雪和 AWMC NET，需先绑定账号'**
  String get flowDivingFishLXNSAndAWMCNETLink;

  /// No description provided for @flowRunsThroughoutTheDayWhenEnabledCheck.
  ///
  /// In zh, this message translates to:
  /// **'开启后每天分时处理，首页随时能看结果'**
  String get flowRunsThroughoutTheDayWhenEnabledCheck;

  /// No description provided for @flowTheme.
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get flowTheme;

  /// No description provided for @flowLightDarkBlackOrSystemThemePlus.
  ///
  /// In zh, this message translates to:
  /// **'浅色、深色、纯黑或跟随系统，还能换主题色'**
  String get flowLightDarkBlackOrSystemThemePlus;

  /// No description provided for @flowCustomBackgroundImagesDecorationsAndOverlays.
  ///
  /// In zh, this message translates to:
  /// **'自定义背景图、装饰图和覆层'**
  String get flowCustomBackgroundImagesDecorationsAndOverlays;

  /// No description provided for @flowNavigation.
  ///
  /// In zh, this message translates to:
  /// **'导航'**
  String get flowNavigation;

  /// No description provided for @flowThreeNavigationStylesWithOptionalAnimationAnd.
  ///
  /// In zh, this message translates to:
  /// **'三种导航栏样式，动画和滑动切换可开关'**
  String get flowThreeNavigationStylesWithOptionalAnimationAnd;

  /// No description provided for @flowConfetti.
  ///
  /// In zh, this message translates to:
  /// **'纸屑'**
  String get flowConfetti;

  /// No description provided for @flowCelebrateASuccessfulRefreshOrSyncWith.
  ///
  /// In zh, this message translates to:
  /// **'刷新或同步成功时放一点纸屑'**
  String get flowCelebrateASuccessfulRefreshOrSyncWith;

  /// No description provided for @flowEverythingIsReadyRememberToRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'都准备好了呢。记得先刷新一下数据哦？'**
  String get flowEverythingIsReadyRememberToRefreshData;

  /// No description provided for @flowChecking.
  ///
  /// In zh, this message translates to:
  /// **'检查中'**
  String get flowChecking;

  /// No description provided for @flowAllowed.
  ///
  /// In zh, this message translates to:
  /// **'已允许'**
  String get flowAllowed;

  /// No description provided for @flowLimitedAccess.
  ///
  /// In zh, this message translates to:
  /// **'有限访问'**
  String get flowLimitedAccess;

  /// No description provided for @flowOpenSettings3.
  ///
  /// In zh, this message translates to:
  /// **'请前往设置'**
  String get flowOpenSettings3;

  /// No description provided for @flowNotAllowed.
  ///
  /// In zh, this message translates to:
  /// **'未允许'**
  String get flowNotAllowed;

  /// No description provided for @flowIHaveReadAndAgreeToThe.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意用户协议和隐私政策'**
  String get flowIHaveReadAndAgreeToThe;

  /// No description provided for @flowChooseYourFiltersThenDrawSomeSongs.
  ///
  /// In zh, this message translates to:
  /// **'选好条件后，开始抽歌吧'**
  String get flowChooseYourFiltersThenDrawSomeSongs;

  /// No description provided for @flowEnterAnIntegerFrom2To100.
  ///
  /// In zh, this message translates to:
  /// **'请输入 2–100 之间的整数'**
  String get flowEnterAnIntegerFrom2To100;

  /// No description provided for @flowDrawCountMustBeBetween2And.
  ///
  /// In zh, this message translates to:
  /// **'抽取数量需在 2–100 之间'**
  String get flowDrawCountMustBeBetween2And;

  /// No description provided for @flowNoMatchingSongsAdjustTheFilters.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的歌曲，请调整筛选条件'**
  String get flowNoMatchingSongsAdjustTheFilters;

  /// No description provided for @flowSongs3.
  ///
  /// In zh, this message translates to:
  /// **' 首'**
  String get flowSongs3;

  /// No description provided for @flowAllVersions.
  ///
  /// In zh, this message translates to:
  /// **'全部版本'**
  String get flowAllVersions;

  /// No description provided for @flowP0VersionsSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选 {p0} 个版本'**
  String flowP0VersionsSelected(String p0);

  /// No description provided for @flowTypeFilter.
  ///
  /// In zh, this message translates to:
  /// **'类型筛选'**
  String get flowTypeFilter;

  /// No description provided for @flowAllTypes.
  ///
  /// In zh, this message translates to:
  /// **'全部类型'**
  String get flowAllTypes;

  /// No description provided for @flowP0TypesSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选 {p0} 个类型'**
  String flowP0TypesSelected(String p0);

  /// No description provided for @flowConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'定数范围'**
  String get flowConstantRange;

  /// No description provided for @flowAdvancedMASTER.
  ///
  /// In zh, this message translates to:
  /// **'MASTER 上级'**
  String get flowAdvancedMASTER;

  /// No description provided for @flowExpertMASTER.
  ///
  /// In zh, this message translates to:
  /// **'MASTER 超上级'**
  String get flowExpertMASTER;

  /// No description provided for @flowCouldNotFetchRecommendationsP0.
  ///
  /// In zh, this message translates to:
  /// **'获取推荐结果失败：{p0}'**
  String flowCouldNotFetchRecommendationsP0(String p0);

  /// No description provided for @flowConstantRange2.
  ///
  /// In zh, this message translates to:
  /// **'定数区间'**
  String get flowConstantRange2;

  /// No description provided for @flowSimilarity.
  ///
  /// In zh, this message translates to:
  /// **'相似度'**
  String get flowSimilarity;

  /// No description provided for @flowCurrentP0TargetP1.
  ///
  /// In zh, this message translates to:
  /// **'当前 {p0}% → 目标 {p1}%'**
  String flowCurrentP0TargetP1(String p0, String p1);

  /// No description provided for @flowEnterAValidP0.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的{p0}'**
  String flowEnterAValidP0(String p0);

  /// No description provided for @flowP0MustBeBetweenP1AndP2.
  ///
  /// In zh, this message translates to:
  /// **'{p0}必须在{p1}到{p2}之间'**
  String flowP0MustBeBetweenP1AndP2(String p0, String p1, String p2);

  /// No description provided for @flowP1ForP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 的 {p1}'**
  String flowP1ForP0(String p0, String p1);

  /// No description provided for @flowMultiPlatformSync.
  ///
  /// In zh, this message translates to:
  /// **'多端同步'**
  String get flowMultiPlatformSync;

  /// No description provided for @flowAdvancedDataRefresh.
  ///
  /// In zh, this message translates to:
  /// **'高级数据刷新'**
  String get flowAdvancedDataRefresh;

  /// No description provided for @flowReadPlayCounts.
  ///
  /// In zh, this message translates to:
  /// **'读取游玩次数'**
  String get flowReadPlayCounts;

  /// No description provided for @flowSignOut3.
  ///
  /// In zh, this message translates to:
  /// **'退出账号'**
  String get flowSignOut3;

  /// No description provided for @flowHomeDataRefresh.
  ///
  /// In zh, this message translates to:
  /// **'首页数据刷新'**
  String get flowHomeDataRefresh;

  /// No description provided for @flowWebsiteLink.
  ///
  /// In zh, this message translates to:
  /// **'官网链接'**
  String get flowWebsiteLink;

  /// No description provided for @flowFeedbackLink.
  ///
  /// In zh, this message translates to:
  /// **'反馈链接'**
  String get flowFeedbackLink;

  /// No description provided for @flowGroupNumber.
  ///
  /// In zh, this message translates to:
  /// **'群号'**
  String get flowGroupNumber;

  /// No description provided for @flowSurveyLink.
  ///
  /// In zh, this message translates to:
  /// **'问卷链接'**
  String get flowSurveyLink;

  /// No description provided for @flowGatewayCheckBeforeReadingPlayCounts.
  ///
  /// In zh, this message translates to:
  /// **'读取游玩次数前的网关探活'**
  String get flowGatewayCheckBeforeReadingPlayCounts;

  /// No description provided for @flowReadPlayCountsSeparately.
  ///
  /// In zh, this message translates to:
  /// **'独立读取游玩次数'**
  String get flowReadPlayCountsSeparately;

  /// No description provided for @flowPushToDivingFishThroughTheAWMC.
  ///
  /// In zh, this message translates to:
  /// **'通过 AWMC 网关推送到水鱼'**
  String get flowPushToDivingFishThroughTheAWMC;

  /// No description provided for @flowPushToLXNSThroughTheAWMCGateway.
  ///
  /// In zh, this message translates to:
  /// **'通过 AWMC 网关推送到落雪'**
  String get flowPushToLXNSThroughTheAWMCGateway;

  /// No description provided for @flowCouldNotLoadTheMosaicCoverTry.
  ///
  /// In zh, this message translates to:
  /// **'马赛克曲绘暂时无法加载，请换一题重试'**
  String get flowCouldNotLoadTheMosaicCoverTry;

  /// No description provided for @flow0ShowsTheOriginalHigherValuesCreate3.
  ///
  /// In zh, this message translates to:
  /// **'0% 为原图，数值越高，像素块越大。'**
  String get flow0ShowsTheOriginalHigherValuesCreate3;

  /// No description provided for @flowNoCachedChartsCacheMaidataInThe.
  ///
  /// In zh, this message translates to:
  /// **'谱面缓存为空，请先在谱面库中缓存 maidata'**
  String get flowNoCachedChartsCacheMaidataInThe;

  /// No description provided for @flowNoCachedSongsMatchTheDifficultyPool.
  ///
  /// In zh, this message translates to:
  /// **'没有符合当前筛选条件（难度池 / 定数范围）且有谱面缓存的歌曲'**
  String get flowNoCachedSongsMatchTheDifficultyPool;

  /// No description provided for @flowCouldNotReadThisSongSChart.
  ///
  /// In zh, this message translates to:
  /// **'未能读取该歌曲的谱面内容'**
  String get flowCouldNotReadThisSongSChart;

  /// No description provided for @flowThisSongHasNoChartsInThe.
  ///
  /// In zh, this message translates to:
  /// **'该歌曲没有难度池内的谱面'**
  String get flowThisSongHasNoChartsInThe;

  /// No description provided for @flowTheChartIsTooShortToExtract.
  ///
  /// In zh, this message translates to:
  /// **'谱面过短，无法截取片段'**
  String get flowTheChartIsTooShortToExtract;

  /// No description provided for @flowCouldNotParseChart.
  ///
  /// In zh, this message translates to:
  /// **'谱面解析失败'**
  String get flowCouldNotParseChart;

  /// No description provided for @flowP0ReplaysLeft.
  ///
  /// In zh, this message translates to:
  /// **'（还可复播 {p0} 次）'**
  String flowP0ReplaysLeft(String p0);

  /// No description provided for @flowNoReplaysLeft2.
  ///
  /// In zh, this message translates to:
  /// **'（复播次数已用完）'**
  String get flowNoReplaysLeft2;

  /// No description provided for @flowFiltersUseEachSelectedDifficultySOwn.
  ///
  /// In zh, this message translates to:
  /// **'按「难度随机池」里各难度自己的定数筛选（例如只选 EXPERT 时看 EXPERT 的定数，选 EXPERT+MASTER 时两者任一落在范围内即可），不是按 MASTER 定数。'**
  String get flowFiltersUseEachSelectedDifficultySOwn;

  /// No description provided for @flowCouldNotLoadCoverArtPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'曲绘暂时无法加载，请重试'**
  String get flowCouldNotLoadCoverArtPleaseRetry;

  /// No description provided for @flowNoRecognizableCropAreaInThisCover.
  ///
  /// In zh, this message translates to:
  /// **'当前曲绘没有可辨认的裁剪区域，请重试或放宽筛选条件'**
  String get flowNoRecognizableCropAreaInThisCover;

  /// No description provided for @flowAudioIsTemporarilyUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法获取音源'**
  String get flowAudioIsTemporarilyUnavailable;

  /// No description provided for @flowCouldNotReadAudioDuration.
  ///
  /// In zh, this message translates to:
  /// **'无法读取音源时长'**
  String get flowCouldNotReadAudioDuration;

  /// No description provided for @flowAudioExcerptIsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'音频片段为空'**
  String get flowAudioExcerptIsEmpty;

  /// No description provided for @flowPreparingAudio2.
  ///
  /// In zh, this message translates to:
  /// **'正在准备音频…'**
  String get flowPreparingAudio2;

  /// No description provided for @flowP0Tiles.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 块'**
  String flowP0Tiles(String p0);

  /// No description provided for @flowTheSongCacheIsEmptyNoSong.
  ///
  /// In zh, this message translates to:
  /// **'曲库缓存为空，暂时抽不出曲目'**
  String get flowTheSongCacheIsEmptyNoSong;

  /// No description provided for @flowNoSongsMatchBroadenTheFiltersIn.
  ///
  /// In zh, this message translates to:
  /// **'当前筛选条件抽不到曲目，请在设置中放宽条件'**
  String get flowNoSongsMatchBroadenTheFiltersIn;

  /// No description provided for @flowCouldNotLoadSettingsPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'设置加载失败。点这里重新读取，加载好后再修改。'**
  String get flowCouldNotLoadSettingsPleaseRetry;

  /// No description provided for @flowExcerptPlaybackLength.
  ///
  /// In zh, this message translates to:
  /// **'片段播放时长'**
  String get flowExcerptPlaybackLength;

  /// No description provided for @flowS.
  ///
  /// In zh, this message translates to:
  /// **' 秒'**
  String get flowS;

  /// No description provided for @flowBlurredCoverBlur.
  ///
  /// In zh, this message translates to:
  /// **'模糊曲绘：模糊程度'**
  String get flowBlurredCoverBlur;

  /// No description provided for @flowPixelCoverDestruction.
  ///
  /// In zh, this message translates to:
  /// **'像素曲绘：破坏程度'**
  String get flowPixelCoverDestruction;

  /// No description provided for @flowFlashCoverDuration.
  ///
  /// In zh, this message translates to:
  /// **'曲绘快闪：快闪时长'**
  String get flowFlashCoverDuration;

  /// No description provided for @flowTileRevealTileCount.
  ///
  /// In zh, this message translates to:
  /// **'曲绘拼图：切块数量'**
  String get flowTileRevealTileCount;

  /// No description provided for @flowTiles.
  ///
  /// In zh, this message translates to:
  /// **' 块'**
  String get flowTiles;

  /// No description provided for @flowTileRevealInterval.
  ///
  /// In zh, this message translates to:
  /// **'曲绘拼图：揭示间隔'**
  String get flowTileRevealInterval;

  /// No description provided for @flowNonEnglishCharacterThreshold.
  ///
  /// In zh, this message translates to:
  /// **'非英文字符过滤阈值'**
  String get flowNonEnglishCharacterThreshold;

  /// No description provided for @flowExcludeSongsWhoseShareOfJapaneseAnd.
  ///
  /// In zh, this message translates to:
  /// **'过滤日语+除空格以外的非英文字符在歌名中的占比大于等于此值的歌曲'**
  String get flowExcludeSongsWhoseShareOfJapaneseAnd;

  /// No description provided for @flowRemainingSongs.
  ///
  /// In zh, this message translates to:
  /// **'剩余歌曲'**
  String get flowRemainingSongs;

  /// No description provided for @flowYouGuessedEverySong.
  ///
  /// In zh, this message translates to:
  /// **'恭喜你猜对了所有歌曲！'**
  String get flowYouGuessedEverySong;

  /// No description provided for @flowSongsFromAllAreas.
  ///
  /// In zh, this message translates to:
  /// **'所有区域歌曲'**
  String get flowSongsFromAllAreas;

  /// No description provided for @flowPerfectChallengeSongsFromAllAreas.
  ///
  /// In zh, this message translates to:
  /// **'所有区域内的完美挑战曲'**
  String get flowPerfectChallengeSongsFromAllAreas;

  /// No description provided for @flowFixedTheHiddenSong.
  ///
  /// In zh, this message translates to:
  /// **'固定，即为隐藏歌曲'**
  String get flowFixedTheHiddenSong;

  /// No description provided for @flowBlueGateEntrance.
  ///
  /// In zh, this message translates to:
  /// **'青门（蓝色之门）门扉'**
  String get flowBlueGateEntrance;

  /// No description provided for @flowSkyStreetArea6.
  ///
  /// In zh, this message translates to:
  /// **'天空街区域6'**
  String get flowSkyStreetArea6;

  /// No description provided for @flowWhiteGateEntrance.
  ///
  /// In zh, this message translates to:
  /// **'白门门扉'**
  String get flowWhiteGateEntrance;

  /// No description provided for @flowHeavenArea8.
  ///
  /// In zh, this message translates to:
  /// **'天界区域8'**
  String get flowHeavenArea8;

  /// No description provided for @flowPurpleGateEntrance.
  ///
  /// In zh, this message translates to:
  /// **'紫门门扉'**
  String get flowPurpleGateEntrance;

  /// No description provided for @flowPurpleRoseArea10.
  ///
  /// In zh, this message translates to:
  /// **'紫蔷薇区域10'**
  String get flowPurpleRoseArea10;

  /// No description provided for @flowBlackGateEntrance.
  ///
  /// In zh, this message translates to:
  /// **'黑门门扉'**
  String get flowBlackGateEntrance;

  /// No description provided for @flowMetropolisArea9.
  ///
  /// In zh, this message translates to:
  /// **'大都会区域9'**
  String get flowMetropolisArea9;

  /// No description provided for @flowPlayAll11SongsInThePool.
  ///
  /// In zh, this message translates to:
  /// **'完成下方曲目池内的11首歌曲（全部游玩）'**
  String get flowPlayAll11SongsInThePool;

  /// No description provided for @flowTrackSkipIsAllowedDanCertificationAnd.
  ///
  /// In zh, this message translates to:
  /// **'可：跳过（Track Skip）/不可：段位认定和宴会场'**
  String get flowTrackSkipIsAllowedDanCertificationAnd;

  /// No description provided for @flowYellowGateEntrance.
  ///
  /// In zh, this message translates to:
  /// **'黄门门扉'**
  String get flowYellowGateEntrance;

  /// No description provided for @flowRainbowArea.
  ///
  /// In zh, this message translates to:
  /// **'七彩区域（なないろちほー）'**
  String get flowRainbowArea;

  /// No description provided for @flowAfterTheGateUpdateUseRandomSong.
  ///
  /// In zh, this message translates to:
  /// **'在门更新之后，使用随机选曲，随出一次以下曲目池中的任意一首并游玩'**
  String get flowAfterTheGateUpdateUseRandomSong;

  /// No description provided for @flowAnyDifficultyRetryingIsAllowedFavoritesCategories.
  ///
  /// In zh, this message translates to:
  /// **'（不限难度，不需要一次随出可以返回重试，可以使用收藏分类）'**
  String get flowAnyDifficultyRetryingIsAllowedFavoritesCategories;

  /// No description provided for @flowRandomSelectionInTheDepartureArea.
  ///
  /// In zh, this message translates to:
  /// **'启程区域随机选曲'**
  String get flowRandomSelectionInTheDepartureArea;

  /// No description provided for @flowRandomPerfectChallengeSongMAXRAGEAndUniTas.
  ///
  /// In zh, this message translates to:
  /// **'启程区域随机完美挑战曲、MAXRAGE和UniTas'**
  String get flowRandomPerfectChallengeSongMAXRAGEAndUniTas;

  /// No description provided for @flowRedGateEntrance.
  ///
  /// In zh, this message translates to:
  /// **'赤门（红色之门）门扉'**
  String get flowRedGateEntrance;

  /// No description provided for @flowSongPool.
  ///
  /// In zh, this message translates to:
  /// **'曲目池'**
  String get flowSongPool;

  /// No description provided for @flowGateConditions.
  ///
  /// In zh, this message translates to:
  /// **'门扉条件'**
  String get flowGateConditions;

  /// No description provided for @flowNotSet3.
  ///
  /// In zh, this message translates to:
  /// **'（未设置）'**
  String get flowNotSet3;

  /// No description provided for @flowKeyRequiredToChallenge.
  ///
  /// In zh, this message translates to:
  /// **'钥匙（挑战所需的物品）'**
  String get flowKeyRequiredToChallenge;

  /// No description provided for @flowKALEIDXSCOPEMode.
  ///
  /// In zh, this message translates to:
  /// **'KALEIDXSCOPE 模式'**
  String get flowKALEIDXSCOPEMode;

  /// No description provided for @flowFirstSongP0.
  ///
  /// In zh, this message translates to:
  /// **'第一首：{p0}'**
  String flowFirstSongP0(String p0);

  /// No description provided for @flowSecondSongP0.
  ///
  /// In zh, this message translates to:
  /// **'第二首：{p0}'**
  String flowSecondSongP0(String p0);

  /// No description provided for @flowThirdSongP0.
  ///
  /// In zh, this message translates to:
  /// **'第三首：{p0}'**
  String flowThirdSongP0(String p0);

  /// No description provided for @flowPerfectChallengeSong.
  ///
  /// In zh, this message translates to:
  /// **'完美挑战曲'**
  String get flowPerfectChallengeSong;

  /// No description provided for @flowClearRewardSong.
  ///
  /// In zh, this message translates to:
  /// **'通关解锁歌曲'**
  String get flowClearRewardSong;

  /// No description provided for @flowHiddenSong.
  ///
  /// In zh, this message translates to:
  /// **'隐藏歌曲'**
  String get flowHiddenSong;

  /// No description provided for @flowPerfectChallenge.
  ///
  /// In zh, this message translates to:
  /// **'小P'**
  String get flowPerfectChallenge;

  /// No description provided for @flowGuide.
  ///
  /// In zh, this message translates to:
  /// **'攻略'**
  String get flowGuide;

  /// No description provided for @flowSongs4.
  ///
  /// In zh, this message translates to:
  /// **'曲目'**
  String get flowSongs4;

  /// No description provided for @flowBlueGate.
  ///
  /// In zh, this message translates to:
  /// **'青の扉（蓝色之门）'**
  String get flowBlueGate;

  /// No description provided for @flowWhiteGate.
  ///
  /// In zh, this message translates to:
  /// **'白の扉（白色之门）'**
  String get flowWhiteGate;

  /// No description provided for @flowPurpleGate.
  ///
  /// In zh, this message translates to:
  /// **'紫の扉（紫色之门）'**
  String get flowPurpleGate;

  /// No description provided for @flowBlackGate.
  ///
  /// In zh, this message translates to:
  /// **'黑の扉（黑色之门）'**
  String get flowBlackGate;

  /// No description provided for @flowYellowGate.
  ///
  /// In zh, this message translates to:
  /// **'黄の扉（黄色之门）'**
  String get flowYellowGate;

  /// No description provided for @flowRedGate.
  ///
  /// In zh, this message translates to:
  /// **'赤の扉（红色之门）'**
  String get flowRedGate;

  /// No description provided for @flowCouldNotLoadNewGatesRefreshUsing.
  ///
  /// In zh, this message translates to:
  /// **'新增门列表加载失败，请点击右上角刷新'**
  String get flowCouldNotLoadNewGatesRefreshUsing;

  /// No description provided for @flowDraw.
  ///
  /// In zh, this message translates to:
  /// **'🤝 平局'**
  String get flowDraw;

  /// No description provided for @flowJointWinners.
  ///
  /// In zh, this message translates to:
  /// **'🤝 并列获胜'**
  String get flowJointWinners;

  /// No description provided for @flowYouWon.
  ///
  /// In zh, this message translates to:
  /// **'🏆 你赢了！'**
  String get flowYouWon;

  /// No description provided for @flowP0Won.
  ///
  /// In zh, this message translates to:
  /// **'🏆 {p0} 获胜'**
  String flowP0Won(String p0);

  /// No description provided for @flowNoOneScoredInThisGame.
  ///
  /// In zh, this message translates to:
  /// **'本局无人得分'**
  String get flowNoOneScoredInThisGame;

  /// No description provided for @flowCouldNotConnectToTheRoomCheck.
  ///
  /// In zh, this message translates to:
  /// **'房间连接失败，请检查网络后重试'**
  String get flowCouldNotConnectToTheRoomCheck;

  /// No description provided for @flowP0IsNowTheHost.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 成为了房主'**
  String flowP0IsNowTheHost(String p0);

  /// No description provided for @flowNoCoverArtAvailable.
  ///
  /// In zh, this message translates to:
  /// **'没有可用曲绘'**
  String get flowNoCoverArtAvailable;

  /// No description provided for @flowScoring.
  ///
  /// In zh, this message translates to:
  /// **'得分机制'**
  String get flowScoring;

  /// No description provided for @flowCorrectAnswer100SecondsSinceTheRound.
  ///
  /// In zh, this message translates to:
  /// **'答对得分 = 100 − 从回合开始经过的秒数，最低 10 分；答错 0 分。'**
  String get flowCorrectAnswer100SecondsSinceTheRound;

  /// No description provided for @flowFasterAnswersScoreHigherInstantAnswersApproach.
  ///
  /// In zh, this message translates to:
  /// **'也就是越快猜中分数越高：秒答接近 100 分，拖到最后也有 10 分保底。'**
  String get flowFasterAnswersScoreHigherInstantAnswersApproach;

  /// No description provided for @flowOnlyYourBestAttemptForEachSong.
  ///
  /// In zh, this message translates to:
  /// **'同一首曲目只按你在这首上最好的一次计分，重复提交不会刷分。'**
  String get flowOnlyYourBestAttemptForEachSong;

  /// No description provided for @flowOnlyTheFirstCorrectPlayerScoresFor.
  ///
  /// In zh, this message translates to:
  /// **'每一首曲目只给最先猜中的人计分，其余人这首拿 0 分。'**
  String get flowOnlyTheFirstCorrectPlayerScoresFor;

  /// No description provided for @flowIncorrectGuessesDoNotSubtractPoints.
  ///
  /// In zh, this message translates to:
  /// **'猜错不扣分，不用怕猜错拖累总分。'**
  String get flowIncorrectGuessesDoNotSubtractPoints;

  /// No description provided for @flowLetterRevealHasSeveralSongsPerRound.
  ///
  /// In zh, this message translates to:
  /// **'开字母一回合有多首曲目，每首独立计分，单回合满分 = 曲目数 × 100。'**
  String get flowLetterRevealHasSeveralSongsPerRound;

  /// No description provided for @flowColorMeanings.
  ///
  /// In zh, this message translates to:
  /// **'颜色含义'**
  String get flowColorMeanings;

  /// No description provided for @flowYellowCloseToTheTargetBPMWithin.
  ///
  /// In zh, this message translates to:
  /// **'黄色 - 该属性与你猜的接近：BPM 相差 ±20 以内；MASTER / Re:MASTER 难度相差 ±0.4 以内；版本相差一个世代（maimai ← maimai PLUS → maimai GreeN）。'**
  String get flowYellowCloseToTheTargetBPMWithin;

  /// No description provided for @flowGrayFarFromTheTarget.
  ///
  /// In zh, this message translates to:
  /// **'灰色 - 该属性与你猜的差距较大。'**
  String get flowGrayFarFromTheTarget;

  /// No description provided for @flowArrows2.
  ///
  /// In zh, this message translates to:
  /// **'箭头'**
  String get flowArrows2;

  /// No description provided for @flowShowsPatternDifficultyAndEvaluationTagsFor2.
  ///
  /// In zh, this message translates to:
  /// **'显示你猜的曲目在 MASTER 难度下的配置、难度和评价标签。'**
  String get flowShowsPatternDifficultyAndEvaluationTagsFor2;

  /// No description provided for @flowAMatchingTargetTagTurnsGreen.
  ///
  /// In zh, this message translates to:
  /// **'当某个标签与目标曲目一致时，该标签会变绿。'**
  String get flowAMatchingTargetTagTurnsGreen;

  /// No description provided for @flowSomeSongsMayNotHaveTags2.
  ///
  /// In zh, this message translates to:
  /// **'注意：有些曲目可能未添加标签。'**
  String get flowSomeSongsMayNotHaveTags2;

  /// No description provided for @flowLetterRevealRules.
  ///
  /// In zh, this message translates to:
  /// **'开字母玩法'**
  String get flowLetterRevealRules;

  /// No description provided for @flowTitlesAreMaskedWithAnyoneCanReveal.
  ///
  /// In zh, this message translates to:
  /// **'本回合曲名以 □ 遮蔽，每人可开字母逐字揭示，开出的字母全房间可见。'**
  String get flowTitlesAreMaskedWithAnyoneCanReveal;

  /// No description provided for @flowEachCharacterCanBeRevealedOnlyOnce.
  ///
  /// In zh, this message translates to:
  /// **'同一个字母只能开一次。'**
  String get flowEachCharacterCanBeRevealedOnlyOnce;

  /// No description provided for @flowOnceASongIsGuessedItsFull.
  ///
  /// In zh, this message translates to:
  /// **'猜中某首后，该曲名会对全房间公开完整名称。'**
  String get flowOnceASongIsGuessedItsFull;

  /// No description provided for @flowGuessingFirstMayRevealTheAnswerBut.
  ///
  /// In zh, this message translates to:
  /// **'抢先猜中可能要「送答案」，但每首只给最先猜中的人计分，先猜中仍然划算。'**
  String get flowGuessingFirstMayRevealTheAnswerBut;

  /// No description provided for @flowTheRoundEndsOnlyWhenEveryTitle.
  ///
  /// In zh, this message translates to:
  /// **'把所有曲名都猜中，本回合才结束。'**
  String get flowTheRoundEndsOnlyWhenEveryTitle;

  /// No description provided for @flowRoomRules.
  ///
  /// In zh, this message translates to:
  /// **'房间规则'**
  String get flowRoomRules;

  /// No description provided for @flowRemainingGuessesAreSharedByTheWhole.
  ///
  /// In zh, this message translates to:
  /// **'剩余猜测次数是全房间共享的，谁先猜都消耗同一个池子，用完本回合即结束。'**
  String get flowRemainingGuessesAreSharedByTheWhole;

  /// No description provided for @flowAfterSurrenderingYouCannotScoreOrSubmit.
  ///
  /// In zh, this message translates to:
  /// **'投降后本回合不再计分，也无法再提交猜测；但仍可围观其他人继续。'**
  String get flowAfterSurrenderingYouCannotScoreOrSubmit;

  /// No description provided for @flowWinning.
  ///
  /// In zh, this message translates to:
  /// **'胜负判定'**
  String get flowWinning;

  /// No description provided for @flowTheHighestTotalScoreAfterAllRounds.
  ///
  /// In zh, this message translates to:
  /// **'全部回合结束后，总分最高的人获胜。'**
  String get flowTheHighestTotalScoreAfterAllRounds;

  /// No description provided for @flowEqualScoresShareTheWinIfNo.
  ///
  /// In zh, this message translates to:
  /// **'同分则并列获胜；全场无人得分时算平局。'**
  String get flowEqualScoresShareTheWinIfNo;

  /// No description provided for @flowScoresAreSettledAtTheEndOf.
  ///
  /// In zh, this message translates to:
  /// **'分数在每回合结束时结算，排行榜显示的就是结算后的总分。'**
  String get flowScoresAreSettledAtTheEndOf;

  /// No description provided for @flowNoTimeLimit.
  ///
  /// In zh, this message translates to:
  /// **'不限时'**
  String get flowNoTimeLimit;

  /// No description provided for @flowTimeIsUp.
  ///
  /// In zh, this message translates to:
  /// **'时间到'**
  String get flowTimeIsUp;

  /// No description provided for @flowAlmostOutOfTime.
  ///
  /// In zh, this message translates to:
  /// **'快没时间了！'**
  String get flowAlmostOutOfTime;

  /// No description provided for @flowPlentyOfTime.
  ///
  /// In zh, this message translates to:
  /// **'还很充裕'**
  String get flowPlentyOfTime;

  /// No description provided for @flowAliasClue.
  ///
  /// In zh, this message translates to:
  /// **'别名提示'**
  String get flowAliasClue;

  /// No description provided for @flowReplayExcerptAudioPreparing.
  ///
  /// In zh, this message translates to:
  /// **'复播片段（音频准备中）'**
  String get flowReplayExcerptAudioPreparing;

  /// No description provided for @flowReplayExcerptP0ReplaysLeft.
  ///
  /// In zh, this message translates to:
  /// **'复播片段（还可复播 {p0} 次）'**
  String flowReplayExcerptP0ReplaysLeft(String p0);

  /// No description provided for @flowAnswerUnlimitedReplaysChartOnlyAudioUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'本局答案：片段可无限复播（音频不可用，仅有谱面）'**
  String get flowAnswerUnlimitedReplaysChartOnlyAudioUnavailable;

  /// No description provided for @flowAnswerUnlimitedReplaysWithAudio.
  ///
  /// In zh, this message translates to:
  /// **'本局答案：片段可无限复播，带音频'**
  String get flowAnswerUnlimitedReplaysWithAudio;

  /// No description provided for @flowAnswerUnlimitedReplaysPreparingAudio.
  ///
  /// In zh, this message translates to:
  /// **'本局答案：片段可无限复播（正在准备音频…）'**
  String get flowAnswerUnlimitedReplaysPreparingAudio;

  /// No description provided for @flowPlaybackStopsAutomaticallyAtTheEndOf.
  ///
  /// In zh, this message translates to:
  /// **'片段播完会自动停在结尾'**
  String get flowPlaybackStopsAutomaticallyAtTheEndOf;

  /// No description provided for @flowThisChartIsNotCachedOnThis.
  ///
  /// In zh, this message translates to:
  /// **'本机没有该曲的谱面缓存，自动拉取也没拿到'**
  String get flowThisChartIsNotCachedOnThis;

  /// No description provided for @flowNoChartForThisSongMatchesThe.
  ///
  /// In zh, this message translates to:
  /// **'这首曲没有符合难度池 / 定数范围的谱面'**
  String get flowNoChartForThisSongMatchesThe;

  /// No description provided for @flowCouldNotReadInoteP0ForThis.
  ///
  /// In zh, this message translates to:
  /// **'未能读取该曲 inote_{p0} 谱面'**
  String flowCouldNotReadInoteP0ForThis(String p0);

  /// No description provided for @flowCouldNotPlayChartExcerptPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'谱面片段播放失败，请重试'**
  String get flowCouldNotPlayChartExcerptPleaseRetry;

  /// No description provided for @flowInvalidSongID.
  ///
  /// In zh, this message translates to:
  /// **'歌曲编号无效'**
  String get flowInvalidSongID;

  /// No description provided for @flowCouldNotFetchAudioTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'未能获取音频，请稍后重试'**
  String get flowCouldNotFetchAudioTryAgainLater;

  /// No description provided for @flowLeavingRoom.
  ///
  /// In zh, this message translates to:
  /// **'正在退出房间…'**
  String get flowLeavingRoom;

  /// No description provided for @flowRoomDoesNotExistOrCannotBe.
  ///
  /// In zh, this message translates to:
  /// **'房间不存在或无法加入'**
  String get flowRoomDoesNotExistOrCannotBe;

  /// No description provided for @flow2Players.
  ///
  /// In zh, this message translates to:
  /// **'2 人'**
  String get flow2Players;

  /// No description provided for @flow3Players.
  ///
  /// In zh, this message translates to:
  /// **'3 人'**
  String get flow3Players;

  /// No description provided for @flow4Players.
  ///
  /// In zh, this message translates to:
  /// **'4 人'**
  String get flow4Players;

  /// No description provided for @flow5Players.
  ///
  /// In zh, this message translates to:
  /// **'5 人'**
  String get flow5Players;

  /// No description provided for @flow6Players.
  ///
  /// In zh, this message translates to:
  /// **'6 人'**
  String get flow6Players;

  /// No description provided for @flowRoomCodeCannotBeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'房间码不能为空'**
  String get flowRoomCodeCannotBeEmpty;

  /// No description provided for @flowAfterCreatingARoomTheHostCan.
  ///
  /// In zh, this message translates to:
  /// **'房主创建房间后，可在房间页面复制房间码。'**
  String get flowAfterCreatingARoomTheHostCan;

  /// No description provided for @flowAskYourFriendToSendTheCode.
  ///
  /// In zh, this message translates to:
  /// **'让好友把房间码发给你，在上面粘贴就能加入。'**
  String get flowAskYourFriendToSendTheCode;

  /// No description provided for @flowCouldNotReadAutomaticInstallationSettingsPlease.
  ///
  /// In zh, this message translates to:
  /// **'无法读取自动安装设置，请重试'**
  String get flowCouldNotReadAutomaticInstallationSettingsPlease;

  /// No description provided for @flowCouldNotSaveAutomaticInstallationSettingsPlease.
  ///
  /// In zh, this message translates to:
  /// **'自动安装设置保存失败，请重试'**
  String get flowCouldNotSaveAutomaticInstallationSettingsPlease;

  /// No description provided for @flowCouldNotOpenInstallationSourceSettingsAllow.
  ///
  /// In zh, this message translates to:
  /// **'无法打开安装来源设置，请在系统设置中允许 ChiffonMai 安装应用'**
  String get flowCouldNotOpenInstallationSourceSettingsAllow;

  /// No description provided for @flowDownloadCancelledByUser.
  ///
  /// In zh, this message translates to:
  /// **'用户取消下载'**
  String get flowDownloadCancelledByUser;

  /// No description provided for @flowThisVersionHasNotBeenPublishedYet.
  ///
  /// In zh, this message translates to:
  /// **'该版本尚未正式发布'**
  String get flowThisVersionHasNotBeenPublishedYet;

  /// No description provided for @flowCouldNotIdentifyASingleAPKFor.
  ///
  /// In zh, this message translates to:
  /// **'未找到适合此设备的唯一 APK，请使用网页下载'**
  String get flowCouldNotIdentifyASingleAPKFor;

  /// No description provided for @flowReleaseAssetLacksValidAPKInformationOr.
  ///
  /// In zh, this message translates to:
  /// **'发布附件缺少有效的安装包信息或 SHA-256 校验值'**
  String get flowReleaseAssetLacksValidAPKInformationOr;

  /// No description provided for @flowCouldNotFetchGitHubReleaseInformation.
  ///
  /// In zh, this message translates to:
  /// **'无法获取 GitHub 发布信息'**
  String get flowCouldNotFetchGitHubReleaseInformation;

  /// No description provided for @flowFetchingAPKInformation.
  ///
  /// In zh, this message translates to:
  /// **'正在获取安装包信息…'**
  String get flowFetchingAPKInformation;

  /// No description provided for @flowPreparingBackgroundDownload.
  ///
  /// In zh, this message translates to:
  /// **'正在准备后台下载…'**
  String get flowPreparingBackgroundDownload;

  /// No description provided for @flowCouldNotStartBackgroundDownload.
  ///
  /// In zh, this message translates to:
  /// **'无法开始后台下载'**
  String get flowCouldNotStartBackgroundDownload;

  /// No description provided for @flowCouldNotStartBackgroundDownloadPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'无法开始后台下载，请重试'**
  String get flowCouldNotStartBackgroundDownloadPleaseRetry;

  /// No description provided for @flowCouldNotReadExcerptDuration.
  ///
  /// In zh, this message translates to:
  /// **'无法读取片段时长'**
  String get flowCouldNotReadExcerptDuration;

  /// No description provided for @flowAudioExcerptIsIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'音频片段不完整'**
  String get flowAudioExcerptIsIncomplete;

  /// No description provided for @flowAudioResponseIsNotAValidWAV.
  ///
  /// In zh, this message translates to:
  /// **'音频响应不是有效的 WAV 文件'**
  String get flowAudioResponseIsNotAValidWAV;

  /// No description provided for @flowNoAliases.
  ///
  /// In zh, this message translates to:
  /// **'无别名'**
  String get flowNoAliases;

  /// No description provided for @flowTooLate.
  ///
  /// In zh, this message translates to:
  /// **'猜晚了'**
  String get flowTooLate;

  /// No description provided for @flowTooEarly.
  ///
  /// In zh, this message translates to:
  /// **'猜早了'**
  String get flowTooEarly;

  /// No description provided for @flowInitializationFailed.
  ///
  /// In zh, this message translates to:
  /// **'初始化失败'**
  String get flowInitializationFailed;

  /// No description provided for @flowInitializationTimedOut.
  ///
  /// In zh, this message translates to:
  /// **'初始化超时'**
  String get flowInitializationTimedOut;

  /// No description provided for @flowRepeatOneP0Times.
  ///
  /// In zh, this message translates to:
  /// **'单曲循环 {p0} 次'**
  String flowRepeatOneP0Times(String p0);

  /// No description provided for @flowCurrentSong.
  ///
  /// In zh, this message translates to:
  /// **'当前曲目'**
  String get flowCurrentSong;

  /// No description provided for @flowLXNSAudioFailedForP0TryingWmc.
  ///
  /// In zh, this message translates to:
  /// **'《{p0}》落雪音源失败，尝试 wmc 兜底…'**
  String flowLXNSAudioFailedForP0TryingWmc(String p0);

  /// No description provided for @flowNoAudioAvailableForP0Skipped.
  ///
  /// In zh, this message translates to:
  /// **'《{p0}》当前暂无可用音源，已跳过'**
  String flowNoAudioAvailableForP0Skipped(String p0);

  /// No description provided for @flowChiffonMaiMusicPlayer.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 随身听'**
  String get flowChiffonMaiMusicPlayer;

  /// No description provided for @flowSeveralSongsFailedToLoadAutomaticSkipping.
  ///
  /// In zh, this message translates to:
  /// **'连续多首音源都加载失败，已停止自动跳过（请检查网络后重试）'**
  String get flowSeveralSongsFailedToLoadAutomaticSkipping;

  /// No description provided for @flowNowPlayingP0.
  ///
  /// In zh, this message translates to:
  /// **'正在播放：{p0}'**
  String flowNowPlayingP0(String p0);

  /// No description provided for @flowCouldNotSaveAudioP0.
  ///
  /// In zh, this message translates to:
  /// **'音源保存失败：{p0}'**
  String flowCouldNotSaveAudioP0(String p0);

  /// No description provided for @flowInvalidAPKDirectoryRange.
  ///
  /// In zh, this message translates to:
  /// **'APK 目录范围无效'**
  String get flowInvalidAPKDirectoryRange;

  /// No description provided for @flowIncompleteAPKDirectoryData.
  ///
  /// In zh, this message translates to:
  /// **'APK 目录数据不完整'**
  String get flowIncompleteAPKDirectoryData;

  /// No description provided for @flowCouldNotReadAPKZIPDirectory.
  ///
  /// In zh, this message translates to:
  /// **'无法读取 APK 的 ZIP 目录'**
  String get flowCouldNotReadAPKZIPDirectory;

  /// No description provided for @flowInvalidAPKManifestSize.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单大小无效'**
  String get flowInvalidAPKManifestSize;

  /// No description provided for @flowInvalidAPKManifestDirectory.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单目录无效'**
  String get flowInvalidAPKManifestDirectory;

  /// No description provided for @flowAPKManifestDecompressedSizeMismatch.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单解压大小不一致'**
  String get flowAPKManifestDecompressedSizeMismatch;

  /// No description provided for @flowUnsupportedAPKManifestCompression.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单压缩格式不支持'**
  String get flowUnsupportedAPKManifestCompression;

  /// No description provided for @flowIncompleteAPKManifestData.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单数据不完整'**
  String get flowIncompleteAPKManifestData;

  /// No description provided for @flowAPKHasNoVersionManifest.
  ///
  /// In zh, this message translates to:
  /// **'APK 中没有版本清单'**
  String get flowAPKHasNoVersionManifest;

  /// No description provided for @flowInvalidBinaryAPKManifest.
  ///
  /// In zh, this message translates to:
  /// **'APK 二进制清单无效'**
  String get flowInvalidBinaryAPKManifest;

  /// No description provided for @flowInvalidAPKManifestStringIndex.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单字符串索引无效'**
  String get flowInvalidAPKManifestStringIndex;

  /// No description provided for @flowInvalidAPKManifestChunk.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单分块无效'**
  String get flowInvalidAPKManifestChunk;

  /// No description provided for @flowInvalidAPKManifestStringTable.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单字符串表无效'**
  String get flowInvalidAPKManifestStringTable;

  /// No description provided for @flowInvalidAPKManifestAttribute.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单属性无效'**
  String get flowInvalidAPKManifestAttribute;

  /// No description provided for @flowAPKManifestAttributeOutOfBounds.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单属性越界'**
  String get flowAPKManifestAttributeOutOfBounds;

  /// No description provided for @flowAPKLacksValidVersionInformation.
  ///
  /// In zh, this message translates to:
  /// **'APK 缺少有效版本信息'**
  String get flowAPKLacksValidVersionInformation;

  /// No description provided for @flowAPKHasNoAppVersionInformation.
  ///
  /// In zh, this message translates to:
  /// **'APK 中没有应用版本信息'**
  String get flowAPKHasNoAppVersionInformation;

  /// No description provided for @flowAPKManifestDataOutOfBounds.
  ///
  /// In zh, this message translates to:
  /// **'APK 清单数据越界'**
  String get flowAPKManifestDataOutOfBounds;

  /// No description provided for @blockedContentTitle.
  ///
  /// In zh, this message translates to:
  /// **'请修改以下内容'**
  String get blockedContentTitle;

  /// No description provided for @blockedContentWords.
  ///
  /// In zh, this message translates to:
  /// **'不合规词句'**
  String get blockedContentWords;

  /// No description provided for @blockedContentPhones.
  ///
  /// In zh, this message translates to:
  /// **'疑似电话号码'**
  String get blockedContentPhones;

  /// No description provided for @blockedContentDescription.
  ///
  /// In zh, this message translates to:
  /// **'详细描述'**
  String get blockedContentDescription;

  /// No description provided for @blockedContentSummary.
  ///
  /// In zh, this message translates to:
  /// **'部分内容需要修改，请查看详情'**
  String get blockedContentSummary;

  /// No description provided for @flowContentContainsDisallowedWordingEditItAnd.
  ///
  /// In zh, this message translates to:
  /// **'内容包含不合规词句，请修改后重试'**
  String get flowContentContainsDisallowedWordingEditItAnd;

  /// No description provided for @flowMASTERConstantRange.
  ///
  /// In zh, this message translates to:
  /// **'MASTER定数范围'**
  String get flowMASTERConstantRange;

  /// No description provided for @flowUnlimited2.
  ///
  /// In zh, this message translates to:
  /// **'无限制'**
  String get flowUnlimited2;

  /// No description provided for @flowEnterOneValueOrACompleteRange.
  ///
  /// In zh, this message translates to:
  /// **'请输入单值或完整区间，如 13.7 或 13.4-14'**
  String get flowEnterOneValueOrACompleteRange;

  /// No description provided for @flowConstantMustBeAFiniteNumberGreater.
  ///
  /// In zh, this message translates to:
  /// **'定数必须是大于 0 的有限数字'**
  String get flowConstantMustBeAFiniteNumberGreater;

  /// No description provided for @flowLowerBoundCannotExceedUpperBound.
  ///
  /// In zh, this message translates to:
  /// **'区间下限不能大于上限'**
  String get flowLowerBoundCannotExceedUpperBound;

  /// No description provided for @flowUnknownDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'未知难度'**
  String get flowUnknownDifficulty;

  /// No description provided for @flowUTAGECannotBeCombinedWithNormalDifficulties.
  ///
  /// In zh, this message translates to:
  /// **'UTAGE 不能与普通难度同时填写'**
  String get flowUTAGECannotBeCombinedWithNormalDifficulties;

  /// No description provided for @flowChooseSaveLocation.
  ///
  /// In zh, this message translates to:
  /// **'选择保存位置'**
  String get flowChooseSaveLocation;

  /// No description provided for @flowPublicExportDirectoryIsNotWritableWriting.
  ///
  /// In zh, this message translates to:
  /// **'公开导出目录不可写，已拒绝写入应用私有目录'**
  String get flowPublicExportDirectoryIsNotWritableWriting;

  /// No description provided for @flowSupportsChiffonMaiFavoritesFilesSuchAsP0.
  ///
  /// In zh, this message translates to:
  /// **'支持 {p0} 等 ChiffonMai 收藏夹文件'**
  String flowSupportsChiffonMaiFavoritesFilesSuchAsP0(String p0);

  /// No description provided for @flowCouldNotReadCoverPixels.
  ///
  /// In zh, this message translates to:
  /// **'无法读取曲绘像素'**
  String get flowCouldNotReadCoverPixels;

  /// No description provided for @flowCouldNotReadImageData.
  ///
  /// In zh, this message translates to:
  /// **'无法读取图片数据'**
  String get flowCouldNotReadImageData;

  /// No description provided for @flowDateToBeUpdated.
  ///
  /// In zh, this message translates to:
  /// **'日期待更新'**
  String get flowDateToBeUpdated;

  /// No description provided for @flowLater.
  ///
  /// In zh, this message translates to:
  /// **'后续'**
  String get flowLater;

  /// No description provided for @flowWaitForRetryAfterSecondsOrQuotaResetAtBefore.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确定恢复时间，请稍后再试。'**
  String get flowWaitForRetryAfterSecondsOrQuotaResetAtBefore;

  /// No description provided for @flowRetryAfterSecondsP0S.
  ///
  /// In zh, this message translates to:
  /// **'请等待 {p0} 秒后再试。'**
  String flowRetryAfterSecondsP0S(String p0);

  /// No description provided for @flowRetryAfterP0OrP1.
  ///
  /// In zh, this message translates to:
  /// **'等待 {p0} 或 {p1} 后再重试'**
  String flowRetryAfterP0OrP1(String p0, String p1);

  /// No description provided for @flowYourSelectionIsActiveButCouldNot.
  ///
  /// In zh, this message translates to:
  /// **'本次选择已生效，但未能保存，请再次点击所选难度重试。'**
  String get flowYourSelectionIsActiveButCouldNot;

  /// No description provided for @flowP0ReleasedTapForChanges.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 已发布，点击查看更新内容'**
  String flowP0ReleasedTapForChanges(String p0);

  /// No description provided for @flowPleaseSignIn.
  ///
  /// In zh, this message translates to:
  /// **'请登录'**
  String get flowPleaseSignIn;

  /// No description provided for @flowSettingsWereNotSavedPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'设置没有保存。请检查手机剩余空间，再重新设置一次。'**
  String get flowSettingsWereNotSavedPleaseRetry;

  /// No description provided for @flowP0Count.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 数量'**
  String flowP0Count(String p0);

  /// No description provided for @flowAllowChiffonMaiToInstallUpdates.
  ///
  /// In zh, this message translates to:
  /// **'请允许 ChiffonMai 安装更新'**
  String get flowAllowChiffonMaiToInstallUpdates;

  /// No description provided for @flowCouldNotOpenInstaller.
  ///
  /// In zh, this message translates to:
  /// **'无法打开安装界面。请先检查剩余空间，再从应用更新页面尝试安装。'**
  String get flowCouldNotOpenInstaller;

  /// No description provided for @flowCouldNotOpenInstallationPermissionSettings.
  ///
  /// In zh, this message translates to:
  /// **'请在手机设置中搜索「安装未知应用」，核对应用名称为 ChiffonMai 后再授权，完成后返回应用。'**
  String get flowCouldNotOpenInstallationPermissionSettings;

  /// No description provided for @flowActionFailedPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get flowActionFailedPleaseRetry;

  /// No description provided for @flowCouldNotReadCacheUsageP0.
  ///
  /// In zh, this message translates to:
  /// **'读取缓存占用失败：{p0}'**
  String flowCouldNotReadCacheUsageP0(String p0);

  /// No description provided for @flowCouldNotClearCacheP0.
  ///
  /// In zh, this message translates to:
  /// **'清理缓存失败：{p0}'**
  String flowCouldNotClearCacheP0(String p0);

  /// No description provided for @flowLeftRight.
  ///
  /// In zh, this message translates to:
  /// **'左右反'**
  String get flowLeftRight;

  /// No description provided for @flowUpDown.
  ///
  /// In zh, this message translates to:
  /// **'上下反'**
  String get flowUpDown;

  /// No description provided for @flowBoth.
  ///
  /// In zh, this message translates to:
  /// **'全反'**
  String get flowBoth;

  /// No description provided for @flowNoMirror.
  ///
  /// In zh, this message translates to:
  /// **'无镜像'**
  String get flowNoMirror;

  /// No description provided for @flowNothingHereYet.
  ///
  /// In zh, this message translates to:
  /// **'啥都木有'**
  String get flowNothingHereYet;

  /// No description provided for @flowChoose015SpeedAndPitch.
  ///
  /// In zh, this message translates to:
  /// **'可选 0.1× 至 5×，速度与音高联动改变；音源不足设置时长时，按实际时长播放。'**
  String get flowChoose015SpeedAndPitch;

  /// No description provided for @flowBPMChanges.
  ///
  /// In zh, this message translates to:
  /// **'是否变 BPM'**
  String get flowBPMChanges;

  /// No description provided for @flowNotProvided.
  ///
  /// In zh, this message translates to:
  /// **'未提供'**
  String get flowNotProvided;

  /// No description provided for @flowYes.
  ///
  /// In zh, this message translates to:
  /// **'是'**
  String get flowYes;

  /// No description provided for @flowNo2.
  ///
  /// In zh, this message translates to:
  /// **'否'**
  String get flowNo2;

  /// No description provided for @flowBPMChangeCount.
  ///
  /// In zh, this message translates to:
  /// **'BPM 变化次数'**
  String get flowBPMChangeCount;

  /// No description provided for @flowCouldNotLoadCoverArt2.
  ///
  /// In zh, this message translates to:
  /// **'曲绘加载失败'**
  String get flowCouldNotLoadCoverArt2;

  /// No description provided for @flowCorrect2.
  ///
  /// In zh, this message translates to:
  /// **'正确'**
  String get flowCorrect2;

  /// No description provided for @flowAccuracy.
  ///
  /// In zh, this message translates to:
  /// **'正确率'**
  String get flowAccuracy;

  /// No description provided for @flowAverageTime.
  ///
  /// In zh, this message translates to:
  /// **'平均用时'**
  String get flowAverageTime;

  /// No description provided for @flowCurrentStreak.
  ///
  /// In zh, this message translates to:
  /// **'当前连胜'**
  String get flowCurrentStreak;

  /// No description provided for @flowBestStreak.
  ///
  /// In zh, this message translates to:
  /// **'最高连胜'**
  String get flowBestStreak;

  /// No description provided for @flowResultOriginalAudio.
  ///
  /// In zh, this message translates to:
  /// **'结算原声'**
  String get flowResultOriginalAudio;

  /// No description provided for @flowOriginalAudioIsUnavailablePleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'原声片段暂时无法播放，请重试'**
  String get flowOriginalAudioIsUnavailablePleaseRetry;

  /// No description provided for @flowPlayOriginalAudio.
  ///
  /// In zh, this message translates to:
  /// **'播放原声'**
  String get flowPlayOriginalAudio;

  /// No description provided for @flowTitle2.
  ///
  /// In zh, this message translates to:
  /// **'曲名'**
  String get flowTitle2;

  /// No description provided for @flowType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get flowType;

  /// No description provided for @flowMASTERConstant.
  ///
  /// In zh, this message translates to:
  /// **'MASTER定数'**
  String get flowMASTERConstant;

  /// No description provided for @flowMASTERChartDesigner.
  ///
  /// In zh, this message translates to:
  /// **'MASTER谱师'**
  String get flowMASTERChartDesigner;

  /// No description provided for @flowReMASTERConstant.
  ///
  /// In zh, this message translates to:
  /// **'Re:MASTER定数'**
  String get flowReMASTERConstant;

  /// No description provided for @flowReMASTERChartDesigner.
  ///
  /// In zh, this message translates to:
  /// **'Re:MASTER谱师'**
  String get flowReMASTERChartDesigner;

  /// No description provided for @flowMatch.
  ///
  /// In zh, this message translates to:
  /// **'一致'**
  String get flowMatch;

  /// No description provided for @flowCloseArrowsPointToTheAnswer.
  ///
  /// In zh, this message translates to:
  /// **'接近（箭头指向答案）'**
  String get flowCloseArrowsPointToTheAnswer;

  /// No description provided for @flowNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'不符'**
  String get flowNoMatch;

  /// No description provided for @flowP0SRound.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 秒 / 回合'**
  String flowP0SRound(String p0);

  /// No description provided for @flowP0Rounds.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 回合'**
  String flowP0Rounds(String p0);

  /// No description provided for @flowP0SharedGuessesPerRound.
  ///
  /// In zh, this message translates to:
  /// **'每回合共享 {p0} 次猜测'**
  String flowP0SharedGuessesPerRound(String p0);

  /// No description provided for @flowUnlimitedGuesses.
  ///
  /// In zh, this message translates to:
  /// **'猜测次数不限'**
  String get flowUnlimitedGuesses;

  /// No description provided for @flowConstantsP0P1.
  ///
  /// In zh, this message translates to:
  /// **'定数 {p0} - {p1}'**
  String flowConstantsP0P1(String p0, String p1);

  /// No description provided for @flowTemporarilyOffline.
  ///
  /// In zh, this message translates to:
  /// **'暂时离线'**
  String get flowTemporarilyOffline;

  /// No description provided for @flowSurrendered.
  ///
  /// In zh, this message translates to:
  /// **'已投降'**
  String get flowSurrendered;

  /// No description provided for @flowShareTheRoomCodeToInviteFriends.
  ///
  /// In zh, this message translates to:
  /// **'分享房间码邀请好友'**
  String get flowShareTheRoomCodeToInviteFriends;

  /// No description provided for @flowReady2.
  ///
  /// In zh, this message translates to:
  /// **'已准备'**
  String get flowReady2;

  /// No description provided for @flowWaitingToBeReady.
  ///
  /// In zh, this message translates to:
  /// **'等待准备'**
  String get flowWaitingToBeReady;

  /// No description provided for @flowConfirmingPlayerIdentity.
  ///
  /// In zh, this message translates to:
  /// **'正在确认玩家身份…'**
  String get flowConfirmingPlayerIdentity;

  /// No description provided for @flowShareTheCodeAndInviteAtLeast.
  ///
  /// In zh, this message translates to:
  /// **'分享房间码，邀请至少一位好友加入'**
  String get flowShareTheCodeAndInviteAtLeast;

  /// No description provided for @flowP0PlayersAreNotReadyYet.
  ///
  /// In zh, this message translates to:
  /// **'还有 {p0} 位玩家尚未准备就绪'**
  String flowP0PlayersAreNotReadyYet(String p0);

  /// No description provided for @flowEveryoneIsReadyYouCanStart.
  ///
  /// In zh, this message translates to:
  /// **'全员就绪，可以开始了'**
  String get flowEveryoneIsReadyYouCanStart;

  /// No description provided for @flowEveryoneIsReadyWaitingForTheHost.
  ///
  /// In zh, this message translates to:
  /// **'全员就绪，等待房主开始'**
  String get flowEveryoneIsReadyWaitingForTheHost;

  /// No description provided for @flowCouldNotUpdateSongLeaderboard.
  ///
  /// In zh, this message translates to:
  /// **'单曲排行榜更新失败'**
  String get flowCouldNotUpdateSongLeaderboard;

  /// No description provided for @flowRoute1SyncFailed.
  ///
  /// In zh, this message translates to:
  /// **'线路1同步失败'**
  String get flowRoute1SyncFailed;

  /// No description provided for @flowCoverGuessing.
  ///
  /// In zh, this message translates to:
  /// **'曲绘猜歌'**
  String get flowCoverGuessing;

  /// No description provided for @flowBlurredCover.
  ///
  /// In zh, this message translates to:
  /// **'模糊曲绘'**
  String get flowBlurredCover;

  /// No description provided for @flowPixelCover.
  ///
  /// In zh, this message translates to:
  /// **'像素曲绘'**
  String get flowPixelCover;

  /// No description provided for @flowReverseAudio.
  ///
  /// In zh, this message translates to:
  /// **'倒放音频'**
  String get flowReverseAudio;

  /// No description provided for @flowSpeedPitch.
  ///
  /// In zh, this message translates to:
  /// **'变速变调'**
  String get flowSpeedPitch;

  /// No description provided for @flowAliasGuessing.
  ///
  /// In zh, this message translates to:
  /// **'别名猜歌'**
  String get flowAliasGuessing;

  /// No description provided for @flowFlashCover.
  ///
  /// In zh, this message translates to:
  /// **'曲绘快闪'**
  String get flowFlashCover;

  /// No description provided for @flowTileReveal.
  ///
  /// In zh, this message translates to:
  /// **'曲绘拼图'**
  String get flowTileReveal;

  /// No description provided for @flowGuessTheSongFromItsInformation.
  ///
  /// In zh, this message translates to:
  /// **'根据歌曲信息猜歌名'**
  String get flowGuessTheSongFromItsInformation;

  /// No description provided for @flowGuessTheSongFromACoverFragment.
  ///
  /// In zh, this message translates to:
  /// **'根据部分曲绘猜歌名'**
  String get flowGuessTheSongFromACoverFragment;

  /// No description provided for @flowGuessTheSongFromABlurredCover.
  ///
  /// In zh, this message translates to:
  /// **'根据模糊曲绘猜歌名'**
  String get flowGuessTheSongFromABlurredCover;

  /// No description provided for @flowGuessTheSongFromPixelBlocksAnd.
  ///
  /// In zh, this message translates to:
  /// **'根据像素马赛克的色块与轮廓猜歌名'**
  String get flowGuessTheSongFromPixelBlocksAnd;

  /// No description provided for @flowGuessTheSongFromAReversedExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'根据倒放的歌曲片段猜歌名'**
  String get flowGuessTheSongFromAReversedExcerpt;

  /// No description provided for @flowGuessFromAnExcerptWithLinkedSpeed.
  ///
  /// In zh, this message translates to:
  /// **'根据速度和音高联动改变的片段猜歌名'**
  String get flowGuessFromAnExcerptWithLinkedSpeed;

  /// No description provided for @flowGuessTheSongFromAnAudioExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'根据歌曲片段猜歌名'**
  String get flowGuessTheSongFromAnAudioExcerpt;

  /// No description provided for @flowGuessTheSongFromAnAlias.
  ///
  /// In zh, this message translates to:
  /// **'根据别名猜歌名'**
  String get flowGuessTheSongFromAnAlias;

  /// No description provided for @flowGuessTheSongFromInitialLetters.
  ///
  /// In zh, this message translates to:
  /// **'根据首字母猜歌名'**
  String get flowGuessTheSongFromInitialLetters;

  /// No description provided for @flowRememberABrieflyFlashedCoverToGuess.
  ///
  /// In zh, this message translates to:
  /// **'曲绘一闪而过，凭记忆猜歌名'**
  String get flowRememberABrieflyFlashedCoverToGuess;

  /// No description provided for @flowCoverTilesAreRevealedInBatches.
  ///
  /// In zh, this message translates to:
  /// **'曲绘被切成小块逐批揭示'**
  String get flowCoverTilesAreRevealedInBatches;

  /// No description provided for @flowGuessFromASilentChartExcerpt.
  ///
  /// In zh, this message translates to:
  /// **'看无声的谱面片段猜歌名'**
  String get flowGuessFromASilentChartExcerpt;

  /// No description provided for @flowAutomaticInstallationTestingRequiresAndroid12Or.
  ///
  /// In zh, this message translates to:
  /// **'自动安装测试功能需要 Android 12 及以上'**
  String get flowAutomaticInstallationTestingRequiresAndroid12Or;

  /// No description provided for @flowCouldNotSaveAutomaticInstallationSettings.
  ///
  /// In zh, this message translates to:
  /// **'自动安装设置保存失败'**
  String get flowCouldNotSaveAutomaticInstallationSettings;

  /// No description provided for @flowAutomaticInstallationIsOffYouCanInstall.
  ///
  /// In zh, this message translates to:
  /// **'已关闭自动安装，可手动安装更新'**
  String get flowAutomaticInstallationIsOffYouCanInstall;

  /// No description provided for @flowUpdateDownloadedWaitingForTheAppTo.
  ///
  /// In zh, this message translates to:
  /// **'更新已下载，等待 App 在后台无任务持续 8 秒后尝试自动安装'**
  String get flowUpdateDownloadedWaitingForTheAppTo;

  /// No description provided for @flowInstallationTaskInformationIsIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'安装任务信息不完整'**
  String get flowInstallationTaskInformationIsIncomplete;

  /// No description provided for @flowAutomaticInstallationIsOffInstallManually.
  ///
  /// In zh, this message translates to:
  /// **'自动安装已关闭，请手动安装更新'**
  String get flowAutomaticInstallationIsOffInstallManually;

  /// No description provided for @flowFinishActiveTasksOrPlaybackBeforeUpdating.
  ///
  /// In zh, this message translates to:
  /// **'请先结束正在进行的任务或播放后再更新'**
  String get flowFinishActiveTasksOrPlaybackBeforeUpdating;

  /// No description provided for @flowAllowAppsToBeInstalledFromThis.
  ///
  /// In zh, this message translates to:
  /// **'请先允许此来源安装应用'**
  String get flowAllowAppsToBeInstalledFromThis;

  /// No description provided for @flowInstallationTaskChangedCheckUpdateStatusAgain.
  ///
  /// In zh, this message translates to:
  /// **'安装任务已变化，请重新查看更新状态'**
  String get flowInstallationTaskChangedCheckUpdateStatusAgain;

  /// No description provided for @flowCouldNotMoveTheAppToThe.
  ///
  /// In zh, this message translates to:
  /// **'无法将应用退到后台，请稍后重试'**
  String get flowCouldNotMoveTheAppToThe;

  /// No description provided for @flowUpdateDownloadedWaitingForTheAppTo2.
  ///
  /// In zh, this message translates to:
  /// **'更新已下载，等待 App 退到后台后再尝试自动安装'**
  String get flowUpdateDownloadedWaitingForTheAppTo2;

  /// No description provided for @flowUpdateDownloadedWaitingForTheCurrentTask.
  ///
  /// In zh, this message translates to:
  /// **'更新已下载，等待当前任务结束后再尝试自动安装'**
  String get flowUpdateDownloadedWaitingForTheCurrentTask;

  /// No description provided for @flowTheLastAutomaticInstallationDidNotFinish.
  ///
  /// In zh, this message translates to:
  /// **'上次自动安装未完成，可手动安装更新'**
  String get flowTheLastAutomaticInstallationDidNotFinish;

  /// No description provided for @flowCannotReadTheAPK.
  ///
  /// In zh, this message translates to:
  /// **'安装包无法读取'**
  String get flowCannotReadTheAPK;

  /// No description provided for @flowThisAPKDoesNotMeetTheSystem.
  ///
  /// In zh, this message translates to:
  /// **'该安装包不满足当前系统的免确认要求，请手动安装'**
  String get flowThisAPKDoesNotMeetTheSystem;

  /// No description provided for @flowCouldNotSaveInstallationTask.
  ///
  /// In zh, this message translates to:
  /// **'无法保存安装任务'**
  String get flowCouldNotSaveInstallationTask;

  /// No description provided for @flowPreparingAutomaticUpdateInstallation.
  ///
  /// In zh, this message translates to:
  /// **'正在准备自动安装更新…'**
  String get flowPreparingAutomaticUpdateInstallation;

  /// No description provided for @flowAPKVerificationFailedDownloadAgain.
  ///
  /// In zh, this message translates to:
  /// **'安装包校验失败，请重新下载'**
  String get flowAPKVerificationFailedDownloadAgain;

  /// No description provided for @flowUpdateDownloadedWaitingForTheAppTo3.
  ///
  /// In zh, this message translates to:
  /// **'更新已下载，等待 App 在后台无任务持续 8 秒后再安装'**
  String get flowUpdateDownloadedWaitingForTheAppTo3;

  /// No description provided for @flowTheSystemNeedsInstallationConfirmationTapTo.
  ///
  /// In zh, this message translates to:
  /// **'系统需要你确认安装，请点按后手动安装更新'**
  String get flowTheSystemNeedsInstallationConfirmationTapTo;

  /// No description provided for @flowAutomaticInstallationDidNotFinishYouCan.
  ///
  /// In zh, this message translates to:
  /// **'自动安装未完成，可手动安装更新'**
  String get flowAutomaticInstallationDidNotFinishYouCan;

  /// No description provided for @flowUpdateDownloadDirectoryUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'更新下载目录不可用'**
  String get flowUpdateDownloadDirectoryUnavailable;

  /// No description provided for @flowInvalidDownloadAddress.
  ///
  /// In zh, this message translates to:
  /// **'下载地址无效'**
  String get flowInvalidDownloadAddress;

  /// No description provided for @flowInvalidAPKVerificationInformation.
  ///
  /// In zh, this message translates to:
  /// **'安装包校验信息无效'**
  String get flowInvalidAPKVerificationInformation;

  /// No description provided for @flowUpdateTaskChanged.
  ///
  /// In zh, this message translates to:
  /// **'已切换更新任务'**
  String get flowUpdateTaskChanged;

  /// No description provided for @flowCouldNotRemoveThePreviousUpdateFile.
  ///
  /// In zh, this message translates to:
  /// **'无法清理上次的更新文件'**
  String get flowCouldNotRemoveThePreviousUpdateFile;

  /// No description provided for @flowDownloadingInTheBackgroundYouCanKeep.
  ///
  /// In zh, this message translates to:
  /// **'后台下载中，可继续使用 App'**
  String get flowDownloadingInTheBackgroundYouCanKeep;

  /// No description provided for @flowDownloadingUpdateInTheBackground.
  ///
  /// In zh, this message translates to:
  /// **'正在后台下载更新…'**
  String get flowDownloadingUpdateInTheBackground;

  /// No description provided for @flowTheAPKWasRemovedDownloadAgain.
  ///
  /// In zh, this message translates to:
  /// **'安装包已被清理，请重新下载'**
  String get flowTheAPKWasRemovedDownloadAgain;

  /// No description provided for @flowDownloadCancelled.
  ///
  /// In zh, this message translates to:
  /// **'下载已取消'**
  String get flowDownloadCancelled;

  /// No description provided for @flowWaitingForNetworkOrTheSystemTo.
  ///
  /// In zh, this message translates to:
  /// **'等待网络或系统继续下载…'**
  String get flowWaitingForNetworkOrTheSystemTo;

  /// No description provided for @flowAutomaticInstallationCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消自动安装'**
  String get flowAutomaticInstallationCancelled;

  /// No description provided for @flowCheckForUpdatesAgainBeforeDownloading.
  ///
  /// In zh, this message translates to:
  /// **'请重新检查更新后下载'**
  String get flowCheckForUpdatesAgainBeforeDownloading;

  /// No description provided for @flowDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'下载失败'**
  String get flowDownloadFailed;

  /// No description provided for @flowVerifyingAPKInTheBackground.
  ///
  /// In zh, this message translates to:
  /// **'正在后台校验安装包…'**
  String get flowVerifyingAPKInTheBackground;

  /// No description provided for @flowAPKDownloadIsIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'安装包下载不完整'**
  String get flowAPKDownloadIsIncomplete;

  /// No description provided for @flowAPKIntegrityCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'安装包完整性校验失败'**
  String get flowAPKIntegrityCheckFailed;

  /// No description provided for @flowUpdateDownloadFailedPleaseRetry.
  ///
  /// In zh, this message translates to:
  /// **'更新下载失败，请重试'**
  String get flowUpdateDownloadFailedPleaseRetry;

  /// No description provided for @flowChiffonMaiUpdateDownloaded.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 更新已下载'**
  String get flowChiffonMaiUpdateDownloaded;

  /// No description provided for @flowChiffonMaiUpdateDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 更新下载失败'**
  String get flowChiffonMaiUpdateDownloadFailed;

  /// No description provided for @flowTapToChooseInstallation.
  ///
  /// In zh, this message translates to:
  /// **'点按后选择安装'**
  String get flowTapToChooseInstallation;

  /// No description provided for @flowTapForDetailsOrToDownloadAgain.
  ///
  /// In zh, this message translates to:
  /// **'点按查看详情或重新下载'**
  String get flowTapForDetailsOrToDownloadAgain;

  /// No description provided for @flowSwitchedToManualInstallation.
  ///
  /// In zh, this message translates to:
  /// **'已改为手动安装更新'**
  String get flowSwitchedToManualInstallation;

  /// No description provided for @flowCouldNotPrepareUpdateInstallation.
  ///
  /// In zh, this message translates to:
  /// **'无法准备安装更新'**
  String get flowCouldNotPrepareUpdateInstallation;

  /// No description provided for @flowAPKInformationIsMissing.
  ///
  /// In zh, this message translates to:
  /// **'安装包信息缺失'**
  String get flowAPKInformationIsMissing;

  /// No description provided for @flowAPKIsOutsideTheUpdateCacheDirectory.
  ///
  /// In zh, this message translates to:
  /// **'安装包不在更新缓存目录中'**
  String get flowAPKIsOutsideTheUpdateCacheDirectory;

  /// No description provided for @flowTheDownloadedFileIsNotAValid.
  ///
  /// In zh, this message translates to:
  /// **'下载的文件不是有效 APK'**
  String get flowTheDownloadedFileIsNotAValid;

  /// No description provided for @flowThisAPKDoesNotBelongToChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'安装包不属于 ChiffonMai'**
  String get flowThisAPKDoesNotBelongToChiffonMai;

  /// No description provided for @flowAPKVersionDoesNotMatchTheUpdate.
  ///
  /// In zh, this message translates to:
  /// **'安装包版本与待更新版本不匹配，请使用网页下载'**
  String get flowAPKVersionDoesNotMatchTheUpdate;

  /// No description provided for @flowAPKSignatureMismatchInstallationStopped.
  ///
  /// In zh, this message translates to:
  /// **'安装包签名不匹配，已停止安装'**
  String get flowAPKSignatureMismatchInstallationStopped;

  /// No description provided for @flowChiffonMaiCrashed.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 崩溃了'**
  String get flowChiffonMaiCrashed;

  /// No description provided for @flowLogsWillBeExportedWhenYouReopen.
  ///
  /// In zh, this message translates to:
  /// **'重新打开后会自动导出日志'**
  String get flowLogsWillBeExportedWhenYouReopen;

  /// No description provided for @flowAppCrash.
  ///
  /// In zh, this message translates to:
  /// **'应用崩溃'**
  String get flowAppCrash;

  /// No description provided for @flowNativeCrash.
  ///
  /// In zh, this message translates to:
  /// **'原生崩溃'**
  String get flowNativeCrash;

  /// No description provided for @flowAppNotResponding.
  ///
  /// In zh, this message translates to:
  /// **'应用无响应'**
  String get flowAppNotResponding;

  /// No description provided for @flowCrashAlerts.
  ///
  /// In zh, this message translates to:
  /// **'崩溃提醒'**
  String get flowCrashAlerts;

  /// No description provided for @flowOpenTheAppToRefreshData.
  ///
  /// In zh, this message translates to:
  /// **'打开 App 刷新数据'**
  String get flowOpenTheAppToRefreshData;

  /// No description provided for @flowUpdatesAutomaticallyWhenOnline.
  ///
  /// In zh, this message translates to:
  /// **'联网后自动更新'**
  String get flowUpdatesAutomaticallyWhenOnline;

  /// No description provided for @flowOpenTheAppToUpdate.
  ///
  /// In zh, this message translates to:
  /// **'打开 App 更新'**
  String get flowOpenTheAppToUpdate;

  /// No description provided for @flowImageExports.
  ///
  /// In zh, this message translates to:
  /// **'图片导出'**
  String get flowImageExports;

  /// No description provided for @flowCouldNotReadSystemWallpaperColors.
  ///
  /// In zh, this message translates to:
  /// **'无法读取系统壁纸配色'**
  String get flowCouldNotReadSystemWallpaperColors;

  /// No description provided for @flowMusicPlayback.
  ///
  /// In zh, this message translates to:
  /// **'随身听播放'**
  String get flowMusicPlayback;

  /// No description provided for @flowShowsTheCurrentSongAndPlaybackControls.
  ///
  /// In zh, this message translates to:
  /// **'显示正在播放的曲目与播放控制'**
  String get flowShowsTheCurrentSongAndPlaybackControls;

  /// No description provided for @flowMusicPlayerPlaying.
  ///
  /// In zh, this message translates to:
  /// **'随身听 · 正在播放'**
  String get flowMusicPlayerPlaying;

  /// No description provided for @flowMusicPlayerPaused.
  ///
  /// In zh, this message translates to:
  /// **'随身听 · 已暂停'**
  String get flowMusicPlayerPaused;

  /// No description provided for @flowSyncNow.
  ///
  /// In zh, this message translates to:
  /// **'立即同步'**
  String get flowSyncNow;

  /// No description provided for @flowRecognizeScore.
  ///
  /// In zh, this message translates to:
  /// **'识别成绩'**
  String get flowRecognizeScore;

  /// No description provided for @flowMaimaiStatus.
  ///
  /// In zh, this message translates to:
  /// **'舞萌状态'**
  String get flowMaimaiStatus;

  /// No description provided for @flowPlayPause.
  ///
  /// In zh, this message translates to:
  /// **'播放/暂停'**
  String get flowPlayPause;

  /// No description provided for @flowMaimaiStatusAndSync.
  ///
  /// In zh, this message translates to:
  /// **'舞萌状态与同步'**
  String get flowMaimaiStatusAndSync;

  /// No description provided for @flowChiffonMaiOverview.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 概览'**
  String get flowChiffonMaiOverview;

  /// No description provided for @flowChiffonMaiDetails.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 详情'**
  String get flowChiffonMaiDetails;

  /// No description provided for @flowShowsYourRating.
  ///
  /// In zh, this message translates to:
  /// **'显示你的 Rating'**
  String get flowShowsYourRating;

  /// No description provided for @flowShowsMaimaiStatusAndAutomaticSync.
  ///
  /// In zh, this message translates to:
  /// **'显示舞萌状态和自动同步'**
  String get flowShowsMaimaiStatusAndAutomaticSync;

  /// No description provided for @flowRatingMaimaiStatusAndAutomaticSync.
  ///
  /// In zh, this message translates to:
  /// **'Rating、舞萌状态和自动同步'**
  String get flowRatingMaimaiStatusAndAutomaticSync;

  /// No description provided for @flowAddsSourceSyncResultsAndQuickActions.
  ///
  /// In zh, this message translates to:
  /// **'加上各数据源的同步结果和快捷入口'**
  String get flowAddsSourceSyncResultsAndQuickActions;

  /// No description provided for @flowChiffonMaiVP0Update.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai v{p0} 更新'**
  String flowChiffonMaiVP0Update(String p0);

  /// No description provided for @flowAutomaticInstallationDidNotFinishP0You.
  ///
  /// In zh, this message translates to:
  /// **'自动安装未完成：{p0}，可手动安装'**
  String flowAutomaticInstallationDidNotFinishP0You(String p0);

  /// No description provided for @flowP0P1Healthy.
  ///
  /// In zh, this message translates to:
  /// **'{p0}/{p1} 正常'**
  String flowP0P1Healthy(String p0, String p1);

  /// No description provided for @flowTodayP0.
  ///
  /// In zh, this message translates to:
  /// **'今天 {p0}'**
  String flowTodayP0(String p0);

  /// No description provided for @flowP0P1P22.
  ///
  /// In zh, this message translates to:
  /// **'{p0}月{p1}日 {p2}'**
  String flowP0P1P22(String p0, String p1, String p2);

  /// No description provided for @flowUpdatedP03.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 更新'**
  String flowUpdatedP03(String p0);

  /// No description provided for @flowImageSavedTapToReturnToChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'图片已保存，点按回到 ChiffonMai'**
  String get flowImageSavedTapToReturnToChiffonMai;

  /// No description provided for @flowNotSupportedByTheSystemRightNow.
  ///
  /// In zh, this message translates to:
  /// **'系统暂不支持'**
  String get flowNotSupportedByTheSystemRightNow;

  /// No description provided for @svcCheckInIsUnavailableRightNowIt.
  ///
  /// In zh, this message translates to:
  /// **'签到暂时不可用，下次启动会自动重试'**
  String get svcCheckInIsUnavailableRightNowIt;

  /// No description provided for @svcCouldNotReadGrowthRecordsItWill.
  ///
  /// In zh, this message translates to:
  /// **'成长记录暂时无法读取，下次启动会自动重试'**
  String get svcCouldNotReadGrowthRecordsItWill;

  /// No description provided for @svcCheckedInToday.
  ///
  /// In zh, this message translates to:
  /// **'今日已签到'**
  String get svcCheckedInToday;

  /// No description provided for @svcSignInToCheckInAndEarn.
  ///
  /// In zh, this message translates to:
  /// **'登录账号后，每天首次启动可签到领经验'**
  String get svcSignInToCheckInAndEarn;

  /// No description provided for @svcNoGrowthRecordsYetYouWillBe.
  ///
  /// In zh, this message translates to:
  /// **'还没有成长记录，下次启动时会自动签到'**
  String get svcNoGrowthRecordsYetYouWillBe;

  /// No description provided for @svcCheckingIn.
  ///
  /// In zh, this message translates to:
  /// **'正在签到…'**
  String get svcCheckingIn;

  /// No description provided for @svcCheckInAccountDoesNotMatch.
  ///
  /// In zh, this message translates to:
  /// **'签到账号不匹配'**
  String get svcCheckInAccountDoesNotMatch;

  /// No description provided for @svcCheckedInTodayP0EXP.
  ///
  /// In zh, this message translates to:
  /// **'今日签到 +{p0} 经验'**
  String svcCheckedInTodayP0EXP(String p0);

  /// No description provided for @svcSavedOnThisDeviceOnlySyncsAfter.
  ///
  /// In zh, this message translates to:
  /// **'仅本机保存 · 完成水鱼授权后自动同步'**
  String get svcSavedOnThisDeviceOnlySyncsAfter;

  /// No description provided for @svcSavedOnThisDeviceOnlySignIn.
  ///
  /// In zh, this message translates to:
  /// **'仅本机保存 · 请先完成落雪授权并刷新账号'**
  String get svcSavedOnThisDeviceOnlySignIn;

  /// No description provided for @svcSavedOnThisDeviceOnlyEnterThe.
  ///
  /// In zh, this message translates to:
  /// **'仅本机保存 · 请先完成 AWMC 论坛授权并刷新账号'**
  String get svcSavedOnThisDeviceOnlyEnterThe;

  /// No description provided for @svcLoadingCommunityAppearance.
  ///
  /// In zh, this message translates to:
  /// **'正在读取社区装扮'**
  String get svcLoadingCommunityAppearance;

  /// No description provided for @svcAppearanceWaitingToSync.
  ///
  /// In zh, this message translates to:
  /// **'装扮待同步'**
  String get svcAppearanceWaitingToSync;

  /// No description provided for @svcAppearanceWaitingToSyncSignInOr.
  ///
  /// In zh, this message translates to:
  /// **'装扮待同步 · 请登录或验证对应账号后重试'**
  String get svcAppearanceWaitingToSyncSignInOr;

  /// No description provided for @svcAppearanceWaitingToSyncTapToRetry.
  ///
  /// In zh, this message translates to:
  /// **'装扮待同步 · 点击重试'**
  String get svcAppearanceWaitingToSyncTapToRetry;

  /// No description provided for @svcSavedOnThisDeviceOnlySignIn2.
  ///
  /// In zh, this message translates to:
  /// **'仅本机保存 · 请先登录或验证对应账号'**
  String get svcSavedOnThisDeviceOnlySignIn2;

  /// No description provided for @svcSyncingCommunityAppearance.
  ///
  /// In zh, this message translates to:
  /// **'正在同步社区装扮'**
  String get svcSyncingCommunityAppearance;

  /// No description provided for @svcCommunityAppearanceSynced.
  ///
  /// In zh, this message translates to:
  /// **'社区装扮已同步'**
  String get svcCommunityAppearanceSynced;

  /// No description provided for @svcAppearanceWaitingToSyncTheServerHas.
  ///
  /// In zh, this message translates to:
  /// **'装扮待同步 · 服务端尚未确认所选装扮'**
  String get svcAppearanceWaitingToSyncTheServerHas;

  /// No description provided for @svcCouldNotGetTheAPKVersionsPublished.
  ///
  /// In zh, this message translates to:
  /// **'无法获取 GitHub 已发布的 APK 版本'**
  String get svcCouldNotGetTheAPKVersionsPublished;

  /// No description provided for @svcCouldNotReadTheActualVersionOf.
  ///
  /// In zh, this message translates to:
  /// **'无法读取 GitHub APK 的实际版本，请稍后重试'**
  String get svcCouldNotReadTheActualVersionOf;

  /// No description provided for @svcTheAppOrVersionOfTheGitHub.
  ///
  /// In zh, this message translates to:
  /// **'GitHub APK 的应用或版本与发布信息不一致'**
  String get svcTheAppOrVersionOfTheGitHub;

  /// No description provided for @svcExperienceImprovements.
  ///
  /// In zh, this message translates to:
  /// **'优化体验'**
  String get svcExperienceImprovements;

  /// No description provided for @svcNetworkConnectionFailedCheckYourNetworkAnd.
  ///
  /// In zh, this message translates to:
  /// **'网络连接失败，请检查网络后重试'**
  String get svcNetworkConnectionFailedCheckYourNetworkAnd;

  /// No description provided for @svcUpdateCheckFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败：{p0}'**
  String svcUpdateCheckFailedP0(String p0);

  /// No description provided for @svcSwitchRoutesAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'自动切换线路'**
  String get svcSwitchRoutesAutomatically;

  /// No description provided for @svcTriesTheMirrorRoutesThenTheOfficial.
  ///
  /// In zh, this message translates to:
  /// **'依次尝试加速线路与官方直连'**
  String get svcTriesTheMirrorRoutesThenTheOfficial;

  /// No description provided for @svcCommonMirrorRoute.
  ///
  /// In zh, this message translates to:
  /// **'常用加速线路'**
  String get svcCommonMirrorRoute;

  /// No description provided for @svcBackupMirrorRoute.
  ///
  /// In zh, this message translates to:
  /// **'备用加速线路'**
  String get svcBackupMirrorRoute;

  /// No description provided for @svcGitHubDirect.
  ///
  /// In zh, this message translates to:
  /// **'GitHub 直连'**
  String get svcGitHubDirect;

  /// No description provided for @svcDownloadDirectlyFromGitHub.
  ///
  /// In zh, this message translates to:
  /// **'直接从 GitHub 官方下载'**
  String get svcDownloadDirectlyFromGitHub;

  /// No description provided for @svcQRCodeEntryCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消输入二维码'**
  String get svcQRCodeEntryCancelled;

  /// No description provided for @svcReasonP0TheLogWasExportedAutomatically.
  ///
  /// In zh, this message translates to:
  /// **'原因：{p0}。日志已自动导出为'**
  String svcReasonP0TheLogWasExportedAutomatically(String p0);

  /// No description provided for @gainRouteStable.
  ///
  /// In zh, this message translates to:
  /// **'稳妥吃分'**
  String get gainRouteStable;

  /// No description provided for @gainRouteChallenge.
  ///
  /// In zh, this message translates to:
  /// **'挑战突破'**
  String get gainRouteChallenge;

  /// No description provided for @gainRouteExplore.
  ///
  /// In zh, this message translates to:
  /// **'探索'**
  String get gainRouteExplore;

  /// No description provided for @svcIncorrectUsernameOrPasswordCheckAndTry.
  ///
  /// In zh, this message translates to:
  /// **'用户名或密码错误，请检查后重试'**
  String get svcIncorrectUsernameOrPasswordCheckAndTry;

  /// No description provided for @svcTooManySignInAttemptsTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'登录请求过于频繁，请稍后再试'**
  String get svcTooManySignInAttemptsTryAgain;

  /// No description provided for @svcTheDivingFishSignInServiceIs.
  ///
  /// In zh, this message translates to:
  /// **'水鱼登录服务暂时不可用，请稍后再试'**
  String get svcTheDivingFishSignInServiceIs;

  /// No description provided for @svcTheDivingFishSignInServiceReturned.
  ///
  /// In zh, this message translates to:
  /// **'水鱼登录接口返回异常，请稍后再试'**
  String get svcTheDivingFishSignInServiceReturned;

  /// No description provided for @svcSignedInButNoSessionWasCreated.
  ///
  /// In zh, this message translates to:
  /// **'登录成功但未建立会话，请稍后再试'**
  String get svcSignedInButNoSessionWasCreated;

  /// No description provided for @svcSignedInButCouldNotGetThe.
  ///
  /// In zh, this message translates to:
  /// **'登录成功但无法获取账号资料，请稍后再试'**
  String get svcSignedInButCouldNotGetThe;

  /// No description provided for @svcSignedInButNoImportTokenWasReturned.
  ///
  /// In zh, this message translates to:
  /// **'登录成功但未获取到 ImportToken，请前往水鱼官网轮换并保存'**
  String get svcSignedInButNoImportTokenWasReturned;

  /// No description provided for @svcSignedInButNoLinkedQQNumber.
  ///
  /// In zh, this message translates to:
  /// **'登录成功但未获取到绑定QQ号，请前往水鱼官网填入并保存'**
  String get svcSignedInButNoLinkedQQNumber;

  /// No description provided for @svcASyncIsAlreadyInProgressTry.
  ///
  /// In zh, this message translates to:
  /// **'同步已在进行中，请稍后重试'**
  String get svcASyncIsAlreadyInProgressTry;

  /// No description provided for @svcTheQRCodeIsInvalidOrHas.
  ///
  /// In zh, this message translates to:
  /// **'二维码无效或已过期，请重新扫描'**
  String get svcTheQRCodeIsInvalidOrHas;

  /// No description provided for @svcMaimaiScoreHubReturnedAnUnexpectedResponse.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub 响应异常——缺少 token 或 friendCode，请稍后重试'**
  String get svcMaimaiScoreHubReturnedAnUnexpectedResponse;

  /// No description provided for @svcCouldNotCreateTheFetchTaskTry.
  ///
  /// In zh, this message translates to:
  /// **'创建抓取任务失败，请稍后重试'**
  String get svcCouldNotCreateTheFetchTaskTry;

  /// No description provided for @svcCouldNotCreateTheFriendRequestTry.
  ///
  /// In zh, this message translates to:
  /// **'创建好友请求失败，请稍后重试'**
  String get svcCouldNotCreateTheFriendRequestTry;

  /// No description provided for @svcMaimaiScoreHubDidNotReturnA.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub 未返回好友请求任务 ID'**
  String get svcMaimaiScoreHubDidNotReturnA;

  /// No description provided for @svcFriendRequestTimedOutAcceptTheRequest.
  ///
  /// In zh, this message translates to:
  /// **'好友请求超时——请在 NET / 机台上通过好友申请后重试'**
  String get svcFriendRequestTimedOutAcceptTheRequest;

  /// No description provided for @svcFriendRequestFailed.
  ///
  /// In zh, this message translates to:
  /// **'好友请求失败'**
  String get svcFriendRequestFailed;

  /// No description provided for @svcMaimaiScoreHubDidNotReturnA2.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub 未返回任务 ID'**
  String get svcMaimaiScoreHubDidNotReturnA2;

  /// No description provided for @svcSyncTimedOutFetchingScoresTookMore.
  ///
  /// In zh, this message translates to:
  /// **'同步超时——成绩抓取耗时超过 {p0} 分钟，可能是 Bot 好友申请未被通过。请在 NET 上确认好友申请后重试。'**
  String svcSyncTimedOutFetchingScoresTookMore(String p0);

  /// No description provided for @svcCouldNotCheckTheTaskStatusCheck.
  ///
  /// In zh, this message translates to:
  /// **'查询任务状态失败，请检查网络后重试'**
  String get svcCouldNotCheckTheTaskStatusCheck;

  /// No description provided for @svcTaskFailed.
  ///
  /// In zh, this message translates to:
  /// **'任务失败'**
  String get svcTaskFailed;

  /// No description provided for @svcScoresWereFetchedButSyncingToDiving.
  ///
  /// In zh, this message translates to:
  /// **'成绩抓取成功，但同步水鱼失败。可稍后手动重试导出。'**
  String get svcScoresWereFetchedButSyncingToDiving;

  /// No description provided for @svcDivingFishExportFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'水鱼导出失败：{p0}'**
  String svcDivingFishExportFailedP0(String p0);

  /// No description provided for @svcSyncErrorP0.
  ///
  /// In zh, this message translates to:
  /// **'同步异常：{p0}'**
  String svcSyncErrorP0(String p0);

  /// No description provided for @svcNotSignedInToMaimaiScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'尚未登录 maimai Score Hub，请先完成登录后再使用线路2同步'**
  String get svcNotSignedInToMaimaiScoreHub;

  /// No description provided for @svcCouldNotSubmitTheQRCodeCheck.
  ///
  /// In zh, this message translates to:
  /// **'提交二维码失败，请检查网络后重试'**
  String get svcCouldNotSubmitTheQRCodeCheck;

  /// No description provided for @svcSyncTimedOutFetchingScoresTookMore2.
  ///
  /// In zh, this message translates to:
  /// **'同步超时——成绩抓取耗时超过 {p0} 分钟，请稍后重试'**
  String svcSyncTimedOutFetchingScoresTookMore2(String p0);

  /// No description provided for @svcCouldNotSetTheLXNSAPIKey.
  ///
  /// In zh, this message translates to:
  /// **'落雪 API 密钥设置失败，请检查网络后重试'**
  String get svcCouldNotSetTheLXNSAPIKey;

  /// No description provided for @svcSyncTimedOutFetchingCabinetScoresTook.
  ///
  /// In zh, this message translates to:
  /// **'同步超时——机台成绩抓取耗时超过 {p0} 分钟'**
  String svcSyncTimedOutFetchingCabinetScoresTook(String p0);

  /// No description provided for @svcScoresWereFetchedButSyncingToLXNS.
  ///
  /// In zh, this message translates to:
  /// **'成绩抓取成功，但同步落雪失败。可稍后手动重试导出。'**
  String get svcScoresWereFetchedButSyncingToLXNS;

  /// No description provided for @svcLXNSExportFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'落雪导出失败：{p0}'**
  String svcLXNSExportFailedP0(String p0);

  /// No description provided for @svcQueueStatisticsAreUnavailableTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'队列统计暂不可用，请稍后重试'**
  String get svcQueueStatisticsAreUnavailableTryAgainLater;

  /// No description provided for @svcCouldNotReadTheAutoSyncSettings.
  ///
  /// In zh, this message translates to:
  /// **'自动同步设置读取失败，请保留本机数据后重试'**
  String get svcCouldNotReadTheAutoSyncSettings;

  /// No description provided for @svcCouldNotReadTheAutoSyncCredentials.
  ///
  /// In zh, this message translates to:
  /// **'自动同步凭据读取失败，请保留本机数据后重试'**
  String get svcCouldNotReadTheAutoSyncCredentials;

  /// No description provided for @svcTheAutoSyncServiceIsUnavailableCheck.
  ///
  /// In zh, this message translates to:
  /// **'自动同步服务暂不可用，请检查网络后重试；设置状态尚未确认'**
  String get svcTheAutoSyncServiceIsUnavailableCheck;

  /// No description provided for @svcSyncedButTheLocalDataRefreshDid.
  ///
  /// In zh, this message translates to:
  /// **'同步成功，本地数据刷新未完成，请手动刷新'**
  String get svcSyncedButTheLocalDataRefreshDid;

  /// No description provided for @svcPersonalKeySavedOnThisDeviceThe.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已保存在本机，定时任务待更新'**
  String get svcPersonalKeySavedOnThisDeviceThe;

  /// No description provided for @svcTheAccountChangedTurnOffAutoSync.
  ///
  /// In zh, this message translates to:
  /// **'账号已切换，请先关闭旧账号自动同步后重新开启'**
  String get svcTheAccountChangedTurnOffAutoSync;

  /// No description provided for @svcSaveThePersonalKeyForThisData.
  ///
  /// In zh, this message translates to:
  /// **'请重新保存该数据源的个人 key'**
  String get svcSaveThePersonalKeyForThisData;

  /// No description provided for @svcPersonalKeySavedOnThisDeviceThe2.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已保存在本机，定时任务待更新：{p0}'**
  String svcPersonalKeySavedOnThisDeviceThe2(String p0);

  /// No description provided for @svcCheckYourNetworkAndTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'请检查网络后重试'**
  String get svcCheckYourNetworkAndTryAgain;

  /// No description provided for @svcEnterThePersonalKey.
  ///
  /// In zh, this message translates to:
  /// **'请输入个人 key'**
  String get svcEnterThePersonalKey;

  /// No description provided for @svcPersonalKeySaved.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已保存'**
  String get svcPersonalKeySaved;

  /// No description provided for @svcPersonalKeySavedAndTheScheduledTask.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已保存，并已更新定时任务'**
  String get svcPersonalKeySavedAndTheScheduledTask;

  /// No description provided for @svcPersonalKeySavedAutoSyncStaysOff.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已保存，自动同步保持关闭'**
  String get svcPersonalKeySavedAutoSyncStaysOff;

  /// No description provided for @svcPersonalKeyCleared.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已清除'**
  String get svcPersonalKeyCleared;

  /// No description provided for @svcPersonalKeyClearedAndTheMatchingAuto.
  ///
  /// In zh, this message translates to:
  /// **'个人 key 已清除，并已关闭对应自动同步'**
  String get svcPersonalKeyClearedAndTheMatchingAuto;

  /// No description provided for @svcCouldNotVerifyTheTargetAccountScores.
  ///
  /// In zh, this message translates to:
  /// **'目标账号成绩或同步凭据校验失败，请检查该数据源的账号状态'**
  String get svcCouldNotVerifyTheTargetAccountScores;

  /// No description provided for @svcAnAutoSyncTaskAlreadyExistsTrying.
  ///
  /// In zh, this message translates to:
  /// **'已有自动同步任务，正在尝试恢复当前用户的管理权限'**
  String get svcAnAutoSyncTaskAlreadyExistsTrying;

  /// No description provided for @svcNoMatchingAutoSyncTaskWasFound.
  ///
  /// In zh, this message translates to:
  /// **'没有找到匹配的自动同步任务，请重新开启'**
  String get svcNoMatchingAutoSyncTaskWasFound;

  /// No description provided for @svcTheTaskIsRunningRestoreManagementAccess.
  ///
  /// In zh, this message translates to:
  /// **'任务正在执行中，请稍后再恢复管理权限'**
  String get svcTheTaskIsRunningRestoreManagementAccess;

  /// No description provided for @svcTheAccountLinkedToTheTaskChanged.
  ///
  /// In zh, this message translates to:
  /// **'任务绑定的账号已变化，请先关闭自动同步再重新开启'**
  String get svcTheAccountLinkedToTheTaskChanged;

  /// No description provided for @svcQuickSyncCredentialsAreIncompleteEnterA.
  ///
  /// In zh, this message translates to:
  /// **'快速同步凭据不完整，请先输入二维码绑定机台身份'**
  String get svcQuickSyncCredentialsAreIncompleteEnterA;

  /// No description provided for @svcTooManyRequestsTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'操作过于频繁，请稍后重试'**
  String get svcTooManyRequestsTryAgainLater;

  /// No description provided for @svcCouldNotReadTheSongLibraryOf.
  ///
  /// In zh, this message translates to:
  /// **'目标数据源曲库读取失败，本次未继续同步'**
  String get svcCouldNotReadTheSongLibraryOf;

  /// No description provided for @svcScoreUploadFailedSomeBatchesMayHave.
  ///
  /// In zh, this message translates to:
  /// **'成绩上传失败，部分批次可能已提交；本次不自动重试'**
  String get svcScoreUploadFailedSomeBatchesMayHave;

  /// No description provided for @svcTheAWMCNETImportTokenIsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 的导入 Token 已失效，请在「自动同步」页面关闭后重新开启 AWMC NET 自动同步，以切换至免 Token 模式'**
  String get svcTheAWMCNETImportTokenIsInvalid;

  /// No description provided for @svcCouldNotReadCabinetScoresTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'机台成绩读取失败，请稍后重试'**
  String get svcCouldNotReadCabinetScoresTryAgain;

  /// No description provided for @svcTheUpstreamReturnedPagedScoresReadingStopped.
  ///
  /// In zh, this message translates to:
  /// **'本次只收到部分成绩，已停止读取。请稍后查看下一轮同步结果。'**
  String get svcTheUpstreamReturnedPagedScoresReadingStopped;

  /// No description provided for @svcNoValidScoresSupportedByTheTarget.
  ///
  /// In zh, this message translates to:
  /// **'未读取到目标数据源支持的有效成绩'**
  String get svcNoValidScoresSupportedByTheTarget;

  /// No description provided for @svcAServiceRestartInterruptedTheLastSync.
  ///
  /// In zh, this message translates to:
  /// **'服务重启中断了上次同步，将在下次定时时间继续'**
  String get svcAServiceRestartInterruptedTheLastSync;

  /// No description provided for @svcTheAutoSyncSettingChangedRefreshThe.
  ///
  /// In zh, this message translates to:
  /// **'自动同步设置已变化，请刷新状态'**
  String get svcTheAutoSyncSettingChangedRefreshThe;

  /// No description provided for @svcThisSyncTimedOutAndStoppedIt.
  ///
  /// In zh, this message translates to:
  /// **'本次同步处理超时，已停止并将在下次定时时间继续'**
  String get svcThisSyncTimedOutAndStoppedIt;

  /// No description provided for @svcAutoSyncCapacityIsFullTurnIt.
  ///
  /// In zh, this message translates to:
  /// **'当前自动同步容量已满，请稍后再开启'**
  String get svcAutoSyncCapacityIsFullTurnIt;

  /// No description provided for @svcTheUpstreamQuotaCannotBeConfirmedOr.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认还有多少次同步机会，或可用次数已用完。恢复后会自动继续，无需重新扫码。'**
  String get svcTheUpstreamQuotaCannotBeConfirmedOr;

  /// No description provided for @svcTheUpstreamServiceIsUnavailableTheTask.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取机台成绩。服务恢复后会自动继续，无需重新开启同步。'**
  String get svcTheUpstreamServiceIsUnavailableTheTask;

  /// No description provided for @svcThisMorningSProcessingWindowHasEnded.
  ///
  /// In zh, this message translates to:
  /// **'当天处理窗口已结束，将在下一轮继续'**
  String get svcThisMorningSProcessingWindowHasEnded;

  /// No description provided for @svcTheUploadResultIsUncertainTheNext.
  ///
  /// In zh, this message translates to:
  /// **'上传结果暂不确定，下一轮会先核对后处理'**
  String get svcTheUploadResultIsUncertainTheNext;

  /// No description provided for @svcTheAutoSyncServiceIsUnavailableTry.
  ///
  /// In zh, this message translates to:
  /// **'自动同步服务暂不可用，请稍后重试'**
  String get svcTheAutoSyncServiceIsUnavailableTry;

  /// No description provided for @svcSetUpTheSyncCredentialsForP0.
  ///
  /// In zh, this message translates to:
  /// **'请先在「自动同步」页面填写{p0}的个人 API 密钥'**
  String svcSetUpTheSyncCredentialsForP0(String p0);

  /// No description provided for @svcSetUpYourP0AccountFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先设置{p0}账号'**
  String svcSetUpYourP0AccountFirst(String p0);

  /// No description provided for @svcRefreshYourP0AccountDataBeforeUsing.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新{p0}账号的数据，再使用快速同步'**
  String svcRefreshYourP0AccountDataBeforeUsing(String p0);

  /// No description provided for @svcAWMCReportedSuccessWithoutAUserIdThe.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 返回成功但没有 userId，未缓存机台身份'**
  String get svcAWMCReportedSuccessWithoutAUserIdThe;

  /// No description provided for @svcQuickSyncIsInProgressPleaseWait.
  ///
  /// In zh, this message translates to:
  /// **'快速同步正在进行中，请稍候'**
  String get svcQuickSyncIsInProgressPleaseWait;

  /// No description provided for @svcUserCredentialsAreNotCachedEnterA.
  ///
  /// In zh, this message translates to:
  /// **'用户凭据未缓存，请先输入二维码绑定机台身份'**
  String get svcUserCredentialsAreNotCachedEnterA;

  /// No description provided for @svcUpdateTheSongLibraryBeforeUsingQuick.
  ///
  /// In zh, this message translates to:
  /// **'请先更新曲库，再使用快速同步'**
  String get svcUpdateTheSongLibraryBeforeUsingQuick;

  /// No description provided for @svcNoValidScoresMatchedTheLocalSong.
  ///
  /// In zh, this message translates to:
  /// **'有效成绩未匹配到本地曲库，未上传任何数据'**
  String get svcNoValidScoresMatchedTheLocalSong;

  /// No description provided for @svcTheAWMCGatewayIsUnavailableP0.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法连接 AWMC 成绩服务。{p0}'**
  String svcTheAWMCGatewayIsUnavailableP0(String p0);

  /// No description provided for @svcScorePagingWasAbnormalTheUpdateStopped.
  ///
  /// In zh, this message translates to:
  /// **'成绩分页异常，已终止更新'**
  String get svcScorePagingWasAbnormalTheUpdateStopped;

  /// No description provided for @svcTheServerDoesNotOfferQuickSync.
  ///
  /// In zh, this message translates to:
  /// **'服务端尚未开放快速同步接口，请更新服务端代理'**
  String get svcTheServerDoesNotOfferQuickSync;

  /// No description provided for @svcTheCurrentGatewayUpstreamCannotReadWithout.
  ///
  /// In zh, this message translates to:
  /// **'本次需要扫码才能读取机台成绩，请选择普通二维码同步。'**
  String get svcTheCurrentGatewayUpstreamCannotReadWithout;

  /// No description provided for @svcQuickReadFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'快速读取失败：{p0}'**
  String svcQuickReadFailedP0(String p0);

  /// No description provided for @svcTheAWMCGatewayReturnedAnInvalidScore.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法继续读取剩余的机台成绩，请稍后再试。'**
  String get svcTheAWMCGatewayReturnedAnInvalidScore;

  /// No description provided for @svcTheAWMCGatewayReturnedPagedResultsReading.
  ///
  /// In zh, this message translates to:
  /// **'只收到部分机台成绩，本次已停止读取，请稍后再试。'**
  String get svcTheAWMCGatewayReturnedPagedResultsReading;

  /// No description provided for @svcNoValidScoresWereReadNothingWas.
  ///
  /// In zh, this message translates to:
  /// **'没有读取到有效成绩，未上传任何数据'**
  String get svcNoValidScoresWereReadNothingWas;

  /// No description provided for @svcCouldNotReadTheP0SongLibrary.
  ///
  /// In zh, this message translates to:
  /// **'{p0}曲库读取失败，未上传成绩'**
  String svcCouldNotReadTheP0SongLibrary(String p0);

  /// No description provided for @svcTheP0SongLibraryIsEmptyNo.
  ///
  /// In zh, this message translates to:
  /// **'{p0}曲库为空，未上传成绩'**
  String svcTheP0SongLibraryIsEmptyNo(String p0);

  /// No description provided for @svcCouldNotReadExistingP0ScoresSo.
  ///
  /// In zh, this message translates to:
  /// **'{p0}现有成绩读取失败，未进行快速同步，请先检查该源的账号状态'**
  String svcCouldNotReadExistingP0ScoresSo(String p0);

  /// No description provided for @svcP0ReturnedScoresInAnInvalidFormat.
  ///
  /// In zh, this message translates to:
  /// **'{p0}返回的成绩格式无效，未进行快速同步'**
  String svcP0ReturnedScoresInAnInvalidFormat(String p0);

  /// No description provided for @svcP0ScoresAreMissingChartOrCombo.
  ///
  /// In zh, this message translates to:
  /// **'{p0}成绩缺少谱面或连击同步字段，未进行快速同步'**
  String svcP0ScoresAreMissingChartOrCombo(String p0);

  /// No description provided for @svcUploadToP0FailedHTTPP1Remaining.
  ///
  /// In zh, this message translates to:
  /// **'{p0}上传未成功（HTTP {p1}），已停止后续批次；已提交批次可能已生效'**
  String svcUploadToP0FailedHTTPP1Remaining(String p0, String p1);

  /// No description provided for @svcThereAreNoFavoriteFoldersToExport.
  ///
  /// In zh, this message translates to:
  /// **'没有可导出的收藏夹'**
  String get svcThereAreNoFavoriteFoldersToExport;

  /// No description provided for @svcChooseAChiffonMaiFavoritesFile.
  ///
  /// In zh, this message translates to:
  /// **'选择 ChiffonMai 收藏夹文件'**
  String get svcChooseAChiffonMaiFavoritesFile;

  /// No description provided for @svcCouldNotReadTheSelectedFile.
  ///
  /// In zh, this message translates to:
  /// **'无法读取所选文件'**
  String get svcCouldNotReadTheSelectedFile;

  /// No description provided for @svcFileNotFoundP0.
  ///
  /// In zh, this message translates to:
  /// **'文件不存在：{p0}'**
  String svcFileNotFoundP0(String p0);

  /// No description provided for @svcTheFavoritesFileIsTooLargeLimit.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹文件过大（上限 {p0} MB）'**
  String svcTheFavoritesFileIsTooLargeLimit(String p0);

  /// No description provided for @svcThisFileIsNotInTheChiffonMai.
  ///
  /// In zh, this message translates to:
  /// **'这个文件不是 ChiffonMai 收藏夹格式。\n（旧版导出的 .txt 纯文本清单不含歌曲 ID，无法还原成收藏夹，请重新导出一次）'**
  String get svcThisFileIsNotInTheChiffonMai;

  /// No description provided for @svcTheFileIsNotValidJSONAnd.
  ///
  /// In zh, this message translates to:
  /// **'文件内容不是合法的 JSON，可能已损坏'**
  String get svcTheFileIsNotValidJSONAnd;

  /// No description provided for @svcTheFileFormatTagIsP0Not.
  ///
  /// In zh, this message translates to:
  /// **'文件格式标识为 \"{p0}\"，不是 ChiffonMai 收藏夹文件'**
  String svcTheFileFormatTagIsP0Not(String p0);

  /// No description provided for @svcTheFileContentCouldNotBeRecognized.
  ///
  /// In zh, this message translates to:
  /// **'文件内容无法识别'**
  String get svcTheFileContentCouldNotBeRecognized;

  /// No description provided for @svcTheFileHasNoFavoritesData.
  ///
  /// In zh, this message translates to:
  /// **'文件里没有任何收藏夹数据'**
  String get svcTheFileHasNoFavoritesData;

  /// No description provided for @svcTheFileIsMissingTheFoldersField.
  ///
  /// In zh, this message translates to:
  /// **'文件缺少 folders 字段'**
  String get svcTheFileIsMissingTheFoldersField;

  /// No description provided for @svcTheFileIsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'文件是空的'**
  String get svcTheFileIsEmpty;

  /// No description provided for @svcTheBackupExceedsThe50MBLimit.
  ///
  /// In zh, this message translates to:
  /// **'备份超过 50 MB 上限，请精简自定义谱面归档后重试'**
  String get svcTheBackupExceedsThe50MBLimit;

  /// No description provided for @svcTheBackupFileIsTooLargeLimit.
  ///
  /// In zh, this message translates to:
  /// **'备份文件过大（上限 {p0} MB）'**
  String svcTheBackupFileIsTooLargeLimit(String p0);

  /// No description provided for @svcInvalidBackupFileMissingTheDataField.
  ///
  /// In zh, this message translates to:
  /// **'无效的备份文件：缺少 data 字段'**
  String get svcInvalidBackupFileMissingTheDataField;

  /// No description provided for @svcInvalidBackupFileMissingTheVersionField.
  ///
  /// In zh, this message translates to:
  /// **'无效的备份文件：缺少 version 字段'**
  String get svcInvalidBackupFileMissingTheVersionField;

  /// No description provided for @svcUnsupportedBackupVersionOrAppFormat.
  ///
  /// In zh, this message translates to:
  /// **'不支持的备份版本或应用格式'**
  String get svcUnsupportedBackupVersionOrAppFormat;

  /// No description provided for @svcTheBackupFileIsEmptyThereIs.
  ///
  /// In zh, this message translates to:
  /// **'备份文件为空，无数据可恢复'**
  String get svcTheBackupFileIsEmptyThereIs;

  /// No description provided for @svcADataRestoreIsAlreadyInProgress.
  ///
  /// In zh, this message translates to:
  /// **'已有数据恢复正在进行'**
  String get svcADataRestoreIsAlreadyInProgress;

  /// No description provided for @svcSecureCredentialsHaveNotFinishedMigratingTry.
  ///
  /// In zh, this message translates to:
  /// **'安全凭据尚未完成迁移，请稍后重试恢复'**
  String get svcSecureCredentialsHaveNotFinishedMigratingTry;

  /// No description provided for @svcCouldNotClearTheOldSettings.
  ///
  /// In zh, this message translates to:
  /// **'清空旧设置失败'**
  String get svcCouldNotClearTheOldSettings;

  /// No description provided for @svcCouldNotWriteTheBackupSettingP0.
  ///
  /// In zh, this message translates to:
  /// **'写入备份设置失败：{p0}'**
  String svcCouldNotWriteTheBackupSettingP0(String p0);

  /// No description provided for @svcTheBackupHasNoUserSettingsTo.
  ///
  /// In zh, this message translates to:
  /// **'备份没有可恢复的用户设置，已保留当前数据'**
  String get svcTheBackupHasNoUserSettingsTo;

  /// No description provided for @svcSignInAndLinkYourDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'请先登录并绑定水鱼 QQ'**
  String get svcSignInAndLinkYourDivingFish;

  /// No description provided for @svcTheCurrentDivingFishUserHasNo.
  ///
  /// In zh, this message translates to:
  /// **'当前水鱼用户无游玩数据，请先刷新数据'**
  String get svcTheCurrentDivingFishUserHasNo;

  /// No description provided for @svcNoPlayDataWasFoundForThis.
  ///
  /// In zh, this message translates to:
  /// **'未找到该好友的游玩数据，请检查 QQ 号是否正确'**
  String get svcNoPlayDataWasFoundForThis;

  /// No description provided for @svcAddYourAWMCNETQQNumberIn.
  ///
  /// In zh, this message translates to:
  /// **'请先在「绑定与授权管理」里通过 AWMC 论坛授权绑定账号'**
  String get svcAddYourAWMCNETQQNumberIn;

  /// No description provided for @svcSignInToYourLXNSAccountFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先登录落雪账号'**
  String get svcSignInToYourLXNSAccountFirst;

  /// No description provided for @svcCouldNotReadYourLXNSScoresTry.
  ///
  /// In zh, this message translates to:
  /// **'读取你的落雪成绩失败，请稍后重试'**
  String get svcCouldNotReadYourLXNSScoresTry;

  /// No description provided for @svcTheSongLibraryHasNotLoadedYet.
  ///
  /// In zh, this message translates to:
  /// **'曲库还没有加载好，请稍后重试'**
  String get svcTheSongLibraryHasNotLoadedYet;

  /// No description provided for @svcTheFriendCodeMustContainOnlyDigits.
  ///
  /// In zh, this message translates to:
  /// **'好友码只能是数字，请检查后重试'**
  String get svcTheFriendCodeMustContainOnlyDigits;

  /// No description provided for @svcCouldNotLookUpTheFriendS.
  ///
  /// In zh, this message translates to:
  /// **'查询好友成绩失败（HTTP {p0}）'**
  String svcCouldNotLookUpTheFriendS(String p0);

  /// No description provided for @svcNoLXNSScoresForThisFriendThey.
  ///
  /// In zh, this message translates to:
  /// **'没有这位好友的落雪成绩，好友需要在 ChiffonMai 参与排行榜并刷新过数据'**
  String get svcNoLXNSScoresForThisFriendThey;

  /// No description provided for @svcChooseAtLeastOneResultScreenImage.
  ///
  /// In zh, this message translates to:
  /// **'请先选择至少一张结算画面图片'**
  String get svcChooseAtLeastOneResultScreenImage;

  /// No description provided for @svcUpToP0ImagesCanBeRecognized.
  ///
  /// In zh, this message translates to:
  /// **'一次最多识别 {p0} 张，当前选了 {p1} 张'**
  String svcUpToP0ImagesCanBeRecognized(String p0, String p1);

  /// No description provided for @svcP0ExceedsThe8MiBLimitP1.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 超过 8 MiB 上限（{p1} MiB）'**
  String svcP0ExceedsThe8MiBLimitP1(String p0, String p1);

  /// No description provided for @svcNotSignedInToMaimaiScoreHub2.
  ///
  /// In zh, this message translates to:
  /// **'未登录 maimai Score Hub，无法使用该识别服务'**
  String get svcNotSignedInToMaimaiScoreHub2;

  /// No description provided for @svcNoImagesOrTooManyImagesP0.
  ///
  /// In zh, this message translates to:
  /// **'图片为空或数量超限{p0}'**
  String svcNoImagesOrTooManyImagesP0(String p0);

  /// No description provided for @svcYourSignInHasExpiredSignIn.
  ///
  /// In zh, this message translates to:
  /// **'登录状态已失效，请重新登录 maimai Score Hub'**
  String get svcYourSignInHasExpiredSignIn;

  /// No description provided for @svcAnImageExceedsThe8MiBLimit.
  ///
  /// In zh, this message translates to:
  /// **'有图片超过 8 MiB 上限'**
  String get svcAnImageExceedsThe8MiBLimit;

  /// No description provided for @svcUnsupportedImageFormatOnlyJPEGPNGWebP.
  ///
  /// In zh, this message translates to:
  /// **'图片格式不支持（仅支持 JPEG / PNG / WebP）'**
  String get svcUnsupportedImageFormatOnlyJPEGPNGWebP;

  /// No description provided for @svcTheOCRServiceReturnedAResultThat.
  ///
  /// In zh, this message translates to:
  /// **'OCR 服务返回了无法解析的结果'**
  String get svcTheOCRServiceReturnedAResultThat;

  /// No description provided for @svcTheOCRServiceIsUnavailableTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'OCR 服务暂时不可用，请稍后再试'**
  String get svcTheOCRServiceIsUnavailableTryAgain;

  /// No description provided for @svcOCRRecognitionTimedOutTryAgainLater.
  ///
  /// In zh, this message translates to:
  /// **'OCR 识别超时，请稍后再试'**
  String get svcOCRRecognitionTimedOutTryAgainLater;

  /// No description provided for @svcRecognitionFailedHTTPP0P1.
  ///
  /// In zh, this message translates to:
  /// **'识别失败（HTTP {p0}）{p1}'**
  String svcRecognitionFailedHTTPP0P1(String p0, String p1);

  /// No description provided for @svcAccountDataIsUpdatingTryAgainWhen.
  ///
  /// In zh, this message translates to:
  /// **'账号数据正在更新，请完成后重试'**
  String get svcAccountDataIsUpdatingTryAgainWhen;

  /// No description provided for @svcCouldNotSaveAccountRecoveryInformation.
  ///
  /// In zh, this message translates to:
  /// **'无法保存账号恢复信息'**
  String get svcCouldNotSaveAccountRecoveryInformation;

  /// No description provided for @svcTheAccountChangedSoTheDataRefresh.
  ///
  /// In zh, this message translates to:
  /// **'账号已切换，已跳过本次同步后的数据刷新'**
  String get svcTheAccountChangedSoTheDataRefresh;

  /// No description provided for @svcTheReturnedDataBelongsToAnotherAccount.
  ///
  /// In zh, this message translates to:
  /// **'返回的数据属于其他账号，已取消本次自动刷新'**
  String get svcTheReturnedDataBelongsToAnotherAccount;

  /// No description provided for @svcCouldNotRollBackTheAccountArchive.
  ///
  /// In zh, this message translates to:
  /// **'账号存档回滚失败'**
  String get svcCouldNotRollBackTheAccountArchive;

  /// No description provided for @svcCouldNotIdentifyTheAccountToRestore.
  ///
  /// In zh, this message translates to:
  /// **'无法识别待恢复的账号'**
  String get svcCouldNotIdentifyTheAccountToRestore;

  /// No description provided for @svcCouldNotSaveHistoryMigrationInformation.
  ///
  /// In zh, this message translates to:
  /// **'无法保存历史迁移信息'**
  String get svcCouldNotSaveHistoryMigrationInformation;

  /// No description provided for @svcUserFilesExceedTheBackupSizeLimit.
  ///
  /// In zh, this message translates to:
  /// **'用户文件超过备份容量上限，请先精简自定义谱面归档后重试'**
  String get svcUserFilesExceedTheBackupSizeLimit;

  /// No description provided for @svcTheUserFilesInTheBackupHave.
  ///
  /// In zh, this message translates to:
  /// **'备份的用户文件格式无效'**
  String get svcTheUserFilesInTheBackupHave;

  /// No description provided for @svcInvalidUserFileEntry.
  ///
  /// In zh, this message translates to:
  /// **'用户文件条目无效'**
  String get svcInvalidUserFileEntry;

  /// No description provided for @svcInvalidUserFilePath.
  ///
  /// In zh, this message translates to:
  /// **'用户文件路径无效'**
  String get svcInvalidUserFilePath;

  /// No description provided for @svcInvalidUserFileContent.
  ///
  /// In zh, this message translates to:
  /// **'用户文件内容无效'**
  String get svcInvalidUserFileContent;

  /// No description provided for @svcUserFilesExceedTheBackupSizeLimit2.
  ///
  /// In zh, this message translates to:
  /// **'用户文件超过备份容量上限'**
  String get svcUserFilesExceedTheBackupSizeLimit2;

  /// No description provided for @svcTheUserFileFolderCannotBeA.
  ///
  /// In zh, this message translates to:
  /// **'用户文件目录不能是符号链接'**
  String get svcTheUserFileFolderCannotBeA;

  /// No description provided for @svcUserFilesCannotBeSymbolicLinks.
  ///
  /// In zh, this message translates to:
  /// **'用户文件不能是符号链接'**
  String get svcUserFilesCannotBeSymbolicLinks;

  /// No description provided for @svcCouldNotWriteTheAccountArchive.
  ///
  /// In zh, this message translates to:
  /// **'账号存档写入失败'**
  String get svcCouldNotWriteTheAccountArchive;

  /// No description provided for @svcTheAccountArchiveHasAnInvalidFormat.
  ///
  /// In zh, this message translates to:
  /// **'账号存档格式无效'**
  String get svcTheAccountArchiveHasAnInvalidFormat;

  /// No description provided for @svcCouldNotRestoreTheAccountArchive.
  ///
  /// In zh, this message translates to:
  /// **'账号存档恢复失败'**
  String get svcCouldNotRestoreTheAccountArchive;

  /// No description provided for @svcRefreshTheTargetP0AccountSData.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新{p0}目标账号的数据，以保留该账号的连击与同步标记'**
  String svcRefreshTheTargetP0AccountSData(String p0);

  /// No description provided for @svcTheP0ScoreCacheIsInvalidRefresh.
  ///
  /// In zh, this message translates to:
  /// **'{p0}成绩缓存无效，请先刷新数据'**
  String svcTheP0ScoreCacheIsInvalidRefresh(String p0);

  /// No description provided for @svcLoadedP0FromTheLocalCache.
  ///
  /// In zh, this message translates to:
  /// **'已从本地缓存读取{p0}'**
  String svcLoadedP0FromTheLocalCache(String p0);

  /// No description provided for @svcAudio.
  ///
  /// In zh, this message translates to:
  /// **'音频'**
  String get svcAudio;

  /// No description provided for @svcAudioFile.
  ///
  /// In zh, this message translates to:
  /// **'音频文件'**
  String get svcAudioFile;

  /// No description provided for @svcDownloadingP0.
  ///
  /// In zh, this message translates to:
  /// **'正在下载{p0}…'**
  String svcDownloadingP0(String p0);

  /// No description provided for @svcTheResponseIsNotAMediaFile.
  ///
  /// In zh, this message translates to:
  /// **'响应不是媒体文件'**
  String get svcTheResponseIsNotAMediaFile;

  /// No description provided for @svcTheMediaFileIsIncompleteOrHas.
  ///
  /// In zh, this message translates to:
  /// **'媒体文件不完整或格式无效'**
  String get svcTheMediaFileIsIncompleteOrHas;

  /// No description provided for @svcFileCached.
  ///
  /// In zh, this message translates to:
  /// **'文件已缓存'**
  String get svcFileCached;

  /// No description provided for @svcMediaDownloadFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'媒体下载失败：{p0}'**
  String svcMediaDownloadFailedP0(String p0);

  /// No description provided for @svcP0AddedP1UpdatedP2SkippedP3.
  ///
  /// In zh, this message translates to:
  /// **'新增 {p0} 条 · 更新 {p1} 条 · 跳过 {p2} 条（机台共 {p3} 条）'**
  String svcP0AddedP1UpdatedP2SkippedP3(
      String p0, String p1, String p2, String p3);

  /// No description provided for @svcTheAWMCNETScoreImportTokenHas.
  ///
  /// In zh, this message translates to:
  /// **'还没有设置 AWMC NET 成绩导入 Token'**
  String get svcTheAWMCNETScoreImportTokenHas;

  /// No description provided for @svcPasteOrScanTheCabinetSignIn.
  ///
  /// In zh, this message translates to:
  /// **'请先粘贴或扫描机台登入二维码'**
  String get svcPasteOrScanTheCabinetSignIn;

  /// No description provided for @svcRefusedARequestToANonAWMC.
  ///
  /// In zh, this message translates to:
  /// **'拒绝请求非 AWMC NET 地址：{p0}'**
  String svcRefusedARequestToANonAWMC(String p0);

  /// No description provided for @svcImportTimedOutAfterP0SecondsLarge.
  ///
  /// In zh, this message translates to:
  /// **'导入超时（已等待 {p0} 秒）。机台数据量大时会更久，请稍后重试'**
  String svcImportTimedOutAfterP0SecondsLarge(String p0);

  /// No description provided for @svcCouldNotConnectToAWMCNETP0.
  ///
  /// In zh, this message translates to:
  /// **'连接 AWMC NET 失败：{p0}'**
  String svcCouldNotConnectToAWMCNETP0(String p0);

  /// No description provided for @svcAWMCNETReturnedUnrecognizedData.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回了无法识别的数据'**
  String get svcAWMCNETReturnedUnrecognizedData;

  /// No description provided for @svcCouldNotParseTheAWMCNETResponse.
  ///
  /// In zh, this message translates to:
  /// **'解析 AWMC NET 返回失败：{p0}'**
  String svcCouldNotParseTheAWMCNETResponse(String p0);

  /// No description provided for @svcTheAWMCNETImportTokenIsInvalid2.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 导入 Token 无效，请到 net.wmc.pub 设置页最底部重新生成'**
  String get svcTheAWMCNETImportTokenIsInvalid2;

  /// No description provided for @svcTheAWMCNETImportTokenIsMissing.
  ///
  /// In zh, this message translates to:
  /// **'缺少 AWMC NET 导入 Token'**
  String get svcTheAWMCNETImportTokenIsMissing;

  /// No description provided for @svcTheCabinetQRCodeIsInvalidOr.
  ///
  /// In zh, this message translates to:
  /// **'机台二维码无效或已过期，请重新在公众号/机台获取后重试'**
  String get svcTheCabinetQRCodeIsInvalidOr;

  /// No description provided for @svcAWMCNETRejectedTheRequestP0.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 拒绝了请求：{p0}'**
  String svcAWMCNETRejectedTheRequestP0(String p0);

  /// No description provided for @svcInvalidParameters.
  ///
  /// In zh, this message translates to:
  /// **'参数不合法'**
  String get svcInvalidParameters;

  /// No description provided for @svcTooManyAWMCNETRequestsTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法继续查询 AWMC 成绩。\n{p0}'**
  String svcTooManyAWMCNETRequestsTryAgain(String p0);

  /// No description provided for @svcAWMCNETChimeUserReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'机台成绩读取失败：Chime 获取用户失败（业务码 3002，HTTP {p0}）。请使用新二维码重试；若仍失败，请稍后再试，或使用已绑定机台身份的快速同步。'**
  String svcAWMCNETChimeUserReadFailed(String p0);

  /// No description provided for @svcAWMCNETServerErrorHTTPP0Try.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 服务端异常（HTTP {p0}），请稍后重试'**
  String svcAWMCNETServerErrorHTTPP0Try(String p0);

  /// No description provided for @svcAWMCNETReturnedHTTPP0.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回 HTTP {p0}'**
  String svcAWMCNETReturnedHTTPP0(String p0);

  /// No description provided for @svcNoDivingFishImportTokenYetSign.
  ///
  /// In zh, this message translates to:
  /// **'尚未保存水鱼 Import-Token，请从水鱼网页「编辑个人资料」复制并在个人密钥处保存'**
  String get svcNoDivingFishImportTokenYetSign;

  /// No description provided for @svcCouldNotConnectToDivingFishP0.
  ///
  /// In zh, this message translates to:
  /// **'无法连接水鱼查分器：{p0}'**
  String svcCouldNotConnectToDivingFishP0(String p0);

  /// No description provided for @svcTheImportTokenIsWrongOrThe.
  ///
  /// In zh, this message translates to:
  /// **'导入 Token 有误或请求格式不对'**
  String get svcTheImportTokenIsWrongOrThe;

  /// No description provided for @svcYourSignInIsInvalidSignIn.
  ///
  /// In zh, this message translates to:
  /// **'登录状态无效，请重新登录水鱼'**
  String get svcYourSignInIsInvalidSignIn;

  /// No description provided for @svcSyncFailedHTTPP0P1.
  ///
  /// In zh, this message translates to:
  /// **'同步失败（HTTP {p0}）{p1}'**
  String svcSyncFailedHTTPP0P1(String p0, String p1);

  /// No description provided for @svcDivingFishDidNotAcceptThisScore.
  ///
  /// In zh, this message translates to:
  /// **'水鱼没有接受这条成绩（歌曲没匹配上，或难度索引对该歌曲不存在），请检查曲名和难度'**
  String get svcDivingFishDidNotAcceptThisScore;

  /// No description provided for @svcUTAGEChartsCannotBeSyncedLXNSDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'宴会场谱面不支持同步：落雪的难度索引体系与宴会场不通用'**
  String get svcUTAGEChartsCannotBeSyncedLXNSDifficulty;

  /// No description provided for @svcDifficultyIndexP0IsOutsideTheLXNS.
  ///
  /// In zh, this message translates to:
  /// **'难度索引 {p0} 超出落雪值域（0-4）'**
  String svcDifficultyIndexP0IsOutsideTheLXNS(String p0);

  /// No description provided for @svcYourLXNSAccountIsNotAuthorizedComplete.
  ///
  /// In zh, this message translates to:
  /// **'落雪账号未认证：请在「我的 → 账号与授权 → 绑定与授权管理」完成落雪一键 OAuth 授权，或在自动同步处保存个人 API 密钥'**
  String get svcYourLXNSAccountIsNotAuthorizedComplete;

  /// No description provided for @svcCouldNotConnectToLXNSP0.
  ///
  /// In zh, this message translates to:
  /// **'无法连接落雪咖啡屋：{p0}'**
  String svcCouldNotConnectToLXNSP0(String p0);

  /// No description provided for @svcLXNSAuthorizationExpiredOrTheKeyIs.
  ///
  /// In zh, this message translates to:
  /// **'落雪授权已失效或密钥无效，请重新授权或粘贴密钥'**
  String get svcLXNSAuthorizationExpiredOrTheKeyIs;

  /// No description provided for @svcLXNSRejectedThisWriteInsufficientPermissions.
  ///
  /// In zh, this message translates to:
  /// **'落雪拒绝了这次写入（权限不足）'**
  String get svcLXNSRejectedThisWriteInsufficientPermissions;

  /// No description provided for @svcLXNSReturnedAnUnexpectedFormatDataIs.
  ///
  /// In zh, this message translates to:
  /// **'落雪返回格式异常：data 为空'**
  String get svcLXNSReturnedAnUnexpectedFormatDataIs;

  /// No description provided for @svcLXNSReturnedAnUnexpectedFormatData0.
  ///
  /// In zh, this message translates to:
  /// **'落雪返回格式异常：data[0] 不是对象'**
  String get svcLXNSReturnedAnUnexpectedFormatData0;

  /// No description provided for @svcThisUserHasNotAuthorizedTheApp.
  ///
  /// In zh, this message translates to:
  /// **'该用户尚未授权本应用，请先完成绑定后再试'**
  String get svcThisUserHasNotAuthorizedTheApp;

  /// No description provided for @svcAuthenticationFailedTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'鉴权失败，请重试'**
  String get svcAuthenticationFailedTryAgain;

  /// No description provided for @svcNoPermissionToAccessThisUserS.
  ///
  /// In zh, this message translates to:
  /// **'无权限访问该用户数据'**
  String get svcNoPermissionToAccessThisUserS;

  /// No description provided for @svcTodaySQueryLimitHasBeenReached.
  ///
  /// In zh, this message translates to:
  /// **'今日查询次数已达上限，请稍后再试'**
  String get svcTodaySQueryLimitHasBeenReached;

  /// No description provided for @svcRequestFailedStatusCodeP0.
  ///
  /// In zh, this message translates to:
  /// **'请求失败（状态码 {p0}）'**
  String svcRequestFailedStatusCodeP0(String p0);

  /// No description provided for @svcConnectionCancelled.
  ///
  /// In zh, this message translates to:
  /// **'连接已取消'**
  String get svcConnectionCancelled;

  /// No description provided for @svcDisconnectedReconnectAndTryAgain.
  ///
  /// In zh, this message translates to:
  /// **'连接已断开，请重新连接后重试'**
  String get svcDisconnectedReconnectAndTryAgain;

  /// No description provided for @svcDisconnectedTheCoverReadyStatusWasNot.
  ///
  /// In zh, this message translates to:
  /// **'连接已断开，曲绘准备状态未发送'**
  String get svcDisconnectedTheCoverReadyStatusWasNot;

  /// No description provided for @svcDisconnectedThisGuessWasNotSubmittedReconnect.
  ///
  /// In zh, this message translates to:
  /// **'连接已断开，本次猜测未提交，请连接后重试'**
  String get svcDisconnectedThisGuessWasNotSubmittedReconnect;

  /// No description provided for @svcDisconnectedReconnectBeforeLeavingTheRoom.
  ///
  /// In zh, this message translates to:
  /// **'连接已断开，请重新连接后再退出房间'**
  String get svcDisconnectedReconnectBeforeLeavingTheRoom;

  /// No description provided for @svcEnterAQQNumber.
  ///
  /// In zh, this message translates to:
  /// **'请输入 QQ 号'**
  String get svcEnterAQQNumber;

  /// No description provided for @svcAWMCNETQueryTimedOutP0S.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 查询超时（{p0} 秒），请检查网络后重试'**
  String svcAWMCNETQueryTimedOutP0S(String p0);

  /// No description provided for @svcAWMCNETConnectionFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 连接失败：{p0}'**
  String svcAWMCNETConnectionFailedP0(String p0);

  /// No description provided for @svcAWMCNETReturnedDataThatCouldNot.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回了无法解析的数据：{p0}'**
  String svcAWMCNETReturnedDataThatCouldNot(String p0);

  /// No description provided for @svcAWMCNETReturnedAnUnrecognizedDataStructure.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回的数据结构无法识别（缺少 records）'**
  String get svcAWMCNETReturnedAnUnrecognizedDataStructure;

  /// No description provided for @svcAWMCNETHasNoDataForQQ.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 上没有 QQ {p0} 的数据。\n请确认该 QQ 已在 net.wmc.pub 绑定并上传过成绩。'**
  String svcAWMCNETHasNoDataForQQ(String p0);

  /// No description provided for @svcTheAWMCNETDeveloperKeyIsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 开发者密钥无效或已失效（HTTP {p0}）'**
  String svcTheAWMCNETDeveloperKeyIsInvalid(String p0);

  /// No description provided for @svcAWMCNETReturnedAnUnknownStatusHTTP.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回未知状态：HTTP {p0}{p1}'**
  String svcAWMCNETReturnedAnUnknownStatusHTTP(String p0, String p1);

  /// No description provided for @svcInvalidQQNumber512DigitsExpected.
  ///
  /// In zh, this message translates to:
  /// **'QQ 号格式不对（应为 5–12 位数字）：{p0}'**
  String svcInvalidQQNumber512DigitsExpected(String p0);

  /// No description provided for @svcAWMCNETHasNoDataForQQ2.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 没有 QQ {p0} 的数据（请确认该 QQ 已在 net.wmc.pub 绑定并上传过成绩）'**
  String svcAWMCNETHasNoDataForQQ2(String p0);

  /// No description provided for @svcAWMCNETRejectedTheRequestDaysIs.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 拒绝了请求：days 参数超出范围（1~365）'**
  String get svcAWMCNETRejectedTheRequestDaysIs;

  /// No description provided for @svcAWMCNETReturnedJSONThatCouldNot.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回了无法解析的 JSON：{p0}'**
  String svcAWMCNETReturnedJSONThatCouldNot(String p0);

  /// No description provided for @svcTheAWMCNETResponseHasNoPoints.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 返回结构里没有 points 数组'**
  String get svcTheAWMCNETResponseHasNoPoints;

  /// No description provided for @svcP0MsOfflineMode.
  ///
  /// In zh, this message translates to:
  /// **'{p0}ms（离线模式）'**
  String svcP0MsOfflineMode(String p0);

  /// No description provided for @svcLoadingTheSongAliasDatabase.
  ///
  /// In zh, this message translates to:
  /// **'正在加载歌曲别名数据库...'**
  String get svcLoadingTheSongAliasDatabase;

  /// No description provided for @svcInitializingTheMaidataManager.
  ///
  /// In zh, this message translates to:
  /// **'正在初始化Maidata管理器...'**
  String get svcInitializingTheMaidataManager;

  /// No description provided for @svcFetchingAllMaidataTheFirstLoadMay.
  ///
  /// In zh, this message translates to:
  /// **'正在获取全量Maidata数据...\n（首次加载可能较慢，请耐心等待）'**
  String get svcFetchingAllMaidataTheFirstLoadMay;

  /// No description provided for @svcLoadingMaidataFromCache.
  ///
  /// In zh, this message translates to:
  /// **'从缓存加载Maidata数据...'**
  String get svcLoadingMaidataFromCache;

  /// No description provided for @svcSyncingSongInfoAndDifficultyData.
  ///
  /// In zh, this message translates to:
  /// **'正在同步歌曲信息与难度数据...'**
  String get svcSyncingSongInfoAndDifficultyData;

  /// No description provided for @svcLoadingCollectiblesTagsSongsKnowledgeBaseAnd.
  ///
  /// In zh, this message translates to:
  /// **'正在加载收藏品、标签、歌曲、知识库等数据...'**
  String get svcLoadingCollectiblesTagsSongsKnowledgeBaseAnd;

  /// No description provided for @svcBuildingSongMappings.
  ///
  /// In zh, this message translates to:
  /// **'正在建立歌曲关联映射...'**
  String get svcBuildingSongMappings;

  /// No description provided for @svcTheExportCanvasIsNotReady.
  ///
  /// In zh, this message translates to:
  /// **'导出画布未就绪'**
  String get svcTheExportCanvasIsNotReady;

  /// No description provided for @svcDiscoveringBaseMaidata.
  ///
  /// In zh, this message translates to:
  /// **'正在发现基础量 maidata…'**
  String get svcDiscoveringBaseMaidata;

  /// No description provided for @svcFetchingMaidataP0P1.
  ///
  /// In zh, this message translates to:
  /// **'正在拉取 maidata：{p0}/{p1}'**
  String svcFetchingMaidataP0P1(String p0, String p1);

  /// No description provided for @svcFoundP0MaidataFiles.
  ///
  /// In zh, this message translates to:
  /// **'已发现 {p0} 份 maidata'**
  String svcFoundP0MaidataFiles(String p0);

  /// No description provided for @svcTheLogWasExportedAutomaticallyYouCan.
  ///
  /// In zh, this message translates to:
  /// **'日志已自动导出，可以发给开发者排查'**
  String get svcTheLogWasExportedAutomaticallyYouCan;

  /// No description provided for @svcLogExportFailedYouCanExportIt.
  ///
  /// In zh, this message translates to:
  /// **'日志导出失败，可在「打印日志」手动导出'**
  String get svcLogExportFailedYouCanExportIt;

  /// No description provided for @svcTheGatewayCouldNotReachItsOrigin.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法从 AWMC 获取结果，请稍后查看。'**
  String get svcTheGatewayCouldNotReachItsOrigin;

  /// No description provided for @svcRequestFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'请求失败：{p0}'**
  String svcRequestFailedP0(String p0);

  /// No description provided for @svcSuccess.
  ///
  /// In zh, this message translates to:
  /// **'成功'**
  String get svcSuccess;

  /// No description provided for @svcTheServerHasNoAWMCDeveloperKey.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 成绩服务尚未配置完成，请反馈给开发者。无需更改手机设置。'**
  String get svcTheServerHasNoAWMCDeveloperKey;

  /// No description provided for @svcHTTP401TokenMissingOrInvalid.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 暂时无法验证本次请求，请稍后再试。'**
  String get svcHTTP401TokenMissingOrInvalid;

  /// No description provided for @svcHTTP403InsufficientBalanceRedeemTokensIn.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 暂时无法处理这次请求，请稍后再试。'**
  String get svcHTTP403InsufficientBalanceRedeemTokensIn;

  /// No description provided for @svcHTTPP0TheGatewayOrUpstreamFailed.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法从 AWMC 获取结果（{p0}）'**
  String svcHTTPP0TheGatewayOrUpstreamFailed(String p0);

  /// No description provided for @svcCouldNotReadTheRefreshSettingsRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新配置读取失败，请手动刷新数据'**
  String get svcCouldNotReadTheRefreshSettingsRefresh;

  /// No description provided for @svcTheRefreshSourceDiffersFromTheSync.
  ///
  /// In zh, this message translates to:
  /// **'刷新来源与同步目标不同，已跳过自动刷新'**
  String get svcTheRefreshSourceDiffersFromTheSync;

  /// No description provided for @svcTheRefreshAccountDiffersFromTheSync.
  ///
  /// In zh, this message translates to:
  /// **'刷新账号与同步目标不同，已跳过自动刷新'**
  String get svcTheRefreshAccountDiffersFromTheSync;

  /// No description provided for @svcTheAccountOrSyncCredentialsChangedAutomatic.
  ///
  /// In zh, this message translates to:
  /// **'账号或同步凭据已变化，已跳过自动刷新'**
  String get svcTheAccountOrSyncCredentialsChangedAutomatic;

  /// No description provided for @svcCouldNotLoadTheGateListRight.
  ///
  /// In zh, this message translates to:
  /// **'门列表暂时无法读取'**
  String get svcCouldNotLoadTheGateListRight;

  /// No description provided for @svcCouldNotLoadTheGuideRightNow.
  ///
  /// In zh, this message translates to:
  /// **'攻略暂时无法读取'**
  String get svcCouldNotLoadTheGuideRightNow;

  /// No description provided for @svcTheGuideDataDoesNotMatch.
  ///
  /// In zh, this message translates to:
  /// **'攻略数据不匹配'**
  String get svcTheGuideDataDoesNotMatch;

  /// No description provided for @svcReadAndAcceptTheUserAgreementAnd.
  ///
  /// In zh, this message translates to:
  /// **'请先阅读并同意用户协议和隐私政策'**
  String get svcReadAndAcceptTheUserAgreementAnd;

  /// No description provided for @svcCouldNotSaveTheOnboardingConfirmationTry.
  ///
  /// In zh, this message translates to:
  /// **'无法保存引导确认记录，请重试'**
  String get svcCouldNotSaveTheOnboardingConfirmationTry;

  /// No description provided for @svcCreatingTheRoomTimedOutCheckYour.
  ///
  /// In zh, this message translates to:
  /// **'创建房间超时，请检查连接后重试'**
  String get svcCreatingTheRoomTimedOutCheckYour;

  /// No description provided for @svcJoiningTheRoomTimedOutCheckThe.
  ///
  /// In zh, this message translates to:
  /// **'加入房间超时，请检查房间码与网络'**
  String get svcJoiningTheRoomTimedOutCheckThe;

  /// No description provided for @svcCouldNotLoadReleaseDataP0.
  ///
  /// In zh, this message translates to:
  /// **'配信数据读取失败 ({p0})'**
  String svcCouldNotLoadReleaseDataP0(String p0);

  /// No description provided for @svcInvalidReleaseData.
  ///
  /// In zh, this message translates to:
  /// **'无效的配信数据'**
  String get svcInvalidReleaseData;

  /// No description provided for @svcInvalidFriendLinkDataFormat.
  ///
  /// In zh, this message translates to:
  /// **'友链数据格式错误'**
  String get svcInvalidFriendLinkDataFormat;

  /// No description provided for @svcSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败'**
  String get svcSaveFailed;

  /// No description provided for @svcCouldNotParseTheRecognitionResultJSON.
  ///
  /// In zh, this message translates to:
  /// **'识别结果 JSON 解析失败：{p0}'**
  String svcCouldNotParseTheRecognitionResultJSON(String p0);

  /// No description provided for @svcRecognitionRequestFailedP0.
  ///
  /// In zh, this message translates to:
  /// **'识别请求失败：{p0}'**
  String svcRecognitionRequestFailedP0(String p0);

  /// No description provided for @gainBelowS.
  ///
  /// In zh, this message translates to:
  /// **'未达 S'**
  String get gainBelowS;

  /// No description provided for @gainRaiseTo.
  ///
  /// In zh, this message translates to:
  /// **'冲上 {p0}'**
  String gainRaiseTo(String p0);

  /// No description provided for @gainWithinGrade.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 档内提分'**
  String gainWithinGrade(String p0);

  /// No description provided for @gainBasisMember.
  ///
  /// In zh, this message translates to:
  /// **'{p0}；{p1} 内单曲 RA {p2}→{p3}'**
  String gainBasisMember(String p0, String p1, String p2, String p3);

  /// No description provided for @gainBasisReplace.
  ///
  /// In zh, this message translates to:
  /// **'{p0}；RA {p1} 顶替 {p2} 最低《{p3}》RA {p4}'**
  String gainBasisReplace(
      String p0, String p1, String p2, String p3, String p4);

  /// No description provided for @gainBasisFill.
  ///
  /// In zh, this message translates to:
  /// **'{p0}；RA {p1} 补入 {p2} 空位'**
  String gainBasisFill(String p0, String p1, String p2);

  /// No description provided for @gainNetGainReason.
  ///
  /// In zh, this message translates to:
  /// **'独立净收益+{p0}（{p1}）'**
  String gainNetGainReason(String p0, String p1);

  /// No description provided for @gainExploreReason.
  ///
  /// In zh, this message translates to:
  /// **'个人同档最佳成绩中位参考 {p0}% · 独立净收益+{p1}（条件估算；不是下次成功率）'**
  String gainExploreReason(String p0, String p1);

  /// No description provided for @gainAlternativeChallenge.
  ///
  /// In zh, this message translates to:
  /// **'；挑战可选 {p0}%（独立净收益+{p1}，不与稳妥目标累加）'**
  String gainAlternativeChallenge(String p0, String p1);

  /// No description provided for @gainFillNoteExhausted.
  ///
  /// In zh, this message translates to:
  /// **'合格未见候选 {p0} 条，已全部耗尽'**
  String gainFillNoteExhausted(String p0);

  /// No description provided for @gainFillNoteFiltered.
  ///
  /// In zh, this message translates to:
  /// **'合格未见候选 {p0} 条，其余被反馈/资格过滤'**
  String gainFillNoteFiltered(String p0);

  /// No description provided for @accountAuthorizeLXNS.
  ///
  /// In zh, this message translates to:
  /// **'落雪账号授权'**
  String get accountAuthorizeLXNS;

  /// No description provided for @accountLinkAWMC.
  ///
  /// In zh, this message translates to:
  /// **'绑定 AWMC NET 账号'**
  String get accountLinkAWMC;

  /// No description provided for @accountSwitchCachedSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'切换数据源与玩家信息，使用本地缓存'**
  String get accountSwitchCachedSubtitle;

  /// No description provided for @accountAuthorizeLXNSSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'管理落雪成绩读取授权'**
  String get accountAuthorizeLXNSSubtitle;

  /// No description provided for @accountLinkAWMCSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'通过 AWMC 论坛 OAuth 授权绑定查分账号'**
  String get accountLinkAWMCSubtitle;

  /// No description provided for @accountCabinetIdentitySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'绑定快速同步共用的机台身份'**
  String get accountCabinetIdentitySubtitle;

  /// No description provided for @accountAuthorizeLXNSFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先在「我的 → 账号与授权 → 绑定与授权管理」完成落雪授权'**
  String get accountAuthorizeLXNSFirst;

  /// No description provided for @accountLinkAWMCFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先在「我的 → 账号与授权 → 绑定与授权管理」绑定 AWMC NET 账号'**
  String get accountLinkAWMCFirst;

  /// No description provided for @accountConfigurationSaved.
  ///
  /// In zh, this message translates to:
  /// **'账号配置已保存，可通过刷新数据更新成绩'**
  String get accountConfigurationSaved;

  /// No description provided for @accountAuthorizationFailed.
  ///
  /// In zh, this message translates to:
  /// **'授权或保存失败。请先在账号管理中确认是否已绑定，再决定是否重新授权。'**
  String get accountAuthorizationFailed;

  /// No description provided for @accountLXNSAuthorized.
  ///
  /// In zh, this message translates to:
  /// **'落雪账号已授权'**
  String get accountLXNSAuthorized;

  /// No description provided for @accountLXNSAuthorizedSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'已授权，可刷新成绩；点击可重新授权'**
  String get accountLXNSAuthorizedSubtitle;

  /// No description provided for @accountAWMCLinked.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 账号已绑定'**
  String get accountAWMCLinked;

  /// No description provided for @accountAWMCLinkedSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'已绑定 QQ：{qq}；点击可更换账号'**
  String accountAWMCLinkedSubtitle(String qq);

  /// No description provided for @accountCabinetLinkedSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'快速同步身份已保存，点击可重新绑定'**
  String get accountCabinetLinkedSubtitle;

  /// No description provided for @accountBindingManage.
  ///
  /// In zh, this message translates to:
  /// **'绑定与授权管理'**
  String get accountBindingManage;

  /// No description provided for @accountBindingManageSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'登录、授权与绑定各数据源账号'**
  String get accountBindingManageSubtitle;

  /// No description provided for @accountBindingScoreHub.
  ///
  /// In zh, this message translates to:
  /// **'maimai Score Hub'**
  String get accountBindingScoreHub;

  /// No description provided for @accountBindingDivingFish.
  ///
  /// In zh, this message translates to:
  /// **'水鱼'**
  String get accountBindingDivingFish;

  /// No description provided for @accountBindingLxns.
  ///
  /// In zh, this message translates to:
  /// **'落雪'**
  String get accountBindingLxns;

  /// No description provided for @accountBindingAwmc.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET'**
  String get accountBindingAwmc;

  /// No description provided for @accountBindingCabinet.
  ///
  /// In zh, this message translates to:
  /// **'机台身份'**
  String get accountBindingCabinet;

  /// No description provided for @accountBindingSignedIn.
  ///
  /// In zh, this message translates to:
  /// **'已登录'**
  String get accountBindingSignedIn;

  /// No description provided for @accountBindingSignedOut.
  ///
  /// In zh, this message translates to:
  /// **'未登录'**
  String get accountBindingSignedOut;

  /// No description provided for @accountBindingAuthorized.
  ///
  /// In zh, this message translates to:
  /// **'已授权'**
  String get accountBindingAuthorized;

  /// No description provided for @accountBindingUnauthorized.
  ///
  /// In zh, this message translates to:
  /// **'未授权'**
  String get accountBindingUnauthorized;

  /// No description provided for @accountBindingLinked.
  ///
  /// In zh, this message translates to:
  /// **'已绑定'**
  String get accountBindingLinked;

  /// No description provided for @accountBindingUnlinked.
  ///
  /// In zh, this message translates to:
  /// **'未绑定'**
  String get accountBindingUnlinked;

  /// No description provided for @accountBindingDivingFishAuth.
  ///
  /// In zh, this message translates to:
  /// **'水鱼授权'**
  String get accountBindingDivingFishAuth;

  /// No description provided for @accountBindingUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get accountBindingUnknown;

  /// No description provided for @accountBindingRecheck.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get accountBindingRecheck;

  /// No description provided for @syncDialogMode.
  ///
  /// In zh, this message translates to:
  /// **'同步方式'**
  String get syncDialogMode;

  /// No description provided for @syncDialogQrCode.
  ///
  /// In zh, this message translates to:
  /// **'机台二维码'**
  String get syncDialogQrCode;

  /// No description provided for @languageTranslationDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'除简体中文外，其他语言的界面文案为翻译文本，可能存在不准确或不自然的表达；含义不一致时以简体中文为准。歌曲资料、服务端原文和用户内容不做翻译。发现翻译问题欢迎通过「反馈中心」告诉我们。'**
  String get languageTranslationDisclaimer;

  /// No description provided for @accountSwitchSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存账号'**
  String get accountSwitchSaved;

  /// No description provided for @accountSwitchNotSaved.
  ///
  /// In zh, this message translates to:
  /// **'未保存账号'**
  String get accountSwitchNotSaved;

  /// No description provided for @accountSwitchCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前使用中'**
  String get accountSwitchCurrent;

  /// No description provided for @customTagTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义标签'**
  String get customTagTitle;

  /// No description provided for @customTagFeatureSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义标签名称、颜色与谱面，接入标签筛选与统计'**
  String get customTagFeatureSubtitle;

  /// No description provided for @customTagGroupName.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get customTagGroupName;

  /// No description provided for @customTagIntro.
  ///
  /// In zh, this message translates to:
  /// **'自定义标签会与谱面标签一起出现在乐曲查询的标签筛选、谱面详情、Best50 / 收藏夹的标签统计和个性化 Best50 的「标签50」中。标签只保存在本机，随数据备份导出。'**
  String get customTagIntro;

  /// No description provided for @customTagCreate.
  ///
  /// In zh, this message translates to:
  /// **'新建标签'**
  String get customTagCreate;

  /// No description provided for @customTagEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑标签'**
  String get customTagEdit;

  /// No description provided for @customTagName.
  ///
  /// In zh, this message translates to:
  /// **'标签名称'**
  String get customTagName;

  /// No description provided for @customTagColor.
  ///
  /// In zh, this message translates to:
  /// **'标签颜色'**
  String get customTagColor;

  /// No description provided for @customTagHue.
  ///
  /// In zh, this message translates to:
  /// **'色相'**
  String get customTagHue;

  /// No description provided for @customTagPreview.
  ///
  /// In zh, this message translates to:
  /// **'预览'**
  String get customTagPreview;

  /// No description provided for @customTagNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入标签名称'**
  String get customTagNameRequired;

  /// No description provided for @customTagNameDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'已有同名标签'**
  String get customTagNameDuplicate;

  /// No description provided for @customTagSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'标签未能保存。请先记下标签名称，检查手机剩余空间后再保存。'**
  String get customTagSaveFailed;

  /// No description provided for @customTagForChart.
  ///
  /// In zh, this message translates to:
  /// **'为谱面添加自定义标签'**
  String get customTagForChart;

  /// No description provided for @customTagEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有自定义标签，先新建一个吧。'**
  String get customTagEmpty;

  /// No description provided for @customTagAddToChart.
  ///
  /// In zh, this message translates to:
  /// **'添加自定义标签'**
  String get customTagAddToChart;

  /// No description provided for @customTagManage.
  ///
  /// In zh, this message translates to:
  /// **'管理'**
  String get customTagManage;

  /// No description provided for @customTagSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'输入歌名、别名、曲师或 ID 搜索'**
  String get customTagSearchHint;

  /// No description provided for @customTagNoSongs.
  ///
  /// In zh, this message translates to:
  /// **'没有找到歌曲'**
  String get customTagNoSongs;

  /// No description provided for @customTagChooseDifficulties.
  ///
  /// In zh, this message translates to:
  /// **'选择难度'**
  String get customTagChooseDifficulties;

  /// No description provided for @customTagAddCharts.
  ///
  /// In zh, this message translates to:
  /// **'添加谱面'**
  String get customTagAddCharts;

  /// No description provided for @customTagRemoveChart.
  ///
  /// In zh, this message translates to:
  /// **'移出此标签'**
  String get customTagRemoveChart;

  /// No description provided for @customTagDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get customTagDelete;

  /// No description provided for @customTagDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除标签'**
  String get customTagDeleteTitle;

  /// No description provided for @customTagChartCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张谱面'**
  String customTagChartCount(int count);

  /// No description provided for @customTagDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除「{name}」后，它会从所有谱面上移除，且无法恢复。'**
  String customTagDeleteMessage(String name);

  /// No description provided for @accountSwitchCurrentLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前：{name}'**
  String accountSwitchCurrentLabel(String name);

  /// No description provided for @customTagMarked.
  ///
  /// In zh, this message translates to:
  /// **'{name}（自定义）'**
  String customTagMarked(String name);

  /// No description provided for @chartCodeFont.
  ///
  /// In zh, this message translates to:
  /// **'代码字体'**
  String get chartCodeFont;

  /// No description provided for @chartCodeSyntaxHighlight.
  ///
  /// In zh, this message translates to:
  /// **'语法高亮'**
  String get chartCodeSyntaxHighlight;

  /// No description provided for @chartCodeHighlightSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'语法高亮已切换，但未能保存设置'**
  String get chartCodeHighlightSaveFailed;

  /// No description provided for @historyDateRange.
  ///
  /// In zh, this message translates to:
  /// **'日期区间'**
  String get historyDateRange;

  /// No description provided for @historyLatestRecord.
  ///
  /// In zh, this message translates to:
  /// **'区间内最后一条记录'**
  String get historyLatestRecord;

  /// No description provided for @songDurationRanking.
  ///
  /// In zh, this message translates to:
  /// **'歌曲时长排行榜'**
  String get songDurationRanking;

  /// No description provided for @songDurationRankingDescription.
  ///
  /// In zh, this message translates to:
  /// **'仅收录国服歌曲，按参考时长排序，同一首歌只上榜一次'**
  String get songDurationRankingDescription;

  /// No description provided for @songDurationLongestFirst.
  ///
  /// In zh, this message translates to:
  /// **'从长到短'**
  String get songDurationLongestFirst;

  /// No description provided for @songDurationShortestFirst.
  ///
  /// In zh, this message translates to:
  /// **'从短到长'**
  String get songDurationShortestFirst;

  /// No description provided for @chartCodeFontDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get chartCodeFontDefault;

  /// No description provided for @chartCodeFontSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'字体已切换，但未能保存选择'**
  String get chartCodeFontSaveFailed;

  /// No description provided for @ratingSegmentTitle.
  ///
  /// In zh, this message translates to:
  /// **'上分潜力与对照表分段'**
  String get ratingSegmentTitle;

  /// No description provided for @ratingSegmentStandard.
  ///
  /// In zh, this message translates to:
  /// **'常用分段'**
  String get ratingSegmentStandard;

  /// No description provided for @ratingSegmentDetailed.
  ///
  /// In zh, this message translates to:
  /// **'详细分段'**
  String get ratingSegmentDetailed;

  /// No description provided for @ratingSegmentStandardHint.
  ///
  /// In zh, this message translates to:
  /// **'只显示各评级对应的达成率分段。'**
  String get ratingSegmentStandardHint;

  /// No description provided for @ratingSegmentDetailedHint.
  ///
  /// In zh, this message translates to:
  /// **'在评级分段之外，再细分每提升 1 Rating 需要的达成率。'**
  String get ratingSegmentDetailedHint;

  /// No description provided for @searchAvoidKeyboard.
  ///
  /// In zh, this message translates to:
  /// **'搜索区域避让输入法'**
  String get searchAvoidKeyboard;

  /// No description provided for @searchAvoidKeyboardHint.
  ///
  /// In zh, this message translates to:
  /// **'首页搜索、乐曲查询、非国服乐曲查询和成绩查询时，结果可以完整滚动到输入法上方；背景不会被挤压。'**
  String get searchAvoidKeyboardHint;

  /// No description provided for @arcadeTabInView.
  ///
  /// In zh, this message translates to:
  /// **'视野内'**
  String get arcadeTabInView;

  /// No description provided for @arcadeTabFavorites.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get arcadeTabFavorites;

  /// No description provided for @arcadeOpenNow.
  ///
  /// In zh, this message translates to:
  /// **'营业中'**
  String get arcadeOpenNow;

  /// No description provided for @arcadeClosedNow.
  ///
  /// In zh, this message translates to:
  /// **'已打烊'**
  String get arcadeClosedNow;

  /// No description provided for @arcadeHoursUnknown.
  ///
  /// In zh, this message translates to:
  /// **'营业时间未知'**
  String get arcadeHoursUnknown;

  /// No description provided for @arcadeClosesAt.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 打烊'**
  String arcadeClosesAt(String p0);

  /// No description provided for @arcadeOpensAt.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 开门'**
  String arcadeOpensAt(String p0);

  /// No description provided for @arcadeOpensTomorrowAt.
  ///
  /// In zh, this message translates to:
  /// **'明天 {p0} 开门'**
  String arcadeOpensTomorrowAt(String p0);

  /// No description provided for @arcadeClearFilters.
  ///
  /// In zh, this message translates to:
  /// **'清除筛选'**
  String get arcadeClearFilters;

  /// No description provided for @arcadeRandomPick.
  ///
  /// In zh, this message translates to:
  /// **'随机挑一家'**
  String get arcadeRandomPick;

  /// No description provided for @arcadeRandomEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前范围内没有可挑选的机厅'**
  String get arcadeRandomEmpty;

  /// No description provided for @arcadeZoomIn.
  ///
  /// In zh, this message translates to:
  /// **'放大'**
  String get arcadeZoomIn;

  /// No description provided for @arcadeZoomOut.
  ///
  /// In zh, this message translates to:
  /// **'缩小'**
  String get arcadeZoomOut;

  /// No description provided for @arcadeResetNorth.
  ///
  /// In zh, this message translates to:
  /// **'朝北'**
  String get arcadeResetNorth;

  /// No description provided for @arcadeLocate.
  ///
  /// In zh, this message translates to:
  /// **'定位到我'**
  String get arcadeLocate;

  /// No description provided for @arcadeRegions.
  ///
  /// In zh, this message translates to:
  /// **'全球分布'**
  String get arcadeRegions;

  /// No description provided for @arcadeRegionCount.
  ///
  /// In zh, this message translates to:
  /// **'国家和地区'**
  String get arcadeRegionCount;

  /// No description provided for @arcadeShopCount.
  ///
  /// In zh, this message translates to:
  /// **'机厅'**
  String get arcadeShopCount;

  /// No description provided for @arcadeMachineCount.
  ///
  /// In zh, this message translates to:
  /// **'台数'**
  String get arcadeMachineCount;

  /// No description provided for @arcadeDownloadData.
  ///
  /// In zh, this message translates to:
  /// **'下载机厅数据'**
  String get arcadeDownloadData;

  /// No description provided for @arcadeNoDataHint.
  ///
  /// In zh, this message translates to:
  /// **'下载后可以离线浏览机厅信息。'**
  String get arcadeNoDataHint;

  /// No description provided for @arcadeUpdating.
  ///
  /// In zh, this message translates to:
  /// **'正在更新 {p0} / {p1}'**
  String arcadeUpdating(String p0, String p1);

  /// No description provided for @arcadeUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'更新失败，已保留当前数据'**
  String get arcadeUpdateFailed;

  /// No description provided for @arcadeNoMatchTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有符合条件的机厅'**
  String get arcadeNoMatchTitle;

  /// No description provided for @arcadeNoMatchHint.
  ///
  /// In zh, this message translates to:
  /// **'换个筛选条件，或者移动一下地图吧。'**
  String get arcadeNoMatchHint;

  /// No description provided for @arcadeNoFavoritesTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏的机厅'**
  String get arcadeNoFavoritesTitle;

  /// No description provided for @arcadeNoFavoritesHint.
  ///
  /// In zh, this message translates to:
  /// **'点星标收藏常去的机厅，就能在这里找到它们。'**
  String get arcadeNoFavoritesHint;

  /// No description provided for @arcadeNeedsUpdateToFavorite.
  ///
  /// In zh, this message translates to:
  /// **'请先更新机厅数据，才能收藏机厅'**
  String get arcadeNeedsUpdateToFavorite;

  /// No description provided for @arcadeLegacyHint.
  ///
  /// In zh, this message translates to:
  /// **'机厅数据是旧版本，更新后可以收藏机厅并查看地铁信息。'**
  String get arcadeLegacyHint;

  /// No description provided for @arcadeNavigate.
  ///
  /// In zh, this message translates to:
  /// **'导航'**
  String get arcadeNavigate;

  /// No description provided for @arcadeCopyAddress.
  ///
  /// In zh, this message translates to:
  /// **'复制地址'**
  String get arcadeCopyAddress;

  /// No description provided for @arcadeViewOnNearcade.
  ///
  /// In zh, this message translates to:
  /// **'在 nearcade 查看'**
  String get arcadeViewOnNearcade;

  /// No description provided for @arcadeCouldNotOpenLink.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接'**
  String get arcadeCouldNotOpenLink;

  /// No description provided for @arcadeHours.
  ///
  /// In zh, this message translates to:
  /// **'营业时间'**
  String get arcadeHours;

  /// No description provided for @arcadeEveryDay.
  ///
  /// In zh, this message translates to:
  /// **'每天'**
  String get arcadeEveryDay;

  /// No description provided for @arcadeToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get arcadeToday;

  /// No description provided for @arcadeMetroWalk.
  ///
  /// In zh, this message translates to:
  /// **'{p0}站 · 步行约 {p1} 分钟'**
  String arcadeMetroWalk(String p0, String p1);

  /// No description provided for @arcadeMetroStation.
  ///
  /// In zh, this message translates to:
  /// **'{p0}站'**
  String arcadeMetroStation(String p0);

  /// No description provided for @arcadeNote.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get arcadeNote;

  /// No description provided for @arcadeFromYou.
  ///
  /// In zh, this message translates to:
  /// **'距你 {p0}'**
  String arcadeFromYou(String p0);

  /// No description provided for @arcadeFilterAction.
  ///
  /// In zh, this message translates to:
  /// **'筛选'**
  String get arcadeFilterAction;

  /// No description provided for @arcadeFilterSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索机种'**
  String get arcadeFilterSearchHint;

  /// No description provided for @arcadeFilterEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的机种'**
  String get arcadeFilterEmpty;

  /// No description provided for @arcadeChooseMapApp.
  ///
  /// In zh, this message translates to:
  /// **'选择地图应用'**
  String get arcadeChooseMapApp;

  /// No description provided for @arcadeMapAmap.
  ///
  /// In zh, this message translates to:
  /// **'高德地图'**
  String get arcadeMapAmap;

  /// No description provided for @arcadeMapBaidu.
  ///
  /// In zh, this message translates to:
  /// **'百度地图'**
  String get arcadeMapBaidu;

  /// No description provided for @arcadeMapTencent.
  ///
  /// In zh, this message translates to:
  /// **'腾讯地图'**
  String get arcadeMapTencent;

  /// No description provided for @arcadeMapGoogle.
  ///
  /// In zh, this message translates to:
  /// **'Google 地图'**
  String get arcadeMapGoogle;

  /// No description provided for @arcadeMapApple.
  ///
  /// In zh, this message translates to:
  /// **'Apple 地图'**
  String get arcadeMapApple;

  /// No description provided for @arcadeMapOther.
  ///
  /// In zh, this message translates to:
  /// **'其他地图应用'**
  String get arcadeMapOther;

  /// No description provided for @arcadeMapWeb.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器中打开'**
  String get arcadeMapWeb;

  /// No description provided for @communityTravelAppearance.
  ///
  /// In zh, this message translates to:
  /// **'旅行伙伴与搭档'**
  String get communityTravelAppearance;

  /// No description provided for @communityTravelLocalNote.
  ///
  /// In zh, this message translates to:
  /// **'旅行伙伴与搭档会随已公开的简要信息展示。'**
  String get communityTravelLocalNote;

  /// No description provided for @communityTravelLeader.
  ///
  /// In zh, this message translates to:
  /// **'队长'**
  String get communityTravelLeader;

  /// No description provided for @communityTravelSlot.
  ///
  /// In zh, this message translates to:
  /// **'队员 {slot}'**
  String communityTravelSlot(int slot);

  /// No description provided for @communityTravelSwap.
  ///
  /// In zh, this message translates to:
  /// **'换位'**
  String get communityTravelSwap;

  /// No description provided for @communityTravelSetLeader.
  ///
  /// In zh, this message translates to:
  /// **'设为队长'**
  String get communityTravelSetLeader;

  /// No description provided for @communityTravelEditLevel.
  ///
  /// In zh, this message translates to:
  /// **'编辑等级与觉醒'**
  String get communityTravelEditLevel;

  /// No description provided for @communityTravelSuperCount.
  ///
  /// In zh, this message translates to:
  /// **'超觉醒次数'**
  String get communityTravelSuperCount;

  /// No description provided for @communityTravelSuperBadge.
  ///
  /// In zh, this message translates to:
  /// **'超觉醒 ×{count}'**
  String communityTravelSuperBadge(int count);

  /// No description provided for @communityTravelStars.
  ///
  /// In zh, this message translates to:
  /// **'觉醒 {count} 星'**
  String communityTravelStars(int count);

  /// No description provided for @communityTravelIntegerRange.
  ///
  /// In zh, this message translates to:
  /// **'请输入 {min}–{max} 之间的整数'**
  String communityTravelIntegerRange(int min, int max);

  /// No description provided for @communityTravelSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索角色名称或 ID'**
  String get communityTravelSearch;

  /// No description provided for @cabinetAppearanceSync.
  ///
  /// In zh, this message translates to:
  /// **'同步机台装扮'**
  String get cabinetAppearanceSync;

  /// No description provided for @cabinetAppearanceSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'扫码读取机台当前选中的装扮'**
  String get cabinetAppearanceSubtitle;

  /// No description provided for @cabinetAppearanceCheckingCloud.
  ///
  /// In zh, this message translates to:
  /// **'正在核对云端社区装扮…'**
  String get cabinetAppearanceCheckingCloud;

  /// No description provided for @cabinetAppearanceSignIn.
  ///
  /// In zh, this message translates to:
  /// **'请先登录或验证当前账号，以便将社区装扮保存到云端。'**
  String get cabinetAppearanceSignIn;

  /// No description provided for @cabinetAppearanceCouldNotCheckCloud.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法核对云端社区装扮，请稍后再试。'**
  String get cabinetAppearanceCouldNotCheckCloud;

  /// No description provided for @cabinetAppearanceQrHint.
  ///
  /// In zh, this message translates to:
  /// **'请扫描或粘贴要导入装扮的舞萌登录二维码。读取成功后可以先预览，再决定是否同步。'**
  String get cabinetAppearanceQrHint;

  /// No description provided for @cabinetAppearanceRead.
  ///
  /// In zh, this message translates to:
  /// **'读取装扮'**
  String get cabinetAppearanceRead;

  /// No description provided for @cabinetAppearanceReading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取机台装扮…'**
  String get cabinetAppearanceReading;

  /// No description provided for @cabinetAppearanceEmpty.
  ///
  /// In zh, this message translates to:
  /// **'机台未返回可同步的装扮。'**
  String get cabinetAppearanceEmpty;

  /// No description provided for @cabinetAppearanceReview.
  ///
  /// In zh, this message translates to:
  /// **'确认机台装扮'**
  String get cabinetAppearanceReview;

  /// No description provided for @cabinetAppearanceCommunityOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅用于本 App 的社区装扮'**
  String get cabinetAppearanceCommunityOnly;

  /// No description provided for @cabinetAppearanceNotice.
  ///
  /// In zh, this message translates to:
  /// **'确认后会替换预览中对应的社区装扮，不会修改任何机台数据。机台接口无法提供旅行伙伴的等级和超觉醒次数，请手动设置。这两项会随社区装扮保存到云端。'**
  String get cabinetAppearanceNotice;

  /// No description provided for @cabinetAppearanceKeepCurrent.
  ///
  /// In zh, this message translates to:
  /// **'保留当前设置'**
  String get cabinetAppearanceKeepCurrent;

  /// No description provided for @cabinetAppearanceKeepTeam.
  ///
  /// In zh, this message translates to:
  /// **'机台没有返回 5 个有效且不重复的旅行伙伴，本次将保留 App 中的队伍。'**
  String get cabinetAppearanceKeepTeam;

  /// No description provided for @cabinetAppearanceProgressDefaults.
  ///
  /// In zh, this message translates to:
  /// **'已有伙伴沿用 App 中保存的数值。新伙伴初始为 1 级、超觉醒 0 次，可点每位伙伴旁的编辑按钮修改。'**
  String get cabinetAppearanceProgressDefaults;

  /// No description provided for @cabinetAppearanceConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认同步'**
  String get cabinetAppearanceConfirm;

  /// No description provided for @cabinetAppearanceSaving.
  ///
  /// In zh, this message translates to:
  /// **'正在保存社区装扮…'**
  String get cabinetAppearanceSaving;

  /// No description provided for @cabinetAppearanceAccountChanged.
  ///
  /// In zh, this message translates to:
  /// **'当前账号已切换，请重新打开同步。'**
  String get cabinetAppearanceAccountChanged;

  /// No description provided for @cabinetAppearanceFailed.
  ///
  /// In zh, this message translates to:
  /// **'机台装扮未能同步。请先核对账号，检查网络后再同步装扮。'**
  String get cabinetAppearanceFailed;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除账号'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountHero.
  ///
  /// In zh, this message translates to:
  /// **'这里删除的是 ChiffonMai 保存的账号数据。水鱼、落雪、AWMC NET 的账号本身仍保留在对应平台。'**
  String get deleteAccountHero;

  /// No description provided for @deleteAccountAccountsHeader.
  ///
  /// In zh, this message translates to:
  /// **'将删除以下账号数据'**
  String get deleteAccountAccountsHeader;

  /// No description provided for @deleteAccountEmpty.
  ///
  /// In zh, this message translates to:
  /// **'本机没有已保存的账号。'**
  String get deleteAccountEmpty;

  /// No description provided for @deleteAccountWillDelete.
  ///
  /// In zh, this message translates to:
  /// **'会删除'**
  String get deleteAccountWillDelete;

  /// No description provided for @deleteAccountLocal.
  ///
  /// In zh, this message translates to:
  /// **'本机的账号档案、登录令牌与成绩缓存'**
  String get deleteAccountLocal;

  /// No description provided for @deleteAccountServer.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 服务端的评论、评分与排行榜记录（尽力删除）'**
  String get deleteAccountServer;

  /// No description provided for @deleteAccountAutoSync.
  ///
  /// In zh, this message translates to:
  /// **'该账号的自动同步任务'**
  String get deleteAccountAutoSync;

  /// No description provided for @deleteAccountKeep.
  ///
  /// In zh, this message translates to:
  /// **'不会删除'**
  String get deleteAccountKeep;

  /// No description provided for @deleteAccountKeepExternal.
  ///
  /// In zh, this message translates to:
  /// **'第三方平台上的账号与成绩'**
  String get deleteAccountKeepExternal;

  /// No description provided for @deleteAccountKeepLocal.
  ///
  /// In zh, this message translates to:
  /// **'主题、收藏夹、自定义标签等非账号数据'**
  String get deleteAccountKeepLocal;

  /// No description provided for @deleteAccountExternalHint.
  ///
  /// In zh, this message translates to:
  /// **'需要一并注销第三方账号时，请到对应平台操作：'**
  String get deleteAccountExternalHint;

  /// No description provided for @deleteAccountOpenFish.
  ///
  /// In zh, this message translates to:
  /// **'打开水鱼'**
  String get deleteAccountOpenFish;

  /// No description provided for @deleteAccountOpenLxns.
  ///
  /// In zh, this message translates to:
  /// **'打开落雪'**
  String get deleteAccountOpenLxns;

  /// No description provided for @deleteAccountOpenAwmc.
  ///
  /// In zh, this message translates to:
  /// **'打开 AWMC NET'**
  String get deleteAccountOpenAwmc;

  /// No description provided for @deleteAccountBackupHint.
  ///
  /// In zh, this message translates to:
  /// **'想保留本机记录的话，建议先到「数据备份」导出一份。'**
  String get deleteAccountBackupHint;

  /// No description provided for @deleteAccountButton.
  ///
  /// In zh, this message translates to:
  /// **'删除账号与数据'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'本机账号、成绩缓存与自动同步任务会被清除，删除后无法恢复。第三方平台账号不受影响。'**
  String get deleteAccountConfirmBody;

  /// No description provided for @deleteAccountProgressTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在删除'**
  String get deleteAccountProgressTitle;

  /// No description provided for @deleteAccountProgressHint.
  ///
  /// In zh, this message translates to:
  /// **'请保持页面打开，完成后会显示结果。'**
  String get deleteAccountProgressHint;

  /// No description provided for @deleteAccountResultTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除完成'**
  String get deleteAccountResultTitle;

  /// No description provided for @deleteAccountResultCounts.
  ///
  /// In zh, this message translates to:
  /// **'已删除评论 {p0} 条、评分 {p1} 条、排行榜记录 {p2} 条。'**
  String deleteAccountResultCounts(int p0, int p1, int p2);

  /// No description provided for @deleteAccountResultFailures.
  ///
  /// In zh, this message translates to:
  /// **'以下内容未能自动删除，可以发邮件申请：'**
  String get deleteAccountResultFailures;

  /// No description provided for @deleteAccountEmailButton.
  ///
  /// In zh, this message translates to:
  /// **'邮件申请删除剩余资料'**
  String get deleteAccountEmailButton;

  /// No description provided for @deleteAccountEmailSubject.
  ///
  /// In zh, this message translates to:
  /// **'ChiffonMai 账号数据删除请求'**
  String get deleteAccountEmailSubject;

  /// No description provided for @deleteAccountEmailIntro.
  ///
  /// In zh, this message translates to:
  /// **'请帮我删除以下账号在 ChiffonMai 服务端的数据：'**
  String get deleteAccountEmailIntro;

  /// No description provided for @deleteAccountDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountNothing.
  ///
  /// In zh, this message translates to:
  /// **'没有需要删除的账号。'**
  String get deleteAccountNothing;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In zh, this message translates to:
  /// **'删除只完成了部分操作。请先查看还保留了哪些数据，确认仍需删除后再继续。'**
  String get deleteAccountFailed;

  /// No description provided for @commentReport.
  ///
  /// In zh, this message translates to:
  /// **'举报'**
  String get commentReport;

  /// No description provided for @commentBlock.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽'**
  String get commentBlock;

  /// No description provided for @commentBlocked.
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽'**
  String get commentBlocked;

  /// No description provided for @commentUnblock.
  ///
  /// In zh, this message translates to:
  /// **'取消屏蔽'**
  String get commentUnblock;

  /// No description provided for @commentReportTitle.
  ///
  /// In zh, this message translates to:
  /// **'举报评论'**
  String get commentReportTitle;

  /// No description provided for @commentReportHint.
  ///
  /// In zh, this message translates to:
  /// **'评论请勿广告引流、辱骂或剧透，违规内容由维护者清理。选择原因后提交，会打开邮件把这条评论发给维护者。'**
  String get commentReportHint;

  /// No description provided for @commentReasonAd.
  ///
  /// In zh, this message translates to:
  /// **'广告 / 引流'**
  String get commentReasonAd;

  /// No description provided for @commentReasonAbuse.
  ///
  /// In zh, this message translates to:
  /// **'辱骂 / 攻击'**
  String get commentReasonAbuse;

  /// No description provided for @commentReasonSpoiler.
  ///
  /// In zh, this message translates to:
  /// **'剧透'**
  String get commentReasonSpoiler;

  /// No description provided for @commentReasonOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get commentReasonOther;

  /// No description provided for @commentReportSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交举报'**
  String get commentReportSubmit;

  /// No description provided for @commentReportCopied.
  ///
  /// In zh, this message translates to:
  /// **'举报内容已复制，请发送到联系邮箱'**
  String get commentReportCopied;

  /// No description provided for @commentBlockToast.
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽该用户'**
  String get commentBlockToast;

  /// No description provided for @commentUnblockToast.
  ///
  /// In zh, this message translates to:
  /// **'已取消屏蔽'**
  String get commentUnblockToast;

  /// No description provided for @blockedUsersTitle.
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽用户'**
  String get blockedUsersTitle;

  /// No description provided for @blockedUsersEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无屏蔽用户。'**
  String get blockedUsersEmpty;

  /// No description provided for @blockedUsersHint.
  ///
  /// In zh, this message translates to:
  /// **'被屏蔽用户的评论会从列表中隐藏。'**
  String get blockedUsersHint;

  /// No description provided for @blockedUsersEntry.
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽用户'**
  String get blockedUsersEntry;

  /// No description provided for @blockedUsersSection.
  ///
  /// In zh, this message translates to:
  /// **'社区与评论'**
  String get blockedUsersSection;

  /// No description provided for @featureDeleteAccount.
  ///
  /// In zh, this message translates to:
  /// **'删除账号'**
  String get featureDeleteAccount;

  /// No description provided for @featureDeleteAccountSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'删除本机账号、成绩缓存与服务端记录'**
  String get featureDeleteAccountSubtitle;

  /// No description provided for @awmcChartAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 谱面分析'**
  String get awmcChartAnalysis;

  /// No description provided for @awmcChartRatings.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 谱面评分'**
  String get awmcChartRatings;

  /// No description provided for @awmcChartComments.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 社区评论'**
  String get awmcChartComments;

  /// No description provided for @awmcChartCommunityScores.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 社区成绩'**
  String get awmcChartCommunityScores;

  /// No description provided for @awmcChartCorrections.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 纠错'**
  String get awmcChartCorrections;

  /// No description provided for @awmcSampleCount.
  ///
  /// In zh, this message translates to:
  /// **'样本数'**
  String get awmcSampleCount;

  /// No description provided for @awmcSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'快照时间'**
  String get awmcSnapshot;

  /// No description provided for @awmcPlayableNotes.
  ///
  /// In zh, this message translates to:
  /// **'可打物量'**
  String get awmcPlayableNotes;

  /// No description provided for @awmcChartUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取 AWMC 数据。请检查网络，稍后重新打开谱面。'**
  String get awmcChartUnavailable;

  /// No description provided for @awmcGrowthPoster.
  ///
  /// In zh, this message translates to:
  /// **'成长海报'**
  String get awmcGrowthPoster;

  /// No description provided for @awmcGrowthDay.
  ///
  /// In zh, this message translates to:
  /// **'按日'**
  String get awmcGrowthDay;

  /// No description provided for @awmcGrowthWeek.
  ///
  /// In zh, this message translates to:
  /// **'按周'**
  String get awmcGrowthWeek;

  /// No description provided for @awmcGrowthMonth.
  ///
  /// In zh, this message translates to:
  /// **'按月'**
  String get awmcGrowthMonth;

  /// No description provided for @awmcGrowthYear.
  ///
  /// In zh, this message translates to:
  /// **'按年'**
  String get awmcGrowthYear;

  /// No description provided for @awmcImprovedCharts.
  ///
  /// In zh, this message translates to:
  /// **'有进步的谱面'**
  String get awmcImprovedCharts;

  /// No description provided for @awmcLocalAliases.
  ///
  /// In zh, this message translates to:
  /// **'本地别名'**
  String get awmcLocalAliases;

  /// No description provided for @awmcLocalAliasHint.
  ///
  /// In zh, this message translates to:
  /// **'每行输入一个别名，仅保存在本机'**
  String get awmcLocalAliasHint;

  /// No description provided for @awmcLocalQuizzes.
  ///
  /// In zh, this message translates to:
  /// **'离线挑战'**
  String get awmcLocalQuizzes;

  /// No description provided for @awmcQuizEither.
  ///
  /// In zh, this message translates to:
  /// **'极限二选一'**
  String get awmcQuizEither;

  /// No description provided for @awmcQuizTwenty.
  ///
  /// In zh, this message translates to:
  /// **'规则版 20 问'**
  String get awmcQuizTwenty;

  /// No description provided for @awmcQuizTitleLength.
  ///
  /// In zh, this message translates to:
  /// **'曲名长度'**
  String get awmcQuizTitleLength;

  /// No description provided for @awmcQuizHarder.
  ///
  /// In zh, this message translates to:
  /// **'哪首歌的最高定数更高？'**
  String get awmcQuizHarder;

  /// No description provided for @awmcQuizDeduction.
  ///
  /// In zh, this message translates to:
  /// **'用问题缩小范围，再选出目标歌曲。'**
  String get awmcQuizDeduction;

  /// No description provided for @awmcQuizQuestionsUsed.
  ///
  /// In zh, this message translates to:
  /// **'已用问题'**
  String get awmcQuizQuestionsUsed;

  /// No description provided for @awmcQuizAnswer.
  ///
  /// In zh, this message translates to:
  /// **'答案'**
  String get awmcQuizAnswer;

  /// No description provided for @awmcUnlockCandidates.
  ///
  /// In zh, this message translates to:
  /// **'资源候选'**
  String get awmcUnlockCandidates;

  /// No description provided for @awmcRivalProfile.
  ///
  /// In zh, this message translates to:
  /// **'对手资料'**
  String get awmcRivalProfile;

  /// No description provided for @awmcRivalNoCombos.
  ///
  /// In zh, this message translates to:
  /// **'机台成绩未提供 FC／FS 数据'**
  String get awmcRivalNoCombos;

  /// No description provided for @awmcRivalIdHint.
  ///
  /// In zh, this message translates to:
  /// **'对手机台 ID'**
  String get awmcRivalIdHint;

  /// No description provided for @awmcLocalMusicFallback.
  ///
  /// In zh, this message translates to:
  /// **'正在使用本地曲库'**
  String get awmcLocalMusicFallback;

  /// No description provided for @awmcNetSongHistory.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 云端历史'**
  String get awmcNetSongHistory;

  /// No description provided for @awmcNetViewSongHistory.
  ///
  /// In zh, this message translates to:
  /// **'查看云端历史'**
  String get awmcNetViewSongHistory;

  /// No description provided for @awmcNetSongHistoryHidden.
  ///
  /// In zh, this message translates to:
  /// **'该档案未公开或不存在。'**
  String get awmcNetSongHistoryHidden;

  /// No description provided for @awmcNetSongRetryIn.
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，{p0} 秒后可重试。'**
  String awmcNetSongRetryIn(String p0);

  /// No description provided for @awmcNetUtageScore.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 云端成绩'**
  String get awmcNetUtageScore;

  /// No description provided for @awmcScoreInsights.
  ///
  /// In zh, this message translates to:
  /// **'成绩分析'**
  String get awmcScoreInsights;

  /// No description provided for @awmcScoreOverview.
  ///
  /// In zh, this message translates to:
  /// **'成绩全景'**
  String get awmcScoreOverview;

  /// No description provided for @awmcChartCoverage.
  ///
  /// In zh, this message translates to:
  /// **'等级覆盖'**
  String get awmcChartCoverage;

  /// No description provided for @awmcB50Audit.
  ///
  /// In zh, this message translates to:
  /// **'B50 边缘巡检'**
  String get awmcB50Audit;

  /// No description provided for @awmcB50InList.
  ///
  /// In zh, this message translates to:
  /// **'已入榜'**
  String get awmcB50InList;

  /// No description provided for @awmcCurrentConstants.
  ///
  /// In zh, this message translates to:
  /// **'当前定数'**
  String get awmcCurrentConstants;

  /// No description provided for @awmcAuditConstants.
  ///
  /// In zh, this message translates to:
  /// **'定数版本'**
  String get awmcAuditConstants;

  /// No description provided for @awmcCurrentChartPools.
  ///
  /// In zh, this message translates to:
  /// **'B35／B15 分区沿用当前曲库'**
  String get awmcCurrentChartPools;

  /// No description provided for @awmcHistoricalFallback.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 张谱缺少历史定数，已使用当前值'**
  String awmcHistoricalFallback(String p0);

  /// No description provided for @awmcInsightsNoCache.
  ///
  /// In zh, this message translates to:
  /// **'请先刷新曲库和成绩'**
  String get awmcInsightsNoCache;

  /// No description provided for @awmcLocalScoreSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'统计按本地缓存的正式谱面和成绩计算'**
  String get awmcLocalScoreSnapshot;

  /// No description provided for @awmcNoRecordCharts.
  ///
  /// In zh, this message translates to:
  /// **'未记录谱面'**
  String get awmcNoRecordCharts;

  /// No description provided for @awmcRaToEnter.
  ///
  /// In zh, this message translates to:
  /// **'距入榜差 {p0} Rating'**
  String awmcRaToEnter(String p0);

  /// No description provided for @awmcCoopBest50.
  ///
  /// In zh, this message translates to:
  /// **'合作 B50'**
  String get awmcCoopBest50;

  /// No description provided for @awmcSharedContribution.
  ///
  /// In zh, this message translates to:
  /// **'双方同分'**
  String get awmcSharedContribution;

  /// No description provided for @awmcPracticeTarget.
  ///
  /// In zh, this message translates to:
  /// **'练习目标'**
  String get awmcPracticeTarget;

  /// No description provided for @awmcPracticeRange.
  ///
  /// In zh, this message translates to:
  /// **'目标需高于 {p0}%，最高 {p1}%'**
  String awmcPracticeRange(String p0, String p1);

  /// No description provided for @awmcCabinetTitle.
  ///
  /// In zh, this message translates to:
  /// **'同步游玩地区和已有收藏品'**
  String get awmcCabinetTitle;

  /// No description provided for @awmcCabinetPreview.
  ///
  /// In zh, this message translates to:
  /// **'账号预览'**
  String get awmcCabinetPreview;

  /// No description provided for @awmcOwnedItems.
  ///
  /// In zh, this message translates to:
  /// **'已拥有道具'**
  String get awmcOwnedItems;

  /// No description provided for @awmcPlayRegions.
  ///
  /// In zh, this message translates to:
  /// **'游玩地区'**
  String get awmcPlayRegions;

  /// No description provided for @awmcCheckCatalogPage.
  ///
  /// In zh, this message translates to:
  /// **'核对本页道具'**
  String get awmcCheckCatalogPage;

  /// No description provided for @awmcCatalogExists.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 图鉴有记录'**
  String get awmcCatalogExists;

  /// No description provided for @awmcCatalogMissing.
  ///
  /// In zh, this message translates to:
  /// **'AWMC 图鉴未找到'**
  String get awmcCatalogMissing;

  /// No description provided for @awmcCatalogCheckUnknown.
  ///
  /// In zh, this message translates to:
  /// **'暂未核对'**
  String get awmcCatalogCheckUnknown;

  /// No description provided for @awmcWeaknessPrescription.
  ///
  /// In zh, this message translates to:
  /// **'弱项处方'**
  String get awmcWeaknessPrescription;

  /// No description provided for @awmcWeaknessSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'按同定数区间（±0.3）个人平均达成率对比缓存标签，定位偏弱配置并推荐练习谱面'**
  String get awmcWeaknessSubtitle;

  /// No description provided for @awmcWeaknessNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无足够的标签成绩样本（单个标签至少需 3 条已游玩记录）'**
  String get awmcWeaknessNoData;

  /// No description provided for @awmcWeaknessStats.
  ///
  /// In zh, this message translates to:
  /// **'已游玩 {p0} 谱 · 均分 {p1}% · SSS {p2} 谱'**
  String awmcWeaknessStats(String p0, String p1, String p2);

  /// No description provided for @awmcUnplayed.
  ///
  /// In zh, this message translates to:
  /// **'未游玩'**
  String get awmcUnplayed;

  /// No description provided for @flowDivingFishReadAuthorizedNeedWriteReauth.
  ///
  /// In zh, this message translates to:
  /// **'已授权读取成绩；点击下方「重新授权」一次，即可开启线路 1 免导入 Token 同步。'**
  String get flowDivingFishReadAuthorizedNeedWriteReauth;

  /// No description provided for @flowDivingFishWriteConsentRequiredMessage.
  ///
  /// In zh, this message translates to:
  /// **'水鱼账号尚未授予写入权限，请重新完成水鱼授权并在浏览器确认后再试。'**
  String get flowDivingFishWriteConsentRequiredMessage;

  /// No description provided for @flowDivingFishWriteAuthDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要水鱼写入授权'**
  String get flowDivingFishWriteAuthDialogTitle;

  /// No description provided for @flowDivingFishWriteAuthDialogBody.
  ///
  /// In zh, this message translates to:
  /// **'水鱼线路 1 已支持通过官方 OAuth 免导入 Token 同步成绩。请点击「前往授权」在浏览器完成一次包含写入权限的授权后再试。'**
  String get flowDivingFishWriteAuthDialogBody;

  /// No description provided for @flowDivingFishWriteAuthDialogBodyWithFallback.
  ///
  /// In zh, this message translates to:
  /// **'水鱼线路 1 已支持通过官方 OAuth 免导入 Token 同步成绩，请完成一次写入授权；若暂时不便授权，也可继续使用本地缓存的导入 Token。'**
  String get flowDivingFishWriteAuthDialogBodyWithFallback;

  /// No description provided for @flowUseImportTokenFallback.
  ///
  /// In zh, this message translates to:
  /// **'改用导入 Token'**
  String get flowUseImportTokenFallback;

  /// No description provided for @flowLuoXueRoute1AuthDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要落雪账号授权'**
  String get flowLuoXueRoute1AuthDialogTitle;

  /// No description provided for @flowLuoXueRoute1AuthDialogBody.
  ///
  /// In zh, this message translates to:
  /// **'落雪线路 1 已支持通过官方 OAuth 免个人 API 密钥同步成绩，请前往「我的 → 账号与授权 → 绑定与授权管理」完成落雪账号授权。'**
  String get flowLuoXueRoute1AuthDialogBody;

  /// No description provided for @flowNoDivingFishQqBoundHint.
  ///
  /// In zh, this message translates to:
  /// **'未找到水鱼账号关联的 QQ 号，请先在「绑定与授权管理」完成水鱼 OAuth 授权并确认水鱼网站已绑定 QQ。'**
  String get flowNoDivingFishQqBoundHint;

  /// No description provided for @flowAWMCNETQQBoundP0.
  ///
  /// In zh, this message translates to:
  /// **'已关联 QQ：{p0}'**
  String flowAWMCNETQQBoundP0(String p0);

  /// No description provided for @flowEnterAWMCNETQQNoTokenTitle.
  ///
  /// In zh, this message translates to:
  /// **'通过 AWMC 论坛授权绑定（免导入 Token）'**
  String get flowEnterAWMCNETQQNoTokenTitle;

  /// No description provided for @flowAWMCNETQQNoTokenHint.
  ///
  /// In zh, this message translates to:
  /// **'请登录已绑定 QQ 邮箱的 AWMC 论坛账号完成 OAuth 授权，无需再手动输入 QQ 号或导入 Token。'**
  String get flowAWMCNETQQNoTokenHint;

  /// No description provided for @flowQQSaved.
  ///
  /// In zh, this message translates to:
  /// **'QQ 号已保存'**
  String get flowQQSaved;

  /// No description provided for @flowDivingFishOAuthWriteChip.
  ///
  /// In zh, this message translates to:
  /// **'OAuth 读写'**
  String get flowDivingFishOAuthWriteChip;

  /// No description provided for @flowLXNSOAuthChip.
  ///
  /// In zh, this message translates to:
  /// **'OAuth 读写'**
  String get flowLXNSOAuthChip;

  /// No description provided for @flowMultiFishOAuthWriteMissingHint.
  ///
  /// In zh, this message translates to:
  /// **'请先在水鱼账号中完成包含写入权限的 OAuth 授权。'**
  String get flowMultiFishOAuthWriteMissingHint;

  /// No description provided for @flowMultiLxnsOAuthMissingHint.
  ///
  /// In zh, this message translates to:
  /// **'请点击「前往授权」完成落雪 OAuth 授权。'**
  String get flowMultiLxnsOAuthMissingHint;

  /// No description provided for @flowOneCabinetQRForAllSelectedRoute1.
  ///
  /// In zh, this message translates to:
  /// **'所有已选线路 1 来源共用同一张机台二维码，一次读取即可完成同步。'**
  String get flowOneCabinetQRForAllSelectedRoute1;

  /// No description provided for @flowGoAuthorizeDivingFishWrite.
  ///
  /// In zh, this message translates to:
  /// **'前往授权'**
  String get flowGoAuthorizeDivingFishWrite;

  /// No description provided for @flowRecheckAuthorizationStatus.
  ///
  /// In zh, this message translates to:
  /// **'重新检查授权'**
  String get flowRecheckAuthorizationStatus;

  /// No description provided for @flowChangePersonalApiKey.
  ///
  /// In zh, this message translates to:
  /// **'更换个人 API 密钥'**
  String get flowChangePersonalApiKey;

  /// No description provided for @flowClearPersonalApiKey.
  ///
  /// In zh, this message translates to:
  /// **'清除个人 API 密钥'**
  String get flowClearPersonalApiKey;

  /// No description provided for @flowClearPersonalApiKeyConfirm.
  ///
  /// In zh, this message translates to:
  /// **'清除本机保存的落雪个人 API 密钥后，若已开启落雪自动同步，将同时关闭该任务。确定要清除吗？'**
  String get flowClearPersonalApiKeyConfirm;

  /// No description provided for @displayModeTitle.
  ///
  /// In zh, this message translates to:
  /// **'界面模式'**
  String get displayModeTitle;

  /// No description provided for @displayModeStandard.
  ///
  /// In zh, this message translates to:
  /// **'常规模式'**
  String get displayModeStandard;

  /// No description provided for @displayModeSimple.
  ///
  /// In zh, this message translates to:
  /// **'简洁模式'**
  String get displayModeSimple;

  /// No description provided for @displayModeStandardHint.
  ///
  /// In zh, this message translates to:
  /// **'显示全部 5 个标签页、背景装饰、完整说明与动效'**
  String get displayModeStandardHint;

  /// No description provided for @displayModeSimpleHint.
  ///
  /// In zh, this message translates to:
  /// **'隐藏背景装饰、动效与冗余说明，合并游玩页分区并保持紧凑布局'**
  String get displayModeSimpleHint;

  /// No description provided for @simpleModeActiveHint.
  ///
  /// In zh, this message translates to:
  /// **'当前为简洁模式'**
  String get simpleModeActiveHint;

  /// No description provided for @switchToStandardMode.
  ///
  /// In zh, this message translates to:
  /// **'切回常规模式'**
  String get switchToStandardMode;

  /// No description provided for @simpleModeBackgroundHiddenHint.
  ///
  /// In zh, this message translates to:
  /// **'简洁模式下已自动隐藏背景图与装饰图，切回常规模式后恢复原有设置'**
  String get simpleModeBackgroundHiddenHint;

  /// No description provided for @simpleModeCoreFeatures.
  ///
  /// In zh, this message translates to:
  /// **'核心功能'**
  String get simpleModeCoreFeatures;

  /// No description provided for @simpleModeMoreFeatures.
  ///
  /// In zh, this message translates to:
  /// **'更多功能（{count}）'**
  String simpleModeMoreFeatures(int count);

  /// No description provided for @simpleModeMorePages.
  ///
  /// In zh, this message translates to:
  /// **'更多页面'**
  String get simpleModeMorePages;

  /// No description provided for @simpleModeDefaultShortcutsHint.
  ///
  /// In zh, this message translates to:
  /// **'已展示默认常用入口，点击功能右侧星标即可自定义'**
  String get simpleModeDefaultShortcutsHint;

  /// No description provided for @flowBest50EmptySlot.
  ///
  /// In zh, this message translates to:
  /// **'暂无成绩'**
  String get flowBest50EmptySlot;

  /// No description provided for @commentReportSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'举报已提交，感谢反馈'**
  String get commentReportSubmitted;

  /// No description provided for @commentReportAlreadySubmitted.
  ///
  /// In zh, this message translates to:
  /// **'你已举报过该评论'**
  String get commentReportAlreadySubmitted;

  /// No description provided for @rankingHideAnonymous.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽匿名用户'**
  String get rankingHideAnonymous;

  /// No description provided for @rankingHideAnonymousTotalHint.
  ///
  /// In zh, this message translates to:
  /// **'已开启：展示全部非匿名玩家'**
  String get rankingHideAnonymousTotalHint;

  /// No description provided for @rankingHideAnonymousTop100Hint.
  ///
  /// In zh, this message translates to:
  /// **'已开启：展示前 100 名非匿名玩家'**
  String get rankingHideAnonymousTop100Hint;

  /// No description provided for @rankingHideAnonymousDisabledHint.
  ///
  /// In zh, this message translates to:
  /// **'已关闭屏蔽匿名用户'**
  String get rankingHideAnonymousDisabledHint;

  /// No description provided for @best50TieSelectTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择末尾同分谱面'**
  String get best50TieSelectTitle;

  /// No description provided for @best50TieSelectEntry.
  ///
  /// In zh, this message translates to:
  /// **'末尾同分自选'**
  String get best50TieSelectEntry;

  /// No description provided for @best50TieSelectSummary.
  ///
  /// In zh, this message translates to:
  /// **'{label} 共 {total} 首同分，选 {selected} 首入榜'**
  String best50TieSelectSummary(String label, int total, int selected);

  /// No description provided for @best50TieSelectDialogHint.
  ///
  /// In zh, this message translates to:
  /// **'请选择恰好 {count} 首 {label} 谱面组成榜单（已选 {selected}/{count}）'**
  String best50TieSelectDialogHint(int count, String label, int selected);

  /// No description provided for @best50TieCustomizedBadge.
  ///
  /// In zh, this message translates to:
  /// **'已自选'**
  String get best50TieCustomizedBadge;

  /// No description provided for @best50TieResetDefault.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get best50TieResetDefault;

  /// No description provided for @best50TieSelectionFull.
  ///
  /// In zh, this message translates to:
  /// **'已选满 {count} 首，请先取消其他谱面'**
  String best50TieSelectionFull(int count);

  /// No description provided for @best50TieExportSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'末尾同分谱面组成'**
  String get best50TieExportSectionTitle;

  /// No description provided for @best50TieExportSegmentSummary.
  ///
  /// In zh, this message translates to:
  /// **'{segment} · {label}（{selected}/{total}）'**
  String best50TieExportSegmentSummary(
      String segment, String label, int selected, int total);

  /// No description provided for @best50TieSelectAction.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get best50TieSelectAction;

  /// No description provided for @flowSearchLoadingQuotes.
  ///
  /// In zh, this message translates to:
  /// **'搜索加载语录'**
  String get flowSearchLoadingQuotes;

  /// No description provided for @flowNoMatchingLoadingQuotes.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的加载语录'**
  String get flowNoMatchingLoadingQuotes;

  /// No description provided for @songUnlockCondition.
  ///
  /// In zh, this message translates to:
  /// **'解禁条件'**
  String get songUnlockCondition;

  /// No description provided for @songUnlockNone.
  ///
  /// In zh, this message translates to:
  /// **'无需解禁'**
  String get songUnlockNone;

  /// No description provided for @songUnlockRequired.
  ///
  /// In zh, this message translates to:
  /// **'需解禁'**
  String get songUnlockRequired;

  /// No description provided for @songUnlockOpenKaleidGuide.
  ///
  /// In zh, this message translates to:
  /// **'查看万花镜攻略'**
  String get songUnlockOpenKaleidGuide;

  /// No description provided for @favoriteManagerTitle.
  ///
  /// In zh, this message translates to:
  /// **'管理常用功能'**
  String get favoriteManagerTitle;

  /// No description provided for @favoriteManagerSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索功能名称或说明'**
  String get favoriteManagerSearchHint;

  /// No description provided for @favoriteManagerSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已收藏 {count} 项'**
  String favoriteManagerSelectedCount(int count);

  /// No description provided for @favoriteManagerEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'点击此处或前往各分类页管理常用功能'**
  String get favoriteManagerEmptyHint;

  /// No description provided for @favoriteManagerOnlyFavorited.
  ///
  /// In zh, this message translates to:
  /// **'仅看已收藏'**
  String get favoriteManagerOnlyFavorited;

  /// No description provided for @hubGroupCatalogAndData.
  ///
  /// In zh, this message translates to:
  /// **'图鉴与资料'**
  String get hubGroupCatalogAndData;

  /// No description provided for @hubGroupCatalogAndDataSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'更新日历、收藏品与定数分析'**
  String get hubGroupCatalogAndDataSubtitle;

  /// No description provided for @hubGroupVersionAndConstant.
  ///
  /// In zh, this message translates to:
  /// **'版本与定数分析'**
  String get hubGroupVersionAndConstant;

  /// No description provided for @hubGroupVersionAndConstantSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'国服更新对照 · 版本对照 · 定数分布'**
  String get hubGroupVersionAndConstantSubtitle;

  /// No description provided for @hubLibrarySearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索乐曲、别名、谱师或标签'**
  String get hubLibrarySearchHint;

  /// No description provided for @hubScoreBest50AndInsights.
  ///
  /// In zh, this message translates to:
  /// **'Best50 与分析'**
  String get hubScoreBest50AndInsights;

  /// No description provided for @hubScoreAllRankings.
  ///
  /// In zh, this message translates to:
  /// **'全部排行榜'**
  String get hubScoreAllRankings;

  /// No description provided for @hubMoreActionsTooltip.
  ///
  /// In zh, this message translates to:
  /// **'查看详情与收藏'**
  String get hubMoreActionsTooltip;

  /// No description provided for @hubGroupAttendancePrep.
  ///
  /// In zh, this message translates to:
  /// **'出勤常用'**
  String get hubGroupAttendancePrep;

  /// No description provided for @hubGroupAttendancePrepSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'收藏谱面、待玩清单与机厅地图'**
  String get hubGroupAttendancePrepSubtitle;

  /// No description provided for @hubGroupSongPicks.
  ///
  /// In zh, this message translates to:
  /// **'选曲与推荐'**
  String get hubGroupSongPicks;

  /// No description provided for @hubGroupSongPicksSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'每日推荐、吃分与定向挑谱'**
  String get hubGroupSongPicksSubtitle;

  /// No description provided for @hubGroupMorePicks.
  ///
  /// In zh, this message translates to:
  /// **'更多选曲与推荐'**
  String get hubGroupMorePicks;

  /// No description provided for @hubGroupMorePicksSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'随机乐曲 · 出勤转盘 · 标签 / 目标 Rating / 定数区间'**
  String get hubGroupMorePicksSubtitle;

  /// No description provided for @hubGroupArcadeMapsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'全国音游地图 · 全球音游街机地图'**
  String get hubGroupArcadeMapsSubtitle;

  /// No description provided for @hubGroupSoloGuess.
  ///
  /// In zh, this message translates to:
  /// **'单人猜歌'**
  String get hubGroupSoloGuess;

  /// No description provided for @hubGroupSoloGuessSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'文字 · 曲绘 · 音频 · 谱面，共 13 种玩法'**
  String get hubGroupSoloGuessSubtitle;

  /// No description provided for @hubGroupGuessChallenge.
  ///
  /// In zh, this message translates to:
  /// **'猜歌挑战'**
  String get hubGroupGuessChallenge;

  /// No description provided for @hubGroupGuessChallengeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'单人模式、多人联机与游戏设置'**
  String get hubGroupGuessChallengeSubtitle;

  /// No description provided for @hubPillNoClue.
  ///
  /// In zh, this message translates to:
  /// **'无提示'**
  String get hubPillNoClue;

  /// No description provided for @hubPillPartialCover.
  ///
  /// In zh, this message translates to:
  /// **'部分曲绘'**
  String get hubPillPartialCover;

  /// No description provided for @hubGroupAccountAndSync.
  ///
  /// In zh, this message translates to:
  /// **'账号与同步'**
  String get hubGroupAccountAndSync;

  /// No description provided for @hubGroupAccountAndSyncSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'拉取成绩、同步查分器与管理账号'**
  String get hubGroupAccountAndSyncSubtitle;

  /// No description provided for @hubGroupSyncCenterSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看各平台同步统计、多端与自动同步'**
  String get hubGroupSyncCenterSubtitle;

  /// No description provided for @hubPillMultiPlatform.
  ///
  /// In zh, this message translates to:
  /// **'多端'**
  String get hubPillMultiPlatform;

  /// No description provided for @hubGroupAccountAuthSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'绑定与授权 · 注册引导 · 删除账号'**
  String get hubGroupAccountAuthSubtitle;

  /// No description provided for @hubGroupSettingsAndTools.
  ///
  /// In zh, this message translates to:
  /// **'设置与工具'**
  String get hubGroupSettingsAndTools;

  /// No description provided for @hubGroupSettingsAndToolsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'偏好设置、机台工具、数据维护与社区动态'**
  String get hubGroupSettingsAndToolsSubtitle;

  /// No description provided for @hubGroupCabinetAndAwmc.
  ///
  /// In zh, this message translates to:
  /// **'机台数据同步'**
  String get hubGroupCabinetAndAwmc;

  /// No description provided for @hubGroupCabinetAndAwmcSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'曲目游玩次数 · 机台装扮 · 游玩地区与已有收藏品'**
  String get hubGroupCabinetAndAwmcSubtitle;

  /// No description provided for @hubGroupDataAndMaintenance.
  ///
  /// In zh, this message translates to:
  /// **'数据与维护'**
  String get hubGroupDataAndMaintenance;

  /// No description provided for @hubGroupDataAndMaintenanceSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'数据备份 · 缓存管理 · 加载语录 · 状态与日志'**
  String get hubGroupDataAndMaintenanceSubtitle;

  /// No description provided for @hubGroupCommunitySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'最近评论 · 最近评分'**
  String get hubGroupCommunitySubtitle;

  /// No description provided for @hubGroupAboutAndUpdates.
  ///
  /// In zh, this message translates to:
  /// **'关于与更新'**
  String get hubGroupAboutAndUpdates;

  /// No description provided for @hubGroupAboutAndUpdatesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'版本更新、公告与项目反馈'**
  String get hubGroupAboutAndUpdatesSubtitle;

  /// No description provided for @hubGroupAboutAndFeedback.
  ///
  /// In zh, this message translates to:
  /// **'关于与反馈'**
  String get hubGroupAboutAndFeedback;

  /// No description provided for @hubGroupAboutAndFeedbackSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'关于 APP · 官网 · 友链 · QQ 群 · 反馈 · 支持'**
  String get hubGroupAboutAndFeedbackSubtitle;

  /// No description provided for @hubGroupLocalAndPrefs.
  ///
  /// In zh, this message translates to:
  /// **'本地与偏好'**
  String get hubGroupLocalAndPrefs;

  /// No description provided for @hubGroupProjectAndLinks.
  ///
  /// In zh, this message translates to:
  /// **'项目与链接'**
  String get hubGroupProjectAndLinks;

  /// No description provided for @hubGroupDataAndCabinet.
  ///
  /// In zh, this message translates to:
  /// **'数据与机台'**
  String get hubGroupDataAndCabinet;

  /// No description provided for @hubGroupDataAndCabinetSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'成绩刷新、机台数据与 AWMC 查询'**
  String get hubGroupDataAndCabinetSubtitle;

  /// No description provided for @hubGroupAboutAndSupport.
  ///
  /// In zh, this message translates to:
  /// **'关于与支持'**
  String get hubGroupAboutAndSupport;

  /// No description provided for @hubGroupAboutAndSupportSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'版本更新、公告、项目链接与反馈支持'**
  String get hubGroupAboutAndSupportSubtitle;

  /// No description provided for @hubGroupAllBest50Subtitle.
  ///
  /// In zh, this message translates to:
  /// **'当前表现、拟合上限、标签筛选与制图'**
  String get hubGroupAllBest50Subtitle;

  /// No description provided for @hubGroupAllRankingsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'Rating、达成率与特殊玩家榜单'**
  String get hubGroupAllRankingsSubtitle;

  /// No description provided for @errDetails.
  ///
  /// In zh, this message translates to:
  /// **'详情'**
  String get errDetails;

  /// No description provided for @errViewDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看详情'**
  String get errViewDetails;

  /// No description provided for @errCopyDiagnostic.
  ///
  /// In zh, this message translates to:
  /// **'复制排查信息'**
  String get errCopyDiagnostic;

  /// No description provided for @errDiagnosticCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制排查信息，可直接粘贴反馈'**
  String get errDiagnosticCopied;

  /// No description provided for @errTechnicalDetails.
  ///
  /// In zh, this message translates to:
  /// **'技术详情'**
  String get errTechnicalDetails;

  /// No description provided for @errExportFullLogs.
  ///
  /// In zh, this message translates to:
  /// **'导出完整日志'**
  String get errExportFullLogs;

  /// No description provided for @errDiagnosticHint.
  ///
  /// In zh, this message translates to:
  /// **'按以上步骤仍未解决时，反馈请截图此条或点击下方「复制排查信息」'**
  String get errDiagnosticHint;

  /// No description provided for @errNetworkOffline.
  ///
  /// In zh, this message translates to:
  /// **'暂时连接不上服务。'**
  String get errNetworkOffline;

  /// No description provided for @errNetworkTimeout.
  ///
  /// In zh, this message translates to:
  /// **'等待结果的时间过长，暂时没有收到回复。'**
  String get errNetworkTimeout;

  /// No description provided for @errNetworkTls.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法建立安全连接。'**
  String get errNetworkTls;

  /// No description provided for @errNetworkInterrupted.
  ///
  /// In zh, this message translates to:
  /// **'连接中断，暂时无法确认结果。'**
  String get errNetworkInterrupted;

  /// No description provided for @errDataParseFailed.
  ///
  /// In zh, this message translates to:
  /// **'收到的数据格式不符合预期，暂时无法读取。'**
  String get errDataParseFailed;

  /// No description provided for @errFileIoFailed.
  ///
  /// In zh, this message translates to:
  /// **'本地文件读写失败，请检查存储空间与权限'**
  String get errFileIoFailed;

  /// No description provided for @errRateLimited.
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，请稍后再试'**
  String get errRateLimited;

  /// No description provided for @errServerBusy.
  ///
  /// In zh, this message translates to:
  /// **'服务暂时不可用或正在维护，请稍后重试'**
  String get errServerBusy;

  /// No description provided for @errServerInternal.
  ///
  /// In zh, this message translates to:
  /// **'服务器处理请求时出现异常，请稍后重试'**
  String get errServerInternal;

  /// No description provided for @errUnauthorized.
  ///
  /// In zh, this message translates to:
  /// **'登录或授权已失效，请重新登录后再试'**
  String get errUnauthorized;

  /// No description provided for @errForbidden.
  ///
  /// In zh, this message translates to:
  /// **'没有权限执行当前操作'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In zh, this message translates to:
  /// **'请求的资源不存在或已被移除'**
  String get errNotFound;

  /// No description provided for @errExportCanvasNotReady.
  ///
  /// In zh, this message translates to:
  /// **'导出画布尚未就绪，请等待页面加载完成后重试'**
  String get errExportCanvasNotReady;

  /// No description provided for @errExportBoundaryMissing.
  ///
  /// In zh, this message translates to:
  /// **'未能获取导出画布区域，请返回页面后重试'**
  String get errExportBoundaryMissing;

  /// No description provided for @errExportContextLost.
  ///
  /// In zh, this message translates to:
  /// **'导出过程中页面已关闭，请留在当前页面重试'**
  String get errExportContextLost;

  /// No description provided for @errExportNoStorageDir.
  ///
  /// In zh, this message translates to:
  /// **'无法访问导出目录，请检查存储权限和可用空间'**
  String get errExportNoStorageDir;

  /// No description provided for @errExportEncodeFailed.
  ///
  /// In zh, this message translates to:
  /// **'图片编码或像素读取失败，可尝试降低导出分辨率后重试'**
  String get errExportEncodeFailed;

  /// No description provided for @errExportWriteFailed.
  ///
  /// In zh, this message translates to:
  /// **'写入导出文件失败，请检查存储权限与剩余空间'**
  String get errExportWriteFailed;

  /// No description provided for @errSuggestionCheckNetwork.
  ///
  /// In zh, this message translates to:
  /// **'建议：检查 Wi-Fi / 移动网络或关闭异常代理后重试'**
  String get errSuggestionCheckNetwork;

  /// No description provided for @errSuggestionRetryLater.
  ///
  /// In zh, this message translates to:
  /// **'请稍后再试。如果多次失败，反馈时请说明操作步骤和出错时间。'**
  String get errSuggestionRetryLater;

  /// No description provided for @errSuggestionCheckStorage.
  ///
  /// In zh, this message translates to:
  /// **'建议：确认已授予存储权限，且设备剩余空间充足'**
  String get errSuggestionCheckStorage;

  /// No description provided for @errSuggestionReauth.
  ///
  /// In zh, this message translates to:
  /// **'建议：前往账号或授权管理重新登录/重新授权后再试'**
  String get errSuggestionReauth;

  /// No description provided for @errSuggestionContactDev.
  ///
  /// In zh, this message translates to:
  /// **'建议：截图本弹窗或点击「复制排查信息」发送给开发者排查'**
  String get errSuggestionContactDev;

  /// No description provided for @songAvgNoteDensity.
  ///
  /// In zh, this message translates to:
  /// **'平均物量密度'**
  String get songAvgNoteDensity;

  /// No description provided for @flowCouldNotExportP0.
  ///
  /// In zh, this message translates to:
  /// **'{p0}导出失败'**
  String flowCouldNotExportP0(String p0);

  /// No description provided for @songAvgNoteDensityDetail.
  ///
  /// In zh, this message translates to:
  /// **'总物量 {notes} ÷ 参考时长 {duration} = {density} 个/秒\n按当前难度全部音符数与参考时长估算，仅供参考。'**
  String songAvgNoteDensityDetail(
      String notes, String duration, String density);

  /// No description provided for @chartPlayLoadPv.
  ///
  /// In zh, this message translates to:
  /// **'加载 PV 背景'**
  String get chartPlayLoadPv;

  /// No description provided for @chartPlayLoadPvSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'有 PV 时裁剪为圆形判定圈背景播放'**
  String get chartPlayLoadPvSubtitle;

  /// No description provided for @chartPlayDifficultySection.
  ///
  /// In zh, this message translates to:
  /// **'选择谱面难度'**
  String get chartPlayDifficultySection;

  /// No description provided for @chartPlayOptionsSection.
  ///
  /// In zh, this message translates to:
  /// **'播放资源'**
  String get chartPlayOptionsSection;

  /// No description provided for @firstBindTitle.
  ///
  /// In zh, this message translates to:
  /// **'快速绑定查分器账号'**
  String get firstBindTitle;

  /// No description provided for @firstBindSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'任选一个常用查分平台完成绑定，拉取数据后即可查看 Best50 与个人成绩。'**
  String get firstBindSubtitle;

  /// No description provided for @firstBindRecommended.
  ///
  /// In zh, this message translates to:
  /// **'最快捷'**
  String get firstBindRecommended;

  /// No description provided for @firstBindReady.
  ///
  /// In zh, this message translates to:
  /// **'已就绪'**
  String get firstBindReady;

  /// No description provided for @firstBindNeedAuth.
  ///
  /// In zh, this message translates to:
  /// **'已登录 · 待授权'**
  String get firstBindNeedAuth;

  /// No description provided for @firstBindAwmcDesc.
  ///
  /// In zh, this message translates to:
  /// **'通过 AWMC 论坛 OAuth 授权自动识别绑定的 QQ 邮箱即可查询与同步成绩。'**
  String get firstBindAwmcDesc;

  /// No description provided for @firstBindFishDesc.
  ///
  /// In zh, this message translates to:
  /// **'通过水鱼账号中心一键 OAuth 授权登录，无需输入水鱼密码，即可拉取与同步成绩。'**
  String get firstBindFishDesc;

  /// No description provided for @firstBindLxnsDesc.
  ///
  /// In zh, this message translates to:
  /// **'通过落雪查分器一键 OAuth 授权，切回应用自动保存并续期（仍保留手动授权码备用）。'**
  String get firstBindLxnsDesc;

  /// No description provided for @firstBindActionLink.
  ///
  /// In zh, this message translates to:
  /// **'去绑定'**
  String get firstBindActionLink;

  /// No description provided for @firstBindActionEdit.
  ///
  /// In zh, this message translates to:
  /// **'修改'**
  String get firstBindActionEdit;

  /// No description provided for @firstBindActionSignIn.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get firstBindActionSignIn;

  /// No description provided for @firstBindActionAuthorize.
  ///
  /// In zh, this message translates to:
  /// **'去授权'**
  String get firstBindActionAuthorize;

  /// No description provided for @firstBindActionReauthorize.
  ///
  /// In zh, this message translates to:
  /// **'重新授权'**
  String get firstBindActionReauthorize;

  /// No description provided for @firstBindActionAuthStatus.
  ///
  /// In zh, this message translates to:
  /// **'授权状态'**
  String get firstBindActionAuthStatus;

  /// No description provided for @firstBindSelectedForPull.
  ///
  /// In zh, this message translates to:
  /// **'已选拉取'**
  String get firstBindSelectedForPull;

  /// No description provided for @firstBindTapToSelectSource.
  ///
  /// In zh, this message translates to:
  /// **'点击已绑定卡片可勾选或取消，支持一次拉取多个平台数据'**
  String get firstBindTapToSelectSource;

  /// No description provided for @firstBindNoAccountTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有查分器账号？'**
  String get firstBindNoAccountTitle;

  /// No description provided for @firstBindNoAccountSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看水鱼、落雪与 AWMC NET 的注册与配置引导'**
  String get firstBindNoAccountSubtitle;

  /// No description provided for @firstBindLaterHint.
  ///
  /// In zh, this message translates to:
  /// **'之后可随时在「我的 → 账号与授权 → 绑定与授权管理」或「切换账号」管理多账号与机台身份。'**
  String get firstBindLaterHint;

  /// No description provided for @firstBindFishAuthPrompt.
  ///
  /// In zh, this message translates to:
  /// **'请点击上方水鱼入口完成水鱼 OAuth 授权后再拉取数据。'**
  String get firstBindFishAuthPrompt;

  /// No description provided for @firstBindPullAndEnter.
  ///
  /// In zh, this message translates to:
  /// **'拉取 {source} 数据并进入'**
  String firstBindPullAndEnter(String source);

  /// No description provided for @firstBindPullMultipleAndEnter.
  ///
  /// In zh, this message translates to:
  /// **'一次拉取 {count} 个平台数据并进入'**
  String firstBindPullMultipleAndEnter(int count);

  /// No description provided for @firstBindSelectSourceToPull.
  ///
  /// In zh, this message translates to:
  /// **'请至少勾选一个平台'**
  String get firstBindSelectSourceToPull;

  /// No description provided for @firstBindPartialFailure.
  ///
  /// In zh, this message translates to:
  /// **'已完成 {succeeded}/{total} 个平台拉取，以下平台失败：{failed}'**
  String firstBindPartialFailure(int succeeded, int total, String failed);

  /// No description provided for @firstBindSkipPullEnter.
  ///
  /// In zh, this message translates to:
  /// **'跳过拉取，直接进入首页'**
  String get firstBindSkipPullEnter;

  /// No description provided for @firstBindSkipForNow.
  ///
  /// In zh, this message translates to:
  /// **'暂不绑定，先逛逛'**
  String get firstBindSkipForNow;

  /// No description provided for @chartPlayPreparingPv.
  ///
  /// In zh, this message translates to:
  /// **'正在准备 PV…'**
  String get chartPlayPreparingPv;

  /// No description provided for @chartPlayInitializingPv.
  ///
  /// In zh, this message translates to:
  /// **'正在初始化 PV 画面…'**
  String get chartPlayInitializingPv;

  /// No description provided for @chartPlayPvReady.
  ///
  /// In zh, this message translates to:
  /// **'PV 已就绪'**
  String get chartPlayPvReady;

  /// No description provided for @chartPlayPvUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'暂无可用 PV，将使用曲绘背景'**
  String get chartPlayPvUnavailable;

  /// No description provided for @chartPlayWaitingForPv.
  ///
  /// In zh, this message translates to:
  /// **'谱面与音源已就绪，正在等待 PV 加载…'**
  String get chartPlayWaitingForPv;

  /// No description provided for @chartPlayAudioLoadFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'音源加载失败，当前仅播放正解音'**
  String get chartPlayAudioLoadFailedHint;

  /// No description provided for @chartPlayPvLoadFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'PV 加载失败，已切换曲绘背景'**
  String get chartPlayPvLoadFailedHint;

  /// No description provided for @chartPlayPvStreamingFallback.
  ///
  /// In zh, this message translates to:
  /// **'正在切换流式加载 PV…'**
  String get chartPlayPvStreamingFallback;

  /// No description provided for @chartMetronomeSpeed.
  ///
  /// In zh, this message translates to:
  /// **'节拍器流速'**
  String get chartMetronomeSpeed;

  /// No description provided for @awmcLastFetchedTime.
  ///
  /// In zh, this message translates to:
  /// **'上次获取：{time}'**
  String awmcLastFetchedTime(String time);

  /// No description provided for @lxnsNoteStyleCreditDetails.
  ///
  /// In zh, this message translates to:
  /// **'街机还原 NOTE 样式与绘制比例参考（MIT）'**
  String get lxnsNoteStyleCreditDetails;

  /// No description provided for @chartPlayLxnsNoteStyleCreditPill.
  ///
  /// In zh, this message translates to:
  /// **'NOTE 样式参考 落雪咖啡屋 · MIT'**
  String get chartPlayLxnsNoteStyleCreditPill;

  /// No description provided for @chartPlayCellularPvBanner.
  ///
  /// In zh, this message translates to:
  /// **'当前正在使用移动数据，下载 PV 视频将消耗较多流量'**
  String get chartPlayCellularPvBanner;

  /// No description provided for @chartPlayCellularPvDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'移动数据流量提醒'**
  String get chartPlayCellularPvDialogTitle;

  /// No description provided for @chartPlayCellularPvDialogBody.
  ///
  /// In zh, this message translates to:
  /// **'当前正在使用移动数据，该曲目的 PV 尚未缓存，下载 PV 将消耗较多移动数据流量，是否继续？'**
  String get chartPlayCellularPvDialogBody;

  /// No description provided for @chartPlayCellularContinueDownload.
  ///
  /// In zh, this message translates to:
  /// **'继续下载'**
  String get chartPlayCellularContinueDownload;

  /// No description provided for @chartPlayCellularEnterWithoutPv.
  ///
  /// In zh, this message translates to:
  /// **'不加载 PV 直接进入'**
  String get chartPlayCellularEnterWithoutPv;

  /// No description provided for @videoExportPvNeedDownloadTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要下载 PV'**
  String get videoExportPvNeedDownloadTitle;

  /// No description provided for @videoExportPvNeedDownloadBody.
  ///
  /// In zh, this message translates to:
  /// **'当前曲目的 PV 尚未下载到本地，需要先下载后才能作为视频导出背景。'**
  String get videoExportPvNeedDownloadBody;

  /// No description provided for @videoExportPvCellularWarning.
  ///
  /// In zh, this message translates to:
  /// **'检测到当前正在使用移动数据，下载 PV 将消耗较多流量，请留意流量使用。'**
  String get videoExportPvCellularWarning;

  /// No description provided for @videoExportPvDownloadAction.
  ///
  /// In zh, this message translates to:
  /// **'下载 PV'**
  String get videoExportPvDownloadAction;

  /// No description provided for @videoExportPvDownloading.
  ///
  /// In zh, this message translates to:
  /// **'正在下载 PV…'**
  String get videoExportPvDownloading;

  /// No description provided for @videoExportPvDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'PV 下载失败，请稍后重试'**
  String get videoExportPvDownloadFailed;

  /// No description provided for @videoExportPvNotAvailable.
  ///
  /// In zh, this message translates to:
  /// **'该曲目暂无可用 PV'**
  String get videoExportPvNotAvailable;

  /// No description provided for @songSearchScope.
  ///
  /// In zh, this message translates to:
  /// **'搜索范围'**
  String get songSearchScope;

  /// No description provided for @songSearchScopeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get songSearchScopeAll;

  /// No description provided for @songSearchScopeTitleAndAlias.
  ///
  /// In zh, this message translates to:
  /// **'歌名与别名'**
  String get songSearchScopeTitleAndAlias;

  /// No description provided for @songSearchScopeTitleOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅歌名'**
  String get songSearchScopeTitleOnly;

  /// No description provided for @songSearchScopeAliasOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅别名'**
  String get songSearchScopeAliasOnly;

  /// No description provided for @songSearchHintTitleAndAlias.
  ///
  /// In zh, this message translates to:
  /// **'按歌名或别名搜索'**
  String get songSearchHintTitleAndAlias;

  /// No description provided for @songSearchHintAliasOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅按别名搜索'**
  String get songSearchHintAliasOnly;

  /// No description provided for @favoriteSortCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义排序'**
  String get favoriteSortCustom;

  /// No description provided for @favoriteReorderMode.
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get favoriteReorderMode;

  /// No description provided for @favoriteReorderDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get favoriteReorderDone;

  /// No description provided for @favoriteReorderHint.
  ///
  /// In zh, this message translates to:
  /// **'拖动右侧手柄或长按卡片、点击序号、使用排序按钮调整顺序'**
  String get favoriteReorderHint;

  /// No description provided for @favoriteMoveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移'**
  String get favoriteMoveUp;

  /// No description provided for @favoriteMoveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移'**
  String get favoriteMoveDown;

  /// No description provided for @favoriteMoveToTop.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get favoriteMoveToTop;

  /// No description provided for @favoriteMoveToBottom.
  ///
  /// In zh, this message translates to:
  /// **'置底'**
  String get favoriteMoveToBottom;

  /// No description provided for @favoriteMoveToIndex.
  ///
  /// In zh, this message translates to:
  /// **'输入序号'**
  String get favoriteMoveToIndex;

  /// No description provided for @favoriteSwapMode.
  ///
  /// In zh, this message translates to:
  /// **'点选交换'**
  String get favoriteSwapMode;

  /// No description provided for @favoriteSwapHintIdle.
  ///
  /// In zh, this message translates to:
  /// **'点击第一项以开始交换位置'**
  String get favoriteSwapHintIdle;

  /// No description provided for @favoriteSwapHintSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选中第 {position} 项，点击另一项完成交换'**
  String favoriteSwapHintSelected(String position);

  /// No description provided for @favoriteSwapCompleted.
  ///
  /// In zh, this message translates to:
  /// **'已交换位置'**
  String get favoriteSwapCompleted;

  /// No description provided for @favoriteMoveIndexDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'移动到指定序号'**
  String get favoriteMoveIndexDialogTitle;

  /// No description provided for @favoriteMoveIndexDialogHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入 1 到 {max} 之间的序号'**
  String favoriteMoveIndexDialogHint(String max);

  /// No description provided for @favoriteMoveIndexInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入 1～{max} 的有效整数'**
  String favoriteMoveIndexInvalid(String max);

  /// No description provided for @favoriteReorderUnavailableEmpty.
  ///
  /// In zh, this message translates to:
  /// **'至少需要 2 项才能调整顺序'**
  String get favoriteReorderUnavailableEmpty;

  /// No description provided for @flowPlateTargetGoal.
  ///
  /// In zh, this message translates to:
  /// **'达成目标'**
  String get flowPlateTargetGoal;

  /// No description provided for @flowPlateRuleFullCombo.
  ///
  /// In zh, this message translates to:
  /// **'全曲 FC 及以上'**
  String get flowPlateRuleFullCombo;

  /// No description provided for @flowPlateRuleAllPerfect.
  ///
  /// In zh, this message translates to:
  /// **'全曲 AP 及以上'**
  String get flowPlateRuleAllPerfect;

  /// No description provided for @flowPlateRuleFullSyncDx.
  ///
  /// In zh, this message translates to:
  /// **'全曲 FDX 及以上'**
  String get flowPlateRuleFullSyncDx;

  /// No description provided for @flowPlateRuleClear80.
  ///
  /// In zh, this message translates to:
  /// **'CLEAR ≥ 80%'**
  String get flowPlateRuleClear80;

  /// No description provided for @flowPlateRuleAdvanced.
  ///
  /// In zh, this message translates to:
  /// **'进阶目标'**
  String get flowPlateRuleAdvanced;

  /// No description provided for @flowPlateRuleUnofficialShin.
  ///
  /// In zh, this message translates to:
  /// **'非官方牌子 · 沿用真神曲目'**
  String get flowPlateRuleUnofficialShin;

  /// No description provided for @flowViewPlateProgress.
  ///
  /// In zh, this message translates to:
  /// **'查看牌子进度'**
  String get flowViewPlateProgress;

  /// No description provided for @flowPressBackAgainToExitApp.
  ///
  /// In zh, this message translates to:
  /// **'再次返回退出 ChiffonMai'**
  String get flowPressBackAgainToExitApp;

  /// No description provided for @flowSwitchToUtage.
  ///
  /// In zh, this message translates to:
  /// **'切换 UTAGE'**
  String get flowSwitchToUtage;

  /// No description provided for @flowSwitchChartVersion.
  ///
  /// In zh, this message translates to:
  /// **'切换谱面版本'**
  String get flowSwitchChartVersion;

  /// No description provided for @flowCurrentChart.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get flowCurrentChart;

  /// No description provided for @songLocalAliasAddHint.
  ///
  /// In zh, this message translates to:
  /// **'输入新的本地别名'**
  String get songLocalAliasAddHint;

  /// No description provided for @songLocalAliasAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get songLocalAliasAdd;

  /// No description provided for @songLocalAliasEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无本地别名，可在上方添加'**
  String get songLocalAliasEmpty;

  /// No description provided for @songLocalAliasCount.
  ///
  /// In zh, this message translates to:
  /// **'已添加 {count} / {max}'**
  String songLocalAliasCount(String count, String max);

  /// No description provided for @songLocalAliasDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'该本地别名已存在'**
  String get songLocalAliasDuplicate;

  /// No description provided for @songLocalAliasLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'每首歌曲最多添加 {max} 个本地别名'**
  String songLocalAliasLimitReached(String max);

  /// No description provided for @songLocalAliasManageSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'管理该歌曲的本机别名（当前 {count} 个）'**
  String songLocalAliasManageSubtitle(String count);

  /// No description provided for @songLocalAliasEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑别名'**
  String get songLocalAliasEdit;

  /// No description provided for @songLocalAliasDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除别名'**
  String get songLocalAliasDelete;

  /// No description provided for @songLocalAliasEmptyInput.
  ///
  /// In zh, this message translates to:
  /// **'别名不能为空'**
  String get songLocalAliasEmptyInput;

  /// No description provided for @awmcNetSyncChartHistory.
  ///
  /// In zh, this message translates to:
  /// **'从 AWMC NET 云端同步'**
  String get awmcNetSyncChartHistory;

  /// No description provided for @awmcNetSyncChartHistoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'AWMC NET 暂无该谱面的云端历史'**
  String get awmcNetSyncChartHistoryEmpty;

  /// No description provided for @awmcNetSyncChartHistoryAdded.
  ///
  /// In zh, this message translates to:
  /// **'已从 AWMC NET 同步，新增 {count} 条记录'**
  String awmcNetSyncChartHistoryAdded(String count);

  /// No description provided for @awmcNetSyncChartHistoryUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'云端历史已是最新（共 {count} 条）'**
  String awmcNetSyncChartHistoryUpToDate(String count);

  /// No description provided for @announcementPinned.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get announcementPinned;

  /// No description provided for @announcementPinnedTitle.
  ///
  /// In zh, this message translates to:
  /// **'置顶公告'**
  String get announcementPinnedTitle;

  /// No description provided for @announcementTitle.
  ///
  /// In zh, this message translates to:
  /// **'公告'**
  String get announcementTitle;

  /// No description provided for @announcementMarkAllRead.
  ///
  /// In zh, this message translates to:
  /// **'全部已读'**
  String get announcementMarkAllRead;

  /// No description provided for @announcementMarkedAllRead.
  ///
  /// In zh, this message translates to:
  /// **'已全部标为已读'**
  String get announcementMarkedAllRead;

  /// No description provided for @announcementViewDetail.
  ///
  /// In zh, this message translates to:
  /// **'查看详情'**
  String get announcementViewDetail;

  /// No description provided for @announcementLastUpdated.
  ///
  /// In zh, this message translates to:
  /// **'最后更新 {time}'**
  String announcementLastUpdated(String time);

  /// No description provided for @announcementRelativeJustNow.
  ///
  /// In zh, this message translates to:
  /// **'刚刚'**
  String get announcementRelativeJustNow;

  /// No description provided for @announcementRelativeMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟前'**
  String announcementRelativeMinutesAgo(String count);

  /// No description provided for @announcementRelativeHoursAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 小时前'**
  String announcementRelativeHoursAgo(String count);

  /// No description provided for @announcementRelativeDaysAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 天前'**
  String announcementRelativeDaysAgo(String count);

  /// No description provided for @displayScaleSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'界面缩放'**
  String get displayScaleSectionTitle;

  /// No description provided for @displayScaleTitle.
  ///
  /// In zh, this message translates to:
  /// **'统一手机端界面比例'**
  String get displayScaleTitle;

  /// No description provided for @displayScaleHint.
  ///
  /// In zh, this message translates to:
  /// **'按标准手机宽度（360dp）等比适配各机型，避免在大屏或高密度手机上界面偏小；关闭后跟随系统原生尺寸（平板与横屏不受影响）。'**
  String get displayScaleHint;

  /// No description provided for @collectionOwnedBadge.
  ///
  /// In zh, this message translates to:
  /// **'已持有'**
  String get collectionOwnedBadge;

  /// No description provided for @collectionOwnedFilterOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅看已持有'**
  String get collectionOwnedFilterOnly;

  /// No description provided for @collectionOwnedStatusOwned.
  ///
  /// In zh, this message translates to:
  /// **'已持有该收藏品'**
  String get collectionOwnedStatusOwned;

  /// No description provided for @collectionOwnedStatusNotOwned.
  ///
  /// In zh, this message translates to:
  /// **'暂未持有该收藏品'**
  String get collectionOwnedStatusNotOwned;

  /// No description provided for @collectionOwnedStatusUnsynced.
  ///
  /// In zh, this message translates to:
  /// **'持有状态未同步'**
  String get collectionOwnedStatusUnsynced;

  /// No description provided for @collectionOwnedUnsyncedHint.
  ///
  /// In zh, this message translates to:
  /// **'同步已有收藏品后即可在此查看是否持有'**
  String get collectionOwnedUnsyncedHint;

  /// No description provided for @collectionOwnedSyncedAt.
  ///
  /// In zh, this message translates to:
  /// **'同步于 {time}'**
  String collectionOwnedSyncedAt(String time);

  /// No description provided for @collectionOwnedSyncAction.
  ///
  /// In zh, this message translates to:
  /// **'去同步'**
  String get collectionOwnedSyncAction;

  /// No description provided for @collectionOwnedResyncAction.
  ///
  /// In zh, this message translates to:
  /// **'更新'**
  String get collectionOwnedResyncAction;

  /// No description provided for @ratingApBonusOption.
  ///
  /// In zh, this message translates to:
  /// **'AP / AP+（RA +1）'**
  String get ratingApBonusOption;

  /// No description provided for @ratingApBonusFormulaHint.
  ///
  /// In zh, this message translates to:
  /// **'单曲 Rating = 定数 × 乘数 × 达成率（向下取整）+ 1（AP / AP+）'**
  String get ratingApBonusFormulaHint;

  /// No description provided for @ratingApBonusOpportunity.
  ///
  /// In zh, this message translates to:
  /// **'达成 AP / AP+ 即可{action} {best}'**
  String ratingApBonusOpportunity(String action, String best);

  /// No description provided for @ratingApBonusTableNote.
  ///
  /// In zh, this message translates to:
  /// **'当前规则下 AP / AP+ 成绩额外 +1 Rating'**
  String get ratingApBonusTableNote;

  /// No description provided for @nextPlayTargetOptional.
  ///
  /// In zh, this message translates to:
  /// **'目标达成率（可选）'**
  String get nextPlayTargetOptional;

  /// No description provided for @nextPlayTargetRangeError.
  ///
  /// In zh, this message translates to:
  /// **'请输入 0~{p0}% 之间的目标达成率'**
  String nextPlayTargetRangeError(String p0);

  /// No description provided for @nextPlayInitialScore.
  ///
  /// In zh, this message translates to:
  /// **'加入时 {p0}%'**
  String nextPlayInitialScore(String p0);

  /// No description provided for @nextPlayTargetScore.
  ///
  /// In zh, this message translates to:
  /// **'目标 {p0}%'**
  String nextPlayTargetScore(String p0);

  /// No description provided for @nextPlayCurrentScore.
  ///
  /// In zh, this message translates to:
  /// **'当前 {p0}%'**
  String nextPlayCurrentScore(String p0);

  /// No description provided for @nextPlayRemainingScore.
  ///
  /// In zh, this message translates to:
  /// **'还差 {p0}%'**
  String nextPlayRemainingScore(String p0);

  /// No description provided for @nextPlayTargetReached.
  ///
  /// In zh, this message translates to:
  /// **'已达成目标'**
  String get nextPlayTargetReached;

  /// No description provided for @featureReportFeedbackAndWishesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'上报问题、功能许愿与查看实时处理进度'**
  String get featureReportFeedbackAndWishesSubtitle;

  /// No description provided for @issueBoardSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'公开反馈追踪 · 实时同步处理进度'**
  String get issueBoardSubtitle;

  /// No description provided for @issueNewButton.
  ///
  /// In zh, this message translates to:
  /// **'提交反馈 / 许愿'**
  String get issueNewButton;

  /// No description provided for @issueSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索标题、正文或 #编号'**
  String get issueSearchHint;

  /// No description provided for @issueStatsOpen.
  ///
  /// In zh, this message translates to:
  /// **'待处理'**
  String get issueStatsOpen;

  /// No description provided for @issueStatsWorking.
  ///
  /// In zh, this message translates to:
  /// **'处理中'**
  String get issueStatsWorking;

  /// No description provided for @issueStatsResolved.
  ///
  /// In zh, this message translates to:
  /// **'已解决'**
  String get issueStatsResolved;

  /// No description provided for @issueStatsTotal.
  ///
  /// In zh, this message translates to:
  /// **'总计'**
  String get issueStatsTotal;

  /// No description provided for @issueStatusOpen.
  ///
  /// In zh, this message translates to:
  /// **'待处理'**
  String get issueStatusOpen;

  /// No description provided for @issueStatusTriaging.
  ///
  /// In zh, this message translates to:
  /// **'已确认'**
  String get issueStatusTriaging;

  /// No description provided for @issueStatusInProgress.
  ///
  /// In zh, this message translates to:
  /// **'处理中'**
  String get issueStatusInProgress;

  /// No description provided for @issueStatusResolved.
  ///
  /// In zh, this message translates to:
  /// **'已解决'**
  String get issueStatusResolved;

  /// No description provided for @issueStatusClosed.
  ///
  /// In zh, this message translates to:
  /// **'已关闭'**
  String get issueStatusClosed;

  /// No description provided for @issueTypeBug.
  ///
  /// In zh, this message translates to:
  /// **'问题上报'**
  String get issueTypeBug;

  /// No description provided for @issueTypeFeature.
  ///
  /// In zh, this message translates to:
  /// **'功能许愿'**
  String get issueTypeFeature;

  /// No description provided for @issueTypeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他建议'**
  String get issueTypeOther;

  /// No description provided for @issueFilterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get issueFilterAll;

  /// No description provided for @issueFilterActive.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get issueFilterActive;

  /// No description provided for @issueFilterMine.
  ///
  /// In zh, this message translates to:
  /// **'我的提交'**
  String get issueFilterMine;

  /// No description provided for @issueSortUpdated.
  ///
  /// In zh, this message translates to:
  /// **'最新更新'**
  String get issueSortUpdated;

  /// No description provided for @issueSortVotes.
  ///
  /// In zh, this message translates to:
  /// **'最多同求'**
  String get issueSortVotes;

  /// No description provided for @issueSortNewest.
  ///
  /// In zh, this message translates to:
  /// **'最新提交'**
  String get issueSortNewest;

  /// No description provided for @issueLabelSync.
  ///
  /// In zh, this message translates to:
  /// **'成绩同步'**
  String get issueLabelSync;

  /// No description provided for @issueLabelUi.
  ///
  /// In zh, this message translates to:
  /// **'界面交互'**
  String get issueLabelUi;

  /// No description provided for @issueLabelScore.
  ///
  /// In zh, this message translates to:
  /// **'查分统计'**
  String get issueLabelScore;

  /// No description provided for @issueLabelChart.
  ///
  /// In zh, this message translates to:
  /// **'谱面播放'**
  String get issueLabelChart;

  /// No description provided for @issueLabelLibrary.
  ///
  /// In zh, this message translates to:
  /// **'曲库资料'**
  String get issueLabelLibrary;

  /// No description provided for @issueLabelCommunity.
  ///
  /// In zh, this message translates to:
  /// **'社区互动'**
  String get issueLabelCommunity;

  /// No description provided for @issueLabelUpdate.
  ///
  /// In zh, this message translates to:
  /// **'更新安装'**
  String get issueLabelUpdate;

  /// No description provided for @issueLabelPerformance.
  ///
  /// In zh, this message translates to:
  /// **'性能流畅'**
  String get issueLabelPerformance;

  /// No description provided for @issueEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配的反馈或许愿'**
  String get issueEmptyTitle;

  /// No description provided for @issueEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点右下角即可快速上报问题或许个愿'**
  String get issueEmptySubtitle;

  /// No description provided for @issuePinned.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get issuePinned;

  /// No description provided for @issueHiddenTag.
  ///
  /// In zh, this message translates to:
  /// **'已隐藏'**
  String get issueHiddenTag;

  /// No description provided for @issueTargetVersionBadge.
  ///
  /// In zh, this message translates to:
  /// **'计划 {p0}'**
  String issueTargetVersionBadge(String p0);

  /// No description provided for @issueLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get issueLoadMore;

  /// No description provided for @issueCreateTitle.
  ///
  /// In zh, this message translates to:
  /// **'提交反馈 / 功能许愿'**
  String get issueCreateTitle;

  /// No description provided for @issueTitleLabel.
  ///
  /// In zh, this message translates to:
  /// **'标题（必填）'**
  String get issueTitleLabel;

  /// No description provided for @issueTitleHint.
  ///
  /// In zh, this message translates to:
  /// **'简明概括问题或许愿（3–120 字）'**
  String get issueTitleHint;

  /// No description provided for @issueBodyLabel.
  ///
  /// In zh, this message translates to:
  /// **'详细描述（必填）'**
  String get issueBodyLabel;

  /// No description provided for @issueBodyHintBug.
  ///
  /// In zh, this message translates to:
  /// **'描述复现步骤、实际表现与期望结果'**
  String get issueBodyHintBug;

  /// No description provided for @issueBodyHintFeature.
  ///
  /// In zh, this message translates to:
  /// **'描述使用场景与期望效果（高同求优先排期）'**
  String get issueBodyHintFeature;

  /// No description provided for @issueBodyHintOther.
  ///
  /// In zh, this message translates to:
  /// **'写下使用体验、文案修正或其他建议'**
  String get issueBodyHintOther;

  /// No description provided for @issueLabelsTitle.
  ///
  /// In zh, this message translates to:
  /// **'相关模块（可选，最多 3 个）'**
  String get issueLabelsTitle;

  /// No description provided for @issueIdentityTitle.
  ///
  /// In zh, this message translates to:
  /// **'提交信息'**
  String get issueIdentityTitle;

  /// No description provided for @issueIdentityLoggedIn.
  ///
  /// In zh, this message translates to:
  /// **'将以「{p0}」身份提交'**
  String issueIdentityLoggedIn(String p0);

  /// No description provided for @issueIdentityAnonymousHint.
  ///
  /// In zh, this message translates to:
  /// **'可选昵称（留空为匿名玩家）'**
  String get issueIdentityAnonymousHint;

  /// No description provided for @issueContactLabel.
  ///
  /// In zh, this message translates to:
  /// **'私密联系方式（可选，仅开发者可见）'**
  String get issueContactLabel;

  /// No description provided for @issueContactHint.
  ///
  /// In zh, this message translates to:
  /// **'QQ / 邮箱，仅开发者可见'**
  String get issueContactHint;

  /// No description provided for @issueEnvToggleTitle.
  ///
  /// In zh, this message translates to:
  /// **'附带应用版本与系统信息'**
  String get issueEnvToggleTitle;

  /// No description provided for @issueSubmitButton.
  ///
  /// In zh, this message translates to:
  /// **'提交到公开看板'**
  String get issueSubmitButton;

  /// No description provided for @issueSubmitSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已提交，编号 #{p0}'**
  String issueSubmitSuccess(String p0);

  /// No description provided for @issueTitleTooShort.
  ///
  /// In zh, this message translates to:
  /// **'标题至少需要 3 个字符'**
  String get issueTitleTooShort;

  /// No description provided for @issueBodyTooShort.
  ///
  /// In zh, this message translates to:
  /// **'详细描述至少需要 5 个字符'**
  String get issueBodyTooShort;

  /// No description provided for @issueUpvoteAction.
  ///
  /// In zh, this message translates to:
  /// **'同求 / 我也遇到'**
  String get issueUpvoteAction;

  /// No description provided for @issueUpvotedAction.
  ///
  /// In zh, this message translates to:
  /// **'已同求'**
  String get issueUpvotedAction;

  /// No description provided for @issueOfficialBadge.
  ///
  /// In zh, this message translates to:
  /// **'开发者'**
  String get issueOfficialBadge;

  /// No description provided for @issueAuthorBadge.
  ///
  /// In zh, this message translates to:
  /// **'提交者'**
  String get issueAuthorBadge;

  /// No description provided for @issueAuthorClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭此反馈'**
  String get issueAuthorClose;

  /// No description provided for @issueAuthorReopen.
  ///
  /// In zh, this message translates to:
  /// **'重新打开'**
  String get issueAuthorReopen;

  /// No description provided for @issueAuthorCloseConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认关闭此反馈？'**
  String get issueAuthorCloseConfirmTitle;

  /// No description provided for @issueAuthorCloseConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'关闭后仍可随时在此页面重新打开。'**
  String get issueAuthorCloseConfirmBody;

  /// No description provided for @issueEventStatusChanged.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 将状态更新为「{p1}」'**
  String issueEventStatusChanged(String p0, String p1);

  /// No description provided for @issueEventVersionSet.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 设置计划版本为 {p1}'**
  String issueEventVersionSet(String p0, String p1);

  /// No description provided for @issueEventVersionCleared.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 移除了计划版本'**
  String issueEventVersionCleared(String p0);

  /// No description provided for @issueEventPinned.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 置顶了此反馈'**
  String issueEventPinned(String p0);

  /// No description provided for @issueEventUnpinned.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 取消了置顶'**
  String issueEventUnpinned(String p0);

  /// No description provided for @issueEventClosedByAuthor.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 关闭了此反馈'**
  String issueEventClosedByAuthor(String p0);

  /// No description provided for @issueEventReopened.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 重新打开了此反馈'**
  String issueEventReopened(String p0);

  /// No description provided for @issueCommentHint.
  ///
  /// In zh, this message translates to:
  /// **'写下回复或补充细节…'**
  String get issueCommentHint;

  /// No description provided for @issueCommentEmptyTip.
  ///
  /// In zh, this message translates to:
  /// **'还没有人讨论，来发表第一条回复吧'**
  String get issueCommentEmptyTip;

  /// No description provided for @issueFallbackSurvey.
  ///
  /// In zh, this message translates to:
  /// **'备用问卷反馈'**
  String get issueFallbackSurvey;

  /// No description provided for @issueAdminMode.
  ///
  /// In zh, this message translates to:
  /// **'开发者管理模式'**
  String get issueAdminMode;

  /// No description provided for @issueAdminModeActiveBanner.
  ///
  /// In zh, this message translates to:
  /// **'开发者管理模式已开启，可直接处理进度与官方回复'**
  String get issueAdminModeActiveBanner;

  /// No description provided for @issueAdminModeExit.
  ///
  /// In zh, this message translates to:
  /// **'退出管理'**
  String get issueAdminModeExit;

  /// No description provided for @issueAdminKeyTitle.
  ///
  /// In zh, this message translates to:
  /// **'解锁开发者管理模式'**
  String get issueAdminKeyTitle;

  /// No description provided for @issueAdminKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入服务端 ADMIN_API_KEY'**
  String get issueAdminKeyHint;

  /// No description provided for @issueAdminKeyUnlocked.
  ///
  /// In zh, this message translates to:
  /// **'已解锁开发者管理模式'**
  String get issueAdminKeyUnlocked;

  /// No description provided for @issueAdminKeyCleared.
  ///
  /// In zh, this message translates to:
  /// **'已退出开发者管理模式'**
  String get issueAdminKeyCleared;

  /// No description provided for @issueAdminActionButton.
  ///
  /// In zh, this message translates to:
  /// **'开发者处理'**
  String get issueAdminActionButton;

  /// No description provided for @issueAdminPanelTitle.
  ///
  /// In zh, this message translates to:
  /// **'处理反馈 #{p0}'**
  String issueAdminPanelTitle(String p0);

  /// No description provided for @issueAdminTargetVersionLabel.
  ///
  /// In zh, this message translates to:
  /// **'目标修复 / 上线版本（可选）'**
  String get issueAdminTargetVersionLabel;

  /// No description provided for @issueAdminTargetVersionHint.
  ///
  /// In zh, this message translates to:
  /// **'例如 v3.1.2，留空表示不指定'**
  String get issueAdminTargetVersionHint;

  /// No description provided for @issueAdminNoteLabel.
  ///
  /// In zh, this message translates to:
  /// **'进度说明（可选，记入时间线）'**
  String get issueAdminNoteLabel;

  /// No description provided for @issueAdminNoteHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：已定位原因，预计下个版本修复'**
  String get issueAdminNoteHint;

  /// No description provided for @issueAdminPinLabel.
  ///
  /// In zh, this message translates to:
  /// **'置顶展示'**
  String get issueAdminPinLabel;

  /// No description provided for @issueAdminHideLabel.
  ///
  /// In zh, this message translates to:
  /// **'隐藏此反馈（仅管理员可见）'**
  String get issueAdminHideLabel;

  /// No description provided for @issueAdminSave.
  ///
  /// In zh, this message translates to:
  /// **'保存处理状态'**
  String get issueAdminSave;

  /// No description provided for @issueAdminDelete.
  ///
  /// In zh, this message translates to:
  /// **'彻底删除'**
  String get issueAdminDelete;

  /// No description provided for @issueAdminDeleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认彻底删除 #{p0}？'**
  String issueAdminDeleteConfirmTitle(String p0);

  /// No description provided for @issueAdminDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'删除后将移除正文、所有评论、时间线与投票记录，且不可恢复。'**
  String get issueAdminDeleteConfirmBody;

  /// No description provided for @issueAdminOfficialReplyToggle.
  ///
  /// In zh, this message translates to:
  /// **'以开发者身份官方回复'**
  String get issueAdminOfficialReplyToggle;

  /// No description provided for @issueTimelineTitle.
  ///
  /// In zh, this message translates to:
  /// **'处理进度与讨论 ({p0})'**
  String issueTimelineTitle(String p0);

  /// No description provided for @issuePrivateContactDisplay.
  ///
  /// In zh, this message translates to:
  /// **'私密联系方式（仅开发者可见）：{p0}'**
  String issuePrivateContactDisplay(String p0);

  /// No description provided for @issueImagesSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'附带截图（可选，最多 3 张）'**
  String get issueImagesSectionTitle;

  /// No description provided for @issueAddImage.
  ///
  /// In zh, this message translates to:
  /// **'添加图片'**
  String get issueAddImage;

  /// No description provided for @issueViewImages.
  ///
  /// In zh, this message translates to:
  /// **'查看附图 ({p0})'**
  String issueViewImages(String p0);

  /// No description provided for @issueImagesFromIssue.
  ///
  /// In zh, this message translates to:
  /// **'问题附图'**
  String get issueImagesFromIssue;

  /// No description provided for @issueImagesFromComment.
  ///
  /// In zh, this message translates to:
  /// **'评论附图'**
  String get issueImagesFromComment;

  /// No description provided for @issueImageTooLarge.
  ///
  /// In zh, this message translates to:
  /// **'单张图片不能超过 4 MB'**
  String get issueImageTooLarge;

  /// No description provided for @issueImageLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'最多可添加 3 张图片'**
  String get issueImageLimitReached;

  /// No description provided for @issueUploadingImages.
  ///
  /// In zh, this message translates to:
  /// **'正在上传图片…'**
  String get issueUploadingImages;

  /// No description provided for @issueImageLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'图片加载失败'**
  String get issueImageLoadFailed;

  /// No description provided for @featureSubMonitorPreview.
  ///
  /// In zh, this message translates to:
  /// **'副屏搭配预览'**
  String get featureSubMonitorPreview;

  /// No description provided for @featureSubMonitorPreviewSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义姓名框、头像、背景、旅行伙伴与乐曲搭配'**
  String get featureSubMonitorPreviewSubtitle;

  /// No description provided for @chartPlayKeepScreenOn.
  ///
  /// In zh, this message translates to:
  /// **'保持屏幕常亮'**
  String get chartPlayKeepScreenOn;

  /// No description provided for @chartPlayKeepScreenOnHint.
  ///
  /// In zh, this message translates to:
  /// **'播放与练习谱面时防止自动息屏'**
  String get chartPlayKeepScreenOnHint;

  /// No description provided for @featureCollectibleProgress.
  ///
  /// In zh, this message translates to:
  /// **'收藏品进度'**
  String get featureCollectibleProgress;

  /// No description provided for @featureCollectibleProgressSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'查看带歌曲要求的收藏品达成进度'**
  String get featureCollectibleProgressSubtitle;

  /// No description provided for @collectibleProgressInProgress.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get collectibleProgressInProgress;

  /// No description provided for @collectibleProgressReadyToClaim.
  ///
  /// In zh, this message translates to:
  /// **'已达标未持有'**
  String get collectibleProgressReadyToClaim;

  /// No description provided for @collectibleProgressCompleted.
  ///
  /// In zh, this message translates to:
  /// **'已达标'**
  String get collectibleProgressCompleted;

  /// No description provided for @collectibleProgressUnstarted.
  ///
  /// In zh, this message translates to:
  /// **'未开始'**
  String get collectibleProgressUnstarted;

  /// No description provided for @collectibleProgressOwned.
  ///
  /// In zh, this message translates to:
  /// **'已持有'**
  String get collectibleProgressOwned;

  /// No description provided for @collectibleProgressSortSmart.
  ///
  /// In zh, this message translates to:
  /// **'进度优先'**
  String get collectibleProgressSortSmart;

  /// No description provided for @collectibleProgressSortPercentDesc.
  ///
  /// In zh, this message translates to:
  /// **'完成度降序'**
  String get collectibleProgressSortPercentDesc;

  /// No description provided for @collectibleProgressSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索收藏品名称、曲名、说明或 #ID'**
  String get collectibleProgressSearchHint;

  /// No description provided for @collectibleProgressNoRecordsHint.
  ///
  /// In zh, this message translates to:
  /// **'暂无本地成绩。可在「我的」或首页拉取成绩，统计普通收藏品进度。'**
  String get collectibleProgressNoRecordsHint;

  /// No description provided for @collectibleProgressSpecialConditionNote.
  ///
  /// In zh, this message translates to:
  /// **'特殊条件收藏品的进度以本地同步的持有状态为准。'**
  String get collectibleProgressSpecialConditionNote;

  /// No description provided for @collectibleProgressAnyDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'任意难度'**
  String get collectibleProgressAnyDifficulty;

  /// No description provided for @collectibleProgressPlayRequired.
  ///
  /// In zh, this message translates to:
  /// **'游玩即可'**
  String get collectibleProgressPlayRequired;

  /// No description provided for @collectibleProgressViewProgress.
  ///
  /// In zh, this message translates to:
  /// **'查看达成进度'**
  String get collectibleProgressViewProgress;

  /// No description provided for @collectibleProgressViewDetail.
  ///
  /// In zh, this message translates to:
  /// **'查看收藏品详情'**
  String get collectibleProgressViewDetail;

  /// No description provided for @collectibleProgressEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无符合条件的收藏品'**
  String get collectibleProgressEmpty;

  /// No description provided for @collectibleProgressTargetsCount.
  ///
  /// In zh, this message translates to:
  /// **'{completed}/{total} 项'**
  String collectibleProgressTargetsCount(int completed, int total);

  /// No description provided for @collectibleProgressOverviewStats.
  ///
  /// In zh, this message translates to:
  /// **'共 {total} 项 · 已达标 {completed} · 进行中 {inProgress}'**
  String collectibleProgressOverviewStats(
      int total, int completed, int inProgress);

  /// No description provided for @collectibleProgressOwnedCount.
  ///
  /// In zh, this message translates to:
  /// **'机台已持有 {owned}'**
  String collectibleProgressOwnedCount(int owned);

  /// No description provided for @songConstantHistoryEmptyRegion.
  ///
  /// In zh, this message translates to:
  /// **'暂无{region}定数历史'**
  String songConstantHistoryEmptyRegion(String region);

  /// No description provided for @songConstantHistoryLoadingRegion.
  ///
  /// In zh, this message translates to:
  /// **'正在加载{region}定数历史…'**
  String songConstantHistoryLoadingRegion(String region);

  /// No description provided for @fixedOptionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'宴会场固定设置'**
  String get fixedOptionsTitle;

  /// No description provided for @fixedLife.
  ///
  /// In zh, this message translates to:
  /// **'初始有 {p0} 点生命值，耗尽后自动结束本曲。'**
  String fixedLife(String p0);

  /// No description provided for @fixedNoSkip.
  ///
  /// In zh, this message translates to:
  /// **'本曲禁止跳关，需游玩到结束。'**
  String get fixedNoSkip;

  /// No description provided for @fixedSkipSss.
  ///
  /// In zh, this message translates to:
  /// **'当最高可达成绩低于 SSS（100%）时，自动结束本曲。'**
  String get fixedSkipSss;

  /// No description provided for @fixedBorder.
  ///
  /// In zh, this message translates to:
  /// **'屏幕中央显示与 SSS（100%）目标的差值。'**
  String get fixedBorder;

  /// No description provided for @fixedMirror.
  ///
  /// In zh, this message translates to:
  /// **'强制左右镜像，左右两侧的音符位置互换。'**
  String get fixedMirror;

  /// No description provided for @fixedNormal.
  ///
  /// In zh, this message translates to:
  /// **'固定为原始方向，不能开启镜像。'**
  String get fixedNormal;

  /// No description provided for @extraReference.
  ///
  /// In zh, this message translates to:
  /// **'单曲成绩无法验证以上条件。进度以本地同步的收藏品为准，已持有为 100%，未持有或未同步为 0%。'**
  String get extraReference;

  /// No description provided for @extraCredit.
  ///
  /// In zh, this message translates to:
  /// **'在同一局（一次投币）内完成全部要求'**
  String get extraCredit;

  /// No description provided for @extraRepeat.
  ///
  /// In zh, this message translates to:
  /// **'在同一局内游玩 {p0} 次'**
  String extraRepeat(String p0);

  /// No description provided for @extraPlays.
  ///
  /// In zh, this message translates to:
  /// **'累计游玩 {p0} 次'**
  String extraPlays(String p0);

  /// No description provided for @extraSpeed.
  ///
  /// In zh, this message translates to:
  /// **'将音符流速设为 SONIC'**
  String get extraSpeed;

  /// No description provided for @extraStars.
  ///
  /// In zh, this message translates to:
  /// **'DX 分数达到 {p0} 星'**
  String extraStars(String p0);

  /// No description provided for @extraMiss.
  ///
  /// In zh, this message translates to:
  /// **'恰好出现 {p0} 个 MISS'**
  String extraMiss(String p0);

  /// No description provided for @extraPlayers.
  ///
  /// In zh, this message translates to:
  /// **'恰好 {p0} 人一起游玩'**
  String extraPlayers(String p0);

  /// No description provided for @extraMinimum.
  ///
  /// In zh, this message translates to:
  /// **'至少 {p0} 人一起游玩'**
  String extraMinimum(String p0);

  /// No description provided for @extraSide.
  ///
  /// In zh, this message translates to:
  /// **'在 {p0}P 侧游玩'**
  String extraSide(String p0);

  /// No description provided for @extraMatch.
  ///
  /// In zh, this message translates to:
  /// **'参加多人匹配'**
  String get extraMatch;

  /// No description provided for @extraWin.
  ///
  /// In zh, this message translates to:
  /// **'在匹配中获胜'**
  String get extraWin;

  /// No description provided for @extraLoss.
  ///
  /// In zh, this message translates to:
  /// **'在匹配中落败'**
  String get extraLoss;

  /// No description provided for @extraTitle.
  ///
  /// In zh, this message translates to:
  /// **'装备称号「{p0}」'**
  String extraTitle(String p0);

  /// No description provided for @extraPartner.
  ///
  /// In zh, this message translates to:
  /// **'与装备称号「{p0}」的玩家双人游玩'**
  String extraPartner(String p0);

  /// No description provided for @extraDark.
  ///
  /// In zh, this message translates to:
  /// **'将背景视频亮度调为「暗」'**
  String get extraDark;

  /// No description provided for @extraBright.
  ///
  /// In zh, this message translates to:
  /// **'将背景视频亮度调为「亮」'**
  String get extraBright;

  /// No description provided for @flowChartTag.
  ///
  /// In zh, this message translates to:
  /// **'谱面标签'**
  String get flowChartTag;

  /// No description provided for @flowTagP0.
  ///
  /// In zh, this message translates to:
  /// **'标签:{p0}'**
  String flowTagP0(String p0);

  /// No description provided for @flowNoSongsMatchThisTag.
  ///
  /// In zh, this message translates to:
  /// **'当前标签没有匹配的歌曲'**
  String get flowNoSongsMatchThisTag;

  /// No description provided for @flowTagP0P1P2TitleStatistics.
  ///
  /// In zh, this message translates to:
  /// **'标签{p0}({p1})的{p2}称号统计'**
  String flowTagP0P1P2TitleStatistics(String p0, String p1, String p2);

  /// No description provided for @customChartBgVideo.
  ///
  /// In zh, this message translates to:
  /// **'背景视频'**
  String get customChartBgVideo;

  /// No description provided for @customChartSelectBgVideo.
  ///
  /// In zh, this message translates to:
  /// **'选择背景视频'**
  String get customChartSelectBgVideo;

  /// No description provided for @customChartBgVideoDesc.
  ///
  /// In zh, this message translates to:
  /// **'可选，作为判定圈背景播放（MP4 / MOV / WebM 等）'**
  String get customChartBgVideoDesc;

  /// No description provided for @customChartBgVideoSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选择背景视频'**
  String get customChartBgVideoSelected;

  /// No description provided for @customChartBgVideoSelectedOriginal.
  ///
  /// In zh, this message translates to:
  /// **'已选择背景视频（使用原始路径）'**
  String get customChartBgVideoSelectedOriginal;

  /// No description provided for @customChartBgVideoCleared.
  ///
  /// In zh, this message translates to:
  /// **'已移除背景视频'**
  String get customChartBgVideoCleared;

  /// No description provided for @customChartSelectFilesSeparately.
  ///
  /// In zh, this message translates to:
  /// **'或分别选择以下文件'**
  String get customChartSelectFilesSeparately;

  /// No description provided for @customChartLoadBgVideo.
  ///
  /// In zh, this message translates to:
  /// **'加载背景视频'**
  String get customChartLoadBgVideo;

  /// No description provided for @customChartLoadBgVideoSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'将所选视频裁剪为圆形判定圈背景播放'**
  String get customChartLoadBgVideoSubtitle;

  /// No description provided for @customChartImportedWithVideo.
  ///
  /// In zh, this message translates to:
  /// **'已从 {p0} 导入谱面与背景视频，解析到 {p1} 个难度'**
  String customChartImportedWithVideo(String p0, String p1);

  /// No description provided for @flowRandomDan.
  ///
  /// In zh, this message translates to:
  /// **'随机段位'**
  String get flowRandomDan;

  /// No description provided for @flowRandomDanCertification.
  ///
  /// In zh, this message translates to:
  /// **'随机段位认定'**
  String get flowRandomDanCertification;

  /// No description provided for @flowDataSourcePrefix.
  ///
  /// In zh, this message translates to:
  /// **'数据来源：'**
  String get flowDataSourcePrefix;

  /// No description provided for @flowDrawPool.
  ///
  /// In zh, this message translates to:
  /// **'抽选范围'**
  String get flowDrawPool;

  /// No description provided for @flowExcludedChartsTitle.
  ///
  /// In zh, this message translates to:
  /// **'排除曲目（{p0} 张谱面）'**
  String flowExcludedChartsTitle(String p0);

  /// No description provided for @flowNoExcludedCharts.
  ///
  /// In zh, this message translates to:
  /// **'当前范围无排除曲目'**
  String get flowNoExcludedCharts;

  /// No description provided for @flowSimulateRandomDan4Songs.
  ///
  /// In zh, this message translates to:
  /// **'去随机抽歌模拟 4 首'**
  String get flowSimulateRandomDan4Songs;

  /// No description provided for @flowAutoExcludeLockedCharts.
  ///
  /// In zh, this message translates to:
  /// **'自动排除锁定谱面'**
  String get flowAutoExcludeLockedCharts;

  /// No description provided for @flowRandomNTracks.
  ///
  /// In zh, this message translates to:
  /// **'随机 {p0} 首'**
  String flowRandomNTracks(String p0);

  /// No description provided for @flowConstantRangeP0.
  ///
  /// In zh, this message translates to:
  /// **'定数 {p0}'**
  String flowConstantRangeP0(String p0);

  /// No description provided for @flowChartPoolStats.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 张谱面 · 可抽选 {p1} 张'**
  String flowChartPoolStats(String p0, String p1);

  /// No description provided for @flowTrackRecoveryRule.
  ///
  /// In zh, this message translates to:
  /// **'每曲 +{p0} · -{p1}/-{p2}/-{p3}'**
  String flowTrackRecoveryRule(String p0, String p1, String p2, String p3);

  /// No description provided for @flowRandomCourseSourceLabel.
  ///
  /// In zh, this message translates to:
  /// **'落雪咖啡屋 maimai DX 查分器（段位查询）'**
  String get flowRandomCourseSourceLabel;

  /// No description provided for @flowCacheLuoXueSongs.
  ///
  /// In zh, this message translates to:
  /// **'歌曲数据（落雪）'**
  String get flowCacheLuoXueSongs;

  /// No description provided for @flowCacheLuoXueSongsDesc.
  ///
  /// In zh, this message translates to:
  /// **'更新日期与随机段位锁定信息（lxns）'**
  String get flowCacheLuoXueSongsDesc;

  /// No description provided for @flowLuoXueSongsDataRefreshed.
  ///
  /// In zh, this message translates to:
  /// **'落雪曲库数据已刷新'**
  String get flowLuoXueSongsDataRefreshed;

  /// No description provided for @wavyProgressBar.
  ///
  /// In zh, this message translates to:
  /// **'波浪进度条'**
  String get wavyProgressBar;

  /// No description provided for @wavyProgressBarToggleHint.
  ///
  /// In zh, this message translates to:
  /// **'启用 Material 3 风格的动态波浪线进度条'**
  String get wavyProgressBarToggleHint;

  /// No description provided for @wavyProgressBarScopeTitle.
  ///
  /// In zh, this message translates to:
  /// **'作用域说明'**
  String get wavyProgressBarScopeTitle;

  /// No description provided for @wavyProgressBarScopeHint.
  ///
  /// In zh, this message translates to:
  /// **'仅作用于更新下载、成绩同步、自动同步、任务入口、缓存清理、谱面与 PV 加载进度、下次想玩目标进度，以及随身听播放进度条（播放时波动、暂停时自动拉直）。评分/数据分布条、静态导出图片与极细顶部加载线仍保持圆角直线；系统开启「减少动态效果」时自动静止。'**
  String get wavyProgressBarScopeHint;

  /// No description provided for @songFilterByVersion.
  ///
  /// In zh, this message translates to:
  /// **'按版本筛选'**
  String get songFilterByVersion;

  /// No description provided for @songFilterByArtist.
  ///
  /// In zh, this message translates to:
  /// **'按曲师筛选'**
  String get songFilterByArtist;

  /// No description provided for @songFilterByCharter.
  ///
  /// In zh, this message translates to:
  /// **'按谱师筛选'**
  String get songFilterByCharter;

  /// No description provided for @songFilterByGenre.
  ///
  /// In zh, this message translates to:
  /// **'按分类筛选'**
  String get songFilterByGenre;

  /// No description provided for @songFilterByBpm.
  ///
  /// In zh, this message translates to:
  /// **'按 BPM 筛选'**
  String get songFilterByBpm;

  /// No description provided for @songFilterByConstant.
  ///
  /// In zh, this message translates to:
  /// **'按定数筛选'**
  String get songFilterByConstant;

  /// No description provided for @songFilterByBaseBpm.
  ///
  /// In zh, this message translates to:
  /// **'按基准 BPM 筛选（{bpm}）'**
  String songFilterByBaseBpm(String bpm);

  /// No description provided for @songFilterByBpmRange.
  ///
  /// In zh, this message translates to:
  /// **'按 BPM 区间筛选（{range}）'**
  String songFilterByBpmRange(String range);

  /// No description provided for @songSearchScopeVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get songSearchScopeVersion;

  /// No description provided for @songSearchHintVersionOnly.
  ///
  /// In zh, this message translates to:
  /// **'输入版本名或年号（如 DX2022、Splash+）'**
  String get songSearchHintVersionOnly;

  /// No description provided for @songSearchReturnToInitial.
  ///
  /// In zh, this message translates to:
  /// **'返回初始查询页'**
  String get songSearchReturnToInitial;

  /// No description provided for @songConstantRangeHint.
  ///
  /// In zh, this message translates to:
  /// **'范围 {min}～{max}'**
  String songConstantRangeHint(String min, String max);

  /// No description provided for @songConstantFallbackHint.
  ///
  /// In zh, this message translates to:
  /// **'如 13.7、13.7,13.9 或 13.4-14.0'**
  String get songConstantFallbackHint;

  /// No description provided for @songConstantMultiHint.
  ///
  /// In zh, this message translates to:
  /// **'支持多个定数（逗号分隔）或区间，如 13.7,13.9,14.0-14.3'**
  String get songConstantMultiHint;

  /// No description provided for @songConstantOutOfRange.
  ///
  /// In zh, this message translates to:
  /// **'超出有效定数范围（{min}～{max}）'**
  String songConstantOutOfRange(String min, String max);

  /// No description provided for @songConstantOutOfDifficultyRange.
  ///
  /// In zh, this message translates to:
  /// **'超出 {difficulty} 有效范围（{min}～{max}）'**
  String songConstantOutOfDifficultyRange(
      String difficulty, String min, String max);

  /// No description provided for @songConstantSelectAction.
  ///
  /// In zh, this message translates to:
  /// **'选择定数'**
  String get songConstantSelectAction;

  /// No description provided for @songConstantSelectForDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'选择 {difficulty} 定数'**
  String songConstantSelectForDifficulty(String difficulty);

  /// No description provided for @songConstantSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 项'**
  String songConstantSelectedCount(String count);

  /// No description provided for @songConstantNoOptions.
  ///
  /// In zh, this message translates to:
  /// **'当前曲库暂无可选定数'**
  String get songConstantNoOptions;

  /// No description provided for @songConstantInvalidExpression.
  ///
  /// In zh, this message translates to:
  /// **'请输入合法的定数、逗号分隔列表或区间（如 13.7,13.9 或 13.4-13.8）'**
  String get songConstantInvalidExpression;

  /// No description provided for @songConstantFixInputFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先修正定数筛选输入'**
  String get songConstantFixInputFirst;

  /// No description provided for @songSearchSwipeSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'乐曲查询滑动操作'**
  String get songSearchSwipeSettingsTitle;

  /// No description provided for @songSearchSwipeLeft.
  ///
  /// In zh, this message translates to:
  /// **'左滑操作'**
  String get songSearchSwipeLeft;

  /// No description provided for @songSearchSwipeRight.
  ///
  /// In zh, this message translates to:
  /// **'右滑操作'**
  String get songSearchSwipeRight;

  /// No description provided for @songSearchSwipeSettingsHint.
  ///
  /// In zh, this message translates to:
  /// **'在乐曲查询结果列表中左右滑动歌曲条目可快速执行对应操作，设为「无操作」可关闭该方向滑动。'**
  String get songSearchSwipeSettingsHint;

  /// No description provided for @songSearchSwipeActionFavorite.
  ///
  /// In zh, this message translates to:
  /// **'加入收藏夹'**
  String get songSearchSwipeActionFavorite;

  /// No description provided for @songSearchSwipeActionNextPlay.
  ///
  /// In zh, this message translates to:
  /// **'加入下次想玩'**
  String get songSearchSwipeActionNextPlay;

  /// No description provided for @songSearchSwipeActionPreview.
  ///
  /// In zh, this message translates to:
  /// **'试听歌曲'**
  String get songSearchSwipeActionPreview;

  /// No description provided for @songSearchSwipeActionCopyTitle.
  ///
  /// In zh, this message translates to:
  /// **'复制曲名'**
  String get songSearchSwipeActionCopyTitle;

  /// No description provided for @songSearchSwipeActionCopyId.
  ///
  /// In zh, this message translates to:
  /// **'复制歌曲 ID'**
  String get songSearchSwipeActionCopyId;

  /// No description provided for @songSearchSwipeActionOpenDetail.
  ///
  /// In zh, this message translates to:
  /// **'打开歌曲详情'**
  String get songSearchSwipeActionOpenDetail;

  /// No description provided for @songSearchSwipeActionNone.
  ///
  /// In zh, this message translates to:
  /// **'无操作'**
  String get songSearchSwipeActionNone;

  /// No description provided for @surveyStatusOpen.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get surveyStatusOpen;

  /// No description provided for @surveyStatusDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get surveyStatusDraft;

  /// No description provided for @surveyStatusClosed.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get surveyStatusClosed;

  /// No description provided for @surveyTypeSingle.
  ///
  /// In zh, this message translates to:
  /// **'单选'**
  String get surveyTypeSingle;

  /// No description provided for @surveyTypeMultiple.
  ///
  /// In zh, this message translates to:
  /// **'多选'**
  String get surveyTypeMultiple;

  /// No description provided for @surveyTypeRating.
  ///
  /// In zh, this message translates to:
  /// **'评分'**
  String get surveyTypeRating;

  /// No description provided for @surveyTypeText.
  ///
  /// In zh, this message translates to:
  /// **'填空'**
  String get surveyTypeText;

  /// No description provided for @surveyTypeTextarea.
  ///
  /// In zh, this message translates to:
  /// **'简答'**
  String get surveyTypeTextarea;

  /// No description provided for @surveyFilterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get surveyFilterAll;

  /// No description provided for @surveyFilterOpen.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get surveyFilterOpen;

  /// No description provided for @surveyFilterSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'我已参与'**
  String get surveyFilterSubmitted;

  /// No description provided for @surveyFilterClosed.
  ///
  /// In zh, this message translates to:
  /// **'已结束'**
  String get surveyFilterClosed;

  /// No description provided for @surveyFilterDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get surveyFilterDraft;

  /// No description provided for @surveyStatsOpen.
  ///
  /// In zh, this message translates to:
  /// **'进行中'**
  String get surveyStatsOpen;

  /// No description provided for @surveyStatsSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'我已参与'**
  String get surveyStatsSubmitted;

  /// No description provided for @surveyStatsResponses.
  ///
  /// In zh, this message translates to:
  /// **'累计回收'**
  String get surveyStatsResponses;

  /// No description provided for @surveyEstimatedMinutes.
  ///
  /// In zh, this message translates to:
  /// **'约 {count} 分钟'**
  String surveyEstimatedMinutes(String count);

  /// No description provided for @surveyQuestionCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 题'**
  String surveyQuestionCount(String count);

  /// No description provided for @surveyParticipantCount.
  ///
  /// In zh, this message translates to:
  /// **'已有 {count} 人参与'**
  String surveyParticipantCount(String count);

  /// No description provided for @surveySubmittedBadge.
  ///
  /// In zh, this message translates to:
  /// **'已参与'**
  String get surveySubmittedBadge;

  /// No description provided for @surveyActionStart.
  ///
  /// In zh, this message translates to:
  /// **'立即参与'**
  String get surveyActionStart;

  /// No description provided for @surveyActionViewResult.
  ///
  /// In zh, this message translates to:
  /// **'查看结果'**
  String get surveyActionViewResult;

  /// No description provided for @surveyActionMyResponse.
  ///
  /// In zh, this message translates to:
  /// **'我的答卷'**
  String get surveyActionMyResponse;

  /// No description provided for @surveyActionEditResponse.
  ///
  /// In zh, this message translates to:
  /// **'修改我的答卷'**
  String get surveyActionEditResponse;

  /// No description provided for @surveyEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配的问卷'**
  String get surveyEmptyTitle;

  /// No description provided for @surveyEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'新的调研问卷发布后会在这里显示'**
  String get surveyEmptySubtitle;

  /// No description provided for @surveyRequiredBadge.
  ///
  /// In zh, this message translates to:
  /// **'必填'**
  String get surveyRequiredBadge;

  /// No description provided for @surveyFollowUpBadge.
  ///
  /// In zh, this message translates to:
  /// **'追问'**
  String get surveyFollowUpBadge;

  /// No description provided for @surveyProgressLabel.
  ///
  /// In zh, this message translates to:
  /// **'已答 {answered} / {total} 题'**
  String surveyProgressLabel(String answered, String total);

  /// No description provided for @surveyRemainingRequired.
  ///
  /// In zh, this message translates to:
  /// **'还有 {count} 道必答题'**
  String surveyRemainingRequired(String count);

  /// No description provided for @surveyAllRequiredDone.
  ///
  /// In zh, this message translates to:
  /// **'必答题已全部完成'**
  String get surveyAllRequiredDone;

  /// No description provided for @surveyMaxSelectHint.
  ///
  /// In zh, this message translates to:
  /// **'最多选 {count} 项'**
  String surveyMaxSelectHint(String count);

  /// No description provided for @surveyMinSelectHint.
  ///
  /// In zh, this message translates to:
  /// **'至少选 {count} 项'**
  String surveyMinSelectHint(String count);

  /// No description provided for @surveyOtherInputLabel.
  ///
  /// In zh, this message translates to:
  /// **'请补充说明'**
  String get surveyOtherInputLabel;

  /// No description provided for @surveyRatingSelected.
  ///
  /// In zh, this message translates to:
  /// **'已选 {score} 分'**
  String surveyRatingSelected(String score);

  /// No description provided for @surveySubmitButton.
  ///
  /// In zh, this message translates to:
  /// **'提交问卷'**
  String get surveySubmitButton;

  /// No description provided for @surveySaveEditButton.
  ///
  /// In zh, this message translates to:
  /// **'保存修改'**
  String get surveySaveEditButton;

  /// No description provided for @surveySubmitting.
  ///
  /// In zh, this message translates to:
  /// **'正在提交…'**
  String get surveySubmitting;

  /// No description provided for @surveyRequiredMissing.
  ///
  /// In zh, this message translates to:
  /// **'还有必答题未完成，已为你定位'**
  String get surveyRequiredMissing;

  /// No description provided for @surveySubmitSuccessTitle.
  ///
  /// In zh, this message translates to:
  /// **'提交成功，感谢参与！'**
  String get surveySubmitSuccessTitle;

  /// No description provided for @surveyUpdateSuccessTitle.
  ///
  /// In zh, this message translates to:
  /// **'答卷已更新，感谢支持！'**
  String get surveyUpdateSuccessTitle;

  /// No description provided for @surveyDefaultEndMessage.
  ///
  /// In zh, this message translates to:
  /// **'感谢你的参与！你的反馈将帮助我们持续优化 ChiffonMai 的使用体验。'**
  String get surveyDefaultEndMessage;

  /// No description provided for @surveyBackToList.
  ///
  /// In zh, this message translates to:
  /// **'返回问卷列表'**
  String get surveyBackToList;

  /// No description provided for @surveyLeaveConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确定离开当前问卷？'**
  String get surveyLeaveConfirmTitle;

  /// No description provided for @surveyLeaveConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'你填写的内容尚未提交，离开后不会保留。'**
  String get surveyLeaveConfirmBody;

  /// No description provided for @surveyKeepEditing.
  ///
  /// In zh, this message translates to:
  /// **'继续填写'**
  String get surveyKeepEditing;

  /// No description provided for @surveyLeaveAnyway.
  ///
  /// In zh, this message translates to:
  /// **'放弃并离开'**
  String get surveyLeaveAnyway;

  /// No description provided for @surveyTabStats.
  ///
  /// In zh, this message translates to:
  /// **'统计结果'**
  String get surveyTabStats;

  /// No description provided for @surveyTabMyResponse.
  ///
  /// In zh, this message translates to:
  /// **'我的答卷'**
  String get surveyTabMyResponse;

  /// No description provided for @surveyTotalResponsesLabel.
  ///
  /// In zh, this message translates to:
  /// **'累计回收答卷'**
  String get surveyTotalResponsesLabel;

  /// No description provided for @surveyStatsPrivateHint.
  ///
  /// In zh, this message translates to:
  /// **'该问卷暂未公开统计结果'**
  String get surveyStatsPrivateHint;

  /// No description provided for @surveyStatsSubmitFirstHint.
  ///
  /// In zh, this message translates to:
  /// **'参与填写后即可查看大家的投票统计'**
  String get surveyStatsSubmitFirstHint;

  /// No description provided for @surveyAnsweredCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 人作答'**
  String surveyAnsweredCount(String count);

  /// No description provided for @surveyVotesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 票'**
  String surveyVotesCount(String count);

  /// No description provided for @surveyRatingAverage.
  ///
  /// In zh, this message translates to:
  /// **'平均分'**
  String get surveyRatingAverage;

  /// No description provided for @surveyTextPrivacyHint.
  ///
  /// In zh, this message translates to:
  /// **'简答内容涉及个人反馈，仅开发者可见。'**
  String get surveyTextPrivacyHint;

  /// No description provided for @surveyTextSamplesTitle.
  ///
  /// In zh, this message translates to:
  /// **'最新简答（开发者可见）'**
  String get surveyTextSamplesTitle;

  /// No description provided for @surveyLoadRawResponses.
  ///
  /// In zh, this message translates to:
  /// **'查看全部原始答卷'**
  String get surveyLoadRawResponses;

  /// No description provided for @surveyRawResponsesTitle.
  ///
  /// In zh, this message translates to:
  /// **'原始答卷 ({count})'**
  String surveyRawResponsesTitle(String count);

  /// No description provided for @surveyMyResponseEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无提交记录'**
  String get surveyMyResponseEmpty;

  /// No description provided for @surveyNotAnswered.
  ///
  /// In zh, this message translates to:
  /// **'未填写'**
  String get surveyNotAnswered;

  /// No description provided for @surveyAdminManage.
  ///
  /// In zh, this message translates to:
  /// **'管理问卷'**
  String get surveyAdminManage;

  /// No description provided for @surveyAdminAllowEdit.
  ///
  /// In zh, this message translates to:
  /// **'允许用户修改已提交答卷'**
  String get surveyAdminAllowEdit;

  /// No description provided for @surveyAdminShowResults.
  ///
  /// In zh, this message translates to:
  /// **'公开统计结果（提交或结束后可见）'**
  String get surveyAdminShowResults;

  /// No description provided for @surveyAdminPinLabel.
  ///
  /// In zh, this message translates to:
  /// **'置顶展示'**
  String get surveyAdminPinLabel;

  /// No description provided for @surveyAdminSave.
  ///
  /// In zh, this message translates to:
  /// **'保存设置'**
  String get surveyAdminSave;

  /// No description provided for @surveyAdminSaved.
  ///
  /// In zh, this message translates to:
  /// **'问卷设置已更新'**
  String get surveyAdminSaved;

  /// No description provided for @surveyAdminDeleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认删除该问卷？'**
  String get surveyAdminDeleteConfirmTitle;

  /// No description provided for @surveyAdminDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'删除后将同步清除该问卷下的所有答卷与统计数据，且不可恢复。'**
  String get surveyAdminDeleteConfirmBody;

  /// No description provided for @surveyAdminDeleted.
  ///
  /// In zh, this message translates to:
  /// **'问卷已删除'**
  String get surveyAdminDeleted;

  /// No description provided for @surveyAnonymousNickname.
  ///
  /// In zh, this message translates to:
  /// **'匿名玩家'**
  String get surveyAnonymousNickname;

  /// No description provided for @chartPracticeTools.
  ///
  /// In zh, this message translates to:
  /// **'拆谱练习'**
  String get chartPracticeTools;

  /// No description provided for @chartPracticeLoop.
  ///
  /// In zh, this message translates to:
  /// **'循环'**
  String get chartPracticeLoop;

  /// No description provided for @chartPracticeHere.
  ///
  /// In zh, this message translates to:
  /// **'练习此处'**
  String get chartPracticeHere;

  /// No description provided for @chartPracticeBar.
  ///
  /// In zh, this message translates to:
  /// **'当前小节'**
  String get chartPracticeBar;

  /// No description provided for @chartPracticeLead.
  ///
  /// In zh, this message translates to:
  /// **'提前两拍进入'**
  String get chartPracticeLead;

  /// No description provided for @chartPracticeSnap.
  ///
  /// In zh, this message translates to:
  /// **'吸附小节线'**
  String get chartPracticeSnap;

  /// No description provided for @chartPracticeFaster.
  ///
  /// In zh, this message translates to:
  /// **'每 3 遍提速 0.05×，直到原速'**
  String get chartPracticeFaster;

  /// No description provided for @chartPracticeStart.
  ///
  /// In zh, this message translates to:
  /// **'开始循环'**
  String get chartPracticeStart;

  /// No description provided for @chartPracticeEnd.
  ///
  /// In zh, this message translates to:
  /// **'退出循环'**
  String get chartPracticeEnd;

  /// No description provided for @chartPracticeRange.
  ///
  /// In zh, this message translates to:
  /// **'拖动两端选段，点时间轴试听。游玩时沿用选段和倍速。'**
  String get chartPracticeRange;

  /// No description provided for @chartPracticeSpeed.
  ///
  /// In zh, this message translates to:
  /// **'练习倍速'**
  String get chartPracticeSpeed;

  /// No description provided for @chartPracticeSong.
  ///
  /// In zh, this message translates to:
  /// **'本曲设置'**
  String get chartPracticeSong;

  /// No description provided for @chartPracticeVolume.
  ///
  /// In zh, this message translates to:
  /// **'音乐音量修正'**
  String get chartPracticeVolume;

  /// No description provided for @chartPracticePv.
  ///
  /// In zh, this message translates to:
  /// **'本曲显示 PV'**
  String get chartPracticePv;

  /// No description provided for @chartPracticeOffset.
  ///
  /// In zh, this message translates to:
  /// **'本谱面音乐偏移'**
  String get chartPracticeOffset;

  /// No description provided for @chartPracticeGlobal.
  ///
  /// In zh, this message translates to:
  /// **'全局'**
  String get chartPracticeGlobal;

  /// No description provided for @chartPracticeEffective.
  ///
  /// In zh, this message translates to:
  /// **'实际生效'**
  String get chartPracticeEffective;

  /// No description provided for @chartPracticeSlide.
  ///
  /// In zh, this message translates to:
  /// **'滑星显示'**
  String get chartPracticeSlide;

  /// No description provided for @chartPracticeFull.
  ///
  /// In zh, this message translates to:
  /// **'完整'**
  String get chartPracticeFull;

  /// No description provided for @chartPracticeHead.
  ///
  /// In zh, this message translates to:
  /// **'仅星头'**
  String get chartPracticeHead;

  /// No description provided for @chartPracticeTrack.
  ///
  /// In zh, this message translates to:
  /// **'仅滑条'**
  String get chartPracticeTrack;

  /// No description provided for @chartPracticeMask.
  ///
  /// In zh, this message translates to:
  /// **'音符遮挡'**
  String get chartPracticeMask;

  /// No description provided for @chartPracticeInner.
  ///
  /// In zh, this message translates to:
  /// **'内圈'**
  String get chartPracticeInner;

  /// No description provided for @chartPracticeOuter.
  ///
  /// In zh, this message translates to:
  /// **'外圈'**
  String get chartPracticeOuter;

  /// No description provided for @chartPracticeSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳过'**
  String get chartPracticeSkip;

  /// No description provided for @chartPracticeRetry.
  ///
  /// In zh, this message translates to:
  /// **'自动重开'**
  String get chartPracticeRetry;

  /// No description provided for @chartPracticeMistake.
  ///
  /// In zh, this message translates to:
  /// **'练习失误段'**
  String get chartPracticeMistake;

  /// No description provided for @chartPracticeNoNotes.
  ///
  /// In zh, this message translates to:
  /// **'选段内没有音符，请调整范围'**
  String get chartPracticeNoNotes;

  /// No description provided for @chartPracticeTarget.
  ///
  /// In zh, this message translates to:
  /// **'目标未达成时'**
  String get chartPracticeTarget;

  /// No description provided for @chartPracticeAssist.
  ///
  /// In zh, this message translates to:
  /// **'辅助显示只改变音符外观，不影响判定。'**
  String get chartPracticeAssist;

  /// No description provided for @chartPracticeRotation.
  ///
  /// In zh, this message translates to:
  /// **'盘面旋转'**
  String get chartPracticeRotation;

  /// No description provided for @chartPracticeSlideStyle.
  ///
  /// In zh, this message translates to:
  /// **'多段滑条箭头风格'**
  String get chartPracticeSlideStyle;

  /// No description provided for @chartPracticeSlideStyleClassic.
  ///
  /// In zh, this message translates to:
  /// **'经典'**
  String get chartPracticeSlideStyleClassic;

  /// No description provided for @chartPracticeSlideStyleMedium.
  ///
  /// In zh, this message translates to:
  /// **'补全'**
  String get chartPracticeSlideStyleMedium;

  /// No description provided for @chartPracticeSlideStylePerfect.
  ///
  /// In zh, this message translates to:
  /// **'均匀'**
  String get chartPracticeSlideStylePerfect;

  /// No description provided for @chartPracticeSlideStyleHint.
  ///
  /// In zh, this message translates to:
  /// **'经典模式在多段连接滑条（如 FESTiVAL）的衔接键位处留空，整条滑条仍视为同一根星星。'**
  String get chartPracticeSlideStyleHint;

  /// No description provided for @chartPracticeAppearRate.
  ///
  /// In zh, this message translates to:
  /// **'音符出现距离'**
  String get chartPracticeAppearRate;

  /// No description provided for @chartPracticeTypeScales.
  ///
  /// In zh, this message translates to:
  /// **'分音符独立缩放'**
  String get chartPracticeTypeScales;

  /// No description provided for @chartTimedNoteLoop.
  ///
  /// In zh, this message translates to:
  /// **'循环练习此段'**
  String get chartTimedNoteLoop;

  /// No description provided for @chartTimedNoteLoopStarted.
  ///
  /// In zh, this message translates to:
  /// **'已开始循环练习该笔记区间'**
  String get chartTimedNoteLoopStarted;

  /// No description provided for @scoreChangeSinceLast.
  ///
  /// In zh, this message translates to:
  /// **'与上次相比'**
  String get scoreChangeSinceLast;

  /// No description provided for @scoreChangeRating.
  ///
  /// In zh, this message translates to:
  /// **'Rating {before} → {after}（{delta}）'**
  String scoreChangeRating(String before, String after, String delta);

  /// No description provided for @scoreChangeImproved.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张谱面刷新纪录'**
  String scoreChangeImproved(int count);

  /// No description provided for @scoreChangeEnteredBest50.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张进入 Best50'**
  String scoreChangeEnteredBest50(int count);

  /// No description provided for @scoreChangeNewCharts.
  ///
  /// In zh, this message translates to:
  /// **'新增 {count} 张谱面记录'**
  String scoreChangeNewCharts(int count);

  /// No description provided for @scoreChangeFirstSssPlus.
  ///
  /// In zh, this message translates to:
  /// **'首次 SSS+ {count} 张'**
  String scoreChangeFirstSssPlus(int count);

  /// No description provided for @scoreChangeFirstAp.
  ///
  /// In zh, this message translates to:
  /// **'首次 AP {count} 张'**
  String scoreChangeFirstAp(int count);

  /// No description provided for @scoreChangeBaseline.
  ///
  /// In zh, this message translates to:
  /// **'从本次开始记录成绩变化，下次刷新后可以看到与上次相比的结果'**
  String get scoreChangeBaseline;

  /// No description provided for @scoreChangeImprovedLabel.
  ///
  /// In zh, this message translates to:
  /// **'刷新纪录'**
  String get scoreChangeImprovedLabel;

  /// No description provided for @scoreChangeEnteredBest50Label.
  ///
  /// In zh, this message translates to:
  /// **'进入 Best50'**
  String get scoreChangeEnteredBest50Label;

  /// No description provided for @scoreChangeNewChartsLabel.
  ///
  /// In zh, this message translates to:
  /// **'新增谱面'**
  String get scoreChangeNewChartsLabel;

  /// No description provided for @scoreChangeFirstSssPlusLabel.
  ///
  /// In zh, this message translates to:
  /// **'首次 SSS+'**
  String get scoreChangeFirstSssPlusLabel;

  /// No description provided for @scoreChangeFirstApLabel.
  ///
  /// In zh, this message translates to:
  /// **'首次 AP'**
  String get scoreChangeFirstApLabel;

  /// No description provided for @scoreChangeNote.
  ///
  /// In zh, this message translates to:
  /// **'对比两次刷新之间的最佳成绩，不代表游玩次数'**
  String get scoreChangeNote;

  /// No description provided for @dailyRecommendHeroTitle.
  ///
  /// In zh, this message translates to:
  /// **'今日出勤推荐'**
  String get dailyRecommendHeroTitle;

  /// No description provided for @dailyRecommendRatingSummary.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 首推荐 · 按 Rating {p1} 匹配定数 {p2}–{p3}'**
  String dailyRecommendRatingSummary(
      String p0, String p1, String p2, String p3);

  /// No description provided for @dailyRecommendRandomSummary.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 首推荐 · 暂未同步成绩，全曲库随机'**
  String dailyRecommendRandomSummary(String p0);

  /// No description provided for @dailyRecommendAllQueue.
  ///
  /// In zh, this message translates to:
  /// **'全部加入下次想玩'**
  String get dailyRecommendAllQueue;

  /// No description provided for @dailyRecommendAllQueued.
  ///
  /// In zh, this message translates to:
  /// **'已全部加入队列'**
  String get dailyRecommendAllQueued;

  /// No description provided for @dailyRecommendBatchAdded.
  ///
  /// In zh, this message translates to:
  /// **'已将 {p0} 首谱面加入下次想玩'**
  String dailyRecommendBatchAdded(String p0);

  /// No description provided for @dailyRecommendAlreadyInQueue.
  ///
  /// In zh, this message translates to:
  /// **'已在下次想玩队列中'**
  String get dailyRecommendAlreadyInQueue;

  /// No description provided for @dailyRecommendPickedBadge.
  ///
  /// In zh, this message translates to:
  /// **'推荐 {p0} {p1}'**
  String dailyRecommendPickedBadge(String p0, String p1);

  /// No description provided for @randomModeFree.
  ///
  /// In zh, this message translates to:
  /// **'自由抽歌'**
  String get randomModeFree;

  /// No description provided for @randomStartDrawSongs.
  ///
  /// In zh, this message translates to:
  /// **'开始抽歌'**
  String get randomStartDrawSongs;

  /// No description provided for @randomStartDrawDan.
  ///
  /// In zh, this message translates to:
  /// **'开始抽取段位曲目'**
  String get randomStartDrawDan;

  /// No description provided for @randomStopReveal.
  ///
  /// In zh, this message translates to:
  /// **'停！揭晓结果'**
  String get randomStopReveal;

  /// No description provided for @randomQueueAllShort.
  ///
  /// In zh, this message translates to:
  /// **'全部入队'**
  String get randomQueueAllShort;

  /// No description provided for @randomDanRuleMeta.
  ///
  /// In zh, this message translates to:
  /// **'定数 {p0} · 初始血量 {p1} · 随机 {p2} 首'**
  String randomDanRuleMeta(String p0, String p1, String p2);

  /// No description provided for @randomDanExcludeHint.
  ///
  /// In zh, this message translates to:
  /// **'自动排除锁定/禁用与宴会场谱面'**
  String get randomDanExcludeHint;

  /// No description provided for @randomHistoryCollapsedSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 次 · 最近 {p1}'**
  String randomHistoryCollapsedSummary(String p0, String p1);

  /// No description provided for @nextPlayRemoveFromQueue.
  ///
  /// In zh, this message translates to:
  /// **'移出下次想玩'**
  String get nextPlayRemoveFromQueue;

  /// No description provided for @nextPlayRemovedFromQueue.
  ///
  /// In zh, this message translates to:
  /// **'已移出下次想玩'**
  String get nextPlayRemovedFromQueue;

  /// No description provided for @nextPlayBatchRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已将 {p0} 首谱面移出下次想玩'**
  String nextPlayBatchRemoved(String p0);

  /// No description provided for @listSwipeActionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'列表滑动快捷操作'**
  String get listSwipeActionsTitle;

  /// No description provided for @listSwipeActionsToggleHint.
  ///
  /// In zh, this message translates to:
  /// **'在部分列表页左右滑动条目以快速执行常用操作'**
  String get listSwipeActionsToggleHint;

  /// No description provided for @listSwipeActionsScopeHint.
  ///
  /// In zh, this message translates to:
  /// **'仅作用于以下 4 个列表：下次想玩（左滑移出并支持撤销、右滑加入收藏夹）、吃分推荐（左滑本次跳过、右滑设为练习目标或加入下次想玩）、随身听曲库（左滑加入下次想玩、右滑打开歌曲详情）、成绩查询列表模式（左滑加入收藏夹、右滑加入下次想玩，曲绘网格模式不生效）。乐曲查询页的滑动操作仍由上方独立配置控制，主导航与网格视图不受影响。'**
  String get listSwipeActionsScopeHint;

  /// No description provided for @integrityWarningTitle.
  ///
  /// In zh, this message translates to:
  /// **'应用完整性警告'**
  String get integrityWarningTitle;

  /// No description provided for @integrityWarningSummary.
  ///
  /// In zh, this message translates to:
  /// **'检测到当前安装包可能已被修改或并非官方正版。继续使用存在账号凭据与个人数据泄露风险，请谨慎使用，建议立即前往官方渠道重新下载安装。'**
  String get integrityWarningSummary;

  /// No description provided for @integrityWarningPackageMismatch.
  ///
  /// In zh, this message translates to:
  /// **'包名校验未通过（当前：{actual}，官方：{expected}）'**
  String integrityWarningPackageMismatch(String actual, String expected);

  /// No description provided for @integrityWarningSignatureMismatch.
  ///
  /// In zh, this message translates to:
  /// **'应用签名校验未通过（与官方正式版签名不一致）'**
  String get integrityWarningSignatureMismatch;

  /// No description provided for @integrityWarningUnknownFailure.
  ///
  /// In zh, this message translates to:
  /// **'无法完成应用完整性校验，安装包可能已被篡改'**
  String get integrityWarningUnknownFailure;

  /// No description provided for @integrityWarningDownloadOfficial.
  ///
  /// In zh, this message translates to:
  /// **'前往官方下载'**
  String get integrityWarningDownloadOfficial;

  /// No description provided for @integrityWarningDownloadGithub.
  ///
  /// In zh, this message translates to:
  /// **'GitHub Releases 下载'**
  String get integrityWarningDownloadGithub;

  /// No description provided for @integrityWarningDownloadAppStore.
  ///
  /// In zh, this message translates to:
  /// **'前往 App Store 下载'**
  String get integrityWarningDownloadAppStore;

  /// No description provided for @integrityWarningContinueCountdown.
  ///
  /// In zh, this message translates to:
  /// **'我已知晓风险，继续使用 ({seconds}s)'**
  String integrityWarningContinueCountdown(String seconds);

  /// No description provided for @integrityWarningContinue.
  ///
  /// In zh, this message translates to:
  /// **'我已知晓风险，继续使用'**
  String get integrityWarningContinue;

  /// No description provided for @integrityWarningLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'无法自动打开浏览器，官方下载链接已复制到剪贴板'**
  String get integrityWarningLinkCopied;

  /// No description provided for @helpHeading.
  ///
  /// In zh, this message translates to:
  /// **'推荐解决方法'**
  String get helpHeading;

  /// No description provided for @helpUnknown.
  ///
  /// In zh, this message translates to:
  /// **'先确认刚才的操作是否已经生效，尤其是提交成绩或发送内容时。\n如果问题还在，点「复制排查信息」，反馈时写明刚才在哪个页面、点了什么。请勿附上密码、密钥或二维码。'**
  String get helpUnknown;

  /// No description provided for @helpNetwork.
  ///
  /// In zh, this message translates to:
  /// **'1. 用浏览器打开一个常用网页，确认手机能上网。\n2. 如果网页也打不开，换用移动网络或其他 Wi-Fi。如果只有这里打不开，稍后再试。\n刚提交过内容的话，先刷新查看是否已成功。'**
  String get helpNetwork;

  /// No description provided for @helpTls.
  ///
  /// In zh, this message translates to:
  /// **'在手机的日期与时间设置中开启自动校时，再换一个可信的网络试试。如果仍然连不上，请复制排查信息反馈。'**
  String get helpTls;

  /// No description provided for @helpWait.
  ///
  /// In zh, this message translates to:
  /// **'先暂停操作。有显示可重试时间时，等到那个时间再试。没有的话，过一会儿再查看。连续点击不会让服务更快恢复。'**
  String get helpWait;

  /// No description provided for @helpServer.
  ///
  /// In zh, this message translates to:
  /// **'稍后重新打开这个页面，看看内容能否正常显示。如果刚才提交过数据，先查看结果，避免重复提交。\n其他功能正常、只有这里一直失败时，请复制排查信息反馈。'**
  String get helpServer;

  /// No description provided for @helpForbidden.
  ///
  /// In zh, this message translates to:
  /// **'先确认当前账号有权查看或修改这项内容。如果页面提示需要对方同意，请等对方授权。确认有权限仍打不开时，请复制排查信息反馈。'**
  String get helpForbidden;

  /// No description provided for @helpMissing.
  ///
  /// In zh, this message translates to:
  /// **'返回上一页，刷新列表后重新选择。如果列表里已经找不到这项内容，旧链接可能已失效，请向分享者索取新链接。'**
  String get helpMissing;

  /// No description provided for @helpAccount.
  ///
  /// In zh, this message translates to:
  /// **'打开「我的 → 账号与授权 → 绑定与授权管理」，选择这次使用的平台。核对登录的账号，按提示完成绑定或授权，再回到首页刷新数据。'**
  String get helpAccount;

  /// No description provided for @helpFish.
  ///
  /// In zh, this message translates to:
  /// **'1. 在「我的 → 账号与授权 → 绑定与授权管理」选择水鱼，打开授权页。\n2. 核对浏览器里登录的水鱼账号，确认授权。需要上传成绩时，请允许写入成绩。\n3. 返回应用，如果看到「我已授权，重新检测」，点它确认后再刷新数据。'**
  String get helpFish;

  /// No description provided for @helpLx.
  ///
  /// In zh, this message translates to:
  /// **'在「我的 → 账号与授权 → 绑定与授权管理」选择落雪一键授权。确认浏览器里登录的是要查分的账号，同意授权后返回应用，选中该账号刷新数据。'**
  String get helpLx;

  /// No description provided for @helpAwmc.
  ///
  /// In zh, this message translates to:
  /// **'打开「我的 → 账号与授权 → 绑定与授权管理」，选择 AWMC NET，按提示登录 AWMC 论坛并同意授权。返回应用核对绑定的账号，再刷新数据。'**
  String get helpAwmc;

  /// No description provided for @helpMismatch.
  ///
  /// In zh, this message translates to:
  /// **'先停止提交，核对当前选中的账号和机台上登录的账号。切换到同一位玩家的账号后刷新数据。请勿用其他玩家的二维码继续操作。'**
  String get helpMismatch;

  /// No description provided for @helpRefresh.
  ///
  /// In zh, this message translates to:
  /// **'回到首页，选中要查分的平台和账号，点「刷新数据」。等成绩显示后再回到这里。如果仍然没有成绩，请核对该平台上是否已有游玩记录。'**
  String get helpRefresh;

  /// No description provided for @helpSynced.
  ///
  /// In zh, this message translates to:
  /// **'成绩已经提交成功，无需重新扫码。\n回到首页，选中刚才同步的平台和账号，只点「刷新数据」。如果仍未更新，稍后再刷新，或到对应平台查看最新成绩。'**
  String get helpSynced;

  /// No description provided for @helpSync.
  ///
  /// In zh, this message translates to:
  /// **'先别重复扫码。回到首页，选中刚才同步的账号，点「刷新数据」核对最新成绩。\n如果同步到多个平台，请分别查看结果。只对确认失败的平台重新同步，结果还不确定时请先等待。'**
  String get helpSync;

  /// No description provided for @helpAuto.
  ///
  /// In zh, this message translates to:
  /// **'打开「自动同步」，查看上轮结果和下次重试时间。如果显示等待中，保留当前设置，任务会按提示继续。若提示授权失效，请先为对应账号重新授权。'**
  String get helpAuto;

  /// No description provided for @helpBusy.
  ///
  /// In zh, this message translates to:
  /// **'等当前任务结束，再查看页面上的结果。如果已经完成，就不用重复操作了。处理期间请保持当前账号不变。'**
  String get helpBusy;

  /// No description provided for @helpQr.
  ///
  /// In zh, this message translates to:
  /// **'用自己的账号重新生成二维码，选择完整、清晰的原图，保留四周的边框。不要用过期截图，也不要把二维码发给别人。'**
  String get helpQr;

  /// No description provided for @helpGateway.
  ///
  /// In zh, this message translates to:
  /// **'先确认手机能正常打开网页。如果可以，请稍后再试。ChiffonMai 需要通过 AWMC 读取机台成绩，暂时连不上时，反复扫码或重新绑定账号都无助于恢复连接。'**
  String get helpGateway;

  /// No description provided for @helpBackup.
  ///
  /// In zh, this message translates to:
  /// **'保留原文件，确认选的是 ChiffonMai 导出的完整数据备份。收藏夹和谱面包要从各自的导入入口打开。\n如果文件经过转发，请重新下载原件。原设备还在的话，也可以重新导出备份。'**
  String get helpBackup;

  /// No description provided for @helpBackupSize.
  ///
  /// In zh, this message translates to:
  /// **'先核对文件大小和页面提示的上限。超出上限的备份无法直接处理，请保留原文件并反馈文件大小。不要自行删改备份内容，也不用上传备份文件。'**
  String get helpBackupSize;

  /// No description provided for @helpBackupVersion.
  ///
  /// In zh, this message translates to:
  /// **'确认文件由 ChiffonMai 导出。如果备份来自更新的版本，请先更新应用再导入。仍不兼容时，保留原件并反馈导出和导入时的版本号。'**
  String get helpBackupVersion;

  /// No description provided for @helpRestore.
  ///
  /// In zh, this message translates to:
  /// **'先保留备份原件，检查账号、收藏和设置是否完整。暂时不要覆盖备份、清除应用数据或卸载。发现有缺失时，请复制排查信息并说明缺少哪些内容。'**
  String get helpRestore;

  /// No description provided for @helpStorage.
  ///
  /// In zh, this message translates to:
  /// **'先在手机设置里查看剩余空间。读文件时，确认文件已下载到本机且没有被移动。保存文件时，若可选择位置，请换到本机可写入的文件夹。'**
  String get helpStorage;

  /// No description provided for @helpCapture.
  ///
  /// In zh, this message translates to:
  /// **'重新打开要导出的页面，等图片和成绩都显示后再导出。生成期间先留在页面上。如果可以调整图片大小，请降低分辨率再试。'**
  String get helpCapture;

  /// No description provided for @helpImage.
  ///
  /// In zh, this message translates to:
  /// **'在相册里打开原图，确认图片已下载且文字或曲绘清晰。重新选择原图，裁剪时完整保留要识别的区域，避开遮挡和反光。'**
  String get helpImage;

  /// No description provided for @helpOcrLogin.
  ///
  /// In zh, this message translates to:
  /// **'回到成绩识别页面，重新登录 MaimaiHub。确认页面显示已登录后，再选择刚才的成绩图片进行识别。'**
  String get helpOcrLogin;

  /// No description provided for @helpMedia.
  ///
  /// In zh, this message translates to:
  /// **'先试试其他歌曲能否正常加载。如果只有这一首失败，请重新获取这首歌的资源，有其他下载来源时可换一个。仍然失败时请反馈曲名、谱面类型和难度。'**
  String get helpMedia;

  /// No description provided for @helpCatalog.
  ///
  /// In zh, this message translates to:
  /// **'先更新曲库，再重新打开这首歌或列表。如果只有个别谱面缺失，请反馈曲名、谱面类型和难度，方便核对。'**
  String get helpCatalog;

  /// No description provided for @helpCompare.
  ///
  /// In zh, this message translates to:
  /// **'确认双方使用的是同一个查分平台，重新核对对方提供的编号。先刷新自己的成绩，如果对方限制了查看权限，请对方确认是否愿意开放。'**
  String get helpCompare;

  /// No description provided for @helpRoom.
  ///
  /// In zh, this message translates to:
  /// **'先回到大厅查看房间是否还在。请房主确认当前房间号，再尝试加入。如果房间已结束，请使用新房间号。'**
  String get helpRoom;

  /// No description provided for @helpLocation.
  ///
  /// In zh, this message translates to:
  /// **'在手机设置中开启定位，并允许 ChiffonMai 在使用期间获取位置。回到地图再次定位。如果不想授权，可以手动移动地图查找机厅。'**
  String get helpLocation;

  /// No description provided for @helpUpdate.
  ///
  /// In zh, this message translates to:
  /// **'先检查应用更新，安装新版后重新打开这个功能。如果已经是最新版，请复制排查信息并附上当前版本号反馈。'**
  String get helpUpdate;

  /// No description provided for @helpQuotaTitle.
  ///
  /// In zh, this message translates to:
  /// **'这项服务暂时达到使用上限'**
  String get helpQuotaTitle;

  /// No description provided for @helpGatewayTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法连接提供机台成绩的 AWMC 服务'**
  String get helpGatewayTitle;

  /// No description provided for @helpServiceTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法从服务获取结果'**
  String get helpServiceTitle;

  /// No description provided for @helpLaunch.
  ///
  /// In zh, this message translates to:
  /// **'确认手机上有可用的浏览器，并在系统设置中选择默认浏览器。如果页面提供复制链接的选项，请复制后在浏览器中打开，完成后回到应用。'**
  String get helpLaunch;

  /// No description provided for @helpRanking.
  ///
  /// In zh, this message translates to:
  /// **'先查看排行榜页面的提示。如果正在维护，请等维护结束。如果账号被限制或成绩未通过检查，请保留原因和排查信息反馈，避免反复上传。'**
  String get helpRanking;

  /// No description provided for @helpQuick.
  ///
  /// In zh, this message translates to:
  /// **'先用自己的机台账号生成新二维码，完成一次普通二维码同步。确认成绩更新后，下次再使用快速同步。如果仍然无法使用，请反馈所选平台和排查信息。'**
  String get helpQuick;

  /// No description provided for @helpCredentials.
  ///
  /// In zh, this message translates to:
  /// **'先在「绑定与授权管理」确认目标账号已授权。如果同步页面还要求填写密钥，请从对应平台复制自己的有效密钥，完整粘贴后保存。不要在反馈中附上密钥。'**
  String get helpCredentials;

  /// No description provided for @helpSubmit.
  ///
  /// In zh, this message translates to:
  /// **'先刷新当前列表或查看自己的记录，确认刚才的内容有没有发出去。若已显示，无需重发。若一直没有显示，请保留原文，稍后再试。'**
  String get helpSubmit;

  /// No description provided for @helpSyncResult.
  ///
  /// In zh, this message translates to:
  /// **'同步结果'**
  String get helpSyncResult;

  /// No description provided for @helpRetryAt.
  ///
  /// In zh, this message translates to:
  /// **'请在 {time} 后再试（手机本地时间）。'**
  String helpRetryAt(Object time);

  /// No description provided for @helpInstall.
  ///
  /// In zh, this message translates to:
  /// **'点「允许安装」，在系统页面核对应用名称为 ChiffonMai，再允许安装并返回。若仍然无法安装，请保留现有应用并反馈系统提示。'**
  String get helpInstall;

  /// No description provided for @helpDownload.
  ///
  /// In zh, this message translates to:
  /// **'检查手机剩余空间，换到稳定的网络后点「重新下载」。如果仍提示安装包校验失败，请停止安装，保留当前版本并反馈提示内容。'**
  String get helpDownload;

  /// No description provided for @helpPack.
  ///
  /// In zh, this message translates to:
  /// **'确认选择的是完整的谱面包，先下载到本机再导入。如果文件已经解压或改过后缀，请重新获取原文件。仍然失败时请反馈文件格式和曲名。'**
  String get helpPack;

  /// No description provided for @helpAwmcAuthTitle.
  ///
  /// In zh, this message translates to:
  /// **'请先完成 AWMC 论坛授权。'**
  String get helpAwmcAuthTitle;

  /// No description provided for @helpProbe.
  ///
  /// In zh, this message translates to:
  /// **'暂时连不上 AWMC 成绩服务，本次同步尚未开始。请先确认手机能打开网页，再稍后尝试同步。无需重新绑定账号。'**
  String get helpProbe;

  /// No description provided for @helpSyncService.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法从 AWMC 获取机台成绩。'**
  String get helpSyncService;

  /// No description provided for @helpRankingRetry.
  ///
  /// In zh, this message translates to:
  /// **'本地成绩已经保存，无需重新扫码。稍后选中同一账号，保持原来的排行榜选项，再点「刷新数据」。如果仍然失败，请反馈出现提示的时间和平台。'**
  String get helpRankingRetry;

  /// No description provided for @helpRankingRemove.
  ///
  /// In zh, this message translates to:
  /// **'排行榜记录可能仍然可见。请保持不参与排行榜，稍后选中同一账号再点「刷新数据」，应用会继续尝试移除未处理完的记录。'**
  String get helpRankingRemove;

  /// No description provided for @helpSignOut.
  ///
  /// In zh, this message translates to:
  /// **'返回账号管理，确认该账号是否还显示为已登录。如果仍然登录，请在网络恢复后再退出。不要为了退出而清除应用数据，以免丢失本地记录。'**
  String get helpSignOut;

  /// No description provided for @helpAccountCheck.
  ///
  /// In zh, this message translates to:
  /// **'先核对当前选中的账号是否正确。如果刚切换过账号，请重新打开页面，确认显示的是同一位玩家，再继续操作。'**
  String get helpAccountCheck;

  /// No description provided for @helpNoScores.
  ///
  /// In zh, this message translates to:
  /// **'先确认机台上使用的是当前账号，并且已经完成过游玩。如果有游玩记录，稍后再查看对应平台的成绩，仍然为空时请反馈平台和游玩时间。'**
  String get helpNoScores;

  /// No description provided for @helpCheckUpdate.
  ///
  /// In zh, this message translates to:
  /// **'请确认手机能打开网页，稍后再检查更新。如果其他功能正常但一直查不到更新，请反馈当前版本号。无需卸载应用。'**
  String get helpCheckUpdate;

  /// No description provided for @helpSearch.
  ///
  /// In zh, this message translates to:
  /// **'先清空筛选条件，输入一小段曲名再查一次。曲库也找不到这首歌时，请先更新曲库。如果只有成绩里找不到，请确认当前账号并刷新数据。'**
  String get helpSearch;

  /// No description provided for @helpIndex.
  ///
  /// In zh, this message translates to:
  /// **'先更新曲库，确认曲绘能正常显示，再打开曲绘识别重新加载。若仍失败，请检查手机剩余空间，并在反馈时附上排查信息。'**
  String get helpIndex;

  /// No description provided for @helpRoomCreate.
  ///
  /// In zh, this message translates to:
  /// **'先回到大厅，确认刚才的房间是否已经创建。如果没有，请检查网络后再试。若其他玩家也无法创建房间，请反馈出错时间和应用版本。'**
  String get helpRoomCreate;

  /// No description provided for @helpCheckFields.
  ///
  /// In zh, this message translates to:
  /// **'先保留已填写的内容，检查必填项、字数和格式。修改提示中指出的项目，再提交一次。'**
  String get helpCheckFields;

  /// No description provided for @helpAttachment.
  ///
  /// In zh, this message translates to:
  /// **'先在相册中确认图片能打开。单张请控制在 4 MB 以内，可裁剪或压缩后另存为 JPG 或 PNG 再选取。请遮住二维码、密钥等私人信息。'**
  String get helpAttachment;

  /// No description provided for @helpSurveyDone.
  ///
  /// In zh, this message translates to:
  /// **'这份答卷已经提交过了，无需再发。返回问卷列表刷新状态。如果之前的提交没有显示，请反馈问卷标题和大致提交时间。'**
  String get helpSurveyDone;

  /// No description provided for @helpSurveyClosed.
  ///
  /// In zh, this message translates to:
  /// **'这份问卷已停止收集答卷，重新提交也不会被接收。需要保留文字回答时先复制，再回到列表查看是否有新问卷。'**
  String get helpSurveyClosed;

  /// No description provided for @helpDevice.
  ///
  /// In zh, this message translates to:
  /// **'先复制要保留的文字，再重新打开应用，从原来的入口进入。请使用首次提交时的设备，不要清除应用数据。'**
  String get helpDevice;

  /// No description provided for @helpConflict.
  ///
  /// In zh, this message translates to:
  /// **'先复制刚才修改的内容，返回列表刷新，打开最新记录核对。只补上还没保存的部分，避免覆盖别人的更新。'**
  String get helpConflict;

  /// No description provided for @helpDeleted.
  ///
  /// In zh, this message translates to:
  /// **'返回列表并刷新。如果这项内容已经消失，就不用再删了。如果仍能看到，请确认当前账号有删除权限后再试。'**
  String get helpDeleted;

  /// No description provided for @helpOAuth.
  ///
  /// In zh, this message translates to:
  /// **'关掉之前打开的授权网页，从应用重新发起授权。在新页面核对账号并确认，完成后回到应用。旧页面和以前的链接不能重复使用。'**
  String get helpOAuth;

  /// No description provided for @helpOAuthDenied.
  ///
  /// In zh, this message translates to:
  /// **'这次没有完成授权。如果你是主动取消的，可以直接返回。需要使用此功能时，再从应用打开授权页，核对账号和权限后确认。'**
  String get helpOAuthDenied;

  /// No description provided for @helpConfig.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法使用这项服务。请先使用其他功能，不用修改账号或手机设置。如果一直没有恢复，请反馈功能名称、出错时间和应用版本。'**
  String get helpConfig;

  /// No description provided for @helpAutoRunning.
  ///
  /// In zh, this message translates to:
  /// **'先打开「自动同步」查看已有任务、绑定的账号和最近一次结果。任务还在执行时请等待结束，不用重复添加或扫码。'**
  String get helpAutoRunning;

  /// No description provided for @helpAutoRenew.
  ///
  /// In zh, this message translates to:
  /// **'打开「自动同步」，核对要同步的平台和账号，按页面提示重新启用或续期。确认下次执行时间已经显示，再离开页面。'**
  String get helpAutoRenew;

  /// No description provided for @helpAutoFull.
  ///
  /// In zh, this message translates to:
  /// **'当前没有空余的自动同步名额。可以先手动同步，稍后再回到「自动同步」查看。反复扫码不会增加名额。'**
  String get helpAutoFull;

  /// No description provided for @helpAutoMissing.
  ///
  /// In zh, this message translates to:
  /// **'先确认选中的是原来开启自动同步的账号，再刷新任务列表。确实没有任务且仍需要自动同步时，再按页面提示开启。'**
  String get helpAutoMissing;

  /// No description provided for @helpRoomReady.
  ///
  /// In zh, this message translates to:
  /// **'先看房间里的成员列表，确认人数足够、其他玩家已准备好。等大家都准备好后，请房主开始游戏。'**
  String get helpRoomReady;

  /// No description provided for @helpRoomHost.
  ///
  /// In zh, this message translates to:
  /// **'请在成员列表确认谁是房主，让房主操作。如果刚更换了房主，等房间信息更新后再试。'**
  String get helpRoomHost;

  /// No description provided for @helpRound.
  ///
  /// In zh, this message translates to:
  /// **'先看当前轮次和倒计时。若本轮已结束、已放弃或次数用完，请等待下一轮。如果本轮仍在进行，等结算完成后再继续。'**
  String get helpRound;

  /// No description provided for @helpRoomPool.
  ///
  /// In zh, this message translates to:
  /// **'请房主先放宽难度范围，多选几个版本或分类，再试着开始游戏。如果仍然没有歌曲，请先更新曲库。'**
  String get helpRoomPool;

  /// No description provided for @helpAlreadyIn.
  ///
  /// In zh, this message translates to:
  /// **'回到大厅查看正在参加的房间。要加入其他房间时，先退出当前房间，确认已经离开再加入。'**
  String get helpAlreadyIn;

  /// No description provided for @helpGuess.
  ///
  /// In zh, this message translates to:
  /// **'请按本轮题目要求输入答案，检查是否有多余空格或重复输入。猜字母时一次只输入一个允许的字符。'**
  String get helpGuess;

  /// No description provided for @helpRankingLoad.
  ///
  /// In zh, this message translates to:
  /// **'请先核对榜单类型和筛选条件，再刷新一次。若榜单正在更新，等一会儿再打开即可，无需重新同步个人成绩。'**
  String get helpRankingLoad;

  /// No description provided for @helpLoad.
  ///
  /// In zh, this message translates to:
  /// **'请先确认手机能打开网页，再返回这里重新加载。若其他页面正常，稍后再试即可。'**
  String get helpLoad;

  /// No description provided for @helpCache.
  ///
  /// In zh, this message translates to:
  /// **'请等正在进行的下载或导出结束，再打开缓存管理。无需清除应用数据或卸载。'**
  String get helpCache;

  /// No description provided for @helpSettings.
  ///
  /// In zh, this message translates to:
  /// **'请检查手机剩余空间，重新打开设置确认修改是否已保存。没有保存时再操作一次，请勿清除应用数据。'**
  String get helpSettings;

  /// No description provided for @helpNote.
  ///
  /// In zh, this message translates to:
  /// **'笔记未能保存。请先复制笔记内容，检查手机剩余空间，再回到这里保存。'**
  String get helpNote;

  /// No description provided for @helpPreview.
  ///
  /// In zh, this message translates to:
  /// **'试听失败。请先检查所选音频能否在本机播放，再重新选择文件。'**
  String get helpPreview;

  /// No description provided for @helpLoginQr.
  ///
  /// In zh, this message translates to:
  /// **'请在舞萌公众号重新获取登录二维码，使用最新的完整图片或登录链接。请勿分享给他人。'**
  String get helpLoginQr;

  /// No description provided for @helpQrTitle.
  ///
  /// In zh, this message translates to:
  /// **'这张二维码无法使用。'**
  String get helpQrTitle;

  /// No description provided for @helpPermission.
  ///
  /// In zh, this message translates to:
  /// **'请确认当前账号和操作权限。若这是管理功能，请让有权限的管理员操作。'**
  String get helpPermission;

  /// No description provided for @helpLarge.
  ///
  /// In zh, this message translates to:
  /// **'这次提交的内容太大。请保留原件，减少附件数量或压缩图片后再提交。'**
  String get helpLarge;

  /// No description provided for @helpReadError.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取内容。'**
  String get helpReadError;

  /// No description provided for @helpSaveError.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认是否保存成功。'**
  String get helpSaveError;

  /// No description provided for @helpTechnical.
  ///
  /// In zh, this message translates to:
  /// **'这次操作没有得到正常回复。'**
  String get helpTechnical;

  /// No description provided for @helpClock.
  ///
  /// In zh, this message translates to:
  /// **'请在手机设置里开启自动日期和时间，换一个可信的网络后重新打开页面。'**
  String get helpClock;

  /// No description provided for @helpFriendConsent.
  ///
  /// In zh, this message translates to:
  /// **'请先核对好友的水鱼账号。需要由好友本人在自己的设备上同意授权，完成后再回来对比。无需重新绑定你的账号，也不要索取对方的登录二维码。'**
  String get helpFriendConsent;

  /// No description provided for @helpFriendTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取这位好友的成绩。'**
  String get helpFriendTitle;

  /// No description provided for @helpAuthTitle.
  ///
  /// In zh, this message translates to:
  /// **'这次授权没有完成。'**
  String get helpAuthTitle;

  /// No description provided for @helpReadRanking.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法加载排行榜。'**
  String get helpReadRanking;

  /// No description provided for @helpSearchTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法显示搜索结果。'**
  String get helpSearchTitle;

  /// No description provided for @helpOfflineTitle.
  ///
  /// In zh, this message translates to:
  /// **'还有玩家处于离线状态。'**
  String get helpOfflineTitle;

  /// No description provided for @helpOfflinePlayer.
  ///
  /// In zh, this message translates to:
  /// **'请离线的玩家检查网络，重新打开应用回到房间。等成员列表恢复在线、大家准备好后，再请房主开始。'**
  String get helpOfflinePlayer;

  /// No description provided for @helpAdminKey.
  ///
  /// In zh, this message translates to:
  /// **'请核对管理密钥是否完整，去掉首尾空格。没有管理权限时请返回，不要在反馈中发送密钥。'**
  String get helpAdminKey;

  /// No description provided for @helpSyncSource.
  ///
  /// In zh, this message translates to:
  /// **'请先打开要转出成绩的平台，确认选中了正确的账号，能看到完整的成绩。若没有成绩，请先同步到该平台，确认更新后再迁移。'**
  String get helpSyncSource;

  /// No description provided for @helpMigration.
  ///
  /// In zh, this message translates to:
  /// **'先查看目标平台的成绩是否已经更新，再核对两个平台的账号和授权。只在确认没有导入成功后重新迁移。'**
  String get helpMigration;

  /// No description provided for @helpAudio.
  ///
  /// In zh, this message translates to:
  /// **'下载失败。请检查网络和剩余空间，再换一首歌试试。如果只有这首失败，请反馈曲名。'**
  String get helpAudio;

  /// No description provided for @helpRandom.
  ///
  /// In zh, this message translates to:
  /// **'当前无法抽取谱面。请放宽难度和分类筛选，确认曲库里有符合条件的谱面后再试。'**
  String get helpRandom;

  /// No description provided for @helpUnknownShort.
  ///
  /// In zh, this message translates to:
  /// **'请先确认刚才的操作是否已经生效。如果仍有问题，请反馈功能名称和出错时间。'**
  String get helpUnknownShort;

  /// No description provided for @helpCamera.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法使用相机。请在手机设置中检查 ChiffonMai 的相机权限，关闭正在使用相机的其他应用，再返回扫码。也可以返回上一页从相册选图。'**
  String get helpCamera;

  /// No description provided for @helpSaveHistory.
  ///
  /// In zh, this message translates to:
  /// **'请先记下要修改的成绩和日期，重新打开成绩历史确认记录是否已经更新。若没有变化，检查手机剩余空间后再试。'**
  String get helpSaveHistory;

  /// No description provided for @helpBind.
  ///
  /// In zh, this message translates to:
  /// **'机台身份还未确认。请核对当前账号，重新获取本人的舞萌二维码，使用清晰完整的原图。不要把二维码发给其他人。'**
  String get helpBind;

  /// No description provided for @helpSaveAccount.
  ///
  /// In zh, this message translates to:
  /// **'授权信息未能保存。请检查手机剩余空间，回到账号管理确认绑定状态。若未绑定，再重新发起授权。'**
  String get helpSaveAccount;

  /// No description provided for @helpCacheRead.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法查看缓存大小。'**
  String get helpCacheRead;

  /// No description provided for @helpCacheClear.
  ///
  /// In zh, this message translates to:
  /// **'清理缓存没有完成。'**
  String get helpCacheClear;

  /// No description provided for @helpFullUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'全面同步目前不可用。只想更新成绩时可以选择普通同步，请使用新生成的二维码，不要重复使用已提交过的二维码。'**
  String get helpFullUnavailable;

  /// No description provided for @helpScoreUncertain.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认成绩是否已经保存。'**
  String get helpScoreUncertain;

  /// No description provided for @helpScoreChanged.
  ///
  /// In zh, this message translates to:
  /// **'同步期间目标平台的成绩有变化。请先刷新该平台的成绩，核对最新记录后再决定是否需要同步。'**
  String get helpScoreChanged;

  /// No description provided for @helpPartialScores.
  ///
  /// In zh, this message translates to:
  /// **'本次未能取得完整成绩。请先保留原来的记录，稍后查看对应平台的成绩。如果一直缺少同一批谱面，请反馈平台、曲名和难度。'**
  String get helpPartialScores;

  /// No description provided for @helpMatchScores.
  ///
  /// In zh, this message translates to:
  /// **'请先更新曲库，核对两个平台是否都收录了这些谱面。如果仍有遗漏，反馈时请提供曲名、谱面类型和难度。'**
  String get helpMatchScores;

  /// No description provided for @helpSyncHold.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法读取机台成绩。请稍后再查看结果，不要重复提交刚才的二维码。'**
  String get helpSyncHold;

  /// No description provided for @helpRetryLimit.
  ///
  /// In zh, this message translates to:
  /// **'暂时达到使用上限。'**
  String get helpRetryLimit;

  /// No description provided for @helpCheckInAccount.
  ///
  /// In zh, this message translates to:
  /// **'签到时账号发生变化。请核对当前账号，稍后再查看签到记录。'**
  String get helpCheckInAccount;

  /// No description provided for @helpPickFile.
  ///
  /// In zh, this message translates to:
  /// **'请先把文件完整下载到手机，确认能正常打开。再按页面支持的格式重新选择原文件，修改扩展名无法转换格式。'**
  String get helpPickFile;

  /// No description provided for @helpSaveFolder.
  ///
  /// In zh, this message translates to:
  /// **'请在文件选择器里选择本机可写入的文件夹，确认授权后再导出。若仍失败，请检查剩余空间或换一个目录。'**
  String get helpSaveFolder;

  /// No description provided for @helpAfterSync.
  ///
  /// In zh, this message translates to:
  /// **'成绩已同步，本地刷新未完成。'**
  String get helpAfterSync;

  /// No description provided for @helpLink.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接。请确认已安装浏览器并设置为默认浏览器，再返回应用打开。'**
  String get helpLink;

  /// No description provided for @helpStyle.
  ///
  /// In zh, this message translates to:
  /// **'请先查看机台装扮是否已经更新。没有变化时，核对当前账号并检查网络，稍后再同步装扮。'**
  String get helpStyle;

  /// No description provided for @helpImageSave.
  ///
  /// In zh, this message translates to:
  /// **'请检查手机剩余空间和相册的保存权限。先查看相册里是否已经有这张图片，避免重复保存。'**
  String get helpImageSave;

  /// No description provided for @helpWallpaper.
  ///
  /// In zh, this message translates to:
  /// **'请先在相册中打开原图，确认已下载到本机。若图片过大，先另存为小一些的 JPG 或 PNG，再回来选择。'**
  String get helpWallpaper;

  /// No description provided for @helpPickTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有成功读取所选文件。'**
  String get helpPickTitle;

  /// No description provided for @flowTagSource.
  ///
  /// In zh, this message translates to:
  /// **'标签数据源'**
  String get flowTagSource;

  /// No description provided for @flowGuessTagSourceHint.
  ///
  /// In zh, this message translates to:
  /// **'控制单人猜歌提示中使用的 MASTER 谱面标签来源，下一局生效'**
  String get flowGuessTagSourceHint;

  /// No description provided for @guessLockedClues.
  ///
  /// In zh, this message translates to:
  /// **'已锁定线索（{count}）'**
  String guessLockedClues(int count);

  /// No description provided for @guessFilterSummary.
  ///
  /// In zh, this message translates to:
  /// **'筛选：{summary}'**
  String guessFilterSummary(String summary);

  /// No description provided for @guessModify.
  ///
  /// In zh, this message translates to:
  /// **'修改'**
  String get guessModify;

  /// No description provided for @guessAllVersions.
  ///
  /// In zh, this message translates to:
  /// **'全版本'**
  String get guessAllVersions;

  /// No description provided for @guessAllGenres.
  ///
  /// In zh, this message translates to:
  /// **'全分类'**
  String get guessAllGenres;

  /// No description provided for @guessStageRevealed.
  ///
  /// In zh, this message translates to:
  /// **'原地已揭晓'**
  String get guessStageRevealed;

  /// No description provided for @guessPromptRegion.
  ///
  /// In zh, this message translates to:
  /// **'题目区域'**
  String get guessPromptRegion;

  /// No description provided for @guessInfoEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'无提示 · 开始第一猜'**
  String get guessInfoEmptyTitle;

  /// No description provided for @guessInfoEmptyBody.
  ///
  /// In zh, this message translates to:
  /// **'在底部搜索框输入任意歌曲作为探路，根据绿 / 琥珀 / 灰色块与箭头缩小范围。'**
  String get guessInfoEmptyBody;

  /// No description provided for @guessInferenceBoard.
  ///
  /// In zh, this message translates to:
  /// **'推理概览'**
  String get guessInferenceBoard;

  /// No description provided for @guessAudioClipTab.
  ///
  /// In zh, this message translates to:
  /// **'题目'**
  String get guessAudioClipTab;

  /// No description provided for @guessAudioOriginalTab.
  ///
  /// In zh, this message translates to:
  /// **'原声'**
  String get guessAudioOriginalTab;

  /// No description provided for @guessEndedTag.
  ///
  /// In zh, this message translates to:
  /// **'结束'**
  String get guessEndedTag;

  /// No description provided for @guessRemainingShort.
  ///
  /// In zh, this message translates to:
  /// **'剩'**
  String get guessRemainingShort;

  /// No description provided for @guessRemainingSongsShort.
  ///
  /// In zh, this message translates to:
  /// **'剩曲'**
  String get guessRemainingSongsShort;

  /// No description provided for @guessDetailsShort.
  ///
  /// In zh, this message translates to:
  /// **'详情'**
  String get guessDetailsShort;

  /// No description provided for @guessHitOnAttempt.
  ///
  /// In zh, this message translates to:
  /// **'第 {count} 次命中'**
  String guessHitOnAttempt(int count);

  /// No description provided for @guessAlreadyRevealedChars.
  ///
  /// In zh, this message translates to:
  /// **'已开：'**
  String get guessAlreadyRevealedChars;

  /// No description provided for @guessNoLockedCluesYet.
  ///
  /// In zh, this message translates to:
  /// **'尚未锁定匹配属性，再猜一首缩小范围'**
  String get guessNoLockedCluesYet;

  /// No description provided for @guessCoverHiddenTitle.
  ///
  /// In zh, this message translates to:
  /// **'曲绘已隐去'**
  String get guessCoverHiddenTitle;

  /// No description provided for @guessCoverHiddenBody.
  ///
  /// In zh, this message translates to:
  /// **'凭记忆在底部搜索作答'**
  String get guessCoverHiddenBody;

  /// No description provided for @guessOpenSettingsBroaden.
  ///
  /// In zh, this message translates to:
  /// **'去设置放宽条件'**
  String get guessOpenSettingsBroaden;

  /// No description provided for @guessStageCrop.
  ///
  /// In zh, this message translates to:
  /// **'局部裁切'**
  String get guessStageCrop;

  /// No description provided for @guessStageFullCover.
  ///
  /// In zh, this message translates to:
  /// **'完整曲绘'**
  String get guessStageFullCover;

  /// No description provided for @guessStageFlash.
  ///
  /// In zh, this message translates to:
  /// **'快闪记忆'**
  String get guessStageFlash;

  /// No description provided for @guessStageTile.
  ///
  /// In zh, this message translates to:
  /// **'翻格拼图'**
  String get guessStageTile;

  /// No description provided for @guessStageChartPeek.
  ///
  /// In zh, this message translates to:
  /// **'谱面片段'**
  String get guessStageChartPeek;

  /// No description provided for @guessStageAlias.
  ///
  /// In zh, this message translates to:
  /// **'社区别名提示'**
  String get guessStageAlias;

  /// No description provided for @guessStageLetters.
  ///
  /// In zh, this message translates to:
  /// **'开字母挑战'**
  String get guessStageLetters;

  /// No description provided for @mpLobbyPlayersRange.
  ///
  /// In zh, this message translates to:
  /// **'2–6 人联机'**
  String get mpLobbyPlayersRange;

  /// No description provided for @mpLobbyModesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 种模式'**
  String mpLobbyModesCount(int count);

  /// No description provided for @mpLobbySupportedModes.
  ///
  /// In zh, this message translates to:
  /// **'支持玩法一览'**
  String get mpLobbySupportedModes;

  /// No description provided for @mpLobbyReconnectHint.
  ///
  /// In zh, this message translates to:
  /// **'意外切后台或断线后，原座位将为你保留 120 秒。'**
  String get mpLobbyReconnectHint;

  /// No description provided for @mpRoomSharedLeft.
  ///
  /// In zh, this message translates to:
  /// **'共享剩'**
  String get mpRoomSharedLeft;

  /// No description provided for @mpRoomWaitingForHostAction.
  ///
  /// In zh, this message translates to:
  /// **'等待房主点击「{action}」…'**
  String mpRoomWaitingForHostAction(String action);

  /// No description provided for @mpRoomSpectating.
  ///
  /// In zh, this message translates to:
  /// **'你已投降，正在观战'**
  String get mpRoomSpectating;

  /// No description provided for @mpRoomSpectatingHint.
  ///
  /// In zh, this message translates to:
  /// **'等待其他玩家作答或倒计时结束'**
  String get mpRoomSpectatingHint;

  /// No description provided for @mpRoomStandings.
  ///
  /// In zh, this message translates to:
  /// **'当前积分榜'**
  String get mpRoomStandings;

  /// No description provided for @chartExportIncludePv.
  ///
  /// In zh, this message translates to:
  /// **'附带 PV 视频 (pv.mp4)'**
  String get chartExportIncludePv;

  /// No description provided for @chartExportIncludePvSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'有 PV 时一并打包；未缓存时会先下载，文件会更大'**
  String get chartExportIncludePvSubtitle;

  /// No description provided for @chartExportPvUnavailableHint.
  ///
  /// In zh, this message translates to:
  /// **'未获取到 PV（该曲目可能暂无 PV 或网络异常），本次已导出不含 pv.mp4 的谱面包。'**
  String get chartExportPvUnavailableHint;

  /// No description provided for @issueReportTitle.
  ///
  /// In zh, this message translates to:
  /// **'举报内容'**
  String get issueReportTitle;

  /// No description provided for @issueReportHint.
  ///
  /// In zh, this message translates to:
  /// **'选择原因后提交，会打开邮件把这条内容发给维护者。违规内容由维护者核实后清理。'**
  String get issueReportHint;

  /// No description provided for @issueReasonInappropriate.
  ///
  /// In zh, this message translates to:
  /// **'色情、违法或其他不当内容'**
  String get issueReasonInappropriate;

  /// No description provided for @issueHideContent.
  ///
  /// In zh, this message translates to:
  /// **'隐藏此内容'**
  String get issueHideContent;

  /// No description provided for @issueContentHiddenToast.
  ///
  /// In zh, this message translates to:
  /// **'已隐藏该内容'**
  String get issueContentHiddenToast;

  /// No description provided for @issueContentActions.
  ///
  /// In zh, this message translates to:
  /// **'更多操作'**
  String get issueContentActions;

  /// No description provided for @issueEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑反馈'**
  String get issueEditTitle;

  /// No description provided for @issueEditAction.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get issueEditAction;

  /// No description provided for @issueSaveChanges.
  ///
  /// In zh, this message translates to:
  /// **'保存修改'**
  String get issueSaveChanges;

  /// No description provided for @issueEditSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已保存修改'**
  String get issueEditSuccess;

  /// No description provided for @issueAuthorDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get issueAuthorDelete;

  /// No description provided for @issueAuthorDeleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认删除此反馈？'**
  String get issueAuthorDeleteConfirmTitle;

  /// No description provided for @issueAuthorDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'删除后将移除正文、附图、评论与投票记录，且无法恢复。'**
  String get issueAuthorDeleteConfirmBody;

  /// No description provided for @issueAuthorDeletedToast.
  ///
  /// In zh, this message translates to:
  /// **'已删除该反馈'**
  String get issueAuthorDeletedToast;

  /// No description provided for @issueCommentReplyAction.
  ///
  /// In zh, this message translates to:
  /// **'回复'**
  String get issueCommentReplyAction;

  /// No description provided for @issueCommentReplyingTo.
  ///
  /// In zh, this message translates to:
  /// **'回复 {p0}'**
  String issueCommentReplyingTo(String p0);

  /// No description provided for @issueCommentReplyBanner.
  ///
  /// In zh, this message translates to:
  /// **'正在回复 {p0}'**
  String issueCommentReplyBanner(String p0);

  /// No description provided for @issueCommentReplyImageFallback.
  ///
  /// In zh, this message translates to:
  /// **'[图片]'**
  String get issueCommentReplyImageFallback;

  /// No description provided for @nextPlayEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑下次想玩'**
  String get nextPlayEditTitle;

  /// No description provided for @nextPlayEditEntry.
  ///
  /// In zh, this message translates to:
  /// **'编辑目标或备注'**
  String get nextPlayEditEntry;

  /// No description provided for @nextPlayUpdated.
  ///
  /// In zh, this message translates to:
  /// **'已更新下次想玩'**
  String get nextPlayUpdated;

  /// No description provided for @featureSongBottle.
  ///
  /// In zh, this message translates to:
  /// **'乐曲漂流瓶'**
  String get featureSongBottle;

  /// No description provided for @featureSongBottleSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'投递喜欢的谱面与心情，打捞陌生玩家的推荐'**
  String get featureSongBottleSubtitle;

  /// No description provided for @bottleTabSalvage.
  ///
  /// In zh, this message translates to:
  /// **'打捞'**
  String get bottleTabSalvage;

  /// No description provided for @bottleTabCompose.
  ///
  /// In zh, this message translates to:
  /// **'投递'**
  String get bottleTabCompose;

  /// No description provided for @bottleTabMine.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get bottleTabMine;

  /// No description provided for @bottleOceanActiveTitle.
  ///
  /// In zh, this message translates to:
  /// **'公海活跃漂流瓶'**
  String get bottleOceanActiveTitle;

  /// No description provided for @bottleOceanActiveUnit.
  ///
  /// In zh, this message translates to:
  /// **'只待打捞'**
  String get bottleOceanActiveUnit;

  /// No description provided for @bottleDrawButton.
  ///
  /// In zh, this message translates to:
  /// **'打捞一个'**
  String get bottleDrawButton;

  /// No description provided for @bottleLevelAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get bottleLevelAll;

  /// No description provided for @bottleLevelLe11.
  ///
  /// In zh, this message translates to:
  /// **'≤11'**
  String get bottleLevelLe11;

  /// No description provided for @bottleLevelUtage.
  ///
  /// In zh, this message translates to:
  /// **'宴'**
  String get bottleLevelUtage;

  /// No description provided for @bottleHeldBanner.
  ///
  /// In zh, this message translates to:
  /// **'已留存在手边 · 去机厅打完再回来留言放回'**
  String get bottleHeldBanner;

  /// No description provided for @bottleHeldCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get bottleHeldCancel;

  /// No description provided for @bottleHoldButton.
  ///
  /// In zh, this message translates to:
  /// **'手边留存'**
  String get bottleHoldButton;

  /// No description provided for @bottleHeldButtonActive.
  ///
  /// In zh, this message translates to:
  /// **'已留存'**
  String get bottleHeldButtonActive;

  /// No description provided for @bottleHoldSavedToast.
  ///
  /// In zh, this message translates to:
  /// **'已暂存在手边，下次打开仍会保留'**
  String get bottleHoldSavedToast;

  /// No description provided for @bottleHoldClearedToast.
  ///
  /// In zh, this message translates to:
  /// **'已取消手边留存'**
  String get bottleHoldClearedToast;

  /// No description provided for @bottleStampMeta.
  ///
  /// In zh, this message translates to:
  /// **'#{p0} · 已漂流 {p1}/{p2} 站'**
  String bottleStampMeta(String p0, String p1, String p2);

  /// No description provided for @bottleSenderBadge.
  ///
  /// In zh, this message translates to:
  /// **'投瓶人'**
  String get bottleSenderBadge;

  /// No description provided for @bottleAnonymousName.
  ///
  /// In zh, this message translates to:
  /// **'匿名玩家'**
  String get bottleAnonymousName;

  /// No description provided for @bottleAnonymousTag.
  ///
  /// In zh, this message translates to:
  /// **'匿名'**
  String get bottleAnonymousTag;

  /// No description provided for @bottleViewChart.
  ///
  /// In zh, this message translates to:
  /// **'查看谱面'**
  String get bottleViewChart;

  /// No description provided for @bottleAddToNextPlay.
  ///
  /// In zh, this message translates to:
  /// **'+ 下次想玩'**
  String get bottleAddToNextPlay;

  /// No description provided for @bottleWriteAndRelease.
  ///
  /// In zh, this message translates to:
  /// **'写感想并放回海洋'**
  String get bottleWriteAndRelease;

  /// No description provided for @bottleSkipAndRelease.
  ///
  /// In zh, this message translates to:
  /// **'不留言放回'**
  String get bottleSkipAndRelease;

  /// No description provided for @bottleRedraw.
  ///
  /// In zh, this message translates to:
  /// **'换一个'**
  String get bottleRedraw;

  /// No description provided for @bottleFootprintsTitle.
  ///
  /// In zh, this message translates to:
  /// **'漂流足迹（{p0} 条感想）'**
  String bottleFootprintsTitle(String p0);

  /// No description provided for @bottleFootprintsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有玩家留言，你可能是第一站'**
  String get bottleFootprintsEmpty;

  /// No description provided for @bottleEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'这片海域暂时空空的'**
  String get bottleEmptyTitle;

  /// No description provided for @bottleEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'当前筛选等级下的漂流瓶已经看完了，或者还没有人投递。可以放宽筛选条件，或亲手投出第一只。'**
  String get bottleEmptySubtitle;

  /// No description provided for @bottleResetFilterAndSeen.
  ///
  /// In zh, this message translates to:
  /// **'重置筛选与已看'**
  String get bottleResetFilterAndSeen;

  /// No description provided for @bottleGoCompose.
  ///
  /// In zh, this message translates to:
  /// **'投递一只漂流瓶'**
  String get bottleGoCompose;

  /// No description provided for @bottleComposeSongSection.
  ///
  /// In zh, this message translates to:
  /// **'选择推荐的谱面'**
  String get bottleComposeSongSection;

  /// No description provided for @bottleComposeChangeSong.
  ///
  /// In zh, this message translates to:
  /// **'更换乐曲'**
  String get bottleComposeChangeSong;

  /// No description provided for @bottleComposeSelectSongHint.
  ///
  /// In zh, this message translates to:
  /// **'点击选择一首想推荐的乐曲与难度'**
  String get bottleComposeSelectSongHint;

  /// No description provided for @bottleComposeMessageLabel.
  ///
  /// In zh, this message translates to:
  /// **'写给陌生玩家的一句话'**
  String get bottleComposeMessageLabel;

  /// No description provided for @bottleComposeMessageHint.
  ///
  /// In zh, this message translates to:
  /// **'为什么想推荐这张谱面？适合热身、练什么配置，或者想分享的回忆…'**
  String get bottleComposeMessageHint;

  /// No description provided for @bottleComposeMessageHelper.
  ///
  /// In zh, this message translates to:
  /// **'5–300 个字符，支持回车换行；请勿包含联系方式或违规词'**
  String get bottleComposeMessageHelper;

  /// No description provided for @bottleComposeAnonymousTitle.
  ///
  /// In zh, this message translates to:
  /// **'匿名投递'**
  String get bottleComposeAnonymousTitle;

  /// No description provided for @bottleComposeAnonymousSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'开启后不公开你的头像与昵称'**
  String get bottleComposeAnonymousSubtitle;

  /// No description provided for @bottleComposePreviewLabel.
  ///
  /// In zh, this message translates to:
  /// **'卡片署名预览'**
  String get bottleComposePreviewLabel;

  /// No description provided for @bottleComposeSubmit.
  ///
  /// In zh, this message translates to:
  /// **'投入大海'**
  String get bottleComposeSubmit;

  /// No description provided for @bottleComposeSongRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先选择一首曲目与难度'**
  String get bottleComposeSongRequired;

  /// No description provided for @bottleComposeMessageTooShort.
  ///
  /// In zh, this message translates to:
  /// **'推荐语至少需要 5 个字符'**
  String get bottleComposeMessageTooShort;

  /// No description provided for @bottleComposeSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已投入大海！编号 #{p0}'**
  String bottleComposeSuccess(String p0);

  /// No description provided for @bottlePickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择乐曲与难度'**
  String get bottlePickerTitle;

  /// No description provided for @bottlePickerSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌名、曲师、别名或 ID'**
  String get bottlePickerSearchHint;

  /// No description provided for @bottlePickerChooseDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'选择要推荐的谱面难度'**
  String get bottlePickerChooseDifficulty;

  /// No description provided for @bottlePickerEmpty.
  ///
  /// In zh, this message translates to:
  /// **'未找到匹配的乐曲'**
  String get bottlePickerEmpty;

  /// No description provided for @bottleReleaseSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'写下游玩感想并放回'**
  String get bottleReleaseSheetTitle;

  /// No description provided for @bottleReleaseHint.
  ///
  /// In zh, this message translates to:
  /// **'打完感觉怎么样？写句手感、难段或安利给下一位玩家吧…'**
  String get bottleReleaseHint;

  /// No description provided for @bottleReleaseAnonTitle.
  ///
  /// In zh, this message translates to:
  /// **'匿名留言'**
  String get bottleReleaseAnonTitle;

  /// No description provided for @bottleReleaseAnonSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'对外显示为「匿名玩家」并隐藏头像'**
  String get bottleReleaseAnonSubtitle;

  /// No description provided for @bottleReleaseSubmitWithMsg.
  ///
  /// In zh, this message translates to:
  /// **'留言并放回海洋'**
  String get bottleReleaseSubmitWithMsg;

  /// No description provided for @bottleReleaseSubmitPlain.
  ///
  /// In zh, this message translates to:
  /// **'不留言直接放回'**
  String get bottleReleaseSubmitPlain;

  /// No description provided for @bottleReleaseMsgTooShort.
  ///
  /// In zh, this message translates to:
  /// **'感想至少需要 2 个字符，或选择「不留言直接放回」'**
  String get bottleReleaseMsgTooShort;

  /// No description provided for @bottleReleasedWithMsgToast.
  ///
  /// In zh, this message translates to:
  /// **'已附上感想，漂流瓶重新回到大海'**
  String get bottleReleasedWithMsgToast;

  /// No description provided for @bottleReleasedPlainToast.
  ///
  /// In zh, this message translates to:
  /// **'已将漂流瓶放回大海'**
  String get bottleReleasedPlainToast;

  /// No description provided for @bottleArchivedToast.
  ///
  /// In zh, this message translates to:
  /// **'这只漂流瓶已完成旅程，自动靠岸归档'**
  String get bottleArchivedToast;

  /// No description provided for @bottleMineSentTab.
  ///
  /// In zh, this message translates to:
  /// **'我投出的 ({p0})'**
  String bottleMineSentTab(String p0);

  /// No description provided for @bottleMineRepliedTab.
  ///
  /// In zh, this message translates to:
  /// **'我留言过的 ({p0})'**
  String bottleMineRepliedTab(String p0);

  /// No description provided for @bottleMineSentEmpty.
  ///
  /// In zh, this message translates to:
  /// **'你还没有投出过漂流瓶'**
  String get bottleMineSentEmpty;

  /// No description provided for @bottleMineRepliedEmpty.
  ///
  /// In zh, this message translates to:
  /// **'你还没有在漂流瓶里留下游玩感想'**
  String get bottleMineRepliedEmpty;

  /// No description provided for @bottleStatusDrifting.
  ///
  /// In zh, this message translates to:
  /// **'漂流中 · {p0}/{p1} 站'**
  String bottleStatusDrifting(String p0, String p1);

  /// No description provided for @bottleStatusArchived.
  ///
  /// In zh, this message translates to:
  /// **'已靠岸归档'**
  String get bottleStatusArchived;

  /// No description provided for @bottleRecallButton.
  ///
  /// In zh, this message translates to:
  /// **'收回'**
  String get bottleRecallButton;

  /// No description provided for @bottleRecallConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'收回并删除漂流瓶？'**
  String get bottleRecallConfirmTitle;

  /// No description provided for @bottleRecallConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'收回后将从公海中移除 #{p0}，同时清理关联的游玩感想，无法恢复。'**
  String bottleRecallConfirmBody(String p0);

  /// No description provided for @bottleRecalledToast.
  ///
  /// In zh, this message translates to:
  /// **'已收回漂流瓶 #{p0}'**
  String bottleRecalledToast(String p0);

  /// No description provided for @bottleReceivedRepliesCount.
  ///
  /// In zh, this message translates to:
  /// **'收到 {p0} 条游玩感想'**
  String bottleReceivedRepliesCount(String p0);

  /// No description provided for @bottleViewReplies.
  ///
  /// In zh, this message translates to:
  /// **'查看感想'**
  String get bottleViewReplies;

  /// No description provided for @bottleCollapseReplies.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get bottleCollapseReplies;

  /// No description provided for @bottleFromBottleMeta.
  ///
  /// In zh, this message translates to:
  /// **'来自 #{p0} · {p1} 的漂流瓶'**
  String bottleFromBottleMeta(String p0, String p1);

  /// No description provided for @bottleRulesTitle.
  ///
  /// In zh, this message translates to:
  /// **'漂流规则与权重说明'**
  String get bottleRulesTitle;

  /// No description provided for @bottleRulesWeightTitle.
  ///
  /// In zh, this message translates to:
  /// **'动态权重调度'**
  String get bottleRulesWeightTitle;

  /// No description provided for @bottleRulesWeightBody.
  ///
  /// In zh, this message translates to:
  /// **'新投入的漂流瓶会获得冷启动加权；随着被抽中次数增多，权重会自然衰减，确保大家的推荐都能被看见。'**
  String get bottleRulesWeightBody;

  /// No description provided for @bottleRulesArchiveTitle.
  ///
  /// In zh, this message translates to:
  /// **'自动靠岸归档'**
  String get bottleRulesArchiveTitle;

  /// No description provided for @bottleRulesArchiveBody.
  ///
  /// In zh, this message translates to:
  /// **'累计流转满 20 次、收获 10 条感想，或漂流超过 30 天后，漂流瓶会自动靠岸退出公海；投瓶人仍可在「我的」中回看纪念。'**
  String get bottleRulesArchiveBody;

  /// No description provided for @bottleRulesPrivacyTitle.
  ///
  /// In zh, this message translates to:
  /// **'匿名与安全'**
  String get bottleRulesPrivacyTitle;

  /// No description provided for @bottleRulesPrivacyBody.
  ///
  /// In zh, this message translates to:
  /// **'投瓶和留言均支持选择匿名展示（对外隐藏头像与昵称）。遇到不当内容可点卡片右上角「⋯」举报或屏蔽作者。'**
  String get bottleRulesPrivacyBody;

  /// No description provided for @bottleRulesConfirm.
  ///
  /// In zh, this message translates to:
  /// **'我知道了'**
  String get bottleRulesConfirm;

  /// No description provided for @bottleHeldGoneToast.
  ///
  /// In zh, this message translates to:
  /// **'手边留存的漂流瓶已靠岸或被收回'**
  String get bottleHeldGoneToast;

  /// No description provided for @bottleModHideToast.
  ///
  /// In zh, this message translates to:
  /// **'已隐藏该内容'**
  String get bottleModHideToast;

  /// No description provided for @bottleReportTitle.
  ///
  /// In zh, this message translates to:
  /// **'举报漂流瓶内容'**
  String get bottleReportTitle;

  /// No description provided for @bottleReportHint.
  ///
  /// In zh, this message translates to:
  /// **'请选择原因。举报会直接提交给维护者审核，如需立即隐藏该作者的内容，请同时使用屏蔽功能。'**
  String get bottleReportHint;

  /// No description provided for @bottleBlockHint.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽后，本设备将隐藏该作者的漂流瓶和感想，包括匿名内容。可在页面顶部的屏蔽名单中取消。'**
  String get bottleBlockHint;

  /// No description provided for @bottleBlockAuthor.
  ///
  /// In zh, this message translates to:
  /// **'屏蔽作者'**
  String get bottleBlockAuthor;

  /// No description provided for @bottleBlocksHint.
  ///
  /// In zh, this message translates to:
  /// **'仅在本设备的漂流瓶中生效。为保护匿名身份，名单仅显示屏蔽编号和时间。评论区的屏蔽请在系统设置中管理。'**
  String get bottleBlocksHint;

  /// No description provided for @bottleBlockDone.
  ///
  /// In zh, this message translates to:
  /// **'已屏蔽该作者，编号 #{p0}'**
  String bottleBlockDone(String p0);

  /// No description provided for @bottleDeleteNote.
  ///
  /// In zh, this message translates to:
  /// **'删除这条游玩感想？删除后无法恢复。'**
  String get bottleDeleteNote;

  /// No description provided for @bottleNoteDeleted.
  ///
  /// In zh, this message translates to:
  /// **'游玩感想已删除'**
  String get bottleNoteDeleted;

  /// No description provided for @bottleSafety.
  ///
  /// In zh, this message translates to:
  /// **'请围绕谱面分享游玩体验，禁止骚扰、色情、仇恨言论、广告和交换联系方式。匿名只隐藏公开身份，维护者可核实违规账号。如需帮助，请联系维护者。'**
  String get bottleSafety;

  /// No description provided for @bottleSafetyReason.
  ///
  /// In zh, this message translates to:
  /// **'色情、仇恨或威胁'**
  String get bottleSafetyReason;

  /// No description provided for @bottleReleaseConflict.
  ///
  /// In zh, this message translates to:
  /// **'这次打捞已失效。请先到「我的」查看感想是否已发布，再重新打捞。'**
  String get bottleReleaseConflict;

  /// No description provided for @bottleModerationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'漂流瓶管理服务暂不可用。请稍后重试，如需举报，可在漂流规则中查看联系邮箱。'**
  String get bottleModerationUnavailable;

  /// No description provided for @issueDiagnosticsToggleTitle.
  ///
  /// In zh, this message translates to:
  /// **'附带近期排查日志（可选）'**
  String get issueDiagnosticsToggleTitle;

  /// No description provided for @issueDiagnosticsToggleSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'默认关闭。仅开发者可见，7 天后自动失效，不会出现在公开正文、评论或联系方式中。'**
  String get issueDiagnosticsToggleSubtitle;

  /// No description provided for @issueDiagnosticsPrivacyNote.
  ///
  /// In zh, this message translates to:
  /// **'自动脱敏无法保证识别全部个人信息，提交前请预览检查。关闭或切换反馈类型会立即清除临时日志。'**
  String get issueDiagnosticsPrivacyNote;

  /// No description provided for @issueDiagnosticsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在提取并脱敏近期日志…'**
  String get issueDiagnosticsLoading;

  /// No description provided for @issueDiagnosticsSummary.
  ///
  /// In zh, this message translates to:
  /// **'已准备 {p0} 行 · {p1} KB（UTF-8）'**
  String issueDiagnosticsSummary(String p0, String p1);

  /// No description provided for @issueDiagnosticsPreviewButton.
  ///
  /// In zh, this message translates to:
  /// **'预览将发送的日志'**
  String get issueDiagnosticsPreviewButton;

  /// No description provided for @issueDiagnosticsRemoveButton.
  ///
  /// In zh, this message translates to:
  /// **'取消附带'**
  String get issueDiagnosticsRemoveButton;

  /// No description provided for @issueDiagnosticsPreviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'将发送的排查日志'**
  String get issueDiagnosticsPreviewTitle;

  /// No description provided for @issueDiagnosticsPreviewNotice.
  ///
  /// In zh, this message translates to:
  /// **'以下内容将随本次问题上报私密发送，仅开发者可见，7 天后失效。自动脱敏无法保证识别全部个人信息，请仔细检查。'**
  String get issueDiagnosticsPreviewNotice;

  /// No description provided for @issueDiagnosticsKeepButton.
  ///
  /// In zh, this message translates to:
  /// **'确认保留'**
  String get issueDiagnosticsKeepButton;

  /// No description provided for @issueDiagnosticsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前没有可附带的近期日志，你仍可直接提交反馈。'**
  String get issueDiagnosticsEmpty;

  /// No description provided for @issueDiagnosticsLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'提取近期日志失败，不影响你继续提交反馈。'**
  String get issueDiagnosticsLoadFailed;

  /// No description provided for @helpIssueSubmitUncertain.
  ///
  /// In zh, this message translates to:
  /// **'暂时无法确认这条反馈是否已提交成功。请先到「反馈中心 → 我的提交」查看是否已出现记录，再决定是否重新提交，避免重复发送。'**
  String get helpIssueSubmitUncertain;

  /// No description provided for @issueUnreadBannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'你有 {p0} 条反馈有新官方动态'**
  String issueUnreadBannerTitle(String p0);

  /// No description provided for @issueUnreadBannerViewMine.
  ///
  /// In zh, this message translates to:
  /// **'查看我的提交'**
  String get issueUnreadBannerViewMine;

  /// No description provided for @issueUnreadNewReply.
  ///
  /// In zh, this message translates to:
  /// **'开发者新回复'**
  String get issueUnreadNewReply;

  /// No description provided for @issueUnreadStatusChanged.
  ///
  /// In zh, this message translates to:
  /// **'状态已更新'**
  String get issueUnreadStatusChanged;

  /// No description provided for @issueUnreadVersionChanged.
  ///
  /// In zh, this message translates to:
  /// **'目标版本变更'**
  String get issueUnreadVersionChanged;

  /// No description provided for @issueUnreadProgressUpdated.
  ///
  /// In zh, this message translates to:
  /// **'处理进度更新'**
  String get issueUnreadProgressUpdated;

  /// No description provided for @issueUnreadNewTag.
  ///
  /// In zh, this message translates to:
  /// **'新'**
  String get issueUnreadNewTag;

  /// No description provided for @artistProfile.
  ///
  /// In zh, this message translates to:
  /// **'曲师资料'**
  String get artistProfile;

  /// No description provided for @artistWorks.
  ///
  /// In zh, this message translates to:
  /// **'相关作品'**
  String get artistWorks;

  /// No description provided for @artistCharts.
  ///
  /// In zh, this message translates to:
  /// **'谱面数'**
  String get artistCharts;

  /// No description provided for @artistPlayedCharts.
  ///
  /// In zh, this message translates to:
  /// **'已游玩'**
  String get artistPlayedCharts;

  /// No description provided for @artistEntry.
  ///
  /// In zh, this message translates to:
  /// **'查看曲师资料'**
  String get artistEntry;

  /// No description provided for @artistScoreSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'个人游玩与成绩统计'**
  String get artistScoreSectionTitle;

  /// No description provided for @artistScoreNotSyncedTitle.
  ///
  /// In zh, this message translates to:
  /// **'尚未同步本地成绩'**
  String get artistScoreNotSyncedTitle;

  /// No description provided for @artistScoreNotSyncedHint.
  ///
  /// In zh, this message translates to:
  /// **'前往「我的」拉取成绩后，即可在此关联并统计该曲师作品的个人表现。'**
  String get artistScoreNotSyncedHint;

  /// No description provided for @artistScoreNeverPlayedTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂未游玩该曲师的谱面'**
  String get artistScoreNeverPlayedTitle;

  /// No description provided for @artistScoreNeverPlayedHint.
  ///
  /// In zh, this message translates to:
  /// **'已收录 {p0} 首作品、{p1} 张谱面，出勤后刷新成绩即可查看统计。'**
  String artistScoreNeverPlayedHint(String p0, String p1);

  /// No description provided for @artistPlayedProgressLabel.
  ///
  /// In zh, this message translates to:
  /// **'已玩 {p0}/{p1} 首 · {p2}/{p3} 张谱面'**
  String artistPlayedProgressLabel(String p0, String p1, String p2, String p3);

  /// No description provided for @artistAvgAchievement.
  ///
  /// In zh, this message translates to:
  /// **'平均达成率'**
  String get artistAvgAchievement;

  /// No description provided for @artistBestAchievement.
  ///
  /// In zh, this message translates to:
  /// **'最高达成率'**
  String get artistBestAchievement;

  /// No description provided for @artistSortVersion.
  ///
  /// In zh, this message translates to:
  /// **'按版本最新'**
  String get artistSortVersion;

  /// No description provided for @artistSortConstant.
  ///
  /// In zh, this message translates to:
  /// **'按最高定数'**
  String get artistSortConstant;

  /// No description provided for @artistSortAchievement.
  ///
  /// In zh, this message translates to:
  /// **'按个人成绩'**
  String get artistSortAchievement;

  /// No description provided for @artistFilterAllTypes.
  ///
  /// In zh, this message translates to:
  /// **'全部类型'**
  String get artistFilterAllTypes;

  /// No description provided for @artistCopyName.
  ///
  /// In zh, this message translates to:
  /// **'复制曲师名'**
  String get artistCopyName;

  /// No description provided for @artistSongPlayedRatio.
  ///
  /// In zh, this message translates to:
  /// **'已玩 {p0}/{p1} 张'**
  String artistSongPlayedRatio(String p0, String p1);

  /// No description provided for @surveyDeadlineLabel.
  ///
  /// In zh, this message translates to:
  /// **'截止 {p0}'**
  String surveyDeadlineLabel(String p0);

  /// No description provided for @surveyEndedBannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'本次活动或问卷已结束'**
  String get surveyEndedBannerTitle;

  /// No description provided for @surveyEndedBannerBody.
  ///
  /// In zh, this message translates to:
  /// **'目前已停止收集新答卷或修改，你仍可查看公开统计结果。'**
  String get surveyEndedBannerBody;

  /// No description provided for @surveyNotStartedBannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'本次活动或问卷尚未开始'**
  String get surveyNotStartedBannerTitle;

  /// No description provided for @surveyNotStartedBannerBody.
  ///
  /// In zh, this message translates to:
  /// **'请在开放时间后再来参与。'**
  String get surveyNotStartedBannerBody;

  /// No description provided for @surveyOpenSongDetail.
  ///
  /// In zh, this message translates to:
  /// **'查看歌曲详情'**
  String get surveyOpenSongDetail;

  /// No description provided for @livePortraitTitle.
  ///
  /// In zh, this message translates to:
  /// **'动态立绘预览'**
  String get livePortraitTitle;

  /// No description provided for @livePortraitSettingsHint.
  ///
  /// In zh, this message translates to:
  /// **'纯自研 Flutter 播放器（chiffon-motion/1），支持本机导入 .zip 动画包或配置 HTTPS 远端目录按需下载，不含任何第三方受版权保护素材。'**
  String get livePortraitSettingsHint;

  /// No description provided for @livePortraitOpenButton.
  ///
  /// In zh, this message translates to:
  /// **'打开预览页'**
  String get livePortraitOpenButton;

  /// No description provided for @livePortraitImportButton.
  ///
  /// In zh, this message translates to:
  /// **'导入 .zip'**
  String get livePortraitImportButton;

  /// No description provided for @livePortraitImportSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已导入立绘包「{p0}」'**
  String livePortraitImportSuccess(String p0);

  /// No description provided for @livePortraitDownloadButton.
  ///
  /// In zh, this message translates to:
  /// **'下载'**
  String get livePortraitDownloadButton;

  /// No description provided for @livePortraitUpdateButton.
  ///
  /// In zh, this message translates to:
  /// **'更新'**
  String get livePortraitUpdateButton;

  /// No description provided for @livePortraitUseButton.
  ///
  /// In zh, this message translates to:
  /// **'使用'**
  String get livePortraitUseButton;

  /// No description provided for @livePortraitDownloadSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已下载立绘包「{p0}」'**
  String livePortraitDownloadSuccess(String p0);

  /// No description provided for @livePortraitCatalogConfigButton.
  ///
  /// In zh, this message translates to:
  /// **'资源源'**
  String get livePortraitCatalogConfigButton;

  /// No description provided for @livePortraitCatalogDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'配置远端立绘目录'**
  String get livePortraitCatalogDialogTitle;

  /// No description provided for @livePortraitCatalogDialogHint.
  ///
  /// In zh, this message translates to:
  /// **'填写 HTTPS 的 catalog.json 地址，留空则仅使用本机导入与内置示例。'**
  String get livePortraitCatalogDialogHint;

  /// No description provided for @livePortraitCatalogUrlError.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的 https:// 地址，或留空关闭远端目录。'**
  String get livePortraitCatalogUrlError;

  /// No description provided for @livePortraitTriggerAction.
  ///
  /// In zh, this message translates to:
  /// **'触发互动动作'**
  String get livePortraitTriggerAction;

  /// No description provided for @livePortraitPause.
  ///
  /// In zh, this message translates to:
  /// **'暂停'**
  String get livePortraitPause;

  /// No description provided for @livePortraitResume.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get livePortraitResume;

  /// No description provided for @livePortraitSourceBuiltin.
  ///
  /// In zh, this message translates to:
  /// **'内置示例'**
  String get livePortraitSourceBuiltin;

  /// No description provided for @livePortraitSourceLocal.
  ///
  /// In zh, this message translates to:
  /// **'本机导入'**
  String get livePortraitSourceLocal;

  /// No description provided for @livePortraitSourceRemote.
  ///
  /// In zh, this message translates to:
  /// **'远端缓存'**
  String get livePortraitSourceRemote;

  /// No description provided for @livePortraitProceduralBadge.
  ///
  /// In zh, this message translates to:
  /// **'程序化矢量'**
  String get livePortraitProceduralBadge;

  /// No description provided for @livePortraitModelMeta.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 个图层节点 · {p1} 个动作 · {p2}'**
  String livePortraitModelMeta(String p0, String p1, String p2);

  /// No description provided for @livePortraitTapHint.
  ///
  /// In zh, this message translates to:
  /// **'点击画布可触发随机互动动作，或点上方胶囊切换动作；退到后台或开启减少动态效果会自动暂停以省电。'**
  String get livePortraitTapHint;

  /// No description provided for @livePortraitInstalledTitle.
  ///
  /// In zh, this message translates to:
  /// **'已安装立绘包'**
  String get livePortraitInstalledTitle;

  /// No description provided for @livePortraitRemoteTitle.
  ///
  /// In zh, this message translates to:
  /// **'远端按需下载'**
  String get livePortraitRemoteTitle;

  /// No description provided for @livePortraitRemoteEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'尚未配置远端目录。你可以点击右上角「资源源」填入自建 HTTPS catalog.json，或直接导入本机 .zip 动画包。'**
  String get livePortraitRemoteEmptyHint;

  /// No description provided for @livePortraitRemoteNoItems.
  ///
  /// In zh, this message translates to:
  /// **'当前目录中没有可用的立绘包。'**
  String get livePortraitRemoteNoItems;

  /// No description provided for @livePortraitDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除立绘包'**
  String get livePortraitDeleteTitle;

  /// No description provided for @livePortraitDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除「{p0}」及其本地缓存文件吗？'**
  String livePortraitDeleteConfirm(String p0);

  /// No description provided for @livePortraitMute.
  ///
  /// In zh, this message translates to:
  /// **'静音'**
  String get livePortraitMute;

  /// No description provided for @livePortraitUnmute.
  ///
  /// In zh, this message translates to:
  /// **'开启声音'**
  String get livePortraitUnmute;

  /// No description provided for @livePortraitInUseBadge.
  ///
  /// In zh, this message translates to:
  /// **'使用中'**
  String get livePortraitInUseBadge;

  /// No description provided for @livePortraitSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索搭档名称'**
  String get livePortraitSearchHint;

  /// No description provided for @livePortraitSearchEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的搭档'**
  String get livePortraitSearchEmpty;

  /// No description provided for @livePortraitPartnerCount.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 位搭档'**
  String livePortraitPartnerCount(String p0);

  /// No description provided for @livePortraitMotionVoiceSize.
  ///
  /// In zh, this message translates to:
  /// **'动图 {p0} · 语音 {p1}'**
  String livePortraitMotionVoiceSize(String p0, String p1);

  /// No description provided for @livePortraitVoiceReady.
  ///
  /// In zh, this message translates to:
  /// **'含互动音效'**
  String get livePortraitVoiceReady;

  /// No description provided for @livePortraitVoiceMissing.
  ///
  /// In zh, this message translates to:
  /// **'无语音'**
  String get livePortraitVoiceMissing;

  /// No description provided for @livePortraitCatalogResetHint.
  ///
  /// In zh, this message translates to:
  /// **'留空则恢复默认服务端搭档目录，并支持按搭档单独下载动图与语音。'**
  String get livePortraitCatalogResetHint;

  /// No description provided for @livePortraitStorageSummary.
  ///
  /// In zh, this message translates to:
  /// **'已缓存 {p0} 位搭档 · 共 {p1}'**
  String livePortraitStorageSummary(String p0, String p1);

  /// No description provided for @livePortraitTapHintWithVoice.
  ///
  /// In zh, this message translates to:
  /// **'点击画布触发随机动作与互动音效，或点上方胶囊切换；退到后台或开启减少动态效果会自动暂停。'**
  String get livePortraitTapHintWithVoice;

  /// No description provided for @livePortraitPartnerPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择搭档并按需下载'**
  String get livePortraitPartnerPickerTitle;

  /// No description provided for @livePortraitLocalSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'内置与本机导入'**
  String get livePortraitLocalSectionTitle;

  /// No description provided for @livePortraitVoiceUpdateHint.
  ///
  /// In zh, this message translates to:
  /// **'语音有更新'**
  String get livePortraitVoiceUpdateHint;

  /// No description provided for @settingsAdvancedAppearanceTitle.
  ///
  /// In zh, this message translates to:
  /// **'高级外观与实验性动效'**
  String get settingsAdvancedAppearanceTitle;

  /// No description provided for @settingsAdvancedAppearanceSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'界面模式 · 装饰图 · 纸屑与波浪进度条'**
  String get settingsAdvancedAppearanceSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
