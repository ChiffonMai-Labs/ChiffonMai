import '../../l10n/app_localizations.dart';
import '../../utils/ChartDifficulty.dart';

/// 个人门进度只能随全面同步读取，独立门接口只提供全局信息。
enum CabinetSection {
  gates(null),
  friends('/v1/user/friends'),
  favoriteRivals('/v1/user/favorite-rivals'),
  favoriteSongs('/v1/user/favorite-item'),
  ratingSongs('/v1/user/recommend-rating'),
  selectSongs('/v1/user/recommend-select'),
  cards('/v1/user/card'),
  tickets('/v1/user/charge');

  const CabinetSection(this.path);
  final String? path;
  String get cacheKey => 'awmc_account_${name}_v1';
  bool get contacts => this == friends || this == favoriteRivals;
  bool get songs =>
      this == favoriteSongs || this == ratingSongs || this == selectSongs;

  String label(AppLocalizations l) => switch (this) {
        friends => l.cabinetFriends,
        favoriteRivals => l.cabinetRivals,
        gates => l.cabinetDataGates,
        favoriteSongs => l.cabinetDataFavorites,
        ratingSongs => l.cabinetDataRating,
        selectSongs => l.cabinetDataSelect,
        cards => l.cabinetDataCards,
        tickets => l.cabinetDataTickets,
      };

  bool validRows(Object? rows) {
    if (rows is! List || rows.length > 2000) return false;
    bool positive(Object? v) => v is int && v > 0;
    return rows.every((row) {
      if (row is! Map) return false;
      if (contacts) {
        return positive(row['rivalId']) &&
            row['rivalId'] <= 0xFFFFFFFF &&
            (row['name'] == null || row['name'] is String) &&
            (row['points'] == null || row['points'] is int) &&
            (row['favorite'] == null || row['favorite'] is bool) &&
            row.keys.every(
                const {'rivalId', 'points', 'favorite', 'name'}.contains);
      }
      if (songs) {
        return positive(row['musicId']) &&
            (row['level'] == null ||
                (row['level'] is int &&
                    ChartDifficulty.fromAwmcLevel(row['level']) != null));
      }
      if (this == gates) {
        return positive(row['gateId']) &&
            (row['cleared'] is bool ||
                row['progress'] is int ||
                row['status'] != null);
      }
      return positive(row['id']) ||
          (row['name'] is String && (row['name'] as String).trim().isNotEmpty);
    });
  }
}
