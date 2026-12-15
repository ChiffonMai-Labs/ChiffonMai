import '../entity/DivingFish/Song.dart';
import 'ChartDifficulty.dart';
import 'CoverUtil.dart';

/// 同一曲目家族下的谱面版本分类（标准 ST / DX / 宴会场 UTAGE）。
enum SongVariantKind {
  standard,
  dx,
  utage,
}

/// 同一曲目在歌曲详情页中可切换的关联谱面条目。
class SongVariantOption {
  final String songId;
  final SongVariantKind kind;
  final String title;
  final String? utageTag;
  final String levelLabel;
  final bool isBuddy;
  final Set<String> aliasIds;

  bool matchesId(String id) => songId == id || aliasIds.contains(id);

  const SongVariantOption({
    required this.songId,
    required this.kind,
    required this.title,
    this.utageTag,
    this.levelLabel = '',
    this.isBuddy = false,
    this.aliasIds = const {},
  });

  String get kindLabel => switch (kind) {
        SongVariantKind.standard => 'ST',
        SongVariantKind.dx => 'DX',
        SongVariantKind.utage => ChartDifficulty.utageLabel,
      };
}

/// 解析同一曲目关联的 ST / DX / 宴会场（UTAGE）多版本谱面列表。
abstract final class SongVariantUtil {
  static final RegExp _utageTagRegex = RegExp(r'^\[([^\]]+)\]\s*');

  /// 兼容历史静态缓存中因多谱面顺延借用相邻编号的 8 位宴会场 ID（均归属原曲 227）。
  static const Map<String, int> _legacyUtageBaseIdOverrides = {
    '10022801': 227,
    '10022901': 227,
    '10023101': 227,
    '10023201': 227,
  };

  /// 从曲目 ID 中提取用于同一曲目家族归并的基础 ID（ST/DX/UTAGE 共用）。
  ///
  /// - `<=4` 位标准 ID：直接返回；
  /// - `5/6` 位 DX 或标准宴会场 ID：对 10000 取余；
  /// - `8` 位静态宴会场 ID（`1 + (DX=1, ST=0) + 4 位标准 ID + 2 位序号`）：
  ///   提取第 3~6 位标准 ID；对借用共用的 `7809` 占位号段返回 `null`，避免跨曲误串；
  /// - 服务端增量合成 ID（`80001..89999` / `800001..899999`）或其他未知长度：返回 `null`。
  static int? extractBaseSongId(String songId) {
    final trimmed = songId.trim();
    final numericId = int.tryParse(trimmed);
    if (numericId == null || numericId <= 0) return null;
    if (CoverUtil.isSupplementedSongId(trimmed)) return null;

    final override = _legacyUtageBaseIdOverrides[trimmed];
    if (override != null) return override;

    if (trimmed.length <= 4) return numericId;
    if (trimmed.length == 5 || trimmed.length == 6) {
      final base = numericId % 10000;
      if (trimmed.length == 6 && base == 7809) return null;
      return base > 0 ? base : null;
    }
    if (trimmed.length == 8 &&
        trimmed.startsWith('1') &&
        (trimmed[1] == '0' || trimmed[1] == '1')) {
      final base = int.tryParse(trimmed.substring(2, 6));
      if (base == null || base <= 0 || base == 7809) return null;
      return base;
    }
    return null;
  }

  /// 识别歌曲所属的展示大类：宴会场优先于 `type == 'DX'` 判定。
  static SongVariantKind kindOf(Song song) {
    final genre = song.basicInfo.genre;
    final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type) ||
        genre == ChartDifficulty.awmcUtageLabel ||
        genre == '宴会場';
    if (isUtage) return SongVariantKind.utage;
    return song.type.toUpperCase() == 'DX'
        ? SongVariantKind.dx
        : SongVariantKind.standard;
  }

  /// 提取宴会场曲名前缀方括号标记，例如 `[は]Garakuta Doll Play` -> `は`。
  static String? extractUtageTag(String title) {
    final match = _utageTagRegex.firstMatch(title.trim());
    final tag = match?.group(1)?.trim();
    return (tag == null || tag.isEmpty) ? null : tag;
  }

  /// 去掉宴会场前缀标记后的基础曲名。
  static String stripUtagePrefix(String title) =>
      title.trim().replaceFirst(_utageTagRegex, '').trim();

  static String _formatLevelLabel(Song song, SongVariantKind kind) {
    final levels = song.level
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    if (levels.isEmpty) return '';
    if (kind == SongVariantKind.utage) {
      return levels.join(' / ');
    }
    if (levels.length == 1) return levels.first;
    return '${levels.first} ~ ${levels.last}';
  }

  static SongVariantOption _toOption(Song song, Set<String> aliases) {
    final kind = kindOf(song);
    final title =
        song.basicInfo.title.isNotEmpty ? song.basicInfo.title : song.title;
    return SongVariantOption(
      songId: song.id,
      aliasIds: aliases,
      kind: kind,
      title: title,
      utageTag: kind == SongVariantKind.utage ? extractUtageTag(title) : null,
      levelLabel: _formatLevelLabel(song, kind),
      isBuddy: kind == SongVariantKind.utage && song.ds.length == 2,
    );
  }

  /// 按当前曲目解析同一家族全部 ST / DX / UTAGE 谱面并有序返回（ST → DX → UTAGE）。
  static List<SongVariantOption> resolveVariants(
    Iterable<Song> songs, {
    required String currentSongId,
    required String currentTitle,
    required String currentType,
  }) {
    final trimmedId = currentSongId.trim();
    final baseId = extractBaseSongId(trimmedId);
    final cleanBaseTitle = stripUtagePrefix(currentTitle);

    final byId = <String, Song>{};
    for (final song in songs) {
      final sid = song.id.trim();
      if (sid.isEmpty) continue;
      final songBase = extractBaseSongId(sid);
      final sameBase = baseId != null && baseId > 0 && songBase == baseId;
      final songTitle =
          song.basicInfo.title.isNotEmpty ? song.basicInfo.title : song.title;
      final songCleanTitle = stripUtagePrefix(songTitle);
      final sameTitle =
          cleanBaseTitle.isNotEmpty && songCleanTitle == cleanBaseTitle;
      if (sameBase || sameTitle) {
        byId.putIfAbsent(sid, () => song);
      }
    }

    // 旧八位编号和六位编号的序号并不一一对应，甚至会借用占位号。
    // 只在曲名及每张谱的分项物量完全相同、且唯一匹配时合并。
    String? signature(Song song) {
      if (kindOf(song) != SongVariantKind.utage || song.charts.isEmpty) {
        return null;
      }
      final title = stripUtagePrefix(
        song.basicInfo.title.isEmpty ? song.title : song.basicInfo.title,
      );
      if (title.isEmpty ||
          song.charts.any((chart) => !chart.notes.any((n) => n > 0))) {
        return null;
      }
      final counts = song.charts.map((chart) => chart.notes.join(','));
      return '$title|${counts.join('/')}';
    }

    final groups = <String, List<Song>>{};
    for (final song in byId.values) {
      if (!song.id.startsWith('1') ||
          (song.id.length != 6 && song.id.length != 8)) continue;
      final key = signature(song);
      if (key != null) (groups[key] ??= []).add(song);
    }

    final aliases = <String, Set<String>>{};
    for (final group in groups.values) {
      if (group.length < 2) continue;
      final short = group.where((s) => s.id.length == 6).toList();
      // 静态库也有六位旧号。优先选有发行日期的正式记录，其次选唯一六位号。
      final dated = short.where((s) => s.basicInfo.releaseDate.isNotEmpty);
      final target = dated.length == 1 ? dated.single : short.singleOrNull;
      if (target == null) continue;
      for (final song in group) {
        if (song == target) continue;
        // 六位号间额外核对标记和等级，防止把不同玩法归为同一张谱。
        if (song.id.length == 6 &&
            (song.title != target.title ||
                song.level.join('/') != target.level.join('/'))) continue;
        (aliases[target.id] ??= <String>{}).add(song.id);
        byId.remove(song.id);
      }
    }

    final result = [
      for (final entry in byId.entries)
        _toOption(entry.value, aliases[entry.key] ?? const {}),
    ];
    result.sort((a, b) {
      final kindCompare = a.kind.index.compareTo(b.kind.index);
      if (kindCompare != 0) return kindCompare;
      final aNum = int.tryParse(a.songId) ?? 0;
      final bNum = int.tryParse(b.songId) ?? 0;
      final numCompare = aNum.compareTo(bNum);
      if (numCompare != 0) return numCompare;
      return a.songId.compareTo(b.songId);
    });
    return result;
  }
}
