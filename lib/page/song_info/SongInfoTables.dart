part of 'SongInfoPage.dart';

/// SongInfoPage · 数据类板块：定数历史、成绩趋势、分布图、对照表、容错计算
///
/// 2026-11 从 SongInfoPage.dart 原样拆出（方法体未改，仅 setState → _update）。
extension _SongInfoTables on _SongInfoPageState {
  /// 成绩趋势（达成率 / DX 分曲线）板块。
  ///
  /// **它是一块独立于「玩家最佳成绩」的卡片**，排在后者下方 —— 以前这条曲线
  /// 是嵌在「玩家最佳成绩」容器内部的一段，看起来像是成绩卡的一部分，
  /// 而它其实是"这张谱面的历史成绩"，粒度是谱面而不是这一次成绩。
  ///
  /// 卡片自身不给内边距：没有历史时 [ChartHistorySection] 返回 `SizedBox.shrink()`，
  /// 外壳也必须跟着收缩成 0 高度，所以 padding 只能按**渲染形态**分三档给
  /// （空 / 基线文字 / 完整曲线），否则会在页面上凭空留一块空白。
  Widget _buildChartHistoryCard() {
    final songId = int.tryParse(widget.songId) ?? 0;
    // ⚠️ 卡片**不做外层 padding**：`ChartHistorySection` 在没有历史时返回
    // `SizedBox.shrink()`，外面再垫一个 SizedBox 就会在页面上留一块空白。
    // 「与上方成绩卡的空隙」由 section 自己的 `chartPadding.top` 提供
    // （只有真正画出曲线时才存在）。见那里的参数说明。
    return ChartHistorySection(
      songId: songId,
      levelIndex: _currentDiffIndex,
      maxDxScore: _calculateMaxDxScore(songId, _currentDiffIndex),
      // 手动录入时的达成率上限（普通曲 101%；宴会场子谱相加 → 202%）
      maxAchievement: _calculateMaxAchievement(),
      // 有曲线时的卡片样式（垫一层 surface 底 + 圆角）
      cardStyle: true,
      // 完全没有历史 → 整块高度 0，不占位、不留白
      emptyPadding: EdgeInsets.zero,
      // 只有基线且还没有变化 → 基本水平内边距
      textPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      // 有曲线 → 完整卡片内边距。
      // 卡片之间的间距由 build 里的 SizedBox 提供，这里只管卡片内部。
      chartPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    );
  }

  Widget _buildConstantHistory() {
    final colorScheme = Theme.of(context).colorScheme;
    final region = _constantHistoryRegion;
    final l = context.l10n;
    final headerRow = Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              l.flowConstantHistory,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l.flowExportAsImage,
          onPressed: _preparingHistoryExport ? null : _exportConstantHistory,
          icon: _preparingHistoryExport
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.image_outlined, size: 20),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 124,
          child: AnimatedChoiceBar<ChartConstantHistoryRegion>(
            compact: true,
            values: ChartConstantHistoryRegion.values,
            value: region,
            label: (value) => value == ChartConstantHistoryRegion.jp
                ? l.flowJapan
                : l.flowChina,
            onChanged: _switchConstantHistoryRegion,
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerRow,
        const SizedBox(height: 8),
        _buildDxHistoryTable(),
      ],
    );
  }

  Widget _buildDxHistoryTable() {
    final colorScheme = Theme.of(context).colorScheme;
    final region = _constantHistoryRegion;
    final entries = _buildActiveConstantHistory();
    if (entries.isEmpty) {
      final regionName = region == ChartConstantHistoryRegion.cn
          ? context.l10n.flowChina
          : context.l10n.flowJapan;
      final isLoadingCn =
          region == ChartConstantHistoryRegion.cn && _cnFallbackLoading;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isLoadingCn) ...[
            SmoothLinearProgressIndicator(
              minHeight: 4,
              color: colorScheme.primary,
              backgroundColor: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(2),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.songConstantHistoryLoadingRegion(regionName),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                context.l10n.songConstantHistoryEmptyRegion(regionName),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
    }

    final firstValueIndex =
        math.max(0, entries.indexWhere((entry) => entry.value != null));

    // 计算每个版本（除第一个外）相对前一个版本的定数变化方向：1=升 -1=降 0=不变 null=首个
    final directions = <int?>[];
    double? previous;
    for (final entry in entries) {
      final value = entry.value;
      directions.add(
          value == null || previous == null ? null : value.compareTo(previous));
      if (value != null) previous = value;
    }

    // 版本表头单元格（仅保留底部一条横线分隔）
    Widget headerCell(String text) {
      return Container(
        width: 84,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            style: AppTheme.number(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    // 定数单元格（带相对前一版本的变化箭头）
    Widget valueCell(String text, int? direction) {
      return Container(
        width: 84,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        alignment: Alignment.center,
        child: _valueWithDirection(text, direction),
      );
    }

    return _DxHistoryScrollView(
      key: ValueKey((
        region.name,
        _currentDiffIndex,
        entries.map((entry) => entry.version).join('|'),
        firstValueIndex,
      )),
      initialOffset: firstValueIndex * 84.0,
      contentWidth: entries.length * 84.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (int i = 0; i < entries.length; i++)
                headerCell(entries[i].label),
            ],
          ),
          Row(
            children: [
              for (int i = 0; i < entries.length; i++)
                valueCell(entries[i].value?.toStringAsFixed(1) ?? '',
                    directions[i]),
            ],
          ),
        ],
      ),
    );
  }

  // 构建星星等级最低DX分对照表
  Widget _buildStarScoreTable() {
    if (_songData == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final dark = brightness == Brightness.dark;
    final accentColor = _getAccentColor(_currentDiffIndex, brightness);

    final songIdInt = int.tryParse(widget.songId) ?? 0;
    final maxScore = _calculateMaxDxScore(songIdInt, _currentDiffIndex);

    // 星星等级对应的最低达成率（降序排列）
    const starLevels = <({num star, double rate})>[
      (star: 6, rate: 0.99),
      (star: 5.5, rate: 0.98),
      (star: 5, rate: 0.97),
      (star: 4, rate: 0.95),
      (star: 3, rate: 0.93),
      (star: 2, rate: 0.90),
      (star: 1, rate: 0.85),
    ];

    // 计算每个星星等级的最低DX分
    final List<Map<String, dynamic>> starScoreData = [
      for (final item in starLevels)
        {
          'star': item.star,
          'rate': item.rate,
          'minScore': (maxScore * item.rate).ceil(),
        },
    ];

    // 获取玩家最佳成绩并计算当前星级
    final userRecord = _getUserBestRecord();
    int? userScore;
    num? userStar;
    if (userRecord != null && userRecord['dxScore'] != null) {
      userScore = (userRecord['dxScore'] as num).toInt();
      for (final item in starScoreData) {
        if (userScore >= (item['minScore'] as int)) {
          userStar = item['star'] as num;
          break;
        }
      }

      // 找到合适的插入位置
      int insertIndex = 0;
      while (insertIndex < starScoreData.length &&
          userScore < (starScoreData[insertIndex]['minScore'] as int)) {
        insertIndex++;
      }

      final double userRate = maxScore > 0 ? userScore / maxScore : 0.0;
      starScoreData.insert(insertIndex, {
        'star': '玩家',
        'rate': userRate,
        'minScore': userScore,
        'isUserRecord': true,
      });
    }

    // 计算提升值
    int? userDelta;
    for (int i = starScoreData.length - 1; i > 0; i--) {
      final int currentScore = starScoreData[i]['minScore'] as int;
      final int nextScore = starScoreData[i - 1]['minScore'] as int;
      final int delta = nextScore - currentScore;
      starScoreData[i]['delta'] = delta;
      if (starScoreData[i]['isUserRecord'] == true) {
        userDelta = delta;
      }
    }

    Widget buildTrailing() {
      if (userScore == null) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (userStar != null) ...[
            StarBadge(stars: '✦$userStar', fontSize: 11),
            const SizedBox(width: 6),
          ],
          Text(
            '$userScore',
            style: AppTheme.number(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          if (userDelta != null && userDelta > 0) ...[
            const SizedBox(width: 6),
            _DeltaArrowBadge(delta: userDelta, highlighted: false),
          ],
        ],
      );
    }

    Widget buildRow(Map<String, dynamic> item) {
      final dynamic star = item['star'];
      final double rate = item['rate'] as double;
      final int minScore = item['minScore'] as int;
      final int? delta = item['delta'] as int?;
      final bool isUserRecord = item['isUserRecord'] == true;

      final rowContent = Row(
        children: [
          Expanded(
            flex: 5,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isUserRecord)
                    AppBadge(
                      text: context.l10n.flowPlayers,
                      background: scheme.primary,
                      foreground: scheme.onPrimary,
                      numeric: false,
                      centered: true,
                      fontSize: 11,
                    )
                  else
                    StarBadge(stars: '✦$star', fontSize: 11.5),
                  const SizedBox(width: 6),
                  Text(
                    '${(rate * 100).toStringAsFixed(1)}%',
                    style: AppTheme.number(
                      fontSize: isUserRecord ? 13 : 12.5,
                      fontWeight:
                          isUserRecord ? FontWeight.w700 : FontWeight.w500,
                      color: isUserRecord
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (delta != null) ...[
                    _DeltaArrowBadge(delta: delta, highlighted: isUserRecord),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    '$minScore',
                    style: AppTheme.number(
                      fontSize: 14,
                      fontWeight:
                          isUserRecord ? FontWeight.w800 : FontWeight.w600,
                      color: isUserRecord
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '-${maxScore - minScore}',
                style: AppTheme.number(
                  fontSize: 13,
                  fontWeight:
                      isUserRecord ? FontWeight.w700 : FontWeight.w500,
                  color: isUserRecord
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      );

      if (isUserRecord) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color:
                scheme.primaryContainer.withValues(alpha: dark ? 0.55 : 0.72),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
          ),
          child: rowContent,
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: rowContent,
      );
    }

    return _DataSectionCard(
      icon: Icons.auto_awesome_rounded,
      accentColor: accentColor,
      title: context.l10n.flowStarsDXScoreTable,
      subtitleWidget: (maxScore > 0 || userScore != null)
          ? Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (maxScore > 0)
                  Text(
                    'MAX $maxScore',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (maxScore > 0 && userScore != null)
                  Text(
                    '·',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (userScore != null) buildTrailing(),
              ],
            )
          : null,
      expanded: _starScoreTableExpanded,
      onToggle: () {
        _update(() {
          _starScoreTableExpanded = !_starScoreTableExpanded;
        });
      },
      body: Container(
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 表头
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      context.l10n.flowStars,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: Text(
                      context.l10n.flowDXScore2,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'MAX-',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppSurfaces.hairline(context)),
            for (int i = 0; i < starScoreData.length; i++) ...[
              if (i > 0 &&
                  starScoreData[i]['isUserRecord'] != true &&
                  starScoreData[i - 1]['isUserRecord'] != true)
                Divider(
                  height: 1,
                  indent: 12,
                  endIndent: 12,
                  color: AppSurfaces.hairline(context),
                ),
              buildRow(starScoreData[i]),
            ],
          ],
        ),
      ),
    );
  }

  // 构建达成率-得分对照表
  Widget _buildAchievementScoreTable() {
    if (_songData == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final dark = brightness == Brightness.dark;
    final accentColor = _getAccentColor(_currentDiffIndex, brightness);

    // 检查歌曲id是否为6位数
    final bool isSixDigitId = widget.songId.length == 6;

    final double difficulty =
        double.tryParse(_songData!['ds'][_currentDiffIndex].toString()) ?? 0.0;

    // 计算每个达成率对应的得分
    final List<Map<String, dynamic>> scoreData = [];
    for (final item in _displayedRatingSegments) {
      final double completion = item['completion'];
      final String rating = item['rating'];
      // 如果是6位数id的歌曲，得分设为0
      final int score =
          isSixDigitId ? 0 : _calculateSingleRating(difficulty, completion);
      scoreData
          .add({'completion': completion, 'rating': rating, 'score': score});
    }

    // 对于定数大于等于12.0的谱面，添加额外的达成率点（每个可达成的 score 都加边界）
    // 但6位数id的歌曲不添加额外达成率点
    if (difficulty >= 12.0 &&
        !isSixDigitId &&
        RatingSegmentPreferences.instance.isDetailed) {
      // 在 [lo, hi] 内二分找最小 c 使 _calculateSingleRating(difficulty, c) >= targetScore
      double binarySearchMinCompletion(double lo, double hi, int targetScore) {
        double mid = lo;
        int iters = 0;
        while (hi - lo > 0.0001 && iters < 100) {
          mid = (lo + hi) / 2;
          final int currentScore = _calculateSingleRating(difficulty, mid);
          if (currentScore < targetScore) {
            lo = mid;
          } else {
            hi = mid;
          }
          iters++;
        }
        return mid;
      }

      // 给定 c 找对应评级
      String lookupRating(double c) {
        for (final item in maimaiRatingMultiplier) {
          if (c >= item['completion']) {
            return item['rating'] as String;
          }
        }
        return '';
      }

      // 把每个区间内所有可达 score 的边界都加进 scoreData
      void addBoundariesInRange(double baseCompletion, double upperCompletion) {
        final int baseScore =
            _calculateSingleRating(difficulty, baseCompletion);
        final int upperScore =
            _calculateSingleRating(difficulty, upperCompletion);
        if (upperScore <= baseScore + 1) return; // 没有中间可达 score

        double lowerBound = baseCompletion;
        for (int target = baseScore + 1; target < upperScore; target++) {
          final mid =
              binarySearchMinCompletion(lowerBound, upperCompletion, target);
          if (_calculateSingleRating(difficulty, mid) < target) {
            // 该 score 在本区间不可达（安全兜底，正常不应发生）
            break;
          }
          scoreData.add({
            'completion': mid,
            'rating': lookupRating(mid),
            'score': target,
          });
          lowerBound = mid; // 下一个边界一定在 mid 之后
        }
      }

      // 1. 高达成率大区间（5 段）：和原代码范围一致
      const ranges = <List<double>>[
        [97.0, 98.0],
        [98.0, 98.9999],
        [99.0, 99.5],
        [99.5, 99.9999],
        [100.0, 100.4999],
      ];
      for (final range in ranges) {
        addBoundariesInRange(range[0], range[1]);
      }

      // 2. 跨倍率的 0.0001 窄段（原代码漏掉）
      //    这些段里两个端点的倍率不同，中间可能有不可达的 score 跳变
      const narrowRanges = <List<double>>[
        [96.9999, 97.0], // AAA 0.176 → S 0.200
        [98.9999, 99.0], // S+ 0.206 → SS 0.208
        [99.9999, 100.0], // SS+ 0.214 → SSS 0.216
        [100.4999, 100.5], // SSS 0.222 → SSS+ 0.224
      ];
      for (final range in narrowRanges) {
        addBoundariesInRange(range[0], range[1]);
      }

      // 按达成率降序排序
      scoreData.sort((a, b) =>
          (b['completion'] as double).compareTo(a['completion'] as double));
    }

    // 开启 AP 额外加分规则时，在对照表顶部补充 AP/AP+ 满 Rating 参考行
    if (RatingFormula.apBonusEnabled && !isSixDigitId && difficulty > 0) {
      scoreData.insert(0, {
        'completion': 100.5,
        'rating': 'SSS+ · AP/AP+',
        'score': RatingFormula.theoreticalChartRa(difficulty),
      });
    }

    // 获取玩家最佳成绩
    final userRecord = _getUserBestRecord();
    int? userScore;
    if (userRecord != null &&
        userRecord['achievements'] != null &&
        userRecord['ra'] != null) {
      final double userCompletion =
          (userRecord['achievements'] as num).toDouble();
      userScore = (userRecord['ra'] as num).toInt();

      // 按得分与达成率降序定位玩家行，同档位落在基准行下方，且不置顶到第 0 行
      int insertIndex = 0;
      while (insertIndex < scoreData.length) {
        final rowScore = scoreData[insertIndex]['score'] as int;
        final rowCompletion = scoreData[insertIndex]['completion'] as double;
        if (rowScore > userScore ||
            (rowScore == userScore && rowCompletion >= userCompletion)) {
          insertIndex++;
        } else {
          break;
        }
      }
      if (insertIndex == 0 && scoreData.isNotEmpty) {
        insertIndex = 1;
      }

      scoreData.insert(insertIndex, {
        'completion': userCompletion,
        'rating': '玩家',
        'score': userScore,
        'isUserRecord': true,
      });
    }

    // 计算得分提升值
    int? userDelta;
    for (int i = scoreData.length - 1; i > 0; i--) {
      final int currentScore = scoreData[i]['score'] as int;
      final int nextScore = scoreData[i - 1]['score'] as int;
      final int delta = nextScore - currentScore;
      scoreData[i]['delta'] = delta;
      if (scoreData[i]['isUserRecord'] == true) {
        userDelta = delta;
      }
    }

    Widget buildTrailing() {
      if (userScore == null) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$userScore',
            style: AppTheme.number(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          if (userDelta != null && userDelta > 0) ...[
            const SizedBox(width: 6),
            _DeltaArrowBadge(delta: userDelta, highlighted: false),
          ],
        ],
      );
    }

    Widget buildRow(Map<String, dynamic> item) {
      final String rating = item['rating'].toString();
      final double completion = item['completion'] as double;
      final int score = item['score'] as int;
      final int? delta = item['delta'] as int?;
      final bool isUserRecord = item['isUserRecord'] == true;

      final Widget badge;
      if (isUserRecord) {
        badge = AppBadge(
          text: context.l10n.flowPlayers,
          background: scheme.primary,
          foreground: scheme.onPrimary,
          numeric: false,
          centered: true,
          fontSize: 11,
        );
      } else if (rating == 'SSS+ · AP/AP+') {
        badge = const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RankBadge(rank: 'SSS+', fontSize: 11, uniformWidth: true),
            SizedBox(width: 4),
            ComboLabelBadge(raw: 'AP/AP+', fontSize: 10.5),
          ],
        );
      } else {
        badge = RankBadge(rank: rating, fontSize: 11, uniformWidth: true);
      }

      final rowContent = Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  badge,
                  const SizedBox(width: 8),
                  Text(
                    '${completion.toStringAsFixed(4)}%',
                    style: AppTheme.number(
                      fontSize: 13.5,
                      fontWeight:
                          isUserRecord ? FontWeight.w700 : FontWeight.w600,
                      color: isUserRecord
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (delta != null) ...[
                _DeltaArrowBadge(delta: delta, highlighted: isUserRecord),
                const SizedBox(width: 8),
              ],
              SizedBox(
                width: 38,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$score',
                    style: AppTheme.number(
                      fontSize: 14.5,
                      fontWeight:
                          isUserRecord ? FontWeight.w800 : FontWeight.w700,
                      color: isUserRecord
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );

      if (isUserRecord) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color:
                scheme.primaryContainer.withValues(alpha: dark ? 0.55 : 0.72),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
          ),
          child: rowContent,
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: rowContent,
      );
    }

    final showApNote =
        RatingFormula.apBonusEnabled && !isSixDigitId && difficulty > 0;

    final hasDifficulty = !isSixDigitId && difficulty > 0;
    return _DataSectionCard(
      icon: Icons.trending_up_rounded,
      accentColor: accentColor,
      title: context.l10n.flowAchievementScoreTable,
      subtitleWidget: (hasDifficulty || userScore != null)
          ? Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (hasDifficulty)
                  Text(
                    '${context.l10n.flowConstant} ${difficulty.toStringAsFixed(1)}',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (hasDifficulty && userScore != null)
                  Text(
                    '·',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (userScore != null) buildTrailing(),
              ],
            )
          : null,
      expanded: _achievementScoreTableExpanded,
      onToggle: () {
        _update(() {
          _achievementScoreTableExpanded = !_achievementScoreTableExpanded;
        });
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showApNote) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: scheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.l10n.ratingApBonusTableNote,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 表头
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.flowAchievement2,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        context.l10n.flowScore,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppSurfaces.hairline(context)),
                for (int i = 0; i < scoreData.length; i++) ...[
                  if (i > 0 &&
                      scoreData[i]['isUserRecord'] != true &&
                      scoreData[i - 1]['isUserRecord'] != true)
                    Divider(
                      height: 1,
                      indent: 12,
                      endIndent: 12,
                      color: AppSurfaces.hairline(context),
                    ),
                  buildRow(scoreData[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 构建容错计算区域
  Widget _buildToleranceCalculation() {
    if (_songData == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final dark = brightness == Brightness.dark;
    final accentColor = _getAccentColor(_currentDiffIndex, brightness);
    final currentChart = _songData!['charts'][_currentDiffIndex];
    // 优先使用 Maidata 解析的物量统计
    final List<int> noteCounts = _getNoteCounts(currentChart);

    // 计算总音符权重
    final int totalTap = noteCounts[0];
    final int totalHold = noteCounts[1];
    final int totalSlide = noteCounts[2];
    final int totalTouch = noteCounts[3];
    final int totalBreak = noteCounts[4];

    final int totalWeight = totalTap * _tapWeight +
        totalHold * _holdWeight +
        totalSlide * _slideWeight +
        totalTouch * _touchWeight +
        totalBreak * _breakWeight;

    final availableTypes = <String>[
      for (final t in _noteTypes)
        if (!(t == 'TOUCH' && totalTouch == 0)) t,
    ];
    final activeType =
        availableTypes.contains(_selectedNoteType) ? _selectedNoteType : 'TAP';
    final selectedIndex = availableTypes.indexOf(activeType).clamp(0, availableTypes.length - 1);

    final noteCountMap = <String, int>{
      'TAP': totalTap,
      'HOLD': totalHold,
      'SLIDE': totalSlide,
      'TOUCH': totalTouch,
      'BREAK': totalBreak,
    };
    final noteWeightMap = <String, int>{
      'TAP': _tapWeight,
      'HOLD': _holdWeight,
      'SLIDE': _slideWeight,
      'TOUCH': _touchWeight,
      'BREAK': _breakWeight,
    };
    final noteColorMap = <String, Color>{
      'TAP': AppColors.noteDistribution[0],
      'HOLD': AppColors.noteDistribution[1],
      'SLIDE': AppColors.noteDistribution[2],
      'BREAK': AppColors.noteDistribution[3],
      'TOUCH': AppColors.noteDistribution[4],
    };

    final int noteCount = noteCountMap[activeType] ?? 0;
    final int noteWeight = noteWeightMap[activeType] ?? 0;
    final Color activeNoteColor = noteColorMap[activeType] ?? scheme.primary;

    final double weightRatio =
        totalWeight > 0 ? (noteCount * noteWeight) / totalWeight : 0;

    // 计算判定损失（参考 AchievementRateCalculatorPage）
    final double greatLoss =
        totalWeight > 0 ? (0.20 * 100.00 * noteWeight / totalWeight) : 0;
    final double goodLoss =
        totalWeight > 0 ? (0.50 * 100.00 * noteWeight / totalWeight) : 0;
    final double missLoss =
        totalWeight > 0 ? (1.00 * 100.00 * noteWeight / totalWeight) : 0;

    // BREAK 音符特殊判定损失
    // 50 落：基础部分权重相同，额外部分损失 0.25 (1.0 - 0.75)
    final double break50Loss = noteCount > 0 ? 0.25 / noteCount : 0;
    // 100 落：基础部分权重相同，额外部分损失 0.50 (1.0 - 0.50)
    final double break100Loss = noteCount > 0 ? 0.5 / noteCount : 0;
    final double break80Loss = totalWeight > 0
        ? (0.20 * 100.00 * noteWeight / totalWeight)
        : 0;
    final double break60Loss = totalWeight > 0
        ? (0.40 * 100.00 * noteWeight / totalWeight)
        : 0;
    final double break50gLoss = totalWeight > 0
        ? (0.50 * 100.00 * noteWeight / totalWeight)
        : 0;
    final double breakGoLoss = totalWeight > 0
        ? (0.60 * 100.00 * noteWeight / totalWeight)
        : 0;

    // 计算容错数量
    final int tolerance05Miss = missLoss > 0 ? (0.5 / missLoss).floor() : 0;
    final int tolerance10Miss = missLoss > 0 ? (1.0 / missLoss).floor() : 0;

    // BREAK 音符容错数量
    final int tolerance05Break80 =
        break80Loss > 0 ? (0.5 / break80Loss).floor() : 0;
    final int tolerance05Break60 =
        break60Loss > 0 ? (0.5 / break60Loss).floor() : 0;
    final int tolerance05Break50g =
        break50gLoss > 0 ? (0.5 / break50gLoss).floor() : 0;
    final int tolerance05BreakGo =
        breakGoLoss > 0 ? (0.5 / breakGoLoss).floor() : 0;
    final int tolerance10Break80 =
        break80Loss > 0 ? (1.0 / break80Loss).floor() : 0;
    final int tolerance10Break60 =
        break60Loss > 0 ? (1.0 / break60Loss).floor() : 0;
    final int tolerance10Break50g =
        break50gLoss > 0 ? (1.0 / break50gLoss).floor() : 0;
    final int tolerance10BreakGo =
        breakGoLoss > 0 ? (1.0 / breakGoLoss).floor() : 0;

    // 自定义 BREAK 输入相关的调整计算（用于非 BREAK 音符）
    // 注意：BREAK 判定损失必须使用 BREAK 权重（_breakWeight=5），而非当前选中音符的权重
    double breakInputLoss = 0;
    if (totalBreak > 0) {
      breakInputLoss =
          (_break50Count * 0.25 + _break100Count * 0.50) / totalBreak;
    }
    if (totalWeight > 0) {
      breakInputLoss +=
          _break80Count * (0.20 * 100.00 * _breakWeight / totalWeight) +
              _break60Count * (0.40 * 100.00 * _breakWeight / totalWeight) +
              _break50gCount * (0.50 * 100.00 * _breakWeight / totalWeight) +
              _breakGoodCount * (0.60 * 100.00 * _breakWeight / totalWeight) +
              _breakMissCount * (1.00 * 100.00 * _breakWeight / totalWeight);
    }

    // 调整后的容错数量（扣除自定义 BREAK 损失后）
    final double remainingBudget05 = (0.5 - breakInputLoss).clamp(0, 0.5);
    final double remainingBudget10 = (1.0 - breakInputLoss).clamp(0, 1.0);
    final double remainingBudget15 = (1.5 - breakInputLoss).clamp(0, 1.5);
    final double remainingBudget20 = (2.0 - breakInputLoss).clamp(0, 2.0);

    final int adjustedTolerance05Great =
        (greatLoss > 0 && remainingBudget05 > 0)
            ? (remainingBudget05 / greatLoss).floor()
            : 0;
    final int adjustedTolerance05Good = (goodLoss > 0 && remainingBudget05 > 0)
        ? (remainingBudget05 / goodLoss).floor()
        : 0;
    final int adjustedTolerance05Miss = (missLoss > 0 && remainingBudget05 > 0)
        ? (remainingBudget05 / missLoss).floor()
        : 0;
    final int adjustedTolerance10Great =
        (greatLoss > 0 && remainingBudget10 > 0)
            ? (remainingBudget10 / greatLoss).floor()
            : 0;
    final int adjustedTolerance10Good = (goodLoss > 0 && remainingBudget10 > 0)
        ? (remainingBudget10 / goodLoss).floor()
        : 0;
    final int adjustedTolerance10Miss = (missLoss > 0 && remainingBudget10 > 0)
        ? (remainingBudget10 / missLoss).floor()
        : 0;
    final int adjustedTolerance15Great =
        (greatLoss > 0 && remainingBudget15 > 0)
            ? (remainingBudget15 / greatLoss).floor()
            : 0;
    final int adjustedTolerance15Good = (goodLoss > 0 && remainingBudget15 > 0)
        ? (remainingBudget15 / goodLoss).floor()
        : 0;
    final int adjustedTolerance15Miss = (missLoss > 0 && remainingBudget15 > 0)
        ? (remainingBudget15 / missLoss).floor()
        : 0;
    final int adjustedTolerance20Great =
        (greatLoss > 0 && remainingBudget20 > 0)
            ? (remainingBudget20 / greatLoss).floor()
            : 0;
    final int adjustedTolerance20Good = (goodLoss > 0 && remainingBudget20 > 0)
        ? (remainingBudget20 / goodLoss).floor()
        : 0;
    final int adjustedTolerance20Miss = (missLoss > 0 && remainingBudget20 > 0)
        ? (remainingBudget20 / missLoss).floor()
        : 0;

    // 校验输入提示
    String? breakInputError;
    final int totalInputCount = _break50Count +
        _break100Count +
        _break80Count +
        _break60Count +
        _break50gCount +
        _breakGoodCount +
        _breakMissCount;
    if (_break50Count < 0 ||
        _break100Count < 0 ||
        _break80Count < 0 ||
        _break60Count < 0 ||
        _break50gCount < 0 ||
        _breakGoodCount < 0 ||
        _breakMissCount < 0) {
      breakInputError = context.l10n.flowCountCannotBeNegative;
    } else if (totalInputCount > totalBreak) {
      breakInputError = context.l10n.flowPlayedCountP0CannotExceedTheTotal(
          totalInputCount.toString(), totalBreak.toString());
    } else if (breakInputLoss >= 2.0) {
      breakInputError = context.l10n.flowBREAKLossIsP0BeyondTheSS(
          breakInputLoss.toStringAsFixed(2));
    }

    final bool hasBreakPenalty = _break50Count > 0 ||
        _break100Count > 0 ||
        _break80Count > 0 ||
        _break60Count > 0 ||
        _break50gCount > 0 ||
        _breakGoodCount > 0 ||
        _breakMissCount > 0;

    Widget lossMetricTile({
      required String label,
      required String value,
      required Color dotColor,
    }) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: AppTheme.number(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

    Widget matrixHeaderCol(String label, Color dotColor) => Expanded(
          flex: 2,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: AppTheme.number(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );

    Widget matrixRow(String rank, int greatVal, int goodVal, int missVal) {
      Widget cell(int count) => Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.l10n.flowP0(count.toString()),
                textAlign: TextAlign.center,
                style: AppTheme.number(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: hasBreakPenalty && count == 0
                      ? AppColors.errorRed(brightness)
                      : scheme.onSurface,
                ),
              ),
            ),
          );

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerLeft,
                child: RankBadge(
                  rank: rank,
                  fontSize: 11.5,
                  uniformWidth: true,
                ),
              ),
            ),
            cell(greatVal),
            cell(goodVal),
            cell(missVal),
          ],
        ),
      );
    }

    Widget breakField({
      required TextEditingController controller,
      required String label,
      required int count,
      required ValueChanged<int> onParsed,
    }) =>
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTheme.number(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
            decoration: InputDecoration(
              labelText: label,
              hintText: '0',
              isDense: true,
              fillColor: AppSurfaces.card(context),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              errorText: (count < 0 || totalInputCount > totalBreak)
                  ? context.l10n.flowInvalid
                  : null,
            ).insetLabel(context),
            onChanged: (value) {
              _update(() {
                onParsed(int.tryParse(value) ?? 0);
              });
            },
          ),
        );

    Widget budgetTile(String label, double budget) {
      final depleted = budget <= 0;
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppSurfaces.card(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${budget.toStringAsFixed(4)}%',
                style: AppTheme.number(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: depleted
                      ? AppColors.errorRed(brightness)
                      : AppColors.successGreen(brightness),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget breakToleranceCard({
      required String rank,
      required List<(String label, int count)> rows,
    }) =>
        Container(
          decoration: BoxDecoration(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  RankBadge(rank: rank, fontSize: 11.5, uniformWidth: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rank == 'SSS+' ? '-0.5000%' : '-1.0000%',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (int i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppSurfaces.card(context),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusSmall),
                        ),
                        child: Column(
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                rows[i].$1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.l10n.flowP0(rows[i].$2.toString()),
                                style: AppTheme.number(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (int i = 3; i < 5; i++) ...[
                    if (i > 3) const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppSurfaces.card(context),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusSmall),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  rows[i].$1,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              context.l10n.flowP0(rows[i].$2.toString()),
                              style: AppTheme.number(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );

    void clearBreakInputs() {
      _break50Controller.clear();
      _break100Controller.clear();
      _break80Controller.clear();
      _break60Controller.clear();
      _break50gController.clear();
      _breakGoodController.clear();
      _breakMissController.clear();
      _update(() {
        _break50Count = 0;
        _break100Count = 0;
        _break80Count = 0;
        _break60Count = 0;
        _break50gCount = 0;
        _breakGoodCount = 0;
        _breakMissCount = 0;
      });
    }

    return _DataSectionCard(
      icon: Icons.shield_outlined,
      accentColor: accentColor,
      title: context.l10n.flowJudgmentAllowance,
      subtitle: '$activeType · ${(weightRatio * 100).toStringAsFixed(1)}%',
      expanded: _toleranceCalculationExpanded,
      onToggle: () {
        _update(() {
          _toleranceCalculationExpanded = !_toleranceCalculationExpanded;
        });
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ① 音符类型分段切换器
          SegmentedTabs(
            height: 50,
            items: [
              for (final type in availableTypes)
                SegmentedTabItem(type, caption: '${noteCountMap[type] ?? 0}'),
            ],
            selectedIndex: selectedIndex,
            onChanged: (idx) {
              _update(() {
                _selectedNoteType = availableTypes[idx];
              });
            },
          ),
          const SizedBox(height: 10),
          // ② 音符权重概览条
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: activeNoteColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${context.l10n.flowNoteType} $activeType',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${context.l10n.flowShareOfTotalWeight} ',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -1),
                      child: Text(
                        '${(weightRatio * 100).toStringAsFixed(2)}%',
                        style: AppTheme.number(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // ③ 单个判定损失 + 容错矩阵
          if (activeType != 'BREAK') ...[
            Row(
              children: [
                lossMetricTile(
                  label: context.l10n.flowGREATLoss,
                  value: '${greatLoss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeGreat,
                ),
                const SizedBox(width: 8),
                lossMetricTile(
                  label: context.l10n.flowGOODLoss,
                  value: '${goodLoss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeGood,
                ),
                const SizedBox(width: 8),
                lossMetricTile(
                  label: context.l10n.flowMISSLoss,
                  value: '${missLoss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeMiss,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Row(
                      children: [
                        const Expanded(flex: 3, child: SizedBox.shrink()),
                        matrixHeaderCol('GREAT', AppColors.judgeGreat),
                        matrixHeaderCol('GOOD', AppColors.judgeGood),
                        matrixHeaderCol('MISS', AppColors.judgeMiss),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: AppSurfaces.hairline(context)),
                  matrixRow(
                    'SSS+',
                    adjustedTolerance05Great,
                    adjustedTolerance05Good,
                    adjustedTolerance05Miss,
                  ),
                  Divider(
                    height: 1,
                    indent: 12,
                    endIndent: 12,
                    color: AppSurfaces.hairline(context),
                  ),
                  matrixRow(
                    'SSS',
                    adjustedTolerance10Great,
                    adjustedTolerance10Good,
                    adjustedTolerance10Miss,
                  ),
                  Divider(
                    height: 1,
                    indent: 12,
                    endIndent: 12,
                    color: AppSurfaces.hairline(context),
                  ),
                  matrixRow(
                    'SS+',
                    adjustedTolerance15Great,
                    adjustedTolerance15Good,
                    adjustedTolerance15Miss,
                  ),
                  Divider(
                    height: 1,
                    indent: 12,
                    endIndent: 12,
                    color: AppSurfaces.hairline(context),
                  ),
                  matrixRow(
                    'SS',
                    adjustedTolerance20Great,
                    adjustedTolerance20Good,
                    adjustedTolerance20Miss,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // ④ 已打出的 BREAK 损失凹槽面板
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: AppColors.warningOrange(brightness),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          context.l10n.flowBREAKLossSoFar,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      if (totalInputCount > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: (breakInputLoss >= 2.0
                                    ? AppColors.errorRed(brightness)
                                    : AppColors.warningOrange(brightness))
                                .withValues(alpha: dark ? 0.22 : 0.14),
                            borderRadius:
                                BorderRadius.circular(AppDesignTokens.radiusPill),
                          ),
                          child: Text(
                            '-${breakInputLoss.toStringAsFixed(4)}%',
                            style: AppTheme.number(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: breakInputLoss >= 2.0
                                  ? AppColors.errorRed(brightness)
                                  : AppColors.warningOrange(brightness),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Semantics(
                          button: true,
                          label: context.l10n.flowClear,
                          child: InkWell(
                            onTap: clearBreakInputs,
                            borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusPill),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppSurfaces.card(context),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.refresh_rounded,
                                size: 15,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      breakField(
                        controller: _break50Controller,
                        label: context.l10n.flow50PointLosses,
                        count: _break50Count,
                        onParsed: (v) => _break50Count = v,
                      ),
                      const SizedBox(width: 8),
                      breakField(
                        controller: _break100Controller,
                        label: context.l10n.flow100PointLosses,
                        count: _break100Count,
                        onParsed: (v) => _break100Count = v,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      breakField(
                        controller: _break80Controller,
                        label: context.l10n.flow80GREATCount,
                        count: _break80Count,
                        onParsed: (v) => _break80Count = v,
                      ),
                      const SizedBox(width: 8),
                      breakField(
                        controller: _break60Controller,
                        label: context.l10n.flow60GREATCount,
                        count: _break60Count,
                        onParsed: (v) => _break60Count = v,
                      ),
                      const SizedBox(width: 8),
                      breakField(
                        controller: _break50gController,
                        label: context.l10n.flow50GREATCount,
                        count: _break50gCount,
                        onParsed: (v) => _break50gCount = v,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      breakField(
                        controller: _breakGoodController,
                        label: context.l10n.flowGOODCount,
                        count: _breakGoodCount,
                        onParsed: (v) => _breakGoodCount = v,
                      ),
                      const SizedBox(width: 8),
                      breakField(
                        controller: _breakMissController,
                        label: context.l10n.flowMISSCount,
                        count: _breakMissCount,
                        onParsed: (v) => _breakMissCount = v,
                      ),
                    ],
                  ),
                  if (breakInputError != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.errorRed(brightness)
                            .withValues(alpha: 0.12),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: AppColors.errorRed(brightness),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              breakInputError,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.errorRed(brightness),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (hasBreakPenalty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        budgetTile(
                          context.l10n.flowRemainingBudgetSSS,
                          remainingBudget05,
                        ),
                        const SizedBox(width: 8),
                        budgetTile(
                          context.l10n.flowRemainingBudgetSSS2,
                          remainingBudget10,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        budgetTile(
                          context.l10n.flowRemainingBudgetSS,
                          remainingBudget15,
                        ),
                        const SizedBox(width: 8),
                        budgetTile(
                          context.l10n.flowRemainingBudgetSS2,
                          remainingBudget20,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            // BREAK 音符：三行判定损失卡 + -0.5% / -1.0% 容错卡
            Row(
              children: [
                lossMetricTile(
                  label: context.l10n.flow50PointLoss,
                  value: '${break50Loss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgePerfect,
                ),
                const SizedBox(width: 8),
                lossMetricTile(
                  label: context.l10n.flow100PointLoss,
                  value: '${break100Loss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgePerfect,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                lossMetricTile(
                  label: context.l10n.flow80GREATLoss,
                  value: '${break80Loss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeGreat,
                ),
                const SizedBox(width: 8),
                lossMetricTile(
                  label: context.l10n.flow60GREATLoss,
                  value: '${break60Loss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeGreat,
                ),
                const SizedBox(width: 8),
                lossMetricTile(
                  label: context.l10n.flow50GREATLoss,
                  value: '${break50gLoss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeGreat,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                lossMetricTile(
                  label: context.l10n.flowGOODLoss,
                  value: '${breakGoLoss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeGood,
                ),
                const SizedBox(width: 8),
                lossMetricTile(
                  label: context.l10n.flowMISSLoss,
                  value: '${missLoss.toStringAsFixed(4)}%',
                  dotColor: AppColors.judgeMiss,
                ),
              ],
            ),
            const SizedBox(height: 10),
            breakToleranceCard(
              rank: 'SSS+',
              rows: [
                (context.l10n.flow0580GREATAllowance, tolerance05Break80),
                (context.l10n.flow0560GREATAllowance, tolerance05Break60),
                (context.l10n.flow0550GREATAllowance, tolerance05Break50g),
                ('${context.l10n.flow05Allowance} GOOD', tolerance05BreakGo),
                ('${context.l10n.flow05Allowance} MISS', tolerance05Miss),
              ],
            ),
            const SizedBox(height: 10),
            breakToleranceCard(
              rank: 'SSS',
              rows: [
                (context.l10n.flow180GREATAllowance, tolerance10Break80),
                (context.l10n.flow160GREATAllowance, tolerance10Break60),
                (context.l10n.flow150GREATAllowance, tolerance10Break50g),
                ('${context.l10n.flow1Allowance} GOOD', tolerance10BreakGo),
                ('${context.l10n.flow1Allowance} MISS', tolerance10Miss),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _rankBarColor(String label, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (label) {
      case 'SSS+':
        return AppColors.rankDistribution(0, brightness);
      case 'SSS':
        return AppColors.rankDistribution(1, brightness);
      case 'SS+':
        return AppColors.rankDistribution(2, brightness);
      case 'SS':
        return AppColors.rankDistribution(3, brightness);
      case 'S+':
      case 'S':
        return dark ? const Color(0xFFE08A4E) : const Color(0xFFD97B3E);
      case 'AAA':
      case 'AA':
      case 'A':
        return dark ? const Color(0xFFE07070) : const Color(0xFFD65A5A);
      default:
        return AppColors.rankDistribution(4, brightness);
    }
  }

  Color _comboBarColor(int index, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (index) {
      case 4: // AP+
        return dark ? const Color(0xFFF5C542) : const Color(0xFFE8B400);
      case 3: // AP
        return dark ? const Color(0xFFE69D53) : const Color(0xFFF2994A);
      case 2: // FC+
        return dark ? const Color(0xFF5FC482) : const Color(0xFF2F8F55);
      case 1: // FC
        return dark ? const Color(0xFF428E5C) : const Color(0xFF66BB6A);
      default: // 无
        return AppColors.rankDistribution(4, brightness);
    }
  }

  // 构建评级分布
  Widget _buildRatingDistribution(dynamic currentDiffData) {
    if (currentDiffData == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final accentColor = _getAccentColor(_currentDiffIndex, brightness);

    final List<num> rawDist = currentDiffData is DiffData
        ? currentDiffData.dist
        : (currentDiffData['dist'] as List).cast<num>();
    if (rawDist.isEmpty) return const SizedBox.shrink();

    const ratingLabels = <String>[
      'D',
      'C',
      'B',
      'BB',
      'BBB',
      'A',
      'AA',
      'AAA',
      'S',
      'S+',
      'SS',
      'SS+',
      'SSS',
      'SSS+',
    ];

    final List<num> dist = List<num>.from(rawDist);
    if (dist.length > ratingLabels.length) {
      dist.removeRange(ratingLabels.length, dist.length);
    } else {
      while (dist.length < ratingLabels.length) {
        dist.add(0);
      }
    }

    final num total = dist.fold<num>(0, (a, b) => a + b);
    final userRecord = _getUserBestRecord();
    final userAch = (userRecord?['achievements'] as num?)?.toDouble();
    final String? userRank = userAch != null ? _rankLabelFor(userAch) : null;

    final int restCount = [
      for (int i = 0; i <= 9; i++) dist[i].toInt(),
    ].fold<int>(0, (a, b) => a + b);

    String pctText(num count) =>
        total > 0 ? '${((count / total) * 100).toStringAsFixed(1)}%' : '0.0%';

    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StackedBar(
          height: 10,
          segments: [
            (
              count: dist[13].toInt(),
              color: AppColors.rankDistribution(0, brightness),
            ),
            (
              count: dist[12].toInt(),
              color: AppColors.rankDistribution(1, brightness),
            ),
            (
              count: dist[11].toInt(),
              color: AppColors.rankDistribution(2, brightness),
            ),
            (
              count: dist[10].toInt(),
              color: AppColors.rankDistribution(3, brightness),
            ),
            (
              count: restCount,
              color: AppColors.rankDistribution(4, brightness),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DistributionLegendDot(
                  color: AppColors.rankDistribution(0, brightness),
                  label: 'SSS+',
                  percent: pctText(dist[13]),
                ),
                const SizedBox(width: 12),
                _DistributionLegendDot(
                  color: AppColors.rankDistribution(1, brightness),
                  label: 'SSS',
                  percent: pctText(dist[12]),
                ),
                const SizedBox(width: 12),
                _DistributionLegendDot(
                  color: AppColors.rankDistribution(2, brightness),
                  label: 'SS+',
                  percent: pctText(dist[11]),
                ),
                const SizedBox(width: 12),
                _DistributionLegendDot(
                  color: AppColors.rankDistribution(3, brightness),
                  label: 'SS',
                  percent: pctText(dist[10]),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return _DataSectionCard(
      icon: Icons.bar_chart_rounded,
      accentColor: accentColor,
      title: context.l10n.flowGradeDistributionReferenceOnly,
      trailing: total > 0 ? _SampleCountPill(count: total.toInt()) : null,
      preview: preview,
      expanded: _ratingDistributionExpanded,
      onToggle: () {
        _update(() {
          _ratingDistributionExpanded = !_ratingDistributionExpanded;
        });
      },
      body: Container(
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          children: [
            for (int i = ratingLabels.length - 1; i >= 0; i--)
              _DistributionBarRow(
                badge: RankBadge(
                  rank: ratingLabels[i],
                  fontSize: 11,
                  uniformWidth: true,
                ),
                ratio: total > 0 ? (dist[i] / total).toDouble() : 0.0,
                barColor: _rankBarColor(ratingLabels[i], brightness),
                percentText: total > 0
                    ? '${((dist[i] / total) * 100).toStringAsFixed(2)}%'
                    : '0.00%',
                count: dist[i].toInt(),
                highlighted: userRank == ratingLabels[i],
              ),
          ],
        ),
      ),
    );
  }

  // 构建连击分布
  Widget _buildComboDistribution(dynamic currentDiffData) {
    if (currentDiffData == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final accentColor = _getAccentColor(_currentDiffIndex, brightness);

    final List<num> rawFcDist = currentDiffData is DiffData
        ? currentDiffData.fcDist
        : (currentDiffData['fc_dist'] as List).cast<num>();
    if (rawFcDist.isEmpty) return const SizedBox.shrink();

    final comboLabels = <String>[
      context.l10n.flowNone2,
      'FC',
      'FC+',
      'AP',
      'AP+',
    ];

    final List<num> fcDist = List<num>.from(rawFcDist);
    if (fcDist.length > comboLabels.length) {
      fcDist.removeRange(comboLabels.length, fcDist.length);
    } else {
      while (fcDist.length < comboLabels.length) {
        fcDist.add(0);
      }
    }

    final num total = fcDist.fold<num>(0, (a, b) => a + b);
    final userRecord = _getUserBestRecord();
    int? userComboIndex;
    if (userRecord != null) {
      final rawFc = (userRecord['fc'] ?? '').toString();
      final userFcLabel = comboLabelOf(rawFc);
      if (userFcLabel == null) {
        userComboIndex = 0;
      } else {
        final idx = comboLabels.indexOf(userFcLabel);
        if (idx >= 0) userComboIndex = idx;
      }
    }

    String pctText(num count) =>
        total > 0 ? '${((count / total) * 100).toStringAsFixed(1)}%' : '0.0%';

    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StackedBar(
          height: 10,
          segments: [
            for (int i = comboLabels.length - 1; i >= 0; i--)
              (
                count: fcDist[i].toInt(),
                color: _comboBarColor(i, brightness),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = comboLabels.length - 1; i >= 1; i--) ...[
                  if (i < comboLabels.length - 1) const SizedBox(width: 12),
                  _DistributionLegendDot(
                    color: _comboBarColor(i, brightness),
                    label: comboLabels[i],
                    percent: pctText(fcDist[i]),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );

    return _DataSectionCard(
      icon: Icons.bolt_rounded,
      accentColor: accentColor,
      title: context.l10n.flowComboDistributionReferenceOnly,
      trailing: total > 0 ? _SampleCountPill(count: total.toInt()) : null,
      preview: preview,
      expanded: _comboDistributionExpanded,
      onToggle: () {
        _update(() {
          _comboDistributionExpanded = !_comboDistributionExpanded;
        });
      },
      body: Container(
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          children: [
            for (int i = comboLabels.length - 1; i >= 0; i--)
              _DistributionBarRow(
                badge: i == 0
                    ? AppBadge(
                        text: comboLabels[0],
                        background: AppSurfaces.track(context),
                        foreground: scheme.onSurfaceVariant,
                        numeric: false,
                        centered: true,
                        fontSize: 11,
                      )
                    : ComboLabelBadge(raw: comboLabels[i], fontSize: 11),
                ratio: total > 0 ? (fcDist[i] / total).toDouble() : 0.0,
                barColor: _comboBarColor(i, brightness),
                percentText: total > 0
                    ? '${((fcDist[i] / total) * 100).toStringAsFixed(2)}%'
                    : '0.00%',
                count: fcDist[i].toInt(),
                highlighted: userComboIndex == i,
              ),
          ],
        ),
      ),
    );
  }
}

/// 数据标签页通用可折叠卡片骨架：头部 + 可选常驻预览条 + 展开区。
class _DataSectionCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final Widget? preview;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget body;

  const _DataSectionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.preview,
    required this.expanded,
    required this.onToggle,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          child: InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall),
                        ),
                        child: Icon(icon, size: 18, color: accentColor),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                title,
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            if (subtitleWidget != null) ...[
                              const SizedBox(height: 2),
                              subtitleWidget!,
                            ] else if (subtitle != null) ...[
                              const SizedBox(height: 1),
                              Text(
                                subtitle!,
                                style: AppTheme.number(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 8),
                        trailing!,
                      ],
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: AppDesignTokens.motion(
                            context, AppDesignTokens.fastMotion),
                        child: Icon(
                          Icons.expand_more_rounded,
                          size: 22,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (preview != null) ...[
                    const SizedBox(height: 12),
                    preview!,
                  ],
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration:
              AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
          curve: AppDesignTokens.emphasizedCurve,
          alignment: Alignment.topCenter,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: body,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// 样本总量小胶囊（头部右侧速览）。
class _SampleCountPill extends StatelessWidget {
  final int count;

  const _SampleCountPill({required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline_rounded,
              size: 13, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: AppTheme.number(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 预览条下方的色点图例项。
class _DistributionLegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final String percent;

  const _DistributionLegendDot({
    required this.color,
    required this.label,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTheme.number(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          percent,
          style: AppTheme.number(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// 分布详情的单行条形统计：左侧徽章 + 中间圆角进度条 + 右侧占比与人数。
class _DistributionBarRow extends StatelessWidget {
  final Widget badge;
  final double ratio;
  final Color barColor;
  final String percentText;
  final int count;
  final bool highlighted;

  const _DistributionBarRow({
    required this.badge,
    required this.ratio,
    required this.barColor,
    required this.percentText,
    required this.count,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final empty = count == 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: highlighted
          ? BoxDecoration(
              color:
                  scheme.primaryContainer.withValues(alpha: dark ? 0.45 : 0.65),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            )
          : null,
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: badge,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SmoothLinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              color: barColor,
              backgroundColor: AppSurfaces.track(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 106,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Opacity(
                opacity: empty && !highlighted ? 0.5 : 1.0,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      percentText,
                      style: AppTheme.number(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: highlighted
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                    Text(
                      ' · $count',
                      style: AppTheme.number(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: highlighted
                            ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
                            : scheme.onSurfaceVariant,
                      ),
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

/// 对照表保留的提升值箭头徽章（`↑$delta`）。
class _DeltaArrowBadge extends StatelessWidget {
  final int delta;
  final bool highlighted;

  const _DeltaArrowBadge({
    required this.delta,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final dark = brightness == Brightness.dark;
    final bool positive = delta > 0;

    final Color bg;
    final Color fg;
    if (positive) {
      if (highlighted) {
        bg = scheme.surface.withValues(alpha: dark ? 0.35 : 0.85);
        fg = scheme.primary;
      } else {
        bg = AppColors.successGreen(brightness)
            .withValues(alpha: dark ? 0.18 : 0.12);
        fg = AppColors.successGreen(brightness);
      }
    } else {
      bg = AppSurfaces.track(context).withValues(alpha: 0.7);
      fg = scheme.onSurfaceVariant.withValues(alpha: 0.75);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(
        '↑$delta',
        style: AppTheme.number(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
