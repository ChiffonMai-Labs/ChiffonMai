import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../service/Collection/ScoreResultPresetStore.dart';
import '../service/Collection/SubMonitorPresetStore.dart';
import '../service/Collection/TrackStartPresetStore.dart';
import '../utils/CollectionAssetUrls.dart';
import '../utils/CoverUtil.dart';
import 'SubMonitorPreviewCanvas.dart';

/// 单首谱面官机结算预览画布（1080×1620 双屏官机 / 1080×1080 主屏 / 透明纯圆）。
/// 复用副屏真实搭配画布与仓库内官方贴图资源，不附带任何写死假细项数据。
class ScoreResultPreviewCanvas extends StatelessWidget {
  const ScoreResultPreviewCanvas({
    super.key,
    required this.config,
    required this.subMonitorConfig,
    this.fontFamily,
    this.maruFontFamily,
    this.exportMode = false,
  });

  static const double dualWidth = 1080.0;
  static const double dualHeight = 1620.0;
  static const double mainSize = 1080.0;

  final ScoreResultConfig config;
  final SubMonitorConfig subMonitorConfig;
  final String? fontFamily;
  final String? maruFontFamily;
  final bool exportMode;

  Size get logicalSize => switch (config.layoutMode) {
        ScoreResultLayoutMode.dualCabinet => const Size(dualWidth, dualHeight),
        ScoreResultLayoutMode.squareMain ||
        ScoreResultLayoutMode.circleMain =>
          const Size(mainSize, mainSize),
      };

  @override
  Widget build(BuildContext context) {
    final size = logicalSize;
    final content = SizedBox(
      width: size.width,
      height: size.height,
      child: switch (config.layoutMode) {
        ScoreResultLayoutMode.dualCabinet => _buildDualCabinet(),
        ScoreResultLayoutMode.squareMain => Container(
            color: const Color(0xFF0A0A10),
            padding: const EdgeInsets.all(24),
            child: ClipOval(child: _buildMainScreenContent()),
          ),
        ScoreResultLayoutMode.circleMain => ClipOval(
            child: _buildMainScreenContent(),
          ),
      },
    );

    if (exportMode) return content;
    return AspectRatio(
      aspectRatio: size.width / size.height,
      child: FittedBox(
        fit: BoxFit.contain,
        child: content,
      ),
    );
  }

  Widget _buildDualCabinet() {
    final showTable = config.showTopSubMonitorTable &&
        config.judgements.showDetails &&
        config.judgements.hasMatrix;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFEBEDF3),
            Color(0xFFDCDFE8),
            Color(0xFFD0D5E2),
          ],
        ),
      ),
      child: Stack(
        children: [
          // 顶部彩虹边饰 + 上框副屏区域
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 492,
            child: Container(
              padding: const EdgeInsets.fromLTRB(26, 20, 26, 18),
              decoration: const BoxDecoration(
                color: Color(0xFF1D1B2A),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE75A8B), width: 14),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SubMonitorPreviewCanvas(
                      config: subMonitorConfig,
                      fontFamily: fontFamily,
                      maruFontFamily: maruFontFamily,
                    ),
                    // 右上角机台版本与曲目数
                    Positioned(
                      right: 18,
                      top: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (config.versionText.trim().isNotEmpty)
                            _strokedText(
                              config.versionText.trim(),
                              fontSize: 18,
                              fill: const Color(0xFFFFFFFF),
                              stroke: const Color(0xFF2B2440),
                              strokeWidth: 3.5,
                              fontWeight: FontWeight.w800,
                            ),
                          const SizedBox(height: 2),
                          _strokedText(
                            '曲目 ${config.trackNumber}/${config.trackTotal}',
                            fontSize: 22,
                            fill: const Color(0xFFFFF4C2),
                            stroke: const Color(0xFF6B3510),
                            strokeWidth: 4,
                            fontWeight: FontWeight.w900,
                          ),
                        ],
                      ),
                    ),
                    if (showTable)
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 12,
                        child: _buildSubMonitorMatrixOverlay(),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // 上下屏之间的彩虹装饰细条
          Positioned(
            left: 0,
            right: 0,
            top: 492,
            height: 16,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFF6B9E),
                    Color(0xFFFFB547),
                    Color(0xFFFFEC5C),
                    Color(0xFF61D88B),
                    Color(0xFF56B8FF),
                    Color(0xFFB37BFF),
                  ],
                ),
              ),
            ),
          ),
          // 下方拟真机台白框 + 灰紫环形按键圈 + 圆形主屏
          Positioned(
            left: 0,
            right: 0,
            top: 508,
            bottom: 0,
            child: _buildCabinetRingAndScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubMonitorMatrixOverlay() {
    final j = config.judgements;
    const rows = <(String, String)>[
      ('tap', 'TAP 点击'),
      ('hold', 'HOLD 长按'),
      ('slide', 'SLIDE 滑动'),
      ('touch', 'TOUCH 触摸'),
      ('break', 'BREAK 绝赞'),
    ];
    const colColors = <Color>[
      Color(0xFFF6C65B),
      Color(0xFFF7AE4C),
      Color(0xFFEC7BA2),
      Color(0xFF6FD67D),
      Color(0xFF9EA8B8),
    ];
    const colLabels = <String>[
      'CRITICAL\nPERFECT',
      'PERFECT',
      'GREAT',
      'GOOD',
      'MISS',
    ];

    Widget tableCell(String text,
        {Color? color, bool bold = false, TextAlign align = TextAlign.center}) {
      return Expanded(
        child: Text(
          text,
          textAlign: align,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            height: 1.05,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            color: color ?? const Color(0xFF2B2B33),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          flex: 78,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            decoration: BoxDecoration(
              color: const Color(0xE6FFFDF8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE581A7), width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 112),
                    for (var i = 0; i < 5; i++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          decoration: BoxDecoration(
                            color: colColors[i].withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            colLabels[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: 9.5,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF332D2E),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                for (final (key, label) in rows) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1.5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 112,
                          child: Text(
                            label,
                            style: TextStyle(
                              fontFamily: maruFontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF282634),
                            ),
                          ),
                        ),
                        for (var i = 0; i < 5; i++)
                          tableCell(
                            '${(j.matrix[key] != null && j.matrix[key]!.length == 5) ? j.matrix[key]![i] : 0}',
                            color: i == 3
                                ? const Color(0xFF1F7A33)
                                : const Color(0xFF26262F),
                            bold: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (j.hasFastLate) ...[
          const SizedBox(width: 10),
          Expanded(
            flex: 22,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xEBFFF8EE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF3BA57), width: 2.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _fastLateRow('快', j.fast ?? 0, const Color(0xFF3E8BE8)),
                  const SizedBox(height: 8),
                  _fastLateRow('慢', j.late ?? 0, const Color(0xFFE95C5C)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _fastLateRow(String label, int value, Color color) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: maruFontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF282634),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCabinetRingAndScreen() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // 机台外壳柔白灯环
        Container(
          width: 996,
          height: 996,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFF8F9FC),
            boxShadow: [
              BoxShadow(
                color: Color(0x44FFFFFF),
                blurRadius: 28,
                spreadRadius: 8,
              ),
              BoxShadow(
                color: Color(0x28000000),
                blurRadius: 30,
                offset: Offset(0, 14),
              ),
            ],
          ),
        ),
        // 灰紫 8 键外环
        CustomPaint(
          size: const Size(948, 948),
          painter: _CabinetBezelPainter(),
        ),
        // 圆形主屏画面
        SizedBox(
          width: 786,
          height: 786,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: mainSize,
              height: mainSize,
              child: ClipOval(child: _buildMainScreenContent()),
            ),
          ),
        ),
        // 底部耳机孔装饰
        Positioned(
          bottom: 24,
          child: Container(
            width: 62,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0xFF222228),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF4F4D5A), width: 3),
            ),
            child: const Center(
              child: Icon(
                Icons.headphones_rounded,
                color: Color(0xFF9EA2AE),
                size: 28,
              ),
            ),
          ),
        ),
      ],
    );
  }

  _ThemePalette _themePalette() => switch (config.theme) {
        TrackStartTheme.deluxe => const _ThemePalette(
            primary: Color(0xFFFFD93B),
            secondary: Color(0xFFFF6BA8),
            accent: Color(0xFF49C7FF),
            rayA: Color(0x66FFFFFF),
            rayB: Color(0x44FFE56B),
          ),
        TrackStartTheme.festival => const _ThemePalette(
            primary: Color(0xFF9272FF),
            secondary: Color(0xFFFF5CAD),
            accent: Color(0xFF48E5C2),
            rayA: Color(0x55FFFFFF),
            rayB: Color(0x44C89EFF),
          ),
        TrackStartTheme.buddies => const _ThemePalette(
            primary: Color(0xFFFF9A3D),
            secondary: Color(0xFFFFDA5E),
            accent: Color(0xFF4ECDC4),
            rayA: Color(0x55FFFFFF),
            rayB: Color(0x44FFBE6B),
          ),
        TrackStartTheme.prism => const _ThemePalette(
            primary: Color(0xFF7BE8FF),
            secondary: Color(0xFFC59BFF),
            accent: Color(0xFFFFA8E2),
            rayA: Color(0x66FFFFFF),
            rayB: Color(0x449CF3FF),
          ),
        TrackStartTheme.universe => const _ThemePalette(
            primary: Color(0xFF3E4B9E),
            secondary: Color(0xFF8C55D9),
            accent: Color(0xFF56D4FF),
            rayA: Color(0x33FFFFFF),
            rayB: Color(0x445076FF),
          ),
        TrackStartTheme.splash => const _ThemePalette(
            primary: Color(0xFF3AD1FF),
            secondary: Color(0xFF66F0C2),
            accent: Color(0xFFFFF066),
            rayA: Color(0x66FFFFFF),
            rayB: Color(0x448BF7FF),
          ),
        TrackStartTheme.utage => const _ThemePalette(
            primary: Color(0xFFFF6CA8),
            secondary: Color(0xFFFFA8D0),
            accent: Color(0xFFFFD84D),
            rayA: Color(0x55FFFFFF),
            rayB: Color(0x44FF88C2),
          ),
      };

  Color _diffColor() => switch (config.difficulty) {
        SubMonitorChartDifficulty.basic => const Color(0xFF39B54A),
        SubMonitorChartDifficulty.advanced => const Color(0xFFF39C12),
        SubMonitorChartDifficulty.expert => const Color(0xFFE94B63),
        SubMonitorChartDifficulty.master => const Color(0xFF9B49D4),
        SubMonitorChartDifficulty.remaster => const Color(0xFFA77BFF),
        SubMonitorChartDifficulty.utage => const Color(0xFFE84FA2),
      };

  String _diffTitle() => switch (config.difficulty) {
        SubMonitorChartDifficulty.basic => 'BASIC 基础',
        SubMonitorChartDifficulty.advanced => 'ADVANCED 高级',
        SubMonitorChartDifficulty.expert => 'EXPERT 专家',
        SubMonitorChartDifficulty.master => 'MASTER 大师',
        SubMonitorChartDifficulty.remaster => 'Re:MASTER 宗师',
        SubMonitorChartDifficulty.utage => '宴 · ${config.utageKanji}',
      };

  Widget _buildMainScreenContent() {
    final palette = _themePalette();
    final diffColor = _diffColor();
    final cleared = config.isCleared;
    final rankTier = _ratingTierIndex(config.playerRating);
    final ratingBg =
        'assets/ratingbg/UI_CMN_DXRating_${rankTier.toString().padLeft(2, '0')}.webp';

    return Stack(
      fit: StackFit.expand,
      children: [
        // 背景渐变 + 放射光芒 + 底部彩浪
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.2, -0.15),
              radius: 0.95,
              colors: [
                Color.lerp(palette.primary, Colors.white, 0.55)!,
                palette.primary,
                palette.secondary,
              ],
            ),
          ),
        ),
        CustomPaint(
          painter: _ResultSunburstPainter(
            rayA: palette.rayA,
            rayB: palette.rayB,
            accent: palette.accent,
          ),
        ),
        // 右侧搭档立绘或内置吉祥物（先于右下半透明统计面板绘制，贴合官机层次）
        Positioned(
          right: -12,
          bottom: 84,
          width: 495,
          height: 675,
          child: _buildPartnerOrMascot(),
        ),
        // 顶部曲目编号与 CLEAR! / 通关
        Positioned(
          top: 40,
          left: 0,
          right: 0,
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xCCFFFFFF),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF452E5B), width: 2.5),
                ),
                child: Text(
                  '曲目 ${config.trackNumber.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontFamily: maruFontFamily,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF2B1B40),
                    height: 1.05,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              _strokedText(
                cleared ? 'CLEAR!' : 'FAILED',
                fontSize: 82,
                fill: cleared
                    ? const Color(0xFFFFF176)
                    : const Color(0xFFE0E5F2),
                stroke: cleared
                    ? const Color(0xFF1F92E8)
                    : const Color(0xFF4D5670),
                strokeWidth: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
              ),
              Transform.translate(
                offset: const Offset(0, -14),
                child: _strokedText(
                  cleared ? '通关' : '未通关',
                  fontSize: 34,
                  fill: cleared
                      ? const Color(0xFFFFEA61)
                      : const Color(0xFFDDE3F0),
                  stroke: cleared
                      ? const Color(0xFF26A96C)
                      : const Color(0xFF4D5670),
                  strokeWidth: 7,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
            ],
          ),
        ),
        // 难度色乐曲横条
        Positioned(
          top: 222,
          left: 88,
          right: 88,
          height: 126,
          child: _buildSongBanner(diffColor),
        ),
        // 达成率条 + 我的最佳 + 新纪录
        Positioned(
          top: 364,
          left: 72,
          right: 170,
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3E3A7A), Color(0xFF6B53B8)],
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Text(
                  '达成率  » ☆',
                  style: TextStyle(
                    fontFamily: maruFontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              if (config.previousBest != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xE8FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                    border:
                        Border.all(color: const Color(0xFF3D3460), width: 3),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '我的最佳 ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF43375E),
                        ),
                      ),
                      Text(
                        '${config.previousBest!.toStringAsFixed(4)}%',
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF211C35),
                        ),
                      ),
                      if (config.effectiveNewRecord &&
                          config.achievementDelta != null) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD84D), Color(0xFFFFA928)],
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '新纪录 +${config.achievementDelta!.toStringAsFixed(4)}%',
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF5E2F00),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        // 超大达成率数字
        Positioned(
          top: 408,
          left: 58,
          right: 260,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _strokedText(
              '${config.achievement.toStringAsFixed(4)}%',
              fontSize: 108,
              fill: const Color(0xFFFFBE2E),
              stroke: const Color(0xFF7B3300),
              strokeWidth: 14,
              fontWeight: FontWeight.w900,
              outerWhiteStroke: true,
            ),
          ),
        ),
        // 左侧评级图（官方 gamrank 素材）
        Positioned(
          left: 86,
          top: 528,
          width: 470,
          height: 220,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Image.asset(
              'assets/gamrank/${config.rankAssetKey}.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => _strokedText(
                config.rankAssetKey.toUpperCase(),
                fontSize: 120,
                fill: const Color(0xFFFFE048),
                stroke: const Color(0xFF5A2A82),
                strokeWidth: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        // 左下：FC/AP 与 SYNC/FS 徽章底座 + DX 评分条
        Positioned(
          left: 112,
          bottom: 132,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _badgeSocket(config.clearBadge.assetPath),
                  const SizedBox(width: 14),
                  _badgeSocket(config.syncBadge.assetPath),
                ],
              ),
              const SizedBox(height: 16),
              _buildRatingPlate(ratingBg),
            ],
          ),
        ),
        // 右下：判定汇总（可选）+ DX 分数 + 连击/同步（可选）
        Positioned(
          right: 118,
          bottom: 138,
          width: 404,
          child: _buildBottomRightPanel(),
        ),
        // 底部倾斜橙色「下一步 / 跳过」按钮
        Positioned(
          bottom: 30,
          left: 0,
          right: 0,
          child: Center(
            child: Transform.rotate(
              angle: -0.09,
              child: Container(
                width: 248,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFA53B), Color(0xFFE75E1E)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white, width: 5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x555E1C00),
                      blurRadius: 10,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Text(
                  config.bottomAction.label,
                  style: TextStyle(
                    fontFamily: maruFontFamily,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 4,
                  ),
                ),
              ),
            ),
          ),
        ),
        // 左右机台侧边装饰按钮（绿星 / 黄圈）
        Positioned(
          left: 20,
          top: 635,
          child: _sideArcButton(
            color: const Color(0xFF18B890),
            icon: Icons.star_rounded,
            isLeft: true,
          ),
        ),
        Positioned(
          right: 20,
          top: 635,
          child: _sideArcButton(
            color: const Color(0xFFF5B727),
            icon: Icons.refresh_rounded,
            isLeft: false,
          ),
        ),
      ],
    );
  }

  Widget _buildSongBanner(Color diffColor) {
    final typeText = switch (config.chartType) {
      SubMonitorChartType.standard => 'ST',
      SubMonitorChartType.deluxe => 'DX',
      SubMonitorChartType.utage => config.utageKanji,
    };
    final typeColor = switch (config.chartType) {
      SubMonitorChartType.standard => const Color(0xFF2AA7E8),
      SubMonitorChartType.deluxe => const Color(0xFFFF9800),
      SubMonitorChartType.utage => const Color(0xFFE84FA2),
    };
    final songId = config.songId?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(diffColor, Colors.white, 0.25)!,
            diffColor,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 4.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 3),
            ),
            clipBehavior: Clip.antiAlias,
            child: songId.isEmpty
                ? const Icon(Icons.music_note_rounded,
                    size: 44, color: Color(0xFF9E9EB0))
                : CachedNetworkImage(
                    imageUrl: CoverUtil.getNetworkCoverUrl(songId),
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.music_note_rounded,
                      size: 44,
                      color: Color(0xFF9E9EB0),
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _strokedText(
                        _diffTitle(),
                        fontSize: 28,
                        fill: Colors.white,
                        stroke: Color.lerp(diffColor, Colors.black, 0.45)!,
                        strokeWidth: 4.5,
                        fontWeight: FontWeight.w900,
                        align: TextAlign.left,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 3),
                      decoration: BoxDecoration(
                        color: typeColor,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: Text(
                        typeText,
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '等级',
                      style: TextStyle(
                        fontFamily: maruFontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _strokedText(
                      config.levelLabel,
                      fontSize: 42,
                      fill: Colors.white,
                      stroke: const Color(0xFF311B54),
                      strokeWidth: 6,
                      fontWeight: FontWeight.w900,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xDD271D46),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Text(
                    config.songTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: maruFontFamily,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartnerOrMascot() {
    if (config.partnerId != null && config.partnerId! > 0) {
      final primaryUrl = partnerImageUrl(config.partnerId!);
      final fallbackUrl = awmcCollectionAssetFallbackUrl(primaryUrl);
      return CachedNetworkImage(
        imageUrl: primaryUrl,
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        errorWidget: (_, __, ___) => fallbackUrl != null
            ? CachedNetworkImage(
                imageUrl: fallbackUrl,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
                errorWidget: (_, __, ___) => _buildMascotFallback(),
              )
            : _buildMascotFallback(),
      );
    }
    return _buildMascotFallback();
  }

  Widget _buildMascotFallback() {
    final assetPath = switch (config.mascotFallback) {
      TrackStartMascot.derakkumaWalk =>
        'assets/trackstart/mascot_derakkuma_walk.png',
      TrackStartMascot.derakkumaStar => 'assets/trackstart/UI_CMN_BG_kuma.png',
      TrackStartMascot.derakkumaFront => 'assets/trackstart/derakkuma.webp',
      TrackStartMascot.happychan =>
        'assets/trackstart/UI_MSS_MBase_RANDOM_happychan_01.png',
      TrackStartMascot.none => null,
    };
    if (assetPath == null) return const SizedBox.shrink();
    return Image.asset(
      assetPath,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
    );
  }

  Widget _badgeSocket(String? assetPath) {
    return Container(
      width: 112,
      height: 112,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xBBF4F1DA),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: assetPath == null
          ? const SizedBox.shrink()
          : Image.asset(assetPath, fit: BoxFit.contain),
    );
  }

  Widget _buildRatingPlate(String ratingBg) {
    final ratingText = config.playerRating.toString().padLeft(5, ' ');
    return Container(
      height: 68,
      width: 294,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(ratingBg, fit: BoxFit.fill),
            ),
          ),
          Positioned(
            right: 26,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final ch in ratingText.split(''))
                  ch == ' '
                      ? const SizedBox(width: 20)
                      : Image.asset(
                          'assets/ratingnum/UI_NUM_Drating_$ch.png',
                          width: 23,
                          height: 36,
                          fit: BoxFit.contain,
                        ),
              ],
            ),
          ),
          if (config.ratingDelta != null && config.ratingDelta != 0)
            Positioned(
              bottom: -2,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                decoration: BoxDecoration(
                  color: config.ratingDelta! > 0
                      ? const Color(0xFF1F9E5A)
                      : const Color(0xFFD94343),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  '${config.ratingDelta! > 0 ? '+' : ''}${config.ratingDelta}',
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomRightPanel() {
    final j = config.judgements;
    final showTotals = j.showDetails && j.hasTotals;
    final stars = config.effectiveDxStars;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTotals) ...[
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xD8FFFDF6),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Column(
              children: [
                _totalRow('CRITICAL PERFECT', j.critical ?? 0,
                    const Color(0xFFF6C65B)),
                _totalRow('PERFECT', j.perfect ?? 0, const Color(0xFFF7AE4C)),
                _totalRow('GREAT', j.great ?? 0, const Color(0xFFEC7BA2)),
                _totalRow('GOOD', j.good ?? 0, const Color(0xFF6FD67D)),
                _totalRow('MISS', j.miss ?? 0, const Color(0xFF9EA8B8)),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        // 蓝色 DX 分数卡片
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          decoration: BoxDecoration(
            color: const Color(0xECFFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF3E4F8E), width: 3.5),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF32468F),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'DX分数',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: maruFontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${config.dxScore} / ${config.maxDxScore}',
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF222230),
                    ),
                  ),
                  if (config.dxScoreDelta != null &&
                      config.dxScoreDelta != 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${config.dxScoreDelta! > 0 ? '+' : ''}${config.dxScoreDelta}',
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: config.dxScoreDelta! > 0
                            ? const Color(0xFFE07B00)
                            : const Color(0xFF4A66A8),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (stars > 0)
                    for (var i = 0; i < stars; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Image.asset(
                          stars >= 5
                              ? 'assets/trackstart/UI_MSS_DXScore_Star_03.png'
                              : stars >= 3
                                  ? 'assets/trackstart/UI_MSS_DXScore_Star_02.png'
                                  : 'assets/trackstart/UI_MSS_DXScore_Star_01.png',
                          width: 24,
                          height: 24,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFB800),
                            size: 22,
                          ),
                        ),
                      )
                  else
                    const SizedBox(height: 20),
                ],
              ),
            ],
          ),
        ),
        if (j.showDetails && (j.hasCombo || j.hasSync)) ...[
          const SizedBox(height: 6),
          if (j.hasCombo)
            _comboSyncPill(
              '最大连击',
              '${j.maxCombo}${j.totalCombo != null ? ' / ${j.totalCombo}' : ''}',
              const Color(0xFF1F9A58),
            ),
          if (j.hasCombo && j.hasSync) const SizedBox(height: 4),
          if (j.hasSync)
            _comboSyncPill(
              '最大同步',
              '${j.maxSync}${j.totalSync != null ? ' / ${j.totalSync}' : ''}',
              const Color(0xFF2874C8),
            ),
        ],
      ],
    );
  }

  Widget _totalRow(String label, int value, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF2A2426),
              ),
            ),
          ),
          Text(
            '$value',
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF1F1C22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _comboSyncPill(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xECFFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color, width: 2.5),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: maruFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF222230),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideArcButton({
    required Color color,
    required IconData icon,
    required bool isLeft,
  }) {
    return Container(
      width: 68,
      height: 152,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.horizontal(
          left: isLeft ? const Radius.circular(18) : const Radius.circular(56),
          right: isLeft ? const Radius.circular(56) : const Radius.circular(18),
        ),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x38000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Icon(icon, color: Colors.white, size: 34),
      ),
    );
  }

  int _ratingTierIndex(int rating) {
    if (rating >= 15000) return 12;
    if (rating >= 14500) return 11;
    if (rating >= 14000) return 10;
    if (rating >= 13000) return 9;
    if (rating >= 12000) return 8;
    if (rating >= 10000) return 7;
    if (rating >= 7000) return 6;
    if (rating >= 4000) return 5;
    if (rating >= 2000) return 4;
    if (rating >= 1000) return 3;
    return 1;
  }

  Widget _strokedText(
    String text, {
    required double fontSize,
    required Color fill,
    required Color stroke,
    required double strokeWidth,
    FontWeight fontWeight = FontWeight.w800,
    double letterSpacing = 0,
    TextAlign align = TextAlign.center,
    bool outerWhiteStroke = false,
  }) {
    final base = TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: 1.0,
    );
    return Stack(
      alignment: align == TextAlign.left ? Alignment.centerLeft : Alignment.center,
      children: [
        if (outerWhiteStroke)
          Text(
            text,
            textAlign: align,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeJoin = StrokeJoin.round
                ..strokeWidth = strokeWidth + 8
                ..color = Colors.white,
            ),
          ),
        Text(
          text,
          textAlign: align,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = strokeWidth
              ..color = stroke,
          ),
        ),
        Text(
          text,
          textAlign: align,
          style: base.copyWith(color: fill),
        ),
      ],
    );
  }
}

class _ThemePalette {
  const _ThemePalette({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.rayA,
    required this.rayB,
  });

  final Color primary;
  final Color secondary;
  final Color accent;
  final Color rayA;
  final Color rayB;
}

class _ResultSunburstPainter extends CustomPainter {
  const _ResultSunburstPainter({
    required this.rayA,
    required this.rayB,
    required this.accent,
  });

  final Color rayA;
  final Color rayB;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.45);
    final radius = size.width * 0.9;
    const count = 20;
    final step = (math.pi * 2) / count;
    for (var i = 0; i < count; i++) {
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          i * step,
          step * 0.48,
          false,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = i.isEven ? rayA : rayB,
      );
    }
    // 顶部与底部柔彩波纹装饰
    final wavePaint = Paint()..color = accent.withValues(alpha: 0.25);
    final bottomWave = Path()
      ..moveTo(0, size.height * 0.80)
      ..quadraticBezierTo(size.width * 0.28, size.height * 0.72,
          size.width * 0.52, size.height * 0.82)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.90,
          size.width, size.height * 0.78)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bottomWave, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _ResultSunburstPainter oldDelegate) =>
      oldDelegate.rayA != rayA ||
      oldDelegate.rayB != rayB ||
      oldDelegate.accent != accent;
}

/// 拟真灰紫 maimai 8 键环形按键框。
class _CabinetBezelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2;
    final innerR = outerR - 74;
    final ringPaint = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0xFFB5A9BF),
          Color(0xFF9C90A7),
          Color(0xFF81758C),
        ],
        stops: [0.78, 0.92, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: outerR));
    final ringPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: outerR))
      ..addOval(Rect.fromCircle(center: center, radius: innerR))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(ringPath, ringPaint);

    // 8 颗实体按键分缝与高光
    final seamPaint = Paint()
      ..color = const Color(0x99372E42)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    final highlightPaint = Paint()
      ..color = const Color(0x40FFFFFF)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4);
      final p1 = Offset(
        center.dx + math.cos(angle) * innerR,
        center.dy + math.sin(angle) * innerR,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerR,
        center.dy + math.sin(angle) * outerR,
      );
      canvas.drawLine(p1, p2, seamPaint);
      final arcAngle = angle + 0.08;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR - 14),
        arcAngle,
        math.pi / 4 - 0.16,
        false,
        highlightPaint,
      );
    }
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = const Color(0xFF3E3548)
        ..strokeWidth = 6
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
