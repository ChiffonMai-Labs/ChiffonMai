import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/widgets/AppToast.dart';
import 'package:my_first_flutter_app/widgets/BlockedContentToast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/utils/CommentTextValidator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('反馈序号和谱面定数不会被识别成敏感词或电话', () async {
    const body = '1.用户可以将自己喜欢的曲子和一段话写入漂流瓶，然后投入大海等待用户抽取。           '
        '2.用户可以打捞起一个乐曲漂流瓶，然后用户在游玩该乐曲后，可以写下游玩该谱面的感想，然后放回海洋。或者什么都不写，直接放回海洋。      '
        '3.用户如果选到不喜欢的曲子，可以立即重新抽选漂流瓶。      '
        '4.可以首先对想要的曲子做一个初步的等级筛选，比如说我只想抽难度包含13.0-13.9的谱面。        '
        '5.动态调整漂流瓶被抽取的权重，或者说被抽取次数太多的漂流瓶就直接删掉了，这方面推荐chiffon妈妈自由发挥，也可以做简单一点。         '
        '6.这个功能不一定要是漂流瓶的形式，只是内核逻辑上和漂流瓶类似，可以形式上做的更有趣一些。       '
        '7.希望漂流瓶上可以看到是哪个用户楼下发言或者匿名。';
    for (final text in [
      body,
      '1.第一条',
      '8.第八条',
      '版本号1234，谱面编号5678',
      '记录编号1234567890123456'
    ]) {
      expect(
          await CommentTextValidator.validate(text, allowWhereQuestion: true),
          isNull,
          reason: text);
    }
  });

  test('中英文词库、缩写和自定义词仍生效', () async {
    for (final text in ['傻逼', 'fuck', 'cnm', '神曲神谱']) {
      expect(
          await CommentTextValidator.validate(text, allowWhereQuestion: true),
          isNotNull,
          reason: text);
    }
  });

  test('连续、分组和混写号码仍会拦截', () async {
    for (final text in [
      '联系我13800138000谢谢',
      '电话 +86 138 0013 8000',
      '138-0013-8000',
      '138.0013.8000',
      '１３８００１３８０００',
      '版本20261226，电话13800138000',
      '电话010-12345678',
      '138 triple 0 9',
      'one three eight double zero one three eight triple zero',
    ]) {
      expect(
          await CommentTextValidator.validate(text, allowWhereQuestion: true),
          isNotNull,
          reason: text);
    }
  });

  test('保留命中原文、去重，区分词句与号码', () async {
    final result = await CommentTextValidator.validate(
      '🎵 FuCk，神曲神谱，CNM，CNM。138-0013-8000，One three eight double zero one three eight triple zero',
    );
    expect(result!.words, {'FuCk', '神曲神谱', 'CNM'});
    expect(result.phones, {
      '138-0013-8000',
      'One three eight double zero one three eight triple zero'
    });
    expect((await CommentTextValidator.validate('功能在哪'))!.words, {'在哪'});
    expect(
        await CommentTextValidator.validate('功能在哪', allowWhereQuestion: true),
        isNull);
  });

  testWidgets('点击轻提示详情后按字段显示，关闭后回到原页面', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh'),
      home: Scaffold(
          body: Stack(children: [
        Builder(
            builder: (context) => Center(
                    child: TextButton(
                  onPressed: () => showBlockedContentToast(context, {
                    '标题': const BlockedContent({'神曲神谱'}, {}),
                    '详细描述': const BlockedContent({}, {'138-0013-8000'}),
                  }),
                  child: const Text('提交'),
                ))),
        const AppToastHost(),
      ])),
    ));
    await tester.tap(find.text('提交'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('138-0013-8000'), findsNothing);
    await tester.tap(find.text('详情'));
    await tester.pumpAndSettle();
    for (final label in ['标题', '详细描述', '神曲神谱', '疑似电话号码', '138-0013-8000']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(find.text('138-0013-8000'), findsNothing);
    expect(find.text('提交'), findsOneWidget);
  });
}
