part of 'SongInfoPage.dart';

/// SongInfoPage · 谱面评分与评论区
///
/// 2026-11 从 SongInfoPage.dart 原样拆出（方法体未改，仅 setState → _update）。
extension _SongInfoCommunity on _SongInfoPageState {
  void _onCommentInputChanged() {
    if (_commentError != null) {
      _update(() => _commentError = null);
    }
  }

  // ============== 谱面评分相关方法 ==============

  Future<void> _preloadRatingData() async {
    final totalRating = await SongInfoService.getUserTotalRating();
    final theoreticalRating = await SongInfoService.getTheoreticalRating();
    if (mounted) {
      _update(() {
        _userTotalRating = totalRating;
        _theoreticalRating = theoreticalRating;
      });
    }
  }

  Future<void> _loadChartRating() async {
    if (!mounted || _isStaleSongLoad) return;
    final request = ++_chartRatingRequest;
    final generation = _songGeneration;
    final songId = widget.songId;
    final difficulty = _currentDiffIndex;
    bool isCurrent() =>
        mounted &&
        generation == _songGeneration &&
        songId == widget.songId &&
        request == _chartRatingRequest &&
        difficulty == _currentDiffIndex;
    _update(() {
      _chartRatingLoading = true;
      _chartRatingError = null;
      _chartAverageScore = null;
      _chartTotalVotes = 0;
      _chartRatingDistribution = null;
      _chartUserRatingData = null;
      _chartUserScore = null;
      _selectedRating = 3.0;
    });

    try {
      // 总评分、分布和本账号评分由同一次后端请求返回。
      final result = await SongInfoService.getChartRating(
        songId: songId,
        levelIndex: difficulty,
      );
      if (!isCurrent()) return;

      if (result['success'] == true) {
        _update(() {
          _chartAverageScore = result['averageScore'] != null
              ? (result['averageScore'] as num).toDouble()
              : null;
          _chartTotalVotes = result['totalVotes'] ?? 0;
          // 解析评分分布数据
          final distRaw = result['distribution'];
          if (distRaw is Map) {
            _chartRatingDistribution = {};
            for (var entry in distRaw.entries) {
              final key = entry.key.toString();
              final val = entry.value;
              if (val is int) {
                _chartRatingDistribution![key] = val;
              } else if (val is num) {
                _chartRatingDistribution![key] = val.toInt();
              }
            }
          }
          _chartUserRatingData = result['userRating'] as Map<String, dynamic>?;
          _chartUserScore = _chartUserRatingData != null &&
                  _chartUserRatingData!['score'] != null
              ? (_chartUserRatingData!['score'] as num).toDouble()
              : null;
          if (_chartUserScore != null) {
            _selectedRating = _chartUserScore!;
          }
        });
      } else {
        _update(() => _chartRatingError = context.l10n.ratingFetchFailed);
      }
    } catch (e) {
      debugPrint('加载谱面评分失败: $e');
      if (isCurrent()) {
        _update(() => _chartRatingError = context.l10n.ratingFetchFailed);
      }
    } finally {
      if (isCurrent()) {
        _update(() => _chartRatingLoading = false);
      }
    }
  }

  String? _getChartRatingValidationMessage() {
    final userRecord = SongInfoService()
        .getUserBestRecord(_userData, widget.songId, _currentDiffIndex);

    if (userRecord == null) {
      return context.l10n.flowPlayThisChartAtLeastOnceBefore;
    }

    double achievement = 0.0;
    if (userRecord['achievements'] != null) {
      achievement = (userRecord['achievements'] as num).toDouble();
    }

    final maxAchievement = _isBuddyUtage ? 202.0 : 101.0;

    if (achievement <= 0 || achievement > maxAchievement) {
      return context.l10n.flowInvalidScorePleaseCheckIt;
    }

    int totalRating = _userTotalRating ?? 0;
    int theoreticalRating = _theoreticalRating ?? 0;

    if (totalRating <= 0 || theoreticalRating <= 0) {
      return context.l10n.flowInvalidScorePleaseCheckIt;
    }

    return null;
  }

  Future<void> _submitChartRating() async {
    if (_commentDataSource == null || _commentOriginalId == null) {
      AppToast.show(context.l10n.flowRefreshDataOnTheHomePageTo,
          tone: AppToastTone.warning);
      return;
    }

    final userRecord = SongInfoService()
        .getUserBestRecord(_userData, widget.songId, _currentDiffIndex);
    double achievementRate = 0.0;
    if (userRecord != null && userRecord['achievements'] != null) {
      achievementRate = (userRecord['achievements'] as num).toDouble();
    }

    int totalRating = _userTotalRating ?? 0;
    int theoreticalRating = _theoreticalRating ?? 1;

    if (theoreticalRating == 0) theoreticalRating = 1;

    try {
      final result = await SongInfoService.submitChartRating(
        songId: widget.songId,
        levelIndex: _currentDiffIndex,
        score: _selectedRating,
        achievementRate: achievementRate,
        totalRating: totalRating,
        theoreticalRating: theoreticalRating,
      );

      if (result['success'] == true) {
        AppToast.show(context.l10n.flowRatingSubmitted,
            tone: AppToastTone.success);
        _loadChartRating();
      } else {
        final err = result['appError'];
        AppToast.showError(
          err is AppError
              ? err
              : AppErrorMapper.fromMessage(
                  result['message']?.toString() ??
                      context.l10n.flowCouldNotSubmitRating,
                  stage: '提交谱面评分',
                  source: 'chiffonmai',
                ),
          stage: '提交谱面评分',
        );
      }
    } catch (e, stack) {
      debugPrint('提交谱面评分失败: $e');
      AppToast.showError(e, stack: stack, stage: '提交谱面评分');
    }
  }

  Future<void> _deleteChartRating() async {
    if (_commentDataSource == null || _commentOriginalId == null) {
      AppToast.show(context.l10n.flowRefreshDataOnTheHomePageTo,
          tone: AppToastTone.warning);
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        final brightness = Theme.of(ctx).brightness;
        return AppAlertDialog(
          title: Text(context.l10n.flowConfirmDeletion),
          content: Text(context.l10n.flowDeleteYourRating),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.l10n.featureCancel),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                try {
                  final result = await SongInfoService.deleteChartRating(
                    songId: widget.songId,
                    levelIndex: _currentDiffIndex,
                  );
                  if (result['success'] == true) {
                    AppToast.show(context.l10n.flowRatingDeleted,
                        tone: AppToastTone.success);
                    _loadChartRating();
                  } else {
                    final err = result['appError'];
                    AppToast.showError(
                      err is AppError
                          ? err
                          : AppErrorMapper.fromMessage(
                              result['message']?.toString() ??
                                  context.l10n.flowCouldNotDeleteRating,
                              stage: '删除谱面评分',
                              source: 'chiffonmai',
                            ),
                      stage: '删除谱面评分',
                    );
                  }
                } catch (e, stack) {
                  debugPrint('删除谱面评分失败: $e');
                  AppToast.showError(e, stack: stack, stage: '删除谱面评分');
                }
              },
              child: Text(context.l10n.flowDelete,
                  style: TextStyle(color: AppColors.errorRed(brightness))),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCommunitySourceSwitch(
      int selected, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SegmentedTabs(
        height: 38,
        items: const [
          SegmentedTabItem('ChiffonMai'),
          SegmentedTabItem('AWMC'),
        ],
        selectedIndex: selected.clamp(0, 1),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildChartRatingSection(Color accentColor) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final dark = brightness == Brightness.dark;
    final awmcChartKey =
        AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex);
    final showAwmc = _ratingSource == 1 && awmcChartKey != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 统一卡片头部：图标底块 + 标题/副标题 + 分布胶囊 & 刷新按钮
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(Icons.star_rounded, color: accentColor, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.flowChartRating,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (!showAwmc && _chartRatingError == null)
                      Text(
                        context.l10n.flowP0Ratings(_chartTotalVotes.toString()),
                        style: AppTheme.number(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (!showAwmc) ...[
                if (_chartRatingDistribution != null) ...[
                  PressScale(
                    scale: 0.94,
                    child: InkWell(
                      onTap: () => _showRatingDistributionDialog(accentColor),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bar_chart_rounded,
                                size: 14, color: accentColor),
                            const SizedBox(width: 4),
                            Text(
                              context.l10n.flowDistribution,
                              style: TextStyle(
                                fontSize: 12,
                                color: accentColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Tooltip(
                  message: context.l10n.flowRefreshRatings,
                  child: PressScale(
                    scale: 0.92,
                    child: InkWell(
                      onTap: _loadChartRating,
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (awmcChartKey != null)
            _buildCommunitySourceSwitch(
              _ratingSource,
              (v) => _update(() => _ratingSource = v),
            ),
          AnimatedSize(
            duration:
                AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
            curve: AppDesignTokens.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
              switchInCurve: AppDesignTokens.emphasizedCurve,
              switchOutCurve: Curves.easeIn,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  ...previousChildren,
                  if (currentChild != null) currentChild,
                ],
              ),
              child: showAwmc
                  ? KeyedSubtree(
                      key: ValueKey('rating-source-awmc-$awmcChartKey'),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: AwmcChartDetails(
                          key: ValueKey('awmc-rating-$awmcChartKey'),
                          chartKey: awmcChartKey,
                          section: AwmcChartDetailsSection.ratings,
                          embedded: true,
                        ),
                      ),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('rating-source-chiffon'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 12),
                          if (_chartRatingLoading)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: ExpressiveLoadingIndicator.contained(
                                    size: 48),
                              ),
                            )
                          else if (_chartRatingError != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppSurfaces.inset(context),
                                borderRadius: BorderRadius.circular(
                                    AppDesignTokens.radiusMedium),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _chartRatingError!,
                                      style: TextStyle(
                                          fontSize: 13,
                                          color: scheme.onSurfaceVariant),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: _loadChartRating,
                                    icon: const Icon(Icons.refresh_rounded,
                                        size: 16),
                                    label: Text(context.l10n.flowRetry),
                                  ),
                                ],
                              ),
                            )
                          else ...[
                            // 总评分概览凹槽（有分布数据时点击整块可查看分布）
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _chartRatingDistribution != null
                                  ? () =>
                                      _showRatingDistributionDialog(accentColor)
                                  : null,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: AppSurfaces.inset(context),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusMedium),
                                ),
                                child: Row(
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            _chartAverageScore != null
                                                ? _chartAverageScore!
                                                    .toStringAsFixed(2)
                                                : '-',
                                            style: AppTheme.number(
                                              fontSize: 34,
                                              fontWeight: FontWeight.w800,
                                              color: _chartAverageScore != null
                                                  ? _getRatingColor(
                                                      _chartAverageScore!)
                                                  : scheme.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '/ 5.0',
                                            style: AppTheme.number(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          if (_chartAverageScore != null)
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerRight,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: List.generate(
                                                  5,
                                                  (index) {
                                                    final fill =
                                                        _chartAverageScore! -
                                                            index;
                                                    final starColor =
                                                        _getRatingColor(
                                                            _chartAverageScore!);
                                                    if (fill >= 1) {
                                                      return Icon(
                                                          Icons.star_rounded,
                                                          color: starColor,
                                                          size: 20);
                                                    } else if (fill > 0) {
                                                      return Icon(
                                                          Icons
                                                              .star_half_rounded,
                                                          color: starColor,
                                                          size: 20);
                                                    } else {
                                                      return Icon(
                                                          Icons
                                                              .star_outline_rounded,
                                                          color: scheme
                                                              .onSurfaceVariant
                                                              .withValues(
                                                                  alpha: 0.35),
                                                          size: 20);
                                                    }
                                                  },
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 2),
                                          Text(
                                            context.l10n.flowP0Ratings(
                                                _chartTotalVotes.toString()),
                                            style: AppTheme.number(
                                              fontSize: 12,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // 我的最近评分卡片（由后端按账号读取）
                            if (_chartUserRatingData != null &&
                                _chartUserRatingData!['score'] != null) ...[
                              const SizedBox(height: 10),
                              Builder(builder: (context) {
                                final myScore =
                                    (_chartUserRatingData!['score'] as num)
                                        .toDouble();
                                final myColor = _getRatingColor(myScore);
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(
                                        alpha: dark ? 0.16 : 0.08),
                                    borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusMedium),
                                    border: Border.all(
                                        color: accentColor.withValues(
                                            alpha: 0.25)),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              context.l10n.flowMyRecentRatings,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: scheme.onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Row(
                                              children: [
                                                Text(
                                                  myScore.toStringAsFixed(1),
                                                  style: AppTheme.number(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.w800,
                                                    color: myColor,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: List.generate(
                                                    5,
                                                    (index) {
                                                      final fill =
                                                          myScore - index;
                                                      if (fill >= 1) {
                                                        return Icon(
                                                            Icons.star_rounded,
                                                            color: myColor,
                                                            size: 16);
                                                      } else if (fill > 0) {
                                                        return Icon(
                                                            Icons
                                                                .star_half_rounded,
                                                            color: myColor,
                                                            size: 16);
                                                      } else {
                                                        return Icon(
                                                            Icons
                                                                .star_outline_rounded,
                                                            color: scheme
                                                                .onSurfaceVariant
                                                                .withValues(
                                                                    alpha:
                                                                        0.35),
                                                            size: 16);
                                                      }
                                                    },
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_chartUserRatingData!['createdAt'] !=
                                          null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppSurfaces.card(context),
                                            borderRadius: BorderRadius.circular(
                                                AppDesignTokens.radiusPill),
                                          ),
                                          child: Text(
                                            _formatChartRatingTime(
                                                _chartUserRatingData![
                                                    'createdAt']),
                                            style: AppTheme.number(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            const SizedBox(height: 10),

                            // 用户评分区域
                            if (_commentDataSource != null) ...[
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppSurfaces.inset(context),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusMedium),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _chartUserScore != null
                                          ? context.l10n.flowMyRatingTapToEdit
                                          : context.l10n.flowRateThisChart,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _ChartRatingPicker(
                                      value: _selectedRating,
                                      accentColor: accentColor,
                                      onChanged: (v) =>
                                          _update(() => _selectedRating = v),
                                    ),
                                    const SizedBox(height: 10),
                                    Builder(
                                      builder: (context) {
                                        final validationMsg =
                                            _getChartRatingValidationMessage();
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (validationMsg != null)
                                              Container(
                                                margin: const EdgeInsets.only(
                                                    bottom: 10),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 8),
                                                decoration: BoxDecoration(
                                                  color: AppColors.errorRed(
                                                          brightness)
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          AppDesignTokens
                                                              .radiusSmall),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                        Icons
                                                            .warning_amber_rounded,
                                                        size: 16,
                                                        color:
                                                            AppColors.errorRed(
                                                                brightness)),
                                                    const SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(
                                                        validationMsg,
                                                        style: TextStyle(
                                                          fontSize: 12.5,
                                                          color: AppColors
                                                              .errorRed(
                                                                  brightness),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                if (_chartUserScore != null)
                                                  TextButton(
                                                    onPressed:
                                                        _deleteChartRating,
                                                    style: TextButton.styleFrom(
                                                      foregroundColor:
                                                          AppColors.errorRed(
                                                              brightness),
                                                    ),
                                                    child: Text(context
                                                        .l10n.flowDeleteRating),
                                                  ),
                                                const SizedBox(width: 8),
                                                SizedBox(
                                                  width: 104,
                                                  child: FilledButton(
                                                    onPressed: validationMsg ==
                                                            null
                                                        ? _submitChartRating
                                                        : null,
                                                    style:
                                                        FilledButton.styleFrom(
                                                      backgroundColor:
                                                          accentColor,
                                                      foregroundColor:
                                                          Colors.white,
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          vertical: 10),
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius: BorderRadius
                                                            .circular(
                                                                AppDesignTokens
                                                                    .radiusSmall),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      _chartUserScore != null
                                                          ? context
                                                              .l10n.flowUpdate
                                                          : context
                                                              .l10n.flowSubmit,
                                                      style: const TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.bold),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ] else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.warningOrange(brightness)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusSmall),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline_rounded,
                                        size: 16,
                                        color: AppColors.warningOrange(
                                            brightness)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        context.l10n
                                            .flowRefreshDataOnTheHomePageTo2,
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            color: scheme.onSurface),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 13, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  context.l10n
                                      .flowRatingsAreForReferencePleaseRateObjectively,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getRatingColor(double score) {
    final brightness = Theme.of(context).brightness;
    if (score >= 4.5) return AppColors.ratingColorOnSurface('SSS', brightness);
    if (score >= 3.5) return AppColors.ratingColorOnSurface('SS', brightness);
    if (score >= 2.5) return AppColors.ratingColorOnSurface('B', brightness);
    return AppColors.ratingColorOnSurface('A', brightness);
  }

  // 显示评分分布对话框
  void _showRatingDistributionDialog(Color accentColor) {
    final dist = _chartRatingDistribution;
    if (dist == null || _chartTotalVotes == 0) {
      AppToast.show(context.l10n.flowNoRatingsYet2,
          duration: const Duration(seconds: 1), tone: AppToastTone.warning);
      return;
    }

    // 评分等级从高到低（5.0 到 1.0）
    const scoreKeys = <String>[
      '5.0',
      '4.5',
      '4.0',
      '3.5',
      '3.0',
      '2.5',
      '2.0',
      '1.5',
      '1.0',
    ];

    // 找到最大样本数用于计算进度条长度
    int maxCount = 0;
    for (final key in scoreKeys) {
      final c = dist[key] ?? 0;
      if (c > maxCount) maxCount = c;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AppAlertDialog(
          title: Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: accentColor),
              const SizedBox(width: 8),
              Text(dialogContext.l10n.flowRatingDistribution),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 总评分人数与均分概览
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(dialogContext),
                      borderRadius: BorderRadius.circular(
                          AppDesignTokens.radiusSmall),
                    ),
                    child: Row(
                      children: [
                        Text(
                          dialogContext.l10n
                              .flowP0Ratings2((_chartTotalVotes).toString()),
                          style: AppTheme.number(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                        const Spacer(),
                        if (_chartAverageScore != null)
                          Text(
                            dialogContext.l10n.flowAverageP0(
                                _chartAverageScore!.toStringAsFixed(2)),
                            style: AppTheme.number(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _getRatingColor(_chartAverageScore!),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 横向进度条分布
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: scoreKeys.map((key) {
                          final count = dist[key] ?? 0;
                          final double percentage =
                              maxCount > 0 ? count / maxCount : 0.0;
                          final double ratingValue = double.parse(key);
                          final Color barColor = _getRatingColor(ratingValue);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 56,
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.star_rounded,
                                        color: barColor,
                                        size: 15,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        key,
                                        style: AppTheme.number(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SmoothLinearProgressIndicator(
                                    value: percentage > 0
                                        ? percentage.clamp(0.03, 1.0)
                                        : 0.0,
                                    minHeight: 14,
                                    color: barColor,
                                    backgroundColor:
                                        AppSurfaces.track(dialogContext),
                                    borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusPill),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 36,
                                  child: Text(
                                    '$count',
                                    style: AppTheme.number(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(dialogContext.l10n.featureClose,
                  style: TextStyle(color: accentColor)),
            ),
          ],
        );
      },
    );
  }

  // 格式化评分时间
  String _formatChartRatingTime(dynamic rawTime) {
    try {
      if (rawTime == null) return '';
      DateTime time;
      if (rawTime is String) {
        time = DateTime.parse(rawTime);
      } else if (rawTime is int) {
        // 可能是时间戳
        time = DateTime.fromMillisecondsSinceEpoch(rawTime);
      } else {
        return rawTime.toString();
      }
      DateTime now = DateTime.now();
      Duration diff = now.difference(time);

      if (diff.inMinutes < 1) return context.l10n.flowJustNow;
      if (diff.inMinutes < 60)
        return context.l10n.flowP0MinutesAgo2((diff.inMinutes).toString());
      if (diff.inHours < 24)
        return context.l10n.flowP0HoursAgo2((diff.inHours).toString());
      if (diff.inDays < 7)
        return context.l10n.flowP0DaysAgo2((diff.inDays).toString());
      return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  // ============== 评论相关方法 ==============

  // 加载评论列表
  Future<void> _loadComments({
    bool serverRefresh = false,
    CommentItem? published,
  }) async {
    if (!mounted) return;
    final generation = Zone.current[_songLoadZoneKey];
    if (generation != null && generation != _songGeneration) return;
    final request = ++_commentRequest;
    final songId = widget.songId;
    final levelIndex = _currentDiffIndex;
    bool isCurrent() =>
        mounted &&
        request == _commentRequest &&
        widget.songId == songId &&
        _currentDiffIndex == levelIndex;
    _update(() {
      _commentsLoading = published == null;
      if (published != null) {
        // 服务端已确认发布，先显示回执，避免等待读取列表和同步屏蔽名单。
        _comments = [
          published,
          ..._comments.where((c) => c.id != published.id),
        ];
        _commentPage = 0;
      }
    });

    try {
      final results = await Future.wait([
        SongInfoService.getCommentsForSong(songId,
            levelIndex: levelIndex,
            forceRefresh: true,
            serverRefresh: serverRefresh),
        CommentBlockStore.syncWithServer(),
      ]);
      final comments = results[0] as List<CommentItem>;
      if (!isCurrent()) return;
      // 读取失败可能返回空列表或旧缓存，保留已确认的评论及原列表。
      if (published != null && !comments.any((c) => c.id == published.id)) {
        return;
      }
      final blocked = results[1] as List<BlockedCommentUser>;
      final blockedKeys =
          blocked.map((e) => '${e.dataSource}:${e.originalId}').toSet();
      final visible = blockedKeys.isEmpty
          ? comments
          : comments
              .where((c) =>
                  !blockedKeys.contains('${c.dataSource}:${c.originalId}'))
              .toList();
      if (!mounted) return;
      _update(() {
        _comments = visible;
        _commentPage = 0;
        _commentsLoading = false;
      });
      debugPrint(
          'SongInfoPage: 评论加载完成，数量=${visible.length}，levelIndex=$_currentDiffIndex');
    } catch (e) {
      debugPrint('SongInfoPage: 评论加载失败: $e');
      if (!isCurrent()) return;
      _update(() {
        _commentsLoading = false;
      });
    }
  }

  // 提交评论（自动构建评论身份）
  Future<void> _submitComment() async {
    if (_commentSubmitting) return;
    _update(() => _commentSubmitting = true);

    final content = _commentInputController.text.trim();
    final songId = widget.songId;
    final levelIndex = _currentDiffIndex;
    DialogRoute<void>? sendingDialog;
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      if (content.isEmpty) {
        _update(() => _commentError = context.l10n.flowContentCannotBeEmpty);
        return;
      }
      if (content.length > 500) {
        _update(() =>
            _commentError = context.l10n.flowCommentsCannotExceed500Characters);
        return;
      }

      FocusManager.instance.primaryFocus?.unfocus();
      sendingDialog = _createCommentSendingDialog();
      // 先显示忙碌状态，再进行异步词句校验和身份查询，避免首轮校验时没有反馈。
      unawaited(navigator.push(sendingDialog));
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final validationError = await CommentTextValidator.validate(content);
      if (!mounted) return;
      if (validationError != null) {
        final l10n = context.l10n;
        _update(() => _commentError = validationError.isEmpty
            ? l10n.flowContentCannotBeEmpty
            : l10n.flowContentContainsDisallowedWordingEditItAnd);
        showBlockedContentToast(context, {l10n.flowComments: validationError});
        return;
      }

      // 如果尚未加载身份信息，自动从HomePage缓存构建
      if (_commentDataSource == null || _commentOriginalId == null) {
        final identity = await SongInfoService.getCommentIdentity();
        if (identity != null) {
          if (!mounted) return;
          _update(() {
            _commentDataSource = identity.dataSource;
            _commentOriginalId = identity.originalId;
            _commentNickname = identity.nickname;
          });
        } else {
          AppToast.show(context.l10n.flowRefreshDataOnTheHomePageTo,
              tone: AppToastTone.warning);
          return;
        }
      }

      if (_commentDataSource == null || _commentOriginalId == null) {
        AppToast.show(context.l10n.flowSetYourIdentityFirst,
            tone: AppToastTone.warning);
        return;
      }

      final result = await SongInfoService.createComment(
        songId: songId,
        levelIndex: levelIndex,
        dataSource: _commentDataSource!,
        originalId: _commentOriginalId!,
        nickname: _commentNickname,
        content: content,
      );
      if (!mounted) return;

      if (result['success'] == true) {
        if (widget.songId != songId || _currentDiffIndex != levelIndex) return;
        _commentInputController.clear();
        _update(() => _commentError = null);
        AppToast.show(context.l10n.flowCommentPosted,
            tone: AppToastTone.success);
        final created = result['comment'];
        unawaited(_loadComments(
          serverRefresh: true,
          published: created is CommentItem &&
                  created.id > 0 &&
                  created.songId == songId &&
                  created.levelIndex == levelIndex
              ? created
              : null,
        ));
      } else {
        final err = result['appError'];
        AppToast.showError(
          err is AppError
              ? err
              : AppErrorMapper.fromMessage(
                  result['message']?.toString() ??
                      context.l10n.flowCouldNotPostComment,
                  stage: '发表评论',
                  source: 'chiffonmai',
                ),
          stage: '发表评论',
        );
      }
    } catch (e, stack) {
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '发表评论');
      }
    } finally {
      // 只关闭本次发送框，避免其它路由被弹出；返回键也不能绕过发送锁。
      if (navigator.mounted && sendingDialog?.isActive == true) {
        if (sendingDialog!.isCurrent) {
          navigator.pop();
        } else {
          navigator.removeRoute(sendingDialog);
        }
      }
      if (mounted) _update(() => _commentSubmitting = false);
    }
  }

  DialogRoute<void> _createCommentSendingDialog() {
    return DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AppAlertDialog(
          constraints: BoxConstraints(maxWidth: 260),
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExpressiveLoadingIndicator(size: 20),
              SizedBox(width: 14),
              Flexible(child: Text(context.l10n.flowSending)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _commentAction(String label, VoidCallback onTap) {
    final color = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ),
    );
  }

  // 删除评论
  Future<void> _deleteComment(int commentId) async {
    if (_commentDataSource == null || _commentOriginalId == null) {
      AppToast.showError(
        AppError(
          code: 'AUTH-COMMENT-IDENTITY',
          userMessage: context.l10n.flowCannotDeleteIdentityInformationIsMissing,
          stage: '删除评论',
          retryable: false,
        ),
        stage: '删除评论',
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final brightness = Theme.of(ctx).brightness;
        return AppAlertDialog(
          title: Text(context.l10n.flowConfirmDeletion),
          content: Text(context.l10n.flowDeleteThisComment),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.featureCancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.flowDelete,
                  style: TextStyle(color: AppColors.errorRed(brightness))),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final result = await SongInfoService.deleteComment(
      commentId: commentId,
      songId: widget.songId,
      levelIndex: _currentDiffIndex,
      dataSource: _commentDataSource!,
      originalId: _commentOriginalId!,
    );

    if (!mounted) return;
    if (result['success'] == true) {
      AppToast.show(context.l10n.flowCommentDeleted,
          tone: AppToastTone.success);
      _loadComments();
    } else {
      final err = result['appError'];
      AppToast.showError(
        err is AppError
            ? err
            : AppErrorMapper.fromMessage(
                result['message']?.toString() ??
                    context.l10n.flowCouldNotDeleteComment,
                stage: '删除评论',
                source: 'chiffonmai',
              ),
        stage: '删除评论',
      );
    }
  }

  // 举报评论：选择原因后拼一封邮件，由维护者处理。
  Future<void> _reportComment(CommentItem comment) async {
    final l10n = context.l10n;
    final reasons = [
      l10n.commentReasonAd,
      l10n.commentReasonAbuse,
      l10n.commentReasonSpoiler,
      l10n.commentReasonOther,
    ];
    var selected = 0;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AppAlertDialog(
          title: Text(l10n.commentReportTitle),
          subtitle: l10n.commentReportHint,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < reasons.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                AppDialogOption(
                  title: reasons[i],
                  selected: selected == i,
                  trailing: selected == i
                      ? Icon(Icons.check_rounded,
                          color: Theme.of(ctx).colorScheme.primary)
                      : null,
                  onTap: () => setDialogState(() => selected = i),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(reasons[selected]),
              child: Text(l10n.commentReportSubmit),
            ),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;

    final reporterPlayerId =
        (_commentDataSource != null && _commentOriginalId != null)
            ? '$_commentDataSource:$_commentOriginalId'
            : null;
    final reportResult = await SongInfoService.reportComment(
      commentId: comment.id,
      reason: reason,
      reporterPlayerId: reporterPlayerId,
    );
    if (!mounted) return;
    if (reportResult['success'] == true) {
      AppToast.show(
        reportResult['alreadyReported'] == true
            ? l10n.commentReportAlreadySubmitted
            : l10n.commentReportSubmitted,
        tone: AppToastTone.success,
      );
      return;
    }

    final songTitle = _songData?['title']?.toString() ?? widget.songId;
    final isUtage =
        (_songData?['ds'] as List?)?.length == 2 && _isUtageSong;
    final diffLabel =
        ChartDifficulty.labelOf(_currentDiffIndex, isUtage: isUtage);
    final body = [
      '${l10n.commentReportTitle}：$reason',
      '',
      '歌曲：$songTitle',
      '难度：$diffLabel',
      '评论 ID：${comment.id}',
      '评论者：${comment.displayName}（${comment.dataSource}:${comment.originalId}）',
      '时间：${comment.createdAt ?? ''}',
      '',
      comment.content,
    ].join('\n');
    final uri = Uri(
      scheme: 'mailto',
      path: AppLinks.supportEmail,
      queryParameters: {
        'subject': '${l10n.commentReportTitle}：$songTitle',
        'body': body,
      },
    );
    if (await ExternalLaunchUtil.open(uri)) return;
    await Clipboard.setData(ClipboardData(text: body));
    if (!mounted) return;
    AppToast.show(l10n.commentReportCopied, tone: AppToastTone.success);
  }

  Future<void> _toggleBlockCommentAuthor(CommentItem comment) async {
    final l10n = context.l10n;
    final blocked =
        await CommentBlockStore.isBlocked(comment.dataSource, comment.originalId);
    if (!mounted) return;
    if (blocked) {
      await CommentBlockStore.unblock(comment.dataSource, comment.originalId);
      if (!mounted) return;
      AppToast.show(l10n.commentUnblockToast, tone: AppToastTone.success);
      _loadComments();
    } else {
      await CommentBlockStore.block(BlockedCommentUser(
        dataSource: comment.dataSource,
        originalId: comment.originalId,
        nickname: comment.nickname ?? '',
      ));
      if (!mounted) return;
      AppToast.show(l10n.commentBlockToast, tone: AppToastTone.success);
      _loadComments();
    }
  }

  // 格式化时间
  String _formatDateTime(String? createdAtStr) {
    if (createdAtStr == null || createdAtStr.isEmpty) return '';
    try {
      // 尝试解析多种可能的时间格式
      DateTime dt;
      if (createdAtStr.contains('T')) {
        dt = DateTime.parse(createdAtStr);
      } else {
        dt = DateTime.parse(createdAtStr.replaceAll(' ', 'T'));
      }
      // 转换为本地时间
      dt = dt.toLocal();
      return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return createdAtStr;
    }
  }

  // 检查是否为当前用户的评论
  bool _isOwnComment(CommentItem comment) {
    if (_commentDataSource == null || _commentOriginalId == null) return false;
    return comment.dataSource == _commentDataSource &&
        comment.originalId == _commentOriginalId;
  }

  // 获取当前页评论
  List<CommentItem> get _pageComments {
    final start = _commentPage * _commentsPerPage;
    final end = (start + _commentsPerPage).clamp(0, _comments.length);
    if (start >= _comments.length) return [];
    return _comments.sublist(start, end);
  }

  int get _totalPages => (_comments.length / _commentsPerPage).ceil();

  // 构建评论区域
  /// 评论换页：回到评论区开头，开头正好在顶部栏下面。
  void _changeCommentPage(int page) {
    _update(() => _commentPage = page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_songScrollController.hasClients) return;
      final box =
          _commentsSectionKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final top =
          MediaQuery.paddingOf(context).top + AppHeader.toolbarHeight + 8;
      final position = _songScrollController.position;
      final target = position.pixels + box.localToGlobal(Offset.zero).dy - top;
      _songScrollController.jumpTo(target.clamp(0.0, position.maxScrollExtent));
    });
  }

  Widget _buildCommentsSection() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final awmcChartKey =
        AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex);
    final showAwmc = _commentSource == 1 && awmcChartKey != null;

    return Container(
      key: _commentsSectionKey,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 统一卡片头部：图标底块 + 标题/数量 + 刷新按钮
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(Icons.forum_rounded,
                    color: scheme.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.flowComments,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (!showAwmc)
                      Text(
                        context.l10n.flowP0Comments(_comments.length.toString()),
                        style: AppTheme.number(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (!showAwmc)
                Tooltip(
                  message: context.l10n.flowRefreshComments,
                  child: PressScale(
                    scale: _commentRefreshCooldown ? 1.0 : 0.92,
                    child: InkWell(
                      onTap: _commentRefreshCooldown
                          ? null
                          : () {
                              _update(() {
                                _commentRefreshCooldown = true;
                              });
                              SongInfoService.clearAllCommentsCache();
                              _loadComments(serverRefresh: true);
                              AppToast.show(context.l10n.flowCommentsRefreshed,
                                  tone: AppToastTone.success);
                              Future.delayed(const Duration(seconds: 3), () {
                                if (mounted) {
                                  _update(() {
                                    _commentRefreshCooldown = false;
                                  });
                                }
                              });
                            },
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: _commentRefreshCooldown
                              ? scheme.onSurfaceVariant.withValues(alpha: 0.35)
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (awmcChartKey != null)
            _buildCommunitySourceSwitch(
              _commentSource,
              (v) => _update(() => _commentSource = v),
            ),
          AnimatedSize(
            duration:
                AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
            curve: AppDesignTokens.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
              switchInCurve: AppDesignTokens.emphasizedCurve,
              switchOutCurve: Curves.easeIn,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  ...previousChildren,
                  if (currentChild != null) currentChild,
                ],
              ),
              child: showAwmc
                  ? KeyedSubtree(
                      key: ValueKey('comments-source-awmc-$awmcChartKey'),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: AwmcChartDetails(
                          key: ValueKey('awmc-comments-$awmcChartKey'),
                          chartKey: awmcChartKey,
                          section: AwmcChartDetailsSection.comments,
                          embedded: true,
                        ),
                      ),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('comments-source-chiffon'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 12),
                          // 评论输入凹槽
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppSurfaces.inset(context),
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_commentDataSource != null) ...[
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.person_outline_rounded,
                                        size: 16,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      AppBadge(
                                        text: _commentDataSource!,
                                        background: scheme.primaryContainer,
                                        foreground: scheme.onPrimaryContainer,
                                        numeric: false,
                                        centered: true,
                                        fontSize: 10.5,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '$_commentOriginalId${_commentNickname != null ? ' ($_commentNickname)' : ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTheme.number(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ] else ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.warningOrange(brightness)
                                              .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusSmall),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.info_outline_rounded,
                                            size: 16,
                                            color: AppColors.warningOrange(
                                                brightness)),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            context.l10n
                                                .flowRefreshDataOnTheHomePageTo3,
                                            style: TextStyle(
                                                fontSize: 12.5,
                                                color: scheme.onSurface),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                TextField(
                                  controller: _commentInputController,
                                  maxLines: 3,
                                  maxLength: 500,
                                  decoration: InputDecoration(
                                    hintText:
                                        context.l10n.flowEnterYourComment,
                                    filled: true,
                                    fillColor: AppSurfaces.card(context),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusSmall),
                                      borderSide: BorderSide.none,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusSmall),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusSmall),
                                      borderSide: BorderSide(
                                          color: scheme.primary, width: 1.5),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    isDense: true,
                                    counterStyle: AppTheme.number(
                                        fontSize: 11,
                                        color: scheme.onSurfaceVariant),
                                  ),
                                  style: const TextStyle(fontSize: 14),
                                ),
                                if (_commentError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      _commentError!,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              AppColors.errorRed(brightness)),
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: _commentSubmitting
                                          ? null
                                          : _submitComment,
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                              AppDesignTokens.radiusSmall),
                                        ),
                                      ),
                                      icon: const Icon(Icons.send_rounded,
                                          size: 16),
                                      label: Text(
                                        context.l10n.flowPost,
                                        style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // 评论列表
                          if (_commentsLoading)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: ExpressiveLoadingIndicator.contained(
                                    size: 48),
                              ),
                            )
                          else if (_comments.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 28),
                              child: Column(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppSurfaces.inset(context),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 22,
                                        color: scheme.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    context.l10n.flowNoCommentsYetBeTheFirstTo,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: scheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            )
                          else ...[
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _pageComments.length,
                              separatorBuilder: (ctx, idx) => Divider(
                                color: AppSurfaces.hairline(context),
                                height: 1,
                              ),
                              itemBuilder: (ctx, idx) {
                                final comment = _pageComments[idx];
                                final isOwn = _isOwnComment(comment);
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CommunityAvatar(
                                          avatarId: comment.avatarId, size: 36),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Row(
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          comment.displayName,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 13.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: scheme
                                                                .onSurface,
                                                          ),
                                                        ),
                                                      ),
                                                      if (isOwn) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        AppBadge(
                                                          text: context
                                                              .l10n.flowMe,
                                                          background: scheme
                                                              .primaryContainer,
                                                          foreground: scheme
                                                              .onPrimaryContainer,
                                                          numeric: false,
                                                          centered: true,
                                                          fontSize: 10.5,
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _formatDateTime(
                                                      comment.createdAt),
                                                  style: AppTheme.number(
                                                    fontSize: 11,
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              comment.content,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: scheme.onSurface,
                                                height: 1.5,
                                              ),
                                            ),
                                            if (!isOwn &&
                                                comment.dataSource.isNotEmpty &&
                                                comment
                                                    .originalId.isNotEmpty) ...[
                                              const SizedBox(height: 6),
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Wrap(
                                                  spacing: 6,
                                                  children: [
                                                    _commentAction(
                                                        context
                                                            .l10n.commentReport,
                                                        () => _reportComment(
                                                            comment)),
                                                    _commentAction(
                                                        context
                                                            .l10n.commentBlock,
                                                        () =>
                                                            _toggleBlockCommentAuthor(
                                                                comment)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                            if (isOwn) ...[
                                              const SizedBox(height: 6),
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: InkWell(
                                                  onTap: () => _deleteComment(
                                                      comment.id),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 4),
                                                    child: Text(
                                                      context.l10n.flowDelete,
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .errorRed(
                                                                  brightness)),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            // 分页控制
                            if (_totalPages > 1)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppSurfaces.inset(context),
                                    borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusMedium),
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        tooltip: context.l10n.flowPrevious,
                                        onPressed: _commentPage > 0
                                            ? () => _changeCommentPage(
                                                _commentPage - 1)
                                            : null,
                                        icon: const Icon(
                                            Icons.chevron_left_rounded),
                                      ),
                                      Expanded(
                                        child: Text(
                                          '${_commentPage + 1} / $_totalPages',
                                          textAlign: TextAlign.center,
                                          style: AppTheme.number(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: context.l10n.flowNext,
                                        onPressed:
                                            _commentPage < _totalPages - 1
                                                ? () => _changeCommentPage(
                                                    _commentPage + 1)
                                                : null,
                                        icon: const Icon(
                                            Icons.chevron_right_rounded),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 13, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  context.l10n
                                      .flowCommentsAreForReferencePleaseBeRespectful,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 谱面评分打分组件：实时分值 + 0.5 步进微调 + 5 颗饱满整星点选 + 9 档离散滑块与刻度直达。
class _ChartRatingPicker extends StatelessWidget {
  final double value;
  final Color accentColor;
  final ValueChanged<double> onChanged;

  const _ChartRatingPicker({
    required this.value,
    required this.accentColor,
    required this.onChanged,
  });

  void _select(double next) {
    final snapped = ((next.clamp(1.0, 5.0)) * 2).round() / 2.0;
    if ((snapped - value).abs() < 0.01) return;
    HapticFeedback.selectionClick();
    onChanged(snapped);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = value.clamp(1.0, 5.0);
    final canDecrement = current > 1.0 + 0.01;
    final canIncrement = current < 5.0 - 0.01;

    Widget stepButton({
      required IconData icon,
      required bool enabled,
      required VoidCallback onTap,
      required String tooltip,
    }) =>
        Semantics(
          button: true,
          enabled: enabled,
          label: tooltip,
          child: PressScale(
            scale: enabled ? 0.92 : 1.0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? onTap : null,
              child: AnimatedOpacity(
                opacity: enabled ? 1.0 : 0.35,
                duration:
                    AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppSurfaces.card(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: Icon(icon, size: 20, color: scheme.onSurface),
                ),
              ),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 顶行：大号当前分值 + 0.5 步进微调按钮
        Row(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  current.toStringAsFixed(1),
                  style: AppTheme.number(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '/ 5.0',
                  style: AppTheme.number(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const Spacer(),
            stepButton(
              icon: Icons.remove_rounded,
              enabled: canDecrement,
              tooltip: '-0.5',
              onTap: () => _select(current - 0.5),
            ),
            const SizedBox(width: 8),
            stepButton(
              icon: Icons.add_rounded,
              enabled: canIncrement,
              tooltip: '+0.5',
              onTap: () => _select(current + 0.5),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // 中行：5 颗大热区整星点选（不再挤半星窄区）
        Row(
          children: [
            for (var star = 1; star <= 5; star++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: (current - star).abs() < 0.01,
                  label: '${star.toDouble().toStringAsFixed(1)} / 5',
                  child: PressScale(
                    scale: 0.88,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _select(star.toDouble()),
                      child: SizedBox(
                        height: 40,
                        child: Center(
                          child: Icon(
                            current >= star
                                ? Icons.star_rounded
                                : current >= star - 0.5
                                    ? Icons.star_half_rounded
                                    : Icons.star_outline_rounded,
                            size: 30,
                            color: current >= star - 0.5
                                ? accentColor
                                : scheme.onSurfaceVariant
                                    .withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        // 底行：9 档离散滑块（1.0–5.0 步长 0.5）+ 整数刻度直达
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: accentColor,
            inactiveTrackColor: AppSurfaces.track(context),
            thumbColor: accentColor,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          ),
          child: Slider(
            value: current,
            min: 1.0,
            max: 5.0,
            divisions: 8,
            label: current.toStringAsFixed(1),
            onChanged: _select,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var star = 1; star <= 5; star++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _select(star.toDouble()),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      star.toDouble().toStringAsFixed(1),
                      style: AppTheme.number(
                        fontSize: 11.5,
                        fontWeight: (current - star).abs() < 0.01
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: (current - star).abs() < 0.01
                            ? accentColor
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
