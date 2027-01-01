import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../entity/Community/AppIssue.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssuesService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/CommunityAvatar.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';

/// Issue 状态本地化文本。
String issueStatusLabel(BuildContext context, IssueStatus status) {
  final l10n = context.l10n;
  return switch (status) {
    IssueStatus.open => l10n.issueStatusOpen,
    IssueStatus.triaging => l10n.issueStatusTriaging,
    IssueStatus.inProgress => l10n.issueStatusInProgress,
    IssueStatus.partial => l10n.issueStatusPartial,
    IssueStatus.deferred => l10n.issueStatusDeferred,
    IssueStatus.resolved => l10n.issueStatusResolved,
    IssueStatus.closed => l10n.issueStatusClosed,
  };
}

/// Issue 实机验证状态本地化文本。
String issueVerificationLabel(
  BuildContext context,
  IssueVerificationStatus status,
) {
  final l10n = context.l10n;
  return status == IssueVerificationStatus.verified
      ? l10n.issueVerificationVerified
      : l10n.issueVerificationUnverified;
}

/// Issue 类型本地化文本。
String issueTypeLabel(BuildContext context, IssueType type) {
  final l10n = context.l10n;
  return switch (type) {
    IssueType.bug => l10n.issueTypeBug,
    IssueType.feature => l10n.issueTypeFeature,
    IssueType.other => l10n.issueTypeOther,
  };
}

/// 模块标签本地化文本。
String issueLabelText(BuildContext context, String key) {
  final l10n = context.l10n;
  return switch (key) {
    'sync' => l10n.issueLabelSync,
    'ui' => l10n.issueLabelUi,
    'score' => l10n.issueLabelScore,
    'chart' => l10n.issueLabelChart,
    'library' => l10n.issueLabelLibrary,
    'community' => l10n.issueLabelCommunity,
    'update' => l10n.issueLabelUpdate,
    'performance' => l10n.issueLabelPerformance,
    _ => key,
  };
}

/// 相对时间格式化，超出 7 天显示月-日。
String formatIssueRelativeTime(BuildContext context, DateTime? dt) {
  if (dt == null) return '';
  final l10n = context.l10n;
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.isNegative || diff.inMinutes < 1) return l10n.flowJustNow;
  if (diff.inMinutes < 60) {
    return l10n.flowP0MinutesAgo2('${diff.inMinutes}');
  }
  if (diff.inHours < 24) {
    return l10n.flowP0HoursAgo2('${diff.inHours}');
  }
  if (diff.inDays < 7) {
    return l10n.flowP0DaysAgo2('${diff.inDays}');
  }
  final mm = dt.month.toString().padLeft(2, '0');
  final dd = dt.day.toString().padLeft(2, '0');
  return dt.year == now.year ? '$mm-$dd' : '${dt.year}-$mm-$dd';
}

/// Issue 状态胶囊徽章（带状态圆点）。
class IssueStatusBadge extends StatelessWidget {
  final IssueStatus status;
  final double fontSize;

  const IssueStatusBadge({
    super.key,
    required this.status,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    final palette =
        AppColors.issueStatusColors(status.apiValue, Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: palette.dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            issueStatusLabel(context, status),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// Issue 实机验证状态胶囊徽章（简化展示：已实机验证 / 未实机验证）。
class IssueVerificationBadge extends StatelessWidget {
  final IssueVerificationStatus status;
  final double fontSize;

  const IssueVerificationBadge({
    super.key,
    required this.status,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final verified = status == IssueVerificationStatus.verified;
    final palette = AppColors.issueVerificationColors(
      status.apiValue,
      Theme.of(context).brightness,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.verified_outlined : Icons.hourglass_bottom_rounded,
            size: fontSize + 1.5,
            color: palette.foreground,
          ),
          const SizedBox(width: 4),
          Text(
            issueVerificationLabel(context, status),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// Issue 类型徽章。
class IssueTypeBadge extends StatelessWidget {
  final IssueType type;
  final double fontSize;

  const IssueTypeBadge({
    super.key,
    required this.type,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    final palette =
        AppColors.issueTypeColors(type.apiValue, Theme.of(context).brightness);
    final icon = switch (type) {
      IssueType.bug => Icons.bug_report_outlined,
      IssueType.feature => Icons.auto_awesome_outlined,
      IssueType.other => Icons.chat_bubble_outline_rounded,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: palette.foreground),
          const SizedBox(width: 4),
          Text(
            issueTypeLabel(context, type),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// 列表与详情共用的作者头像组件：有头像 ID 走社区头像，匿名展示简约图标。
class IssueAuthorAvatar extends StatelessWidget {
  final int? avatarId;
  final bool isOfficial;
  final double size;

  const IssueAuthorAvatar({
    super.key,
    this.avatarId,
    this.isOfficial = false,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (avatarId != null && avatarId! > 0) {
      return CommunityAvatar(avatarId: avatarId!, size: size);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isOfficial
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(size / 4),
        border: Border.all(
          color: isOfficial ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: Icon(
        isOfficial ? Icons.verified_user_rounded : Icons.person_outline_rounded,
        size: size * 0.6,
        color: isOfficial ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
    );
  }
}

/// 同求 / 我也遇到 (+1) 投票按钮，带按压缩放和状态配色。
class IssueUpvoteButton extends StatelessWidget {
  final int count;
  final bool hasUpvoted;
  final bool busy;
  final String? label;
  final VoidCallback? onTap;

  const IssueUpvoteButton({
    super.key,
    required this.count,
    required this.hasUpvoted,
    this.busy = false,
    this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = hasUpvoted ? scheme.primaryContainer : AppSurfaces.inset(context);
    final fg = hasUpvoted ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final borderColor = hasUpvoted ? scheme.primary : scheme.outlineVariant;

    return PressScale(
      scale: 0.94,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
          side: BorderSide(color: borderColor.withValues(alpha: 0.7)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasUpvoted
                      ? Icons.thumb_up_rounded
                      : Icons.thumb_up_outlined,
                  size: 14,
                  color: fg,
                ),
                const SizedBox(width: 5),
                if (label != null) ...[
                  Text(
                    label!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  '$count',
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 待上传的本地附图条目。
class PickedIssueImage {
  final XFile file;
  final Uint8List bytes;

  const PickedIssueImage({
    required this.file,
    required this.bytes,
  });
}

/// 共用相册选图逻辑：按上限裁剪张数并校验单张 <= 4 MB。
Future<List<PickedIssueImage>> pickIssueImages(
  BuildContext context, {
  required int currentCount,
  int maxCount = IssuesService.maxImagesPerItem,
}) async {
  final l10n = context.l10n;
  final remaining = maxCount - currentCount;
  if (remaining <= 0) {
    AppToast.show(l10n.issueImageLimitReached, tone: AppToastTone.warning);
    return const [];
  }

  final picker = ImagePicker();
  final picked = await picker.pickMultiImage(
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 82,
    limit: remaining > 1 ? remaining : null,
  );
  if (picked.isEmpty) return const [];

  var exceededCount = false;
  var tooLarge = false;
  final result = <PickedIssueImage>[];
  for (final file in picked) {
    if (result.length >= remaining) {
      exceededCount = true;
      break;
    }
    // 选图器返回的文件可能未被压缩，先检查长度并限制实际读取量。
    final size = await file.length();
    if (size > IssuesService.maxImageBytes) {
      tooLarge = true;
      continue;
    }
    if (size <= 0) continue;
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in file.openRead(0, size)) {
      buffer.add(chunk);
    }
    final bytes = buffer.takeBytes();
    if (bytes.isEmpty) continue;
    if (bytes.length > IssuesService.maxImageBytes) {
      tooLarge = true;
      continue;
    }
    result.add(PickedIssueImage(file: file, bytes: bytes));
  }
  if (exceededCount) {
    AppToast.show(l10n.issueImageLimitReached, tone: AppToastTone.warning);
  } else if (tooLarge) {
    AppToast.show(l10n.issueImageTooLarge, tone: AppToastTone.warning);
  }
  return result;
}

/// 弹出全屏毛玻璃图片预览浮层，支持多图左右滑动、双指缩放与来源提示。
Future<void> showIssueImageGallery(
  BuildContext context, {
  required List<ImageProvider> providers,
  int initialIndex = 0,
  String? sourceLabel,
}) {
  if (providers.isEmpty) return Future<void>.value();
  final safeInitial = initialIndex.clamp(0, providers.length - 1);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.flowCloseImage,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    transitionDuration:
        AppDesignTokens.motion(context, const Duration(milliseconds: 200)),
    pageBuilder: (dialogContext, animation, secondaryAnimation) =>
        _IssueImageGalleryOverlay(
      providers: providers,
      initialIndex: safeInitial,
      sourceLabel: sourceLabel,
    ),
  );
}

class _IssueImageGalleryOverlay extends StatefulWidget {
  final List<ImageProvider> providers;
  final int initialIndex;
  final String? sourceLabel;

  const _IssueImageGalleryOverlay({
    required this.providers,
    required this.initialIndex,
    this.sourceLabel,
  });

  @override
  State<_IssueImageGalleryOverlay> createState() =>
      _IssueImageGalleryOverlayState();
}

class _IssueImageGalleryOverlayState extends State<_IssueImageGalleryOverlay> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final padding = MediaQuery.paddingOf(context);
    final total = widget.providers.length;
    final headerText = widget.sourceLabel != null && widget.sourceLabel!.isNotEmpty
        ? '${widget.sourceLabel!} · ${_currentIndex + 1} / $total'
        : '${_currentIndex + 1} / $total';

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
          PageView.builder(
            controller: _pageController,
            itemCount: total,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (ctx, index) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 5.0,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        padding.top + 56,
                        12,
                        padding.bottom + 24,
                      ),
                      child: Image(
                        image: widget.providers[index],
                        fit: BoxFit.contain,
                        loadingBuilder: (_, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: ExpressiveLoadingIndicator.contained(
                              size: 44,
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white70,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l10n.issueImageLoadFailed,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: padding.top + 10,
            left: 14,
            right: 14,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(
                      AppDesignTokens.radiusPill,
                    ),
                  ),
                  child: Text(
                    headerText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: l10n.featureClose,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 反馈正文与评论卡片通用的附图入口条（按钮 + 缩略图，点击弹出全屏图片浮层）。
class IssueAttachmentStrip extends StatelessWidget {
  final List<String> images;
  final String sourceLabel;

  const IssueAttachmentStrip({
    super.key,
    required this.images,
    required this.sourceLabel,
  });

  void _openAt(BuildContext context, int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    showIssueImageGallery(
      context,
      providers: [
        for (final url in images) CachedNetworkImageProvider(url),
      ],
      initialIndex: index,
      sourceLabel: sourceLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PressScale(
          scale: 0.96,
          child: Material(
            color: AppSurfaces.inset(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              onTap: () => _openAt(context, 0),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: 15,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.issueViewImages('${images.length}'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (var i = 0; i < images.length; i++)
          PressScale(
            scale: 0.94,
            child: GestureDetector(
              onTap: () => _openAt(context, i),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: CachedNetworkImage(
                  imageUrl: images[i],
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AppSurfaces.inset(context),
                    child: const Center(
                      child: ExpressiveLoadingIndicator(size: 16),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AppSurfaces.inset(context),
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
