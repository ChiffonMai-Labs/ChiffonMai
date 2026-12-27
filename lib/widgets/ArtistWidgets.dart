import 'package:flutter/material.dart';

import '../l10n/LocalizationsExtension.dart';
import '../page/Library/ArtistProfilePage.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppUi.dart';

/// 打开指定曲师资料页（按原始署名去除首尾空白后匹配，不拆分合作署名）。
void openArtistProfile(
  BuildContext context,
  String name, {
  Route<dynamic>? searchOriginRoute,
}) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return;
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ArtistProfilePage(
        name: trimmed,
        searchOriginRoute: searchOriginRoute,
      ),
    ),
  );
}

/// 曲师资料快捷入口按钮（视觉与谱师资料按钮保持一致）。
class ArtistProfileButton extends StatelessWidget {
  const ArtistProfileButton(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.92,
      child: Tooltip(
        message: context.l10n.artistEntry,
        child: Material(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openArtistProfile(context, name),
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

/// 曲师选择弹窗条目行：保留选中筛选功能，右侧提供直达曲师资料页按钮。
class ArtistPickerOptionTile extends StatelessWidget {
  const ArtistPickerOptionTile({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
    this.countLabel,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;
  final String? countLabel;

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
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? scheme.primary : scheme.onSurface,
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
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.check_rounded,
                    size: 19,
                    color: scheme.primary,
                  ),
                ],
                const SizedBox(width: 6),
                ArtistProfileButton(name),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
