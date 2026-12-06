import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:my_first_flutter_app/utils/SongVariantUtil.dart';
import 'package:simai_flutter/simai_flutter.dart';

Song _makeSong({
  required String id,
  required String title,
  required String type,
  required List<String> level,
  String genre = '舞萌',
  List<double>? ds,
}) {
  return Song(
    id: id,
    title: title,
    type: type,
    ds: ds ?? List<double>.filled(level.length, 14.0),
    level: level,
    cids: List<int>.filled(level.length, 1),
    charts: List<Chart>.generate(
      level.length,
      (_) => Chart(notes: const [100, 0, 0, 0, 0], charter: '-'),
    ),
    basicInfo: BasicInfo(
      title: title,
      artist: 't+pazolite',
      genre: genre,
      bpm: 256,
      releaseDate: '',
      from: 'maimai',
      isNew: false,
    ),
  );
}

void main() {
  group('SongVariantUtil', () {
    final catalog227PlusOthers = <Song>[
      _makeSong(
        id: '227',
        title: 'Garakuta Doll Play',
        type: 'SD',
        level: const ['6', '9', '13', '14', '14+'],
      ),
      _makeSong(
        id: '100227',
        title: '[は]Garakuta Doll Play',
        type: 'DX',
        genre: '宴会場',
        level: const ['14?'],
      ),
      _makeSong(
        id: '110227',
        title: '[J]Garakuta Doll Play',
        type: 'DX',
        genre: '宴会場',
        level: const ['14?'],
      ),
      _makeSong(
        id: '120227',
        title: '[r]Garakuta Doll Play',
        type: 'DX',
        genre: '宴会場',
        level: const ['14?'],
      ),
      _makeSong(
        id: '130227',
        title: '[玉]Garakuta Doll Play',
        type: 'DX',
        genre: '宴会場',
        level: const ['14+?'],
      ),
      _makeSong(
        id: '140227',
        title: '[某]Garakuta Doll Play',
        type: 'DX',
        genre: '宴会場',
        level: const ['14+?'],
      ),
      // ST + DX + UTAGE 三者共存曲（199）与纯多宴谱曲（429），验证不会互相串扰
      _makeSong(
        id: '199',
        title: 'チルノのパーフェクトさんすう教室',
        type: 'SD',
        level: const ['4', '7', '10', '12+', '13+'],
      ),
      _makeSong(
        id: '10199',
        title: 'チルノのパーフェクトさんすう教室',
        type: 'DX',
        level: const ['5', '7', '11', '13+'],
      ),
      _makeSong(
        id: '100199',
        title: '[蛸]チルノのパーフェクトさんすう教室',
        type: 'DX',
        genre: '宴会場',
        level: const ['13+?'],
      ),
      _makeSong(
        id: '110429',
        title: '[宴]Wonderland Wars　オープニング',
        type: 'UTAGE',
        genre: '宴会場',
        level: const ['13?'],
      ),
      _makeSong(
        id: '120429',
        title: '[宴]Wonderland Wars　オープニング',
        type: 'UTAGE',
        genre: '宴会場',
        level: const ['13?'],
      ),
    ];

    test('resolves song 227 with all 5 UTAGE charts in order', () {
      final variants = SongVariantUtil.resolveVariants(
        catalog227PlusOthers,
        currentSongId: '227',
        currentTitle: 'Garakuta Doll Play',
        currentType: 'SD',
      );

      expect(
        variants.map((v) => v.songId).toList(),
        ['227', '100227', '110227', '120227', '130227', '140227'],
      );
      expect(variants.first.kind, SongVariantKind.standard);
      final utages = variants.skip(1).toList();
      expect(utages.length, 5);
      expect(utages.every((v) => v.kind == SongVariantKind.utage), isTrue);
      expect(
        utages.map((v) => v.utageTag).toList(),
        ['は', 'J', 'r', '玉', '某'],
      );
      expect(
        utages.map((v) => v.levelLabel).toList(),
        ['14?', '14?', '14?', '14+?', '14+?'],
      );
    });

    test('resolves song 227 family starting from an UTAGE chart (130227)', () {
      final variants = SongVariantUtil.resolveVariants(
        catalog227PlusOthers,
        currentSongId: '130227',
        currentTitle: '[玉]Garakuta Doll Play',
        currentType: 'DX',
      );

      expect(
        variants.map((v) => v.songId).toList(),
        ['227', '100227', '110227', '120227', '130227', '140227'],
      );
      expect(variants.first.kind, SongVariantKind.standard);
      expect(variants.where((v) => v.songId != '130227').length, 5);
    });

    test('resolves ST + DX + UTAGE together for song 199 and UTAGE-only 429', () {
      final variants199 = SongVariantUtil.resolveVariants(
        catalog227PlusOthers,
        currentSongId: '100199',
        currentTitle: '[蛸]チルノのパーフェクトさんすう教室',
        currentType: 'DX',
      );
      expect(
        variants199.map((v) => (v.songId, v.kind)).toList(),
        [
          ('199', SongVariantKind.standard),
          ('10199', SongVariantKind.dx),
          ('100199', SongVariantKind.utage),
        ],
      );

      final variants429 = SongVariantUtil.resolveVariants(
        catalog227PlusOthers,
        currentSongId: '110429',
        currentTitle: '[宴]Wonderland Wars　オープニング',
        currentType: 'UTAGE',
      );
      expect(variants429.map((v) => v.songId).toList(), ['110429', '120429']);
    });

    test(
        'isolates 8-digit UTAGE charts by 4-digit standard ID and guards placeholders & synthetic IDs',
        () {
      final catalog = <Song>[
        _makeSong(
          id: '470',
          title: 'Touch Tap Baby',
          type: 'SD',
          level: const ['4', '6', '7+', '10'],
        ),
        _makeSong(
          id: '10047001',
          title: '[星]Touch Tap Baby',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '70',
          title: 'ジングルベル',
          type: 'SD',
          level: const ['6', '8+', '10+', '14', '14'],
        ),
        _makeSong(
          id: '10070',
          title: 'ジングルベル',
          type: 'DX',
          level: const ['5', '7+', '10+', '14+'],
        ),
        _makeSong(
          id: '10007001',
          title: '[即]ジングルベル',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '101',
          title: 'おちゃめ機能',
          type: 'SD',
          level: const ['4', '6', '9', '11+'],
        ),
        _makeSong(
          id: '10010101',
          title: '[逆]おちゃめ機能',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '10020101',
          title: '[宴]魔理沙は大変なものを盗んでいきました',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '901',
          title: '忽然这一秒',
          type: 'SD',
          level: const ['3', '5', '8', '11'],
        ),
        _makeSong(
          id: '902',
          title: '麻烦下一位',
          type: 'SD',
          level: const ['3', '6', '8+', '11+'],
        ),
        _makeSong(
          id: '10780901',
          title: '[宴]Oshama Scramble! (Cranky Remix)',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '10780902',
          title: '[宴]怒槌～光吉猛修一部谜～',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '10780903',
          title: '[宴]Wonderland Wars　オープニング',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '10780904',
          title: '[幸]犬日和。(はっぴー歌唱Ver)',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '227',
          title: 'Garakuta Doll Play',
          type: 'SD',
          level: const ['6', '9', '13', '14', '14+'],
        ),
        _makeSong(
          id: '10022701',
          title: '[宴]Garakuta Doll Play',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '10022702',
          title: '[宴]Garakuta Doll Play',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '10022704',
          title: '[宴]Garakuta Doll Play',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        // 兼容未刷新缓存时的历史偏移 ID
        _makeSong(
          id: '10022801',
          title: '[宴]Garakuta Doll Play',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['0?'],
        ),
        _makeSong(
          id: '228',
          title: 'Dreampainter',
          type: 'SD',
          level: const ['4', '7', '10', '12+'],
        ),
        _makeSong(
          id: '1',
          title: 'True Love Song',
          type: 'SD',
          level: const ['2', '5', '7', '10+'],
        ),
        _makeSong(
          id: '80001',
          title: 'Future Synth Song',
          type: 'DX',
          level: const ['4', '7', '11', '14'],
        ),
        _makeSong(
          id: '800001',
          title: '[宴]Future Synth Utage',
          type: 'UTAGE',
          genre: '宴会場',
          level: const ['13?'],
        ),
      ];

      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '470',
          currentTitle: 'Touch Tap Baby',
          currentType: 'SD',
        ).map((v) => v.songId).toList(),
        ['470', '10047001'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '10047001',
          currentTitle: '[星]Touch Tap Baby',
          currentType: 'UTAGE',
        ).map((v) => v.songId).toList(),
        ['470', '10047001'],
      );

      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '70',
          currentTitle: 'ジングルベル',
          currentType: 'SD',
        ).map((v) => v.songId).toList(),
        ['70', '10070', '10007001'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '10007001',
          currentTitle: '[即]ジングルベル',
          currentType: 'UTAGE',
        ).map((v) => v.songId).toList(),
        ['70', '10070', '10007001'],
      );

      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '101',
          currentTitle: 'おちゃめ機能',
          currentType: 'SD',
        ).map((v) => v.songId).toList(),
        ['101', '10010101'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '10020101',
          currentTitle: '[宴]魔理沙は大変なものを盗んでいきました',
          currentType: 'UTAGE',
        ).map((v) => v.songId).toList(),
        ['10020101'],
      );

      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '10780901',
          currentTitle: '[宴]Oshama Scramble! (Cranky Remix)',
          currentType: 'UTAGE',
        ).map((v) => v.songId).toList(),
        ['10780901'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '10780902',
          currentTitle: '[宴]怒槌～光吉猛修一部谜～',
          currentType: 'UTAGE',
        ).map((v) => v.songId).toList(),
        ['10780902'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '901',
          currentTitle: '忽然这一秒',
          currentType: 'SD',
        ).map((v) => v.songId).toList(),
        ['901'],
      );

      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '227',
          currentTitle: 'Garakuta Doll Play',
          currentType: 'SD',
        ).map((v) => v.songId).toList(),
        ['227', '10022701', '10022702', '10022704', '10022801'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '228',
          currentTitle: 'Dreampainter',
          currentType: 'SD',
        ).map((v) => v.songId).toList(),
        ['228'],
      );

      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '80001',
          currentTitle: 'Future Synth Song',
          currentType: 'DX',
        ).map((v) => v.songId).toList(),
        ['80001'],
      );
      expect(
        SongVariantUtil.resolveVariants(
          catalog,
          currentSongId: '800001',
          currentTitle: '[宴]Future Synth Utage',
          currentType: 'UTAGE',
        ).map((v) => v.songId).toList(),
        ['800001'],
      );

      expect(ChartDifficulty.isUtageSong('10047001'), isTrue);
      expect(ChartDifficulty.isUtageSong('abcdef'), isFalse);
    });
  });

  group('UTAGE video export metadata', () {
    test('builds metadata for UTAGE inote_7 and missing artist/lv_7 fallbacks', () {
      final dummyCover = MemoryImage(Uint8List(0));
      final completeUtage = SimaiFile('''
&title=[は]Garakuta Doll Play
&artist=t+pazolite
&lv_7=14?
&inote_7=(256){4}1,2,3,4,E
''');
      final metadata = SimaiVideoMetadata.fromSimaiFile(
        completeUtage,
        coverImageProvider: dummyCover,
        difficulty: SimaiChartDifficulty.utage,
        inoteKey: '7',
        fallbackTitle: '[は]Garakuta Doll Play',
        fallbackArtist: '',
        fallbackLevel: '?',
      );
      expect(metadata.difficulty, SimaiChartDifficulty.utage);
      expect(metadata.difficulty.simaiIndex, 7);
      expect(metadata.difficulty.label, 'UTAGE');
      expect(metadata.title, '[は]Garakuta Doll Play');
      expect(metadata.artist, 't+pazolite');
      expect(metadata.level, '14?');

      final minimalUtage = SimaiFile('''
&title=[某]Garakuta Doll Play
&inote_7=(256){4}1,2,3,4,E
''');
      final fallbackMeta = SimaiVideoMetadata.fromSimaiFile(
        minimalUtage,
        coverImageProvider: dummyCover,
        difficulty: SimaiChartDifficulty.utage,
        inoteKey: '7',
        fallbackTitle: '[某]Garakuta Doll Play',
        fallbackArtist: '',
        fallbackLevel: '?',
      );
      expect(fallbackMeta.difficulty, SimaiChartDifficulty.utage);
      expect(fallbackMeta.title, '[某]Garakuta Doll Play');
      expect(fallbackMeta.artist, '');
      expect(fallbackMeta.level, '?');
    });
  });
}
