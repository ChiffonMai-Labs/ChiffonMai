import 'package:flutter/material.dart';

import '../../constant/AppLinks.dart';
import '../../entity/Community/SongBottle.dart';
import '../../entity/DivingFish/Song.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssuesService.dart';
import '../../service/Community/SongBottleService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CommentTextValidator.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/ScoreInputValidator.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/BlockedContentToast.dart';
import '../../widgets/CommunityAvatar.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/NextPlayAddDialog.dart';
import '../song_info/SongInfoPage.dart';
import 'IssueUiWidgets.dart';
import 'SongBottleModerationMenu.dart';
import 'SongBottlePickerSheet.dart';
import 'SongBottleReleaseSheet.dart';

enum _BottleTab { salvage, compose, mine }

enum _MineSubTab { sent, replied }

/// 乐曲漂流瓶主页面：打捞（公海明信片）/ 投递 / 我的三段视图。
class SongBottlePage extends StatefulWidget {
  const SongBottlePage({super.key});

  @override
  State<SongBottlePage> createState() => _SongBottlePageState();
}

class _SongBottlePageState extends State<SongBottlePage> {
  final _service = SongBottleService.instance;
  final _composeMsgController = TextEditingController();

  _BottleTab _tab = _BottleTab.salvage;
  _MineSubTab _mineSubTab = _MineSubTab.sent;

  SongBottleStats _stats = const SongBottleStats();
  SongBottleContentFilter _filter = const SongBottleContentFilter();
  IssueReporterIdentity _identity = const IssueReporterIdentity();

  final Set<String> _selectedLevels = <String>{SongBottleLevelKey.all.apiValue};
  final Set<int> _excludedIds = <int>{};
  int? _heldBottleId;
  SongBottle? _currentBottle;
  int _poolCount = 0;
  bool _loadingOcean = true;
  bool _drawing = false;
  bool _releasing = false;
  bool _repliesExpanded = true;
  int _drawGeneration = 0;
  AppError? _oceanError;

  // 投递表单
  Song? _composeSong;
  int _composeLevelIndex = 3;
  bool _composeAnonymous = false;
  bool _submitting = false;

  // 我的
  List<SongBottle> _mySent = const [];
  List<SongBottleRepliedRecord> _myReplied = const [];
  final Set<int> _expandedMineIds = <int>{};
  bool _loadingMine = false;
  bool _mineLoaded = false;
  int _mineGeneration = 0;
  int _statsGeneration = 0;
  bool _moderating = false;
  AppError? _mineError;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _composeMsgController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final generation = _drawGeneration;
    final filter = await SongBottleModerationStore.load();
    final heldId = await _service.loadHeldBottleId();
    IssueReporterIdentity identity = const IssueReporterIdentity();
    try {
      identity = await IssuesService.instance.resolveReporterIdentity();
    } catch (_) {}
    if (!mounted || generation != _drawGeneration) return;
    setState(() {
      _filter = filter;
      _heldBottleId = heldId;
      _identity = identity;
    });
    await _loadStats();
    if (!mounted || generation != _drawGeneration) return;
    if (heldId != null) {
      await _restoreHeldBottle(heldId);
    } else {
      await _drawNext(excludeCurrent: false);
    }
  }

  Future<void> _loadStats() async {
    final generation = ++_statsGeneration;
    try {
      final stats = await _service.fetchStats();
      if (!mounted || generation != _statsGeneration) return;
      setState(() => _stats = stats);
    } catch (_) {
      // 统计刷新失败不阻断打捞主流程。
    }
  }

  Future<void> _restoreHeldBottle(int id) async {
    final gen = ++_drawGeneration;
    setState(() {
      _loadingOcean = true;
      _drawing = false;
      _oceanError = null;
    });
    try {
      final bottle = await _service.fetchBottle(id);
      if (!mounted || gen != _drawGeneration) return;
      if (bottle.status != SongBottleStatus.active ||
          _filter.hidesBottle(bottle)) {
        await _service.clearHeldBottleId();
        if (!mounted || gen != _drawGeneration) return;
        setState(() => _heldBottleId = null);
        AppToast.show(context.l10n.bottleHeldGoneToast,
            tone: AppToastTone.info);
        await _drawNext(excludeCurrent: false);
        return;
      }
      setState(() {
        _currentBottle = bottle;
        _poolCount = _stats.activeTotal;
        _loadingOcean = false;
      });
    } catch (e, stack) {
      if (!mounted || gen != _drawGeneration) return;
      if (e is! AppError || e.httpStatus != 404) {
        setState(() {
          _loadingOcean = false;
          _oceanError = e is AppError
              ? e
              : AppErrorMapper.from(e,
                  stack: stack,
                  stage: context.l10n.featureSongBottle,
                  source: 'chiffonmai');
        });
        return;
      }
      await _service.clearHeldBottleId();
      if (!mounted || gen != _drawGeneration) return;
      setState(() => _heldBottleId = null);
      await _drawNext(excludeCurrent: false);
    }
  }

  List<String> get _levelFilterPayload =>
      _selectedLevels.contains(SongBottleLevelKey.all.apiValue)
          ? const []
          : _selectedLevels.toList(growable: false);

  Future<void> _drawNext({
    bool excludeCurrent = true,
    int? skipBottleId,
  }) async {
    if (!mounted) return;
    final gen = ++_drawGeneration;
    if (excludeCurrent && _currentBottle != null) {
      _excludedIds.add(_currentBottle!.id);
    }
    setState(() {
      _drawing = true;
      _oceanError = null;
    });
    try {
      SongBottleDrawResult? result;
      for (var attempt = 0; attempt < 3; attempt++) {
        result = await _service.drawBottle(
          levels: _levelFilterPayload,
          excludeIds: _excludedIds.toList(growable: false),
          skipBottleId: attempt == 0 ? skipBottleId : null,
        );
        if (!mounted || gen != _drawGeneration) return;
        final b = result.bottle;
        if (b == null || !_filter.hidesBottle(b)) break;
        _excludedIds.add(b.id);
        result =
            SongBottleDrawResult(bottle: null, poolCount: result.poolCount);
      }
      if (!mounted || gen != _drawGeneration) return;
      if (_heldBottleId != null) {
        await _service.clearHeldBottleId();
      }
      if (!mounted || gen != _drawGeneration) return;
      setState(() {
        _currentBottle = result?.bottle;
        _poolCount = result?.poolCount ?? 0;
        _heldBottleId = null;
        _repliesExpanded = true;
        _loadingOcean = false;
        _drawing = false;
      });
    } catch (e, stack) {
      if (!mounted || gen != _drawGeneration) return;
      setState(() {
        _loadingOcean = false;
        _drawing = false;
        _oceanError = e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '打捞漂流瓶',
                source: 'chiffonmai',
              );
      });
    }
  }

  Future<void> _toggleLevel(String key) async {
    setState(() {
      if (key == SongBottleLevelKey.all.apiValue) {
        _selectedLevels
          ..clear()
          ..add(SongBottleLevelKey.all.apiValue);
      } else {
        _selectedLevels.remove(SongBottleLevelKey.all.apiValue);
        if (_selectedLevels.contains(key)) {
          _selectedLevels.remove(key);
        } else {
          _selectedLevels.add(key);
        }
        if (_selectedLevels.isEmpty) {
          _selectedLevels.add(SongBottleLevelKey.all.apiValue);
        }
      }
      _excludedIds.clear();
    });
    await _drawNext(excludeCurrent: false);
  }

  Future<void> _toggleHoldBottle() async {
    final bottle = _currentBottle;
    if (bottle == null) return;
    if (_heldBottleId == bottle.id) {
      await _service.clearHeldBottleId();
      if (!mounted) return;
      setState(() => _heldBottleId = null);
      AppToast.show(context.l10n.bottleHoldClearedToast,
          tone: AppToastTone.info);
    } else {
      await _service.saveHeldBottleId(bottle.id);
      if (!mounted || _currentBottle?.id != bottle.id) return;
      setState(() => _heldBottleId = bottle.id);
      AppToast.show(context.l10n.bottleHoldSavedToast,
          tone: AppToastTone.success);
    }
  }

  Future<void> _openNextPlayDialog(SongBottle bottle) async {
    final options = bottle.isUtage
        ? [
            NextPlayDifficultyOption(
              index: 5,
              name: ChartDifficulty.labelOf(5, isUtage: true),
            ),
          ]
        : NextPlayDifficultyOption.standard();
    final maxAchv = maxAchievementFor(isUtage: bottle.isUtage, chartCount: 1);
    final added = await showNextPlayAddDialog(
      context,
      songId: bottle.songId,
      title: bottle.songTitle,
      artist: bottle.songArtist,
      type: bottle.songType,
      coverId: int.tryParse(bottle.songId),
      difficulties: options,
      maxAchievement: maxAchv,
      initialSelectedDifficulty: bottle.levelIndex,
    );
    if (mounted && added) {
      AppToast.show(
        context.l10n.flowAddedToPlayNext,
        tone: AppToastTone.success,
      );
    }
  }

  Future<void> _openWriteReleaseSheet(SongBottle bottle) async {
    if (_releasing) return;
    final input = await showSongBottleReleaseSheet(context, bottle: bottle);
    if (!mounted || input == null) return;
    await _releaseBottle(
      bottle,
      message: input.message,
      isAnonymous: input.isAnonymous,
    );
  }

  Future<void> _releaseBottle(
    SongBottle bottle, {
    String message = '',
    bool isAnonymous = false,
  }) async {
    if (_releasing) return;
    setState(() => _releasing = true);
    try {
      final res = await _service.releaseBottle(
        bottle.id,
        message: message,
        isAnonymous: isAnonymous,
      );
      if (!mounted) return;
      final l10n = context.l10n;
      AppToast.show(
        res.archived
            ? l10n.bottleArchivedToast
            : (message.trim().isNotEmpty
                ? l10n.bottleReleasedWithMsgToast
                : l10n.bottleReleasedPlainToast),
        tone: AppToastTone.success,
      );
      _invalidateMine();
      _loadStats();
      if (_currentBottle?.id == bottle.id) await _discardBottle(bottle.id);
    } catch (e, stack) {
      if (!mounted) return;
      if (e is AppError && (e.httpStatus == 409 || e.httpStatus == 404)) {
        AppToast.show(context.l10n.bottleReleaseConflict,
            tone: AppToastTone.info);
        _invalidateMine();
        if (_currentBottle?.id == bottle.id) await _discardBottle(bottle.id);
        return;
      }
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '放回漂流瓶',
                source: 'chiffonmai',
              ),
      );
    } finally {
      if (mounted) setState(() => _releasing = false);
    }
  }

  void _invalidateMine({bool clear = false}) {
    setState(() {
      ++_mineGeneration;
      _loadingMine = false;
      _mineLoaded = false;
      _mineError = null;
      if (clear) {
        _mySent = const [];
        _myReplied = const [];
      }
    });
    if (_tab == _BottleTab.mine) _loadMine();
  }

  Future<void> _discardBottle(int id) async {
    _excludedIds.add(id);
    final wasHeld = _heldBottleId == id;
    setState(() {
      _currentBottle = null;
      _loadingOcean = true;
      if (wasHeld) _heldBottleId = null;
    });
    if (wasHeld) {
      final gen = _drawGeneration;
      await _service.clearHeldBottleId();
      if (!mounted || gen != _drawGeneration) return;
    }
    await _drawNext(excludeCurrent: false);
  }

  // 重新向服务端读取可见内容，匿名作者不依赖客户端身份匹配。
  Future<void> _refreshVisibility({bool unblock = false}) async {
    if (!mounted) return;
    _invalidateMine(clear: !unblock);
    _loadStats();
    if (unblock) _excludedIds.clear();
    final id = _currentBottle?.id ?? _heldBottleId;
    setState(() {
      _drawing = false;
      _loadingOcean = true;
      if (!unblock) _currentBottle = null;
    });
    if (id != null) {
      await _restoreHeldBottle(id);
    } else {
      await _drawNext(excludeCurrent: false);
    }
  }

  void _openBlocks() {
    FocusManager.instance.primaryFocus?.unfocus();
    showDialog<void>(
        context: context,
        builder: (_) => SongBottleBlocksDialog(
              onChanged: () => _refreshVisibility(unblock: true),
            ));
  }

  Widget _actions(int bottleId,
          {int? replyId, required bool mine, bool anonymous = false}) =>
      SongBottleModerationMenu(
        mine: mine,
        anonymous: anonymous,
        onSelected: _moderating || _drawing || _releasing
            ? null
            : (action) => _moderate(action, bottleId, replyId),
      );

  Future<void> _moderate(BottleAction action, int id, int? replyId) async {
    if (_moderating) return;
    final l10n = context.l10n;
    final deleting = action == BottleAction.delete;
    final title = switch (action) {
      BottleAction.report => l10n.bottleReportTitle,
      BottleAction.block => l10n.bottleBlockAuthor,
      BottleAction.hide => l10n.issueHideContent,
      BottleAction.delete =>
        replyId == null ? l10n.bottleRecallConfirmTitle : l10n.flowDelete,
    };
    setState(() => _moderating = true);
    try {
      if (action == BottleAction.report) {
        final reason = await chooseBottleReportReason(context);
        if (!mounted || reason == null) return;
        await _service.report(id, replyId, reason);
        if (mounted)
          AppToast.show(l10n.commentReportSubmitted,
              tone: AppToastTone.success);
        return;
      }
      if (action == BottleAction.hide) {
        await SongBottleModerationStore.hide(replyId == null
            ? SongBottleModerationStore.bottleKey(id)
            : SongBottleModerationStore.replyKey(replyId));
        final filter = await SongBottleModerationStore.load();
        if (!mounted) return;
        setState(() => _filter = filter);
        AppToast.show(l10n.bottleModHideToast, tone: AppToastTone.success);
        if (replyId == null && _currentBottle?.id == id)
          await _discardBottle(id);
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppAlertDialog(
          title: Text(title),
          scrollable: true,
          content: Text(!deleting
              ? l10n.bottleBlockHint
              : replyId == null
                  ? l10n.bottleRecallConfirmBody('$id')
                  : l10n.bottleDeleteNote),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: deleting
                    ? FilledButton.styleFrom(
                        backgroundColor: Theme.of(ctx).colorScheme.error,
                        foregroundColor: Theme.of(ctx).colorScheme.onError)
                    : null,
                child: Text(!deleting
                    ? l10n.bottleBlockAuthor
                    : replyId == null
                        ? l10n.bottleRecallButton
                        : l10n.flowDelete)),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      if (!deleting) {
        final blockId = await _service.block(id, replyId);
        if (!mounted) return;
        AppToast.show(l10n.bottleBlockDone('$blockId'),
            tone: AppToastTone.success);
      } else {
        await _service.deleteBottle(id, replyId: replyId);
        if (!mounted) return;
        AppToast.show(
            replyId == null
                ? l10n.bottleRecalledToast('$id')
                : l10n.bottleNoteDeleted,
            tone: AppToastTone.success);
      }
      await _refreshVisibility();
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(e is AppError
          ? e
          : AppErrorMapper.from(e,
              stack: stack, stage: title, source: 'chiffonmai'));
      if (e is AppError &&
          e.httpStatus == 404 &&
          e.code != 'BOTTLE-MODERATION-UNAVAILABLE') {
        await _refreshVisibility();
      }
    } finally {
      if (mounted) setState(() => _moderating = false);
    }
  }

  Future<void> _pickComposeSong() async {
    final picked =
        await showSongBottlePickerSheet(context, initialSong: _composeSong);
    if (!mounted || picked == null) return;
    setState(() {
      _composeSong = picked.song;
      _composeLevelIndex = picked.levelIndex;
    });
  }

  Future<void> _submitBottle() async {
    if (_submitting) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final song = _composeSong;
    if (song == null) {
      AppToast.show(l10n.bottleComposeSongRequired, tone: AppToastTone.warning);
      return;
    }
    final text = _composeMsgController.text.trim();
    if (text.characters.length < 5) {
      AppToast.show(l10n.bottleComposeMessageTooShort,
          tone: AppToastTone.warning);
      return;
    }
    setState(() => _submitting = true);
    try {
      final err =
          await CommentTextValidator.validate(text, allowWhereQuestion: true);
      if (!mounted) return;
      if (err != null) {
        showBlockedContentToast(
          context,
          {l10n.bottleComposeMessageLabel: err},
        );
        return;
      }
      final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type);
      final idx = isUtage ? 5 : _composeLevelIndex;
      final ds = (!isUtage && idx < song.ds.length) ? song.ds[idx] : 0.0;
      final lv = isUtage
          ? (song.level.isNotEmpty ? song.level.first : '宴')
          : (idx < song.level.length ? song.level[idx] : '');
      final bucket = SongBottleLevelKey.bucketFromChart(
        songId: song.id,
        songType: song.type,
        level: lv,
        ds: ds,
      );
      final created = await _service.createBottle(
        songId: song.id,
        songType: song.type,
        songTitle: song.title,
        songArtist: song.basicInfo.artist,
        levelIndex: idx,
        levelLabel: bucket,
        ds: ds,
        message: text,
        isAnonymous: _composeAnonymous,
      );
      if (!mounted) return;
      _composeMsgController.clear();
      setState(() {
        _composeSong = null;
        _mineSubTab = _MineSubTab.sent;
        _tab = _BottleTab.mine;
        _mySent = [created, ..._mySent];
      });
      _loadMine();
      AppToast.show(
        l10n.bottleComposeSuccess('${created.id}'),
        tone: AppToastTone.success,
      );
      _loadStats();
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '投递漂流瓶',
                source: 'chiffonmai',
              ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _loadMine() async {
    final gen = ++_mineGeneration;
    setState(() {
      _loadingMine = true;
      _mineError = null;
    });
    try {
      final res = await _service.fetchMine();
      if (!mounted || gen != _mineGeneration) return;
      setState(() {
        _mySent = res.sent;
        _myReplied = res.replied;
        _loadingMine = false;
        _mineLoaded = true;
      });
    } catch (e, stack) {
      if (!mounted || gen != _mineGeneration) return;
      setState(() {
        _loadingMine = false;
        _mineError = e is AppError
            ? e
            : AppErrorMapper.from(e,
                stack: stack,
                stage: context.l10n.bottleTabMine,
                source: 'chiffonmai');
      });
    }
  }

  void _showRulesSheet() {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        Widget ruleCard(String title, String body) => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(ctx),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
        return Container(
          decoration: BoxDecoration(
            color: AppSurfaces.card(ctx),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppDesignTokens.radiusLarge),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.bottleRulesTitle,
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ruleCard(l10n.bottleRulesWeightTitle, l10n.bottleRulesWeightBody),
              const SizedBox(height: 8),
              ruleCard(
                  l10n.bottleRulesArchiveTitle, l10n.bottleRulesArchiveBody),
              const SizedBox(height: 8),
              ruleCard(
                  l10n.bottleRulesPrivacyTitle, l10n.bottleRulesPrivacyBody),
              const SizedBox(height: 12),
              Text(l10n.bottleSafety),
              const SizedBox(height: 6),
              const SelectableText(AppLinks.supportEmail),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.bottleRulesConfirm),
              ),
            ],
          )),
        );
      },
    );
  }

  void _onTabChanged(_BottleTab next) {
    if (_tab == next) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = next);
    if (next == _BottleTab.mine && !_mineLoaded && !_loadingMine) {
      _loadMine();
    }
  }

  String _levelChipLabel(BuildContext context, SongBottleLevelKey key) {
    final l10n = context.l10n;
    return switch (key) {
      SongBottleLevelKey.all => l10n.bottleLevelAll,
      SongBottleLevelKey.le11 => l10n.bottleLevelLe11,
      SongBottleLevelKey.utage => l10n.bottleLevelUtage,
      _ => key.apiValue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return BackgroundPageScaffold(
      title: l10n.featureSongBottle,
      resizeToAvoidBottomInset: false,
      actions: [
        IconButton(
          tooltip: l10n.blockedUsersTitle,
          onPressed: _moderating || _releasing ? null : _openBlocks,
          icon: const Icon(Icons.block_outlined),
        ),
        IconButton(
          tooltip: l10n.bottleRulesTitle,
          onPressed: _showRulesSheet,
          icon: const Icon(Icons.info_outline_rounded),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              4,
              AppDesignTokens.gutter,
              8,
            ),
            child: AnimatedChoiceBar<_BottleTab>(
              values: _BottleTab.values,
              value: _tab,
              label: (t) => switch (t) {
                _BottleTab.salvage => l10n.bottleTabSalvage,
                _BottleTab.compose => l10n.bottleTabCompose,
                _BottleTab.mine => l10n.bottleTabMine,
              },
              onChanged: _onTabChanged,
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  AppDesignTokens.gutter,
                  4,
                  AppDesignTokens.gutter,
                  24 + (bottomInset > 0 ? 0 : safeBottom),
                ),
                child: AnimatedSwitcher(
                  duration: AppDesignTokens.motion(
                    context,
                    AppDesignTokens.fastMotion,
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_tab),
                    child: switch (_tab) {
                      _BottleTab.salvage => _buildSalvageTab(context),
                      _BottleTab.compose => _buildComposeTab(context),
                      _BottleTab.mine => _buildMineTab(context),
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalvageTab(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottle = _currentBottle;
    final isHeld = bottle != null && _heldBottleId == bottle.id;
    final visibleReplies = bottle == null
        ? const <SongBottleReply>[]
        : bottle.replies.where((r) => !_filter.hidesReply(r)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.bottleOceanActiveTitle,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${_selectedLevels.contains(SongBottleLevelKey.all.apiValue) ? _stats.activeTotal : _poolCount}',
                              style: AppTheme.number(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.bottleOceanActiveUnit,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PressScale(
                    scale: 0.96,
                    child: FilledButton.icon(
                      onPressed: _drawing || _releasing
                          ? null
                          : () {
                              _excludedIds.clear();
                              _drawNext(excludeCurrent: true);
                            },
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusMedium,
                          ),
                        ),
                      ),
                      icon: _drawing
                          ? ExpressiveLoadingIndicator(
                              size: 16,
                              color: scheme.onPrimary,
                            )
                          : const Icon(Icons.sailing_rounded, size: 18),
                      label: Text(l10n.bottleDrawButton),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final lv in SongBottleLevelKey.values) ...[
                      FilterPill(
                        label: _levelChipLabel(context, lv),
                        selected: _selectedLevels.contains(lv.apiValue),
                        onTap:
                            _drawing ? null : () => _toggleLevel(lv.apiValue),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (isHeld) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.push_pin_rounded,
                  size: 16,
                  color: scheme.onPrimaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.bottleHeldBanner,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _toggleHoldBottle,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: scheme.onPrimaryContainer,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: Colors.transparent,
                  ),
                  child: Text(l10n.bottleHeldCancel),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppDesignTokens.cardGap),
        if (_loadingOcean && bottle == null)
          const AppCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 42),
              child: Center(child: ExpressiveLoadingIndicator(size: 30)),
            ),
          )
        else if (_oceanError != null && bottle == null)
          EmptyState(
            error: _oceanError,
            actionLabel: l10n.flowRetry,
            onAction: () => _heldBottleId == null
                ? _drawNext(excludeCurrent: false)
                : _restoreHeldBottle(_heldBottleId!),
          )
        else if (bottle == null)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                  ),
                  child: Icon(
                    Icons.water_rounded,
                    size: 28,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.bottleEmptyTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.bottleEmptySubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _selectedLevels
                            ..clear()
                            ..add(SongBottleLevelKey.all.apiValue);
                          _excludedIds.clear();
                        });
                        _drawNext(excludeCurrent: false);
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      child: Text(l10n.bottleResetFilterAndSeen),
                    ),
                    FilledButton(
                      onPressed: () => _onTabChanged(_BottleTab.compose),
                      child: Text(l10n.bottleGoCompose),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          AnimatedSwitcher(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 280),
            ),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: AppDesignTokens.emphasizedCurve,
                )),
                child: child,
              ),
            ),
            child: _buildBottleCard(
              context,
              bottle,
              isHeld: isHeld,
              visibleReplies: visibleReplies,
            ),
          ),
      ],
    );
  }

  Widget _buildBottleCard(
    BuildContext context,
    SongBottle bottle, {
    required bool isHeld,
    required List<SongBottleReply> visibleReplies,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      key: ValueKey('bottle-${bottle.id}'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.7),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppDesignTokens.radiusCard),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppBadge(
                      text: l10n.bottleStampMeta(
                        '${bottle.id}',
                        '${bottle.driftedCount}',
                        '${bottle.maxDrift}',
                      ),
                      background: scheme.secondaryContainer,
                      foreground: scheme.onSecondaryContainer,
                      fontSize: 11,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        formatIssueRelativeTime(context, bottle.createdAt),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    _actions(bottle.id,
                        mine: bottle.isMine, anonymous: bottle.isAnonymous),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      child: CoverUtil.buildCoverWidget(bottle.songId, 68),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            text: bottle.songTitle,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            bottle.songArtist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              SongTypeBadge(
                                songId: bottle.songId,
                                type: bottle.songType,
                                fontSize: 10,
                              ),
                              ChartDifficultyBadge(
                                songId: bottle.songId,
                                levelIndex: bottle.levelIndex,
                                label:
                                    '${ChartDifficulty.labelOf(bottle.levelIndex, isUtage: bottle.isUtage)}${bottle.displayDifficultySuffix}',
                                fontSize: 10,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildAvatar(
                            context,
                            isAnonymous: bottle.isAnonymous,
                            avatarId: bottle.authorAvatarId,
                            size: 26,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              bottle.isAnonymous
                                  ? l10n.bottleAnonymousName
                                  : bottle.authorNickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          AppBadge(
                            text: l10n.bottleSenderBadge,
                            background: AppSurfaces.card(context),
                            foreground: scheme.onSurfaceVariant,
                            numeric: false,
                            fontSize: 10,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        bottle.message,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _quickActionTile(
                        context,
                        label: l10n.bottleViewChart,
                        onTap: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SongInfoPage(
                                songId: bottle.songId,
                                initialLevelIndex: bottle.levelIndex,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickActionTile(
                        context,
                        label: l10n.bottleAddToNextPlay,
                        accent: true,
                        onTap: () => _openNextPlayDialog(bottle),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickActionTile(
                        context,
                        label: isHeld
                            ? l10n.bottleHeldButtonActive
                            : l10n.bottleHoldButton,
                        highlighted: isHeld,
                        onTap: _toggleHoldBottle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PressScale(
                  scale: 0.98,
                  child: FilledButton(
                    onPressed: _releasing || _drawing
                        ? null
                        : () => _openWriteReleaseSheet(bottle),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDesignTokens.radiusMedium,
                        ),
                      ),
                    ),
                    child: _releasing
                        ? ExpressiveLoadingIndicator(
                            size: 18,
                            color: scheme.onPrimary,
                          )
                        : Text(
                            l10n.bottleWriteAndRelease,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _releasing || _drawing
                            ? null
                            : () => _releaseBottle(bottle),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          side: BorderSide(color: scheme.outlineVariant),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium,
                            ),
                          ),
                        ),
                        child: Text(l10n.bottleSkipAndRelease),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _releasing || _drawing
                            ? null
                            : () => _drawNext(
                                  excludeCurrent: true,
                                  skipBottleId: bottle.id,
                                ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          foregroundColor: scheme.primary,
                          side: BorderSide(color: scheme.outlineVariant),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium,
                            ),
                          ),
                        ),
                        child: Text(l10n.bottleRedraw),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: scheme.outlineVariant),
                const SizedBox(height: 8),
                InkWell(
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  onTap: () =>
                      setState(() => _repliesExpanded = !_repliesExpanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.bottleFootprintsTitle(
                              '${visibleReplies.length}',
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          _repliesExpanded
                              ? l10n.bottleCollapseReplies
                              : l10n.bottleViewReplies,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_repliesExpanded) ...[
                  const SizedBox(height: 8),
                  if (visibleReplies.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l10n.bottleFootprintsEmpty,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    for (final r in visibleReplies) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusSmall,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _buildAvatar(
                                  context,
                                  isAnonymous: r.isAnonymous,
                                  avatarId: r.authorAvatarId,
                                  size: 22,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    r.isAnonymous
                                        ? l10n.bottleAnonymousName
                                        : r.authorNickname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                                if (r.isAnonymous) ...[
                                  const SizedBox(width: 5),
                                  AppBadge(
                                    text: l10n.bottleAnonymousTag,
                                    background: AppSurfaces.track(context),
                                    foreground: scheme.onSurfaceVariant,
                                    numeric: false,
                                    fontSize: 9.5,
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  formatIssueRelativeTime(context, r.createdAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                _actions(r.bottleId,
                                    replyId: r.id,
                                    mine: r.isMine,
                                    anonymous: r.isAnonymous),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              r.message,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActionTile(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    bool accent = false,
    bool highlighted = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final bg =
        highlighted ? scheme.primaryContainer : AppSurfaces.inset(context);
    final fg = highlighted
        ? scheme.onPrimaryContainer
        : (accent ? scheme.primary : scheme.onSurface);
    return PressScale(
      scale: 0.96,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComposeTab(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final song = _composeSong;
    final isUtage =
        song != null && ChartDifficulty.isUtageSong(song.id, type: song.type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.bottleComposeSongSection,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _submitting ? null : _pickComposeSong,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      splashFactory: NoSplash.splashFactory,
                      overlayColor: Colors.transparent,
                    ),
                    child: Text(l10n.bottleComposeChangeSong),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              PressScale(
                scale: 0.985,
                child: Material(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusMedium),
                  child: InkWell(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: Colors.transparent,
                    onTap: _submitting ? null : _pickComposeSong,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: song == null
                          ? Row(
                              children: [
                                Icon(
                                  Icons.library_music_outlined,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    l10n.bottleComposeSelectSongHint,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child:
                                      CoverUtil.buildCoverWidget(song.id, 54),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      MarqueeText(
                                        text: song.title,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        song.basicInfo.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          SongTypeBadge(
                                            songId: song.id,
                                            type: song.type,
                                            fontSize: 9.5,
                                          ),
                                          ChartDifficultyBadge(
                                            songId: song.id,
                                            levelIndex: isUtage
                                                ? 5
                                                : _composeLevelIndex,
                                            label: isUtage
                                                ? '${ChartDifficulty.labelOf(5, isUtage: true)} ${song.level.isNotEmpty ? song.level.first : ''}'
                                                    .trim()
                                                : '${ChartDifficulty.labelOf(_composeLevelIndex)} ${_composeLevelIndex < song.ds.length && song.ds[_composeLevelIndex] > 0 ? song.ds[_composeLevelIndex].toStringAsFixed(1) : (_composeLevelIndex < song.level.length ? song.level[_composeLevelIndex] : '')}'
                                                    .trim(),
                                            fontSize: 9.5,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              if (song != null && !isUtage) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(
                    song.ds.isNotEmpty ? song.ds.length : song.level.length,
                    (idx) {
                      final active = idx == _composeLevelIndex;
                      final bg = active
                          ? AppColors.difficultyBackgroundByIndex(
                              idx,
                              brightness: brightness,
                            )
                          : AppSurfaces.track(context);
                      final fg = active
                          ? AppColors.difficultyForegroundByIndex(
                              idx,
                              brightness: brightness,
                            )
                          : scheme.onSurfaceVariant;
                      final ds = idx < song.ds.length && song.ds[idx] > 0
                          ? song.ds[idx].toStringAsFixed(1)
                          : (idx < song.level.length ? song.level[idx] : '');
                      return PressScale(
                        scale: 0.95,
                        child: Material(
                          color: bg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusPill,
                            ),
                            side: BorderSide(
                              color: active ? fg : Colors.transparent,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusPill,
                            ),
                            splashFactory: NoSplash.splashFactory,
                            highlightColor: Colors.transparent,
                            onTap: _submitting
                                ? null
                                : () =>
                                    setState(() => _composeLevelIndex = idx),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              child: Text(
                                '${ChartDifficulty.labelOf(idx)} $ds'.trim(),
                                style: AppTheme.number(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _composeMsgController,
                enabled: !_submitting,
                minLines: 4,
                maxLines: 8,
                maxLength: 300,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                scrollPadding: const EdgeInsets.only(bottom: 96),
                decoration:
                    const InputDecoration().insetLabel(context).copyWith(
                          labelText: l10n.bottleComposeMessageLabel,
                          hintText: l10n.bottleComposeMessageHint,
                          helperText: l10n.bottleComposeMessageHelper,
                          helperMaxLines: 2,
                          alignLabelWithHint: true,
                        ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _composeAnonymous,
                onChanged: _submitting
                    ? null
                    : (v) => setState(() => _composeAnonymous = v),
                title: Text(
                  l10n.bottleComposeAnonymousTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  l10n.bottleComposeAnonymousSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Row(
                  children: [
                    _buildAvatar(
                      context,
                      isAnonymous:
                          _composeAnonymous || (_identity.nickname == null),
                      avatarId: _identity.avatarId,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _composeAnonymous || _identity.nickname == null
                            ? l10n.bottleAnonymousName
                            : _identity.nickname!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      l10n.bottleComposePreviewLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PressScale(
          scale: 0.98,
          child: FilledButton.icon(
            onPressed: _submitting ? null : _submitBottle,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
            ),
            icon: _submitting
                ? ExpressiveLoadingIndicator(
                    size: 18,
                    color: scheme.onPrimary,
                  )
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(
              l10n.bottleComposeSubmit,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMineTab(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedChoiceBar<_MineSubTab>(
          compact: true,
          values: _MineSubTab.values,
          value: _mineSubTab,
          label: (t) => switch (t) {
            _MineSubTab.sent => l10n.bottleMineSentTab('${_mySent.length}'),
            _MineSubTab.replied =>
              l10n.bottleMineRepliedTab('${_myReplied.length}'),
          },
          onChanged: (t) => setState(() => _mineSubTab = t),
        ),
        const SizedBox(height: 12),
        if (_mineError != null)
          EmptyState(
              error: _mineError,
              actionLabel: l10n.flowRetry,
              onAction: _loadMine),
        if (_loadingMine && _mySent.isEmpty && _myReplied.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 42),
            child: Center(child: ExpressiveLoadingIndicator(size: 30)),
          )
        else if (_mineError != null && _mySent.isEmpty && _myReplied.isEmpty)
          const SizedBox.shrink()
        else if (_mineSubTab == _MineSubTab.sent)
          if (_mySent.isEmpty)
            EmptyState(
              icon: Icons.sailing_outlined,
              message: l10n.bottleMineSentEmpty,
              actionLabel: l10n.bottleGoCompose,
              onAction: () => _onTabChanged(_BottleTab.compose),
            )
          else
            Column(
              children: [
                for (final item in _mySent) ...[
                  _buildMySentCard(context, item),
                  const SizedBox(height: 10),
                ],
              ],
            )
        else if (_myReplied.isEmpty)
          EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            message: l10n.bottleMineRepliedEmpty,
          )
        else
          Column(
            children: [
              for (final r in _myReplied) ...[
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SongTypeBadge(
                            songId: r.songId,
                            type: r.songType,
                            fontSize: 9.5,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: MarqueeText(
                              text: r.songTitle,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatIssueRelativeTime(context, r.createdAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          _actions(r.bottleId, replyId: r.replyId, mine: true),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusSmall,
                          ),
                        ),
                        child: Text(
                          r.isAnonymous
                              ? '[${l10n.bottleAnonymousTag}] ${r.message}'
                              : r.message,
                          style: const TextStyle(fontSize: 12.5, height: 1.45),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.bottleFromBottleMeta(
                          '${r.bottleId}',
                          r.bottleAuthorNickname,
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildMySentCard(BuildContext context, SongBottle item) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final replies = item.replies.where((r) => !_filter.hidesReply(r)).toList();
    final expanded = _expandedMineIds.contains(item.id);
    final isActive = item.status == SongBottleStatus.active;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppBadge(
                text: isActive
                    ? l10n.bottleStatusDrifting(
                        '${item.driftedCount}',
                        '${item.maxDrift}',
                      )
                    : l10n.bottleStatusArchived,
                background: isActive
                    ? scheme.primaryContainer
                    : AppSurfaces.track(context),
                foreground: isActive
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                fontSize: 11,
              ),
              if (item.isAnonymous) ...[
                const SizedBox(width: 6),
                AppBadge(
                  text: l10n.bottleAnonymousTag,
                  background: AppSurfaces.inset(context),
                  foreground: scheme.onSurfaceVariant,
                  numeric: false,
                  fontSize: 10.5,
                ),
              ],
              const Spacer(),
              Text(
                '#${item.id}',
                style: AppTheme.number(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CoverUtil.buildCoverWidget(item.songId, 50),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      text: item.songTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        SongTypeBadge(
                          songId: item.songId,
                          type: item.songType,
                          fontSize: 9.5,
                        ),
                        ChartDifficultyBadge(
                          songId: item.songId,
                          levelIndex: item.levelIndex,
                          label:
                              '${ChartDifficulty.labelOf(item.levelIndex, isUtage: item.isUtage)}${item.displayDifficultySuffix}',
                          fontSize: 9.5,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _moderating
                    ? null
                    : () => _moderate(BottleAction.delete, item.id, null),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: scheme.error,
                  splashFactory: NoSplash.splashFactory,
                  overlayColor: Colors.transparent,
                ),
                child: Text(l10n.bottleRecallButton),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Text(
              item.message,
              style: const TextStyle(fontSize: 12.5, height: 1.45),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.bottleReceivedRepliesCount('${replies.length}'),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (replies.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() {
                    if (expanded) {
                      _expandedMineIds.remove(item.id);
                    } else {
                      _expandedMineIds.add(item.id);
                    }
                  }),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: Colors.transparent,
                  ),
                  child: Text(
                    expanded
                        ? l10n.bottleCollapseReplies
                        : l10n.bottleViewReplies,
                  ),
                ),
            ],
          ),
          if (expanded) ...[
            const SizedBox(height: 6),
            for (final r in replies)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(
                        '${r.isAnonymous ? l10n.bottleAnonymousName : r.authorNickname} · ${formatIssueRelativeTime(context, r.createdAt)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      )),
                      _actions(r.bottleId,
                          replyId: r.id,
                          mine: r.isMine,
                          anonymous: r.isAnonymous),
                    ]),
                    const SizedBox(height: 3),
                    Text(
                      r.message,
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(
    BuildContext context, {
    required bool isAnonymous,
    required int? avatarId,
    required double size,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (!isAnonymous && avatarId != null && avatarId > 0) {
      return CommunityAvatar(avatarId: avatarId, size: size);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppSurfaces.track(context),
        borderRadius: BorderRadius.circular(size / 3.5),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Icon(
        Icons.person_outline_rounded,
        size: size * 0.62,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
