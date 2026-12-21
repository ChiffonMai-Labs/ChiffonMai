part of 'SongInfoPage.dart';

/// SongInfoPage · 操作：分享 / 导出 / 跳转 / 收藏 / 笔记 / 上传 BV
///
/// 2026-11 从 SongInfoPage.dart 原样拆出（方法体未改，仅 setState → _update）。
extension _SongInfoActions on _SongInfoPageState {
  Future<void> _addToNextPlayQueue() async {
    final basic = _songData?['basic_info'];
    if (basic is! Map) return;
    final levels = _songData?['level'] as List?;
    final constants = _songData?['ds'] as List?;
    final difficultyCount = levels?.length ?? 0;
    final difficultyConstants = constants
            ?.map((value) => value == null ? null : '$value')
            .toList()
            .cast<String?>() ??
        const <String?>[];
    final isUtage = _isUtageSong;
    final difficulties = isUtage
        ? List.generate(
            difficultyCount > 0 ? difficultyCount : 1,
            (index) => NextPlayDifficultyOption(
              index: _isTwoDiffUtage ? index : 0,
              name: _isTwoDiffUtage
                  ? _getDifficultyButtonLabel(index)
                  : ChartDifficulty.utageLabel,
              constant: index < difficultyConstants.length
                  ? difficultyConstants[index]
                  : null,
            ),
          )
        : NextPlayDifficultyOption.standard(
            count: difficultyCount > 0 ? difficultyCount : 5,
            constants: difficultyConstants,
          );
    if (!mounted) return;
    final added = await showNextPlayAddDialog(context,
        songId: widget.songId,
        title: '${basic['title'] ?? ''}',
        artist: '${basic['artist'] ?? ''}',
        type: '${_songData?['type'] ?? 'SD'}',
        coverId: int.tryParse(widget.songId),
        difficulties: difficulties,
        maxAchievement: _calculateMaxAchievement());
    if (mounted && added)
      AppToast.show(context.l10n.flowAddedToPlayNext,
          tone: AppToastTone.success);
  }

  // 请求存储权限
  Future<PermissionStatus> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      PermissionStatus storageStatus = await Permission.storage.status;
      PermissionStatus photosStatus = await Permission.photos.status;
      PermissionStatus videosStatus = await Permission.videos.status;

      if (storageStatus.isGranted ||
          photosStatus.isGranted ||
          videosStatus.isGranted) {
        return PermissionStatus.granted;
      }

      Map<Permission, PermissionStatus> statuses = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
      ].request();

      bool storageGranted = statuses[Permission.storage]?.isGranted ?? false;
      bool photosGranted = statuses[Permission.photos]?.isGranted ?? false;
      bool videosGranted = statuses[Permission.videos]?.isGranted ?? false;

      return (storageGranted || photosGranted || videosGranted)
          ? PermissionStatus.granted
          : PermissionStatus.denied;
    } else {
      PermissionStatus status = await Permission.storage.request();
      return status;
    }
  }

  Future<Widget> _buildScoreSharePreview({
    required ExportImageTheme theme,
    required Map<String, dynamic> userRecord,
    required Map<String, dynamic> basicInfo,
    required List<dynamic> levels,
    required BuildContext context,
  }) async {
    final songId = widget.songId;
    final songType = _songData!['type'] ?? 'SD';
    final levelStr = (levels[_currentDiffIndex] ?? '').toString();
    final achievements = _safeToDouble(userRecord['achievements']);
    final ra = _safeToInt(userRecord['ra']);
    final dxScore = _safeToInt(userRecord['dxScore']);
    final charts = _songData!['charts'] as List?;
    final currentChart =
        charts != null && _currentDiffIndex < charts.length
            ? charts[_currentDiffIndex]
            : null;
    final charter = currentChart is Map
        ? currentChart['charter']?.toString()
        : null;
    return SongScoreShareService.buildPreviewWidget(
      theme: theme,
      context: context,
      songId: songId,
      songTitle: basicInfo['title']?.toString() ?? '',
      artist: basicInfo['artist']?.toString() ?? '',
      songType: songType.toString(),
      levelIndex: _currentDiffIndex,
      levelStr: levelStr,
      ds: _safeToDouble(_songData!['ds'] != null &&
              (_songData!['ds'] as List).length > _currentDiffIndex
          ? (_songData!['ds'] as List)[_currentDiffIndex]
          : 0.0),
      genre: basicInfo['genre']?.toString() ?? '',
      bpm: _safeToInt(basicInfo['bpm']),
      bpmText: _displayBpm(basicInfo),
      charter: charter,
      achievements: achievements,
      ra: ra,
      dxScore: dxScore,
      maxDxScore: _calculateMaxDxScore(int.parse(songId), _currentDiffIndex),
      fc: userRecord['fc']?.toString() ?? '',
      fs: userRecord['fs']?.toString() ?? '',
      rawRate: userRecord['rate']?.toString() ?? '',
    );
  }

  // 导出成绩分享卡片
  Future<void> _shareScoreCard({
    required Map<String, dynamic> userRecord,
    required Map<String, dynamic> basicInfo,
    required List<dynamic> levels,
  }) async {
    final quality = await ExportQualitySelector.show(context,
        estimatedPngSize: ImageEncodeUtil.estimatePngSize(
            songCount: 1, hasHeader: false, cardsPerRow: 1),
        exportingLabel: context.l10n.flowChartScoreCard,
        previewBuilder: (previewContext, previewQuality) =>
            _buildScoreSharePreview(
              theme: previewQuality.theme,
              context: previewContext,
              userRecord: userRecord,
              basicInfo: basicInfo,
              levels: levels,
            ));
    if (quality == null) return;

    try {
      // 获取数据（安全类型转换，处理API可能返回String的情况）
      final songId = widget.songId;
      final songTitle = basicInfo['title'] ?? '';
      final artist = basicInfo['artist'] ?? '';
      final songType = _songData!['type'] ?? 'SD';
      final levelStr = (levels[_currentDiffIndex] ?? '').toString();
      final achievements = _safeToDouble(userRecord['achievements']);
      final ra = _safeToInt(userRecord['ra']);
      final dxScore = _safeToInt(userRecord['dxScore']);
      final maxDxScore = _calculateMaxDxScore(
        int.parse(songId),
        _currentDiffIndex,
      );
      final fc = userRecord['fc'] ?? '';
      final fs = userRecord['fs'] ?? '';
      final rawRate = userRecord['rate'] ?? '';
      final genre = basicInfo['genre'] ?? '';
      final bpm = _safeToInt(basicInfo['bpm']);
      final ds = _safeToDouble(_songData!['ds'] != null &&
              (_songData!['ds'] as List).length > _currentDiffIndex
          ? (_songData!['ds'] as List)[_currentDiffIndex]
          : 0.0);

      // 调用导出服务
      final levelIndex = _currentDiffIndex;
      final charts = _songData!['charts'] as List?;
      final currentChart =
          charts != null && levelIndex < charts.length
              ? charts[levelIndex]
              : null;
      final charter = currentChart is Map
          ? currentChart['charter']?.toString()
          : null;
      final bpmText = _displayBpm(basicInfo);
      BackgroundExport.run(
        label: context.l10n.flowScoreShareCard,
        task: (exportContext) => SongScoreShareService.convertToImage(
          exportContext,
          songId: songId,
          songTitle: songTitle,
          artist: artist,
          songType: songType,
          levelIndex: levelIndex,
          levelStr: levelStr,
          ds: ds,
          genre: genre,
          bpm: bpm,
          bpmText: bpmText,
          charter: charter,
          achievements: achievements,
          ra: ra,
          dxScore: dxScore,
          maxDxScore: maxDxScore,
          fc: fc,
          fs: fs,
          rawRate: rawRate,
          jpegQuality: quality.jpegQuality,
          theme: quality.theme,
        ),
      );
    } catch (e, stack) {
      if (mounted) {
        await showErrorMessageDialog(
          context,
          error: e,
          stack: stack,
          title: context.l10n.flowCouldNotExportP0('成绩分享卡'),
          stage: '导出成绩分享卡',
        );
      }
    }
  }

  Widget _buildSongInfoExportPreview(
      BuildContext previewContext, ExportImageTheme theme) {
    final data = _songData;
    if (data == null) return const SizedBox.shrink();
    final basicInfo = data['basic_info'] as Map<String, dynamic>;
    return SongInfoExportToImgService.buildPreviewWidget(
      theme: theme,
      context: previewContext,
      songId: widget.songId,
      basicInfo: basicInfo,
      charts: (data['charts'] as List<dynamic>?) ?? const [],
      levels: (data['level'] as List<dynamic>?) ?? const [],
      ds: (data['ds'] as List<dynamic>?) ?? const [],
      songType: data['type']?.toString() ?? 'SD',
      diffData: _diffData,
      bpm: _exportBpm(basicInfo),
      maidataNoteCounts: _maidataNoteCounts,
      maidataBreakCounts: _maidataBreakCounts,
      maidataDecodedSuccessfully: _maidataDecodedSuccessfully,
      isExtra: _isExtraSong,
      referenceDuration: _formatReferenceDuration(),
    );
  }

  // 两个区服共用一个导出入口，不改变当前浏览的区服。
  Future<void> _exportConstantHistory() async {
    if (_preparingHistoryExport || _songData == null) return;
    final songId = widget.songId;
    final diff = _currentDiffIndex;
    _update(() => _preparingHistoryExport = true);
    try {
      if (_constantHistoryCatalog?.hasCnData != true) {
        await _ensureCnFallbackHistory();
      }
      if (!mounted || songId != widget.songId || diff != _currentDiffIndex) {
        return;
      }
      final data = _songData;
      if (data == null) return;
      final jp = _buildJpConstantHistory();
      final cn = _buildCnConstantHistory();
      if (jp.isEmpty && cn.isEmpty) return;

      final label = context.l10n.flowConstantHistory;
      final poster = ConstantHistoryPoster(
        songId: songId,
        title: data['basic_info']?['title']?.toString() ?? songId,
        type: StringUtil.formatSongType(data['type']?.toString() ?? ''),
        difficulty: ChartDifficulty.labelOf(diff),
        jp: jp,
        cn: cn,
      );
      final quality = await ExportQualitySelector.show(
        context,
        estimatedPngSize: ImageEncodeUtil.estimatePngSize(
            songCount: 1, hasHeader: false, cardsPerRow: 1),
        exportingLabel: label,
        previewBuilder: (_, quality) => poster.build(quality.theme),
      );
      if (!mounted || quality == null) return;
      BackgroundExport.run(
        label: label,
        task: (exportContext) => PosterExportUtil.captureAndSave(
          exportContext,
          width: poster.width,
          filePrefix: 'ConstantHistory_${songId}_$diff',
          subDir: '定数历史',
          songIds: [songId],
          jpegQuality: quality.jpegQuality,
          builder: (_) => poster.build(quality.theme),
        ),
      );
    } finally {
      if (mounted) _update(() => _preparingHistoryExport = false);
    }
  }

  // 导出歌曲信息为图片
  Future<void> _exportSongInfoToImage() async {
    if (_songData == null) return;

    final quality = await ExportQualitySelector.show(context,
        estimatedPngSize: ImageEncodeUtil.estimatePngSize(
            songCount: 1, hasHeader: false, cardsPerRow: 1),
        exportingLabel: context.l10n.flowSongInformation,
        previewBuilder: (previewContext, previewQuality) =>
            _buildSongInfoExportPreview(previewContext, previewQuality.theme));
    if (quality == null) return;

    try {
      final basicInfo = _songData!['basic_info'];
      final charts = _songData!['charts'];
      final levels = _songData!['level'];
      final ds = _songData!['ds'];
      final songType = _songData!['type'] ?? 'SD';

      final songId = widget.songId;
      final bpm = _exportBpm(basicInfo);
      final referenceDuration = _formatReferenceDuration();
      final diffData = _diffData;
      final noteCounts = _maidataNoteCounts;
      final breakCounts = _maidataBreakCounts;
      final decoded = _maidataDecodedSuccessfully;
      final isExtra = _isExtraSong;
      BackgroundExport.run(
        label: context.l10n.flowSongInformationImage,
        task: (exportContext) => SongInfoExportToImgService.convertToImage(
          exportContext,
          songId: songId,
          basicInfo: basicInfo,
          charts: charts,
          levels: levels,
          ds: ds,
          songType: songType,
          diffData: diffData,
          bpm: bpm,
          maidataNoteCounts: noteCounts,
          maidataBreakCounts: breakCounts,
          maidataDecodedSuccessfully: decoded,
          isExtra: isExtra,
          referenceDuration: referenceDuration,
          jpegQuality: quality.jpegQuality,
          theme: quality.theme,
        ),
      );
    } catch (e, stack) {
      if (mounted) {
        await showErrorMessageDialog(
          context,
          error: e,
          stack: stack,
          title: context.l10n.flowCouldNotExportP0('歌曲信息图'),
          stage: '导出歌曲信息图',
        );
      }
    }
  }

  // 保存封面到相册
  Future<void> _saveCoverToGallery(String songId, String title) async {
    try {
      // 请求存储权限
      final hasPermission = Platform.isIOS ||
          (await _requestStoragePermission()).isGranted;
      if (!mounted) return;
      if (!hasPermission) {
        AppToast.show(context.l10n.flowStoragePermissionIsRequiredToSaveImages,
            tone: AppToastTone.warning);
        return;
      }

      // 获取封面图片数据
      ByteData? byteData;
      try {
        // 尝试从assets加载
        String coverPath = CoverUtil.buildCoverPath(songId);
        byteData = await rootBundle.load(coverPath);
      } catch (e) {
        // 尝试其他路径
        try {
          String coverPath = CoverUtil.getLocalCoverPath(songId);
          byteData = await rootBundle.load(coverPath);
        } catch (e2) {
          try {
            String coverPath = CoverUtil.getLocalCoverPathRetry1(songId);
            byteData = await rootBundle.load(coverPath);
          } catch (e3, stack3) {
            if (mounted) {
              AppToast.showError(
                AppError(
                  code: 'EXP-COVER-LOAD',
                  userMessage: context.l10n.flowCouldNotLoadCoverArt,
                  stage: '读取曲绘',
                  technicalDetail: '$e3\n$stack3',
                ),
                stage: '读取曲绘',
              );
            }
            return;
          }
        }
      }

      if (byteData == null) {
        if (mounted) {
          AppToast.showError(
            AppError(
              code: 'EXP-COVER-LOAD',
              userMessage: context.l10n.flowCouldNotLoadCoverArt,
              stage: '读取曲绘',
            ),
            stage: '读取曲绘',
          );
        }
        return;
      }

      final bytes = byteData.buffer
          .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      if (Platform.isIOS) {
        // 内置曲绘是 WebP，转成照片图库可导入的 PNG。
        final image = await decodeImageFromList(bytes);
        final ByteData? png;
        try {
          png = await image.toByteData(format: ui.ImageByteFormat.png);
        } finally {
          image.dispose();
        }
        if (png == null) {
          throw AppError(
            code: 'EXP-COVER-READ',
            userMessage: appL10n.flowCouldNotReadImageData,
            stage: '读取曲绘',
          );
        }
        await PhotoLibrary.saveBytes(
            png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
            'cover.png');
        if (mounted) {
          AppToast.show(context.l10n.flowCoverArtSavedToPhotos,
              tone: AppToastTone.success);
        }
        return;
      }

      // 保存到相册
      Directory? directory;
      if (hasPermission) {
        try {
          String picturesPath = '/storage/emulated/0/Pictures';
          directory = Directory(picturesPath);
          if (!directory.existsSync()) {
            directory.createSync(recursive: true);
          }
        } catch (e) {
          directory = null;
        }
      }

      if (directory == null) {
        directory = await getApplicationDocumentsDirectory();
      }

      String fileName =
          '${title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes);

      // 通知系统相册
      if (Platform.isAndroid) {
        await MediaScanner.loadMedia(path: file.path);
      }

      if (mounted) {
        AppToast.show(context.l10n.flowCoverArtSavedToPhotos,
            tone: AppToastTone.success);
      }
    } catch (e, stack) {
      if (mounted) {
        AppToast.showError(
          Platform.isIOS
              ? AppError(
                  code: 'EXP-COVER-SAVE',
                  userMessage: PhotoLibrary.failureMessage(e),
                  stage: '保存曲绘',
                  technicalDetail: e.toString(),
                )
              : e,
          stack: stack,
          stage: '保存曲绘',
        );
      }
    }
  }

  // 跳转到B站
  void _jumpToBilibili() async {
    if (_songData == null) return;

    final songTitle = _songData!['basic_info']['title'];
    final diffLabel = _getDiffLabel(_currentDiffIndex);
    final searchQuery = '$songTitle $diffLabel';

    // B站搜索链接
    final url = Uri.parse(
        'bilibili://search?keyword=${Uri.encodeComponent(searchQuery)}');

    // 尝试打开B站应用
    if (!await ExternalLaunchUtil.open(url)) {
      // 如果无法打开B站应用，尝试在浏览器中打开
      final webUrl = Uri.parse(
          'https://search.bilibili.com/all?keyword=${Uri.encodeComponent(searchQuery)}');
      await ExternalLaunchUtil.open(webUrl);
    }
  }

  // 播放音乐
  void _playMusic() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SongPlayPage(
          songId: widget.songId,
          songTitle: _songData!['basic_info']['title'],
          songType: _songData!['type'],
          songArtist: _songData!['basic_info']['artist'],
        ),
      ),
    );
  }

  // 播放歌曲 PV
  Future<void> _playPv() async {
    if (_songData == null) return;
    final title = _songData!['basic_info']?['title']?.toString() ??
        context.l10n.flowSongPV;
    final openBilibili = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(context.l10n.flowPlayPV),
        content: Text(context.l10n.flowChooseHowToPlayThePV),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.flowOpenBilibili),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.flowPlayInApp),
          ),
        ],
      ),
    );
    if (!mounted || openBilibili == null) return;
    if (openBilibili) {
      final searchQuery = '$title PV';
      final biliUri = Uri.parse(
        'bilibili://search?keyword=${Uri.encodeComponent(searchQuery)}',
      );
      if (!await ExternalLaunchUtil.open(biliUri)) {
        final webUri = Uri.parse(
          'https://search.bilibili.com/all?keyword=${Uri.encodeComponent(searchQuery)}',
        );
        await ExternalLaunchUtil.open(webUri);
      }
      return;
    }
    final checks = await Future.wait<Object?>([
      SongMediaCache.instance.existingPv(widget.songId),
      NetworkTypeUtil.isCellularNetwork(),
    ]);
    if (!mounted) return;
    final cachedPv = checks[0];
    final isCellular = checks[1]! as bool;
    if (cachedPv == null && isCellular) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final l10n = ctx.l10n;
          final warningColor =
              AppColors.warningOrange(Theme.of(ctx).brightness);
          return AppAlertDialog(
            icon: appDialogIconTile(Icons.warning_amber_rounded, warningColor),
            title: Text(l10n.chartPlayCellularPvDialogTitle),
            scrollable: true,
            content: Text(
              l10n.chartPlayCellularPvDialogBody,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.featureCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.chartPlayCellularContinueDownload),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SongPvPage(
          songId: widget.songId,
          songTitle: title,
        ),
      ),
    );
  }

  // 查看相关收藏品
  void _viewRelatedCollectibles() {
    if (_songData == null) return;

    final songTitle = _songData!['basic_info']['title'];
    _fetchRelatedCollections(songTitle);
  }

  // 获取相关收藏品
  Future<void> _fetchRelatedCollections(String songTitle) async {
    final page = ModalRoute.of(context);
    final progress = showAppProgressDialog(context,
        title: appL10n.flowPleaseWait,
        message: appL10n.flowLoadingRelatedCollectibles);
    try {
      // 获取歌曲类型
      final songType = _songData!['type'] ?? '';

      // 使用SongInfoService获取相关收藏品
      final relatedCollections =
          await SongInfoService().fetchRelatedCollections(songTitle, songType);

      dismissAppProgressDialog(progress);
      if (!mounted || page?.isCurrent == false) return;

      // 显示相关收藏品
      _showRelatedCollectionsDialog(songTitle, relatedCollections);
    } catch (e) {
      debugPrint('获取相关收藏品时出错: $e');
      dismissAppProgressDialog(progress);
      if (!mounted || page?.isCurrent == false) return;
      // 显示错误信息
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AppAlertDialog(
            title: Text(appL10n.flowError),
            content: Text(appL10n.flowCouldNotLoadRelatedCollectiblesTryAgain),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text(appL10n.featureClose),
              ),
            ],
          );
        },
      );
    }
  }

  // 检查当前谱面是否有笔记（含个人笔记与时间段笔记）
  Future<void> _checkNoteStatus() async {
    final request = ++_noteLoadRequest;
    final generation = _songGeneration;
    final songId = widget.songId;
    final diffIndex = _currentDiffIndex;
    final songType = _songData?['type']?.toString() ?? 'SD';
    final isUtage = ChartDifficulty.isUtageSong(songId, type: songType);
    final inoteIndex = ChartDifficulty.toMaidataIndex(
        isUtage ? ChartDifficulty.utage : diffIndex);

    try {
      final service = ChartNoteService();
      final timedFuture = inoteIndex == null
          ? Future.value(const <ChartTimedNote>[])
          : ChartTimedNotes.loadNotes(
              ChartTimedNotes.storageKeyFor(
                songId: songId,
                songType: songType,
                inote: '$inoteIndex',
                chartText: '',
              ),
            );
      final results = await Future.wait([
        service.getNoteByChart(songId, diffIndex),
        timedFuture,
      ]);
      if (!mounted ||
          request != _noteLoadRequest ||
          generation != _songGeneration ||
          songId != widget.songId ||
          diffIndex != _currentDiffIndex) {
        return;
      }
      final note = results[0] as ChartNote?;
      final timedNotes = results[1] as List<ChartTimedNote>;
      _update(() {
        _currentChartNote = note;
        _currentTimedNotes = timedNotes;
      });
    } catch (e) {
      debugPrint('检查谱面笔记状态失败: $e');
    }
  }

  // 显示谱面笔记对话框：先立即弹出，再在对话框内异步读取已有笔记。
  Future<void> _showNoteDialog() async {
    if (_songData == null) return;
    final songId = widget.songId;
    final diffIndex = _currentDiffIndex;
    final basicInfo = _songData!['basic_info'];
    final songTitle = (basicInfo['title'] ?? '').toString();
    final genre = (basicInfo['genre'] ?? '').toString();
    final songType = (_songData!['type'] ?? 'SD').toString();
    final levels = _songData!['level'] as List?;
    final rawLevel = (levels != null && diffIndex >= 0 && diffIndex < levels.length)
        ? (levels[diffIndex] ?? '').toString()
        : '';
    final isUtage = ChartDifficulty.isUtageSong(songId, type: songType);
    final diffName = isUtage
        ? ChartDifficulty.utageLabel
        : ChartDifficulty.standardLabels[diffIndex.clamp(0, 4)];
    final ds = _getCurrentDs();
    final timedNotes = List<ChartTimedNote>.of(_currentTimedNotes);

    final result = await showDialog<bool?>(
      context: context,
      builder: (_) => _ChartNoteDialog(
        songId: songId,
        diffIndex: diffIndex,
        songTitle: songTitle,
        songType: songType,
        genre: genre,
        rawLevel: rawLevel,
        levelLabel: '$diffName $rawLevel',
        ds: ds,
        timedNotes: timedNotes,
        formatTimestamp: _formatTimestamp,
      ),
    );
    if (mounted && result != null && _currentDiffIndex == diffIndex) {
      unawaited(_checkNoteStatus());
    }
  }

  Future<void> _checkBookmarkStatus() async {
    if (!mounted || _songData == null || _isStaleSongLoad) return;
    final request = ++_bookmarkRequest;
    final uniqueKey = _currentBookmarkKey;
    try {
      final folderIds =
          await _favoriteFolders.findFoldersContainingChart(uniqueKey);
      if (!mounted ||
          request != _bookmarkRequest ||
          uniqueKey != _currentBookmarkKey) {
        return;
      }
      final bookmarkedKey = folderIds.isNotEmpty ? uniqueKey : null;
      if (_bookmarkedChartKey != bookmarkedKey) {
        _update(() => _bookmarkedChartKey = bookmarkedKey);
      }
    } catch (error) {
      debugPrint('读取谱面收藏状态失败: $error');
    }
  }

  // 显示收藏夹选择对话框
  void _showBookmarkDialog() {
    if (_songData == null) return;

    final songTitle = _songData!['basic_info']['title'] ?? '';
    final levels = _songData!['level'] as List?;
    final levelStr = (levels != null && _currentDiffIndex < levels.length)
        ? levels[_currentDiffIndex].toString()
        : '';
    final dss = _songData!['ds'] as List?;
    final dsValue = (dss != null && _currentDiffIndex < dss.length)
        ? (dss[_currentDiffIndex] as num).toDouble()
        : 0.0;
    final songType = _songData!['type'] ?? '';

    final chart = FavoriteChart(
      songId: widget.songId,
      levelIndex: _currentDiffIndex,
      songTitle: songTitle,
      level: levelStr,
      ds: dsValue,
      songType: songType,
    );

    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return _BookmarkFolderSelectorDialog(chart: chart);
      },
    );
  }

  // 显示相关收藏品对话框
  void _showRelatedCollectionsDialog(
      String songTitle, List<Map<String, dynamic>> relatedCollections) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AppAlertDialog(
          title: Text(context.l10n.flowRelatedCollectibles),
          subtitle: songTitle,
          content: relatedCollections.isEmpty
              ? AppDialogEmpty(
                  icon: Icons.workspace_premium_outlined,
                  message: context.l10n.flowNoCollectiblesLinkedToThisSong,
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, item) in relatedCollections.indexed)
                        Padding(
                          padding: EdgeInsets.only(top: index == 0 ? 0 : 8),
                          child: AppDialogOption(
                            title: item['name'],
                            subtitle: item['description'],
                            leading: AppBadge(
                              text: _getCollectionTypeName(item['type']),
                              background: _getCollectionTypeColor(item['type']),
                              foreground: Colors.white,
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                            onTap: () {
                              // 跳转到收藏品详情页面
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CollectionInfoPage(
                                    collectionId:
                                        (item['collection'] as Collection).id,
                                    collectionType: item['type'],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(context.l10n.featureClose),
            ),
          ],
        );
      },
    );
  }

  // 打开计算工具页面：预填当前曲谱的物量、定数、用户达成率等
  void _openCalculator() {
    if (_songData == null) return;
    final currentChart = _songData!['charts'][_currentDiffIndex];
    final record = _getUserBestRecord();

    // 拟合定数兼容两种类型：DiffData 对象 / 普通 Map
    double? fitDiffValue;
    final diffEntry = _diffData != null ? _diffData![_currentDiffIndex] : null;
    if (diffEntry is DiffData) {
      fitDiffValue = diffEntry.fitDiff.toDouble();
    } else if (diffEntry is Map) {
      final raw = diffEntry['fit_diff'];
      fitDiffValue = raw is num ? raw.toDouble() : null;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CalculatorPage(
          songId: widget.songId,
          songTitle: _songData!['basic_info']['title'] ?? '',
          songType: _songData!['type'] ?? 'DX',
          difficultyIndex: _currentDiffIndex,
          difficultyLabel: _getDiffLabel(_currentDiffIndex),
          ds: (_songData!['ds'][_currentDiffIndex] as num).toDouble(),
          fitDiff: fitDiffValue,
          noteCounts: _getNoteCounts(currentChart),
          userAchievement: (record?['achievements'] as num?)?.toDouble(),
          userRating:
              (record?['ra'] is num) ? (record!['ra'] as num).toInt() : null,
          maxAchievement: _calculateMaxAchievement(),
        ),
      ),
    );
  }

  SongMaidataPageService? _chartSource() {
    final song = _songData;
    if (song == null) return null;
    return SongMaidataPageService(
      songId: widget.songId,
      songTitle: song['basic_info']['title'],
      genre: song['basic_info']['genre'],
      songType: song['type'],
    );
  }

  void _viewMaidata() {
    final song = _chartSource();
    if (song == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SongMaidataPage(
          songId: song.songId,
          songTitle: song.songTitle,
          genre: song.genre,
          songType: song.songType,
          difficultyIndex: _currentDiffIndex,
        ),
      ),
    );
  }

  Future<void> _playChartInApp() async {
    final song = _chartSource();
    if (song == null || _openingChartPlayback) return;
    _openingChartPlayback = true;
    final route = ModalRoute.of(context);
    try {
      await MaidataManager().initialize();
      if (!mounted || route?.isCurrent == false || widget.songId != song.songId) {
        return;
      }
      var inotes = const <String>[];
      final content = await song.fetchMaidata(onInoteParsed: (value) {
        inotes = value;
      });
      if (!mounted || route?.isCurrent == false || widget.songId != song.songId) {
        return;
      }
      if (content == null || content.isEmpty) {
        AppToast.show(context.l10n.flowNoMatchingChartCodeFound,
            tone: AppToastTone.warning);
        return;
      }
      await showChartPlayback(context,
          song: song, content: content, inotes: inotes);
      if (mounted && route?.isCurrent == true && widget.songId == song.songId) {
        unawaited(_checkNoteStatus());
      }
    } catch (error, stack) {
      if (!mounted || route?.isCurrent == false || widget.songId != song.songId) {
        return;
      }
      AppToast.showError(error, stack: stack, stage: '打开谱面播放');
    } finally {
      _openingChartPlayback = false;
    }
  }

  void _viewAchievementRanking() {
    if (_songData == null) return;

    final songTitle = _songData!['basic_info']['title'];
    final songType = _songData!['type'];
    final artist = _songData!['basic_info']['artist'] ?? '';
    final from = _songData!['basic_info']['from'] ?? '';

    double difficultyDs = 0.0;
    if (_songData!['ds'] != null && _songData!['ds'] is List) {
      List<dynamic> dsList = _songData!['ds'];
      if (_currentDiffIndex >= 0 && _currentDiffIndex < dsList.length) {
        difficultyDs = (dsList[_currentDiffIndex] as num).toDouble();
      }
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SongRankingPage(
          songId: widget.songId,
          difficultyIndex: _currentDiffIndex,
          rankingType: RankingType.achievementRate,
          songTitle: songTitle,
          difficultyLabel: _getDiffLabel(_currentDiffIndex),
          songType: songType,
          artist: artist,
          genre: '',
          from: from,
          isExtra: _isExtraSong,
          difficultyDs: difficultyDs,
        ),
      ),
    );
  }

  void _viewDxScoreRanking() {
    if (_songData == null) return;

    final songTitle = _songData!['basic_info']['title'];
    final songType = _songData!['type'];
    final artist = _songData!['basic_info']['artist'] ?? '';
    final from = _songData!['basic_info']['from'] ?? '';

    double difficultyDs = 0.0;
    if (_songData!['ds'] != null && _songData!['ds'] is List) {
      List<dynamic> dsList = _songData!['ds'];
      if (_currentDiffIndex >= 0 && _currentDiffIndex < dsList.length) {
        difficultyDs = (dsList[_currentDiffIndex] as num).toDouble();
      }
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SongRankingPage(
          songId: widget.songId,
          difficultyIndex: _currentDiffIndex,
          rankingType: RankingType.dxScore,
          songTitle: songTitle,
          difficultyLabel: _getDiffLabel(_currentDiffIndex),
          songType: songType,
          artist: artist,
          genre: '',
          from: from,
          isExtra: _isExtraSong,
          difficultyDs: difficultyDs,
        ),
      ),
    );
  }
}

/// 谱面笔记编辑弹窗：由自身 State 持有并释放 [TextEditingController]，
/// 先立即弹出，再在内部异步读取当前谱面的已有笔记与同曲其它难度笔记。
class _ChartNoteDialog extends StatefulWidget {
  final String songId;
  final int diffIndex;
  final String songTitle;
  final String songType;
  final String genre;
  final String rawLevel;
  final String levelLabel;
  final double ds;
  final List<ChartTimedNote> timedNotes;
  final String Function(int timestamp) formatTimestamp;

  const _ChartNoteDialog({
    required this.songId,
    required this.diffIndex,
    required this.songTitle,
    required this.songType,
    required this.genre,
    required this.rawLevel,
    required this.levelLabel,
    required this.ds,
    required this.timedNotes,
    required this.formatTimestamp,
  });

  @override
  State<_ChartNoteDialog> createState() => _ChartNoteDialogState();
}

class _ChartNoteDialogState extends State<_ChartNoteDialog> {
  static const List<String> _presetTags = [
    '起手',
    '换手',
    '交互',
    '星星',
    '绝赞',
    '变速',
    '耐力',
    '背板',
  ];

  final ChartNoteService _service = ChartNoteService();
  final TextEditingController _controller = TextEditingController();
  final List<String> _selectedTags = [];
  List<ChartNote> _otherDiffNotes = const [];
  bool _showOtherDiffNotes = false;
  bool _loading = true;
  bool _submitting = false;
  ChartNote? _existingNote;

  @override
  void initState() {
    super.initState();
    _loadNote();
  }

  Future<void> _loadNote() async {
    try {
      final results = await Future.wait([
        _service.getNoteByChart(widget.songId, widget.diffIndex),
        _service.getNotesForSong(widget.songId),
      ]);
      if (!mounted) return;
      final note = results[0] as ChartNote?;
      final allSongNotes = results[1] as List<ChartNote>;
      final others = allSongNotes
          .where((n) => n.levelIndex != widget.diffIndex && !n.isEmpty)
          .toList(growable: false);
      if (note != null) {
        _controller.text = note.content;
        _selectedTags
          ..clear()
          ..addAll(note.tags);
      }
      setState(() {
        _existingNote = note;
        _otherDiffNotes = others;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) {
    if (_submitting) return;
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _copyNote() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      AppToast.show(context.l10n.flowCopiedToClipboard,
          tone: AppToastTone.success);
    }
  }

  void _insertTimedNotes() {
    if (widget.timedNotes.isEmpty || _submitting) return;
    final lines = [
      for (final t in widget.timedNotes)
        '[${formatChartTimedNoteTime(t.start)}–${formatChartTimedNoteTime(t.end)}] ${t.text}',
    ];
    final current = _controller.text;
    final missing = lines.where((line) => !current.contains(line)).toList();
    final appendList = missing.isEmpty ? lines : missing;
    final addition = appendList.join('\n');
    final nextText =
        current.trim().isEmpty ? addition : '${current.trimRight()}\n$addition';
    setState(() {
      _controller.text = nextText.length > 2000
          ? nextText.substring(0, 2000)
          : nextText;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  Future<void> _handleDelete() async {
    if (_submitting || _existingNote == null) return;
    final brightness = Theme.of(context).brightness;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (confirmCtx) {
        final l10n = confirmCtx.l10n;
        return AppAlertDialog(
          title: Text(l10n.flowConfirmDeletion),
          content: Text(l10n.flowDeleteTheNotesForThisChartThis),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(confirmCtx).pop(false),
              child: Text(l10n.featureCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(confirmCtx).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.errorRed(brightness),
              ),
              child: Text(l10n.flowDelete),
            ),
          ],
        );
      },
    );
    if (confirm != true || !mounted) return;
    setState(() => _submitting = true);
    try {
      await _service.deleteNote(widget.songId, widget.diffIndex);
      if (!mounted) return;
      Navigator.of(context).pop(false);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleSave() async {
    final text = _controller.text.trim();
    if (_submitting || (text.isEmpty && _selectedTags.isEmpty)) return;
    setState(() => _submitting = true);
    try {
      final note = ChartNote(
        songId: widget.songId,
        levelIndex: widget.diffIndex,
        songTitle: widget.songTitle,
        level: widget.levelLabel,
        ds: widget.ds,
        content: text,
        tags: List<String>.unmodifiable(_selectedTags),
      );
      await _service.saveNote(note);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final existingNote = _existingNote;
    final isEditing = existingNote != null;
    final isUtage =
        ChartDifficulty.isUtageSong(widget.songId, type: widget.songType);
    final diffName = ChartDifficulty.labelOf(widget.diffIndex, isUtage: isUtage);
    final diffBadgeText = widget.ds > 0
        ? '$diffName ${widget.ds.toStringAsFixed(1)}'
        : (widget.rawLevel.isNotEmpty
            ? '$diffName ${widget.rawLevel}'
            : diffName);
    final allTags = <String>[
      ..._presetTags,
      for (final tag in _selectedTags)
        if (!_presetTags.contains(tag)) tag,
    ];
    final canSave = !_loading &&
        !_submitting &&
        (_controller.text.trim().isNotEmpty || _selectedTags.isNotEmpty);

    return PopScope(
      canPop: !_submitting,
      child: AppAlertDialog(
        icon: appDialogIconTile(
          isEditing ? Icons.sticky_note_2_rounded : Icons.note_add_outlined,
          scheme.primary,
        ),
        title: Text(isEditing ? l10n.flowChartNotes : l10n.flowAddChartNotes),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ① 谱面信息凹槽头
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    child: CoverUtil.buildCoverWidgetWithContext(
                        context, widget.songId, 50),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.songTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SongTypeBadge(
                              songId: widget.songId,
                              type: widget.songType,
                              fontSize: 10.5,
                            ),
                            ChartDifficultyBadge(
                              levelIndex: widget.diffIndex,
                              songId: widget.songId,
                              label: diffBadgeText,
                              fontSize: 10.5,
                            ),
                            if (widget.genre.isNotEmpty)
                              Text(
                                widget.genre,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: ExpressiveLoadingIndicator.contained(size: 36),
                ),
              )
            else ...[
              // ② 个人要点标签速选区
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in allTags)
                    Builder(builder: (context) {
                      final selected = _selectedTags.contains(tag);
                      return PressScale(
                        scale: 0.94,
                        child: InkWell(
                          onTap: () => _toggleTag(tag),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                          child: AnimatedContainer(
                            duration: AppDesignTokens.motion(
                                context, AppDesignTokens.fastMotion),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: selected
                                  ? scheme.primaryContainer
                                  : AppSurfaces.inset(context),
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusPill),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
              const SizedBox(height: 10),
              // ③ 笔记正文输入区
              TextField(
                controller: _controller,
                minLines: 4,
                maxLines: 8,
                maxLength: 2000,
                enabled: !_submitting,
                decoration: InputDecoration(
                  labelText: l10n.flowChartNotes,
                  hintText: l10n.flowWriteYourNotesForThisChartHere,
                  fillColor: AppSurfaces.inset(context),
                ).insetLabel(context),
                onChanged: (_) => setState(() {}),
              ),
              if (_controller.text.trim().isNotEmpty ||
                  widget.timedNotes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (_controller.text.trim().isNotEmpty)
                      _noteToolPill(
                        context: context,
                        icon: Icons.copy_rounded,
                        label: l10n.flowCopy,
                        onTap: _copyNote,
                      ),
                    if (widget.timedNotes.isNotEmpty)
                      _noteToolPill(
                        context: context,
                        icon: Icons.playlist_add_rounded,
                        label: '引用时间段笔记 (${widget.timedNotes.length})',
                        onTap: _insertTimedNotes,
                      ),
                  ],
                ),
              ],
              // ④ 当前谱面时间段笔记预览区
              if (widget.timedNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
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
                          Icon(Icons.schedule_rounded,
                              size: 14, color: scheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            '时间段笔记 (${widget.timedNotes.length})',
                            style: AppTheme.number(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final (idx, t) in widget.timedNotes.indexed) ...[
                        if (idx > 0)
                          Divider(
                              height: 10, color: AppSurfaces.hairline(context)),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${formatChartTimedNoteTime(t.start)}–${formatChartTimedNoteTime(t.end)}',
                              style: AppTheme.number(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                t.text,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: scheme.onSurface,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              // ⑤ 同曲其它难度笔记提示
              if (_otherDiffNotes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        onTap: () => setState(
                            () => _showOtherDiffNotes = !_showOtherDiffNotes),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          child: Row(
                            children: [
                              Icon(Icons.layers_outlined,
                                  size: 15, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '同曲其它难度笔记 (${_otherDiffNotes.length})',
                                  style: AppTheme.number(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                              AnimatedRotation(
                                turns: _showOtherDiffNotes ? 0.5 : 0,
                                duration: AppDesignTokens.motion(
                                    context, AppDesignTokens.fastMotion),
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  size: 18,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: AppDesignTokens.motion(
                            context, AppDesignTokens.mediumMotion),
                        curve: AppDesignTokens.emphasizedCurve,
                        alignment: Alignment.topCenter,
                        child: _showOtherDiffNotes
                            ? Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 0, 12, 10),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final (idx, other)
                                        in _otherDiffNotes.indexed) ...[
                                      if (idx > 0)
                                        Divider(
                                            height: 12,
                                            color:
                                                AppSurfaces.hairline(context)),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          ChartDifficultyBadge(
                                            levelIndex: other.levelIndex,
                                            songId: other.songId,
                                            label: other.level.isNotEmpty
                                                ? other.level
                                                : null,
                                            fontSize: 10,
                                          ),
                                          for (final tag in other.tags)
                                            AppBadge(
                                              text: tag,
                                              background:
                                                  AppSurfaces.card(context),
                                              foreground:
                                                  scheme.onSurfaceVariant,
                                              numeric: false,
                                              centered: true,
                                              fontSize: 10,
                                            ),
                                        ],
                                      ),
                                      if (other.content.trim().isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          other.content,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            height: 1.4,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ],
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ],
              if (existingNote != null) ...[
                const SizedBox(height: 10),
                Text(
                  l10n.flowCreatedP0P1(
                    widget.formatTimestamp(existingNote.createdAt),
                    existingNote.updatedAt != existingNote.createdAt
                        ? l10n.flowUpdatedP0(
                            widget.formatTimestamp(existingNote.updatedAt))
                        : '',
                  ),
                  style: AppTheme.number(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ],
        ),
        actions: [
          if (!_loading && existingNote != null)
            TextButton(
              onPressed: _submitting ? null : _handleDelete,
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: Text(l10n.flowDelete),
            ),
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.featureCancel),
          ),
          FilledButton(
            onPressed: canSave ? _handleSave : null,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  Widget _noteToolPill({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.94,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTheme.number(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
