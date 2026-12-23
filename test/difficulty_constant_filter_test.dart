import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:my_first_flutter_app/utils/DifficultyConstantFilter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('单值精确匹配，区间包含两端，兼容空格与全角输入', () {
    final exact = DifficultyConstantRange.parse('13.7');
    expect(exact.contains(13.7), isTrue);
    expect(exact.contains(13.6), isFalse);
    for (final input in [
      '10.3-10.5',
      ' 10.3 - 10.5 ',
      '１０．３～１０．５',
      '10.3—10.5',
      '10.3至10.5'
    ]) {
      final range = DifficultyConstantRange.parse(input);
      expect(range.contains(10.3), isTrue, reason: input);
      expect(range.contains(10.5), isTrue, reason: input);
      expect(range.contains(10.4), isTrue, reason: input);
      expect(range.contains(10.6), isFalse, reason: input);
    }
    expect(DifficultyConstantRange.parse('14-14').contains(14), isTrue);
  });

  test('不接受残缺、倒置、负值、非有限数值或非定数格式', () {
    for (final input in [
      '',
      '13.4-',
      '-14',
      '14-13.4',
      '0',
      '-1',
      'NaN',
      'Infinity',
      '13+',
      '1e2',
      '13-14-15',
      '1 3.4'
    ]) {
      expect(() => DifficultyConstantRange.parse(input), throwsFormatException,
          reason: input);
    }
    final range = DifficultyConstantRange.parse('13-14');
    expect(range.contains(double.nan), isFalse);
    expect(range.contains(double.infinity), isFalse);
  });

  test('EXPERT 与 MASTER 必须同时命中，不能把多个条件当成任意一个', () {
    final filter = DifficultyConstantFilter.fromInputs({
      ChartDifficulty.expert: '10.3-10.5',
      ChartDifficulty.master: '13.4-14',
    });
    expect(filter.matches([3, 7, 10.4, 13.6], chartCount: 4, isUtage: false),
        isTrue);
    expect(filter.matches([3, 7, 10.3, 14], chartCount: 4, isUtage: false),
        isTrue);
    expect(filter.matches([3, 7, 10.5, 13.4], chartCount: 4, isUtage: false),
        isTrue);
    expect(filter.matches([3, 7, 10.6, 13.6], chartCount: 4, isUtage: false),
        isFalse);
    expect(filter.matches([3, 7, 10.4, 14.1], chartCount: 4, isUtage: false),
        isFalse);
    expect(
        filter.matchingChartIndices([3, 7, 10.4, 13.6],
            chartCount: 4, isUtage: false),
        [2, 3]);
  });

  test('同名 ST 与 DX 各自匹配，不能拼接两条歌曲记录的定数', () {
    final filter = DifficultyConstantFilter.fromInputs({
      ChartDifficulty.expert: '10.3-10.5',
      ChartDifficulty.master: '13.4-14',
    });
    final records = [
      [3, 7, 10.4, 14.2],
      [3, 7, 10.7, 13.6]
    ];
    expect(
        records
            .where((ds) => filter.matches(ds, chartCount: 4, isUtage: false)),
        isEmpty);
  });

  test('没有 Re:MASTER、缺少 chart、缺少定数或零值占位均不能命中', () {
    final remaster = DifficultyConstantFilter.fromInputs(
        {ChartDifficulty.reMaster: '14-15'});
    expect(remaster.matches([3, 7, 10, 14], chartCount: 4, isUtage: false),
        isFalse);
    expect(
        remaster.matches([3, 7, 10, 14, 14.5], chartCount: 4, isUtage: false),
        isFalse);
    expect(remaster.matches([3, 7, 10, 14], chartCount: 5, isUtage: false),
        isFalse);
    expect(remaster.matches([3, 7, 10, 14, 0], chartCount: 5, isUtage: false),
        isFalse);
    expect(
        remaster.matches([3, 7, 10, 14, 14.5], chartCount: 5, isUtage: false),
        isTrue);
  });

  test('UTAGE 识别歌曲身份并检查实际谱面索引，双人宴谱任一实际定数命中即可', () {
    final filter =
        DifficultyConstantFilter.fromInputs({ChartDifficulty.utage: '13.4-14'});
    expect(filter.matches([13.6], chartCount: 1, isUtage: true), isTrue);
    expect(filter.matches([12, 13.6], chartCount: 2, isUtage: true), isTrue);
    expect(
        filter.matchingChartIndices([12, 13.6], chartCount: 2, isUtage: true),
        [1]);
    expect(filter.matches([12, 13.6], chartCount: 1, isUtage: true), isFalse);
    expect(filter.matches([0, 0], chartCount: 2, isUtage: true), isFalse);
    expect(filter.matches([3, 7, 10, 13.6], chartCount: 4, isUtage: false),
        isFalse);
    final normal =
        DifficultyConstantFilter.fromInputs({ChartDifficulty.basic: '13.4-14'});
    expect(normal.matches([13.6], chartCount: 1, isUtage: true), isFalse);
  });

  test('互斥基于是否填写，错误输入也保留所属分组；两组同时填写时拒绝匹配', () {
    final partial =
        DifficultyConstantFilter.fromInputs({ChartDifficulty.utage: '13.4-'});
    expect(partial.hasUtageInput, isTrue);
    expect(partial.hasStandardInput, isFalse);
    expect(partial.isValid, isFalse);
    final mixed = DifficultyConstantFilter.fromInputs(
        {ChartDifficulty.expert: '10.4', ChartDifficulty.utage: '13.6'});
    expect(mixed.hasStandardInput, isTrue);
    expect(mixed.hasUtageInput, isTrue);
    expect(mixed.isValid, isFalse);
    expect(mixed.matches([13.6], chartCount: 1, isUtage: true), isFalse);
    expect(
        DifficultyConstantFilter.fromInputs({ChartDifficulty.utage: ''})
            .hasUtageInput,
        isFalse);
  });

  test('留空不加条件，解析结果是独立不可变快照', () {
    final empty =
        DifficultyConstantFilter.fromInputs({ChartDifficulty.basic: '  '});
    expect(empty.hasInput, isFalse);
    expect(empty.isValid, isTrue);
    expect(empty.matches([], chartCount: 0, isUtage: false), isTrue);
    expect(empty.matches([13.6], chartCount: 1, isUtage: true), isTrue);
    final inputs = {ChartDifficulty.master: '13.4-14'};
    final filter = DifficultyConstantFilter.fromInputs(inputs);
    inputs[ChartDifficulty.master] = '15';
    expect(filter.matches([3, 7, 10, 13.6], chartCount: 4, isUtage: false),
        isTrue);
    expect(() => filter.ranges.clear(), throwsUnsupportedError);
    expect(() => filter.activeDifficulties.clear(), throwsUnsupportedError);
  });

  test('定数多选支持中英文逗号、空格、区间混合及去重归并，且不吞未选定数', () {
    final selection = ConstantSelection.parse('13.7，13.9, 14.2, 13.7');
    expect(selection.contains(13.7), isTrue);
    expect(selection.contains(13.9), isTrue);
    expect(selection.contains(14.2), isTrue);
    expect(selection.contains(13.8), isFalse);
    expect(selection.contains(14.0), isFalse);
    expect(selection.contains(14.1), isFalse);
    expect(selection.ranges.length, 3);

    final mixed = ConstantSelection.parse('13.7, 14.0-14.3, 14.2-14.5');
    expect(mixed.ranges.length, 2);
    expect(mixed.contains(13.7), isTrue);
    expect(mixed.contains(13.8), isFalse);
    expect(mixed.contains(14.0), isTrue);
    expect(mixed.contains(14.5), isTrue);
    expect(mixed.contains(14.6), isFalse);

    // 未完成输入态判定
    expect(ConstantSelection.isPotentiallyIncomplete('13.'), isTrue);
    expect(ConstantSelection.isPotentiallyIncomplete('13.7,'), isTrue);
    expect(ConstantSelection.isPotentiallyIncomplete('13.4-'), isTrue);
    expect(ConstantSelection.isPotentiallyIncomplete('13.4-1'), isTrue);
    expect(ConstantSelection.isPotentiallyIncomplete('13.4-14'), isFalse);
  });

  test('按难度组合：同难度内部 OR，不同普通难度之间 AND', () {
    final filter = DifficultyConstantFilter.fromInputs({
      ChartDifficulty.expert: '12.7, 12.9',
      ChartDifficulty.master: '13.7，13.9, 14.0',
    });
    expect(filter.isValid, isTrue);
    expect(filter.matches([3, 7, 12.7, 13.9], chartCount: 4, isUtage: false),
        isTrue);
    expect(filter.matches([3, 7, 12.9, 14.0], chartCount: 4, isUtage: false),
        isTrue);
    expect(filter.matches([3, 7, 12.8, 13.9], chartCount: 4, isUtage: false),
        isFalse);
    expect(filter.matches([3, 7, 12.7, 13.8], chartCount: 4, isUtage: false),
        isFalse);
  });

  test('LibraryConstantStats 动态统计各难度上下限并忽略无效值与区分宴谱', () {
    Song makeSong(String id, String type, List<double> ds) => Song(
          id: id,
          title: id,
          type: type,
          ds: ds,
          level: List.filled(ds.length, '1'),
          cids: List.filled(ds.length, 1),
          charts: [
            for (var i = 0; i < ds.length; i++)
              Chart(notes: const [1, 0, 0, 0], charter: ''),
          ],
          basicInfo: BasicInfo(
            title: id,
            artist: '',
            genre: '',
            bpm: 120,
            releaseDate: '',
            from: '',
            isNew: false,
          ),
        );

    final stats = LibraryConstantStats.fromSongs([
      makeSong('101', 'SD', [2.0, 5.5, 9.0, 12.7, 0.0]),
      makeSong('102', 'DX', [4.0, 7.5, 11.2, 14.9, 15.0]),
      makeSong('100001', 'utage', [13.5, 14.2]),
    ]);
    expect(stats.forDifficulty(ChartDifficulty.basic)!.minText, '2.0');
    expect(stats.forDifficulty(ChartDifficulty.basic)!.maxText, '4.0');
    expect(stats.forDifficulty(ChartDifficulty.expert)!.minText, '9.0');
    expect(stats.forDifficulty(ChartDifficulty.expert)!.maxText, '11.2');
    expect(stats.forDifficulty(ChartDifficulty.reMaster)!.minText, '15.0');
    expect(stats.forDifficulty(ChartDifficulty.reMaster)!.maxText, '15.0');
    expect(stats.forDifficulty(ChartDifficulty.utage)!.minText, '13.5');
    expect(stats.forDifficulty(ChartDifficulty.utage)!.maxText, '14.2');
    expect(stats.allCharts!.minText, '2.0');
    expect(stats.allCharts!.maxText, '15.0');
  });

  test('等级快捷多选支持逗号分隔追加、单项取消、手动输入共存及异常片段容错', () {
    // 连续多选追加并匹配高亮
    var text = '';
    text = ConstantSelection.toggleRangeToken(text, '13.6-13.9');
    expect(text, '13.6-13.9');
    text = ConstantSelection.toggleRangeToken(text, '14.0-14.5');
    expect(text, '13.6-13.9, 14.0-14.5');
    text = ConstantSelection.toggleRangeToken(text, '15.0');
    expect(text, '13.6-13.9, 14.0-14.5, 15.0');
    expect(
        ConstantSelection.containsRangeToken(
            text, DifficultyConstantRange.parse('13.6-13.9')),
        isTrue);
    expect(
        ConstantSelection.containsRangeToken(
            text, DifficultyConstantRange.parse('14.0-14.5')),
        isTrue);
    expect(
        ConstantSelection.containsRangeToken(
            text, DifficultyConstantRange.parse('15.0')),
        isTrue);
    expect(
        ConstantSelection.containsRangeToken(
            text, DifficultyConstantRange.parse('14.6-14.9')),
        isFalse);

    // 取消中间项保留其余项，全部取消恢复空串
    text = ConstantSelection.toggleRangeToken(text, '14.0-14.5');
    expect(text, '13.6-13.9, 15.0');
    text = ConstantSelection.toggleRangeToken(text, '13.6-13.9');
    expect(text, '15.0');
    text = ConstantSelection.toggleRangeToken(text, '15.0');
    expect(text, '');

    // 与手动输入共存
    var manual = '12.7';
    manual = ConstantSelection.toggleRangeToken(manual, '14.0-14.5');
    expect(manual, '12.7, 14.0-14.5');
    manual = ConstantSelection.toggleRangeToken(manual, '14.0-14.5');
    expect(manual, '12.7');

    // 兼容等价格式、全角标点与空格、重复项清理及末尾逗号/残缺/非法片段
    expect(
        ConstantSelection.containsRangeToken(
            '15', DifficultyConstantRange.parse('15.0')),
        isTrue);
    const fullWidth = '13.6～13.9，14.0 - 14.5';
    expect(
        ConstantSelection.containsRangeToken(
            fullWidth, DifficultyConstantRange.parse('13.6-13.9')),
        isTrue);
    expect(
        ConstantSelection.containsRangeToken(
            fullWidth, DifficultyConstantRange.parse('14.0-14.5')),
        isTrue);
    expect(
        ConstantSelection.toggleRangeToken('15, 15.0, 12.7', '15.0'), '12.7');
    expect(ConstantSelection.toggleRangeToken('12.7, ', '14.0-14.5'),
        '12.7, 14.0-14.5');
    expect(ConstantSelection.toggleRangeToken('12.7, 14.', '14.0-14.5'),
        '12.7, 14.0-14.5');
    expect(ConstantSelection.toggleRangeToken('abc', '15.0'), '15.0');
  });
}
