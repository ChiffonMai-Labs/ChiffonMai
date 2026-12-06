import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_scanner/media_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:my_first_flutter_app/constant/VersionListConstant.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/NavigationPreferences.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/PhotoLibrary.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppDialogs.dart';

/// 一个版本在日服与国服中的显示信息。
///
/// 标准版本的 [key] 直接使用 [VersionListConstant] 的值，列表顺序也只从常量类读取，
/// 避免版本筛选、歌曲详情和版本对照页各维护一份不同的世代列表。
class VersionData {
  final String key;
  final String japaneseName;
  final String imagePath;
  final String code;
  final String? chineseImagePath;
  final String? chineseCode;

  const VersionData({
    required this.key,
    required this.japaneseName,
    required this.imagePath,
    required this.code,
    this.chineseImagePath,
    this.chineseCode,
  });

  String get chineseName => StringUtil.formatVersion2(key);

  String imagePathFor(bool japanese) =>
      japanese ? imagePath : (chineseImagePath ?? imagePath);

  String codeFor(bool japanese) => japanese ? code : (chineseCode ?? code);
}

/// 版本图片预览与保存对话框。
class ImagePreviewDialog extends StatelessWidget {
  final String imagePath;
  final String versionName;

  const ImagePreviewDialog({
    super.key,
    required this.imagePath,
    required this.versionName,
  });

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final current = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
      ].request();
      return current.values.any((status) => status.isGranted);
    }
    return (await Permission.storage.request()).isGranted;
  }

  Future<void> _saveImage(BuildContext context) async {
    try {
      if (!Platform.isIOS && !await _requestStoragePermission()) {
        if (context.mounted) {
          _showMessage(
            context,
            context.l10n.flowStoragePermissionIsNeededToSaveVersion,
            tone: AppToastTone.warning,
          );
        }
        return;
      }

      final data = await rootBundle.load(imagePath);
      final bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (Platform.isIOS) {
        await PhotoLibrary.saveBytes(bytes, Uri.file(imagePath).pathSegments.last);
        if (context.mounted) {
          _showMessage(
            context,
            context.l10n.flowImageSavedToGallery,
            tone: AppToastTone.success,
          );
        }
        return;
      }
      final directory = Platform.isAndroid
          ? Directory('/storage/emulated/0/Pictures')
          : await getApplicationDocumentsDirectory();
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      final safeName = versionName.replaceAll(RegExp(r'[^\w\-一-龥]+'), '_');
      final file = File(
        '${directory.path}/maimai_${safeName}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);
      if (Platform.isAndroid) {
        await MediaScanner.loadMedia(path: file.path);
      }
      if (context.mounted) {
        _showMessage(
          context,
          context.l10n.flowImageSavedToGallery,
          tone: AppToastTone.success,
        );
      }
    } catch (error) {
      if (context.mounted) {
        _showMessage(
          context,
          Platform.isIOS
              ? PhotoLibrary.failureMessage(error)
              : context.l10n.flowSaveFailedP0(error.toString()),
          tone: AppToastTone.error,
        );
      }
    }
  }

  void _showMessage(
    BuildContext context,
    String message, {
    AppToastTone tone = AppToastTone.info,
  }) {
    AppToast.show(message, tone: tone, duration: const Duration(seconds: 2));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppAlertDialog(
      title: Text(versionName),
      constraints: const BoxConstraints(maxWidth: 440),
      content: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5,
          child: Image.asset(
            imagePath,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Padding(
              padding: const EdgeInsets.all(32),
              child: Icon(
                Icons.image_not_supported_outlined,
                size: 56,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.featureClose),
        ),
        FilledButton(
          onPressed: () => _saveImage(context),
          child: Text(context.l10n.flowSaveImage),
        ),
      ],
    );
  }
}

class VersionView extends StatefulWidget {
  const VersionView({super.key});

  @override
  State<VersionView> createState() => _VersionViewState();
}

class _VersionViewState extends State<VersionView> {
  bool _isJapaneseVersion = false;

  @override
  void initState() {
    super.initState();
    _applySystemUiMode();
  }

  @override
  void dispose() {
    // 图片预览或上一个页面可能改变过窗口焦点，离开时再应用一次全局偏好，
    // 避免返回后状态栏仍停留在错误的隐藏状态。
    _applySystemUiMode();
    super.dispose();
  }

  void _applySystemUiMode() {
    unawaited(NavigationPreferences.instance.applySystemUiMode());
  }

  static const Map<String, VersionData> _catalog = {
    'maimai': VersionData(
      key: 'maimai',
      japaneseName: 'maimai',
      imagePath: 'assets/version/maimai.webp',
      code: '真',
    ),
    'maimai PLUS': VersionData(
      key: 'maimai PLUS',
      japaneseName: 'maimai PLUS',
      imagePath: 'assets/version/maimai_PLUS.webp',
      code: '真',
    ),
    'maimai GreeN': VersionData(
      key: 'maimai GreeN',
      japaneseName: 'GreeN',
      imagePath: 'assets/version/maimai_GreeN.webp',
      code: '超',
    ),
    'maimai GreeN PLUS': VersionData(
      key: 'maimai GreeN PLUS',
      japaneseName: 'GreeN PLUS',
      imagePath: 'assets/version/maimai_GreeN_PLUS.webp',
      code: '檄',
    ),
    'maimai ORANGE': VersionData(
      key: 'maimai ORANGE',
      japaneseName: 'ORANGE',
      imagePath: 'assets/version/maimai_ORANGE.webp',
      code: '橙',
    ),
    'maimai ORANGE PLUS': VersionData(
      key: 'maimai ORANGE PLUS',
      japaneseName: 'ORANGE PLUS',
      imagePath: 'assets/version/maimai_ORANGE_PLUS.webp',
      code: '晓',
    ),
    'maimai PiNK': VersionData(
      key: 'maimai PiNK',
      japaneseName: 'PiNK',
      imagePath: 'assets/version/maimai_PiNK.webp',
      code: '桃',
    ),
    'maimai PiNK PLUS': VersionData(
      key: 'maimai PiNK PLUS',
      japaneseName: 'PiNK PLUS',
      imagePath: 'assets/version/maimai_PiNK_PLUS.webp',
      code: '樱',
    ),
    'maimai MURASAKi': VersionData(
      key: 'maimai MURASAKi',
      japaneseName: 'MURASAKi',
      imagePath: 'assets/version/maimai_MURASAKi.webp',
      code: '紫',
    ),
    'maimai MURASAKi PLUS': VersionData(
      key: 'maimai MURASAKi PLUS',
      japaneseName: 'MURASAKi PLUS',
      imagePath: 'assets/version/maimai_MURASAKi_PLUS.webp',
      code: '堇',
    ),
    'maimai MiLK': VersionData(
      key: 'maimai MiLK',
      japaneseName: 'MiLK',
      imagePath: 'assets/version/maimai_MiLK.webp',
      code: '白',
    ),
    'MiLK PLUS': VersionData(
      key: 'MiLK PLUS',
      japaneseName: 'MiLK PLUS',
      imagePath: 'assets/version/maimai_MiLK_PLUS.webp',
      code: '雪',
    ),
    'maimai FiNALE': VersionData(
      key: 'maimai FiNALE',
      japaneseName: 'FiNALE',
      imagePath: 'assets/version/maimai_FiNALE.webp',
      code: '辉',
    ),
    'maimai でらっくす': VersionData(
      key: 'maimai でらっくす',
      japaneseName: 'DX',
      imagePath: 'assets/version/maimai_DX.webp',
      code: '熊',
      chineseImagePath: 'assets/version/maimai_2020.webp',
      chineseCode: '熊/華',
    ),
    'maimai でらっくす PLUS': VersionData(
      key: 'maimai でらっくす PLUS',
      japaneseName: 'DX PLUS',
      imagePath: 'assets/version/maimai_DX_PLUS.webp',
      code: '華',
    ),
    'maimai でらっくす Splash': VersionData(
      key: 'maimai でらっくす Splash',
      japaneseName: 'Splash',
      imagePath: 'assets/version/maimai_DX_Splash.webp',
      code: '爽',
      chineseImagePath: 'assets/version/maimai_2021.webp',
      chineseCode: '爽/煌',
    ),
    'maimai でらっくす Splash PLUS': VersionData(
      key: 'maimai でらっくす Splash PLUS',
      japaneseName: 'Splash PLUS',
      imagePath: 'assets/version/maimai_DX_Splash_PLUS.webp',
      code: '煌',
    ),
    'maimai でらっくす UNiVERSE': VersionData(
      key: 'maimai でらっくす UNiVERSE',
      japaneseName: 'UNiVERSE',
      imagePath: 'assets/version/maimai_DX_UNiVERSE.webp',
      code: '宙',
      chineseImagePath: 'assets/version/maimai_2022.webp',
      chineseCode: '宙/星',
    ),
    'maimai でらっくす UNiVERSE PLUS': VersionData(
      key: 'maimai でらっくす UNiVERSE PLUS',
      japaneseName: 'UNiVERSE PLUS',
      imagePath: 'assets/version/maimai_DX_UNiVERSE_PLUS.webp',
      code: '星',
    ),
    'maimai でらっくす FESTiVAL': VersionData(
      key: 'maimai でらっくす FESTiVAL',
      japaneseName: 'FESTiVAL',
      imagePath: 'assets/version/maimai_DX_FESTiVAL.webp',
      code: '祭',
      chineseImagePath: 'assets/version/maimai_2023.webp',
      chineseCode: '祭/祝',
    ),
    'maimai でらっくす FESTiVAL PLUS': VersionData(
      key: 'maimai でらっくす FESTiVAL PLUS',
      japaneseName: 'FESTiVAL PLUS',
      imagePath: 'assets/version/maimai_DX_FESTiVAL_PLUS.webp',
      code: '祝',
    ),
    'maimai でらっくす BUDDiES': VersionData(
      key: 'maimai でらっくす BUDDiES',
      japaneseName: 'BUDDiES',
      imagePath: 'assets/version/maimai_DX_BUDDiES.webp',
      code: '双',
      chineseImagePath: 'assets/version/maimai_2024.webp',
      chineseCode: '双/宴',
    ),
    'maimai でらっくす BUDDiES PLUS': VersionData(
      key: 'maimai でらっくす BUDDiES PLUS',
      japaneseName: 'BUDDiES PLUS',
      imagePath: 'assets/version/maimai_DX_BUDDiES_PLUS.webp',
      code: '宴',
    ),
    'maimai でらっくす PRiSM': VersionData(
      key: 'maimai でらっくす PRiSM',
      japaneseName: 'PRiSM',
      imagePath: 'assets/version/maimai_DX_PRiSM.webp',
      code: '镜',
      chineseImagePath: 'assets/version/maimai_2025.webp',
    ),
    'maimai でらっくす PRiSM PLUS': VersionData(
      key: 'maimai でらっくす PRiSM PLUS',
      japaneseName: 'PRiSM PLUS',
      imagePath: 'assets/version/maimai_DX_PRiSM_PLUS.webp',
      code: '彩',
      chineseImagePath: 'assets/version/maimai_2026.webp',
    ),
    'maimai でらっくす CiRCLE': VersionData(
      key: 'maimai でらっくす CiRCLE',
      japaneseName: 'CiRCLE',
      imagePath: 'assets/version/maimai_DX_CiRCLE.webp',
      code: '丸',
      chineseImagePath: 'assets/version/maimai_2027.webp',
    ),
  };

  static const List<VersionData> _japaneseTail = [
    VersionData(
      key: 'maimai でらっくす CiRCLE PLUS',
      japaneseName: 'CiRCLE PLUS',
      imagePath: 'assets/version/maimai_DX_CiRCLE_PLUS.webp',
      code: '廻',
    ),
    VersionData(
      key: 'maimai でらっくす MAGiCAL',
      japaneseName: 'MAGiCAL',
      imagePath: 'assets/version/maimai_DX_MAGiCAL.webp',
      code: '—',
    ),
  ];

  static const List<String> _chineseTailKeys = [
    'maimai でらっくす CiRCLE',
  ];

  List<VersionData> get _standardVersions => [
        for (final key in VersionListConstant.versionOrderList) _catalog[key]!,
        for (final key in _chineseTailKeys)
          if (!VersionListConstant.versionOrderList.contains(key))
            _catalog[key]!,
      ];

  List<VersionData> get _versions {
    if (!_isJapaneseVersion) return _standardVersions;
    final tail = {for (final version in _japaneseTail) version.key: version};
    return [
      for (final key in VersionListConstant.japaneseVersionOrderList)
        _catalog[key] ?? tail[key]!,
    ];
  }

  void _showPreview(VersionData version) {
    final imagePath = version.imagePathFor(_isJapaneseVersion);
    if (imagePath.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (_) => ImagePreviewDialog(
        imagePath: imagePath,
        versionName:
            _isJapaneseVersion ? version.japaneseName : version.chineseName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final versions = _versions;

    return BackgroundPageScaffold(
      title: context.l10n.featureVersionComparison,
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 720
              ? 4
              : constraints.maxWidth >= 480
                  ? 3
                  : 2;
          final cardWidth =
              (constraints.maxWidth - 32 - 10 * (columns - 1)) / columns;
          final imageCacheWidth =
              (cardWidth * MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(200, 600);
          return CustomScrollView(
            cacheExtent: 600,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedChoiceBar<bool>(
                            values: const [false, true],
                            value: _isJapaneseVersion,
                            label: (isJapanese) => isJapanese
                                ? context.l10n.flowJapan
                                : context.l10n.flowChina,
                            onChanged: (value) =>
                                setState(() => _isJapaneseVersion = value),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            decoration: BoxDecoration(
                              color: AppSurfaces.card(context),
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusCard),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    color: scheme.primary, size: 24),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isJapaneseVersion
                                            ? context.l10n.flowJapanVersion
                                            : context.l10n.flowChinaVersion,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        context.l10n
                                            .flowP0VersionsInReleaseOrderTapAn(
                                                (versions.length).toString()),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                                color:
                                                    scheme.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    SliverGrid.builder(
                      itemCount: versions.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: columns == 2 ? 0.86 : 0.9,
                      ),
                      itemBuilder: (context, index) => _buildVersionCard(
                        context,
                        versions[index],
                        index,
                        scheme,
                        imageCacheWidth,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVersionCard(
    BuildContext context,
    VersionData version,
    int index,
    ColorScheme scheme,
    int imageCacheWidth,
  ) {
    final name =
        _isJapaneseVersion ? version.japaneseName : version.chineseName;
    final imagePath = version.imagePathFor(_isJapaneseVersion);
    final code = version.codeFor(_isJapaneseVersion);
    return Semantics(
      button: true,
      label: imagePath.isEmpty
          ? context.l10n.flowP0VersionImageNotAvailableYet((name).toString())
          : context.l10n.flowP0ViewVersionImage((name).toString()),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: imagePath.isEmpty ? null : () => _showPreview(version),
          child: Ink(
            decoration: BoxDecoration(
              color: AppSurfaces.card(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
            ),
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${index + 1}'.padLeft(2, '0'),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        child: Text(
                          code,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: scheme.onPrimaryContainer,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: imagePath.isEmpty
                        ? Text(
                            context.l10n.flowImagePending,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          )
                        : Image.asset(
                            imagePath,
                            cacheWidth: imageCacheWidth,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.image_not_supported_outlined,
                              size: 48,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  imagePath.isEmpty
                      ? context.l10n.flowVersionImageNotAvailableYet
                      : context.l10n.flowTapToEnlarge,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
