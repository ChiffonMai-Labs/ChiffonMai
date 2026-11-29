import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../../service/About/AnnouncementService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AnnouncementDialog.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ImageLoadingIndicator.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

DateTime _beijing(DateTime date) => date.toUtc().add(const Duration(hours: 8));

String _formatDate(DateTime date) {
  final b = _beijing(date);
  final m = b.month.toString().padLeft(2, '0');
  final d = b.day.toString().padLeft(2, '0');
  return '${b.year}-$m-$d';
}

String _formatDateTime(DateTime date) {
  final b = _beijing(date);
  final m = b.month.toString().padLeft(2, '0');
  final d = b.day.toString().padLeft(2, '0');
  final hh = b.hour.toString().padLeft(2, '0');
  final mm = b.minute.toString().padLeft(2, '0');
  return '${b.year}-$m-$d $hh:$mm';
}

String _formatRelativeTime(BuildContext context, DateTime date) {
  final l10n = context.l10n;
  final diff = DateTime.now().toUtc().difference(date.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) {
    return l10n.announcementRelativeJustNow;
  }
  if (diff.inHours < 1) {
    return l10n.announcementRelativeMinutesAgo('${diff.inMinutes}');
  }
  if (diff.inDays < 1) {
    return l10n.announcementRelativeHoursAgo('${diff.inHours}');
  }
  return l10n.announcementRelativeDaysAgo('${diff.inDays}');
}

String _formatListTime(BuildContext context, DateTime date) {
  final days = DateTime.now().toUtc().difference(date.toUtc()).inDays;
  if (days >= 0 && days < 7) {
    return _formatRelativeTime(context, date);
  }
  return _formatDate(date);
}

class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  final _service = AnnouncementService();
  final _items = <AnnouncementSummary>[];
  final ListEntrance _entrance = ListEntrance();
  Set<String> _readVersions = const {};
  int? _nextOffset;
  bool _loading = false;
  bool _error = false;
  AppError? _loadError;

  @override
  void initState() {
    super.initState();
    AnnouncementService.readRevision.addListener(_syncReadVersions);
    _load();
  }

  @override
  void dispose() {
    AnnouncementService.readRevision.removeListener(_syncReadVersions);
    super.dispose();
  }

  Future<void> _syncReadVersions() async {
    final read = await _service.loadReadVersions();
    if (!mounted) return;
    setState(() => _readVersions = read);
    _service.syncUnreadFromList(_items, read);
  }

  Future<void> _load({bool append = false}) async {
    if (_loading) return;
    final offset = append ? _nextOffset : 0;
    if (offset == null) return;
    setState(() {
      _loading = true;
      _error = false;
      _loadError = null;
    });
    try {
      final pageFuture = _service.loadList(offset: offset);
      final readFuture = _service.loadReadVersions();
      final page = await pageFuture;
      final read = await readFuture;
      if (!mounted) return;
      setState(() {
        if (!append) _items.clear();
        final ids = _items.map((item) => item.id).toSet();
        _items.addAll(page.items.where((item) => ids.add(item.id)));
        _nextOffset = page.nextOffset;
        _readVersions = read;
      });
      _service.syncUnreadFromList(_items, read);
    } catch (e, stack) {
      if (mounted) {
        setState(() {
          _error = true;
          _loadError = AppErrorMapper.from(
            e,
            stack: stack,
            stage: '加载公告列表',
            source: 'chiffonmai',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    if (_items.isEmpty) return;
    await _service.markAllRead(_items);
    final read = await _service.loadReadVersions();
    if (!mounted) return;
    setState(() => _readVersions = read);
    AppToast.show(context.l10n.announcementMarkedAllRead,
        tone: AppToastTone.success);
  }

  Future<void> _open(AnnouncementSummary item) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await _service.markRead(item.id, item.revision);
    final read = await _service.loadReadVersions();
    if (mounted) {
      setState(() => _readVersions = read);
      _service.syncUnreadFromList(_items, read);
    }
    if (!mounted) return;
    final latest = await Navigator.of(context).push<Announcement>(
      MaterialPageRoute(
        builder: (_) => AnnouncementDetailPage(
          announcementId: item.id,
          summary: item,
          service: _service,
        ),
      ),
    );
    if (!mounted || latest == null) return;
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      setState(() {
        _items[idx] = _items[idx].copyWith(
          viewCount: latest.viewCount,
          updatedAt: latest.updatedAt,
        );
      });
    }
  }

  bool get _hasUnread =>
      _items.any((item) => !_readVersions.contains(item.version));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasFooter = _nextOffset != null || _loading || _error;
    return BackgroundPageScaffold(
      title: l10n.announcementTitle,
      actions: [
        IconButton(
          tooltip: l10n.announcementMarkAllRead,
          onPressed: _hasUnread && !_loading ? _markAllRead : null,
          icon: const Icon(Icons.done_all_rounded),
        ),
        IconButton(
          tooltip: l10n.flowRetry,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: _items.isEmpty
          ? _loading
              ? const _AnnouncementLoading()
              : _error
                  ? _AnnouncementError(
                      error: _loadError,
                      onRetry: _load,
                    )
                  : EmptyState(
                      icon: Icons.campaign_outlined,
                      title: l10n.announcementEmpty,
                    )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                6,
                AppDesignTokens.gutter,
                MediaQuery.paddingOf(context).bottom + 16,
              ),
              itemCount: _items.length + (hasFooter ? 1 : 0),
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppDesignTokens.cardGap),
              itemBuilder: (context, index) {
                if (index == _items.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: _loading
                        ? const SmoothLinearProgressIndicator()
                        : Center(
                            child: TextButton(
                              onPressed: () =>
                                  _load(append: _nextOffset != null),
                              child: Text(_error
                                  ? l10n.flowRetry
                                  : l10n.announcementLoadMore),
                            ),
                          ),
                  );
                }
                final item = _items[index];
                final unread = !_readVersions.contains(item.version);
                return _entrance.wrap(
                  _items.isEmpty ? null : _items.first.id,
                  index,
                  _AnnouncementCard(
                    item: item,
                    unread: unread,
                    onTap: () => _open(item),
                  ),
                  key: ValueKey(item.id),
                  maxAnimatedIndex: 8,
                );
              },
            ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.item,
    required this.unread,
    required this.onTap,
  });

  final AnnouncementSummary item;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = item.publishedAt;
    final hasCover =
        item.coverImageUrl != null && item.coverImageUrl!.isNotEmpty;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.isPinned || unread) ...[
                  Row(
                    children: [
                      if (item.isPinned) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusPill),
                          ),
                          child: Text(
                            l10n.announcementPinned,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (unread)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: scheme.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                if (item.summary.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    item.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (date != null) ...[
                      Text(
                        _formatListTime(context, date),
                        style: AppTheme.number(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Icon(
                      Icons.visibility_outlined,
                      size: 13.5,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${item.viewCount}',
                      style: AppTheme.number(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (hasCover) ...[
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: SizedBox(
                width: 76,
                height: 76,
                child: CachedNetworkImage(
                  imageUrl: item.coverImageUrl!,
                  cacheKey:
                      'announcement:thumb:${item.version}:${item.coverImageUrl}',
                  memCacheWidth: 300,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const ImageLoadingIndicator(),
                  errorWidget: (_, __, ___) => ColoredBox(
                    color: AppSurfaces.inset(context),
                    child: Icon(
                      Icons.image_outlined,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AnnouncementDetailPage extends StatefulWidget {
  const AnnouncementDetailPage({
    super.key,
    required this.announcementId,
    this.summary,
    this.initialAnnouncement,
    AnnouncementService? service,
  }) : _service = service;

  final String announcementId;
  final AnnouncementSummary? summary;
  final Announcement? initialAnnouncement;
  final AnnouncementService? _service;

  @override
  State<AnnouncementDetailPage> createState() => _AnnouncementDetailPageState();
}

class _AnnouncementDetailPageState extends State<AnnouncementDetailPage> {
  late final AnnouncementService _service =
      widget._service ?? AnnouncementService();
  late Future<Announcement> _detail;
  Announcement? _loaded;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _loaded = widget.initialAnnouncement;
    _detail = _fetch(trackView: true);
  }

  Future<Announcement> _fetch({required bool trackView}) async {
    final result =
        await _service.loadDetail(widget.announcementId, trackView: trackView);
    unawaited(_service.markRead(result.id, result.revision));
    _loaded = result;
    return result;
  }

  void _refresh() {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _detail = _fetch(trackView: false).whenComplete(() {
        if (mounted) setState(() => _refreshing = false);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_loaded);
        }
      },
      child: BackgroundPageScaffold(
        title: l10n.announcementDetail,
        onBack: () => Navigator.of(context).pop(_loaded),
        actions: [
          IconButton(
            tooltip: l10n.flowRetry,
            onPressed: _refreshing ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        child: FutureBuilder<Announcement>(
          future: _detail,
          initialData: widget.initialAnnouncement,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done &&
                snapshot.data == null) {
              return const _AnnouncementLoading();
            }
            final value = snapshot.data;
            if (value == null) {
              return _AnnouncementError(onRetry: _refresh);
            }
            final published = value.publishedAt;
            final updated = value.updatedAt ?? published;
            final trimmedAuthor = value.author.trim();
            final avatarChar = trimmedAuthor.isNotEmpty
                ? String.fromCharCode(trimmedAuthor.runes.first)
                : 'C';
            final showStandaloneCover = value.coverImageUrl != null &&
                value.coverImageUrl!.isNotEmpty &&
                !value.blocks.any((b) =>
                    b.type == 'image' && b.content == value.coverImageUrl);

            return ListView(
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                10,
                AppDesignTokens.gutter,
                MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                EntranceAnimation(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          value.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: scheme.primaryContainer,
                            foregroundColor: scheme.onPrimaryContainer,
                            child: Text(
                              avatarChar,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  value.author,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 2,
                                  crossAxisAlignment:
                                      WrapCrossAlignment.center,
                                  children: [
                                    if (published != null)
                                      Text(
                                        '${_formatDateTime(published)} · ${_formatRelativeTime(context, published)}',
                                        style: AppTheme.number(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.visibility_outlined,
                                          size: 13.5,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${value.viewCount}',
                                          style: AppTheme.number(
                                            fontSize: 12,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (showStandaloneCover) ...[
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium),
                          child: CachedNetworkImage(
                            imageUrl: value.coverImageUrl!,
                            cacheKey:
                                'announcement:detailcover:${value.version}:${value.coverImageUrl}',
                            memCacheWidth: 1200,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const SizedBox(
                              height: 160,
                              child: ImageLoadingIndicator(),
                            ),
                            errorWidget: (_, __, ___) =>
                                const SizedBox.shrink(),
                            imageBuilder: (_, provider) =>
                                AnnouncementZoomableImage(
                              provider: provider,
                              label: l10n.flowEnlargeAnnouncementImage,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
                EntranceAnimation(
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnnouncementContent(value: value),
                      if (updated != null) ...[
                        const SizedBox(height: 4),
                        Divider(height: 24, color: scheme.outlineVariant),
                        Text(
                          l10n.announcementLastUpdated(
                              _formatDateTime(updated)),
                          style: AppTheme.number(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AnnouncementLoading extends StatelessWidget {
  const _AnnouncementLoading();

  @override
  Widget build(BuildContext context) => const Center(
        child: SizedBox(width: 120, child: SmoothLinearProgressIndicator()),
      );
}

class _AnnouncementError extends StatelessWidget {
  const _AnnouncementError({
    required this.onRetry,
    this.error,
  });

  final AppError? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.cloud_off_outlined,
        title: context.l10n.announcementLoadFailed,
        error: error,
        actionLabel: context.l10n.flowRetry,
        actionIcon: Icons.refresh_rounded,
        onAction: onRetry,
      );
}
