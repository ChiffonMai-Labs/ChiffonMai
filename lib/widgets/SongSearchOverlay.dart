import 'AppleSearchField.dart';
import 'package:flutter/cupertino.dart' as ios;
import '../l10n/FeatureLocalizations.dart';
import '../l10n/LocalizationsExtension.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../service/Library/SongSearchHistoryStore.dart';
import '../utils/SongQueryMatcher.dart';
import 'TouchSearchButton.dart';
import 'SearchOverlaySurface.dart';
import '../widgets/AppToast.dart';
import 'AppUi.dart';

/// 从原输入框展开的临时搜索层。
class SongSearchOverlay extends StatefulWidget {
  const SongSearchOverlay._({
    required this.animation,
    required this.sourceRect,
    required this.initialQuery,
    required this.titleOnly,
    this.searchScope,
    this.hintText,
    this.historyStore,
    this.queryResultsBuilder,
  });

  final Animation<double> animation;
  final Rect sourceRect;
  final String initialQuery;
  final bool titleOnly;
  final SongSearchScope? searchScope;
  final String? hintText;
  final SongSearchHistoryStore? historyStore;
  final Widget Function(BuildContext, String, VoidCallback)?
      queryResultsBuilder;

  static PageRouteBuilder<String> route({
    required Rect sourceRect,
    required String initialQuery,
    bool titleOnly = false,
    SongSearchScope? searchScope,
    required bool reduceMotion,
    String? hintText,
    SongSearchHistoryStore? historyStore,
    Widget Function(BuildContext, String, VoidCallback)? queryResultsBuilder,
  }) {
    return PageRouteBuilder<String>(
      opaque: false,
      barrierColor: Colors.transparent,
      transitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 320),
      reverseTransitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) =>
          SongSearchOverlay._(
        animation: animation,
        sourceRect: sourceRect,
        initialQuery: initialQuery,
        titleOnly: titleOnly,
        searchScope: searchScope,
        hintText: hintText,
        historyStore: historyStore,
        queryResultsBuilder: queryResultsBuilder,
      ),
    );
  }

  @override
  State<SongSearchOverlay> createState() => _SongSearchOverlayState();
}

class _SongSearchOverlayState extends State<SongSearchOverlay> {
  late final TextEditingController _controller;
  final _focusNode = FocusNode();
  late final SongSearchHistoryStore _historyStore;
  List<String> _history = [];
  bool _loadingHistory = true;
  bool _closing = false;
  bool _requestedFocus = false;
  int _historyRevision = 0;

  @override
  void initState() {
    super.initState();
    _historyStore = widget.historyStore ?? SongSearchHistoryStore();
    _controller = TextEditingController.fromValue(TextEditingValue(
      text: widget.initialQuery,
      selection: TextSelection.collapsed(offset: widget.initialQuery.length),
    ));
    widget.animation.addStatusListener(_onAnimationStatus);
    // 展开后再弹键盘，避免输入法动画与输入框展开互相挤压。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onAnimationStatus(widget.animation.status);
    });
    unawaited(_loadHistory());
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_closing && !_requestedFocus) {
      _requestedFocus = true;
      _focusNode.requestFocus();
    } else if (status == AnimationStatus.reverse) {
      if (!_closing) setState(() => _closing = true);
      _focusNode.unfocus();
    }
  }

  Future<void> _loadHistory() async {
    final revision = _historyRevision;
    try {
      final items = await _historyStore.load();
      if (!mounted || revision != _historyRevision) return;
      setState(() => _history = items);
    } catch (error) {
      debugPrint('读取搜索历史失败: $error');
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _changeHistory({String? remove, bool clear = false}) async {
    final revision = ++_historyRevision;
    final previous = List<String>.of(_history);
    setState(() {
      _history = clear ? [] : _history.where((item) => item != remove).toList();
    });
    try {
      final items = clear
          ? await _historyStore.clear()
          : await _historyStore.remove(remove!);
      if (mounted && revision == _historyRevision) {
        setState(() => _history = items);
      }
    } catch (error) {
      if (!mounted || revision != _historyRevision) return;
      // 写盘失败时重新读取，避免回滚掉随后已完成的删除操作。
      try {
        final items = await _historyStore.load();
        if (mounted && revision == _historyRevision) {
          setState(() => _history = items);
        }
      } catch (_) {
        if (mounted && revision == _historyRevision) {
          setState(() => _history = previous);
        }
      }
      if (mounted && !_closing) {
        AppToast.show(context.featureText('搜索历史更新失败，请重试'), tone: AppToastTone.error);
      }
    }
  }

  void _close({bool submit = true, String? query}) {
    if (_closing) return;
    setState(() => _closing = true);
    final result = submit ? (query ?? _controller.text).trim() : null;
    if (result != null) {
      _controller.value = TextEditingValue(
        text: result,
        selection: TextSelection.collapsed(offset: result.length),
      );
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(result);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onAnimationStatus);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SearchOverlaySurface(
      animation: widget.animation,
      sourceRect: widget.sourceRect,
      closing: _closing,
      input: _buildInput(),
      onBackgroundTap: () => _close(),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) {
          final query = value.text.trim();
          if (query.isNotEmpty && widget.queryResultsBuilder != null) {
            return widget.queryResultsBuilder!(context, query, () => _close());
          }
          return _buildHistory();
        },
      ),
    );
  }

  Widget _buildInput() {
    final scope = widget.searchScope ??
        (widget.titleOnly ? SongSearchScope.titleOnly : SongSearchScope.all);
    final hint = widget.hintText != null
        ? context.featureText(widget.hintText!)
        : switch (scope) {
            SongSearchScope.all =>
              context.featureText('歌名/BPM/谱师/曲师/别名/歌曲ID/...'),
            SongSearchScope.titleAndAlias =>
              context.l10n.songSearchHintTitleAndAlias,
            SongSearchScope.titleOnly => context.featureText('只按歌名搜索'),
            SongSearchScope.aliasOnly => context.l10n.songSearchHintAliasOnly,
            SongSearchScope.version => context.l10n.songSearchHintVersionOnly,
          };
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return Row(children: [
        Expanded(
            child: AppleSearchField(
                controller: _controller,
                focusNode: _focusNode,
                placeholder: hint,
                onClear: _controller.clear,
                onSubmitted: (query) => _close(query: query))),
        ios.CupertinoButton(
            onPressed: () => _close(submit: false),
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Text(context.featureText('取消'))),
      ]);
    }
    final colors = Theme.of(context).colorScheme;
    final screenWidth = phoneLayoutWidth(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textInputAction: TextInputAction.search,
            onSubmitted: (query) => _close(query: query),
            style: TextStyle(fontSize: screenWidth * .04),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(fontSize: screenWidth * .035),
              prefixIcon: IconButton(
                tooltip: context.featureText('收起搜索'),
                onPressed: () => _close(submit: false),
                icon: const Icon(Icons.arrow_back),
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: context.featureText('清除输入'),
                        onPressed: _controller.clear,
                        icon: const Icon(Icons.close, size: 20),
                      ),
              ),
              filled: true,
              fillColor: colors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TouchSearchButton(
          onPressed: () => _close(),
        ),
      ],
    );
  }

  Widget _buildHistory() {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history, size: 18, color: colors.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(child: Text(context.featureText('搜索历史'))),
              if (_history.isNotEmpty)
                TextButton(
                  onPressed: () => _changeHistory(clear: true),
                  child: Text(context.featureText('清空')),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_history.isEmpty)
            Text(
              _loadingHistory ? context.featureText('正在读取搜索历史…') : context.featureText('暂无搜索历史'),
              style: TextStyle(color: colors.onSurfaceVariant),
            )
          else
            for (final query in _history)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    Icon(Icons.history_rounded, color: colors.onSurfaceVariant),
                title: Text(query,
                    textAlign: TextAlign.left,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  tooltip: context.featureText('删除这条搜索历史'),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => _changeHistory(remove: query),
                ),
                onTap: () => _close(query: query),
              ),
        ],
      ),
    );
  }
}
