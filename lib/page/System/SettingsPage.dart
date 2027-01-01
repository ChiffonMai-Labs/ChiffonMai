import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcGatewaySettings.dart';
import '../../service/Community/CommentBlockStore.dart';
import '../../service/LivePortrait/LivePortraitStore.dart';
import '../../service/RankingList/RankingUploadGuard.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppLanguagePreferences.dart';
import '../../utils/AppModePreferences.dart';
import '../../utils/AppScalePreferences.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ConfettiPreferences.dart';
import '../../utils/ExportSettings.dart';
import '../../utils/ListSwipePreferences.dart';
import '../../utils/NavigationPreferences.dart';
import '../../utils/RatingSegmentPreferences.dart';
import '../../utils/SearchInteractionPreferences.dart';
import '../../utils/SystemWallpaperColor.dart';
import '../../utils/ThemeManager.dart';
import '../../utils/WavyProgressPreferences.dart';
import '../../widgets/AppColorPickerDialog.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/AppUpdateAutoInstallControl.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/SettingsGroupUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/SongDetailDifficultySettings.dart';
import '../../widgets/ThemeAwareBackground.dart';
import '../../widgets/ThemePreferenceControls.dart';
import '../App/OnboardingPage.dart';
import '../Community/IssueCreatePage.dart';
import 'LivePortraitPreviewPage.dart';
import 'WallpaperCropPage.dart';
/// 设置页（独立页面，从首页主题弹窗"更多设置"进入）
///
/// 提供：
///   - 主题色：8 个预设色 + 自定义 ColorPicker；通过 `ColorScheme.fromSeed`
///     派生整套配色，主色变化时 60+ 页面同步更新
///   - 背景图：从相册选图，复制到应用文档目录持久化；可恢复默认 asset
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ImagePicker _picker = ImagePicker();
  bool _pickingImage = false;
  bool _readingSystemWallpaperColor = false;
  int _tab = 0;

  /// AWMC 网关同步前探活超时（秒）。默认 15 秒，见「同步与网关」分区。
  int _awmcProbeTimeoutSeconds = AwmcGatewaySettings.defaultProbeTimeoutSeconds;
  late final Listenable _settingsListenable = Listenable.merge([
    ThemeManager().seedColorNotifier,
    ThemeManager().customBackgroundPathNotifier,
    ThemeManager().chiffonOpacityNotifier,
    ThemeManager().pureBlackNotifier,
    ThemeManager().notifier,
  ]);

  @override
  void initState() {
    super.initState();
    AppLanguagePreferences.instance.load();
    AppModePreferences.instance.load();
    AppScalePreferences.instance.load();
    SearchInteractionPreferences.instance.load();
    RatingSegmentPreferences.instance.load();
    NavigationPreferences.instance.load();
    ConfettiPreferences.instance.load();
    WavyProgressPreferences.instance.load();
    ListSwipePreferences.instance.load();
    CommentBlockStore.syncWithServer();
    AwmcGatewaySettings.loadProbeTimeoutSeconds().then((seconds) {
      if (mounted) setState(() => _awmcProbeTimeoutSeconds = seconds);
    });
  }

  bool get _backgroundsDisabled =>
      Theme.of(context).brightness == Brightness.dark &&
      ThemeManager().pureBlackEnabled;

  /// 预设色板（覆盖常见色调；保留原默认灰青作为第一位）
  static const List<Color> _presetColors = [
    Color(0xFF006A6A), // 默认青绿
    Color(0xFF1976D2), // 蓝
    Color(0xFF388E3C), // 绿
    Color(0xFF7B1FA2), // 紫
    Color(0xFFE65100), // 橙
    Color(0xFFC2185B), // 粉
    Color(0xFFD32F2F), // 红
    Color(0xFF00796B), // 青
  ];

  // ============ 图片操作 ============

  /// 清空 custom_bg 目录下的旧壁纸文件（background.* 和 background_*），[keep] 除外
  /// 避免旧文件残留 + Flutter ImageCache 命中同一 path 时的解码陈旧
  Future<void> _clearOldBackgroundFiles(Directory dir, {String? keep}) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File &&
          entity.path != keep &&
          p.basename(entity.path).toLowerCase().startsWith('background')) {
        try {
          // 同步 evict Flutter 解码缓存
          PaintingBinding.instance.imageCache
              .evict(FileImage(entity), includeLive: true);
          await entity.delete();
        } catch (_) {}
      }
    }
  }

  Future<void> _pickBackground() async {
    if (_pickingImage || _readingSystemWallpaperColor || _backgroundsDisabled) {
      return;
    }
    setState(() => _pickingImage = true);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 92,
        maxWidth: 2560,
        maxHeight: 2560,
      );
      if (photo == null || !mounted || _backgroundsDisabled) return;

      // 先裁剪，确认后才写入；取消时旧壁纸不受影响。
      final cropped = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
            builder: (_) => WallpaperCropPage(imagePath: photo.path)),
      );
      if (cropped == null || !mounted || _backgroundsDisabled) return;

      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'custom_bg'));
      if (!await dir.exists()) await dir.create(recursive: true);

      // 每次用新文件名：新壁纸写好并生效后才清理旧文件，
      // 中途失败不会丢掉旧壁纸，也不用处理同路径的解码缓存。
      final destPath = p.join(
          dir.path, 'background_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await File(destPath).writeAsBytes(cropped, flush: true);

      await ThemeManager().setCustomBackgroundPath(destPath);
      await _clearOldBackgroundFiles(dir, keep: destPath);
      final themed = await _applyWallpaperThemeColor(destPath);
      if (mounted) {
        AppToast.show(
          themed
              ? context.l10n.wallpaperAndThemeApplied
              : context.l10n.wallpaperApplied,
          tone: AppToastTone.success,
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(e, stage: '选择壁纸', title: context.l10n.helpPickTitle);
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  /// 从新壁纸取色并设为主题色，失败时保留原主题色。
  ///
  /// 取色是纯 Dart 算法（`ColorScheme.fromImageProvider`），不依赖系统的动态取色，
  /// Android 各版本和 iOS 行为一致；图片先缩小再取色，不会卡界面。
  Future<bool> _applyWallpaperThemeColor(String path) async {
    try {
      final scheme = await ColorScheme.fromImageProvider(
        provider: ResizeImage(FileImage(File(path)), width: 128),
      );
      await ThemeManager().setSeedColor(scheme.primary);
      return true;
    } catch (e) {
      debugPrint('壁纸取色失败: $e');
      return false;
    }
  }

  /// 手动应用一次系统配色，并复用现有主题色的持久化流程。
  Future<void> _useSystemWallpaperColor() async {
    if (_readingSystemWallpaperColor || _pickingImage) return;
    final previousSeed = ThemeManager().seedColor;
    setState(() => _readingSystemWallpaperColor = true);
    try {
      final color = await SystemWallpaperColor.read();
      // 离页或用户已选择其他主题色时，丢弃这次迟到的结果。
      if (!mounted || ThemeManager().seedColor != previousSeed) return;
      if (color == null) {
        AppToast.show(
          context.l10n.wallpaperColorUnsupported,
          tone: AppToastTone.warning,
        );
        return;
      }
      await ThemeManager().setSeedColor(color);
      if (mounted) {
        AppToast.show(
          context.l10n.wallpaperColorApplied,
          tone: AppToastTone.success,
        );
      }
    } catch (e) {
      debugPrint('读取系统壁纸配色失败: $e');
      if (mounted) {
        AppToast.show(
          context.l10n.wallpaperColorFailed,
          tone: AppToastTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _readingSystemWallpaperColor = false);
    }
  }

  Future<void> _resetBackground() async {
    final current = ThemeManager().customBackgroundPath;
    await ThemeManager().setCustomBackgroundPath(null);
    // 删除已选文件 + evict 缓存
    if (current != null) {
      try {
        PaintingBinding.instance.imageCache
            .evict(FileImage(File(current)), includeLive: true);
        final f = File(current);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    // 同时清理目录下其他残留 background.*
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'custom_bg'));
      await _clearOldBackgroundFiles(dir);
    } catch (_) {}
    if (mounted) {
      AppToast.show(
        context.l10n.backgroundReset,
        tone: AppToastTone.success,
      );
    }
  }

  // ============ 主题色操作 ============

  /// 弹出取色器选自定义主题色。
  ///
  /// 这里**换掉了 `flutter_colorpicker` 的 `ColorPicker`**：那个组件的取色区
  /// 宽度写死 `colorPickerWidth: 300`（见 colorpicker.dart 的 build），
  /// 而 AlertDialog 在手机上给 content 的宽度只有 280-40 ≈ 240dp ——
  /// 于是取色区**横向溢出**，右边一大块被裁掉/摸不到，用户只能在少数几个
  /// 恰好落在可见区域的位置取到色，表现就是「取色器用不了，只能用预设色」。
  ///
  /// 现在复用 `AppColorPickerDialog.dart`：宽度自适应，
  /// 颜色存在 dialog 自己的 state 里（不依赖外层闭包变量），拖动即刷新预览。
  Future<void> _pickCustomColor() async {
    final picked = await showAppColorPicker(
      context,
      title: context.l10n.customColor,
      initial: ThemeManager().seedColor ?? AppTheme.defaultLightSeed,
    );
    if (mounted && picked != null) {
      await ThemeManager().setSeedColor(picked);
      if (mounted) {
        AppToast.show(
          context.l10n.themeColorUpdated,
          tone: AppToastTone.success,
        );
      }
    }
  }

  /// 恢复默认主题色。
  Future<void> _resetSeed() async {
    await ThemeManager().setSeedColor(null);
    if (mounted) {
      AppToast.show(
        context.l10n.themeColorReset,
        tone: AppToastTone.success,
      );
    }
  }

  List<Widget> _buildSearchInteractionRows() {
    final preferences = SearchInteractionPreferences.instance;
    return [
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => SettingsSegmentRow<HomeSearchScope>(
          icon: Icons.search_rounded,
          title: context.l10n.homeSearchScope,
          values: HomeSearchScope.values,
          value: preferences.homeSearchScope,
          label: (scope) => switch (scope) {
            HomeSearchScope.feature => context.l10n.searchFeatures,
            HomeSearchScope.song => context.l10n.searchSongs,
            HomeSearchScope.both => context.l10n.searchBoth,
          },
          onChanged: preferences.loaded
              ? (scope) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  preferences.setHomeSearchScope(scope);
                }
              : null,
        ),
      ),
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => SettingsSegmentRow<SearchInteractionMode>(
          icon: Icons.dashboard_customize_outlined,
          title: context.l10n.searchMode,
          values: SearchInteractionMode.values,
          value: preferences.mode,
          label: (mode) => mode == SearchInteractionMode.inline
              ? context.l10n.searchInline
              : context.l10n.searchOverlay,
          onChanged: preferences.loaded
              ? (mode) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  preferences.setMode(mode);
                }
              : null,
          hint: preferences.usesOverlay
              ? context.l10n.searchOverlayHint
              : context.l10n.searchInlineHint,
        ),
      ),
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => SettingsSwitchRow(
          icon: Icons.manage_search_rounded,
          title: context.l10n.showMatchInfo,
          subtitle: context.l10n.showMatchInfoHint,
          value: preferences.showMatchInfo,
          onChanged: preferences.loaded ? preferences.setShowMatchInfo : null,
        ),
      ),
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => SettingsSwitchRow(
          icon: Icons.keyboard_alt_outlined,
          title: context.l10n.searchAvoidKeyboard,
          subtitle: context.l10n.searchAvoidKeyboardHint,
          value: preferences.avoidKeyboard,
          onChanged: preferences.loaded ? preferences.setAvoidKeyboard : null,
        ),
      ),
    ];
  }

  String _swipeActionLabel(BuildContext context, SongSearchSwipeAction action) =>
      switch (action) {
        SongSearchSwipeAction.favorite =>
          context.l10n.songSearchSwipeActionFavorite,
        SongSearchSwipeAction.nextPlay =>
          context.l10n.songSearchSwipeActionNextPlay,
        SongSearchSwipeAction.previewAudio =>
          context.l10n.songSearchSwipeActionPreview,
        SongSearchSwipeAction.copyTitle =>
          context.l10n.songSearchSwipeActionCopyTitle,
        SongSearchSwipeAction.copySongId =>
          context.l10n.songSearchSwipeActionCopyId,
        SongSearchSwipeAction.openDetail =>
          context.l10n.songSearchSwipeActionOpenDetail,
        SongSearchSwipeAction.none => context.l10n.songSearchSwipeActionNone,
      };

  IconData _swipeActionIcon(SongSearchSwipeAction action) => switch (action) {
        SongSearchSwipeAction.favorite => Icons.favorite_rounded,
        SongSearchSwipeAction.nextPlay => Icons.playlist_add_rounded,
        SongSearchSwipeAction.previewAudio => Icons.play_arrow_rounded,
        SongSearchSwipeAction.copyTitle => Icons.content_copy_rounded,
        SongSearchSwipeAction.copySongId => Icons.tag_rounded,
        SongSearchSwipeAction.openDetail => Icons.info_outline_rounded,
        SongSearchSwipeAction.none => Icons.block_rounded,
      };

  Future<void> _chooseSwipeAction({required bool isLeft}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final preferences = SearchInteractionPreferences.instance;
    final current =
        isLeft ? preferences.leftSwipeAction : preferences.rightSwipeAction;
    final title = isLeft
        ? context.l10n.songSearchSwipeLeft
        : context.l10n.songSearchSwipeRight;
    final picked = await showDialog<SongSearchSwipeAction>(
      context: context,
      builder: (dialogContext) => AppAlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final action in SongSearchSwipeAction.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppDialogOption(
                    title: _swipeActionLabel(dialogContext, action),
                    selected: action == current,
                    leading: Icon(_swipeActionIcon(action)),
                    trailing: action == current
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () => Navigator.pop(dialogContext, action),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.cancel),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    if (isLeft) {
      await preferences.setLeftSwipeAction(picked);
    } else {
      await preferences.setRightSwipeAction(picked);
    }
  }

  Widget _buildListSwipeRow() {
    final preferences = ListSwipePreferences.instance;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) => SettingsSwitchRow(
        icon: Icons.swipe_left_rounded,
        title: context.l10n.listSwipeActionsTitle,
        subtitle:
            '${context.l10n.listSwipeActionsToggleHint} ${context.l10n.listSwipeActionsScopeHint}',
        value: preferences.enabled,
        onChanged: preferences.loaded ? preferences.setEnabled : null,
      ),
    );
  }

  List<Widget> _buildSongSearchSwipeRows() {
    final preferences = SearchInteractionPreferences.instance;
    return [
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => SettingsActionRow(
          icon: _swipeActionIcon(preferences.leftSwipeAction),
          title: context.l10n.songSearchSwipeLeft,
          subtitle: context.l10n.songSearchSwipeSettingsHint,
          valueText: _swipeActionLabel(context, preferences.leftSwipeAction),
          enabled: preferences.loaded,
          onTap: preferences.loaded ? () => _chooseSwipeAction(isLeft: true) : null,
        ),
      ),
      ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => SettingsActionRow(
          icon: _swipeActionIcon(preferences.rightSwipeAction),
          title: context.l10n.songSearchSwipeRight,
          valueText: _swipeActionLabel(context, preferences.rightSwipeAction),
          enabled: preferences.loaded,
          onTap:
              preferences.loaded ? () => _chooseSwipeAction(isLeft: false) : null,
        ),
      ),
    ];
  }

  Widget _buildRatingSegmentRow() {
    final preferences = RatingSegmentPreferences.instance;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) => SettingsSegmentRow<RatingSegmentMode>(
        icon: Icons.stacked_line_chart_rounded,
        title: context.l10n.ratingSegmentTitle,
        values: RatingSegmentMode.values,
        value: preferences.mode,
        label: (mode) => mode == RatingSegmentMode.standard
            ? context.l10n.ratingSegmentStandard
            : context.l10n.ratingSegmentDetailed,
        onChanged: preferences.loaded ? preferences.setMode : null,
        hint: preferences.isDetailed
            ? context.l10n.ratingSegmentDetailedHint
            : context.l10n.ratingSegmentStandardHint,
      ),
    );
  }

  // ============ UI ============

  void _selectTab(int index) {
    if (index == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final motion =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    return BackgroundPageScaffold(
      title: context.l10n.settingsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              4,
              AppDesignTokens.gutter,
              8,
            ),
            child: SegmentedTabs(
              height: 42,
              items: [
                SegmentedTabItem(context.l10n.appearance),
                SegmentedTabItem(context.l10n.interaction),
                SegmentedTabItem(context.l10n.other),
              ],
              selectedIndex: _tab.clamp(0, 2),
              onChanged: _selectTab,
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _settingsListenable,
              // 切换时直接卸载旧列表，避免重置滚动位置后旧页顶部再次闪现。
              builder: (context, _) => TweenAnimationBuilder<double>(
                key: ValueKey(_tab),
                duration: motion,
                curve: AppDesignTokens.emphasizedCurve,
                tween: Tween(begin: 0.0, end: 1.0),
                builder: (_, opacity, child) =>
                    Opacity(opacity: opacity, child: child),
                child: ListView(
                  primary: false,
                  padding: EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    6,
                    AppDesignTokens.gutter,
                    20 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    switch (_tab) {
                      0 => _buildAppearanceTab(),
                      1 => _buildInteractionTab(),
                      _ => _buildOtherTab(),
                    },
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabColumn(List<Widget> sections) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, section) in sections.indexed)
            Padding(
              padding: EdgeInsets.only(
                bottom: index == sections.length - 1 ? 0 : 18,
              ),
              child: section,
            ),
        ],
      );

  Widget _buildAppearanceTab() {
    final l10n = context.l10n;
    final disabled = _backgroundsDisabled;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final manager = ThemeManager();
    final bgPath = manager.customBackgroundPath;

    Widget dimIfDisabled(Widget child) => AbsorbPointer(
          absorbing: disabled,
          child: ExcludeFocus(
            excluding: disabled,
            child: AnimatedOpacity(
              opacity: disabled ? 0.42 : 1,
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
              child: child,
            ),
          ),
        );

    return _tabColumn([
      _buildPreviewBanner(),
      // 组 1：主题与显示
      SettingsGroup(
        title: l10n.settingsGroupThemeDisplay,
        children: [
          SettingsSegmentRow<ThemeMode>(
            icon: Icons.contrast_rounded,
            title: l10n.themeMode,
            values: const [
              ThemeMode.light,
              ThemeMode.dark,
              ThemeMode.system,
            ],
            value: manager.themeMode,
            label: (mode) => switch (mode) {
              ThemeMode.light => l10n.lightMode,
              ThemeMode.dark => l10n.darkMode,
              ThemeMode.system => l10n.followSystem,
            },
            onChanged: manager.setThemeMode,
          ),
          if (dark)
            SettingsSwitchRow(
              icon: Icons.dark_mode_rounded,
              title: l10n.pureBlack,
              subtitle: l10n.pureBlackHint,
              value: manager.pureBlackEnabled,
              onChanged: manager.setPureBlackEnabled,
            ),
          _buildColorPaletteRow(),
          ListenableBuilder(
            listenable: AppScalePreferences.instance,
            builder: (context, _) {
              final scalePrefs = AppScalePreferences.instance;
              return SettingsSwitchRow(
                icon: Icons.aspect_ratio_rounded,
                title: l10n.displayScaleTitle,
                subtitle: l10n.displayScaleHint,
                value: scalePrefs.enabled,
                onChanged: scalePrefs.loaded
                    ? (enabled) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        scalePrefs.setEnabled(enabled);
                      }
                    : null,
              );
            },
          ),
          ListenableBuilder(
            listenable: AppModePreferences.instance,
            builder: (context, _) {
              final modePrefs = AppModePreferences.instance;
              return SettingsSegmentRow<AppDisplayMode>(
                icon: Icons.dashboard_customize_outlined,
                title: l10n.displayModeTitle,
                values: AppDisplayMode.values,
                value: modePrefs.mode,
                label: (mode) => mode == AppDisplayMode.standard
                    ? l10n.displayModeStandard
                    : l10n.displayModeSimple,
                onChanged: modePrefs.loaded
                    ? (mode) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        modePrefs.setMode(mode);
                      }
                    : null,
                hint: modePrefs.isSimple
                    ? l10n.displayModeSimpleHint
                    : l10n.displayModeStandardHint,
              );
            },
          ),
        ],
      ),
      // 组 2：背景与看板搭档
      SettingsGroup(
        title: l10n.settingsGroupBackgroundCompanion,
        children: [
          dimIfDisabled(_buildBackgroundRow(enabled: !disabled)),
          if (!disabled && bgPath != null)
            SettingsActionRow(
              icon: Icons.restore_rounded,
              title: l10n.restoreDefaults,
              onTap: _resetBackground,
            ),
          if (Platform.isAndroid)
            SettingsActionRow(
              icon: Icons.palette_outlined,
              title: _readingSystemWallpaperColor
                  ? l10n.reading
                  : l10n.useSystemWallpaperColor,
              subtitle: l10n.systemWallpaperHint,
              enabled: !_readingSystemWallpaperColor && !_pickingImage,
              trailing: _readingSystemWallpaperColor
                  ? const ExpressiveLoadingIndicator(size: 16)
                  : null,
              showChevron: !_readingSystemWallpaperColor,
              onTap: _readingSystemWallpaperColor || _pickingImage
                  ? null
                  : _useSystemWallpaperColor,
            ),
          ListenableBuilder(
            listenable: Listenable.merge([
              manager.notifier,
              manager.lightOverlayNotifier,
              manager.pureBlackNotifier,
            ]),
            builder: (context, _) {
              final overlayDisabled = dark && manager.pureBlackEnabled;
              return SettingsSliderRow(
                icon: Icons.opacity_rounded,
                title: l10n.backgroundOpacity,
                valueText: '${(manager.lightOverlayOpacity * 100).round()}%',
                value: manager.lightOverlayOpacity,
                min: 0,
                max: 1,
                divisions: 20,
                onChanged:
                    overlayDisabled ? null : manager.setLightOverlayOpacity,
                hint: dark
                    ? l10n.backgroundDarkHint
                    : l10n.backgroundLightHint,
              );
            },
          ),
          ValueListenableBuilder<LivePortraitCompanionState>(
            valueListenable: LivePortraitStore.instance.companionNotifier,
            builder: (context, companion, _) {
              String styleLabel(LivePortraitHomeStyle style) => switch (style) {
                    LivePortraitHomeStyle.stageDrawer =>
                      l10n.livePortraitHomeStyleStageDrawer,
                    LivePortraitHomeStyle.fullscreenHud =>
                      l10n.livePortraitHomeStyleFullscreenHud,
                    LivePortraitHomeStyle.heroHeader =>
                      l10n.livePortraitHomeStyleHeroHeader,
                  };
              String styleDesc(LivePortraitHomeStyle style) => switch (style) {
                    LivePortraitHomeStyle.stageDrawer =>
                      l10n.livePortraitHomeStyleStageDrawerDesc,
                    LivePortraitHomeStyle.fullscreenHud =>
                      l10n.livePortraitHomeStyleFullscreenHudDesc,
                    LivePortraitHomeStyle.heroHeader =>
                      l10n.livePortraitHomeStyleHeroHeaderDesc,
                  };
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SettingsSwitchRow(
                    icon: Icons.home_outlined,
                    title: l10n.livePortraitHomeCompanionTitle,
                    subtitle: l10n.livePortraitHomeCompanionSubtitle,
                    value: companion.enabled,
                    onChanged: (next) async {
                      await LivePortraitStore.instance
                          .saveHomeCompanionEnabled(next);
                      if (!context.mounted) return;
                      AppToast.show(
                        next
                            ? context.l10n.livePortraitHomeCompanionEnabledToast
                            : context
                                .l10n.livePortraitHomeCompanionDisabledToast,
                        tone: next ? AppToastTone.success : AppToastTone.info,
                      );
                    },
                  ),
                  AnimatedSize(
                    duration: AppDesignTokens.motion(
                      context,
                      AppDesignTokens.fastMotion,
                    ),
                    curve: AppDesignTokens.emphasizedCurve,
                    alignment: Alignment.topCenter,
                    child: !companion.enabled
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.livePortraitHomeStyleTitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final style
                                        in LivePortraitHomeStyle.values)
                                      FilterPill(
                                        label: styleLabel(style),
                                        selected: companion.homeStyle == style,
                                        onTap: () async {
                                          if (companion.homeStyle == style) {
                                            return;
                                          }
                                          await LivePortraitStore.instance
                                              .saveHomeStyle(style);
                                          if (!context.mounted) return;
                                          AppToast.show(
                                            context.l10n
                                                .livePortraitHomeStyleChangedToast(
                                              styleLabel(style),
                                            ),
                                            tone: AppToastTone.success,
                                          );
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  styleDesc(companion.homeStyle),
                                  softWrap: true,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.35,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
          SettingsActionRow(
            icon: Icons.play_circle_outline_rounded,
            title: l10n.livePortraitOpenButton,
            subtitle: l10n.livePortraitSettingsHint,
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LivePortraitPreviewPage(),
                ),
              );
            },
          ),
        ],
      ),
      // 组 3：更多细节（折叠）
      SettingsCollapsibleGroup(
        groupTitle: l10n.settingsGroupMoreDetails,
        icon: Icons.tune_rounded,
        title: l10n.settingsAdvancedAppearanceTitle,
        subtitle: l10n.settingsAdvancedAppearanceSubtitle,
        initiallyExpanded: false,
        children: [
          dimIfDisabled(_buildChiffonRow(enabled: !disabled)),
          const ConfettiControls(),
          _buildWavyProgressRow(),
        ],
      ),
    ]);
  }

  Widget _buildInteractionTab() {
    final l10n = context.l10n;
    return _tabColumn([
      SettingsGroup(
        title: l10n.settingsGroupSongDetail,
        children: [
          const SongDetailDifficultySettings(),
          const SongDetailDifficultyMemorySettings(),
          _buildRatingSegmentRow(),
        ],
      ),
      SettingsGroup(
        title: l10n.navigationExperience,
        children: const [NavigationControls()],
      ),
      SettingsGroup(
        title: l10n.settingsGroupSearchGesture,
        children: [
          ..._buildSearchInteractionRows(),
          _buildListSwipeRow(),
          ..._buildSongSearchSwipeRows(),
        ],
      ),
    ]);
  }

  Widget _buildWavyProgressRow() {
    final preferences = WavyProgressPreferences.instance;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSwitchRow(
            icon: Icons.waves_rounded,
            title: context.l10n.wavyProgressBar,
            subtitle: context.l10n.wavyProgressBarToggleHint,
            value: preferences.enabled,
            onChanged: preferences.loaded ? preferences.setEnabled : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(60, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: const SmoothLinearProgressIndicator(
                    value: 0.68,
                    minHeight: 5,
                    allowWavy: true,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.l10n.wavyProgressBarScopeHint,
                  style: SettingsTypography.rowSubtitle(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockedUsersSection() => SettingsGroup(
        title: context.l10n.blockedUsersSection,
        children: [
          SettingsActionRow(
            icon: Icons.leaderboard_outlined,
            title: context.l10n.participationTitle,
            onTap: _showParticipation,
          ),
          ValueListenableBuilder<int>(
            valueListenable: CommentBlockStore.revision,
            builder: (context, _, __) => FutureBuilder<List<BlockedCommentUser>>(
              future: CommentBlockStore.load(),
              builder: (context, snapshot) {
                final count = snapshot.data?.length ?? 0;
                return SettingsActionRow(
                  icon: Icons.block_outlined,
                  title: context.l10n.blockedUsersEntry,
                  subtitle: count == 0
                      ? context.l10n.blockedUsersEmpty
                      : context.l10n.blockedUsersHint,
                  valueText: count == 0 ? null : '$count',
                  valueNumeric: true,
                  onTap: _showBlockedUsers,
                );
              },
            ),
          ),
        ],
      );

  Future<void> _showParticipation() async {
    final player = await RankingUploadGuard.currentPlayer();
    if (!mounted) return;
    if (player == null) {
      AppToast.showError(RankingUploadGuard.loginError());
      return;
    }
    final request = RankingUploadGuard.refreshStatus(player);
    final appeal = await showDialog<bool>(
      context: context,
      builder: (dialog) => AppAlertDialog(
        title: Text(dialog.l10n.participationTitle),
        content: SingleChildScrollView(
          child: FutureBuilder<RankingGuardState?>(
            future: request,
            builder: (context, snapshot) {
              final l = context.l10n;
              final state = snapshot.data;
              final since = RankingUploadGuard.since(player);
              final restricted = state != null && state != RankingGuardState.normal;
              final description = switch (state) {
                RankingGuardState.normal => l.participationNormal,
                RankingGuardState.frozen => l.participationFrozen,
                RankingGuardState.blacklisted => l.participationBlocked,
                null => snapshot.connectionState == ConnectionState.done
                    ? l.participationUnknown : l.flowLoading2,
              };
              return Text([
                player,
                description,
                if (restricted && since != null)
                  '${l.participationSince}  ${MaterialLocalizations.of(context).formatMediumDate(since)} ${TimeOfDay.fromDateTime(since).format(context)}',
                if (restricted) l.participationUntil,
              ].join('\n\n'));
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(dialog.l10n.featureClose)),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: Text(dialog.l10n.participationAppeal)),
        ],
      ),
    );
    if (!mounted || appeal != true) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => IssueCreatePage(reviewAccount: player)));
  }

  Future<void> _showBlockedUsers() => showDialog<void>(
        context: context,
        builder: (_) => const _BlockedUsersDialog(),
      );

  Widget _buildOtherTab() => _tabColumn([
        SettingsGroup(
          title: context.l10n.settingsGroupGeneralUpdate,
          children: [
            _buildLanguageRow(),
            if (Platform.isAndroid)
              const AppUpdateAutoInstallControl(embeddedInSettingsRow: true),
            SettingsActionRow(
              icon: Icons.menu_book_outlined,
              title: context.l10n.featureGuide,
              subtitle: context.l10n.featureGuideHint,
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OnboardingPage(),
                  ),
                );
              },
            ),
          ],
        ),
        _buildBlockedUsersSection(),
        SettingsGroup(
          title: context.l10n.syncAndGateway,
          children: [
            _buildAwmcGatewayRow(),
            _buildExportRow(),
          ],
        ),
      ]);

  Widget _buildLanguageRow() {
    final preferences = AppLanguagePreferences.instance;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) => SettingsActionRow(
        icon: Icons.language_rounded,
        title: context.l10n.language,
        valueText: preferences.language.nativeName ?? context.l10n.followSystem,
        footer: Text(
          context.l10n.languageTranslationDisclaimer,
          style: SettingsTypography.rowSubtitle(context),
        ),
        enabled: preferences.loaded,
        onTap: preferences.loaded ? _chooseLanguage : null,
      ),
    );
  }

  Future<void> _chooseLanguage() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final preferences = AppLanguagePreferences.instance;
    final picked = await showDialog<AppLanguage>(
      context: context,
      builder: (dialogContext) => AppAlertDialog(
        title: Text(dialogContext.l10n.language),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final language in AppLanguage.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppDialogOption(
                    title:
                        language.nativeName ?? dialogContext.l10n.followSystem,
                    selected: language == preferences.language,
                    leading: Icon(language == preferences.language
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded),
                    onTap: () => Navigator.pop(dialogContext, language),
                  ),
                ),
              // 翻译准确性声明：非简体中文均为翻译文本。
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  dialogContext.l10n.languageTranslationDisclaimer,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: Theme.of(dialogContext)
                          .colorScheme
                          .onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.cancel),
          )
        ],
      ),
    );
    if (picked == null || !mounted) return;
    final saved = await preferences.setLanguage(picked);
    if (!saved && mounted) {
      AppToast.show(
        context.l10n.languageSaveFailed,
        tone: AppToastTone.error,
      );
    }
  }

  /// 紧凑实时预览横幅：真实背景组件缩略图 + 当前四色板。
  Widget _buildPreviewBanner() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    Widget swatch(String label, Color color) => Expanded(
          child: Column(
            children: [
              Container(
                height: 22,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.8),
                    width: 0.75,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
    return AppCard(
      radius: AppDesignTokens.radiusCard,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            child: SizedBox(
              width: 108,
              height: 70,
              child: ColoredBox(
                color: scheme.surface,
                child: ThemeAwareBackground(
                  child: Center(
                    child: Container(
                      width: 82,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.card(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.preview,
                            style: TextStyle(
                              fontSize: 8.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'ChiffonMai',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 10,
                            width: 44,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.preview,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    swatch(l10n.primaryColor, scheme.primary),
                    const SizedBox(width: 6),
                    swatch(l10n.secondaryColor, scheme.secondary),
                    const SizedBox(width: 6),
                    swatch(l10n.tertiaryColor, scheme.tertiary),
                    const SizedBox(width: 6),
                    swatch(l10n.surfaceColor, scheme.surface),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorPaletteRow() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final current = ThemeManager().seedColor;
    final customSelected = current != null &&
        !_presetColors.any((c) => c.toARGB32() == current.toARGB32());

    Widget dot(double size, Color color, bool selected, VoidCallback onTap) =>
        PressScale(
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.onSurface : scheme.outlineVariant,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: selected
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: ThemeData.estimateBrightnessForColor(color) ==
                              Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                    )
                  : null,
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SettingsIconTile(icon: Icons.palette_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.themeColor,
                  style: SettingsTypography.rowTitle(context),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _pickCustomColor,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Text(
                    l10n.customColor,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ),
              if (current != null) ...[
                Text(
                  '·',
                  style: TextStyle(color: scheme.outlineVariant),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _resetSeed,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Text(
                      l10n.restoreDefaults,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final count = _presetColors.length + (customSelected ? 1 : 0);
              final size = ((constraints.maxWidth - gap * (count - 1)) / count)
                  .floorToDouble()
                  .clamp(24.0, 34.0);
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (index, color) in _presetColors.indexed)
                    dot(
                      size,
                      color,
                      current == null
                          ? index == 0
                          : current.toARGB32() == color.toARGB32(),
                      () async {
                        await ThemeManager().setSeedColor(color);
                        if (!context.mounted) return;
                        AppToast.show(
                          context.l10n.themeColorUpdated,
                          tone: AppToastTone.success,
                        );
                      },
                    ),
                  if (customSelected) dot(size, current, true, _pickCustomColor),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundRow({required bool enabled}) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final bgPath = ThemeManager().customBackgroundPath;
    Widget fallbackThumb() => Image.asset(
          'assets/bg/background.webp',
          fit: BoxFit.cover,
          cacheWidth: 160,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => ColoredBox(
            color: scheme.primary.withValues(alpha: 0.14),
            child: Icon(Icons.wallpaper_rounded, size: 18, color: scheme.primary),
          ),
        );
    final subtitleParts = [
      bgPath == null ? l10n.builtInBackground : l10n.customBackground,
      if (AppModeScope.isSimpleOf(context)) l10n.simpleModeBackgroundHiddenHint,
      if (!enabled) l10n.pureBlackBackgroundDisabled,
    ];
    final canPick = enabled && !_pickingImage && !_readingSystemWallpaperColor;
    return SettingsActionRow(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.9),
            width: 0.75,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: bgPath == null
            ? fallbackThumb()
            : Image.file(
                File(bgPath),
                key: ValueKey(bgPath),
                fit: BoxFit.cover,
                cacheWidth: 160,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => fallbackThumb(),
              ),
      ),
      title: l10n.backgroundImage,
      subtitle: subtitleParts.join(' · '),
      enabled: enabled,
      showChevron: false,
      trailing: _pickingImage
          ? const ExpressiveLoadingIndicator(size: 16)
          : SettingsInlinePillButton(
              label: l10n.settingsChangeAction,
              onTap: canPick ? _pickBackground : null,
            ),
      onTap: canPick ? _pickBackground : null,
    );
  }

  Widget _buildChiffonRow({required bool enabled}) {
    final l10n = context.l10n;
    final opacity = ThemeManager().chiffonOpacity;
    return SettingsSliderRow(
      icon: Icons.auto_awesome_outlined,
      title: l10n.decorationOpacity,
      valueText: '${(opacity * 100).round()}%',
      value: opacity,
      min: 0,
      max: 1,
      divisions: 20,
      onChanged: enabled ? ThemeManager().setChiffonOpacity : null,
      hint: l10n.decorationOpacityHint,
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SettingsInlinePillButton(
            label: l10n.hide,
            onTap: !enabled || opacity == 0.0
                ? null
                : () => ThemeManager().setChiffonOpacity(0.0),
          ),
          const SizedBox(width: 8),
          SettingsInlinePillButton(
            label: l10n.restoreDefaults,
            onTap: !enabled ? null : () => ThemeManager().setChiffonOpacity(0.40),
          ),
        ],
      ),
    );
  }

  /// 收藏夹导出格式说明（固定 `.cmf`，只读徽章展示）。
  Widget _buildExportRow() => SettingsActionRow(
        icon: Icons.description_outlined,
        title: context.l10n.favoriteExportExtension,
        footer: Text(
          context.l10n
              .exportDescription(ExportSettings.favoriteExtensionWithDot),
          style: SettingsTypography.rowSubtitle(context),
        ),
        valueBadge: ExportSettings.favoriteExtensionWithDot,
        showChevron: false,
      );

  /// AWMC 网关「同步前探活」超时设置行。
  Widget _buildAwmcGatewayRow() => SettingsActionRow(
        icon: Icons.sync_alt_rounded,
        title: context.l10n.gatewayTimeout,
        subtitle: context.l10n.gatewayTimeoutHint,
        valueText: context.l10n.secondsValue(_awmcProbeTimeoutSeconds),
        valueNumeric: true,
        valueAccent: true,
        onTap: _editAwmcProbeTimeout,
      );

  Future<void> _editAwmcProbeTimeout() async {
    final seconds = await showDialog<int>(
      context: context,
      builder: (_) =>
          _AwmcProbeTimeoutDialog(initial: _awmcProbeTimeoutSeconds),
    );
    if (seconds == null || !mounted) return;
    await AwmcGatewaySettings.saveProbeTimeoutSeconds(seconds);
    if (!mounted) return;
    setState(() =>
        _awmcProbeTimeoutSeconds = AwmcGatewaySettings.clampSeconds(seconds));
    AppToast.show(
      context.l10n.gatewayTimeoutSaved(_awmcProbeTimeoutSeconds),
      tone: AppToastTone.success,
    );
  }
}

/// AWMC 网关检测超时的输入对话框（默认 15 秒，允许 5–60 秒）。
class _BlockedUsersDialog extends StatefulWidget {
  const _BlockedUsersDialog();

  @override
  State<_BlockedUsersDialog> createState() => _BlockedUsersDialogState();
}

class _BlockedUsersDialogState extends State<_BlockedUsersDialog> {
  late final _users = CommentBlockStore.syncWithServer();
  String? _unblockingKey;

  Future<void> _unblock(
    BlockedCommentUser user,
    List<BlockedCommentUser> users,
  ) async {
    if (_unblockingKey != null) return;
    setState(() => _unblockingKey = user.key);
    try {
      await CommentBlockStore.unblock(user.dataSource, user.originalId);
      if (mounted) setState(() => users.remove(user));
    } catch (error, stack) {
      if (mounted) AppToast.showError(error, stack: stack);
    } finally {
      if (mounted) setState(() => _unblockingKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return AppAlertDialog(
      icon: appDialogIconTile(Icons.block_outlined, colors.primary),
      title: Text(l10n.blockedUsersTitle),
      subtitle: l10n.blockedUsersHint,
      animateHeight: true,
      scrollable: true,
      content: FutureBuilder<List<BlockedCommentUser>>(
        future: _users,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: ExpressiveLoadingIndicator(size: 24));
          }
          if (snapshot.hasError) return Text(l10n.featureUnknownError);
          final users = snapshot.data!;
          if (users.isEmpty) return Text(l10n.blockedUsersEmpty);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, user) in users.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                AppDialogOption(
                  key: ValueKey(user.key),
                  title: user.label,
                  subtitle: user.key,
                  trailing: _unblockingKey == user.key
                      ? const ExpressiveLoadingIndicator(size: 16)
                      : Text(
                          l10n.commentUnblock,
                          style: TextStyle(fontSize: 12, color: colors.primary),
                        ),
                  onTap: _unblockingKey == null
                      ? () => _unblock(user, users)
                      : null,
                ),
              ],
            ],
          );
        },
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.featureClose),
        ),
      ],
    );
  }
}

class _AwmcProbeTimeoutDialog extends StatefulWidget {
  final int initial;

  const _AwmcProbeTimeoutDialog({required this.initial});

  @override
  State<_AwmcProbeTimeoutDialog> createState() =>
      _AwmcProbeTimeoutDialogState();
}

class _AwmcProbeTimeoutDialogState extends State<_AwmcProbeTimeoutDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null) {
      setState(() => _error = context.l10n.enterIntegerSeconds);
      return;
    }
    if (parsed < AwmcGatewaySettings.minProbeTimeoutSeconds ||
        parsed > AwmcGatewaySettings.maxProbeTimeoutSeconds) {
      setState(() => _error = context.l10n.allowedSeconds(
          AwmcGatewaySettings.minProbeTimeoutSeconds,
          AwmcGatewaySettings.maxProbeTimeoutSeconds));
      return;
    }
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AppAlertDialog(
      title: Text(context.l10n.gatewayTimeout),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.gatewayTimeoutDialogHint,
            style: TextStyle(fontSize: 12.5, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: context.l10n.timeout,
              suffixText: context.l10n.secondsUnit,
              helperText: context.l10n.defaultSecondsHint(
                  AwmcGatewaySettings.defaultProbeTimeoutSeconds,
                  AwmcGatewaySettings.minProbeTimeoutSeconds,
                  AwmcGatewaySettings.maxProbeTimeoutSeconds),
              errorText: _error,
            ).insetLabel(context),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(
              context, AwmcGatewaySettings.defaultProbeTimeoutSeconds),
          child: Text(context.l10n.restoreDefaults),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(context.l10n.save)),
      ],
    );
  }
}
