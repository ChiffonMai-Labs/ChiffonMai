import 'package:flutter/material.dart';

import '../../entity/DivingFish/Song.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Library/SongSearchService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/SongQueryMatcher.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/MarqueeText.dart';

/// 乐曲漂流瓶选曲与难度选择底部面板。
Future<({Song song, int levelIndex})?> showSongBottlePickerSheet(
  BuildContext context, {
  Song? initialSong,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<({Song song, int levelIndex})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SongBottlePickerSheet(initialSong: initialSong),
  );
}

class _SongBottlePickerSheet extends StatefulWidget {
  final Song? initialSong;

  const _SongBottlePickerSheet({this.initialSong});

  @override
  State<_SongBottlePickerSheet> createState() => _SongBottlePickerSheetState();
}

class _SongBottlePickerSheetState extends State<_SongBottlePickerSheet> {
  final _searchController = TextEditingController();
  List<Song> _allSongs = const [];
  List<Song> _filtered = const [];
  Song? _selectedSong;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedSong = widget.initialSong;
    _loadSongs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    final songs = await SongSearchService.loadAllSongs() ?? const <Song>[];
    if (!mounted) return;
    setState(() {
      _allSongs = songs;
      _loading = false;
      _applyFilter();
    });
  }

  void _applyFilter() {
    final q = normalizeSongQuery(_searchController.text);
    if (q.isEmpty) {
      _filtered = _allSongs.take(40).toList(growable: false);
      return;
    }
    final result = <Song>[];
    for (final song in _allSongs) {
      final matchId = song.id.toLowerCase() == q || song.id.contains(q);
      final matchTitle = song.title.toLowerCase().contains(q) ||
          song.basicInfo.title.toLowerCase().contains(q);
      final matchArtist = song.basicInfo.artist.toLowerCase().contains(q);
      if (matchId || matchTitle || matchArtist) {
        result.add(song);
        if (result.length >= 60) break;
      }
    }
    _filtered = result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.bottlePickerTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(_applyFilter),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.bottlePickerSearchHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: AppSurfaces.inset(context),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                borderSide: BorderSide.none,
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(_applyFilter);
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: ExpressiveLoadingIndicator(size: 32))
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          l10n.bottlePickerEmpty,
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filtered.length,
                        itemBuilder: (ctx, i) {
                          final song = _filtered[i];
                          final selected = _selectedSong?.id == song.id;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Material(
                              color: selected
                                  ? scheme.primaryContainer
                                      .withValues(alpha: 0.45)
                                  : AppSurfaces.inset(context),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium,
                                ),
                                side: BorderSide(
                                  color: selected
                                      ? scheme.primary
                                      : Colors.transparent,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                splashFactory: NoSplash.splashFactory,
                                highlightColor: Colors.transparent,
                                onTap: () =>
                                    setState(() => _selectedSong = song),
                                child: Padding(
                                  padding: const EdgeInsets.all(9),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: CoverUtil.buildCoverWidget(
                                          song.id,
                                          42,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                SongTypeBadge(
                                                  songId: song.id,
                                                  type: song.type,
                                                  fontSize: 9.5,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: MarqueeText(
                                                    text: song.title,
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: scheme.onSurface,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${song.basicInfo.artist} · #${song.id}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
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
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_selectedSong != null) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 10),
            Text(
              l10n.bottlePickerChooseDifficulty,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _buildDifficultyButtons(
                context,
                _selectedSong!,
                brightness,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildDifficultyButtons(
    BuildContext context,
    Song song,
    Brightness brightness,
  ) {
    final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type);
    if (isUtage) {
      final bg = AppColors.utageBackground(brightness: brightness);
      final fg = AppColors.utageAccent(brightness: brightness);
      final lv = song.level.isNotEmpty ? song.level.first : '';
      return [
        PressScale(
          scale: 0.95,
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              side: BorderSide(color: fg.withValues(alpha: 0.7)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              onTap: () => Navigator.of(context).pop(
                (song: song, levelIndex: 5),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  '${ChartDifficulty.labelOf(5, isUtage: true)} $lv'.trim(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }

    final count = song.ds.isNotEmpty ? song.ds.length : song.level.length;
    return List.generate(count, (idx) {
      final bg =
          AppColors.difficultyBackgroundByIndex(idx, brightness: brightness);
      final fg =
          AppColors.difficultyForegroundByIndex(idx, brightness: brightness);
      final ds = idx < song.ds.length ? song.ds[idx] : 0.0;
      final lv = idx < song.level.length ? song.level[idx] : '';
      final suffix = ds > 0 ? ds.toStringAsFixed(1) : lv;
      return PressScale(
        scale: 0.95,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            side: BorderSide(color: fg.withValues(alpha: 0.7)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: () => Navigator.of(context).pop(
              (song: song, levelIndex: idx),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                '${ChartDifficulty.labelOf(idx)} $suffix'.trim(),
                style: AppTheme.number(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
