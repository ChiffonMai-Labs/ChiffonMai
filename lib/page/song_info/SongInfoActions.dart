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

  // 检查当前谱面的收藏夹状态
  // 检查当前谱面是否有笔记
  Future<void> _checkNoteStatus() async {
    try {
      final service = ChartNoteService();
      final note = await service.getNoteByChart(
        widget.songId,
        _currentDiffIndex,
      );
      if (mounted) {
        _update(() {
          _hasNote = note != null;
        });
      }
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
    final levels = _songData!['level'] as List?;
    final rawLevel = (levels != null && diffIndex >= 0 && diffIndex < levels.length)
        ? (levels[diffIndex] ?? '').toString()
        : '';
    final isUtage = songId.length == 6;
    final diffName = isUtage
        ? ChartDifficulty.utageLabel
        : ChartDifficulty.standardLabels[diffIndex.clamp(0, 4)];
    final ds = _getCurrentDs();
    final typeTag = _buildNoteTypeTag();
    final diffTag = _buildNoteDiffTag(diffName);

    final result = await showDialog<bool?>(
      context: context,
      builder: (_) => _ChartNoteDialog(
        songId: songId,
        diffIndex: diffIndex,
        songTitle: songTitle,
        genre: genre,
        levelLabel: '$diffName $rawLevel',
        ds: ds,
        typeTag: typeTag,
        diffTag: diffTag,
        formatTimestamp: _formatTimestamp,
      ),
    );
    if (mounted && result != null && _currentDiffIndex == diffIndex) {
      _update(() => _hasNote = result);
    }
  }

  // 笔记对话框：类型标签
  Widget _buildNoteTypeTag() {
    final isUtage = widget.songId.length == 6;
    if (isUtage) {
      return Text('UT',
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: Colors.red));
    }
    final songType = _songData!['type'] ?? 'SD';
    if (songType == 'DX') {
      return Text('DX',
          style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.warningOrange(Theme.of(context).brightness)));
    }
    return Text('ST',
        style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.linkBlue(Theme.of(context).brightness)));
  }

  // 笔记对话框：难度标签
  Widget _buildNoteDiffTag(String diffLabel) {
    final isUtage = widget.songId.length == 6;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    Color bgColor, textColor;
    if (isUtage) {
      bgColor = isDark ? const Color(0xFF4A2020) : Colors.red.shade100;
      textColor = isDark ? const Color(0xFFEF5350) : Colors.red;
    } else {
      switch (_currentDiffIndex) {
        case ChartDifficulty.basic:
          bgColor = isDark ? const Color(0xFF1B3D1B) : Colors.green.shade100;
          textColor = isDark ? const Color(0xFF66BB6A) : Colors.green.shade700;
          break;
        case ChartDifficulty.advanced:
          bgColor = isDark ? const Color(0xFF3D2E00) : Colors.orange.shade100;
          textColor = isDark ? const Color(0xFFFFB74D) : Colors.orange.shade700;
          break;
        case ChartDifficulty.expert:
          bgColor = isDark ? const Color(0xFF4A2020) : Colors.red.shade100;
          textColor = isDark ? const Color(0xFFEF5350) : Colors.red;
          break;
        case ChartDifficulty.master:
          bgColor = isDark ? const Color(0xFF2A1A3D) : Colors.purple.shade100;
          textColor = isDark ? const Color(0xFFCE93D8) : Colors.purple.shade700;
          break;
        case ChartDifficulty.reMaster:
          bgColor = isDark ? const Color(0xFF2A1A3D) : Colors.purple.shade100;
          textColor = isDark ? const Color(0xFFCE93D8) : Colors.purple.shade300;
          break;
        default:
          bgColor = isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100;
          textColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;
      }
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration:
          BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(4)),
      child: Text(diffLabel,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.bold, color: textColor)),
    );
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
/// 先立即弹出，再在内部异步读取当前谱面的已有笔记。
class _ChartNoteDialog extends StatefulWidget {
  final String songId;
  final int diffIndex;
  final String songTitle;
  final String genre;
  final String levelLabel;
  final double ds;
  final Widget typeTag;
  final Widget diffTag;
  final String Function(int timestamp) formatTimestamp;

  const _ChartNoteDialog({
    required this.songId,
    required this.diffIndex,
    required this.songTitle,
    required this.genre,
    required this.levelLabel,
    required this.ds,
    required this.typeTag,
    required this.diffTag,
    required this.formatTimestamp,
  });

  @override
  State<_ChartNoteDialog> createState() => _ChartNoteDialogState();
}

class _ChartNoteDialogState extends State<_ChartNoteDialog> {
  final ChartNoteService _service = ChartNoteService();
  final TextEditingController _controller = TextEditingController();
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
      final note = await _service.getNoteByChart(
        widget.songId,
        widget.diffIndex,
      );
      if (!mounted) return;
      if (note != null) {
        _controller.text = note.content;
      }
      setState(() {
        _existingNote = note;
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
    if (_submitting || text.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final note = ChartNote(
        songId: widget.songId,
        levelIndex: widget.diffIndex,
        songTitle: widget.songTitle,
        level: widget.levelLabel,
        ds: widget.ds,
        content: text,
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
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final existingNote = _existingNote;
    final isEditing = existingNote != null;

    return PopScope(
      canPop: !_submitting,
      child: AppAlertDialog(
        title: Row(
          children: [
            Icon(
              isEditing ? Icons.note : Icons.note_add_outlined,
              color: AppColors.warningOrange(brightness),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isEditing ? l10n.flowChartNotes : l10n.flowAddChartNotes,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 300,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      child: CoverUtil.buildCoverWidgetWithContext(
                          context, widget.songId, 60),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              widget.typeTag,
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  widget.songTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          widget.diffTag,
                          const SizedBox(height: 4),
                          Text(
                            widget.genre,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: ExpressiveLoadingIndicator.contained(size: 36),
                    ),
                  )
                else ...[
                  TextField(
                    controller: _controller,
                    maxLines: 4,
                    maxLength: 2000,
                    enabled: !_submitting,
                    decoration: InputDecoration(
                      hintText: l10n.flowWriteYourNotesForThisChartHere,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                        borderSide: BorderSide(
                          color: AppColors.warningOrange(brightness),
                          width: 2,
                        ),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (existingNote != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.flowCreatedP0P1(
                        widget.formatTimestamp(existingNote.createdAt),
                        existingNote.updatedAt != existingNote.createdAt
                            ? l10n.flowUpdatedP0(
                                widget.formatTimestamp(existingNote.updatedAt))
                            : '',
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.greyHint(brightness),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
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
          ElevatedButton(
            onPressed:
                (_loading || _submitting || _controller.text.trim().isEmpty)
                    ? null
                    : _handleSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warningOrange(brightness),
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
