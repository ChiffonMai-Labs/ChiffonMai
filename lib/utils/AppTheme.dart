import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/service/System/AppFontService.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'VideoExportPageTransitionsTheme.dart';

/// 集中式主题定义：提供浅色和暗色 ThemeData，以及主题感知的颜色访问器
class AppTheme {
  /// 应用默认系统栏样式。
  ///
  /// Android 15/16 的 edge-to-edge 模式下，状态栏背景色由页面内容决定，
  /// 因此不能依赖 Flutter 根据透明 AppBar 自动猜测图标亮度。统一按主题明确
  /// 指定亮暗，避免页面切换或窗口重新获得焦点后沿用上一页的样式。
  static SystemUiOverlayStyle systemUiOverlayStyle(
    Brightness brightness, {
    Color? navigationBarColor,
  }) {
    final dark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: navigationBarColor,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  // ========== 字体 ==========

  /// 全 App 的字体：主字体 `AppOutfit`（本地随包内置），中文回落到自托管可变字体
  /// `AppNotoSansSC`（下载后持久化至应用支持目录）。
  ///
  /// **凡是被组件自己套了 `DefaultTextStyle` 的样式，都必须走这里。**
  /// 全局字体的注入方式是「替换 `textTheme` + 根部 `DefaultTextStyle`」，
  /// 而组件自带的 `DefaultTextStyle` 会把这层顶掉 —— `AppBar` 就是典型：它用
  /// `appBarTheme.titleTextStyle` 给标题另套了一层样式，只要那份 `TextStyle`
  /// 不带 `fontFamily`，标题就会退回系统默认字体（Roboto），于是出现
  /// 「同一个页面里标题和正文不是同一套字」。
  ///
  /// ⚠️ `NotoSansSC-VF.ttf` 的可变字重轴 `wght` 默认值为 100，因此所有样式都必须
  /// 显式传递 `fontVariations: [FontVariation('wght', ...)]`，确保 w400 等字重显示正确。
  static List<FontVariation> _weightVariations(FontWeight weight) =>
      <FontVariation>[FontVariation('wght', weight.value.toDouble())];

  static TextStyle font({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    FontStyle? fontStyle,
    TextDecoration? decoration,
    TextDecorationStyle? decorationStyle,
    Color? decorationColor,
  }) {
    // 测试/探针旁路：测试环境没有 `AppNotoSansSC` 注册族，
    // 旁路只换族名，字重映射规则与本地测试字体注册一致（w400 → `_regular`，其余 → 数字）。
    if (debugLocalFontFamily) {
      final weight = (fontWeight ?? FontWeight.w400).value;
      return TextStyle(
        fontFamily: weight == 400 ? 'NotoSansSC_regular' : 'NotoSansSC_$weight',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontStyle: fontStyle,
        decoration: decoration,
        decorationStyle: decorationStyle,
        decorationColor: decorationColor,
      );
    }
    return _outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    ).copyWith(
      fontStyle: fontStyle,
      decoration: decoration,
      decorationStyle: decorationStyle,
      decorationColor: decorationColor,
    );
  }

  /// 全 App 主字体 `AppOutfit`（本地打包）。它没有中文，中文按相同字重通过
  /// `FontVariation('wght', ...)` 回落到自托管可变思源黑体 `AppNotoSansSC`。
  static TextStyle _outfit({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    List<FontFeature>? fontFeatures,
  }) {
    final weight = fontWeight ?? FontWeight.w400;
    final cjkLoaded = AppFontService.instance.isCjkLoaded;
    return TextStyle(
      fontFamily: AppFontService.primaryFamily,
      fontFamilyFallback:
          cjkLoaded ? const <String>[AppFontService.cjkFamily] : null,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontVariations: _weightVariations(weight),
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: fontFeatures,
    );
  }

  /// 数字 / 拉丁展示字体：**Outfit**（几何无衬线，等宽数字）。
  ///
  /// 只用于 Rating、达成率、定数、物量、评级缩写这类**数字为主角**的位置；
  /// 中文正文继续走 [font]（思源黑体）。默认开启 `tabularFigures`：
  /// 数字逐帧变化（计数动画、实时计算）时宽度不抖。
  static TextStyle number({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    const features = [FontFeature.tabularFigures()];
    if (debugLocalFontFamily) {
      // 测试环境没有 Outfit：退回本地思源黑体，字重映射与 [font] 一致。
      final weight = (fontWeight ?? FontWeight.w600).value;
      return TextStyle(
        fontFamily: weight == 400 ? 'NotoSansSC_regular' : 'NotoSansSC_$weight',
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.w600,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontFeatures: features,
      );
    }
    return _outfit(
      fontSize: fontSize,
      fontWeight: fontWeight ?? FontWeight.w600,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: features,
    );
  }

  /// 测试/探针专用：让 [font] 返回本地已注册的 `NotoSansSC_*` 族，不联网。
  /// 真机（debug/release）永远是 false。
  @visibleForTesting
  static bool debugLocalFontFamily = false;

  /// 供根部主题缓存区分当前字体配置（中文字体就绪状态与测试字体覆盖）。
  static Object get fontThemeCacheKey =>
      (AppFontService.instance.isCjkLoaded, debugLocalFontFamily);

  /// 主题文字：本地 `AppOutfit`，每一档的中文回落都通过 `wght` 轴对齐自托管思源黑体。
  static TextTheme _outfitTextTheme(TextTheme base) {
    if (debugLocalFontFamily) {
      return base.apply(fontFamily: 'NotoSansSC_regular');
    }
    final cjkLoaded = AppFontService.instance.isCjkLoaded;
    final fallback =
        cjkLoaded ? const <String>[AppFontService.cjkFamily] : null;
    TextStyle? applySlot(TextStyle? style) {
      if (style == null) return null;
      final weight = style.fontWeight ?? FontWeight.w400;
      return style.copyWith(
        fontFamily: AppFontService.primaryFamily,
        fontFamilyFallback: fallback,
        fontVariations: _weightVariations(weight),
      );
    }

    return base.copyWith(
      displayLarge: applySlot(base.displayLarge),
      displayMedium: applySlot(base.displayMedium),
      displaySmall: applySlot(base.displaySmall),
      headlineLarge: applySlot(base.headlineLarge),
      headlineMedium: applySlot(base.headlineMedium),
      headlineSmall: applySlot(base.headlineSmall),
      titleLarge: applySlot(base.titleLarge),
      titleMedium: applySlot(base.titleMedium),
      titleSmall: applySlot(base.titleSmall),
      bodyLarge: applySlot(base.bodyLarge),
      bodyMedium: applySlot(base.bodyMedium),
      bodySmall: applySlot(base.bodySmall),
      labelLarge: applySlot(base.labelLarge),
      labelMedium: applySlot(base.labelMedium),
      labelSmall: applySlot(base.labelSmall),
    );
  }

  /// 把全局字体注入主题（与 [font] / [number] 同一个来源）。
  ///
  /// `textTheme` / `primaryTextTheme` 覆盖正文；像 `appBarTheme.titleTextStyle`、
  /// `sliderTheme.valueIndicatorTextStyle`、`dialogTheme` 这类在主题构造期从裸
  /// `base.textTheme` 拷贝出的 `TextStyle`（尤其是 `TextPainter` 直接绘制、不继承
  /// `DefaultTextStyle` 的滑条气泡）必须在这里统一补齐字体族与 `wght` 轴，否则会退回
  /// 系统默认字体（Roboto）。
  ///
  /// 运行时调用（`build` 里），不要在主题构造期调用。
  static ThemeData withGlobalFonts(ThemeData base) {
    final baseTitle = base.appBarTheme.titleTextStyle;
    TextStyle? withFont(TextStyle? style) => style == null
        ? null
        : font(
            fontSize: style.fontSize,
            fontWeight: style.fontWeight,
            color: style.color,
            height: style.height,
            letterSpacing: style.letterSpacing,
            fontStyle: style.fontStyle,
            decoration: style.decoration,
            decorationStyle: style.decorationStyle,
            decorationColor: style.decorationColor,
          );
    TextStyle? withNumber(TextStyle? style) => style == null
        ? null
        : number(
            fontSize: style.fontSize,
            fontWeight: style.fontWeight,
            color: style.color,
            height: style.height,
            letterSpacing: style.letterSpacing,
          );
    WidgetStateProperty<TextStyle?>? withFontProperty(
      WidgetStateProperty<TextStyle?>? property,
    ) {
      if (property == null) return null;
      return property is WidgetStatePropertyAll<TextStyle?>
          ? WidgetStatePropertyAll<TextStyle?>(withFont(property.value))
          : WidgetStateProperty.resolveWith(
              (states) => withFont(property.resolve(states)),
            );
    }

    final sliderIndicatorBase = base.sliderTheme.valueIndicatorTextStyle ??
        base.textTheme.labelMedium?.copyWith(
          color: base.colorScheme.onInverseSurface,
          fontWeight: FontWeight.w700,
        );

    return base.copyWith(
      textTheme: _outfitTextTheme(base.textTheme),
      primaryTextTheme: _outfitTextTheme(base.primaryTextTheme),
      sliderTheme: base.sliderTheme.copyWith(
        valueIndicatorTextStyle: withNumber(sliderIndicatorBase),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        titleTextStyle: withFont(base.dialogTheme.titleTextStyle),
        contentTextStyle: withFont(base.dialogTheme.contentTextStyle),
      ),
      listTileTheme: base.listTileTheme.copyWith(
        titleTextStyle: withFont(base.listTileTheme.titleTextStyle),
        subtitleTextStyle: withFont(base.listTileTheme.subtitleTextStyle),
        leadingAndTrailingTextStyle:
            withFont(base.listTileTheme.leadingAndTrailingTextStyle),
      ),
      navigationBarTheme: base.navigationBarTheme.labelTextStyle == null
          ? base.navigationBarTheme
          : base.navigationBarTheme.copyWith(
              labelTextStyle:
                  withFontProperty(base.navigationBarTheme.labelTextStyle),
            ),
      tooltipTheme: base.tooltipTheme.textStyle == null
          ? base.tooltipTheme
          : base.tooltipTheme.copyWith(
              textStyle: withFont(base.tooltipTheme.textStyle),
            ),
      snackBarTheme: base.snackBarTheme.contentTextStyle == null
          ? base.snackBarTheme
          : base.snackBarTheme.copyWith(
              contentTextStyle: withFont(base.snackBarTheme.contentTextStyle),
            ),
      chipTheme: base.chipTheme.labelStyle == null &&
              base.chipTheme.secondaryLabelStyle == null
          ? base.chipTheme
          : base.chipTheme.copyWith(
              labelStyle: withFont(base.chipTheme.labelStyle),
              secondaryLabelStyle: withFont(base.chipTheme.secondaryLabelStyle),
            ),
      tabBarTheme: base.tabBarTheme.labelStyle == null &&
              base.tabBarTheme.unselectedLabelStyle == null
          ? base.tabBarTheme
          : base.tabBarTheme.copyWith(
              labelStyle: withFont(base.tabBarTheme.labelStyle),
              unselectedLabelStyle:
                  withFont(base.tabBarTheme.unselectedLabelStyle),
            ),
      popupMenuTheme: base.popupMenuTheme.textStyle == null &&
              base.popupMenuTheme.labelTextStyle == null
          ? base.popupMenuTheme
          : base.popupMenuTheme.copyWith(
              textStyle: withFont(base.popupMenuTheme.textStyle),
              labelTextStyle:
                  withFontProperty(base.popupMenuTheme.labelTextStyle),
            ),
      badgeTheme: base.badgeTheme.textStyle == null
          ? base.badgeTheme
          : base.badgeTheme.copyWith(
              textStyle: withFont(base.badgeTheme.textStyle),
            ),
      appBarTheme: baseTitle == null && base.appBarTheme.toolbarTextStyle == null
          ? base.appBarTheme
          : base.appBarTheme.copyWith(
              titleTextStyle: withFont(baseTitle),
              toolbarTextStyle: withFont(base.appBarTheme.toolbarTextStyle),
            ),
    );
  }

  // ========== 默认 seed 色（用户未自定义时使用） ==========
  static const Color defaultLightSeed = Color(0xFF006A6A);
  static const Color defaultDarkSeed = Color(0xFF006A6A);
  static const Color defaultPureBlackSeed = Color(0xFFE0E0E0);

  /// 派生浅色 ColorScheme（基于 seed 色）
  ///
  /// 页面底色取 `surfaceContainerLow`（比纯 surface 略灰），白卡片才浮得起来。
  static ColorScheme buildLightColorScheme({Color? seedColor}) {
    final base = ColorScheme.fromSeed(
      seedColor: seedColor ?? defaultLightSeed,
      brightness: Brightness.light,
    );
    return base.copyWith(surface: base.surfaceContainerLow);
  }

  /// 派生暗色 ColorScheme（基于 seed 色）
  static ColorScheme buildDarkColorScheme({Color? seedColor}) =>
      ColorScheme.fromSeed(
        seedColor: seedColor ?? defaultDarkSeed,
        brightness: Brightness.dark,
      );

  /// 派生纯黑 ColorScheme（基于 seed 色）
  /// 纯黑模式覆层更深，surface 趋近黑色
  static ColorScheme buildPureBlackColorScheme({Color? seedColor}) {
    final base = ColorScheme.fromSeed(
      seedColor: seedColor ?? defaultPureBlackSeed,
      brightness: Brightness.dark,
    );
    return base.copyWith(
      surface: const Color(0xFF111111),
      surfaceContainerHighest: const Color(0xFF1A1A1A),
      outline: const Color(0xFF555555),
    );
  }

  // ========== ThemeData 构建 ==========

  /// 页面转场：**显式指定，不要用框架默认值**（默认值 = 预测性返回）。
  ///
  /// ## 为什么必须显式指定
  ///
  /// 这个 Flutter 版本把 Android 的默认转场换成了
  /// `PredictiveBackPageTransitionsBuilder`（见 `page_transitions_theme.dart`
  /// 的 `_defaultBuilders`）。它会往**每一条路由**里塞一个
  /// `_PredictiveBackGestureDetector`：返回手势一开始，框架就替系统"认领"这次
  /// 手势（`WidgetsBinding.handleStartBackGesture` 返回 true），于是
  ///   * 页面不再由系统画预览，而是**框架按手指进度自己缩放** —— 就是用户看到的
  ///     「页面从四个角向内缩」（缩到 0.90 + 32px 圆角 + 右下位移）；
  ///   * 框架**必须**等到平台发来 commit / cancel 才能退出这个状态。手势事件与
  ///     路由 pop 之间是异步竞态（pop 过程中路由连同它的 detector 一起被释放，
  ///     而 binding 里的观察者列表要到下一次手势开始才清空），一旦对不上，
  ///     页面就停在缩了一半的位置、事件也被 Navigator 的 AbsorbPointer 吞掉 ——
  ///     用户看到的就是「**返回手势之后 App 无法交互 / 卡死**」，而且
  ///     **只在手势路径上出现**：按键返回时 `backEvent.isButtonEvent == true`，
  ///     框架不认领，所以从来没出过事；「有概率」正是竞态的特征。
  ///
  /// ## 为什么换成 `FadeForwardsPageTransitionsBuilder`
  ///
  /// 它**就是框架自己在"没有手势"时的回落分支**：`PredictiveBackPageTransitionsBuilder
  /// .buildTransitions` 里 `route.popGestureInProgress == false` 时走的就是它。
  /// 所以普通 push / 返回按钮 / 手势提交之后的观感**一模一样**，只是不再参与
  /// 预测性返回的手势认领（配合 AndroidManifest 里
  /// `enableOnBackInvokedCallback="false"` 一起生效）。
  ///
  /// 回归测试：`test/page_transitions_test.dart`。
  static PageTransitionsTheme _backGestureSafeTransitions() {
    final builders = Map<TargetPlatform, PageTransitionsBuilder>.of(
      const PageTransitionsTheme().builders,
    );
    builders[TargetPlatform.android] =
        const FadeForwardsPageTransitionsBuilder();
    return VideoExportPageTransitionsTheme(builders: builders);
  }

  /// 复用 Material 3 开关：关闭时滑块在左侧显示叉号，开启时在右侧显示对钩。
  /// 不指定图标颜色，沿用主题对启用、禁用及明暗状态的配色。
  static const SwitchThemeData _switchTheme = SwitchThemeData(
        // 常量映射避免主题重建时反复创建图标和解析闭包，使开关画笔缓存可复用。
        thumbIcon: WidgetStateMapper<Icon?>({
          WidgetState.selected: Icon(Icons.check_rounded),
          WidgetState.any: Icon(Icons.close_rounded),
        }),
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
      );

  /// 全局组件观感（2026-11 UI 重构）：三套主题共用一份。
  ///
  /// 没有单独改版的老页面也靠这里拿到同一套圆角、按钮和输入框。
  static ThemeData _canvasStyle(ThemeData base) {
    final scheme = base.colorScheme;
    final dark = base.brightness == Brightness.dark;
    final card = dark ? scheme.surfaceContainer : scheme.surfaceContainerLowest;
    final inset = dark ? scheme.surfaceContainerHigh : scheme.surfaceContainer;
    final track =
        dark ? scheme.surfaceContainerHighest : scheme.surfaceContainerHigh;
    RoundedRectangleBorder radius(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    OutlineInputBorder input(BorderSide side) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: side);
    const noOverlay = WidgetStatePropertyAll<Color>(Colors.transparent);
    return base.copyWith(
      // 全 App 禁用扩散波纹；无缩放的列表行保留 M3 轻量按压状态层（6%/8%），
      // 可缩放卡片（AppCard）与切换控件显式透明以避免双重反馈（§19）。
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: scheme.onSurface.withValues(alpha: dark ? 0.08 : 0.06),
      hoverColor: scheme.onSurface.withValues(alpha: dark ? 0.05 : 0.04),
      focusColor: scheme.onSurface.withValues(alpha: dark ? 0.08 : 0.06),
      sliderTheme: SliderThemeData(
        year2023: false,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: dark
            ? scheme.surfaceContainerHighest
            : scheme.secondaryContainer,
        disabledActiveTrackColor: scheme.onSurface.withValues(alpha: 0.38),
        disabledInactiveTrackColor: scheme.onSurface.withValues(alpha: 0.12),
        thumbColor: scheme.primary,
        disabledThumbColor: scheme.onSurface.withValues(alpha: 0.38),
        overlayColor: Colors.transparent,
        overlayShape: SliderComponentShape.noOverlay,
        // 高档位 divisions 不在粗轨道上堆满圆点；端点止动圆点由 GappedSliderTrackShape 自动绘制。
        tickMarkShape: SliderTickMarkShape.noTickMark,
        rangeTickMarkShape: RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
        valueIndicatorColor: scheme.inverseSurface,
        valueIndicatorTextStyle: base.textTheme.labelMedium?.copyWith(
          color: scheme.onInverseSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(overlayColor: noOverlay),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          overlayColor: Colors.transparent,
        ),
      ),
      checkboxTheme: const CheckboxThemeData(overlayColor: noOverlay),
      radioTheme: const RadioThemeData(overlayColor: noOverlay),
      cardTheme: base.cardTheme.copyWith(color: card, shape: radius(22)),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: radius(24),
        titleTextStyle: base.textTheme.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
        contentTextStyle: base.textTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 1.5,
          color: scheme.onSurfaceVariant,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: radius(16),
      ),
      listTileTheme: base.listTileTheme.copyWith(shape: radius(16)),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: track,
        side: BorderSide.none,
        shape: radius(10),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          overlayColor: Colors.transparent,
          shape: radius(16),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          overlayColor: Colors.transparent,
          shape: radius(16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          overlayColor: Colors.transparent,
          side: BorderSide(color: scheme.outlineVariant),
          shape: radius(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inset,
        border: input(BorderSide.none),
        enabledBorder: input(BorderSide.none),
        focusedBorder: input(BorderSide(color: scheme.primary, width: 2)),
      ),
      appBarTheme: base.appBarTheme.copyWith(
        iconTheme: IconThemeData(color: scheme.onSurface),
        actionsIconTheme: IconThemeData(color: scheme.onSurface),
        titleTextStyle:
            base.appBarTheme.titleTextStyle?.copyWith(color: scheme.onSurface),
      ),
    );
  }

  static ThemeData lightTheme({Color? seedColor}) =>
      _canvasStyle(_lightThemeBase(seedColor: seedColor));

  /// 紧凑空间（如音频进度条）使用的表达力滑条样式：保留 M3E 分段粗轨与竖条手柄，高度收紧。
  static SliderThemeData compactExpressiveSliderTheme(
    BuildContext context, {
    Color? activeColor,
    Color? inactiveColor,
    Color? thumbColor,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 4,
      vertical: 6,
    ),
  }) {
    final base = SliderTheme.of(context);
    return base.copyWith(
      year2023: false,
      trackHeight: 8.0,
      trackGap: 4.0,
      trackShape: const GappedSliderTrackShape(),
      thumbShape: const HandleThumbShape(),
      thumbSize: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused)) {
          return const Size(2.0, 20.0);
        }
        return const Size(3.5, 20.0);
      }),
      overlayColor: Colors.transparent,
      overlayShape: SliderComponentShape.noOverlay,
      padding: padding,
      activeTrackColor: activeColor ?? base.activeTrackColor,
      inactiveTrackColor: inactiveColor ?? base.inactiveTrackColor,
      thumbColor: thumbColor ?? activeColor ?? base.thumbColor,
    );
  }

  static ThemeData _lightThemeBase({Color? seedColor}) {
    final scheme = buildLightColorScheme(seedColor: seedColor);
    return ThemeData(
      useMaterial3: true,
      switchTheme: _switchTheme,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: _backGestureSafeTransitions(),
      tabBarTheme: const TabBarThemeData(
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: const SegmentedButtonThemeData(
        style: ButtonStyle(
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle:
            WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme:
          DividerThemeData(color: scheme.outlineVariant, thickness: 1),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: scheme.primary),
        // 这里刻意用裸 TextStyle：主题构造期不能碰 google_fonts（需要 ServicesBinding）。
        // 字体族由 AppTheme.withGlobalFonts 在运行时补上（见那里的注释）。
        titleTextStyle: TextStyle(
          color: scheme.primary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );
  }

  static ThemeData darkTheme({Color? seedColor}) =>
      _canvasStyle(_darkThemeBase(seedColor: seedColor));

  static ThemeData _darkThemeBase({Color? seedColor}) {
    final scheme = buildDarkColorScheme(seedColor: seedColor);
    return ThemeData(
      useMaterial3: true,
      switchTheme: _switchTheme,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF121220),
      pageTransitionsTheme: _backGestureSafeTransitions(),
      tabBarTheme: const TabBarThemeData(
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: const SegmentedButtonThemeData(
        style: ButtonStyle(
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle:
            WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme:
          DividerThemeData(color: scheme.outlineVariant, thickness: 1),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: scheme.primary),
        // 这里刻意用裸 TextStyle：主题构造期不能碰 google_fonts（需要 ServicesBinding）。
        // 字体族由 AppTheme.withGlobalFonts 在运行时补上（见那里的注释）。
        titleTextStyle: TextStyle(
          color: scheme.primary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: const Color(0xFF1E1E2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );
  }

  static ThemeData pureBlackTheme({Color? seedColor}) =>
      _canvasStyle(_pureBlackThemeBase(seedColor: seedColor));

  static ThemeData _pureBlackThemeBase({Color? seedColor}) {
    final scheme = buildPureBlackColorScheme(seedColor: seedColor);
    return ThemeData(
      useMaterial3: true,
      switchTheme: _switchTheme,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.black,
      pageTransitionsTheme: _backGestureSafeTransitions(),
      tabBarTheme: const TabBarThemeData(
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: const SegmentedButtonThemeData(
        style: ButtonStyle(
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle:
            WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme:
          DividerThemeData(color: scheme.outlineVariant, thickness: 1),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: scheme.primary),
        // 这里刻意用裸 TextStyle：主题构造期不能碰 google_fonts（需要 ServicesBinding）。
        // 字体族由 AppTheme.withGlobalFonts 在运行时补上（见那里的注释）。
        titleTextStyle: TextStyle(
          color: scheme.primary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );
  }
}

/// 主题感知的颜色访问器 — 新代码使用这些方法替代硬编码颜色
class AppColors {
  /// 等级只给数字着色，和身份徽章、谱面难度分开。
  static Color experienceLevel(ColorScheme scheme, int level) {
    final dark = scheme.brightness == Brightness.dark;
    if (level >= 50) return dark ? const Color(0xffffcd78) : const Color(0xff925000);
    if (level >= 30) return dark ? const Color(0xffdfbaff) : const Color(0xff7736a8);
    if (level >= 20) return dark ? const Color(0xff99ceff) : const Color(0xff195ea0);
    if (level >= 10) return dark ? const Color(0xff75dfc2) : const Color(0xff006c54);
    return scheme.onSurfaceVariant;
  }

  /// 全屏音乐播放器的独立配色，对齐参考图的深色背景与浅蓝控制按钮。
  static ColorScheme musicPlayerScheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: const Color(0xFFADC7FF),
      brightness: brightness,
    ).copyWith(
      surface: dark ? const Color(0xFF0F131B) : const Color(0xFFF8F9FF),
      onSurface: dark ? const Color(0xFFE4E6EF) : const Color(0xFF191C25),
      onSurfaceVariant:
          dark ? const Color(0xFF91949E) : const Color(0xFF5D616D),
      primary: dark ? const Color(0xFFADC7FF) : const Color(0xFF405F99),
      onPrimary: dark ? const Color(0xFF102345) : Colors.white,
      surfaceContainerHighest:
          dark ? const Color(0xFF222633) : const Color(0xFFE0E4F0),
    );
  }

  /// 主文字色（标题、重要文本）
  static Color primaryText(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFFB0C4C4)
          : const Color(0xFF546161);

  /// 次要文字色（辅助文本）
  static Color secondaryText(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF9EADAD)
          : const Color(0xFF6D7D7D);

  /// 卡片/容器背景色
  static Color cardBackground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color.fromARGB(230, 30, 30, 46)
          : Colors.white;

  /// 半透明卡片背景（叠加在背景图上）
  static Color cardBackgroundTranslucent(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color.fromARGB(200, 30, 30, 46)
          : Colors.white.withValues(alpha: 0.9);

  /// Scaffold 纯色背景（暗色模式下替代透明背景）
  static Color scaffoldBackground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF121220)
          : Colors.transparent;

  /// 首页按钮背景色
  static Color buttonBackground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color.fromARGB(210, 100, 100, 80)
          : const Color.fromARGB(210, 227, 232, 125);

  /// 首页按钮边框色
  static Color buttonBorder(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color.fromARGB(199, 150, 140, 120)
          : const Color.fromARGB(199, 192, 133, 100);

  /// 默认阴影
  static BoxShadow defaultShadow(Brightness brightness) =>
      brightness == Brightness.dark
          ? BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 3),
            )
          : BoxShadow(
              color: Colors.black12,
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 3),
            );

  /// 灰色文本/图标（根据主题调整深度）
  static Color greyHint(Brightness brightness, {int shade = 500}) =>
      brightness == Brightness.dark
          ? Colors.grey.shade500
          : Colors.grey.shade600;

  /// 表格/列表边框色
  static Color tableBorder(Brightness brightness) =>
      brightness == Brightness.dark
          ? Colors.grey.shade700
          : Colors.grey.shade300;

  /// 需要清晰分区的旧表格：浅色跟随主题描边，深色保留原有格线。
  static Color readableTableBorder(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.light
        ? theme.colorScheme.outline
        : tableBorder(theme.brightness);
  }

  /// 语义红色（错误、危险）
  static Color errorRed(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFFEF5350) : Colors.red;

  /// 语义绿色（成功）
  static Color successGreen(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFF66BB6A) : Colors.green;

  // ========== 猜歌游戏颜色（主题感知） ==========

  /// 猜歌 - 正确（绿色）背景色
  static Color guessCorrectBg(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF2E7D32)
          : const Color(0xFF237A45);

  /// 猜歌 - 接近（琥珀色）背景色
  static Color guessCloseBg(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFFC8921C)
          : const Color(0xFFF0B429);

  /// 猜歌 - 不符（灰色）背景色
  static Color guessWrongBg(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF4A5453)
          : const Color(0xFFDCE3E2);

  /// 猜歌 - 答案卡片背景色（游戏结束后显示正确答案的区域）
  static Color guessAnswerCardBg(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF1B3820)
          : const Color(0xFFE8F5E9);

  // -------- 柔和语义底色 / 前景（成对使用，不要只取一半） --------
  // 多人房间页原先直接用 Colors.green[100] / Colors.yellow[50] / Colors.blue[100]
  // 这类硬编码浅色：浅色主题下正常，暗色主题下就是一块亮斑，与周围深色卡片严重
  // 不搭。这里按 Brightness 分成「深底 + 浅字」的一对，两套主题都能保证对比度。

  /// 柔和成功底色（答对横幅等），配 [successForeground] 使用
  static Color successSurface(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF1B3A22)
          : const Color(0xFFE7F6E9);

  /// 柔和成功前景色（答对文字）
  static Color successForeground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF8BD48F)
          : const Color(0xFF2E7D32);

  /// 柔和信息底色（房主变更提示等），配 [infoForeground] 使用
  static Color infoSurface(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF1B2E3F)
          : const Color(0xFFE3F2FD);

  /// 柔和信息前景色
  static Color infoForeground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF9CC7F0)
          : const Color(0xFF1565C0);

  /// 柔和警告底色（易蹭、慢星提醒等），配 [warningForeground] 使用
  static Color warningSurface(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF3E2D14)
          : const Color(0xFFFFF3E0);

  /// 柔和警告前景色
  static Color warningForeground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFFFFCC80)
          : const Color(0xFFB45309);

  /// 柔和风险底色（高风险冲突、未分配等），配 [dangerForeground] 使用
  static Color dangerSurface(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF421E24)
          : const Color(0xFFFDECEE);

  /// 柔和风险前景色
  static Color dangerForeground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFFFF9AA2)
          : const Color(0xFFC62828);

  /// 排行榜前三名底色（暖色点缀，暗色主题下降饱和）
  static Color podiumSurface(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF37301C)
          : const Color(0xFFFFF7E0);

  /// 语义蓝色（链接、信息）
  static Color linkBlue(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF4FD8D7)
          : const Color(0xFF006A6A);

  /// 歌曲列表里的等级小方块（BASIC … Re:MASTER），白卡片上文字也看得清。
  static ({Color background, Color foreground}) difficultyBadge(
      int index, Brightness brightness) {
    const light = [
      (background: Color(0xFFDDF1E3), foreground: Color(0xFF1B5E33)),
      (background: Color(0xFFFCE9CF), foreground: Color(0xFF7A3F0B)),
      (background: Color(0xFFFAD9E4), foreground: Color(0xFF8A1F48)),
      (background: Color(0xFFE8DDF7), foreground: Color(0xFF4B2C80)),
      (background: Color(0xFFF3E8FB), foreground: Color(0xFF7B3FA0)),
    ];
    const dark = [
      (background: Color(0xFF1E3A28), foreground: Color(0xFFA8E2BA)),
      (background: Color(0xFF43301E), foreground: Color(0xFFF2C9A2)),
      (background: Color(0xFF44222F), foreground: Color(0xFFF5B5CB)),
      (background: Color(0xFF332450), foreground: Color(0xFFCDB9F2)),
      (background: Color(0xFF3F2A4F), foreground: Color(0xFFE3C7F5)),
    ];
    final list = brightness == Brightness.dark ? dark : light;
    return list[index.clamp(0, list.length - 1)];
  }

  /// Best50 卡片（双列 / 单列）深色模式下的定数小标签配色（低饱和深底配亮字，无描边），
  /// 与 [difficultyBadge] / [rankBadge] / [starBadge] 保持同一套深色徽章语义。
  static ({Color background, Color foreground}) best50ConstantBadgeDark(
    int levelIndex, {
    bool isUtage = false,
  }) {
    if (isUtage) {
      return (
        background: const Color(0xFF4A2238),
        foreground: const Color(0xFFFFA6CE),
      );
    }
    return difficultyBadge(levelIndex, Brightness.dark);
  }

  /// 物量分布条的色块，顺序：TAP / HOLD / SLIDE / BREAK / TOUCH。
  static const List<Color> noteDistribution = [
    Color(0xFF4A8FE0),
    Color(0xFFE39B2F),
    Color(0xFF38A3A0),
    Color(0xFFD9467A),
    Color(0xFF8C6CF0),
  ];

  /// 谱面代码字色，按 NoteType 的 TAP / HOLD / SLIDE / BREAK / TOUCH 排列。
  static List<Color> chartCodeNoteColors(Brightness brightness) {
    return brightness == Brightness.dark
        ? const [
            Color(0xFFF597CF),
            Color(0xFFBADB75),
            Color(0xFF98B2FF),
            Color(0xFFFFAD74),
            Color(0xFF71D9E5),
          ]
        : const [
            Color(0xFF9C2668),
            Color(0xFF3A6511),
            Color(0xFF254EB1),
            Color(0xFFA53A11),
            Color(0xFF006977),
          ];
  }

  /// 绝赞分布条的色块，顺序：真绝赞 TAP / 真绝赞 HOLD / 保护套绝赞 / 绝赞星星。
  static const List<Color> breakDistribution = [
    Color(0xFFD9467A),
    Color(0xFFEF8FB0),
    Color(0xFF38A3A0),
    Color(0xFFE3B02F),
  ];

  /// 连击分布条的色块（AP+ / AP / FC+ / FC / 无）。
  static Color comboDistribution(int index, Brightness brightness) {
    const light = [
      Color(0xFFE8B400),
      Color(0xFFF0CF5A),
      Color(0xFF2E9E5B),
      Color(0xFF8FD3A5),
      Color(0xFFCBD3D2),
    ];
    const dark = [
      Color(0xFFE8B400),
      Color(0xFFB99A3A),
      Color(0xFF3FA76A),
      Color(0xFF2F6B48),
      Color(0xFF4A5453),
    ];
    return (brightness == Brightness.dark ? dark : light)[index];
  }

  /// 同步分布条的色块（FDX+ / FDX / FS+ / FS / SYNC / 无）。
  static Color syncDistribution(int index, Brightness brightness) {
    const light = [
      Color(0xFFE8B400),
      Color(0xFFF0CF5A),
      Color(0xFF3F7FD9),
      Color(0xFF93BAEF),
      Color(0xFF4CC6C8),
      Color(0xFFCBD3D2),
    ];
    const dark = [
      Color(0xFFE8B400),
      Color(0xFFB99A3A),
      Color(0xFF4F8DE6),
      Color(0xFF2F5C9C),
      Color(0xFF2E9599),
      Color(0xFF4A5453),
    ];
    return (brightness == Brightness.dark ? dark : light)[index];
  }

  /// 星数分布条的色块（✦5 / ✦4 / ✦3 / ✦2 / ✦1 / ✦0）。只当色块用，不能当字色。
  static Color starDistribution(int index, Brightness brightness) {
    const light = [
      Color(0xFFE8B400),
      Color(0xFFF2994A),
      Color(0xFFF7BE8A),
      Color(0xFF66BB6A),
      Color(0xFFA5D6A7),
      Color(0xFFCBD3D2),
    ];
    const dark = [
      Color(0xFFE8B400),
      Color(0xFFE08A3C),
      Color(0xFF9C6A3C),
      Color(0xFF5FA463),
      Color(0xFF3F7043),
      Color(0xFF4A5453),
    ];
    return (brightness == Brightness.dark ? dark : light)[index];
  }

  /// 旅行伙伴普通觉醒为金色，满觉醒切换为彩虹。
  static LinearGradient travelAwakeningGradient(
    Brightness brightness, {
    required bool full,
  }) {
    final dark = brightness == Brightness.dark;
    return LinearGradient(
      colors: full
          ? dark
              ? const [Color(0xFFFFA3D1), Color(0xFFA5B6FF), Color(0xFF77EBCE)]
              : const [Color(0xFFCB3780), Color(0xFF496BDC), Color(0xFF008A74)]
          : dark
              ? const [Color(0xFFFFEB9C), Color(0xFFFFB74C)]
              : const [Color(0xFFA66300), Color(0xFF805000)],
    );
  }

  static ({LinearGradient background, Color foreground}) travelSuperAwakening(
      Brightness brightness) {
    return brightness == Brightness.dark
        ? (
            background: const LinearGradient(
              colors: [Color(0xFF674064), Color(0xFF434E7D), Color(0xFF215A50)],
            ),
            foreground: const Color(0xFFFFF3FF),
          )
        : (
            background: const LinearGradient(
              colors: [Color(0xFFF4C8F7), Color(0xFFD2DCFF), Color(0xFFBBF3E7)],
            ),
            foreground: const Color(0xFF30254D),
          );
  }

  /// 评级分布条的色块（SSS+ / SSS / SS+ / SS / 其余）。
  static Color rankDistribution(int index, Brightness brightness) {
    const light = [
      Color(0xFFE8B400),
      Color(0xFFF0CF5A),
      Color(0xFF8FA3B8),
      Color(0xFFB6C3D1),
      Color(0xFFCBD3D2),
    ];
    const dark = [
      Color(0xFFE8B400),
      Color(0xFFB99A3A),
      Color(0xFF8FA3B8),
      Color(0xFF647486),
      Color(0xFF4A5453),
    ];
    return (brightness == Brightness.dark ? dark : light)[index];
  }

  /// 功能入口的图标底色（首页「常用」、成绩 Hub 小方块、功能列表）。
  ///
  /// 四组柔和色轮换；同一个功能在任何页面都是同一个颜色（按标题取）。
  static ({Color background, Color foreground}) featureTint(
      String title, Brightness brightness) {
    final index = title.codeUnits.fold<int>(0, (a, b) => a + b) % 4;
    const light = [
      (background: Color(0xFFD5ECEB), foreground: Color(0xFF00504F)),
      (background: Color(0xFFE4E0F5), foreground: Color(0xFF4A3F86)),
      (background: Color(0xFFF6E3D3), foreground: Color(0xFF7A3F0B)),
      (background: Color(0xFFF7DCE5), foreground: Color(0xFF8A1F48)),
    ];
    const dark = [
      (background: Color(0xFF1E3A39), foreground: Color(0xFFA5DAD8)),
      (background: Color(0xFF2E2A4A), foreground: Color(0xFFC9C2F2)),
      (background: Color(0xFF43301E), foreground: Color(0xFFF2C9A2)),
      (background: Color(0xFF44222F), foreground: Color(0xFFF5B5CB)),
    ];
    return (brightness == Brightness.dark ? dark : light)[index];
  }

  /// 语义橙色（警告）
  static Color warningOrange(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFFFFB74D) : Colors.orange;

  // ========== 语义颜色（不随主题变化 — 代表游戏内固定概念） ==========

  /// 难度等级前景色（文字/边框）
  static Color difficultyForeground(String level) {
    switch (level.toUpperCase()) {
      case ChartDifficulty.basicLabel:
        return const Color(0xFF4CAF50);
      case ChartDifficulty.advancedLabel:
        return const Color(0xFFFF9800);
      case ChartDifficulty.expertLabel:
        return const Color(0xFFE91E63);
      case ChartDifficulty.masterLabel:
        return const Color(0xFF9966CC);
      case ChartDifficulty.reMasterLabel:
      case 'REMASTER':
        return const Color(0xFF9C27B0);
      default:
        return const Color(0xFF546161);
    }
  }

  /// 难度等级背景色（浅色用于标签/徽章背景）
  static Color difficultyBackground(String level) {
    switch (level.toUpperCase()) {
      case ChartDifficulty.basicLabel:
        return const Color(0xFFE8F5E8);
      case ChartDifficulty.advancedLabel:
        return const Color(0xFFFFF8E1);
      case ChartDifficulty.expertLabel:
        return const Color(0xFFFCE4EC);
      case ChartDifficulty.masterLabel:
        return const Color(0xFFE9D8FF);
      case ChartDifficulty.reMasterLabel:
      case 'REMASTER':
        return const Color(0xFFF3E5F5);
      default:
        return const Color(0xFFF0F0F0);
    }
  }

  /// 难度等级二级背景色（稍深，用于交替行等）
  static Color difficultySecondaryBackground(String level) {
    switch (level.toUpperCase()) {
      case ChartDifficulty.basicLabel:
        return const Color(0xFFC8E6C9);
      case ChartDifficulty.advancedLabel:
        return const Color(0xFFFFE0B2);
      case ChartDifficulty.expertLabel:
        return const Color(0xFFF8BBD0);
      case ChartDifficulty.masterLabel:
        return const Color(0xFFD4BFFF);
      case ChartDifficulty.reMasterLabel:
      case 'REMASTER':
        return const Color(0xFFE1BEE7);
      default:
        return const Color(0xFFE0E0E0);
    }
  }

  /// 全球机厅地图的机台系列色：地图标记和筛选胶囊同色，兼作图例。
  static Color arcadeGame(int titleId, Brightness brightness) {
    final base = switch (titleId) {
      1 => const Color(0xFFE5487E), // maimai
      3 => const Color(0xFFF08A24), // CHUNITHM
      27 => const Color(0xFF8A5CF6), // オンゲキ
      4 => const Color(0xFF14A8A0), // SOUND VOLTEX
      5 => const Color(0xFF4C5BD4), // beatmania IIDX
      31 || 15 => const Color(0xFF2F80ED), // 太鼓
      34 => const Color(0xFF6FAE2C), // jubeat
      17 => const Color(0xFFC04FD0), // WACCA
      _ => const Color(0xFF6F8088),
    };
    return brightness == Brightness.dark
        ? Color.lerp(base, Colors.white, 0.18)!
        : base;
  }

  /// utage（6位ID歌曲）主题色
  static Color utageAccent({Brightness brightness = Brightness.light}) {
    return brightness == Brightness.dark
        ? const Color(0xFFFF85B9)
        : const Color(0xFFFF69B4);
  }

  static Color utageCard({Brightness brightness = Brightness.light}) {
    return brightness == Brightness.dark
        ? const Color(0xFF5C3545)
        : const Color(0xFFFFB3D1);
  }

  static Color utageBackground({Brightness brightness = Brightness.light}) {
    return brightness == Brightness.dark
        ? const Color(0xFF3D2028)
        : const Color(0xFFFFE6F0);
  }

  static Color utageDeep({Brightness brightness = Brightness.light}) {
    return brightness == Brightness.dark
        ? const Color(0xFFFF5BA0)
        : const Color(0xFFFF1493);
  }

  static Color utageTag({Brightness brightness = Brightness.light}) {
    return brightness == Brightness.dark
        ? const Color(0xFFFF85A8)
        : const Color(0xFFFF6B8B);
  }

  /// 成就徽章前景色（支持浅色/深色主题）
  static Color achievementForeground(
    String type, {
    Brightness brightness = Brightness.light,
  }) {
    final isDark = brightness == Brightness.dark;
    switch (type.toUpperCase()) {
      case 'AP':
      case 'AP+':
      case 'AP/AP+':
        return isDark ? const Color(0xFFFFC078) : const Color(0xFFF57C00);
      case 'FC':
      case 'FC+':
        return isDark ? const Color(0xFFA8E2BA) : const Color(0xFF2E7D32);
      case 'FS':
      case 'FS+':
        return isDark ? const Color(0xFFB8D3F7) : const Color(0xFF1565C0);
      case 'FDX':
      case 'FDX+':
        return isDark ? const Color(0xFFFFC078) : const Color(0xFFF57C00);
      case 'SYNC':
        return isDark ? const Color(0xFF8BE0DC) : const Color(0xFF0A5C6E);
      default:
        return isDark ? const Color(0xFFDCE3E2) : const Color(0xFF666666);
    }
  }

  /// 成就徽章背景色（支持浅色/深色主题）
  static Color achievementBackground(
    String type, {
    Brightness brightness = Brightness.light,
  }) {
    final isDark = brightness == Brightness.dark;
    switch (type.toUpperCase()) {
      case 'AP':
      case 'AP+':
      case 'AP/AP+':
        return isDark ? const Color(0xFF432D14) : const Color(0xFFFFF3E0);
      case 'FC':
      case 'FC+':
        return isDark ? const Color(0xFF1E3A28) : const Color(0xFFD4F4DD);
      case 'FS':
      case 'FS+':
        return isDark ? const Color(0xFF1F3047) : const Color(0xFFE0F4FF);
      case 'FDX':
      case 'FDX+':
        return isDark ? const Color(0xFF432D14) : const Color(0xFFFFF3E0);
      case 'SYNC':
        return isDark ? const Color(0xFF17353B) : const Color(0xFFDFF7F5);
      default:
        return isDark ? const Color(0xFF3A4241) : const Color(0xFFF0F0F0);
    }
  }

  /// 评级颜色（**深色底专用**）
  ///
  /// ⚠️ SSS/SSS+ 返回的是 `Colors.yellow`——那是给 SongInfoPage 评级分布图
  /// 那种深色背景用的。**放在浅色卡片上几乎看不见**。
  /// 浅色底请改用 [ratingColorOnSurface]。
  static Color ratingColor(String grade) {
    switch (grade.toUpperCase().replaceAll('+', '').trim()) {
      case 'SSS':
        return Colors.yellow;
      case 'SS':
        return const Color(0xFFFFAA00);
      case 'S':
        return const Color(0xFFFF9900);
      case 'AAA':
      case 'AA':
      case 'A':
        return const Color(0xFFFF4444);
      case 'BBB':
      case 'BB':
      case 'B':
        return const Color(0xFF44AAFF);
      case 'C':
      case 'D':
        return const Color(0xFFFF4444);
      default:
        return Colors.grey;
    }
  }

  /// 评级颜色（**浅色/深色背景通用**）
  ///
  /// [ratingColor] 给 SSS 用的是纯黄，只适合深色底；这个版本按 [brightness]
  /// 给两套色值——浅色底用深一档、深色底用亮一档，两边都能看清。
  ///
  /// 传 null 或未知评级时返回中性灰，不会抛异常。
  static Color ratingColorOnSurface(String? grade, Brightness brightness) {
    if (grade == null) {
      return brightness == Brightness.dark
          ? const Color(0xFFBDBDBD)
          : const Color(0xFF757575);
    }
    final isDark = brightness == Brightness.dark;
    switch (grade.toUpperCase().replaceAll('+', '').trim()) {
      case 'SSS':
        return isDark ? const Color(0xFFFFD54F) : const Color(0xFFF9A825);
      case 'SS':
        return isDark ? const Color(0xFFFFB74D) : const Color(0xFFEF6C00);
      case 'S':
        return isDark ? const Color(0xFFFF8A65) : const Color(0xFFE65100);
      case 'AAA':
      case 'AA':
      case 'A':
        return isDark ? const Color(0xFFEF9A9A) : const Color(0xFFD32F2F);
      case 'BBB':
      case 'BB':
      case 'B':
        return isDark ? const Color(0xFF90CAF9) : const Color(0xFF1976D2);
      default:
        return isDark ? const Color(0xFFBDBDBD) : const Color(0xFF757575);
    }
  }

  /// 奖牌颜色
  static Color medalColor(String medal) {
    switch (medal.toLowerCase()) {
      case 'bronze':
      case '铜':
        return const Color(0xFFCD7F32);
      case 'silver':
      case '银':
        return const Color(0xFFC0C0C0);
      case 'gold':
      case '金':
        return const Color(0xFFFFD700);
      case 'prism':
      case 'rainbow':
      case '彩虹':
        return const Color(0xFF9400D3);
      default:
        return const Color(0xFFCD7F32);
    }
  }

  /// 难度索引 → 前景色（通过 index 0-4）
  static Color difficultyForegroundByIndex(int index,
      {Brightness brightness = Brightness.light}) {
    if (brightness == Brightness.dark) {
      const colors = [
        Color(0xFF81C784),
        Color(0xFFFFB74D),
        Color(0xFFF06292),
        Color(0xFFBA68C8),
        Color(0xFFCE93D8),
      ];
      return colors[
          index.clamp(ChartDifficulty.basic, ChartDifficulty.reMaster)];
    }
    const colors = [
      Color(0xFF4CAF50),
      Color(0xFFFF9800),
      Color(0xFFE91E63),
      Color(0xFF9966CC),
      Color(0xFF9C27B0),
    ];
    return colors[index.clamp(ChartDifficulty.basic, ChartDifficulty.reMaster)];
  }

  /// 难度索引 → 背景色（通过 index 0-4）
  static Color difficultyBackgroundByIndex(int index,
      {Brightness brightness = Brightness.light}) {
    if (brightness == Brightness.dark) {
      const colors = [
        Color(0xFF1B3D1B),
        Color(0xFF3D2E00),
        Color(0xFF4A2020),
        Color(0xFF2A1A3D),
        Color(0xFF3D1A3D),
      ];
      return colors[
          index.clamp(ChartDifficulty.basic, ChartDifficulty.reMaster)];
    }
    const colors = [
      Color(0xFFE8F5E8),
      Color(0xFFFFF8E1),
      Color(0xFFFCE4EC),
      Color(0xFFE9D8FF),
      Color(0xFFF3E5F5),
    ];
    return colors[index.clamp(ChartDifficulty.basic, ChartDifficulty.reMaster)];
  }

  /// 难度索引 → 二级背景色（通过 index 0-4）
  static Color difficultySecondaryBgByIndex(int index,
      {Brightness brightness = Brightness.light}) {
    if (brightness == Brightness.dark) {
      const colors = [
        Color(0xFF2E5C2E),
        Color(0xFF5C4A00),
        Color(0xFF6B3030),
        Color(0xFF3D2A5C),
        Color(0xFF5C2A5C),
      ];
      return colors[
          index.clamp(ChartDifficulty.basic, ChartDifficulty.reMaster)];
    }
    const colors = [
      Color(0xFFC8E6C9),
      Color(0xFFFFE0B2),
      Color(0xFFF8BBD0),
      Color(0xFFD4BFFF),
      Color(0xFFE1BEE7),
    ];
    return colors[index.clamp(ChartDifficulty.basic, ChartDifficulty.reMaster)];
  }

  // ========== 标签分组颜色 ==========

  /// 标签分组颜色
  static Color tagGroupBackground(String group, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (group) {
      case '配置':
        return Color(dark ? 0xFF17312B : 0xFFE8F4F8);
      case '评价':
        return Color(dark ? 0xFF302414 : 0xFFFFF3E0);
      case '难度':
        return Color(dark ? 0xFF351A26 : 0xFFFCE4EC);
      default:
        return Color(dark ? 0xFF261E3B : 0xFFF0E6FF);
    }
  }

  static Color tagGroupBorder(String group, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (group) {
      case '配置':
        return Color(dark ? 0xFF2C5A4E : 0xFFD1E7DD);
      case '评价':
        return Color(dark ? 0xFF5C4420 : 0xFFFFE0B2);
      case '难度':
        return Color(dark ? 0xFF66304A : 0xFFF8BBD0);
      default:
        return Color(dark ? 0xFF4A3A72 : 0xFFE0D0FF);
    }
  }

  static Color tagGroupText(String group, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (group) {
      case '配置':
        return Color(dark ? 0xFF8FD6A8 : 0xFF388E3C);
      case '评价':
        return Color(dark ? 0xFFFFC078 : 0xFFF57C00);
      case '难度':
        return Color(dark ? 0xFFF8A0C0 : 0xFFD81B60);
      default:
        return Color(dark ? 0xFFC9B3FF : 0xFF664499);
    }
  }

  // ===================================================================
  // 2026-11 UI 重构新增：评级 / 判定 / 连击 / Rating 段位 的统一配色
  // 新页面一律从这里取色，不要再在页面里写 Colors.amber / Colors.pink。
  // ===================================================================

  /// 判定色（色条、圆点用）。浅色深色通用：只作为小面积标识，不承载文字。
  /// 相邻判定在**明度**上也拉开了，不只靠色相区分（色弱友好）。
  /// KALEIDXSCOPE 各门的强调色，未知的门返回 null（用主题色）。
  static Color? kaleidGateAccent(String color, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (color) {
      'blue' => dark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
      'white' => dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
      'purple' => dark ? const Color(0xFFC084FC) : const Color(0xFF9333EA),
      'black' => dark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
      'yellow' => dark ? const Color(0xFFFACC15) : const Color(0xFFCA8A04),
      'red' => dark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
      'prism' => dark ? const Color(0xFF22D3EE) : const Color(0xFF0891B2),
      'error' => dark ? const Color(0xFFA78BFA) : const Color(0xFF8B5CF6),
      'hope' => dark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
      'final' => dark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      _ => null,
    };
  }

  static const Color judgeCriticalPerfect = Color(0xFFE8B400);
  static const Color judgePerfect = Color(0xFFF0CF5A);
  static const Color judgeGreat = Color(0xFFD9467A);
  static const Color judgeGood = Color(0xFF2F8F55);
  static const Color judgeMiss = Color(0xFF8A9493);

  /// 评级徽章（SSS+ / SS / S+ ...）的底色与字色，浅色深色各一套，
  /// 两边文字对比度都 ≥ 4.5:1。
  static ({Color background, Color foreground}) rankBadge(
      String? rank, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final r = (rank ?? '').toUpperCase().trim();
    if (r == 'SSS+') {
      return dark
          ? (
              background: const Color(0xFF5C4308),
              foreground: const Color(0xFFFFD866),
            )
          : (
              background: const Color(0xFFF5C542),
              foreground: const Color(0xFF2B2100),
            );
    }
    if (r == 'SSS') {
      return dark
          ? (
              background: const Color(0xFF473912),
              foreground: const Color(0xFFF3D98B),
            )
          : (
              background: const Color(0xFFF7DE8C),
              foreground: const Color(0xFF2B2100),
            );
    }
    if (r.startsWith('SS')) {
      return dark
          ? (
              background: const Color(0xFF3A4652),
              foreground: const Color(0xFFE3EAF2)
            )
          : (
              background: const Color(0xFFDCE3EA),
              foreground: const Color(0xFF1F2A36)
            );
    }
    if (r.startsWith('S')) {
      return dark
          ? (
              background: const Color(0xFF5A3A24),
              foreground: const Color(0xFFFFDCC6)
            )
          : (
              background: const Color(0xFFF6D2BA),
              foreground: const Color(0xFF4A1F00)
            );
    }
    if (r.startsWith('A')) {
      return dark
          ? (
              background: const Color(0xFF5A2A2A),
              foreground: const Color(0xFFFFD9D9)
            )
          : (
              background: const Color(0xFFF4D6D6),
              foreground: const Color(0xFF6B1A1A)
            );
    }
    return dark
        ? (
            background: const Color(0xFF3A4241),
            foreground: const Color(0xFFDCE3E2)
          )
        : (
            background: const Color(0xFFE1E7E6),
            foreground: const Color(0xFF3F4948)
          );
  }

  /// 连击徽章（FC / FC+ / AP / AP+）。AP 系用金色，FC 系用绿色。
  static ({Color background, Color foreground}) comboBadge(
      String? combo, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final c = (combo ?? '').toLowerCase();
    if (c.startsWith('ap')) {
      return dark
          ? (
              background: const Color(0xFF4A3D10),
              foreground: const Color(0xFFF7DE8C)
            )
          : (
              background: const Color(0xFFF7DE8C),
              foreground: const Color(0xFF3D2E00)
            );
    }
    return dark
        ? (
            background: const Color(0xFF1E3A28),
            foreground: const Color(0xFFA8E2BA)
          )
        : (
            background: const Color(0xFFDDF1E3),
            foreground: const Color(0xFF1B5E33)
          );
  }

  /// 同步徽章（FS / FS+ / FDX / FDX+ / SYNC）。
  static ({Color background, Color foreground}) syncBadge(
      Brightness brightness) {
    return brightness == Brightness.dark
        ? (
            background: const Color(0xFF1F3047),
            foreground: const Color(0xFFB8D3F7)
          )
        : (
            background: const Color(0xFFDCE8FA),
            foreground: const Color(0xFF1F4F8F)
          );
  }

  /// DX 分数星级徽章（✦1 ~ ✦6）的底色与字色，无星级时返回 null（调用方使用凹槽中性色）。
  ///
  /// 浅色模式保持游戏内星级底色配深字；深色模式采用低饱和深底配亮字，避免在暗色卡片上过亮刺眼。
  static ({Color background, Color foreground})? starBadge(
      String stars, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (stars) {
      case '✦6':
      case '✦5.5':
        return dark
            ? (
                background: const Color(0xFF59420A),
                foreground: const Color(0xFFFFD866),
              )
            : (
                background: const Color(0xFFFFD700),
                foreground: const Color(0xFF1F1A10),
              );
      case '✦5':
        return dark
            ? (
                background: const Color(0xFF4A3F12),
                foreground: const Color(0xFFF5E17A),
              )
            : (
                background: Colors.yellow,
                foreground: const Color(0xFF1F1A10),
              );
      case '✦4':
      case '✦3':
        return dark
            ? (
                background: const Color(0xFF4F2E14),
                foreground: const Color(0xFFFFB870),
              )
            : (
                background: Colors.orange,
                foreground: const Color(0xFF1F1A10),
              );
      case '✦2':
      case '✦1':
        return dark
            ? (
                background: const Color(0xFF1E3A28),
                foreground: const Color(0xFF9BE0B0),
              )
            : (
                background: Colors.green.shade300,
                foreground: const Color(0xFF1F1A10),
              );
      default:
        return null;
    }
  }

  /// 问题反馈状态色（参考 GitHub Issues 状态语义，自适应明暗主题）。
  static ({Color background, Color foreground, Color dot}) issueStatusColors(
      String status, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (status) {
      case 'open':
        return dark
            ? (
                background: const Color(0xFF1B3A26),
                foreground: const Color(0xFF9BE6B4),
                dot: const Color(0xFF3FB950),
              )
            : (
                background: const Color(0xFFDDF4E4),
                foreground: const Color(0xFF116329),
                dot: const Color(0xFF1A7F37),
              );
      case 'triaging':
        return dark
            ? (
                background: const Color(0xFF433015),
                foreground: const Color(0xFFF6CB86),
                dot: const Color(0xFFD29922),
              )
            : (
                background: const Color(0xFFFBEDD2),
                foreground: const Color(0xFF7D4E00),
                dot: const Color(0xFFBF8700),
              );
      case 'in_progress':
        return dark
            ? (
                background: const Color(0xFF1A324D),
                foreground: const Color(0xFF99C8FF),
                dot: const Color(0xFF58A6FF),
              )
            : (
                background: const Color(0xFFDCEBFF),
                foreground: const Color(0xFF0A4B94),
                dot: const Color(0xFF0969DA),
              );
      case 'resolved':
        return dark
            ? (
                background: const Color(0xFF31244E),
                foreground: const Color(0xFFD2B8FF),
                dot: const Color(0xFFA371F7),
              )
            : (
                background: const Color(0xFFECE2FE),
                foreground: const Color(0xFF5A2CA0),
                dot: const Color(0xFF8250DF),
              );
      case 'partial':
        return dark
            ? (
                background: const Color(0xFF143C3C),
                foreground: const Color(0xFF86E4E0),
                dot: const Color(0xFF2FB8B2),
              )
            : (
                background: const Color(0xFFD5F3F1),
                foreground: const Color(0xFF0A5C59),
                dot: const Color(0xFF0F8A85),
              );
      case 'deferred':
        return dark
            ? (
                background: const Color(0xFF3B3126),
                foreground: const Color(0xFFE0C5A2),
                dot: const Color(0xFFB58E62),
              )
            : (
                background: const Color(0xFFF3ECE2),
                foreground: const Color(0xFF6B4E2E),
                dot: const Color(0xFF9E7749),
              );
      case 'closed':
      default:
        return dark
            ? (
                background: const Color(0xFF2D3339),
                foreground: const Color(0xFFB4BDC6),
                dot: const Color(0xFF8B949E),
              )
            : (
                background: const Color(0xFFE9EDF1),
                foreground: const Color(0xFF4B5563),
                dot: const Color(0xFF6E7781),
              );
    }
  }

  /// 问题反馈实机验证状态色（已实机验证 / 未实机验证，自适应明暗主题）。
  static ({Color background, Color foreground, Color dot})
      issueVerificationColors(String status, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    if (status == 'verified') {
      return dark
          ? (
              background: const Color(0xFF15382B),
              foreground: const Color(0xFF8CE7BE),
              dot: const Color(0xFF34C787),
            )
          : (
              background: const Color(0xFFD8F5E8),
              foreground: const Color(0xFF0D6240),
              dot: const Color(0xFF168A5B),
            );
    }
    return dark
        ? (
            background: const Color(0xFF383226),
            foreground: const Color(0xFFD4C4A8),
            dot: const Color(0xFFA89677),
          )
        : (
            background: const Color(0xFFF1ECE3),
            foreground: const Color(0xFF6A5E4B),
            dot: const Color(0xFF958468),
          );
  }

  /// 问卷调查状态色（进行中 / 草稿 / 已结束，自适应明暗主题）。
  static ({Color background, Color foreground, Color dot}) surveyStatusColors(
      String status, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (status) {
      case 'open':
        return dark
            ? (
                background: const Color(0xFF1B3A26),
                foreground: const Color(0xFF9BE6B4),
                dot: const Color(0xFF3FB950),
              )
            : (
                background: const Color(0xFFDDF4E4),
                foreground: const Color(0xFF116329),
                dot: const Color(0xFF1A7F37),
              );
      case 'draft':
        return dark
            ? (
                background: const Color(0xFF433015),
                foreground: const Color(0xFFF6CB86),
                dot: const Color(0xFFD29922),
              )
            : (
                background: const Color(0xFFFBEDD2),
                foreground: const Color(0xFF7D4E00),
                dot: const Color(0xFFBF8700),
              );
      case 'closed':
      default:
        return dark
            ? (
                background: const Color(0xFF2D3339),
                foreground: const Color(0xFFB4BDC6),
                dot: const Color(0xFF8B949E),
              )
            : (
                background: const Color(0xFFE9EDF1),
                foreground: const Color(0xFF4B5563),
                dot: const Color(0xFF6E7781),
              );
    }
  }

  /// 问题反馈类型色（Bug / Feature Wish / Other）。
  static ({Color background, Color foreground}) issueTypeColors(
      String type, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (type) {
      case 'bug':
        return dark
            ? (
                background: const Color(0xFF4C2224),
                foreground: const Color(0xFFFFB4B4),
              )
            : (
                background: const Color(0xFFFCE2E2),
                foreground: const Color(0xFFA61B1B),
              );
      case 'feature':
        return dark
            ? (
                background: const Color(0xFF173A3A),
                foreground: const Color(0xFF8FE4DF),
              )
            : (
                background: const Color(0xFFD9F3F1),
                foreground: const Color(0xFF0B5B58),
              );
      case 'other':
      default:
        return dark
            ? (
                background: const Color(0xFF2B3540),
                foreground: const Color(0xFFBCCAE0),
              )
            : (
                background: const Color(0xFFE6ECF4),
                foreground: const Color(0xFF354A66),
              );
    }
  }

  /// Rating 段位（对应游戏里 Rating 框的颜色），用于首页总 Rating 旁的小标识。
  ///
  /// [colors] 至少两个色值，用于渐变；[foreground] 是压在渐变上的文字色。
  static ({String label, List<Color> colors, Color foreground}) ratingTier(
      int rating) {
    const dark = Color(0xFF1F1A10);
    const light = Color(0xFFFFFFFF);
    if (rating >= 15000) {
      return (
        label: appL10n.featureRainbow,
        colors: const [
          Color(0xFFFF5A5A),
          Color(0xFFFFB23F),
          Color(0xFF5BD48A),
          Color(0xFF45B6F0),
          Color(0xFF8C6CF0),
        ],
        foreground: light
      );
    }
    if (rating >= 14500) {
      return (
        label: appL10n.featurePlatinum,
        colors: const [Color(0xFFEDE8D8), Color(0xFFC9C2A8)],
        foreground: dark
      );
    }
    if (rating >= 14000) {
      return (
        label: appL10n.featureGold,
        colors: const [Color(0xFFF5C542), Color(0xFFD9A21B)],
        foreground: dark
      );
    }
    if (rating >= 13000) {
      return (
        label: appL10n.featureSilver,
        colors: const [Color(0xFFDDE3E8), Color(0xFFA9B3BC)],
        foreground: dark
      );
    }
    if (rating >= 12000) {
      return (
        label: appL10n.featureBronze,
        colors: const [Color(0xFFD9A27A), Color(0xFFA86B43)],
        foreground: dark
      );
    }
    if (rating >= 10000) {
      return (
        label: appL10n.featurePurple,
        colors: const [Color(0xFF9C76E0), Color(0xFF6A45A8)],
        foreground: light
      );
    }
    if (rating >= 7000) {
      return (
        label: appL10n.featureRed,
        colors: const [Color(0xFFE06060), Color(0xFFB03030)],
        foreground: light
      );
    }
    if (rating >= 4000) {
      return (
        label: appL10n.flowYellow,
        colors: const [Color(0xFFF5D45A), Color(0xFFE0B020)],
        foreground: dark
      );
    }
    if (rating >= 2000) {
      return (
        label: appL10n.featureGreen,
        colors: const [Color(0xFF5FBF7E), Color(0xFF2F8F55)],
        foreground: light
      );
    }
    if (rating >= 1000) {
      return (
        label: appL10n.featureBlue,
        colors: const [Color(0xFF5E9BE0), Color(0xFF2F6FB8)],
        foreground: light
      );
    }
    return (
      label: appL10n.featureWhite,
      colors: const [Color(0xFFF2F2F2), Color(0xFFD0D0D0)],
      foreground: dark
    );
  }

  /// 乐曲查询结果列表左右滑动快捷操作配色（按操作语义区分，明暗主题均保持可读对比度）。
  static ({
    Color background,
    Color foreground,
    Color activeBackground,
    Color activeForeground,
  }) songSearchSwipeStyle(
    String actionKey,
    Brightness brightness,
    ColorScheme scheme,
  ) {
    final dark = brightness == Brightness.dark;
    return switch (actionKey) {
      'favorite' => dark
          ? (
              background: const Color(0xFF1D334D),
              foreground: const Color(0xFF93C5FD),
              activeBackground: const Color(0xFF2563EB),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFD6E8FA),
              foreground: const Color(0xFF1D4ED8),
              activeBackground: const Color(0xFF2563EB),
              activeForeground: Colors.white,
            ),
      'nextPlay' => dark
          ? (
              background: const Color(0xFF1B3A28),
              foreground: const Color(0xFF86EFAC),
              activeBackground: const Color(0xFF1E8E4B),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFD5F2E0),
              foreground: const Color(0xFF157A3E),
              activeBackground: const Color(0xFF1E8E4B),
              activeForeground: Colors.white,
            ),
      'previewAudio' => dark
          ? (
              background: const Color(0xFF31224B),
              foreground: const Color(0xFFD8B4FE),
              activeBackground: const Color(0xFF7C3AED),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFEAE0FA),
              foreground: const Color(0xFF6B21A8),
              activeBackground: const Color(0xFF7C3AED),
              activeForeground: Colors.white,
            ),
      'copyTitle' => dark
          ? (
              background: const Color(0xFF17383E),
              foreground: const Color(0xFF67E8F9),
              activeBackground: const Color(0xFF0891B2),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFD2F1F3),
              foreground: const Color(0xFF0E7490),
              activeBackground: const Color(0xFF0891B2),
              activeForeground: Colors.white,
            ),
      'copySongId' => dark
          ? (
              background: const Color(0xFF452A18),
              foreground: const Color(0xFFFDBA74),
              activeBackground: const Color(0xFFEA580C),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFFCE6D2),
              foreground: const Color(0xFFC2410C),
              activeBackground: const Color(0xFFEA580C),
              activeForeground: Colors.white,
            ),
      'remove' => dark
          ? (
              background: const Color(0xFF4A1D24),
              foreground: const Color(0xFFFCA5A5),
              activeBackground: const Color(0xFFDC2626),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFFDE2E2),
              foreground: const Color(0xFFB91C1C),
              activeBackground: const Color(0xFFDC2626),
              activeForeground: Colors.white,
            ),
      'skip' => dark
          ? (
              background: const Color(0xFF452A18),
              foreground: const Color(0xFFFDBA74),
              activeBackground: const Color(0xFFEA580C),
              activeForeground: Colors.white,
            )
          : (
              background: const Color(0xFFFCE6D2),
              foreground: const Color(0xFFC2410C),
              activeBackground: const Color(0xFFEA580C),
              activeForeground: Colors.white,
            ),
      _ => (
          background: scheme.primaryContainer,
          foreground: scheme.onPrimaryContainer,
          activeBackground: scheme.primary,
          activeForeground: scheme.onPrimary,
        ),
    };
  }
}
