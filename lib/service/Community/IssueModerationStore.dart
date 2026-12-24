import 'package:shared_preferences/shared_preferences.dart';

import '../../entity/Community/AppIssue.dart';
import 'CommentBlockStore.dart';

/// 问题反馈区的内容过滤条件：屏蔽的作者与单独隐藏的内容。
class IssueContentFilter {
  final Set<String> blockedAuthors;
  final Set<String> hiddenContent;

  const IssueContentFilter({
    this.blockedAuthors = const {},
    this.hiddenContent = const {},
  });

  bool hidesIssue(AppIssueSummary issue) =>
      !issue.isMine &&
      (blockedAuthors.contains(issue.authorPlayerId) ||
          hiddenContent.contains(IssueModerationStore.issueKey(issue.id)));

  bool hidesComment(AppIssueComment comment) =>
      !comment.isOfficial &&
      (blockedAuthors.contains(comment.authorPlayerId) ||
          hiddenContent.contains(IssueModerationStore.commentKey(comment.id)));
}

/// 反馈区屏蔽与隐藏：作者屏蔽沿用歌曲评论的屏蔽列表；匿名内容没有作者标识，只能按条隐藏在本机。
class IssueModerationStore {
  IssueModerationStore._();

  static const String _hiddenKey = 'issue_hidden_content_v1';

  static String issueKey(int id) => 'issue:$id';
  static String commentKey(int id) => 'comment:$id';

  static Future<IssueContentFilter> load() async {
    final blocked = await CommentBlockStore.load();
    final prefs = await SharedPreferences.getInstance();
    return IssueContentFilter(
      blockedAuthors: blocked.map((e) => e.key).toSet(),
      hiddenContent: (prefs.getStringList(_hiddenKey) ?? const []).toSet(),
    );
  }

  static Future<void> hide(String contentKey) async {
    final prefs = await SharedPreferences.getInstance();
    final all = (prefs.getStringList(_hiddenKey) ?? const []).toSet()
      ..add(contentKey);
    await prefs.setStringList(_hiddenKey, all.toList());
  }

  /// 把 `数据源:账号` 形式的作者标识转成屏蔽对象；匿名或格式不符时返回 null。
  static BlockedCommentUser? authorOf(String? playerId, String nickname) {
    final split = playerId?.indexOf(':') ?? -1;
    if (split <= 0 || split == playerId!.length - 1) return null;
    return BlockedCommentUser(
      dataSource: playerId.substring(0, split),
      originalId: playerId.substring(split + 1),
      nickname: nickname,
    );
  }
}
