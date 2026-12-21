import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/LocalizationsExtension.dart';
import '../page/Community/IssuesBoardPage.dart';
import '../page/Library/CharterProfilePage.dart';
import '../page/Library/SongSearchPage.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/CharterCatalog.dart';
import 'AppToast.dart';
import 'AppUi.dart';

void openCharterProfile(
  BuildContext context,
  String name, {
  Route<dynamic>? searchOriginRoute,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => CharterProfilePage(
      name: name,
      searchOriginRoute: searchOriginRoute,
    ),
  ));
}

void openCharterProposals(BuildContext context, {bool popFirst = false}) {
  final navigator = Navigator.of(context);
  FocusManager.instance.primaryFocus?.unfocus();
  if (popFirst) navigator.pop();
  navigator.push(MaterialPageRoute<void>(
    builder: (_) => const IssuesBoardPage(charterProposals: true),
  ));
}

Widget _tag(BuildContext context, String label, {bool secondary = false}) {
  final colors = Theme.of(context).colorScheme;
  return AppBadge(
    text: label,
    numeric: false,
    fontSize: 10.5,
    background: secondary ? colors.secondaryContainer : colors.primaryContainer,
    foreground:
        secondary ? colors.onSecondaryContainer : colors.onPrimaryContainer,
  );
}

bool _isOfficialCredit(CharterCredit credit) =>
    credit.sources.any((s) => s.host == 'info-chunithm.sega.jp');

String _confidence(BuildContext context, CharterCredit credit) {
  final l = context.l10n;
  if (credit.names.isEmpty) return l.charterPending;
  if (_isOfficialCredit(credit)) return l.charterOfficial;
  return credit.sources.isEmpty ? l.charterListed : l.charterCommunity;
}

Widget _statusPill(
  BuildContext context, {
  required CharterCredit credit,
  String? text,
  VoidCallback? onTap,
  bool showChevron = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final official = _isOfficialCredit(credit);
  final dotColor = official
      ? scheme.primary
      : credit.names.isEmpty
          ? scheme.outline
          : scheme.onSurfaceVariant.withValues(alpha: 0.72);
  final pill = Material(
    color: official
        ? scheme.primaryContainer.withValues(alpha: 0.55)
        : AppSurfaces.card(context),
    shape: StadiumBorder(
      side: BorderSide(
        color: official
            ? scheme.primary.withValues(alpha: 0.25)
            : scheme.outlineVariant.withValues(alpha: 0.45),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text ?? _confidence(context, credit),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: official
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (showChevron) ...[
              const SizedBox(width: 1),
              Icon(
                Icons.chevron_right_rounded,
                size: 14,
                color: official
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (onTap == null) return pill;
  return PressScale(scale: 0.96, child: pill);
}

Widget _charterPill(
  BuildContext context, {
  required String label,
  VoidCallback? onTap,
  IconData? leadingIcon,
  IconData? trailingIcon,
  bool inset = false,
  bool subtle = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final bg = subtle
      ? scheme.secondaryContainer.withValues(alpha: 0.42)
      : inset
          ? AppSurfaces.inset(context)
          : AppSurfaces.card(context);
  final fg = subtle ? scheme.onSecondaryContainer : scheme.onSurface;
  final pill = Material(
    color: bg,
    shape: StadiumBorder(
      side: subtle
          ? BorderSide.none
          : BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: subtle ? 8 : 9,
          vertical: subtle ? 3.5 : 4.5,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 13.5, color: scheme.primary),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: subtle ? 11.5 : 12,
                  fontWeight: subtle ? FontWeight.w500 : FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 3),
              Icon(
                trailingIcon,
                size: 13,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (onTap == null) return pill;
  return PressScale(scale: 0.96, child: pill);
}

/// 谱师纠错与提案说明横幅（B 方案卡片），替代看板与提交页的裸说明文本。
class CharterProposalNoticeCard extends StatelessWidget {
  const CharterProposalNoticeCard({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Icon(
              Icons.how_to_vote_outlined,
              size: 19,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 三个选择器与档案共用，原署名、玩家叫法和检索写法分别展示。
class CharterLabels extends StatelessWidget {
  const CharterLabels(
    this.profile, {
    super.key,
    this.inProfile = false,
    this.highlightQuery = '',
  });

  final CharterProfile profile;
  final bool inProfile;
  final String highlightQuery;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (inProfile) {
      final hasAny = profile.aliases.isNotEmpty ||
          profile.nicknames.isNotEmpty ||
          profile.keywords.isNotEmpty;
      if (!hasAny) return const SizedBox.shrink();

      Widget groupCard({
        required String title,
        required List<String> values,
        required bool secondary,
      }) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.38),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _tag(context, title, secondary: secondary),
                  const SizedBox(width: 8),
                  Text(
                    '${values.length}',
                    style: AppTheme.number(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final word in values)
                    if (!secondary)
                      _charterPill(
                        context,
                        label: word,
                        trailingIcon: Icons.info_outline_rounded,
                        onTap: () => showCharterCredit(
                          context,
                          CharterCatalog.current.credit(word),
                        ),
                      )
                    else
                      _charterPill(
                        context,
                        label: word,
                        subtle: true,
                      ),
                ],
              ),
            ],
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (profile.aliases.isNotEmpty)
            groupCard(
              title: l.charterAlias,
              values: profile.aliases,
              secondary: false,
            ),
          if (profile.nicknames.isNotEmpty) ...[
            if (profile.aliases.isNotEmpty) const SizedBox(height: 8),
            groupCard(
              title: l.charterNickname,
              values: profile.nicknames,
              secondary: true,
            ),
          ],
          if (profile.keywords.isNotEmpty) ...[
            if (profile.aliases.isNotEmpty || profile.nicknames.isNotEmpty)
              const SizedBox(height: 8),
            groupCard(
              title: l.charterKeyword,
              values: profile.keywords,
              secondary: true,
            ),
          ],
          if (profile.nicknames.isNotEmpty || profile.keywords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.5),
                  child: Icon(
                    Icons.search_rounded,
                    size: 13.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    l.charterSearchOnly,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }

    // 选择器紧凑模式：去掉 #id 噪音，仅在无马甲或命中搜索词时补充俗称 / 搜索词。
    final q = highlightQuery.trim().toLowerCase();
    final showAliases = profile.aliases.isNotEmpty;
    final showNicknames = profile.nicknames.isNotEmpty &&
        (!showAliases ||
            (q.isNotEmpty &&
                profile.nicknames.any((w) => w.toLowerCase().contains(q))));
    final showKeywords = profile.keywords.isNotEmpty &&
        ((!showAliases && profile.nicknames.isEmpty) ||
            (q.isNotEmpty &&
                profile.keywords.any((w) => w.toLowerCase().contains(q))));

    if (!showAliases && !showNicknames && !showKeywords) {
      return const SizedBox.shrink();
    }

    Widget compactRow(String tag, List<String> values,
        {bool secondary = false}) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            _tag(context, tag, secondary: secondary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                values.join('、'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showAliases) compactRow(l.charterAlias, profile.aliases),
        if (showNicknames)
          compactRow(l.charterNickname, profile.nicknames, secondary: true),
        if (showKeywords)
          compactRow(l.charterKeyword, profile.keywords, secondary: true),
      ],
    );
  }
}

/// 谱师档案快捷入口按钮（紧凑圆角凹槽风格，兼容外部调用）。
class CharterProfileButton extends StatelessWidget {
  const CharterProfileButton(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.92,
      child: Tooltip(
        message: context.l10n.charterEntry,
        child: Material(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openCharterProfile(context, name),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(
                Icons.person_outline_rounded,
                size: 18,
                color: scheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 三处谱师选择弹窗共用的精致条目行，保留选中勾选并右侧附带档案直达按钮。
class CharterPickerOptionTile extends StatelessWidget {
  const CharterPickerOptionTile({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
    this.profile,
    this.countLabel,
    this.highlightQuery = '',
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;
  final CharterProfile? profile;
  final String? countLabel;
  final String highlightQuery;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.34)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? scheme.primary
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                          if (countLabel != null && countLabel!.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? scheme.primaryContainer
                                        .withValues(alpha: 0.65)
                                    : AppSurfaces.inset(context),
                                borderRadius: BorderRadius.circular(
                                    AppDesignTokens.radiusPill),
                              ),
                              child: Text(
                                countLabel!,
                                style: AppTheme.number(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (profile != null)
                        CharterLabels(
                          profile!,
                          highlightQuery: highlightQuery,
                        ),
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.check_rounded,
                    size: 19,
                    color: scheme.primary,
                  ),
                ],
                if (profile != null) ...[
                  const SizedBox(width: 6),
                  CharterProfileButton(name),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 歌曲详情页基本信息卡片内的紧凑谱师归属条。
class CharterCreditLine extends StatelessWidget {
  const CharterCreditLine(this.credit, {super.key});
  final CharterCredit credit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final names = credit.names;
    final scheme = Theme.of(context).colorScheme;
    final isCollab = names.length > 1;
    final isAlias = names.length == 1 &&
        (CharterCatalog.current
                .profile(names.first)
                ?.aliases
                .contains(credit.raw) ??
            false);
    final isExactSingle = names.length == 1 && names.first == credit.raw;
    final overflowCount = names.length > 3 ? names.length - 3 : 0;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (isCollab)
                    _tag(context, l.charterCollaboration)
                  else if (isAlias)
                    _tag(context, l.charterAlias)
                  else
                    Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  if (isExactSingle)
                    _charterPill(
                      context,
                      label: l.charterProfile,
                      trailingIcon: Icons.chevron_right_rounded,
                      onTap: () => openCharterProfile(context, names.first),
                    )
                  else ...[
                    for (final name in names.take(3))
                      _charterPill(
                        context,
                        label: name,
                        onTap: () => openCharterProfile(context, name),
                      ),
                    if (overflowCount > 0)
                      _charterPill(
                        context,
                        label: '+$overflowCount',
                        subtle: true,
                        onTap: () => showCharterCredit(context, credit),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 132),
              child: _statusPill(
                context,
                credit: credit,
                showChevron: true,
                onTap: () => showCharterCredit(context, credit),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _sourceTitle(Uri uri) => switch (uri.host) {
      'info-chunithm.sega.jp' => 'SEGA · CHUNITHM',
      'gamerch.com' => 'Gamerch · maimai #${uri.pathSegments.last}',
      _ => 'Namu Wiki · ${uri.pathSegments.last}',
    };

IconData _sourceIcon(Uri uri) => switch (uri.host) {
      'info-chunithm.sega.jp' => Icons.verified_outlined,
      _ => Icons.menu_book_outlined,
    };

Future<void> _launchSource(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // 外部浏览器不可用时保留当前资料页。
  }
  if (context.mounted) {
    AppToast.show(
      context.l10n.arcadeCouldNotOpenLink,
      tone: AppToastTone.warning,
    );
  }
}

Future<void> showCharterCredit(
  BuildContext context,
  CharterCredit credit, {
  String? current,
  Route<dynamic>? searchOriginRoute,
}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final l = ctx.l10n;
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final official = _isOfficialCredit(credit);

      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .82),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 顶部原署名总览块
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(ctx),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            l.charterCredit,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          _statusPill(ctx, credit: credit),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        credit.raw,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                // 归属成员列表
                if (credit.names.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AppSectionHeader(
                    title: l.charterProfile,
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  ),
                  for (final (idx, name) in credit.names.indexed) ...[
                    if (idx > 0) const SizedBox(height: 6),
                    Builder(
                      builder: (rowCtx) {
                        final isCurrent = name == current;
                        return PressScale(
                          scale: 0.985,
                          child: Material(
                            color: AppSurfaces.card(rowCtx),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium),
                              side: BorderSide(
                                color: isCurrent
                                    ? scheme.primary.withValues(alpha: 0.35)
                                    : scheme.outlineVariant
                                        .withValues(alpha: 0.45),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: isCurrent
                                  ? null
                                  : () => Navigator.pop(ctx, name),
                              splashFactory: NoSplash.splashFactory,
                              highlightColor: Colors.transparent,
                              hoverColor: Colors.transparent,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isCurrent
                                            ? scheme.primaryContainer
                                            : AppSurfaces.inset(rowCtx),
                                        borderRadius: BorderRadius.circular(
                                            AppDesignTokens.radiusSmall),
                                      ),
                                      child: Icon(
                                        Icons.person_outline_rounded,
                                        size: 18,
                                        color: isCurrent
                                            ? scheme.onPrimaryContainer
                                            : scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppSurfaces.inset(rowCtx),
                                        borderRadius: BorderRadius.circular(
                                            AppDesignTokens.radiusPill),
                                      ),
                                      child: Text(
                                        CharterCatalog.current.savedKey(name),
                                        style: AppTheme.number(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    if (!isCurrent) ...[
                                      const SizedBox(width: 2),
                                      IconButton(
                                        tooltip: l.songFilterByCharter,
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        icon: Icon(
                                          Icons.search_rounded,
                                          size: 18,
                                          color: scheme.primary,
                                        ),
                                        onPressed: () => Navigator.pop(
                                          ctx,
                                          '__search__:$name',
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
                // 归属依据与外链
                const SizedBox(height: 14),
                AppSectionHeader(
                  title: l.charterSources,
                  subtitle: _confidence(ctx, credit),
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                ),
                if (credit.names.isEmpty ||
                    credit.sources.isEmpty ||
                    !official) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      credit.names.isEmpty
                          ? l.charterPendingHint
                          : credit.sources.isEmpty
                              ? l.charterData
                              : l.charterCommunityHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
                for (final (idx, uri) in credit.sources.indexed) ...[
                  if (idx > 0) const SizedBox(height: 6),
                  PressScale(
                    scale: 0.985,
                    child: Material(
                      color: AppSurfaces.card(ctx),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusMedium),
                        side: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.45),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _launchSource(ctx, uri),
                        splashFactory: NoSplash.splashFactory,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: official &&
                                          uri.host == 'info-chunithm.sega.jp'
                                      ? scheme.primaryContainer
                                      : AppSurfaces.inset(ctx),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusSmall),
                                ),
                                child: Icon(
                                  _sourceIcon(uri),
                                  size: 18,
                                  color: official &&
                                          uri.host == 'info-chunithm.sega.jp'
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _sourceTitle(uri),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    Text(
                                      uri.host,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontSize: 11.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (credit.names.isEmpty &&
                    credit.raw.isNotEmpty &&
                    credit.raw != '-') ...[
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: Text(l.songFilterByCharter),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMedium),
                      ),
                    ),
                    onPressed: () =>
                        Navigator.pop(ctx, '__search__:${credit.raw}'),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.how_to_vote_outlined, size: 18),
                  label: Text(l.charterContribute),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusMedium),
                    ),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  onPressed: () => Navigator.pop(ctx, ''),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  if (!context.mounted || choice == null || choice == current) return;
  if (choice.startsWith('__search__:')) {
    final target = choice.substring('__search__:'.length).trim();
    if (target.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SongSearchPage(
          initialFilter: SongSearchInitialFilter(charter: target),
          originSearchRoute: searchOriginRoute,
        ),
      ),
    );
    return;
  }
  if (choice.isEmpty) {
    openCharterProposals(context);
  } else {
    openCharterProfile(context, choice, searchOriginRoute: searchOriginRoute);
  }
}
