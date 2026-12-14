import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/entity/LuoXue/Collection.dart';
import 'package:my_first_flutter_app/service/Collection/CollectionProgressService.dart';
import 'package:my_first_flutter_app/utils/LargeCacheStore.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final diffs in [
    <int>[],
    [3]
  ]) {
    for (final reverse in [true, false]) {
      test('同谱多条成绩按单条判定，难度 $diffs，逆序 $reverse', () async {
        SharedPreferences.setMockInitialValues({});
        final records = [
          {'song_id': 1, 'level_index': 3, 'achievements': 100.5, 'fc': 'fc'},
          {
            'song_id': 1,
            'level_index': 3,
            'achievements': 99.0,
            'fc': 'ap',
            'fs': 'fsd'
          },
        ];
        await LargeCacheStore.writeString(
            CacheKeyConstant.userPlayData,
            jsonEncode(
                {'records': reverse ? records.reversed.toList() : records}));
        final service = CollectionProgressService()..clearCache();
        Future<CollectionProgressTarget> evaluate(
            {String? rate, String? fc, String? fs}) async {
          final detail = await service.evaluateSingle(
              'plate',
              Collection(id: 1, name: 'test', required: [
                CollectionRequired(
                    difficulties: diffs,
                    rate: rate,
                    fc: fc,
                    fs: fs,
                    songs: [
                      CollectionRequiredSong(
                          id: 1, title: 'test', type: 'standard')
                    ])
              ]));
          return detail.targets.single;
        }

        final score = await evaluate(rate: 'sssp');
        expect(score.completed, isTrue);
        expect(score.record?.achievements, 100.5);
        final combo = await evaluate(fc: 'ap', fs: 'fsd');
        expect(combo.completed, isTrue);
        expect(combo.record?.achievements, 99.0);
        expect((await evaluate(rate: 'sssp', fc: 'ap')).completed, isFalse);
      });
    }
  }
}
