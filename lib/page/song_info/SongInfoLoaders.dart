part of 'SongInfoPage.dart';

/// SongInfoPage · 数据加载、解析与数值计算
///
/// 2026-11 从 SongInfoPage.dart 原样拆出（方法体未改，仅 setState → _update）。
extension _SongInfoLoaders on _SongInfoPageState {
  /// 游玩次数缓存（AWMC 网关 `/v1/user/music` 拉到的 playCount）。
  ///
  /// 缓存是懒加载的：这里读一次 prefs，读到就重建页面把「游玩次数」显示出来；
  /// 没有缓存就不显示这一行（而不是显示 0——没记录和打了 0 次是两回事）。
  Future<void> _loadAwmcPlayCounts() async {
    if (AwmcPlayCountStore.isLoaded) {
      if (mounted) _updateCoalesced(() {});
      return;
    }
    await AwmcPlayCountStore.ensureLoaded();
    if (mounted) _updateCoalesced(() {});
  }

  /// 当前谱面的游玩次数；无缓存记录时返回 null。
  int? get _currentPlayCount => AwmcPlayCountStore.playCountOfDiffIndex(
        int.tryParse(widget.songId) ?? 0,
        _currentDiffIndex,
      );

  void _scheduleSongTitleVisibilityCheck() {
    if (_titleVisibilityCheckScheduled) return;
    _titleVisibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _titleVisibilityCheckScheduled = false;
      if (mounted) _updateSongTitleVisibility();
    });
  }

  /// 抽屉完全拉开时的滚动距离：信息区域的顶边正好贴在顶部栏下面。
  double get _songDrawerOpenOffset {
    final hero = _songHeroKey.currentContext?.findRenderObject() as RenderBox?;
    if (hero == null || !hero.hasSize) return 0;
    final top = MediaQuery.paddingOf(context).top + AppHeader.toolbarHeight;
    return (hero.size.height - _songDrawerOverlap - top)
        .clamp(0.0, double.infinity);
  }

  void _updateSongTitleVisibility() {
    if (!mounted || !_songScrollController.hasClients) return;
    final open = _songDrawerOpenOffset;
    // 头图固定在抽屉后面，抽屉拉到顶部栏下面时才换成带歌名的顶部栏。
    final shouldShow = open > 0 && _songScrollController.offset >= open - 0.5;
    if (shouldShow != _showSongTitleInAppBar) {
      _update(() => _showSongTitleInAppBar = shouldShow);
    }
  }

  void _animateSongDrawer(double offset) {
    if (!_songScrollController.hasClients) return;
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    // 系统关闭动画时时长为零，而滚动动画不接受零时长，只能直接跳转。
    if (duration == Duration.zero) {
      _songScrollController.jumpTo(offset);
      return;
    }
    _songScrollController.animateTo(
      offset,
      duration: duration,
      curve: AppDesignTokens.emphasizedCurve,
    );
  }

  void _toggleSongDrawer() {
    if (!_songScrollController.hasClients) return;
    _animateSongDrawer(
        _songScrollController.offset > 0.5 ? 0 : _songDrawerOpenOffset);
  }

  /// 松手时抽屉停在半路就吸附到收起或拉开；拉开之后是正常的内容滚动。
  bool _snapSongDrawer(ScrollEndNotification notification) {
    if (notification.depth != 0 || !_songScrollController.hasClients) {
      return false;
    }
    final open = _songDrawerOpenOffset;
    final offset = _songScrollController.offset;
    if (offset > 0.5 && offset < open - 0.5) {
      final target = offset < open / 2 ? 0.0 : open;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _animateSongDrawer(target);
      });
    }
    return false;
  }

  /// 这次加载是否属于已经切走的歌（见 [_update]）。
  bool get _isStaleSongLoad {
    final generation = Zone.current[_songLoadZoneKey];
    return generation != null && generation != _songGeneration;
  }

  /// 在同一个页面里切换 ST / DX / UTAGE：先把新数据读好，旧内容留在屏幕上，
  /// 读好后同一帧换上，数字滚动、文字淡入，不会闪加载圈或黑屏。
  Future<void> _switchSong(String songId, {int? levelIndex}) async {
    if (_songSwitching || songId == widget.songId) return;
    _update(() => _songSwitching = true);
    try {
      _preloadedSong = await SongInfoService()
          .loadData(songId, includeSupplementaryData: false);
    } catch (error) {
      debugPrint('预读关联谱面失败: $error');
      _preloadedSong = null;
    }
    if (!mounted || _difficultyRememberedOnPop) return;
    _update(() => _songSwitching = false);
    widget.onSwitchSong(songId, levelIndex);
  }

  void _applySongResult(Map<String, dynamic> result) {
    _songData = result['songData'];
    _diffData = result['diffData'];
    _userData = result['userData'];
  }

  int get _availableDifficultyCount {
    final levels = _songData?['level'];
    final charts = _songData?['charts'];
    return levels is List && charts is List
        ? math.min(levels.length, charts.length)
        : 0;
  }

  void _rememberCurrentDifficulty(String songId) {
    final song = _songData;
    if (_isLoading ||
        song == null ||
        song['id']?.toString() != songId ||
        _currentDiffIndex >= _availableDifficultyCount) {
      return;
    }
    final title = song['basic_info']?['title'] ?? song['title'] ?? songId;
    unawaited(SongDetailPreferences.instance.rememberDifficulty(
      songId,
      (
        title: title.toString(),
        type: song['type']?.toString() ?? '',
        index: _currentDiffIndex,
      ),
    ));
  }

  void _applyOpeningDifficulty() {
    _currentDiffIndex = SongDetailPreferences.instance.openingDifficulty(
      widget.songId,
      chartCount: _availableDifficultyCount,
      specified: widget.isDefaultLevelIndex ? null : widget.initialLevelIndex,
      isUtage: ChartDifficulty.isUtageSong(widget.songId,
          type: _songData?['type']?.toString()),
    );
  }

  /// 歌曲已换：清掉只属于旧歌的结果，再按新歌重新加载。
  void _onSongChanged(String previousSongId) {
    _clearAwmcUtageScore();
    _rememberCurrentDifficulty(previousSongId);
    _songGeneration++;
    final preloaded = _preloadedSong;
    if (preloaded != null) {
      _applySongResult(preloaded);
      _applyOpeningDifficulty();
    } else {
      _isLoading = true;
    }
    _fixedOptions = const [];
    _maidataNoteCounts = {};
    _maidataBreakCounts = {};
    _maidataProtectionStats = {};
    _maidataBpmByDiffIndex = {};
    _maidataBpmChangesByDiffIndex = {};
    _maidataWholeBpm = null;
    _maidataInoteByDiffIndex = {};
    _maidataDecodedSuccessfully = false;
    _referenceDurationSeconds = null;
    _referenceDurationLoading = false;
    _comments = [];
    _commentPage = 0;
    _chartAverageScore = null;
    _chartTotalVotes = 0;
    _chartUserScore = null;
    _chartUserRatingData = null;
    _chartRatingDistribution = null;
    _chartRatingRequest++;
    _chartRatingLoading = false;
    _chartRatingError = null;
    _best50OpportunityRequest++;
    _best50OpportunityText = null;
    _best50OpportunityGain = null;
    _best50OpportunityTiers = const [];
    _best50OpportunityNote = '';
    _best50OpportunityLoading =
        preloaded != null && _canComputeBest50Opportunity;
    _unionFrom = null;
    _unionDxFrom = null;
    _cnReleaseDate = null;
    _cnChartReleaseDates = const {};
    _cnSongLocked = null;
    _isLuoXueBuddy = false;
    _cnChartLockedByDiff = const {};
    _cnUnlockMap = null;
    _cnUnlockInfo = null;
    _awmcTagChartKey = null;
    _awmcChartTags = null;
    _awmcDetailChartKey = null;
    _awmcAnalysis = null;
    _awmcCommunity = null;
    _ratingSource = 0;
    _commentSource = 0;
    // didUpdateWidget 在构建阶段调用，加载里的 setState 要等这一帧结束。
    _pendingCoalescedUpdates.clear();
    scheduleMicrotask(() {
      if (mounted) _startSongLoaders();
    });
  }

  /// 启动当前歌曲的加载。放进带代数的 Zone：切走之后，
  /// 旧歌还没回来的结果到了 [_update] 会被丢弃，不会盖掉新歌。
  void _startSongLoaders() {
    runZoned(() {
      _loadData();
    }, zoneValues: {_songLoadZoneKey: _songGeneration});
  }

  // 加载所有数据
  Future<void> _loadData() async {
    final stopwatch = Stopwatch()..start();
    try {
      // 偏好读取与本地歌曲、成绩同时准备，显示页面前再应用最终难度。
      final preferenceLoad = SongDetailPreferences.instance.load();
      // 使用SongInfoService加载数据
      final preloaded = _preloadedSong;
      _preloadedSong = null;
      final result = preloaded ??
          await SongInfoService()
              .loadData(widget.songId, includeSupplementaryData: false);
      await preferenceLoad;
      if (!mounted || _isStaleSongLoad) return;
      _applySongResult(result);
      if (_isLoading) _applyOpeningDifficulty();
    } catch (e) {
      debugPrint('加载数据失败: $e');
    } finally {
      if (!mounted || _isStaleSongLoad) return;
      // 调整_currentDiffIndex，确保不超过实际难度数量
      if (_songData != null) {
        final levels = _songData!['level'];
        if (levels != null && levels is List) {
          if (_currentDiffIndex >= levels.length) {
            _currentDiffIndex = levels.length - 1;
          }
          // 确保索引不为负数
          if (_currentDiffIndex < 0) {
            _currentDiffIndex = 0;
          }

          // 对于只有2个难度的歌曲，拟合难度的数据跟第一个难度保持相同
          if (levels.length == 2 &&
              _diffData != null &&
              _diffData!.isNotEmpty) {
            _diffData = [_diffData![0], _diffData![0]];
          }
        } else {
          // 如果没有难度数据，设置为0
          _currentDiffIndex = 0;
        }
      }

      _update(() {
        _isLoading = false;
        _best50OpportunityLoading = _canComputeBest50Opportunity;
      });
      _scheduleSongTitleVisibilityCheck();
      debugPrint('[SongInfo] core-ready: ${stopwatch.elapsedMilliseconds}ms');
      if (_songData != null) {
        final generation = _songGeneration;
        // 先呈现歌曲和正确的默认难度，再启动可能联网的附加信息加载。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || generation != _songGeneration) return;
          runZoned(() {
            unawaited(_loadSecondaryData());
          }, zoneValues: {_songLoadZoneKey: generation});
        });
      }
    }
  }

  Future<void> _loadSecondaryData() async {
    _refreshAwmcUtageScore();
    unawaited(_loadChartMetadata());
    unawaited(_loadConstantHistory());
    unawaited(_loadDxData());
    unawaited(_loadAwmcPlayCounts());
    unawaited(_loadMaidataNoteCounts());
    unawaited(_loadReferenceDuration());
    final songTitle = _songData!['basic_info']['title'];
    final songType = _songData!['type'] ?? '';
    unawaited(_loadRelatedCollectionsCount(songTitle, songType));
    unawaited(_checkRelatedVariants(songTitle, songType));
    _loadUniInfo();
    _loadCnReleaseDate();
    unawaited(_loadCnUnlockInfo());
    _loadChartRating();
    _preloadRatingData();
    _checkBookmarkStatus();
    _checkNoteStatus();
    _loadBest50Opportunity();
    try {
      final identity = await SongInfoService.getCommentIdentity();
      if (!mounted || _isStaleSongLoad) return;
      if (identity != null) {
        _updateCoalesced(() {
          _commentDataSource = identity.dataSource;
          _commentOriginalId = identity.originalId;
          _commentNickname = identity.nickname;
        });
      }
      _loadComments();
    } catch (error) {
      debugPrint('加载评论身份失败: $error');
    }
  }

  Future<void> _loadChartMetadata() async {
    final stopwatch = Stopwatch()..start();
    unawaited(_loadAwmcChartTags());
    unawaited(_loadAwmcChartSupplements());
    final result =
        await SongInfoService().loadSupplementaryData(widget.songId);
    if (!mounted || _isStaleSongLoad) return;
    _updateCoalesced(() {
      _diffData = result['diffData'];
      // 双难度谱面沿用第一份分布数据，与首屏加载时的处理保持一致。
      if ((_songData?['level'] as List?)?.length == 2 &&
          _diffData != null && _diffData!.isNotEmpty) {
        _diffData = [_diffData![0], _diffData![0]];
      }
    });
    debugPrint('[SongInfo] chart-metadata: ${stopwatch.elapsedMilliseconds}ms');
  }

  Future<void> _loadAwmcChartTags() async {
    final key = AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex);
    if (key == null || _awmcTagChartKey == key) return;
    _awmcTagChartKey = key;
    _awmcChartTags = null;
    final groups = await AwmcChartTagService.load(key);
    if (!mounted || _isStaleSongLoad || _awmcTagChartKey != key ||
        AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex) != key) {
      return;
    }
    _updateCoalesced(() => _awmcChartTags = groups);
  }

  /// 按需加载纯 DXRating 标签数据（内存缓存，跨切歌不重复读取）。
  Future<void> _loadDxRatingTags() async {
    if (_dxRatingTagsEntity != null || _dxRatingTagsLoading) return;
    _update(() => _dxRatingTagsLoading = true);
    try {
      final entity = await MaiTagsManager().getServerTags();
      if (!mounted) return;
      _update(() {
        _dxRatingTagsEntity = entity;
        _dxRatingTagsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      _update(() => _dxRatingTagsLoading = false);
    }
  }

  /// 切换歌曲详情页谱面标签数据源，并持久化记忆用户偏好。
  void _switchTagSource(SongDetailTagSource next) {
    if (next == _tagSource) return;
    _update(() => _tagSource = next);
    unawaited(SongDetailPreferences.instance.setTagSource(next));
    if (next == SongDetailTagSource.dxrating && _dxRatingTagsEntity == null) {
      unawaited(_loadDxRatingTags());
    }
  }

  /// 加载 AWMC 谱面分析与社区统计补充信息（静默失败，不占错误态）。
  Future<void> _loadAwmcChartSupplements() async {
    final key = AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex);
    if (key == null) {
      if (_awmcDetailChartKey != null ||
          _awmcAnalysis != null ||
          _awmcCommunity != null) {
        _awmcDetailChartKey = null;
        _updateCoalesced(() {
          _awmcAnalysis = null;
          _awmcCommunity = null;
        });
      }
      return;
    }
    if (_awmcDetailChartKey == key) return;
    _awmcDetailChartKey = key;
    _awmcAnalysis = null;
    _awmcCommunity = null;
    final results = await Future.wait<Map<String, dynamic>?>([
      AwmcChartDetailsService.load(key, AwmcChartDetailsSection.analysis)
          .catchError((_) => null),
      AwmcChartDetailsService.load(key, AwmcChartDetailsSection.community)
          .catchError((_) => null),
    ]);
    if (!mounted ||
        _isStaleSongLoad ||
        _awmcDetailChartKey != key ||
        AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex) != key) {
      return;
    }
    _updateCoalesced(() {
      _awmcAnalysis = results[0];
      _awmcCommunity = results[1];
    });
  }

  bool get _isUtageSongForOpportunity {
    final song = _songData;
    // 宴会场歌曲（UTAGE）不属于普通 Best35/15，不能套用普通谱面的
    // Rating 门槛计算。兼容 6 位与 8 位静态 ID，并用 genre 字段兜底。
    return _isUtageSong ||
        song?['basic_info']?['genre']?.toString() == '宴会场' ||
        song?['basic_info']?['genre']?.toString() == '宴会場' ||
        song?['genre']?.toString() == '宴会场' ||
        song?['genre']?.toString() == '宴会場';
  }

  /// 当前是否具备计算上分潜力的前提（用于首帧先渲染占位区域，避免无成绩用户闪烁空块）。
  bool get _canComputeBest50Opportunity {
    if (_isUtageSongForOpportunity) return true;
    final song = _songData;
    final user = _userData;
    if (song == null || user == null || user['records'] is! List) return false;
    final dsList = song['ds'];
    if (dsList is! List || _currentDiffIndex >= dsList.length) return false;
    return double.tryParse(dsList[_currentDiffIndex].toString()) != null;
  }

  /// 判断当前谱面在理论上能否挤进对应的 Best35 / Best15。
  /// 使用推荐页同一套 Rating 权重和最低达成率算法，避免两个页面给出不同结论。
  Future<void> _loadBest50Opportunity() async {
    final requestId = ++_best50OpportunityRequest;
    final targetDiffIndex = _currentDiffIndex;
    void publish(
      String? text, [
      int? gain,
      List<Best50OpportunityTier> tiers = const [],
      String note = '',
    ]) {
      if (!mounted ||
          _isStaleSongLoad ||
          requestId != _best50OpportunityRequest ||
          targetDiffIndex != _currentDiffIndex) {
        return;
      }
      _updateCoalesced(() {
        _best50OpportunityLoading = false;
        _best50OpportunityText = text;
        _best50OpportunityGain = gain;
        _best50OpportunityTiers = tiers;
        _best50OpportunityNote = note;
      });
    }

    if (!_best50OpportunityLoading &&
        _best50OpportunityText == null &&
        _canComputeBest50Opportunity) {
      _updateCoalesced(() => _best50OpportunityLoading = true);
    }

    final song = _songData;
    if (_isUtageSongForOpportunity) {
      publish(appL10n.flowUTAGESongsAreExcludedFromBest50);
      return;
    }
    final user = _userData;
    if (song == null || user == null || user['records'] is! List) {
      publish(null);
      return;
    }
    final dsList = song['ds'];
    if (dsList is! List || _currentDiffIndex >= dsList.length) {
      publish(null);
      return;
    }
    final ds = double.tryParse(dsList[_currentDiffIndex].toString());
    if (ds == null) {
      publish(null);
      return;
    }

    final allSongs = await MaimaiMusicDataManager().getCachedSongs() ?? [];
    Song? sourceSong;
    for (final item in allSongs) {
      if (item.id == widget.songId) {
        sourceSong = item;
        break;
      }
    }
    if (sourceSong == null) {
      publish(null);
      return;
    }
    if (sourceSong.basicInfo.genre == '宴会场') {
      publish(appL10n.flowUTAGESongsAreExcludedFromBest50);
      return;
    }
    final isNew = sourceSong.basicInfo.isNew;
    final limit = isNew ? 15 : 35;
    final songsById = {for (final item in allSongs) item.id: item};
    final categoryRatings = <int>[];
    for (final raw in (user['records'] as List)) {
      if (raw is! Map) continue;
      final id = raw['song_id']?.toString();
      final levelIndex = int.tryParse(raw['level_index']?.toString() ?? '');
      if (id == null || levelIndex == null) continue;
      final matched = songsById[id];
      if (matched == null || matched.basicInfo.isNew != isNew) continue;
      if (SongFilterUtil.isUtageSong(id) ||
          levelIndex < 0 || levelIndex >= matched.ds.length) continue;
      final ra = RatingFormula.singleChartRa(
        matched.ds[levelIndex],
        (raw['achievements'] as num?)?.toDouble() ?? 0,
        fc: raw['fc']?.toString(),
      );
      if (ra > 0) categoryRatings.add(ra);
    }
    categoryRatings.sort((a, b) => b.compareTo(a));
    final cutoff = categoryRatings.length >= limit ? categoryRatings[limit - 1] : 0;
    final threshold = cutoff + 1;
    final current = _getUserBestRecord();
    final currentAchievement =
        (current?['achievements'] as num?)?.toDouble() ?? 0;
    final currentFc = current?['fc']?.toString() ?? '';
    final currentIsAp = RatingFormula.isApCombo(currentFc);
    final currentRa = RatingFormula.singleChartRa(ds, currentAchievement, fc: currentFc);
    final bestLabel = 'Best${isNew ? 15 : 35}';
    // 下限成绩也属于 Best 区间，不能只比较「进入区间需要的下一分」。
    final alreadyInBest = current != null && currentRa >= cutoff;
    final maxRa = RatingFormula.theoreticalChartRa(ds);
    if (alreadyInBest && currentRa >= maxRa) {
      publish(
          appL10n.flowThisChartIsAlreadyWithinP0With((bestLabel).toString()));
      return;
    }
    await RatingSegmentPreferences.instance.load();
    final targetAchievement = _findTargetAchievement(
      ds,
      alreadyInBest ? currentRa + 1 : threshold,
      currentAchievement,
      isAp: currentIsAp,
    );
    final baseline = alreadyInBest ? currentRa : cutoff;
    if (targetAchievement == null) {
      if (RatingFormula.apBonusEnabled &&
          !currentIsAp &&
          maxRa >= (alreadyInBest ? currentRa + 1 : threshold)) {
        final action = alreadyInBest
            ? appL10n.flowImprovement
            : appL10n.flowEnter;
        final apGain = math.max(0, maxRa - baseline);
        publish(
          appL10n.ratingApBonusOpportunity(action, bestLabel),
          apGain,
          apGain > 0
              ? [
                  Best50OpportunityTier(
                    achievement: 100.5,
                    rank: _rankLabelFor(100.5),
                    rating: maxRa,
                    gain: apGain,
                    comboLabel: 'AP/AP+',
                  ),
                ]
              : const [],
          alreadyInBest
              ? appL10n.flowThisChartHasRAP0ReachingThe(
                  (currentRa).toString(), (bestLabel).toString())
              : appL10n.flowThisChartIsNotInP0The(
                  (bestLabel).toString(), (cutoff).toString()),
        );
        return;
      }
      publish(alreadyInBest
          ? appL10n.flowThisChartIsAlreadyWithinP0With((bestLabel).toString())
          : appL10n.flowThisChartCannotEnterP0((bestLabel).toString()));
      return;
    }
    final targetRa = _calculateSingleRating(
      ds,
      targetAchievement,
      isAp: currentIsAp,
    );
    // 区间外谱面替换的是末位成绩，区间内谱面提升的是自己的成绩。
    final increase = targetRa - baseline;
    publish(
      appL10n.flowReachP0ToP1P2(
          (targetAchievement.toStringAsFixed(4)).toString(),
          (alreadyInBest ? appL10n.flowImprovement : appL10n.flowEnter)
              .toString(),
          (bestLabel).toString()),
      increase < 0 ? 0 : increase,
      increase > 0
          ? _buildOpportunityTiers(
              ds,
              targetAchievement,
              baseline,
              isAp: currentIsAp,
            )
          : const [],
      alreadyInBest
          ? appL10n.flowThisChartHasRAP0ReachingThe(
              (currentRa).toString(), (bestLabel).toString())
          : appL10n.flowThisChartIsNotInP0The(
              (bestLabel).toString(), (cutoff).toString()),
    );
  }

  /// 当前分段方式显示的档位：常用分段不含 100.4999% 这类窄档，详细分段保留全部。
  /// 只用于显示和选档，Rating 计算仍要用完整的倍率表。
  List<Map<String, dynamic>> get _displayedRatingSegments {
    if (RatingSegmentPreferences.instance.isDetailed) {
      return maimaiRatingMultiplier;
    }
    return maimaiRatingMultiplier.where((item) {
      final scaled = (item['completion'] as num) * 100;
      return (scaled - scaled.round()).abs() < 1e-6;
    }).toList();
  }

  /// 从 [start] 起，Rating 每多 1 分一档，一直到 100.5%；按达成率从高到低排列。
  List<Best50OpportunityTier> _buildOpportunityTiers(
    double ds,
    double start,
    int baseline, {
    bool isAp = false,
  }) {
    final comboLabel = (RatingFormula.apBonusEnabled && isAp) ? 'AP/AP+' : null;
    Best50OpportunityTier tierAt(double achievement) {
      final rating = _calculateSingleRating(ds, achievement, isAp: isAp);
      return Best50OpportunityTier(
        achievement: achievement,
        rank: _rankLabelFor(achievement),
        rating: rating,
        gain: rating - baseline,
        comboLabel: comboLabel,
      );
    }

    final List<Best50OpportunityTier> result;
    if (!RatingSegmentPreferences.instance.isDetailed) {
      result = [
        for (final item in _displayedRatingSegments)
          if ((item['completion'] as num).toDouble() >= start)
            tierAt((item['completion'] as num).toDouble()),
      ];
    } else {
      final tiers = <Best50OpportunityTier>[tierAt(start)];
      while (true) {
        final next = _findMinimumAchievementForRating(
          ds,
          tiers.last.rating + 1,
          tiers.last.achievement,
          isAp: isAp,
        );
        if (next == null) break;
        tiers.add(tierAt(next));
      }
      if (tiers.last.achievement < 100.5) tiers.add(tierAt(100.5));
      result = tiers.reversed.toList();
    }

    // 开启 AP 额外加分规则且当前非 AP 时，补充顶部 100.5% SSS+ · AP/AP+ 满 Rating 档位。
    if (RatingFormula.apBonusEnabled && !isAp) {
      final maxRa = RatingFormula.theoreticalChartRa(ds);
      final apGain = maxRa - baseline;
      if (apGain > 0) {
        result.insert(
          0,
          Best50OpportunityTier(
            achievement: 100.5,
            rank: _rankLabelFor(100.5),
            rating: maxRa,
            gain: apGain,
            comboLabel: 'AP/AP+',
          ),
        );
      }
    }
    return result;
  }

  /// 按分段设置找目标达成率：详细分段逐分反查，常用分段只取对照表里的标准档。
  double? _findTargetAchievement(
    double difficulty,
    int targetRating,
    double currentAchievement, {
    bool isAp = false,
  }) {
    if (RatingSegmentPreferences.instance.isDetailed) {
      return _findMinimumAchievementForRating(
        difficulty,
        targetRating,
        currentAchievement,
        isAp: isAp,
      );
    }
    if (difficulty <= 0 || targetRating <= 0) return null;
    for (final item in _displayedRatingSegments.reversed) {
      final completion = (item['completion'] as num).toDouble();
      if (completion > currentAchievement + 1e-9 &&
          _calculateSingleRating(difficulty, completion, isAp: isAp) >=
              targetRating) {
        return completion;
      }
    }
    return null;
  }

  /// 按下方「达成率 - Rating」表中的全部倍率区间，寻找达到目标 Rating 的最小达成率。
  /// 不能只尝试 100% / 100.5%，因为不少谱面在 97%～100% 的区间就能跨过门槛。
  double? _findMinimumAchievementForRating(
    double difficulty,
    int targetRating,
    double currentAchievement, {
    bool isAp = false,
  }) {
    if (difficulty <= 0 || targetRating <= 0) return null;
    final lower = math.max(0.0, currentAchievement + 0.0001);
    if (lower > 100.5) return null;
    double? best;

    for (var index = 0; index < maimaiRatingMultiplier.length; index++) {
      final item = maimaiRatingMultiplier[index];
      final threshold = (item['completion'] as num).toDouble();
      final multiplier = (item['multiplier'] as num).toDouble();
      // 当前倍率区间的上界。表格按达成率从高到低排列，边界本身属于当前行。
      final upper = index == 0
          ? 100.5
          : (maimaiRatingMultiplier[index - 1]['completion'] as num)
                  .toDouble() -
              0.0001;
      if (upper < threshold || upper < lower) continue;

      final apAdjust = (RatingFormula.apBonusEnabled && isAp) ? 1 : 0;
      final baseTarget = math.max(0, targetRating - apAdjust);
      var candidate = math.max(
        math.max(threshold, lower),
        baseTarget / (difficulty * multiplier),
      );
      candidate = (candidate * 10000).ceil() / 10000;
      if (candidate > upper) continue;
      // floor 取整可能让理论边界差 1 分，向上补一个最小可显示步进。
      while (candidate <= upper &&
          _calculateSingleRating(difficulty, candidate, isAp: isAp) <
              targetRating) {
        candidate += 0.0001;
      }
      if (candidate <= upper &&
          _calculateSingleRating(difficulty, candidate, isAp: isAp) >=
              targetRating) {
        if (best == null || candidate < best) best = candidate;
      }
    }
    return best;
  }

  // 加载定数历史：优先加载服务端聚合的双口径缓存，保留 DXData 作为日服兜底
  Future<void> _loadConstantHistory() async {
    await ChartConstantHistoryManager().loadUnified();
    _onHistoryCatalogChanged();
  }

  void _onHistoryCatalogChanged() {
    final catalog = ChartConstantHistoryManager().cachedUnified;
    if (!mounted) return;
    if (catalog != null) {
      _updateCoalesced(() {
        _constantHistoryCatalog = ChartConstantHistoryManager().cachedUnified;
      });
    }
    if (_constantHistoryRegion == ChartConstantHistoryRegion.cn &&
        catalog?.hasCnData != true) {
      unawaited(_ensureCnFallbackHistory());
    }
  }

  Future<void> _ensureCnFallbackHistory() async {
    final existing = ChartConstantHistoryManager().cachedCnFallback;
    if (existing != null) {
      if (mounted && !identical(_cnFallbackHistory, existing)) {
        _update(() {
          _cnFallbackHistory = existing;
          _cnFallbackLoading = false;
        });
      }
      return;
    }
    // 导出和页面切换可同时等候，管理器会复用同一请求。
    if (mounted && !_cnFallbackLoading) {
      _update(() => _cnFallbackLoading = true);
    }
    final fallback = await ChartConstantHistoryManager().loadCnFallback();
    if (!mounted) return;
    _update(() {
      _cnFallbackHistory = fallback;
      _cnFallbackLoading = false;
    });
  }

  void _onConstantHistoryRegionChanged() {
    if (!mounted) return;
    final region = ChartConstantHistoryManager().regionNotifier.value;
    if (region != _constantHistoryRegion) {
      _update(() => _constantHistoryRegion = region);
    }
    if (region == ChartConstantHistoryRegion.cn &&
        _constantHistoryCatalog?.hasCnData != true) {
      unawaited(_ensureCnFallbackHistory());
    }
  }

  void _switchConstantHistoryRegion(ChartConstantHistoryRegion region) {
    if (region == _constantHistoryRegion) return;
    _update(() => _constantHistoryRegion = region);
    unawaited(ChartConstantHistoryManager().setRegion(region));
    if (region == ChartConstantHistoryRegion.cn &&
        _constantHistoryCatalog?.hasCnData != true) {
      unawaited(_ensureCnFallbackHistory());
    }
  }

  // 加载定数历史静态数据
  Future<void> _loadDxData() async {
    final data = await DXDataManager().load();
    if (mounted && data != null) {
      _updateCoalesced(() {
        _dxData = data;
      });
    }
  }

  // 找到当前歌曲（ID / 标题 + 类型 + 当前难度）对应的 DXData 曲目与谱面
  ({DXDataSong song, DXDataSheet sheet})? _findMatchedDxEntry() {
    final dxData = _dxData;
    final songData = _songData;
    if (dxData == null || songData == null) return null;

    final songTitle = songData['basic_info']?['title']?.toString() ?? '';
    final songType = songData['type']?.toString() ?? '';
    final sheetType = songType == 'DX' ? 'dx' : 'std';
    final difficultyName =
        _dxDifficultyNames[_currentDiffIndex.clamp(0, 4).toInt()];
    final localSongId = _normalizeDxInternalId(widget.songId);
    final localExactId = int.tryParse(widget.songId.trim());
    final titleMatches = <({DXDataSong song, DXDataSheet sheet})>[];
    ({DXDataSong song, DXDataSheet sheet})? legacyIdMatch;

    // 优先使用谱面 internalId 精确匹配；不再先用曲名一刀切过滤，避免两边标点/格式差异导致整曲失配。
    for (final song in dxData.songs) {
      for (final sheet in song.sheets) {
        if (sheet.type != sheetType) continue;
        if (sheet.difficulty != difficultyName) continue;
        if (localExactId != null && sheet.internalId == localExactId) {
          return (song: song, sheet: sheet);
        }
        if (legacyIdMatch == null &&
            sheet.internalId > 0 &&
            _normalizeDxInternalId('${sheet.internalId}') == localSongId) {
          legacyIdMatch = (song: song, sheet: sheet);
        }
        if (song.title == songTitle) {
          titleMatches.add((song: song, sheet: sheet));
        }
      }
    }

    return legacyIdMatch ??
        (titleMatches.length == 1 ? titleMatches.single : null);
  }

  // 找到当前歌曲（标题 + 类型 + 当前难度）对应的 sheet
  DXDataSheet? _findMatchedSheet() => _findMatchedDxEntry()?.sheet;

  List<ChartConstantHistoryEntry> _buildDxFallbackHistory() {
    final dxData = _dxData;
    if (dxData == null) return const [];
    final matchedSheet = _findMatchedSheet();
    if (matchedSheet == null) return const [];

    final versions = dxData.versions
        .where((v) => v.releaseDate.compareTo('2019-07-11') >= 0)
        .toList()
      ..sort((a, b) => a.releaseDate.compareTo(b.releaseDate));
    if (versions.isEmpty) return const [];

    final versionValue = <String, double>{
      ...matchedSheet.multiverInternalLevelValue,
    };
    // DXData 的 internalLevelValue 实测为最新日服版本定数，只补齐到最新列，不写错到首发版本。
    if (matchedSheet.internalLevelValue.isFinite &&
        matchedSheet.internalLevelValue > 0) {
      versionValue.putIfAbsent(
        versions.last.version,
        () => matchedSheet.internalLevelValue,
      );
    }

    final names = versions.map((v) => v.version).toSet();
    final entries = <ChartConstantHistoryEntry>[
      for (final version in names)
        (
          version: version,
          label: _formatDxHistoryVersion(version),
          value: switch (versionValue[version]) {
            final double value when value.isFinite && value > 0 => value,
            _ => null,
          },
        ),
    ];
    return entries.any((entry) => entry.value != null) ? entries : const [];
  }

  List<ChartConstantHistoryEntry> _buildJpConstantHistory() {
    final songData = _songData;
    if (songData == null) return const [];
    if (ChartDifficulty.isUtageSong(widget.songId,
        type: songData['type']?.toString())) {
      return const [];
    }
    if (_currentDiffIndex < 0 || _currentDiffIndex > 4) return const [];
    final songType = songData['type']?.toString() ?? '';
    final sheetType = songType == 'DX' ? 'dx' : 'std';
    final baseId = ChartConstantHistoryManager.normalizeBaseId(widget.songId);
    final title = songData['basic_info']?['title']?.toString() ?? '';

    final unified = _constantHistoryCatalog?.lookupJp(
          baseId: baseId,
          sheetType: sheetType,
          diffIndex: _currentDiffIndex,
          title: title,
        ) ??
        const <ChartConstantHistoryEntry>[];
    final dxFallback = _buildDxFallbackHistory();

    if (unified.isEmpty) return dxFallback;
    if (dxFallback.isEmpty) return unified;

    // 合并 DXData 可能新出现的尾部版本或个别补位值，同时保留服务端聚合列表的完整结构。
    final fallbackByVersion = <String, double>{
      for (final item in dxFallback)
        if (item.value != null)
          _normalizeDxHistoryVersionKey(item.version): item.value!,
    };
    final merged = <ChartConstantHistoryEntry>[
      for (final item in unified)
        (
          version: item.version,
          label: item.label,
          value: item.value ??
              fallbackByVersion[_normalizeDxHistoryVersionKey(item.version)],
        ),
    ];
    final seen = {
      for (final item in merged) _normalizeDxHistoryVersionKey(item.version),
    };
    for (final item in dxFallback) {
      final norm = _normalizeDxHistoryVersionKey(item.version);
      if (!seen.contains(norm) && item.value != null) {
        merged.add(item);
      }
    }
    return merged.any((entry) => entry.value != null) ? merged : const [];
  }

  List<ChartConstantHistoryEntry> _buildCnConstantHistory() {
    final songData = _songData;
    if (songData == null) return const [];
    if (ChartDifficulty.isUtageSong(widget.songId,
        type: songData['type']?.toString())) {
      return const [];
    }
    if (_currentDiffIndex < 0 || _currentDiffIndex > 4) return const [];
    final baseId = ChartConstantHistoryManager.normalizeBaseId(widget.songId);
    if (baseId == null) return const [];
    final sheetType =
        (songData['type']?.toString() ?? '') == 'DX' ? 'dx' : 'std';
    final source = _constantHistoryCatalog?.hasCnData == true
        ? _constantHistoryCatalog
        : _cnFallbackHistory;
    if (source == null) return const [];
    return source.lookupCn(
      baseId: baseId,
      sheetType: sheetType,
      diffIndex: _currentDiffIndex,
    );
  }

  List<ChartConstantHistoryEntry> _buildActiveConstantHistory() =>
      _constantHistoryRegion == ChartConstantHistoryRegion.cn
          ? _buildCnConstantHistory()
          : _buildJpConstantHistory();

  bool get _hasAnyConstantHistory =>
      _buildJpConstantHistory().isNotEmpty ||
      _buildCnConstantHistory().isNotEmpty ||
      (_constantHistoryRegion == ChartConstantHistoryRegion.cn &&
          _cnFallbackLoading);

  String _normalizeDxHistoryVersionKey(String version) {
    final trimmed = version.trim();
    if (trimmed == 'maimai でらっくす') return 'maimaiでらっくす';
    if (trimmed == 'maimai でらっくす PLUS') return 'maimaiでらっくす PLUS';
    return trimmed.replaceFirst(RegExp(r'^maimai\s*(?:でらっくす|DX)\s+'), '');
  }

  /// 定数历史的 DX 初代短名使用社区常用的 DX / DX+，避免显示日文原名。
  String _formatDxHistoryVersion(String version) {
    final normalized = version.trim();
    if (normalized == 'maimai でらっくす' || normalized == 'maimaiでらっくす') {
      return 'DX';
    }
    if (normalized == 'maimai でらっくす PLUS' || normalized == 'maimaiでらっくす PLUS') {
      return 'DX+';
    }
    return StringUtil.formatVersion(normalized);
  }

  bool _hasDistributionData(dynamic data, bool combo) {
    if (data == null) return false;
    final raw = data is DiffData
        ? (combo ? data.fcDist : data.dist)
        : data[combo ? 'fc_dist' : 'dist'];
    return raw is List && raw.isNotEmpty;
  }

  // 加载相关收藏品数量
  Future<void> _loadRelatedCollectionsCount(
      String songTitle, String songType) async {
    final stopwatch = Stopwatch()..start();
    try {
      final relatedCollections =
          await SongInfoService().fetchRelatedCollections(songTitle, songType);
      _updateCoalesced(() {
        _relatedCollectionsCount = relatedCollections.length;
      });
    } catch (e) {
      debugPrint('获取相关收藏品数量时出错: $e');
      _updateCoalesced(() {
        _relatedCollectionsCount = 0;
      });
    } finally {
      debugPrint('[SongInfo] related-collections: '
          '${stopwatch.elapsedMilliseconds}ms');
    }
  }

  // 检测同一曲目关联的全部 ST / DX / UTAGE 谱面版本
  Future<void> _checkRelatedVariants(
      String songTitle, String currentType) async {
    try {
      final songs = await MaimaiMusicDataManager().getCachedSongs();
      if (!mounted || _isStaleSongLoad) return;
      if (songs == null || songs.isEmpty) {
        _updateCoalesced(() => _relatedVariants = const []);
        return;
      }

      final variants = SongVariantUtil.resolveVariants(
        songs,
        currentSongId: widget.songId,
        currentTitle: songTitle,
        currentType: currentType,
      );
      _updateCoalesced(() => _relatedVariants = variants);
    } catch (e) {
      debugPrint('检测关联谱面时出错: $e');
      _updateCoalesced(() => _relatedVariants = const []);
    }
  }

  // 优先读取全量和单曲缓存，缺失时联网补齐并持久化，再即时更新物量与绝赞统计。
  Future<void> _loadMaidataNoteCounts() async {
    try {
      final song = _songData;
      if (song == null) return;
      final basicInfo = song['basic_info'] is Map
          ? Map<String, dynamic>.from(song['basic_info'] as Map)
          : const <String, dynamic>{};
      final service = SongMaidataPageService(
        songId: widget.songId,
        songTitle: basicInfo['title']?.toString() ?? '',
        genre: basicInfo['genre']?.toString() ?? '',
        songType: song['type']?.toString() ?? '',
      );
      final maidataContent = await service.fetchMaidata(
        onInoteParsed: (_) {},
      );
      // 离开页面后缓存仍可保存，但不能再刷新已销毁的页面。
      if (!mounted || _isStaleSongLoad) return;

      // 日志：输出当前歌曲ID
      debugPrint('[MaidataDecode] 正在解析歌曲ID: ${widget.songId}');

      if (maidataContent != null && maidataContent.isNotEmpty) {
        // 日志：输出原始maidata内容长度
        debugPrint('[MaidataDecode] maidata内容长度: ${maidataContent.length}');

        MaidataData maidata = MaidataDecodeUtil.decode(maidataContent);
        final playbackFile = SimaiFile(maidataContent);

        // 日志：输出解析后的chart数量
        debugPrint('[MaidataDecode] 解析出 ${maidata.charts.length} 个chart');

        Map<int, List<int>> newNoteCounts = {};
        Map<int, List<int>> newBreakCounts = {};
        final newProtectionStats = <int, NoteStats>{};
        Map<int, String> newBpmByDiffIndex = {};
        final newBpmChanges = <int, List<double>>{};
        final newInotes = <int, String>{};
        for (ChartData chart in maidata.charts) {
          // 难度索引转换：maidata的difficultyIndex是1-6，对应界面显示的0-4（跳过EASY）
          int index = chart.difficultyIndex - 2; // 转换为0-4

          // 日志：输出每个chart的详细信息
          debugPrint(
              '[MaidataDecode] chart[$index] difficultyIndex=${chart.difficultyIndex}, stats=${chart.stats}, breakStats=${chart.breakStats}');

          final inote = playbackFile.getValue('inote_${chart.difficultyIndex}') ??
              chart.inote;
          final changes = ChartBpmInfo.parse(inote);
          final bpm = _formatBpmRange(changes);
          debugPrint(
              '[MaidataDecode] chart[$index] inoteLength=${chart.inote.length}, bpm=$bpm');
          if (inote.isNotEmpty && index >= 0 && index <= 5) {
            // UTAGE 的 inote_7 对应详情页的第一个难度槽。
            final slots = [index, if (_isUtageSong && index == 5) 0];
            for (final slot in slots) {
              newInotes[slot] = inote;
              if (bpm != null) {
                newBpmByDiffIndex[slot] = bpm;
                newBpmChanges[slot] = changes;
              }
            }
          }

          if (chart.stats != null) {
            NoteStats stats = chart.stats!;
            debugPrint(
                '[MaidataDecode] chart[$index] tap=${stats.tap}, hold=${stats.hold}, slide=${stats.slide}, touch=${stats.touch}, break=${stats.breakNote}');
          }

          if (chart.breakStats != null) {
            BreakStats breakStats = chart.breakStats!;
            debugPrint(
                '[MaidataDecode] chart[$index] trueZettaiTap=${breakStats.trueZettaiTap}, trueZettaiHold=${breakStats.trueZettaiHold}, protectedZettai=${breakStats.protectedZettai}, star=${breakStats.star}');
          }

          if (index >= 0 && index <= 5 && chart.stats != null) {
            NoteStats stats = chart.stats!;
            newProtectionStats[index] = stats;
            newNoteCounts[index] = [
              stats.tap,
              stats.hold,
              stats.slide,
              stats.touch,
              stats.breakNote,
            ];
            // 特殊处理 UTAGE 歌曲：只有一个难度(index=0)，但 maidata 中是 index=5
            if (_isUtageSong && index == 5) {
              newProtectionStats[0] = stats;
              newNoteCounts[0] = [
                stats.tap,
                stats.hold,
                stats.slide,
                stats.touch,
                stats.breakNote,
              ];
            }
          }
          if (index >= 0 && index <= 5 && chart.breakStats != null) {
            BreakStats breakStats = chart.breakStats!;
            newBreakCounts[index] = [
              breakStats.trueZettaiTap,
              breakStats.trueZettaiHold,
              breakStats.protectedZettai,
              breakStats.star,
            ];
            // 特殊处理 UTAGE 歌曲：只有一个难度(index=0)，但 maidata 中是 index=5
            if (_isUtageSong && index == 5) {
              newBreakCounts[0] = [
                breakStats.trueZettaiTap,
                breakStats.trueZettaiHold,
                breakStats.protectedZettai,
                breakStats.star,
              ];
            }
          }
        }

        final rawWholeBpm =
            double.tryParse((playbackFile.getValue('wholebpm') ?? '').trim());
        final parsedWholeBpm = rawWholeBpm != null && rawWholeBpm > 0
            ? rawWholeBpm
            : (maidata.wholeBpm > 0 ? maidata.wholeBpm.toDouble() : null);

        // 更新状态并刷新界面
        if (maidata.fixedOptions.isNotEmpty ||
            newNoteCounts.isNotEmpty ||
            newBreakCounts.isNotEmpty ||
            newInotes.isNotEmpty ||
            parsedWholeBpm != null ||
            maidata.charts.isNotEmpty) {
          final patchedSongData = _applyMaidataFieldFallbacks(
            maidata,
            parsedWholeBpm,
            newBpmChanges,
            newNoteCounts,
          );
          _updateCoalesced(() {
            _fixedOptions = maidata.fixedOptions;
            _maidataNoteCounts = newNoteCounts;
            _maidataBreakCounts = newBreakCounts;
            _maidataProtectionStats = newProtectionStats;
            _maidataBpmByDiffIndex = newBpmByDiffIndex;
            _maidataBpmChangesByDiffIndex = newBpmChanges;
            _maidataWholeBpm = parsedWholeBpm;
            _maidataInoteByDiffIndex = newInotes;
            if (patchedSongData != null) {
              _songData = patchedSongData;
            }
            _maidataDecodedSuccessfully = true;
          });
        }
      } else {
        // 严格按 widget.songId 命中失败就不再尝试其它 shortId / title 顶替，
        // 让 SongInfoPage 的 songId 与 maidata.txt 的 &shortid= 严格一一对应。
        debugPrint(
            '[MaidataDecode] 严格查询失败, songId=${widget.songId}，不再使用 short_id 或 title 顶替');
      }
    } catch (e) {
      // 获取失败保留原来的统计兜底，不打断详情页。
      debugPrint('[MaidataDecode] 加载歌曲 ${widget.songId} 的统计失败: $e');
    }
  }

  double _parseMaidataLevelToDs(String raw) {
    final match =
        RegExp(r'^(\d+(?:\.\d+)?)\s*\??$').firstMatch(raw.trim());
    if (match == null) return 0;
    final parsed = double.tryParse(match.group(1)!);
    return parsed != null && parsed.isFinite && parsed > 0 ? parsed : 0;
  }

  bool _isPlaceholderLevelText(String raw) {
    final text = raw.trim();
    return text.isEmpty ||
        text == '-' ||
        text == '0' ||
        text == '0?' ||
        text == '0.0' ||
        text == '0.0?';
  }

  String _formatLevelFromDs(double ds, {required bool isUtage}) {
    final whole = (ds + 1e-9).floor();
    final plus = (ds - whole) >= 0.55 ? '+' : '';
    return isUtage ? '$whole$plus?' : '$whole$plus';
  }

  /// 用 maidata 元数据原地构造补全后的 _songData 副本，仅填补缺失/占位字段。
  Map<String, dynamic>? _applyMaidataFieldFallbacks(
    MaidataData maidata,
    double? wholeBpm,
    Map<int, List<double>> bpmChanges,
    Map<int, List<int>> noteCounts,
  ) {
    final source = _songData;
    if (source == null) return null;

    var changed = false;
    final nextSong = Map<String, dynamic>.from(source);
    final rawBasic = source['basic_info'];
    final nextBasic = rawBasic is Map
        ? Map<String, dynamic>.from(rawBasic)
        : <String, dynamic>{};

    final rawBpm = nextBasic['bpm'];
    final currentBpm =
        rawBpm is num ? rawBpm.toDouble() : double.tryParse('$rawBpm') ?? 0;
    if (!currentBpm.isFinite || currentBpm <= 0) {
      double? fallbackBpm =
          wholeBpm != null && wholeBpm > 0 ? wholeBpm : null;
      if (fallbackBpm == null) {
        final activeChanges = bpmChanges[_currentDiffIndex];
        if (activeChanges != null && activeChanges.isNotEmpty) {
          fallbackBpm = activeChanges.first;
        } else {
          for (final list in bpmChanges.values) {
            if (list.isNotEmpty && list.first > 0) {
              fallbackBpm = list.first;
              break;
            }
          }
        }
      }
      if (fallbackBpm != null && fallbackBpm.isFinite && fallbackBpm > 0) {
        nextBasic['bpm'] = fallbackBpm.round();
        changed = true;
      }
    }

    final currentArtist = nextBasic['artist']?.toString().trim() ?? '';
    if (currentArtist.isEmpty && maidata.artist.trim().isNotEmpty) {
      nextBasic['artist'] = maidata.artist.trim();
      changed = true;
    }

    final isUtage = _isUtageSong;
    final rawDsList = source['ds'] is List ? source['ds'] as List : const [];
    final rawLevelList =
        source['level'] is List ? source['level'] as List : const [];
    final rawChartsList =
        source['charts'] is List ? source['charts'] as List : const [];

    final nextDs = List<dynamic>.from(rawDsList);
    final nextLevels = List<dynamic>.from(rawLevelList);
    final nextCharts = [
      for (final item in rawChartsList)
        item is Map ? Map<String, dynamic>.from(item) : item,
    ];

    final chartByDiffIndex = <int, ChartData>{
      for (final c in maidata.charts) c.difficultyIndex: c,
    };

    ChartData? resolveMaidataChartForSlot(int slot) {
      if (isUtage) {
        final chartCount = math.max(nextDs.length, nextCharts.length);
        if (chartCount <= 1 && slot == 0) {
          return chartByDiffIndex[7] ??
              chartByDiffIndex[5] ??
              chartByDiffIndex[2];
        }
        if (chartCount == 2) {
          if (slot == 0) return chartByDiffIndex[2] ?? chartByDiffIndex[7];
          if (slot == 1) return chartByDiffIndex[3] ?? chartByDiffIndex[7];
        }
        return chartByDiffIndex[slot + 2] ?? chartByDiffIndex[7];
      }
      return chartByDiffIndex[slot + 2];
    }

    final slotCount = math.max(
      nextDs.length,
      math.max(nextLevels.length, nextCharts.length),
    );
    for (int slot = 0; slot < slotCount; slot++) {
      final maiChart = resolveMaidataChartForSlot(slot);

      double effectiveDs = 0;
      if (slot < nextDs.length) {
        final raw = nextDs[slot];
        effectiveDs =
            raw is num ? raw.toDouble() : double.tryParse('$raw') ?? 0;
        if ((!effectiveDs.isFinite || effectiveDs <= 0) && maiChart != null) {
          final parsedDs = _parseMaidataLevelToDs(maiChart.level);
          if (parsedDs > 0) {
            nextDs[slot] = parsedDs;
            effectiveDs = parsedDs;
            changed = true;
          }
        }
      }

      if (slot < nextLevels.length) {
        final rawLv = nextLevels[slot]?.toString() ?? '';
        if (_isPlaceholderLevelText(rawLv)) {
          if (effectiveDs > 0) {
            nextLevels[slot] =
                _formatLevelFromDs(effectiveDs, isUtage: isUtage);
            changed = true;
          } else if (maiChart != null &&
              !_isPlaceholderLevelText(maiChart.level)) {
            nextLevels[slot] = maiChart.level.trim();
            changed = true;
          }
        }
      }

      if (slot < nextCharts.length && nextCharts[slot] is Map) {
        final chartMap = nextCharts[slot] as Map<String, dynamic>;
        final rawCharter = chartMap['charter']?.toString().trim() ?? '';
        if (rawCharter.isEmpty || rawCharter == '-') {
          final maiCharter = maiChart?.charter.trim() ?? '';
          final fallbackCharter =
              (maiCharter.isNotEmpty && maiCharter != '-')
                  ? maiCharter
                  : (isUtage && slot == 0 && maidata.defaultCharter.isNotEmpty
                      ? maidata.defaultCharter
                      : '');
          if (fallbackCharter.isNotEmpty) {
            chartMap['charter'] = fallbackCharter;
            changed = true;
          }
        }

        final maiNotes = noteCounts[slot];
        final rawNotes = chartMap['notes'];
        final allNotesZero = rawNotes is! List ||
            rawNotes.every((n) => (n is num ? n : int.tryParse('$n') ?? 0) <= 0);
        if (allNotesZero &&
            maiNotes != null &&
            maiNotes.any((count) => count > 0)) {
          chartMap['notes'] = List<int>.from(maiNotes);
          changed = true;
        }
      }
    }

    if (!changed) return null;
    nextSong['basic_info'] = nextBasic;
    nextSong['ds'] = nextDs;
    nextSong['level'] = nextLevels;
    nextSong['charts'] = nextCharts;
    return nextSong;
  }

  String _formatBpm(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  String _defaultBpm(dynamic basicInfo) {
    final value = basicInfo is Map ? basicInfo['bpm'] : null;
    if (value is num && value.isFinite && value > 0) {
      return _formatBpm(value.toDouble());
    }
    final whole = _maidataWholeBpm;
    if (whole != null && whole.isFinite && whole > 0) {
      return _formatBpm(whole);
    }
    final changes = _maidataBpmChangesByDiffIndex[_currentDiffIndex];
    if (changes != null && changes.isNotEmpty && changes.first > 0) {
      return _formatBpm(changes.first);
    }
    return '-';
  }

  bool get _hasBpmChanges =>
      (_maidataBpmChangesByDiffIndex[_currentDiffIndex] ?? const <double>[])
          .toSet()
          .length >
      1;

  /// 无变速时导出曲库默认值；有变速时同时标明当前谱面的范围与基准值。
  String _exportBpm(dynamic basicInfo) {
    final defaultBpm = _defaultBpm(basicInfo);
    return _hasBpmChanges
        ? '${context.featureText(_bpmRangeLabel)}: ${_displayBpm(basicInfo)}\n${context.featureText(_defaultBpmLabel)}: $defaultBpm'
        : _displayBpmWithBase(basicInfo);
  }

  String? _formatBpmRange(List<double> changes) {
    final values = changes.toSet().toList()..sort();
    if (values.isEmpty) return null;
    return values.length == 1
        ? _formatBpm(values.single)
        : '${_formatBpm(values.first)}-${_formatBpm(values.last)}';
  }

  Widget _valueWithDirection(String text, int? direction,
      {BuildContext? displayContext}) {
    final scheme = Theme.of(displayContext ?? context).colorScheme;
    final arrow = direction == null
        ? ''
        : direction > 0
            ? '↑'
            : direction < 0
                ? '↓'
                : '→';
    return Text.rich(
        TextSpan(children: [
          TextSpan(
              text: text,
              style: AppTheme.number(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface)),
          if (arrow.isNotEmpty)
            TextSpan(
                text: ' $arrow',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: direction! > 0
                        ? Colors.redAccent
                        : direction < 0
                            ? Colors.blueAccent
                            : scheme.onSurfaceVariant)),
        ]),
        // 按箭头的字号固定行高：没有箭头的首个值也和带箭头的值落在同一基线上。
        strutStyle: const StrutStyle(fontSize: 16, forceStrutHeight: true),
        maxLines: 1,
        overflow: TextOverflow.ellipsis);
  }

  String _displayBpm(dynamic basicInfo) {
    return _maidataBpmByDiffIndex[_currentDiffIndex] ??
        _defaultBpm(basicInfo);
  }

  /// 基础信息里的 BPM：只有一个且和基准不同时写成「谱面值(基准 基准值)」；
  /// 有变速时写成「最小值-最大值(基准值)」，例如 90-163(163)。
  String _displayBpmWithBase(dynamic basicInfo) {
    final bpm = _displayBpm(basicInfo);
    final base = _defaultBpm(basicInfo);
    if (_hasBpmChanges) return '$bpm($base)';
    return bpm == base
        ? bpm
        : context.l10n.flowP0BaseP1((bpm).toString(), (base).toString());
  }

  // 服务端没有时长时，由客户端读取音源并上报解析结果。
  Future<void> _loadReferenceDuration() async {
    if (!mounted || _isStaleSongLoad || _referenceDurationLoading) return;
    final songId = widget.songId;
    _updateCoalesced(() => _referenceDurationLoading = true);
    int? seconds;
    try {
      try {
        seconds = await SongInfoService.fetchReferenceDuration(songId);
      } catch (error) {
        debugPrint('加载参考时长失败: $error');
      }
      if (seconds != null || !mounted || _isStaleSongLoad) return;

      seconds = await SongInfoService.parseReferenceDuration(songId);
      if (seconds != null) {
        unawaited(SongInfoService.reportReferenceDuration(songId, seconds));
      }
    } catch (error) {
      debugPrint('解析参考时长失败: $error');
    } finally {
      if (mounted && !_isStaleSongLoad) {
        _updateCoalesced(() {
          _referenceDurationSeconds = seconds;
          _referenceDurationLoading = false;
        });
      }
    }
  }

  // 格式化参考时长显示
  String _formatReferenceDuration() {
    if (_referenceDurationSeconds == null) {
      return _referenceDurationLoading ? '...' : '-';
    }
    final minutes = _referenceDurationSeconds! ~/ 60;
    final seconds = _referenceDurationSeconds! % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// 国服首次上线日期与解禁状态。落雪的日期与锁定按谱面记录：同一首歌的 ST、DX 谱
  /// 上线时间与解禁状态可能不同，取当前谱面类型里最早的上线日期与对应锁定状态。
  Future<void> _loadCnReleaseDate() async {
    try {
      final rawId = int.tryParse(widget.songId);
      if (rawId == null) return;
      final entity = await LuoXueSongsManager().getLuoXueSongs();
      if (entity == null) return;
      // 水鱼 DX 谱的 ID 是 1xxxx，落雪同一首歌不加这个前缀。
      final lxnsId = rawId >= 10000 && rawId < 100000 ? rawId - 10000 : rawId;
      for (final song in entity.songs) {
        if (song.id != lxnsId) continue;
        final difficulties = song.difficulties;
        final isUtage = _isUtageSong;
        final utageCharts = difficulties.utage ?? const [];
        final isLuoXueBuddy =
            isUtage && utageCharts.any((u) => u.isBuddy == true);
        final standardOrDxCharts = _songData?['type'] == 'DX'
            ? (difficulties.dx ?? const [])
            : (difficulties.standard ?? const []);
        final hasTypeCharts =
            isUtage ? utageCharts.isNotEmpty : standardOrDxCharts.isNotEmpty;
        final Iterable<String?> dates = isUtage
            ? utageCharts.map((d) => d.releaseDate)
            : standardOrDxCharts.map((d) => d.releaseDate);
        final sorted = dates
            .whereType<String>()
            .where((d) => d.isNotEmpty)
            .toList()
          ..sort();
        // 宴谱各谱面没有难度序号，统一按最早的日期判断
        final byLevel = <int, String>{
          if (!isUtage)
            for (final d in standardOrDxCharts)
              if ((d.releaseDate ?? '').isNotEmpty) d.difficulty: d.releaseDate!,
        };
        final cnSongLocked = isUtage
            ? (song.locked == true || utageCharts.any((u) => u.locked == true))
            : song.locked == true;
        final cnChartLocked = <int, bool>{
          if (!isUtage)
            for (final d in standardOrDxCharts)
              d.difficulty: d.locked == true,
        };
        final rawMap = song.map?.trim();
        final cnMap = (rawMap != null && rawMap.isNotEmpty) ? rawMap : null;
        if (mounted && (sorted.isNotEmpty || hasTypeCharts)) {
          _updateCoalesced(() {
            if (sorted.isNotEmpty) {
              _cnReleaseDate = sorted.first;
              _cnChartReleaseDates = byLevel;
            }
            if (hasTypeCharts) {
              _cnSongLocked = cnSongLocked;
              _isLuoXueBuddy = isLuoXueBuddy;
              _cnChartLockedByDiff = cnChartLocked;
              _cnUnlockMap = cnMap;
            } else if (isLuoXueBuddy) {
              _isLuoXueBuddy = true;
            }
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('[SongInfoPage] 读取国服上线日期失败: $e');
    }
  }

  /// 读取自家服务端结构化的国服解禁条件明细。
  Future<void> _loadCnUnlockInfo() async {
    try {
      final info = await SongUnlockService().getUnlockInfo(widget.songId);
      if (!mounted || _isStaleSongLoad) return;
      if (info != null) {
        _updateCoalesced(() => _cnUnlockInfo = info);
      }
    } catch (e) {
      debugPrint('[SongInfoPage] 读取国服解禁明细失败: $e');
    }
  }

  // 格式化首次上线日期显示（"20190711" → "2019-07-11"）
  Future<void> _loadUniInfo() async {
    try {
      final lookup = await UnionManager().getLookup();
      if (lookup.isEmpty) {
        debugPrint('[SongInfoPage] union uni 缓存为空');
        return;
      }

      // 按照 CoverUtil 的曲绘路径规则生成候选 ID 列表
      final rawId = widget.songId;
      final candidates = <String>{
        rawId,
        CoverUtil.buildCoverPath(rawId)
            .replaceAll(RegExp(r'assets/cover/|\.webp'), ''),
        CoverUtil.getLocalCoverPath(rawId)
            .replaceAll(RegExp(r'assets/cover/|\.webp'), ''),
        CoverUtil.getLocalCoverPathRetry1(rawId)
            .replaceAll(RegExp(r'assets/cover/|\.webp'), ''),
        CoverUtil.getLocalCoverPathRetry2(rawId)
            .replaceAll(RegExp(r'assets/cover/|\.webp'), ''),
      }.where((id) => id.isNotEmpty && id != '0').toList();

      String? foundId;
      for (final tryId in candidates) {
        if (lookup.containsKey(tryId)) {
          foundId = tryId;
          break;
        }
      }

      if (foundId != null) {
        final info = lookup[foundId]!;
        if (mounted) {
          _updateCoalesced(() {
            _unionFrom = info.from;
            final dxFrom = info.dxFrom;
            _unionDxFrom = dxFrom != null && dxFrom.isNotEmpty
                ? dxFrom
                : (info.hasSd ? null : info.from);
          });
        }
        debugPrint(
            '[SongInfoPage] 通过 $foundId 找到 union 数据 (cn=${info.cn}, jp=${info.jp})');

        // 合并 union albums 到歌曲别名列表并去重
        if (info.albums.isNotEmpty && _songData != null) {
          final title = _songData!['basic_info']['title'] ?? '';
          if (title.isNotEmpty) {
            final aliasMgr = SongAliasManager.instance;
            final existing = Set<String>.from(aliasMgr.aliases[title] ?? []);
            final added = <String>[];
            for (final album in info.albums) {
              if (album.isNotEmpty && existing.add(album)) {
                added.add(album);
              }
            }
            if (added.isNotEmpty) {
              aliasMgr.aliases[title] = existing.toList();
              debugPrint(
                  '[SongInfoPage] 从 union albums 补充 ${added.length} 个别名: $added');
            }
          }
        }
      } else {
        debugPrint('[SongInfoPage] 未找到 union 数据, 候选ID: $candidates');
      }
    } catch (e) {
      debugPrint('[SongInfoPage] 加载 union uni 信息失败: $e');
    }
  }

  String _formatReleaseDate(String raw) {
    if (raw.isEmpty) return context.l10n.flowUnknown;
    // 支持 YYYYMMDD 格式
    if (raw.length == 8) {
      try {
        final year = raw.substring(0, 4);
        final month = raw.substring(4, 6);
        final day = raw.substring(6, 8);
        return '$year-$month-$day';
      } catch (_) {
        return raw;
      }
    }
    return raw;
  }

  // 获取音符数量，优先使用Maidata解析的结果
  List<int> _getNoteCounts(Map<String, dynamic> currentChart) {
    // 优先使用Maidata解析的物量统计
    if (_maidataNoteCounts.containsKey(_currentDiffIndex)) {
      List<int> counts = _maidataNoteCounts[_currentDiffIndex]!;
      // 检查是否所有值都为0（可能是解析失败）
      bool allZero = counts.every((count) => count == 0);
      if (!allZero) {
        return counts;
      }
    }

    // 否则使用默认的notes数据
    List<int> notes = List.filled(5, 0);
    List<dynamic> chartNotes = currentChart['notes'];
    notes[0] = chartNotes.length > 0
        ? (chartNotes[0] is int
            ? chartNotes[0]
            : int.tryParse(chartNotes[0].toString()) ?? 0)
        : 0;
    notes[1] = chartNotes.length > 1
        ? (chartNotes[1] is int
            ? chartNotes[1]
            : int.tryParse(chartNotes[1].toString()) ?? 0)
        : 0;
    notes[2] = chartNotes.length > 2
        ? (chartNotes[2] is int
            ? chartNotes[2]
            : int.tryParse(chartNotes[2].toString()) ?? 0)
        : 0;
    if (chartNotes.length > 4) {
      notes[3] = chartNotes[3] is int
          ? chartNotes[3]
          : int.tryParse(chartNotes[3].toString()) ?? 0;
      notes[4] = chartNotes[4] is int
          ? chartNotes[4]
          : int.tryParse(chartNotes[4].toString()) ?? 0;
    } else if (chartNotes.length > 3) {
      notes[4] = chartNotes[3] is int
          ? chartNotes[3]
          : int.tryParse(chartNotes[3].toString()) ?? 0;
    }
    return notes;
  }

  // 获取用户最佳成绩
  Map<String, dynamic>? _getUserBestRecord() {
    final local = _getLocalUserBestRecord(_currentDiffIndex);
    if (local != null) return local;
    if (CurrentDataSourceNotifier.instance.value != RefreshDataSource.awmc) {
      return null;
    }
    final known = _awmcUtageRecords[_currentDiffIndex];
    if (known != null) return known;
    final levels = _songData?['level'];
    if (levels is List && levels.length == 1 && _currentDiffIndex == 0) {
      return _awmcUtageRecords[ChartDifficulty.awmcUtage] ??
          _awmcUtageRecords[ChartDifficulty.utage];
    }
    return null;
  }

  Map<String, dynamic>? _getLocalUserBestRecord(int levelIndex) {
    if (_userData == null || _songData == null) return null;

    final records = _userData!['records'];
    if (records is! List) return null;

    final songId = int.tryParse(widget.songId);
    for (final record in records.whereType<Map<String, dynamic>>()) {
      if (int.tryParse(record['song_id'].toString()) == songId &&
          int.tryParse(record['level_index'].toString()) == levelIndex) {
        return record;
      }
    }
    return null;
  }

  void _clearAwmcUtageScore() {
    _awmcUtageGeneration++;
    _awmcUtageLookup = null;
    _awmcUtageLoading = false;
    _awmcUtageFailed = false;
    _awmcUtageRecords = const {};
  }

  void _refreshAwmcUtageScore({bool retry = false}) {
    unawaited(_loadAwmcUtageScore(retry: retry));
  }

  Future<void> _loadAwmcUtageScore({required bool retry}) async {
    final songId = int.tryParse(widget.songId);
    if (_isLoading ||
        _songData == null ||
        songId == null ||
        AwmcIdMap.fromSongId(songId)?.kind != AwmcChartKind.utage ||
        CurrentDataSourceNotifier.instance.value != RefreshDataSource.awmc ||
        List.generate(_availableDifficultyCount, _getLocalUserBestRecord)
            .every((record) => record != null)) {
      if (_awmcUtageLookup != null) _update(_clearAwmcUtageScore);
      return;
    }
    final revision = AccountStore.revision.value;
    final songGeneration = _songGeneration;
    final accounts = await AccountStore.loadAll();
    if (!mounted ||
        revision != AccountStore.revision.value ||
        songGeneration != _songGeneration ||
        CurrentDataSourceNotifier.instance.value != RefreshDataSource.awmc) {
      return;
    }
    final qq = accounts[RefreshDataSource.awmc.key]?.id.trim() ?? '';
    if (!AwmcNetSongService.isQq(qq)) {
      if (_awmcUtageLookup != null) _update(_clearAwmcUtageScore);
      return;
    }
    final lookup = (qq: qq, songId: songId);
    if (_awmcUtageLookup == lookup && (!retry || _awmcUtageLoading)) return;
    _update(() {
      _clearAwmcUtageScore();
      _awmcUtageLookup = lookup;
      _awmcUtageLoading = true;
    });
    final request = _awmcUtageGeneration;
    try {
      final records = await AwmcNetSongService.utageRecords(qq, songId);
      if (!mounted || request != _awmcUtageGeneration) return;
      _update(() => _awmcUtageRecords = records);
    } on Exception {
      if (mounted && request == _awmcUtageGeneration) {
        _update(() => _awmcUtageFailed = true);
      }
    } finally {
      if (mounted && request == _awmcUtageGeneration) {
        _update(() => _awmcUtageLoading = false);
      }
    }
  }

  // 获取当前选定数据源的谱面标签分组（自定义标签在下方单独展示）
  Map<String, List<dynamic>> _getTagsByGroup() {
    if (_tagSource == SongDetailTagSource.dxrating) {
      final grouped = <String, List<dynamic>>{
        '配置': [],
        '评价': [],
        '难度': [],
      };
      final entity = _dxRatingTagsEntity;
      final data = _songData;
      if (entity == null || data == null) return grouped;
      final basicInfo = data['basic_info'];
      final songTitle =
          (basicInfo is Map ? basicInfo['title']?.toString() : null) ?? '';
      final songType = data['type']?.toString() ?? '';
      final sheetType = ChartDifficulty.isUtageSong(
        widget.songId,
        type: songType,
      )
          ? 'utage'
          : (songType == 'DX' ? 'dx' : 'std');
      final sheetDifficulty =
          ChartDifficulty.apiNameOf(_currentDiffIndex, fallback: 'master');
      final tagById = {for (final tag in entity.tags) tag.id: tag};
      final seen = <int>{};
      for (final item in entity.tagSongs) {
        if (item.songId != songTitle ||
            item.sheetType != sheetType ||
            item.sheetDifficulty != sheetDifficulty) {
          continue;
        }
        if (!seen.add(item.tagId)) continue;
        final tag = tagById[item.tagId];
        if (tag == null) continue;
        final groupName = switch (tag.groupId) {
          2 => '难度',
          3 => '评价',
          _ => '配置',
        };
        grouped[groupName]!.add({
          'id': tag.id,
          'name': tag.localizedName.zhHans,
          'description': tag.localizedDescription.zhHans,
          'source': 'https://dxrating.net/',
        });
      }
      return grouped;
    }

    final awmc = _awmcChartTags;
    if (awmc != null &&
        awmc.isNotEmpty &&
        _awmcTagChartKey ==
            AwmcChartTagService.chartKey(widget.songId, _currentDiffIndex)) {
      return awmc;
    }
    return {
      '配置': [],
      '评价': [],
      '难度': [],
    };
  }

  // 根据难度索引获取强调颜色
  Color _getAccentColor(int diffIndex, Brightness brightness) {
    // 检查难度数量
    int difficultyCount = 0;
    if (_songData != null && _songData!['level'] != null) {
      difficultyCount = _songData!['level'].length;
    }

    // 宴会场曲目（兼容 6 位与 8 位静态 ID）统一使用粉色主题
    if (_isUtageSong) {
      return AppColors.utageAccent(brightness: brightness);
    }

    // 对于只有1或2个难度的歌曲，所有难度的背景全部采用粉色
    if (difficultyCount <= 2) {
      return AppColors.difficultyForegroundByIndex(3,
          brightness: brightness); // Master
    }

    return AppColors.difficultyForegroundByIndex(diffIndex,
        brightness: brightness);
  }

  /// 计算单曲 Rating，委托给 [RatingFormula.singleChartRa]。
  int _calculateSingleRating(
    double difficulty,
    double completion, {
    String? fc,
    bool? isAp,
  }) =>
      RatingFormula.singleChartRa(
        difficulty,
        completion,
        fc: fc,
        isAp: isAp,
      );

  // 获取Break统计显示值，maidata解析失败时使用兜底方案
  String _getBreakCountDisplay(int index) {
    // 如果maidata解析成功，优先使用解析结果
    if (_maidataDecodedSuccessfully &&
        _maidataBreakCounts.containsKey(_currentDiffIndex)) {
      List<int> counts = _maidataBreakCounts[_currentDiffIndex]!;
      // 零绝赞谱面也属于有效解析结果，不应退回未知值或旧统计。
      if (index >= 0 && index < counts.length) {
        return counts[index].toString();
      }
    }

    // 兜底方案：当前难度没有有效解析结果时
    if (_songData != null) {
      String songType = _songData!['type'] ?? '';
      // ST谱面（type为SD）
      if (songType == 'SD') {
        // 获取当前难度的break音符数量
        int breakCount = 0;
        try {
          final currentChart = _songData!['charts'][_currentDiffIndex];
          if (currentChart != null && currentChart['notes'] != null) {
            List<dynamic> notes = currentChart['notes'];
            // ST谱面（SD类型）的notes数组只有4个元素，break在索引3
            // DX谱面的notes数组有5个元素，break在索引4
            int breakIndex = notes.length >= 5 ? 4 : 3;
            if (notes.length > breakIndex) {
              breakCount = notes[breakIndex] is int ? notes[breakIndex] : 0;
            }
          }
        } catch (e) {
          debugPrint('[SongInfoPage] Error getting break count: $e');
        }

        // 真绝赞TAP（index 0）设为总绝赞数量，其余为0
        if (index == 0) {
          return breakCount.toString();
        } else {
          return '0';
        }
      }
    }

    // 默认返回'-'
    return '-';
  }

  /// 安全转换为 double，兼容 String/int/double/num
  double _safeToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  /// 安全转换为 int，兼容 String/int/double/num
  int _safeToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  bool get _isUtageSong => ChartDifficulty.isUtageSong(
        widget.songId,
        type: _songData?['type']?.toString(),
      );

  bool get _isTwoDiffUtage => _isUtageSong && _availableDifficultyCount == 2;

  bool get _isBuddyUtage {
    if (!_isUtageSong) return false;
    final dsLen = (_songData?['ds'] as List?)?.length ?? 0;
    final levelLen = (_songData?['level'] as List?)?.length ?? 0;
    final chartsLen = (_songData?['charts'] as List?)?.length ?? 0;
    return _isTwoDiffUtage ||
        dsLen == 2 ||
        levelLen == 2 ||
        chartsLen == 2 ||
        _isLuoXueBuddy;
  }

  /// 难度切换按钮展示文案：2 个可选难度的宴会场谱面显示 1P / 2P，其余保持常规缩写或 UTAGE。
  String _getDifficultyButtonLabel(int index) {
    if (_isTwoDiffUtage) {
      return index == 0 ? '1P' : '2P';
    }
    final label = _getDiffLabel(index);
    return const {
          'BASIC': 'BAS',
          'ADVANCED': 'ADV',
          'EXPERT': 'EXP',
          'MASTER': 'MAS',
          'Re:MASTER': 'ReM',
        }[label] ??
        label;
  }

  // 获取难度标签
  String _getDiffLabel(int index) {
    // 检查难度数量
    int difficultyCount = 0;
    if (_songData != null && _songData!['level'] != null) {
      difficultyCount = _songData!['level'].length;
    }

    // 宴谱统一使用公共难度名称。
    if (difficultyCount <= 2) {
      return ChartDifficulty.utageLabel;
    }

    // 否则返回原来的标签
    return ChartDifficulty.labelOf(index, fallback: '');
  }

  // 计算maxScore
  int _calculateMaxScore(int songId, int levelIndex) {
    if (_songData == null) return 0;

    // 查找对应的charts
    List<dynamic> charts = _songData!['charts'];
    if (levelIndex < 0 || levelIndex >= charts.length) return 0;

    dynamic chart = charts[levelIndex];
    if (chart['notes'] == null) return 0;

    // 计算maxScore
    List<dynamic> notes = chart['notes'];
    int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
    return notesSum * 3;
  }

  /// 这张谱面的**达成率上限**：普通曲 101%；宴会场（6/8 位 ID）一个曲目里
  /// 有多张子谱、达成率相加，Buddy 宴谱上限 = 202%。
  ///
  /// 口径与「自定义 Best50」一致（见 [maxAchievementFor]），供成绩历史的手动录入校验。
  double _calculateMaxAchievement() {
    final ds = _songData?['ds'];
    final chartCount = _isBuddyUtage ? 2 : (ds is List ? ds.length : 1);
    return maxAchievementFor(
      isUtage: _isUtageSong,
      chartCount: chartCount,
    );
  }

  // 计算最大DX分
  // 当ds数组长度为2时，返回两个难度谱面DX分之和
  // 否则返回当前难度的最大分数
  int _calculateMaxDxScore(int songId, int levelIndex) {
    if (_songData == null) return 0;

    // 检查ds数组长度
    List<dynamic> ds = _songData!['ds'];
    if (ds.length == 2) {
      // 计算两个难度谱面的最大分数之和
      int maxScore1 = _calculateMaxScore(songId, 0);
      int maxScore2 = _calculateMaxScore(songId, 1);
      return maxScore1 + maxScore2;
    } else {
      // 返回当前难度的最大分数
      return _calculateMaxScore(songId, levelIndex);
    }
  }

  // 计算scoreRate
  double _calculateScoreRate(int songId, int levelIndex, int score) {
    int maxScore = _calculateMaxDxScore(songId, levelIndex);
    return maxScore > 0 ? score / maxScore : 0.0;
  }

  // 计算星星等级

  // 计算星星等级的最低DX分和超出部分
  String _calculateStars(int songId, int levelIndex, int score) {
    double scoreRate = _calculateScoreRate(songId, levelIndex, score);

    // 确定星星等级
    if (scoreRate >= 0.99) {
      return '\u2726 6';
    } else if (scoreRate >= 0.98) {
      return '\u2726 5.5';
    } else if (scoreRate >= 0.97) {
      return '\u2726 5';
    } else if (scoreRate >= 0.95) {
      return '\u2726 4';
    } else if (scoreRate >= 0.93) {
      return '\u2726 3';
    } else if (scoreRate >= 0.90) {
      return '\u2726 2';
    } else if (scoreRate >= 0.85) {
      return '\u2726 1';
    } else {
      return '\u2726 0';
    }
  }

  /// 星级文字色：黄 / 橙 / 绿三档。浅色模式下白卡片上用加深的同色相，否则看不清。
  Color _getStarsColor(String stars, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (stars) {
      case '\u2726 6':
      case '\u2726 5.5':
      case '\u2726 5':
        return dark ? Colors.yellow : const Color(0xFFC29100);
      case '\u2726 4':
      case '\u2726 3':
        return dark ? Colors.orange : const Color(0xFFDD7A00);
      case '\u2726 2':
      case '\u2726 1':
        return dark ? Colors.green.shade300 : const Color(0xFF2E9E5B);
      case '\u2726 0':
      default:
        return dark ? Colors.grey.shade400 : Colors.grey.shade700;
    }
  }

  String _calculateStarsBonus(int songId, int levelIndex, int score) {
    int maxScore = _calculateMaxDxScore(songId, levelIndex);
    double scoreRate = score / maxScore;
    dynamic starLevel = 0;
    double minRate = 0.0;

    // 确定当前星星等级和对应的最低达成率
    if (scoreRate >= 0.99) {
      starLevel = 6;
      minRate = 0.99;
    } else if (scoreRate >= 0.98) {
      starLevel = 5.5;
      minRate = 0.98;
    } else if (scoreRate >= 0.97) {
      starLevel = 5;
      minRate = 0.97;
    } else if (scoreRate >= 0.95) {
      starLevel = 4;
      minRate = 0.95;
    } else if (scoreRate >= 0.93) {
      starLevel = 3;
      minRate = 0.93;
    } else if (scoreRate >= 0.90) {
      starLevel = 2;
      minRate = 0.90;
    } else if (scoreRate >= 0.85) {
      starLevel = 1;
      minRate = 0.85;
    } else {
      starLevel = 0;
      minRate = 0.85; // 0星时计算与1星的差距
    }

    // 计算最低DX分（向上取整）
    int minScore = (maxScore * minRate).ceil();
    // 计算超出部分或差距
    int difference = score - minScore;
    String symbol = difference >= 0 ? '+' : '';

    // 0星时显示1星的差距
    dynamic displayStarLevel = starLevel == 0 ? 1 : starLevel;

    return '\u2726 $displayStarLevel $symbol$difference';
  }

  // 计算到下一星级还需要多少分
  String _calculateNextStarDiff(int songId, int levelIndex, int score) {
    int maxScore = _calculateMaxDxScore(songId, levelIndex);
    double scoreRate = score / maxScore;

    // 定义各星级对应的最低达成率
    Map<dynamic, double> starRates = {
      0: 0.85, // 1星最低
      1: 0.85, // 1星
      2: 0.90, // 2星
      3: 0.93, // 3星
      4: 0.95, // 4星
      5: 0.97, // 5星
      5.5: 0.98, // 5.5星
      6: 0.99, // 6星
    };

    // 确定当前星星等级
    dynamic currentStar = 0;
    if (scoreRate >= 0.99) {
      currentStar = 6;
    } else if (scoreRate >= 0.98) {
      currentStar = 5.5;
    } else if (scoreRate >= 0.97) {
      currentStar = 5;
    } else if (scoreRate >= 0.95) {
      currentStar = 4;
    } else if (scoreRate >= 0.93) {
      currentStar = 3;
    } else if (scoreRate >= 0.90) {
      currentStar = 2;
    } else if (scoreRate >= 0.85) {
      currentStar = 1;
    } else {
      currentStar = 0;
    }

    // 确定下一星级
    List<dynamic> starOrder = [0, 1, 2, 3, 4, 5, 5.5, 6];
    int currentIndex = starOrder.indexOf(currentStar);

    // 如果已经是最高星级，显示已满
    if (currentIndex >= starOrder.length - 1) {
      return context.l10n.flow6MaximumReached;
    }

    // 获取下一星级和对应的最低分数
    dynamic nextStar = starOrder[currentIndex + 1];
    double nextRate = starRates[nextStar]!;
    int nextMinScore = (maxScore * nextRate).ceil();

    // 计算还需要多少分
    int diff = nextMinScore - score;

    return '\u2726 $nextStar -$diff';
  }

  // 获取星星颜色。
  //
  // 评级越高越「重」：黄/橙/绿；★ 0 走中性灰（与同行的 `DX分数达成率` label
  // 同样的颜色源 `onSurfaceVariant`，保持浅色模式下能看见）。
  //
  // ⚠️ **0 星这条在浅色模式下专门修了**：
  // 原来写死 `Colors.grey`（=`Colors.grey[500]`=`#9E9E9E`），在 `Colors.white`
  // 的卡片底上几乎看不见；而且 `default` 分支兜底是 `Colors.white` —— 纯白叠
  // 纯白，无论何时都看不见，是个**潜伏 bug**。这里统一改成跟主题走。

  // 获取当前难度的定数
  double _getCurrentDs() {
    if (_songData != null && _songData!['ds'] != null) {
      final dsList = _songData!['ds'] as List<dynamic>;
      if (_currentDiffIndex < dsList.length) {
        return (dsList[_currentDiffIndex] as num).toDouble();
      }
    }
    return 0.0;
  }

  // 格式化时间戳
  String _formatTimestamp(int timestamp) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  // 获取收藏品类型名称
  String _getCollectionTypeName(String type) {
    switch (type) {
      case 'trophies':
        return context.l10n.flowTitleCollectible;
      case 'icons':
        return context.l10n.flowIconCollectible;
      case 'plates':
        return context.l10n.flowPlateCollectible;
      case 'frames':
        return context.l10n.flowFrameCollectible;
      default:
        return context.l10n.flowUnknownType;
    }
  }

  // 获取收藏品类型颜色
  Color _getCollectionTypeColor(String type) {
    final brightness = Theme.of(context).brightness;
    switch (type) {
      case 'trophies':
        return AppColors.warningOrange(brightness);
      case 'icons':
        return AppColors.linkBlue(brightness);
      case 'plates':
        return AppColors.successGreen(brightness);
      case 'frames':
        return Colors.purple; // 语义色，保持不变
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  // 获取标签颜色
  Color _getTagColor(String group) =>
      AppColors.tagGroupBackground(group, Theme.of(context).brightness);

  // 获取标签边框颜色
  Color _getTagBorderColor(String group) =>
      AppColors.tagGroupBorder(group, Theme.of(context).brightness);

  // 获取标签文本颜色
  Color _getTagTextColor(String group) =>
      AppColors.tagGroupText(group, Theme.of(context).brightness);

  /// 本曲是否 extra（宴会场 / maidata 追加 / union 独有）。
  ///
  /// 用于统计和曲目分类；宴谱属于非正曲，但不能据此去掉版本年号。
  bool get _isExtraSong => SongFilterUtil.isExtraRaw(
        songId: widget.songId,
        isExtraFlag: _songData?['is_extra'] == true,
        cids: _songData?['cids'] is List
            ? (_songData!['cids'] as List).cast<dynamic>()
            : null,
      );

  /// 宴谱沿用常规世代名；只有其它追加曲使用不带年号的 extra 版本名。
  bool get _usesExtraVersionName =>
      _isExtraSong &&
      !ChartDifficulty.isUtageSong(widget.songId,
          type: _songData?['type']?.toString());
}
