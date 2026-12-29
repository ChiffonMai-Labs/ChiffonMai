import 'package:my_first_flutter_app/l10n/FeatureLocalizations.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show SystemNavigator;

import '../../service/System/OnboardingStateStore.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../About/LegalDocumentPage.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/AppLauncherIcon.dart';

/// ChiffonMai 的首次使用与功能更新引导。
class OnboardingPage extends StatefulWidget {
  /// 首次启动直接作为入口页时交还给主界面；从设置打开时仍按路由返回。
  final VoidCallback? onCompleted;

  const OnboardingPage({super.key, this.onCompleted});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _page = 0;
  bool _closing = false;
  bool _changingPage = false;
  bool _hasAgreed = false;
  bool _guardianConsent = false;
  DateTime? _agreedAt;
  late final TapGestureRecognizer _agreementTap;
  late final TapGestureRecognizer _privacyTap;
  DateTime? _lastBack;

  static const _highlights = <_OnboardingRow>[
    _OnboardingRow(Icons.library_music_rounded, '曲库', '查歌曲、看谱面、找收藏品'),
    _OnboardingRow(Icons.sync_rounded, '同步成绩', '水鱼、落雪和 AWMC NET，需先绑定账号'),
    _OnboardingRow(Icons.dark_mode_rounded, '主题', '浅色、深色、纯黑或跟随系统，还能换主题色'),
  ];

  static const int _pageCount = 2;
  bool get _isLastPage => _page == _pageCount - 1;
  bool get _isConsentPage => _page == _pageCount - 1;
  bool get _canProceed =>
      !_closing && !_changingPage && (!_isConsentPage || _hasAgreed);

  @override
  void initState() {
    super.initState();
    _agreementTap = TapGestureRecognizer()
      ..onTap =
          () => LegalDocumentPage.open(context, AppLegalDocument.userAgreement);
    _privacyTap = TapGestureRecognizer()
      ..onTap =
          () => LegalDocumentPage.open(context, AppLegalDocument.privacyPolicy);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _agreementTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_closing || !_isLastPage || !_hasAgreed || _agreedAt == null) return;
    setState(() => _closing = true);
    try {
      await OnboardingStateStore.instance.markCompleted(
          accepted: _hasAgreed,
          agreedAt: _agreedAt!,
          guardianConsent: _guardianConsent);
      if (!mounted) return;
      final onCompleted = widget.onCompleted;
      if (onCompleted != null) {
        onCompleted();
      } else {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _closing = false);
      AppToast.show(context.l10n.flowCouldNotSaveConfirmationPleaseRetry, tone: AppToastTone.error);
    }
  }

  void _next() {
    if (!_canProceed) return;
    if (_isLastPage) {
      _finish();
      return;
    }
    _goToPage(_page + 1);
  }

  Future<void> _goToPage(int page) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _changingPage = true;
      _lastBack = null;
    });
    final duration =
        AppDesignTokens.motion(context, const Duration(milliseconds: 380));
    try {
      // 系统关闭动画时时长为零，而滚动动画不接受零时长，页面根本不会移动，只能直接跳转。
      if (duration == Duration.zero) {
        _pageController.jumpToPage(page);
      } else {
        await _pageController.animateToPage(page,
            duration: duration, curve: AppDesignTokens.emphasizedCurve);
      }
    } finally {
      if (mounted) setState(() => _changingPage = false);
    }
  }

  void _setAgreement(bool agreed, {bool guardianConsent = false}) {
    setState(() {
      _hasAgreed = agreed;
      _guardianConsent = agreed && guardianConsent;
      _agreedAt = agreed ? DateTime.now() : null;
    });
  }

  Future<void> _showGuardianConsent() async {
    _setAgreement(false);
    var confirmed = false;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AppAlertDialog(
          title:  Text(context.l10n.flowSeparateGuardianConsent),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(context.l10n.flowPleaseHandTheDeviceToAGuardian),
                const SizedBox(height: 8),
                Wrap(children: [
                  for (final document in AppLegalDocument.values)
                    TextButton(
                      onPressed: () =>
                          LegalDocumentPage.open(context, document),
                      child: Text('《${context.featureText(document.title)}》'),
                    ),
                ]),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: confirmed,
                  onChanged: (value) => update(() => confirmed = value == true),
                  title:  Text(
                      context.l10n.flowIAmThisUserSGuardianI),
                ),
                const SizedBox(height: 8),
                 Text(context.l10n.flowAfterConsentPermissionsAndFeaturesRemainOptional),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child:  Text(context.l10n.featureCancel)),
            FilledButton(
                onPressed:
                    confirmed ? () => Navigator.of(context).pop(true) : null,
                child:  Text(context.l10n.flowGuardianConsent)),
          ],
        ),
      ),
    );
    if (mounted && agreed == true) _setAgreement(true, guardianConsent: true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _closing || _changingPage) return;
        if (_page > 0) {
          _goToPage(_page - 1);
          return;
        }
        final now = DateTime.now();
        if (_lastBack != null &&
            now.difference(_lastBack!) < const Duration(seconds: 2)) {
          AppToast.hide();
          SystemNavigator.pop();
          return;
        }
        _lastBack = now;
        AppToast.show(
          context.l10n.flowGoBackOnceMoreToExit,
          tone: AppToastTone.info,
          duration: const Duration(seconds: 2),
        );
      },
      child: BackgroundPageScaffold(
        title: context.l10n.flowGettingStartedWithChiffonMai,
        showBack: false,
        headerOverride: const SizedBox.shrink(),
        contentPadding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + 12),
            // 顶部分段进度
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppDesignTokens.gutter),
              child: Row(
                children: [
                  for (var i = 0; i < _pageCount; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: AnimatedContainer(
                        duration: AppDesignTokens.motion(
                            context, const Duration(milliseconds: 280)),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= _page
                              ? scheme.primary
                              : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                // 仅通过按钮前进；返回可回到上一页，不把退出应用记作完成。
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pageCount,
                onPageChanged: (value) {
                  setState(() => _page = value);
                },
                itemBuilder: (context, index) {
                  if (index == 0) return _buildWelcomeStep(context);
                  return _buildAgreementStep(context);
                },
              ),
            ),
            // 系统导航栏会占用底部安全区，按钮要留在它上面。
            Padding(
              padding: EdgeInsets.fromLTRB(AppDesignTokens.gutter, 8,
                  AppDesignTokens.gutter, 16 + safeBottom),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Row(
                children: [
                  AnimatedSize(
                    duration: AppDesignTokens.motion(
                        context, const Duration(milliseconds: 220)),
                    curve: AppDesignTokens.emphasizedCurve,
                    child: _page == 0
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: IconButton.filledTonal(
                              tooltip: context.l10n.flowPrevious3,
                              onPressed: _closing || _changingPage
                                  ? null
                                  : () => _goToPage(_page - 1),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                  ),
                  Expanded(
                    child: PressScale(
                      scale: 0.98,
                      child: FilledButton(
                        onPressed: _canProceed ? _next : null,
                        child: Text(_isLastPage ? context.l10n.flowStartExploring : context.l10n.flowNext3),
                      ),
                    ),
                  ),
                ],
              ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 第 1 步（欢迎与核心速览）：图标 + 标题 + 3 条核心价值卡片，小屏或大字号自动滚动。
  Widget _buildWelcomeStep(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppDesignTokens.gutter, 20, AppDesignTokens.gutter, 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 32).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EntranceAnimation(
                offset: const Offset(0, 12),
                scaleFrom: 0.94,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusCard),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.primary.withValues(alpha: 0.18),
                        scheme.primary.withValues(alpha: 0.05),
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      const AppLauncherIcon(size: 84),
                      const SizedBox(height: 18),
                      Text(
                        context.l10n.flowWelcomeToChiffonMai,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.flowSongsChartsScoresAndUsefulToolsAll,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, row) in _highlights.indexed)
                      EntranceAnimation(
                        index: index,
                        baseDelay: const Duration(milliseconds: 120),
                        offset: const Offset(0, 8),
                        duration: const Duration(milliseconds: 300),
                        child: _buildStepRow(context, row, index > 0),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAgreementStep(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        const verticalPadding = 32.0;
        final minHeight =
            (constraints.maxHeight - verticalPadding).clamp(0.0, double.infinity);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter, 20, AppDesignTokens.gutter, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EntranceAnimation(
                    offset: const Offset(0, 12),
                    scaleFrom: 0.96,
                    child: _OnboardingAgreementArt(
                      height:
                          (constraints.maxHeight * 0.24).clamp(150.0, 200.0),
                    ),
                  ),
                  const SizedBox(height: 20),
                  EntranceAnimation(
                    baseDelay: const Duration(milliseconds: 80),
                    child: Text(
                      context.l10n.flowAgreementsAndPermissions,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  EntranceAnimation(
                    baseDelay: const Duration(milliseconds: 120),
                    child: Text(
                      context.l10n.flowAgreeToTheDocumentsFirstYouCan,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _buildAgreementInfoCard(context),
                  ),
                  const SizedBox(height: AppDesignTokens.cardGap),
                  EntranceAnimation(
                    baseDelay: const Duration(milliseconds: 280),
                    offset: const Offset(0, 8),
                    duration: const Duration(milliseconds: 320),
                    child: _buildConsentCard(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAgreementInfoCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bodyStyle = TextStyle(
      fontSize: 13,
      height: 1.45,
      color: scheme.onSurfaceVariant,
    );
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntranceAnimation(
            index: 0,
            baseDelay: const Duration(milliseconds: 160),
            offset: const Offset(0, 8),
            duration: const Duration(milliseconds: 320),
            child: _buildAgreementInfoRow(
              context,
              icon: Icons.storage_rounded,
              content: Text(
                context.l10n.flowToProvideTheGameServiceWeProcess,
                style: bodyStyle,
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
          EntranceAnimation(
            index: 1,
            baseDelay: const Duration(milliseconds: 160),
            offset: const Offset(0, 8),
            duration: const Duration(milliseconds: 320),
            child: _buildAgreementInfoRow(
              context,
              icon: Icons.tune_rounded,
              content: Text(
                context.l10n.flowTheSystemManagesNetworkAccessBackgroundPlayback,
                style: bodyStyle,
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
          EntranceAnimation(
            index: 2,
            baseDelay: const Duration(milliseconds: 160),
            offset: const Offset(0, 8),
            duration: const Duration(milliseconds: 320),
            child: _buildAgreementInfoRow(
              context,
              icon: Icons.family_restroom_rounded,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.flowUsersUnder18ShouldUseTheApp,
                    style: bodyStyle,
                  ),
                  const SizedBox(height: 2),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _showGuardianConsent,
                    child: Text(
                      _guardianConsent
                          ? context.l10n.flowGuardianHasGivenSeparateConsent
                          : context.l10n.flowUnder14GuardianMustProvideConsent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgreementInfoRow(
    BuildContext context, {
    required IconData icon,
    required Widget content,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Icon(icon, size: 21, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildConsentCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final linkStyle =
        TextStyle(color: scheme.primary, decoration: TextDecoration.underline);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
      child: Row(
        children: [
          Checkbox(
            value: _hasAgreed,
            onChanged: (value) => _setAgreement(value == true),
            semanticLabel: context.l10n.flowIHaveReadAndAgreeToThe,
          ),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: context.l10n.flowIHaveReadAndAgreeTo),
                TextSpan(
                  text: context.l10n.flowUserAgreement,
                  style: linkStyle,
                  recognizer: _agreementTap,
                ),
                TextSpan(text: context.l10n.flowAnd),
                TextSpan(
                  text: context.l10n.flowPrivacyPolicy,
                  style: linkStyle,
                  recognizer: _privacyTap,
                ),
              ]),
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow(
      BuildContext context, _OnboardingRow row, bool showDivider) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(top: BorderSide(color: scheme.outlineVariant))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Icon(row.icon, size: 21, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.featureText(row.title),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                Text(
                  context.featureText(row.subtitle),
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 协议页顶部插画：盾牌图标配两枚可直达协议正文的胶囊。
class _OnboardingAgreementArt extends StatelessWidget {
  final double height;

  const _OnboardingAgreementArt({required this.height});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.2),
            scheme.primary.withValues(alpha: 0.05),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: _agreement(context),
    );
  }

  Widget _agreement(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget docPill(AppLegalDocument document, IconData icon) => PressScale(
          scale: 0.96,
          child: Material(
            color: AppSurfaces.card(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => LegalDocumentPage.open(context, document),
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: scheme.primary),
                    const SizedBox(width: 5),
                    Text(
                      context.featureText(document.title),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration:
              BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
          child: Icon(Icons.verified_user_rounded,
              size: 30, color: scheme.onPrimary),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            docPill(AppLegalDocument.userAgreement, Icons.description_outlined),
            docPill(AppLegalDocument.privacyPolicy, Icons.privacy_tip_outlined),
          ],
        ),
      ],
    );
  }
}

class _OnboardingRow {
  final IconData icon;
  final String title;
  final String subtitle;

  const _OnboardingRow(this.icon, this.title, this.subtitle);
}
