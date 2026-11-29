import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:markdown_widget/markdown_widget.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../page/About/AnnouncementsPage.dart';
import '../service/About/AnnouncementService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/ExternalLaunchUtil.dart';
import '../widgets/AppDialogs.dart';
import 'AppToast.dart';
import 'AppUi.dart' show PressScale;
import 'ImageLoadingIndicator.dart';
import 'SmoothLinearProgressIndicator.dart';

Future<void> showAnnouncementDialog(BuildContext context, Announcement value,
    {AnnouncementService? service}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final effectiveService = service ?? AnnouncementService();
  var openDetail = false;
  final route = DialogRoute<bool>(
    context: context,
    builder: (_) => _AnnouncementDialog(
      value: value,
      service: effectiveService,
    ),
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  final result = await navigator.push(route);
  openDetail = result == true;
  // 等退出动画结束，下一条启动提示才可以接着显示。
  await route.completed;
  if (openDetail && navigator.mounted) {
    await navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AnnouncementDetailPage(
          announcementId: value.id,
          initialAnnouncement: value,
          service: effectiveService,
        ),
      ),
    );
  }
}

class _AnnouncementDialog extends StatefulWidget {
  const _AnnouncementDialog({required this.value, required this.service});
  final Announcement value;
  final AnnouncementService service;

  @override
  State<_AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<_AnnouncementDialog> {
  bool _dismiss = false;
  bool _saving = false;
  String? _error;

  Future<void> _confirm({required bool openDetail}) async {
    if (_saving) return;
    if (_dismiss) {
      setState(() {
        _saving = true;
        _error = null;
      });
      try {
        await widget.service.dismiss(widget.value);
      } catch (_) {
        if (mounted) {
          setState(() {
            _saving = false;
            _error = context.l10n.flowSettingsWereNotSavedPleaseRetry;
          });
        }
        return;
      }
    }
    if (openDetail) {
      unawaited(widget.service.markRead(widget.value.id, widget.value.revision));
    }
    if (mounted) Navigator.of(context).pop(openDetail);
  }

  String _formatDate(DateTime date) {
    final beijing = date.toUtc().add(const Duration(hours: 8));
    final m = beijing.month.toString().padLeft(2, '0');
    final d = beijing.day.toString().padLeft(2, '0');
    return '${beijing.year}-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = widget.value;
    final coverUrl = value.effectiveCoverUrl;
    final preview = value.previewText;
    final published = value.publishedAt;
    final metaParts = <String>[
      value.author,
      if (published != null) _formatDate(published),
    ];

    return PopScope(
      canPop: !_saving,
      child: AppAlertDialog(
        content: SizedBox(
          width: 440,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .68),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusPill),
                      ),
                      child: Text(
                        value.isPinned
                            ? l10n.announcementPinnedTitle
                            : l10n.announcementTitle,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    value.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (coverUrl != null) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusMedium),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: CachedNetworkImage(
                          imageUrl: coverUrl,
                          cacheKey: 'announcement:cover:${value.version}:$coverUrl',
                          memCacheWidth: 1000,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const SizedBox(
                            height: 140,
                            child: ImageLoadingIndicator(),
                          ),
                          errorWidget: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ],
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      preview,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.55,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    metaParts.join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.flowDoNotShowThisAnnouncementAgain),
                    value: _dismiss,
                    onChanged: _saving
                        ? null
                        : (checked) =>
                            setState(() => _dismiss = checked ?? false),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child:
                          Text(_error!, style: TextStyle(color: scheme.error)),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => _confirm(openDetail: false),
            child: Text(_saving ? l10n.flowSaving : l10n.featureGotIt),
          ),
          TextButton(
            onPressed: _saving ? null : () => _confirm(openDetail: true),
            child: Text(l10n.announcementViewDetail),
          ),
        ],
      ),
    );
  }
}

/// 公告正文内容渲染：文本块支持 Markdown 排版与外链点击，图片块支持缓存加载与放大查看。
class AnnouncementContent extends StatelessWidget {
  const AnnouncementContent({super.key, required this.value});

  final Announcement value;

  Future<void> _openLink(BuildContext context, String raw) async {
    final uri = Uri.tryParse(raw);
    if (uri == null || !['https', 'http', 'mailto'].contains(uri.scheme)) {
      return;
    }
    try {
      if (await ExternalLaunchUtil.open(uri)) return;
    } catch (_) {}
    if (context.mounted) {
      AppToast.show(context.l10n.flowCouldNotOpenTheLinkTryAgain,
          tone: AppToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final base = theme.brightness == Brightness.dark
        ? MarkdownConfig.darkConfig
        : MarkdownConfig.defaultConfig;
    final config = base.copy(configs: [
      PConfig(
        textStyle: (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
          fontSize: 15,
          color: scheme.onSurface,
          height: 1.7,
        ),
      ),
      _AnnouncementHeadingConfig(
        'h1',
        (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
          height: 1.4,
        ),
      ),
      _AnnouncementHeadingConfig(
        'h2',
        (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          height: 1.45,
        ),
      ),
      _AnnouncementHeadingConfig(
        'h3',
        (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          height: 1.5,
        ),
      ),
      LinkConfig(
        style: TextStyle(
          color: scheme.primary,
          decoration: TextDecoration.underline,
        ),
        onTap: (href) => _openLink(context, href),
      ),
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in value.blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: block.type == 'text'
                ? MarkdownBlock(
                    data: block.content,
                    selectable: true,
                    config: config,
                  )
                : _AnnouncementImage(block: block, version: value.version),
          ),
      ],
    );
  }
}

class _AnnouncementHeadingConfig extends HeadingConfig {
  const _AnnouncementHeadingConfig(this.tag, this.style);
  @override
  final String tag;
  @override
  final TextStyle style;
  @override
  EdgeInsets get padding => const EdgeInsets.only(top: 12, bottom: 6);
}

class _AnnouncementImage extends StatefulWidget {
  const _AnnouncementImage({required this.block, required this.version});
  final AnnouncementBlock block;
  final String version;
  @override
  State<_AnnouncementImage> createState() => _AnnouncementImageState();
}

class _AnnouncementImageState extends State<_AnnouncementImage> {
  int _retry = 0;
  bool _retrying = false;
  String get _cacheKey =>
      'announcement:${widget.version}:${widget.block.content}';

  Future<void> _retryImage() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await CachedNetworkImage.evictFromCache(widget.block.content,
          cacheKey: _cacheKey);
    } finally {
      if (mounted) {
        setState(() {
          _retry++;
          _retrying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CachedNetworkImage(
          key: ValueKey(_retry),
          imageUrl: widget.block.content,
          cacheKey: _cacheKey,
          memCacheWidth: 1200,
          width: double.infinity,
          fit: BoxFit.contain,
          placeholder: (context, url) => const Padding(
              padding: EdgeInsets.all(24),
              child: Column(children: [
                Icon(Icons.image_outlined),
                SizedBox(height: 12),
                SmoothLinearProgressIndicator()
              ])),
          errorWidget: (context, url, error) => Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: scheme.surfaceContainerHighest,
            child: Column(children: [
              const Icon(Icons.broken_image_outlined),
              const SizedBox(height: 8),
              TextButton.icon(
                  onPressed: _retrying ? null : _retryImage,
                  icon: const Icon(Icons.refresh),
                  label:  Text(context.l10n.flowCouldNotLoadImageTapToRetry)),
            ]),
          ),
          imageBuilder: (_, provider) => AnnouncementZoomableImage(
            provider: provider,
            label: widget.block.caption.isEmpty
                ? context.l10n.flowEnlargeAnnouncementImage
                : widget.block.caption,
            caption: widget.block.caption,
          ),
        ),
      ),
      if (widget.block.caption.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(widget.block.caption,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant)),
        ),
    ]);
  }
}

/// 可点击全屏虚化放大的公告图片，并在右下角叠加放大提示角标。
class AnnouncementZoomableImage extends StatelessWidget {
  const AnnouncementZoomableImage({
    super.key,
    required this.provider,
    required this.label,
    this.caption = '',
  });

  final ImageProvider provider;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: PressScale(
        child: GestureDetector(
          onTap: () =>
              showAnnouncementImageViewer(context, provider, caption: caption),
          child: Stack(
            children: [
              Image(
                image: provider,
                width: double.infinity,
                fit: BoxFit.contain,
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.zoom_in_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 在当前页面上方直接叠加虚化背景的全屏公告图片预览浮层。
Future<void> showAnnouncementImageViewer(
  BuildContext context,
  ImageProvider provider, {
  String caption = '',
}) {
  final trimmedCaption = caption.trim();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.flowCloseImage,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration:
        AppDesignTokens.motion(context, const Duration(milliseconds: 200)),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final padding = MediaQuery.paddingOf(dialogContext);
      return Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: const ColoredBox(color: Colors.transparent),
              ),
            ),
            // 点一下空白处或图片关闭；双指缩放查看细节
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(dialogContext).pop(),
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 6,
                child: Center(
                  child: Image(image: provider, fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: padding.top + 8,
              right: 12,
              child: IconButton.filledTonal(
                tooltip: dialogContext.l10n.featureClose,
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
            if (trimmedCaption.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: padding.bottom + 16,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.58),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                      ),
                      child: Text(
                        trimmedCaption,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
