import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/l10n/app_localizations.dart';
import 'package:my_first_flutter_app/widgets/RandomChartRollingResults.dart';

List<Song> _buildCandidates(int count) => List.generate(
      count,
      (i) => Song(
        id: '${100 + i}',
        title: '候选曲_$i',
        type: 'DX',
        ds: const [10.0, 11.0, 12.0, 13.0],
        level: const ['10', '11', '12', '13'],
        cids: [1000 + i, 2000 + i, 3000 + i, 4000 + i],
        charts: List.generate(
          4,
          (_) => Chart(notes: const [100, 10, 10, 10, 10], charter: 'tester'),
        ),
        basicInfo: BasicInfo(
          title: '候选曲_$i',
          artist: 'artist_$i',
          genre: 'maimai',
          bpm: 180,
          releaseDate: '2026-01-01',
          from: 'maimai',
          isNew: false,
        ),
      ),
    );

Widget _wrap(
  Widget child, {
  bool accessibleNavigation = false,
  bool disableAnimations = false,
}) =>
    MaterialApp(
      locale: const Locale('zh'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            accessibleNavigation: accessibleNavigation,
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );

List<String> _visibleTitles(WidgetTester tester) => tester
    .widgetList<Text>(find.descendant(
      of: find.byType(RandomChartRollingResults),
      matching: find.byType(Text),
    ))
    .map((w) => w.data ?? '')
    .where((text) => text.startsWith('候选曲_'))
    .toList();

void main() {
  final candidates = _buildCandidates(16);

  testWidgets('正常模式快速轮播会在 250ms 内切换候选曲', (tester) async {
    await tester.pumpWidget(
      _wrap(RandomChartRollingResults(count: 4, candidates: candidates)),
    );
    final initial = _visibleTitles(tester);
    expect(initial, hasLength(4));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final after = _visibleTitles(tester);
    expect(after, isNot(equals(initial)));
  });

  testWidgets('开启无障碍服务（accessibleNavigation）时仍正常快速轮播', (tester) async {
    await tester.pumpWidget(
      _wrap(
        RandomChartRollingResults(count: 4, candidates: candidates),
        accessibleNavigation: true,
      ),
    );
    final initial = _visibleTitles(tester);
    expect(initial, hasLength(4));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final after = _visibleTitles(tester);
    expect(after, isNot(equals(initial)));
  });

  testWidgets('开启减少动态效果（disableAnimations）时仍保持低频温和轮播', (tester) async {
    await tester.pumpWidget(
      _wrap(
        RandomChartRollingResults(count: 4, candidates: candidates),
        disableAnimations: true,
      ),
    );
    final initial = _visibleTitles(tester);
    expect(initial, hasLength(4));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    final after = _visibleTitles(tester);
    expect(after, isNot(equals(initial)));
  });

  testWidgets('inactive 保持轮播，paused 暂停，resumed 恢复', (tester) async {
    await tester.pumpWidget(
      _wrap(RandomChartRollingResults(count: 4, candidates: candidates)),
    );
    await tester.pump();
    final beforeInactive = _visibleTitles(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(milliseconds: 250));
    final duringInactive = _visibleTitles(tester);
    expect(duringInactive, isNot(equals(beforeInactive)));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    final whenPaused = _visibleTitles(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_visibleTitles(tester), equals(whenPaused));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(_visibleTitles(tester), isNot(equals(whenPaused)));
  });
}
