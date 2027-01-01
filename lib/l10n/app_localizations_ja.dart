// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String qqPlayerMerge(String archive, String arcade) {
    return '筐体のプレイヤー「$arcade」を既存の「$archive」に連携します。両方が自分の成績であることを確認してください。';
  }

  @override
  String qqPlayerScoreCount(int count) {
    return 'スコア $count 件';
  }

  @override
  String get qqPlayerResend => '確認コードを再送信';

  @override
  String get qqPlayerConnect => '舞萌を連携';

  @override
  String get qqPlayerIntro =>
      'AWMC フォーラム（bbs.wmc.pub）の OAuth 2.0 認証でアカウントを連携します。既存のスコアがあればすぐに Best 50 を表示でき、初回は QR コードから取り込めます。';

  @override
  String get qqPlayerLibrary => '楽曲を見る';

  @override
  String get qqPlayerBest => 'Best50 を見る';

  @override
  String get qqPlayerSend => 'AWMC フォーラムで認証';

  @override
  String get qqPlayerCode => 'メール確認コード';

  @override
  String get qqPlayerVerified => '自分の成績を表示';

  @override
  String get qqPlayerSwitch => '別のアカウントに切替';

  @override
  String get qqPlayerImport => 'プレイヤー QR コードから取込';

  @override
  String get qqPlayerPreview => 'プレイヤー名を確認';

  @override
  String get qqPlayerConfirm => 'この成績を取り込む';

  @override
  String get qqPlayerQrHelp => 'WeChat のプレイヤー QR コードを保存し、写真から選んでください。';

  @override
  String get qqPlayerBusy => '処理中…';

  @override
  String get qqPlayerOffline => '接続できません。しばらくしてからお試しください。';

  @override
  String get qqPlayerInvalid => '確認コードが違うか、有効期限が切れています。';

  @override
  String get qqPlayerLimited => '時間をおいてからお試しください。';

  @override
  String get qqPlayerExpired => '認証の有効期限が切れました。AWMC フォーラムで再認証してください。';

  @override
  String get qqPlayerOAuthWaiting =>
      'AWMC フォーラムの認証完了を待っています…承認後にアプリへ戻ると自動的に続行します。';

  @override
  String get qqPlayerOAuthReopen => '認証ページをもう一度開く';

  @override
  String get qqPlayerOAuthCancel => '認証をキャンセル';

  @override
  String get qqPlayerQrError => '読み取れませんでした。新しいプレイヤー QR コードをお試しください。';

  @override
  String get qqPlayerConflict => '別のプレイヤーの QR コードです。元の成績は保持されています。';

  @override
  String get qqPlayerEmpty => '取り込めるプレイ成績がありません。';

  @override
  String get qqPlayerTicket => '確認の有効期限が切れました。再度 QR コードを読み取ってください。';

  @override
  String get qqPlayerConsent => '規約を確認すると楽曲の閲覧やプレイヤー連携ができます。';

  @override
  String get autoUpdateSuccessTitle => '自動更新が完了しました';

  @override
  String get autoUpdateSuccessBody =>
      'ChiffonMaiのバックグラウンド更新が完了しました。引き続きご利用いただけます。';

  @override
  String get autoUpdateChangesTitle => '今回の更新内容';

  @override
  String get settingsTitle => 'システム設定';

  @override
  String get appearance => '外観';

  @override
  String get interaction => '操作';

  @override
  String get effects => 'エフェクト';

  @override
  String get other => 'その他';

  @override
  String get language => '言語';

  @override
  String get followSystem => 'システムに従う';

  @override
  String get languageDescription =>
      '画面・メッセージ・システム通知が多言語に対応しています。楽曲データ・サーバーの原文・ユーザーの投稿は原文のまま表示されます。切り替えるとすぐに反映されます。';

  @override
  String get languageSaveFailed => '言語設定を保存できません。空き容量を確認し、言語を選び直してください。';

  @override
  String get homeSearchScope => 'ホームの検索対象';

  @override
  String get searchFeatures => '機能';

  @override
  String get searchSongs => '楽曲';

  @override
  String get searchBoth => '両方';

  @override
  String get searchMode => '検索方法';

  @override
  String get searchInline => 'その場で入力';

  @override
  String get searchOverlay => '検索画面を開く';

  @override
  String get searchOverlayHint => 'ホームの機能や楽曲の検索を専用の画面で行います。';

  @override
  String get searchInlineHint => '元の検索欄に直接入力します。楽曲の検索履歴は検索欄の下に表示されます。';

  @override
  String get showMatchInfo => '一致した項目を表示';

  @override
  String get showMatchInfoHint => '検索結果に一致した譜面定数、BPM、タグなどを表示します。';

  @override
  String get themeMode => 'テーマモード';

  @override
  String get themeColor => 'テーマカラー';

  @override
  String get backgroundImage => '背景画像';

  @override
  String get decorationImage => '装飾画像';

  @override
  String get pureBlackBackgroundDisabled => '完全な黒のモードでは背景画像と装飾画像を調整できません。';

  @override
  String get reading => '読み込み中…';

  @override
  String get useSystemWallpaperColor => 'システムの壁紙色を使用';

  @override
  String get systemWallpaperHint =>
      'Android 12 以降で利用できます。現在のシステム配色をテーマカラーに適用します。';

  @override
  String get wallpaperColorUnsupported => '壁紙の配色には Android 12 以降が必要です。';

  @override
  String get wallpaperColorApplied => '壁紙の配色を適用しました。';

  @override
  String get wallpaperColorFailed => '壁紙の色を取得できません。テーマカラーを手動で選んでください。';

  @override
  String get wallpaperApplied => '壁紙を設定しました。';

  @override
  String get wallpaperAndThemeApplied => '壁紙を設定し、テーマカラーを更新しました。';

  @override
  String get backgroundReset => '背景を初期設定に戻しました。';

  @override
  String get themeColorUpdated => 'テーマカラーを更新しました。';

  @override
  String get themeColorReset => 'テーマカラーを初期設定に戻しました。';

  @override
  String get navigationExperience => 'ナビゲーション';

  @override
  String get searchInteraction => '検索欄の動作';

  @override
  String get confetti => '紙吹雪';

  @override
  String get appUpdate => 'アプリの更新';

  @override
  String get featureGuide => '機能ガイド';

  @override
  String get featureGuideHint => '各機能の場所を確認したいときは、いつでもガイドを開けます。';

  @override
  String get reopenGuide => '機能ガイドをもう一度見る';

  @override
  String get preview => 'プレビュー';

  @override
  String get primaryButton => 'メインボタン';

  @override
  String get primaryColor => 'メイン';

  @override
  String get secondaryColor => 'サブ';

  @override
  String get tertiaryColor => 'アクセント';

  @override
  String get surfaceColor => '背景';

  @override
  String get customColor => '色を指定';

  @override
  String get restoreDefaults => '初期設定に戻す';

  @override
  String get builtInBackground => '現在：標準の背景';

  @override
  String get customBackground => '現在：指定した画像';

  @override
  String get processing => '処理中…';

  @override
  String get chooseFromGallery => '写真から選ぶ';

  @override
  String get decorationOpacity => 'Chiffon 装飾画像の不透明度';

  @override
  String get decorationOpacityHint =>
      '初期値は 40%。完全な黒のモードでは非表示になり、ライトとダークで同じ値を使用します。';

  @override
  String get hide => '非表示';

  @override
  String get favoriteExportExtension => 'お気に入りの拡張子';

  @override
  String get syncAndGateway => '同期と接続';

  @override
  String get gatewayTimeout => 'AWMC 接続待ち時間';

  @override
  String get gatewayTimeoutHint =>
      '回線 1 は同期前に GET /v1/health で接続を確認します。時間を超えると同期を中止します。';

  @override
  String get gatewayTimeoutDialogHint =>
      'ルート 1 は同期前に AWMC への接続を確認します。時間内に応答がない場合は同期を開始しません。回線が遅い場合は待ち時間を延ばせます。';

  @override
  String get enterIntegerSeconds => '秒数を整数で入力してください。';

  @override
  String get timeout => 'タイムアウト';

  @override
  String get secondsUnit => '秒';

  @override
  String get cancel => 'キャンセル';

  @override
  String get save => '保存';

  @override
  String get confirm => '決定';

  @override
  String get backgroundOpacity => '背景の覆いの濃さ';

  @override
  String get backgroundDarkHint => '値を上げるほど背景が暗くなります。0% で元の画像を表示します。';

  @override
  String get backgroundLightHint => '値を上げるほど背景が薄くなります。0% で元の画像を表示します。';

  @override
  String get lightMode => 'ライト';

  @override
  String get darkMode => 'ダーク';

  @override
  String get pureBlack => '完全な黒';

  @override
  String get pureBlackHint => '背景を完全な黒にして、背景画像を非表示にします。';

  @override
  String get navigationStyle => 'ナビゲーションバーの表示';

  @override
  String get navigationClassic => 'クラシック';

  @override
  String get navigationGlass => 'ガラス';

  @override
  String get navigationPill => 'カプセル';

  @override
  String get navigationClassicHint => 'アイコンの下にすべてのカテゴリ名を常に表示します。';

  @override
  String get navigationGlassHint => '透き通ったガラス風の表示で、選択中の項目を柔らかく強調します。';

  @override
  String get navigationPillHint =>
      '選択中の項目だけ名前を表示し、ほかはアイコンのみになります。切り替え時に滑らかに伸縮します。';

  @override
  String get navigationAnimation => '切替アニメーション';

  @override
  String get navigationAnimationHint => '画面とアイコンを滑らかに切り替えます。';

  @override
  String get swipeNavigation => 'スワイプで切替';

  @override
  String get swipeNavigationHint => '画面の内容を左右にスワイプして、下部のタブを切り替えます。';

  @override
  String get immersiveStatusBar => 'ステータスバーを隠す';

  @override
  String get immersiveStatusBarHint => '上部の時刻や電池残量などを隠し、下部のシステムナビゲーションは表示します。';

  @override
  String get busyHint => '処理中の説明';

  @override
  String get busyHintDescription => '同期や更新の処理中に、使えない項目の理由を赤字で表示します。';

  @override
  String get customHarmonyColor => '調和色を指定';

  @override
  String get confettiHint => 'データ更新やスコア同期が成功したときに紙吹雪を表示します。';

  @override
  String get gravityEffect => '重力効果';

  @override
  String get gravityEffectHint => '紙吹雪が弧を描いて舞い、上に飛んだ紙も下に落ちます。';

  @override
  String get harmonyColor => '調和色';

  @override
  String get harmonyLevel => '色の調和度';

  @override
  String get harmonyHint => '値を上げるほど紙吹雪が調和色に近づきます。0% で鮮やかな多色表示になります。';

  @override
  String get paperType => '紙吹雪の形';

  @override
  String get paperMixed => 'ミックス';

  @override
  String get paperSquare => '四角';

  @override
  String get paperCircle => '丸';

  @override
  String get paperRibbon => 'リボン';

  @override
  String get burstPosition => '表示位置';

  @override
  String get burstTopBottom => '上下';

  @override
  String get burstLeftRight => '左右';

  @override
  String get burstAllEdges => '全方向';

  @override
  String get previewNow => '今すぐプレビュー';

  @override
  String get defaultDifficulty => '楽曲詳細の初期難易度';

  @override
  String get defaultDifficultyHint => '難易度の指定も記録もない楽曲を開くときに、この難易度を表示します。';

  @override
  String get defaultDifficultyNote =>
      '初回は MASTER です。スコアや譜面などで難易度が指定されている場合は、その難易度を表示します。';

  @override
  String get songDifficultyMemory => '楽曲ごとの難易度を記憶';

  @override
  String get songDifficultyMemoryHint =>
      '詳細画面を離れたときの難易度を楽曲ごとに記憶します。オフにしても記録は保持されます。';

  @override
  String get songDifficultyMemoryManage => '難易度の記録を管理';

  @override
  String get songDifficultyMemoryEmpty => '難易度の記録はまだありません';

  @override
  String get songDifficultyMemoryClearSelected => '選択した記録を消去';

  @override
  String get songDifficultyMemoryClearAllConfirm => 'すべての楽曲の難易度の記録を消去しますか？';

  @override
  String get settingSaveFailed => '設定を保存できません。空き容量を確認して設定を開き直してください。';

  @override
  String get autoInstall => '更新を自動インストール';

  @override
  String get experimental => '試験機能';

  @override
  String get autoInstallHint =>
      '初期設定はオフで、自動ダウンロードは行いません。アプリ内で開始したダウンロードのみが対象です。検証完了後、前面では確認を表示し、同意後にバックグラウンドへ移ってインストールを試みます。バックグラウンドでは、同期・更新・読み込み・書き出し・ダウンロードなどの処理がない状態が 8 秒続くと、自動でインストールを試みます。処理の開始やアプリへの復帰で計時をやり直します。';

  @override
  String get autoInstallNote =>
      'Android 12 以降と、この提供元からのインストール許可が必要です。音楽再生中や通話中は待機します。画面のロックは不要です。システムのスケジュールによる遅延や、確認操作が必要な場合があります。その場合は手動でインストールできます。インストール時には旧プロセスが終了します。システムが開始したインストールは、スイッチをオフにしても取り消せません。';

  @override
  String get autoInstallUnsupported => 'このシステムでは試験機能を利用できません。手動で更新してください。';

  @override
  String get allowInstallSource => 'この提供元からのインストールを許可';

  @override
  String get autoInstallSettingsError =>
      '自動インストール設定を適用できません。再試行するか、システムのインストール権限を確認してください。';

  @override
  String get reloadSettings => '設定を再読み込み';

  @override
  String get hexFormatError => '#RRGGBB または #AARRGGBB で入力してください。';

  @override
  String get enterHexColor => '16 進数で色を入力';

  @override
  String get hexColorHint => '#RRGGBB または #AARRGGBB';

  @override
  String get hue => '色相';

  @override
  String get colorPickerHint => '上の四角をドラッグするか、16 進数で色を入力してください。';

  @override
  String get enterHex => '16 進数で入力';

  @override
  String get wallpaperCropHint => 'ピンチで拡大・縮小し、ドラッグで壁紙の範囲を選んでください。';

  @override
  String get wallpaperReadFailed =>
      '画像を読み取れませんでした。このシステムでは画像形式に対応していない可能性があります。';

  @override
  String get wallpaperCropFailed => '切り抜けません。端末に保存した JPG または PNG でお試しください。';

  @override
  String get setWallpaper => '壁紙に設定';

  @override
  String picturePickFailed(String error) {
    return '画像を選択できませんでした：$error';
  }

  @override
  String exportDescription(String extension) {
    return 'お気に入りは <名前>$extension として Download/ChiffonMai/收藏夹/ に保存され、ファイル管理アプリから確認できます。\nほかの形式の既定のアプリに影響しないよう、拡張子は固定です。\n読み込みはファイルの内容で判定するため、別の拡張子の古いバックアップも利用できます。';
  }

  @override
  String secondsValue(int seconds) {
    return '$seconds 秒';
  }

  @override
  String gatewayTimeoutSemantics(int seconds) {
    return 'AWMC 接続待ち時間、現在 $seconds 秒';
  }

  @override
  String gatewayTimeoutSaved(int seconds) {
    return 'AWMC 接続待ち時間を $seconds 秒に設定しました';
  }

  @override
  String allowedSeconds(int min, int max) {
    return '$min～$max 秒で入力してください。';
  }

  @override
  String defaultSecondsHint(int defaultSeconds, int min, int max) {
    return '初期値は $defaultSeconds 秒、設定範囲は $min～$max 秒です。';
  }

  @override
  String get foregroundUpdateTitle => '更新の準備ができました';

  @override
  String get foregroundUpdateBody =>
      '更新ファイルの検証が完了しました。「終了して更新」を選ぶと、アプリがバックグラウンドに移り、インストールを試みます。インストール時にアプリが終了するため、先に操作内容を保存してください。完了後はアプリを開き直してください。';

  @override
  String get foregroundUpdateLaterHint =>
      '「後で」を選ぶと、そのまま使えます。バックグラウンドで処理のない状態が 8 秒続くと、自動インストールを試みます。端末によっては確認操作が必要です。';

  @override
  String get foregroundUpdateBusy => '処理や再生が続いています。終了してから更新してください。';

  @override
  String get foregroundUpdateChanged =>
      'ダウンロードや処理の状態が変わりました。更新の状態をもう一度確認してください。';

  @override
  String get foregroundUpdateFailed =>
      '更新を開始できませんでした。しばらくしてから再試行するか、更新画面から手動でインストールしてください。';

  @override
  String get updateLater => '後で';

  @override
  String get exitAndUpdate => '終了して更新';

  @override
  String get featureSongSearch => '楽曲検索';

  @override
  String get featureSearchTheChinaAndInternationalLibraries => '中国版・海外版の楽曲を検索';

  @override
  String get featureVersionsAndLibraryAnalysis => 'バージョンと楽曲分析';

  @override
  String get featureVersionDetailsUpdateComparisonsAndChartConstants =>
      'バージョン情報・更新比較・譜面定数';

  @override
  String get featureImageRecognition => '画像認識';

  @override
  String get featureFindSongsByCoverArtAndRead => 'ジャケットから楽曲を検索・リザルトを読み取り';

  @override
  String get featureCollectibles => 'コレクション図鑑';

  @override
  String get featureBrowseIconsNameplatesAndOtherCollectibles =>
      'アイコン・ネームプレートなどを閲覧';

  @override
  String get featureSearchAndFilter => '検索と絞り込み';

  @override
  String get featureBrowseScoresAndFilterChartResults => '成績の閲覧と譜面の絞り込み';

  @override
  String get featureGrowthAndComparison => '成長と比較';

  @override
  String get featureReviewImprovementsAndCompareWithFriends =>
      '成長の記録とフレンドの成績を比較';

  @override
  String get featureBest50Overview => 'Best50 概要';

  @override
  String get featureCurrentPerformanceAndFittedPotential => '現在の実力と推定ポテンシャル';

  @override
  String get featurePersonalizedAnalysis => 'カスタム分析';

  @override
  String get featureFilterBest50ByTagsAndConditions => 'タグや条件で Best50 を絞り込み';

  @override
  String get featureGoalsAndScoreCards => '目標と成績画像';

  @override
  String get featureSimulateIdealScoresAndCreateCustomScore =>
      '理想の成績をシミュレーション・成績画像を作成';

  @override
  String get featureRatingRankings => 'Rating ランキング';

  @override
  String get featureOfficialAndFittedRatingRankings =>
      '公式 Rating と推定 Rating のランキング';

  @override
  String get featureAchievementRankings => '達成率ランキング';

  @override
  String get featureCompareAveragePerformanceAcrossAllScores => '全成績の平均を比較';

  @override
  String get featureSpecialRankings => '特殊ランキング';

  @override
  String get featureExplorePlayerStatisticsFromDifferentAngles =>
      'さまざまな視点からプレイヤーデータを表示';

  @override
  String get featureProgressAndChallenges => '進捗とチャレンジ';

  @override
  String get featureVersionTitlesRanksAndKALEIDXSCOPE =>
      'バージョン称号・段位・KALEIDXSCOPE';

  @override
  String get featureCalculators => '計算ツール';

  @override
  String get featureRatingAchievementAndJudgementAnalysis => 'Rating・達成率・判定の逆算';

  @override
  String get featureRandomPicks => 'ランダム選曲';

  @override
  String get featureDecideWhatToPlayToday => '今日遊ぶ曲を決めよう';

  @override
  String get featurePracticeRecommendations => '練習のおすすめ';

  @override
  String get featureChooseChartsByGainTagsGoalsOr => '伸び幅・タグ・目標・定数から譜面を選択';

  @override
  String get featureFavoritesAndPlayQueue => 'お気に入りとプレイ予定';

  @override
  String get featureOrganizeChartsForYourNextArcadeVisit => '次のプレイに向けて譜面を整理';

  @override
  String get featureArcadeMaps => 'ゲームセンターマップ';

  @override
  String get featureFindRhythmGameArcadesInChinaAnd => '中国・世界の音楽ゲーム設置店を検索';

  @override
  String get featureSoloGameSettings => 'ソロゲーム設定';

  @override
  String get featureManageSharedRulesAndModePreferences => '共通ルールとモード別設定を管理';

  @override
  String get featureTextClues => '文字のヒント';

  @override
  String get featureGuessSongsFromMemoryAliasesAndLetters => '記憶・別名・文字から曲を当てる';

  @override
  String get featureCoverArtChallenges => 'ジャケット当て';

  @override
  String get featureTryCroppedPixelatedBlurredFlashAndPuzzle =>
      '部分・ピクセル・ぼかし・瞬間表示・パズル';

  @override
  String get featureAudioChallenges => '音声当て';

  @override
  String get featureIdentifyNormalReversedOrPitchShiftedClips =>
      '通常・逆再生・変速音声から曲を当てる';

  @override
  String get featureChartChallenges => '譜面当て';

  @override
  String get featureGuessSongsFromSilentChartClips => '無音の譜面映像から曲を当てる';

  @override
  String get featureMultiplayer => 'マルチプレイ';

  @override
  String get featureChallengeTheSongLibraryWithFriends => 'フレンドと一緒に楽曲クイズに挑戦';

  @override
  String get featureMusicAndChartPlayback => '音楽と譜面の再生';

  @override
  String get featureListenToMaimaiSongsAndPlayCustom =>
      'maimai の楽曲を聴く・カスタム譜面を再生';

  @override
  String get featureAccountsAndAuthorization => 'アカウントと認証';

  @override
  String get featureManageAccountsAndDataSourceSignIns =>
      'アカウントとデータソースのログイン状態を管理';

  @override
  String get featureSinglePlatformSync => '個別同期';

  @override
  String get featureSyncScoresToEachScoreTracker => '各スコアサービスに成績を同期';

  @override
  String get featureBatchAndScheduledSync => '一括同期と定期同期';

  @override
  String get featureSyncToMultiplePlatformsOrAutomatically => '複数サービスへの同期と自動同期';

  @override
  String get featureRefreshData => 'データ更新';

  @override
  String get featureUpdateCachedScoresAndCabinetPlayCounts =>
      '成績キャッシュと筐体プレイ回数を更新';

  @override
  String get featureLocalData => 'ローカルデータ';

  @override
  String get featureBackUpDataAndManageLocalCaches => 'データのバックアップとキャッシュ管理';

  @override
  String get featureAppPreferences => 'アプリ設定';

  @override
  String get featureThemeInteractionsAndLoadingQuotes => 'テーマ・操作・読み込み時のメッセージ';

  @override
  String get featureDiagnostics => '診断';

  @override
  String get featureCheckServicesAndExportLogs => 'サービス状態の確認とログの書き出し';

  @override
  String get featureCommunityActivity => 'コミュニティ';

  @override
  String get featureBrowseRecentCommentsAndRatings => '最近のコメントと評価を閲覧';

  @override
  String get featureVersionAndProject => 'バージョンとプロジェクト';

  @override
  String get featureUpdatesProjectInformationAndLinks => '更新情報・プロジェクト紹介・関連リンク';

  @override
  String get featureFeedbackAndSupport => 'フィードバックとサポート';

  @override
  String get featureReportIssuesShareIdeasAndSupportDevelopment =>
      '不具合報告・ご意見・開発支援';

  @override
  String get featureSongLookup => '楽曲検索';

  @override
  String get featureSearchByTitleAliasCharterOrTag => '曲名・別名・譜面制作者・タグで検索';

  @override
  String get featureInternationalSongLookup => '海外版楽曲検索';

  @override
  String get featureSearchAndFilterTheInternationalLibrary => '海外版の楽曲を検索・絞り込み';

  @override
  String get featureChinaUpdateComparison => '中国版の更新比較';

  @override
  String get featureFindSongsReleasedInJapanButNot => '日本版に登場し中国版には未収録の曲を表示';

  @override
  String get featureUpdateCalendar => '更新カレンダー';

  @override
  String get featureBrowseChinaChartUpdatesByDate => '中国版の譜面更新を日付で表示';

  @override
  String get featureVersionComparison => 'バージョン比較';

  @override
  String get featureBrowsePlayableSongsByVersion => 'バージョン別に楽曲を表示';

  @override
  String get featureChartConstantDistribution => '譜面定数の分布';

  @override
  String get featureViewTheDistributionOfChartConstants => '譜面定数の分布を表示';

  @override
  String get featureCoverRecognition => 'ジャケット認識';

  @override
  String get featureFindSongsUsingYourCameraOrAn => 'カメラや画像から楽曲を検索';

  @override
  String get featureResultScreenRecognition => 'リザルト認識';

  @override
  String get featurePhotographAResultScreenToReadScores =>
      '筐体のリザルトを撮影して成績を読み取り';

  @override
  String get featureCollectibleLookup => 'コレクション検索';

  @override
  String get featureViewIconsNameplatesAndOtherCollectibles =>
      'アイコン・ネームプレートなどを表示';

  @override
  String get featureScoreLookup => '成績検索';

  @override
  String get featureBrowseAndFilterAllPlayRecords => '全プレイ記録の閲覧と絞り込み';

  @override
  String get featureCustomScoreLookup => 'カスタム成績検索';

  @override
  String get featureViewScoresByLevelOrCharter => 'レベルや譜面制作者で成績を表示';

  @override
  String get featureScoreImprovementHistory => '成績の成長履歴';

  @override
  String get featureReviewDailyChangesToYourBestScores => 'ベスト成績の変化と成長を日別に確認';

  @override
  String get featureRatingHistory => 'Rating 履歴';

  @override
  String get featureTrackRatingOverTime => 'Rating の推移を確認';

  @override
  String get featureFriendComparison => 'フレンド比較';

  @override
  String get featureCompareYourScoresWithAFriend => 'フレンドとの成績の違いを確認';

  @override
  String get featureViewYourCurrentBest35AndBest15 => '現在の Best35 と Best15 を表示';

  @override
  String get featureFittedBest50 => '推定 Best50';

  @override
  String get featureAnalyzeYourPotentialRatingCeiling => '潜在的な Rating 上限を分析';

  @override
  String get featureCustomBest50Analysis => 'カスタム Best50 分析';

  @override
  String get featureFilterBest50ByTag => 'タグで Best50 を絞り込み';

  @override
  String get featureCustomFittedBest50 => 'カスタム推定 Best50';

  @override
  String get featureViewFittedRatingPotentialByTag => 'タグ別に推定 Rating 上限を表示';

  @override
  String get featureIdealBest50 => '理想の Best50';

  @override
  String get featureSimulateBest50WithEveryScoreRaisedOne =>
      '全成績が1ランク上がった Best50 を試算';

  @override
  String get featureCreateBest50 => 'Best50 作成';

  @override
  String get featureFillIn50ScoreCardsManually => '50枚の成績カードを手動入力';

  @override
  String get featureRatingLeaderboard => 'Rating ランキング';

  @override
  String get featureViewPlayerRatingRankings => 'プレイヤーの Rating 順位を表示';

  @override
  String get featureTotalFittedRatingLeaderboard => '推定総 Rating ランキング';

  @override
  String get featureCompareFittedTotalRatingWithOfficialBest50 =>
      '推定総 Rating と公式 Best50 の差を表示';

  @override
  String get featureAverageAchievementLeaderboard => '平均達成率ランキング';

  @override
  String get featureRankByAverageAchievementAcrossAllScores =>
      '全成績の平均達成率で順位を表示';

  @override
  String get featureAverageDXScoreRateLeaderboard => '平均 DX スコア達成率ランキング';

  @override
  String get featureRankByAverageDXScoreRateAcross => '全成績の平均 DX スコア達成率で順位を表示';

  @override
  String get featureSpecialLeaderboards => '特殊ランキング';

  @override
  String get featureDiscoverInterestingPlayerStatistics => 'プレイヤーの面白いデータを発見';

  @override
  String get featureVersionTitleProgress => 'バージョン称号の進捗';

  @override
  String get featureViewVersionsAndTargetTitles => '各バージョンと目標称号を表示';

  @override
  String get featureRankTable => '段位表';

  @override
  String get featureChallengeYourNextRank => '次の段位に挑戦';

  @override
  String get featureExploreAUniqueMaimaiMode => 'maimai の特別なモードを楽しもう';

  @override
  String get featureSongRatingCalculator => '単曲 Rating 計算';

  @override
  String get featureCalculateASongRatingFromAchievement => '達成率から単曲 Rating を計算';

  @override
  String get featureAchievementCalculator => '達成率計算';

  @override
  String get featureCalculateAchievementFromJudgements => '判定内訳から達成率を計算';

  @override
  String get featureReverseAchievementCalculator => '達成率の逆算';

  @override
  String get featureInferBREAKDetailsFromJudgements => '判定内訳から BREAK の詳細を逆算';

  @override
  String get featureDailyRecommendations => '今日のおすすめ';

  @override
  String get featureLetRecommendationsPickYourNextSong => '今日の選曲をおすすめにおまかせ';

  @override
  String get featureRandomSongs => 'ランダム楽曲';

  @override
  String get featureDrawACustomNumberOfRandomSongs => '指定した数の楽曲をランダムに抽選';

  @override
  String get hubAmwcSupport => 'AMWCのアルゴリズム';

  @override
  String get hubSyncSummary => '成績と楽曲・タグを更新し、Best50 を再計算';

  @override
  String get wheelSettings => 'ルーレット設定';

  @override
  String get wheelName => '選択肢名';

  @override
  String get wheelAdd => '選択肢を追加';

  @override
  String get wheelEqual => '均等に配分';

  @override
  String get wheelSum => '確率の合計';

  @override
  String get wheelInvalid => '異なる名前を入力し、各確率を 0 より大きく、合計を 100% にしてください。';

  @override
  String get wheelHint => '右上から選択肢と確率を編集できます。マス数は配置にのみ影響します。';

  @override
  String get wheelProbability => '確率';

  @override
  String get wheelDuration => '回転時間';

  @override
  String get featureArcadeRoulette => 'プレイルーレット';

  @override
  String get featureLetARouletteWheelChooseYourSession => '選択肢と確率を決めてルーレットを回す';

  @override
  String get featureRatingGainRecommendations => 'Rating アップのおすすめ';

  @override
  String get featureChooseChartsByNetB50GainAlgorithm =>
      'B50 の伸び幅で選曲 · AWMC アルゴリズム';

  @override
  String get featureTagRecommendations => 'タグからおすすめ';

  @override
  String get featureFindSongsBasedOnTagsFromYour => 'プレイ済み譜面のタグから楽曲をおすすめ';

  @override
  String get featureTargetRatingRecommendations => '目標 Rating からおすすめ';

  @override
  String get featureFindChartsThatCanRaiseYourRating => 'Rating アップに適した譜面を検索';

  @override
  String get featureConstantRangeRecommendations => '定数範囲からおすすめ';

  @override
  String get featureChooseChartsWithinAConstantRange => '定数の範囲で譜面を選択';

  @override
  String get featureFavoriteFolders => 'お気に入りフォルダー';

  @override
  String get featureManageYourFavoriteCharts => 'お気に入りの譜面を管理';

  @override
  String get featurePlayNext => '次に遊ぶ曲';

  @override
  String get featureQueueSongsForYourNextArcadeVisit => '次の曲を選ぶ';

  @override
  String get featureChinaRhythmGameMap => '中国の音楽ゲームマップ';

  @override
  String get featureFindArcadesWithTheGamesYouWant => '遊びたいゲームの設置店を検索';

  @override
  String get featureWorldwideArcadeMap => '世界のゲームセンターマップ';

  @override
  String get featureBrowseArcadesWorldwideOnNearCade =>
      'NearCade で世界のゲームセンターを検索';

  @override
  String get featureSoloSongGameSettings => 'ソロ曲当て設定';

  @override
  String get featureManageSharedAndModeSpecificRules => '共通ルールとモード別の設定を管理';

  @override
  String get featureNoClueSongQuiz => 'ヒントなし曲当て';

  @override
  String get featureChallengeTheSongLibraryFromMemory => '記憶だけで楽曲クイズに挑戦';

  @override
  String get featureAliasSongQuiz => '別名で曲当て';

  @override
  String get featureTestYourKnowledgeOfSongAliases => '楽曲の別名で知識を試そう';

  @override
  String get featureMaimaiLetterReveal => 'maimai 文字開け';

  @override
  String get featureGuessSongsFromRevealedLetters => '表示された文字から曲を当てる';

  @override
  String get featureCroppedCoverQuiz => '部分ジャケット当て';

  @override
  String get featureGuessTheSongFromASmallPart => 'ジャケットの一部分から曲を当てる';

  @override
  String get featureBlurredCoverQuiz => 'ぼかしジャケット当て';

  @override
  String get featureGuessSongsFromBlurredCoverArt => 'ぼかされたジャケットから曲を当てる';

  @override
  String get featurePixelCoverQuiz => 'ピクセルジャケット当て';

  @override
  String get featureGuessSongsFromPixelatedColorsAndShapes =>
      'ピクセル化された色や輪郭から曲を当てる';

  @override
  String get featureFlashCoverQuiz => '瞬間ジャケット当て';

  @override
  String get featureRememberABrieflyFlashedCover => '一瞬だけ表示されたジャケットから曲を当てる';

  @override
  String get featureCoverPuzzleQuiz => 'ジャケットパズル当て';

  @override
  String get featureWatchCoverPiecesAppearOverTime => '時間とともに現れるジャケットのピース';

  @override
  String get featureAudioClipQuiz => '音声クリップ当て';

  @override
  String get featureGuessSongsFromShortAudioClips => '短い音声から曲を当てる';

  @override
  String get featureReversedAudioQuiz => '逆再生曲当て';

  @override
  String get featureGuessSongsFromReversedClips => '逆再生の音声から曲を当てる';

  @override
  String get featureSpeedAndPitchQuiz => '変速・変調曲当て';

  @override
  String get featureGuessSongsFromSpeedAndPitchChanges => '速度と音程が変わった音声から曲を当てる';

  @override
  String get featureChartClipQuiz => '譜面クリップ当て';

  @override
  String get featureGuessSongsFromSilentChartAnimations =>
      '無音の譜面アニメーションから曲を当てる';

  @override
  String get featureMultiplayerSongQuiz => 'マルチ曲当て';

  @override
  String get featureGuessMaimaiSongsWithFriends => 'フレンドと maimai の曲当てに挑戦';

  @override
  String get featureMusicPlayer => 'ミュージックプレイヤー';

  @override
  String get featurePlayMaimaiMusicInTheBackgroundWith =>
      '通知の再生操作で maimai 楽曲をバックグラウンド再生';

  @override
  String get featureCustomChartPlayback => 'カスタム譜面再生';

  @override
  String get featurePlayLocalCustomCharts => 'ローカルのカスタム譜面を再生';

  @override
  String get featureAccountManagement => '成績取り込み認証情報';

  @override
  String get featureViewYourLinkedDivingFishAccount =>
      '水魚・落雪・AWMC NET の成績取り込み Token を管理';

  @override
  String get featureAccountSetupGuide => 'アカウント登録ガイド';

  @override
  String get featureSetUpDivingFishLXNSAndAWMC => '水魚・落雪・AWMC NET の登録ガイド';

  @override
  String get featureSignInToMaimaiScoreHub => 'maimai Score Hub にログイン';

  @override
  String get featureSignInForOCRAndScoreHub =>
      'OCR と Score Hub 用にログイン・成績同期は行いません';

  @override
  String get featureSignOutOfDivingFish => '水魚からログアウト';

  @override
  String get featureClearYourDivingFishSignIn => '水魚のログイン状態を解除';

  @override
  String get featureSignInToDivingFish => '水魚にログイン';

  @override
  String get featureGetAnImportTokenToEnableScoreSync => '同期用の ImportToken を取得';

  @override
  String get featureSyncToDivingFish => '水魚に成績を同期';

  @override
  String get featureScanACodeToFetchAndSync => 'コードを読み取り最新の成績を取得・同期';

  @override
  String get featureSyncToLXNS => '落雪に成績を同期';

  @override
  String get featureSyncLocalScoresToLXNS => 'ローカルの成績を落雪に同期';

  @override
  String get featureSyncToAWMCNET => 'AWMC NET に成績を同期';

  @override
  String get featureImportScoresToAWMCNETUsingA =>
      '筐体の QR コードで AWMC NET に成績を取り込み';

  @override
  String get featureSyncToMultiplePlatforms => '複数サービスに同期';

  @override
  String get featureSendTheSameScoresToMultipleTrackers => '同じ成績を複数のスコアサービスに同期';

  @override
  String get autoSyncKeepaliveAction => '手動で延長';

  @override
  String get autoSyncKeepaliveDeadline => '延長期限（中国標準時）';

  @override
  String get autoSyncKeepaliveSuccess => '7 日間延長しました';

  @override
  String get autoSyncKeepaliveExpired => '自動同期の期限が切れました。もう一度有効にしてください。';

  @override
  String get autoSyncKeepaliveDisabled => '現在、サーバー側で手動延長が無効になっています。';

  @override
  String get autoSyncKeepalivePolicy => '手動延長が完了すると、期限がその時点から 7 日後に更新されます。';

  @override
  String get featureAutoSync => '自動同期';

  @override
  String get featureQuickSyncDailyAt0000And => '毎日中国時間の0時と12時に自動クイック同期';

  @override
  String get featureRefreshCachedData => '成績取得とデータ更新';

  @override
  String get featureFetchAndInitializeAllLocalCachesAgain =>
      '選んだアカウントの成績を取得して Best50 を再計算し、楽曲・定数・タグも更新';

  @override
  String get featureAdvancedRefresh => '成績取得とデータ更新（詳細）';

  @override
  String get featureChooseCachesToRefreshAndTestAPI =>
      'データの種類ごとに強制再取得を選び、各 API の接続を確認';

  @override
  String get featureRefreshCabinetPlayCount => '楽曲プレイ回数を同期';

  @override
  String get featureReadOnlyTheCurrentAccountPlayCount =>
      '成績を同期せず現在のアカウントの PC 数を取得';

  @override
  String get featureDataBackup => 'データバックアップ';

  @override
  String get featureImportOrExportLocalData => 'ローカルデータの取り込み・書き出し';

  @override
  String get featureCacheManagement => 'キャッシュ管理';

  @override
  String get featureViewAndClearAudioPVAndMaidata =>
      '音源・PV・maidata のキャッシュを確認・削除';

  @override
  String get featureSystemSettings => 'システム設定';

  @override
  String get featureAdjustThemeBackgroundInteractionsAndSync =>
      'テーマ・背景・操作・同期を設定';

  @override
  String get featureLoadingQuotes => '読み込みメッセージ';

  @override
  String get featureChooseQuotesShownWhileLoading => '読み込み中に表示するメッセージを選択';

  @override
  String get featureServerStatus => 'サーバー状態';

  @override
  String get featureViewMaimaiServiceStatus => 'maimai のサービス状態を確認';

  @override
  String get featureExportLogs => 'ログを書き出す';

  @override
  String get featureExportRecentLogsForTroubleshooting => '最近の実行ログを書き出して問題を調査';

  @override
  String get featureRecentComments => '最近のコメント';

  @override
  String get featureViewRecentCommunityComments => 'コミュニティの最新コメントを表示';

  @override
  String get featureRecentRatings => '最近の評価';

  @override
  String get featureViewRecentCommunityRatings => 'コミュニティの最新評価を表示';

  @override
  String get featureCheckForUpdates => '更新を確認';

  @override
  String get featureCheckForANewerAppVersion => 'アプリの新しいバージョンを確認';

  @override
  String get featureAppStoreUpdateSubtitle => 'App Store でアプリのアップデートを管理';

  @override
  String get featureAboutTheApp => 'アプリについて';

  @override
  String get featureViewProjectAndVersionInformation => 'プロジェクトとバージョンの情報を表示';

  @override
  String get featureOfficialWebsite => '公式サイト';

  @override
  String get featureVisitTheProjectAtChiffonmaiCloud =>
      'chiffonmai.cloud でプロジェクトを表示';

  @override
  String get featureRelatedProjects => '関連プロジェクト';

  @override
  String get featureDiscoverCommunityProjects => '同じ趣味のプロジェクトを発見';

  @override
  String get featureReportAnIssue => 'フィードバックセンター';

  @override
  String get featureReportProblemsYouEncounter => '利用中に発生した問題を報告';

  @override
  String get featureJoinTheQQGroup => 'QQ グループに参加';

  @override
  String get featureOpenTheOfficialCommunityGroup => '公式交流グループを開く';

  @override
  String get featureSurvey => 'アンケート';

  @override
  String get featureHelpImproveChiffonMai => 'ChiffonMai の改善にご協力ください';

  @override
  String get featureSupportDevelopment => '開発を支援';

  @override
  String get featureSupportContinuedProjectUpdates => 'プロジェクトの継続的な更新を支援';

  @override
  String get featureLibrary => '楽曲';

  @override
  String get featureSearchSongsBrowseInformationAndRecognizeImages =>
      '楽曲検索・情報閲覧・画像認識';

  @override
  String get featureSiteWideTotalFittedRatingRanking => 'サイト内の推定総 Rating ランキング';

  @override
  String get featureRankAllScoresByAverageDXScore => '全成績の平均 DX スコア達成率で順位を表示';

  @override
  String get featureScores => '成績';

  @override
  String get featureBrowseScoresImprovementsRankingsAndProgress =>
      '成績・成長・ランキング・進捗を確認';

  @override
  String get featureAllFeatures => 'すべての機能';

  @override
  String get featureStarAFeatureToAddItTo => '星を押すとホームのお気に入りに追加';

  @override
  String get featureChallengeYourMelodyMemoryWithReversedClips =>
      '逆再生の音声でメロディーの記憶に挑戦';

  @override
  String get featureChangeBothSpeedAndPitchForA => '速度と音程を変えて曲当てに挑戦';

  @override
  String get featureSyncScoresOnADailySchedule => '毎日決まった時間に成績を同期';

  @override
  String get featureMe => 'マイページ';

  @override
  String get featureAccountsSyncBackupAndAppPreferences =>
      'アカウント・同期・バックアップ・アプリ設定';

  @override
  String get featureSharedRulesAndSettingsForEachMode => '共通ルールとモードごとの設定';

  @override
  String get featureHome => 'ホーム';

  @override
  String get featurePlay => 'プレイ';

  @override
  String get featureArcade => 'アーケード';

  @override
  String get featureCasual => 'カジュアル';

  @override
  String get featureChooseSongsPlanPracticeAndFindArcades => '選曲・練習計画・設置店検索';

  @override
  String get featureSongQuizzesMusicAndCustomCharts => '曲当て・音楽・カスタム譜面';

  @override
  String get featureSystem => 'システム';

  @override
  String get featureBuildingCoverIndex => 'ジャケット索引を作成中…';

  @override
  String get featureAnotherTaskIsRunningPleaseWait => '別の処理が実行中です。お待ちください';

  @override
  String get featureLeaderboards => 'ランキング';

  @override
  String get featureTotalFittedRating => '推定総 Rating';

  @override
  String get featureAverageAchievement => '平均達成率';

  @override
  String get featureAverageDXScoreRate => '平均 DX スコア達成率';

  @override
  String get featureSpecial => '特殊';

  @override
  String get featureCalculators2 => '計算ツール';

  @override
  String get featureFindScoresTitleConstantOrSongID => '成績検索：曲名・定数・楽曲 ID';

  @override
  String get featureRefreshDataToSeeYourBest35And =>
      'データ更新後に Best35 と Best15 を表示します';

  @override
  String get featureFitted => '推定';

  @override
  String get featureCustom => 'カスタム';

  @override
  String get featureCustomFitted => 'カスタム推定';

  @override
  String get featureIdeal => '理想';

  @override
  String get featureCreate => '作成';

  @override
  String get featureScoreImprovements => '成績の成長';

  @override
  String get featureRecordsBeginAfterSyncing => '同期後に記録を開始';

  @override
  String get featureDailyHistory => '日別の履歴';

  @override
  String get featureThemeAndNavigationSettings => 'テーマとナビゲーション設定';

  @override
  String get featureSyncDataInMe => 'マイページでデータを同期';

  @override
  String get featureNoMatchingFeatures => '一致する機能がありません';

  @override
  String get featureNoFeaturesFound => '該当する機能がありません';

  @override
  String get featureFavorites => 'お気に入り';

  @override
  String get featureDragToReorderTapOrDragTo =>
      'ドラッグで並べ替え。×を押すか削除エリアに移動すると解除できます';

  @override
  String get featureStarFeaturesInAnyCategoryToShow =>
      '各カテゴリの ⭐ を押すと、ここに機能を追加できます';

  @override
  String get featureFinishEditingFavorites => 'お気に入りの編集を終了';

  @override
  String get featureEditFavorites => 'お気に入りを編集';

  @override
  String get featureDone => '完了';

  @override
  String get featureEdit => '編集';

  @override
  String get featureReleaseToRemove => '離して解除';

  @override
  String get featureDragHereToRemove => 'ここにドラッグして解除';

  @override
  String get featureRemoveFavorite => 'お気に入りを解除';

  @override
  String get featureFavoriteFeature => 'お気に入りに追加';

  @override
  String get featureSearchFeaturesOrKeywords => '機能名やキーワードで検索';

  @override
  String get featureSearchSongTitlesAliasesOrIDs => '曲名・別名・楽曲 ID を検索…';

  @override
  String get featureSearchFeaturesOrSongs => '機能や楽曲を検索';

  @override
  String get featureSearch => '検索…';

  @override
  String get featureClear => 'クリア';

  @override
  String get featureSearch2 => '検索';

  @override
  String get featureCloseSearch => '検索を閉じる';

  @override
  String get featureClearInput => '入力をクリア';

  @override
  String get featureClearSearch => '検索をクリア';

  @override
  String get featureSearchHistory => '検索履歴';

  @override
  String get featureLoadingSearchHistory => '検索履歴を読み込み中…';

  @override
  String get featureNoSearchHistory => '検索履歴はありません';

  @override
  String get featureDeleteThisSearchEntry => 'この検索履歴を削除';

  @override
  String get featureCouldNotUpdateSearchHistoryTryAgain =>
      '検索履歴を更新できませんでした。再試行してください';

  @override
  String get featureSearchSongTitlesOnly => '曲名のみで検索';

  @override
  String get featureTitleBPMCharterArtistAliasID =>
      '曲名・BPM・譜面制作者・アーティスト・別名・ID…';

  @override
  String get featureTitleAliasIDArtistCharterBPM => '曲名・別名・ID・アーティスト・譜面制作者・BPM';

  @override
  String get featureEnterAKeywordToFindSongs => 'キーワードを入力して楽曲を検索';

  @override
  String get featureNoMatchingSongs => '一致する楽曲がありません';

  @override
  String get featureSongs => '楽曲';

  @override
  String get featureThemeSettings => 'テーマ設定';

  @override
  String get featureMoreSettings => 'その他の設定';

  @override
  String get featureCancel => 'キャンセル';

  @override
  String get featureOK => '確認';

  @override
  String get featureClose => '閉じる';

  @override
  String get featureGotIt => 'わかりました';

  @override
  String get featureNotice => 'お知らせ';

  @override
  String get featureOperationFailed => '操作に失敗しました';

  @override
  String get featureUnknownError => '不明なエラー';

  @override
  String get featureDialog => 'ダイアログ';

  @override
  String get featureNoDetailsAvailable => '詳細はありません';

  @override
  String get featureUnknown => '不明';

  @override
  String get featureOff => '無効';

  @override
  String get featureWaitingForUpstream => '同期サービス待ち';

  @override
  String get featureSyncing => '同期中';

  @override
  String get featureOn => '有効';

  @override
  String get featureLastRunIncomplete => '前回は未完了';

  @override
  String get featureUpToDate => '最新です';

  @override
  String get featureLoading => '読み込み中…';

  @override
  String get featureCheckingSyncStatus => '同期状態を確認中';

  @override
  String get featureStatusUnknown => '状態不明';

  @override
  String get featureTemporarilyUnavailable => '現在取得できません';

  @override
  String get featureTapToSetUp => 'タップして設定';

  @override
  String get featureUnavailableRetryingShortly => '取得できません。後で自動的に再試行します';

  @override
  String get featureCheckingServerStatus => 'サーバー状態を確認中';

  @override
  String get featureSyncing2 => '同期中…';

  @override
  String get featureReadingCabinetScores => '筐体の成績を読み込み中…';

  @override
  String get featureCheckingForUpdates => '更新を確認中…';

  @override
  String get featureCouldNotCheckForUpdates => '更新を確認できませんでした';

  @override
  String get featureCheckYourConnectionAndTryAgain => '通信状態を確認して再試行してください';

  @override
  String get featureCopyDownloadLink => 'ダウンロードリンクをコピー';

  @override
  String get featureDownloadLinkCopied => 'ダウンロードリンクをコピーしました';

  @override
  String get featureUpdateAvailable => '新しいバージョンがあります';

  @override
  String get featureNewVersion => '新しいバージョン';

  @override
  String get featureSignedInForOCRAndMaimaiScore =>
      'OCR と maimai Score Hub にログイン済み';

  @override
  String get featureSignedInOCRAndMaimaiScoreHub =>
      'ログインしました。OCR と maimai Score Hub を利用できます';

  @override
  String get featureRainbow => '虹';

  @override
  String get featurePlatinum => '白金';

  @override
  String get featureGold => '金';

  @override
  String get featureSilver => '銀';

  @override
  String get featureBronze => '銅';

  @override
  String get featurePurple => '紫';

  @override
  String get featureRed => '赤';

  @override
  String get featureOrange => '橙';

  @override
  String get featureGreen => '緑';

  @override
  String get featureBlue => '青';

  @override
  String get featureWhite => '白';

  @override
  String homeWelcome(String name) {
    return 'おかえりなさい、$name';
  }

  @override
  String homeSwitchSource(String source) {
    return 'データソースを切り替え、現在は $source';
  }

  @override
  String homeTotalRatingAction(String rating) {
    return '総 Rating $rating。スコアとデータを更新';
  }

  @override
  String homeFeatureCount(int count) {
    return '機能（$count）';
  }

  @override
  String homeAllFeatureCount(int count) {
    return 'すべての機能（$count）';
  }

  @override
  String homeResultCount(int count) {
    return '検索結果（$count）';
  }

  @override
  String homeSongCount(int count) {
    return '楽曲（$count）';
  }

  @override
  String homeSongCountLimited(int count, int limit) {
    return '楽曲（$count、最初の$limit曲を表示）';
  }

  @override
  String homeRemoveFavorite(String name) {
    return 'お気に入りを解除：$name';
  }

  @override
  String hubRatingRecords(int rating, int count) {
    return '最新 $rating · $count件の記録';
  }

  @override
  String hubFeaturesCount(int count) {
    return '$count個の機能';
  }

  @override
  String hubCoverIndexFailed(String error) {
    return 'ジャケット索引を作成できませんでした：$error';
  }

  @override
  String hubOpenFailed(String error) {
    return '開けませんでした：$error';
  }

  @override
  String hubLinkUnavailable(String name) {
    return 'リンクを開けませんでした：$name';
  }

  @override
  String hubJoinGroup(String number) {
    return '公式 QQ グループを開く（$number）';
  }

  @override
  String hubUpdateReleased(String version) {
    return '$version が公開されました。更新内容を表示';
  }

  @override
  String homeSyncSubmitted(int count) {
    return '$count件を送信';
  }

  @override
  String homeSyncIncomplete(int count) {
    return '$count件が未完了';
  }

  @override
  String homeSyncSources(int count) {
    return '$count個のデータソース';
  }

  @override
  String homeSyncSourcesWaiting(int count) {
    return '$count個のソース · 実行待ち';
  }

  @override
  String homeSyncUpload(int completed, int total) {
    return '$completed/$total件をアップロード';
  }

  @override
  String homeSyncReadPage(int page) {
    return '筐体成績を読み込み · $pageページ';
  }

  @override
  String homeServerHealthy(int healthy, int total) {
    return '$healthy/$total 正常';
  }

  @override
  String homeTodayAt(String time) {
    return '今日 $time';
  }

  @override
  String get homeInitWorking => 'アプリデータを初期化中です。お待ちください…';

  @override
  String homeInitFinished(String duration) {
    return 'データを初期化しました。所要時間 $duration';
  }

  @override
  String homeInitFailed(String error) {
    return '初期化に失敗しました：$error\n通信状態を確認してアプリを再起動してください';
  }

  @override
  String get featureHubSignedIn => 'OCR にログイン済み。タップして再ログイン';

  @override
  String get featureFish => '水魚';

  @override
  String get featureLxns => '落雪';

  @override
  String get featureServerNormal => 'サービス正常';

  @override
  String get featureServerAbnormal => 'サービスに異常';

  @override
  String get featureTapCommunityAppearance => 'タップしてコミュニティの装飾を選択';

  @override
  String get featureManageAccountBelow => '下でアカウントデータを管理できます';

  @override
  String get featureCollapseProfile => 'プロフィールを簡易表示';

  @override
  String get featureExpandProfile => 'プロフィールを詳細表示';

  @override
  String get featureSynced => '同期済み';

  @override
  String get featureSyncFailed => '同期失敗';

  @override
  String get featurePendingSync => '同期待ち';

  @override
  String get featureLocalOnly => 'この端末のみ';

  @override
  String get featureLoadingGrowth => '成長記録を読み込み中…';

  @override
  String get featureGrowthRules => '成長ルール';

  @override
  String get featureSyncProgress => '同期中です。お待ちください…';

  @override
  String get featurePreparing => '準備中…';

  @override
  String homeStreak(int days) {
    return '連続チェックイン $days日';
  }

  @override
  String homeTrophyId(String id) {
    return '称号 #$id';
  }

  @override
  String get xpCenter => '成長センター';

  @override
  String get xpToday => '今日の経験値';

  @override
  String get xpHistory => '直近の40件';

  @override
  String get xpPost => '本日初のコメント';

  @override
  String get xpRate => '本日初の譜面評価';

  @override
  String get xpCheckin => '毎日のチェックイン';

  @override
  String get xpSync => '初回の成績更新';

  @override
  String get xpBest => '譜面の自己記録更新';

  @override
  String get xpRating => 'Rating 上昇';

  @override
  String get xpQuiz => 'ソロ正解';

  @override
  String get xpMulti => 'マルチ完走';

  @override
  String get xpBug => '不具合解決';

  @override
  String get xpFeature => '要望実現';

  @override
  String get xpFailed => '経験値を確認できません。通信とログイン状態を確認し、成長センターを開き直してください。';

  @override
  String xpReceived(String points) {
    return '追加で $points EXP を獲得';
  }

  @override
  String get xpSubmit => 'ログイン後の初回回答';

  @override
  String get xpWeek => '週間チャレンジ';

  @override
  String get xpDays => '確認済みチェックイン数';

  @override
  String get xpChallenge => 'オンライン練習（経験値なし）';

  @override
  String get xpLeft => '本日の残り問題数';

  @override
  String get xpArtist => 'このアーティストの曲は？';

  @override
  String get xpGenre => 'このジャンルの曲は？';

  @override
  String get xpBpm => 'この BPM の曲は？';

  @override
  String get xpCorrect => '正解';

  @override
  String get xpMiss => '正解';

  @override
  String get xpWait => '少し待ってお試しください。制限時間は90秒です。';

  @override
  String get xpSurvey => '公式アンケート';

  @override
  String get xpAttendance => 'チェックイン記念';

  @override
  String get xpExplore => '新規プレイ譜面';

  @override
  String get xpJump => 'Rating 50 上昇';

  @override
  String get xpPlan => '次に遊ぶ譜面の更新';

  @override
  String get xpGoal => '次に遊ぶ目標達成';

  @override
  String get xpLongGoal => '長期目標';

  @override
  String get xpLibrary => '譜面数記念';

  @override
  String get xpBand => '同一定数で全 SSS';

  @override
  String get xpStreak => '曲当て連勝';

  @override
  String get xpVariety => '全ヒント種別正解';

  @override
  String get xpWin => 'マルチ単独優勝';

  @override
  String get xpGroup => '4人完走';

  @override
  String get xpReview => '初回有効評価';

  @override
  String get xpComment => '選出コメント';

  @override
  String get xpEvent => '公式イベント';

  @override
  String get xpGrant => '特別貢献';

  @override
  String get xpPlate => 'プレート達成';

  @override
  String get xpCollection => 'コレクション達成';

  @override
  String get xpCorrection => '情報修正';

  @override
  String get xpBonus => '週間ボーナス';

  @override
  String get xpRules =>
      '毎日自動チェックイン +50、自分の成績の初回更新 +20。各項目1日1回、追加の操作は不要です。\n\n累計7、30、60、100、180、365、730日でそれぞれ30、100、150、300、500、1000、2000 EXP を追加。連続日数が途切れても減額や累計リセットはありません。アカウント連携アンケートは回答端末で1件につき1回30～100 EXP。';

  @override
  String get xpTabHistory => '経験値履歴';

  @override
  String xpNeedToLevelUp(String points) {
    return '次のレベルまで $points EXP';
  }

  @override
  String xpTotalCheckinDays(String days) {
    return '累計チェックイン $days 日';
  }

  @override
  String xpNextMilestoneTitle(String days) {
    return '次のマイルストーン・累計 $days 日';
  }

  @override
  String xpNextMilestoneProgress(String current, String target, String reward) {
    return '$current/$target日・+$reward EXP';
  }

  @override
  String xpTodayEarned(String points) {
    return '今日 +$points EXP';
  }

  @override
  String get xpTodayEmpty => '今日の獲得経験値はまだありません';

  @override
  String get xpCollapseDetails => '閉じる';

  @override
  String get xpExpandDetails => '詳細';

  @override
  String get xpHistoryEmpty => '経験値履歴はまだありません。チェックインやスコア更新で記録されます。';

  @override
  String get xpHistorySubtitle => '直近40件の履歴（日別）';

  @override
  String get xpRulesTitle => '成長ルール';

  @override
  String get xpRulesSecDailyTitle => '毎日の獲得';

  @override
  String get xpRulesSecMilestoneTitle => '累計マイルストーン・アンケート';

  @override
  String get xpRulesSecResetTitle => 'リセットとレベルアップ';

  @override
  String get growthRulesBody =>
      '中国時間の午前0時にリセット。データソースのアカウントごとに記録します。ランキング参加、成績向上、ゲームは不要です。Lv.1 は100 EXP、以降は各レベルで20ずつ増えます。';

  @override
  String hubOpenRelatedProject(String name) {
    return '関連プロジェクトを開く：$name';
  }

  @override
  String hubBusyTask(String task) {
    return '$taskを実行中のため、この機能は利用できません';
  }

  @override
  String get flowEnterYourAWMCNETTokenFirst => '先に AWMC NET Token を入力してください';

  @override
  String get flowCouldNotSaveYourPersonalKeyTry =>
      'キーを保存できません。アカウントと空き容量を確認し、キー全体を貼り直します。報告には含めないでください。';

  @override
  String get flowCouldNotDisableAutoSyncYourKey =>
      '自動同期を停止できず、キーは残っています。状態を更新し、停止を確認してからキーを削除してください。';

  @override
  String get flowAWMCNETScoreImportToken => 'AWMC NET 成績取り込み Token';

  @override
  String get flowSet => '設定済み';

  @override
  String get flowNotSet => '未設定';

  @override
  String get flowVisit => 'アクセス：';

  @override
  String get flowToGenerateOrRotateYourTokenAt => '。ページ下部で Token を生成・更新できます。';

  @override
  String get flowPasteYourAWMCNETScoreImportToken =>
      'AWMC NET 成績取り込み Token を貼り付け…';

  @override
  String get flowClearToken => 'Token を削除';

  @override
  String flowSignOutFailedP0(String p0) {
    return 'ログアウト失敗：$p0';
  }

  @override
  String get flowSignedOutOfDivingFish => '水魚からログアウトしました';

  @override
  String get flowLinkDivingFishAccount => '水魚アカウントを連携';

  @override
  String get flowRequestAndOpenALoginQRCode =>
      '「舞萌・中二」公式 WeChat でログイン QR コードを発行して開き、読み取った文字列を下に貼り付けてください：';

  @override
  String get flowMaimaiDXCHUNITHMLoginQRSGWCMAID =>
      'maimai DX・CHUNITHM ログイン QR（SGWCMAID…）';

  @override
  String get flowJoinLeaderboards => 'ランキングに参加';

  @override
  String get flowRankingDivingFishMasked =>
      '水魚アカウントで「Web 以外の照会でスコアをマスクする」が有効になっているため、アプリが取得する水魚のスコアは正確ではなく、ランキングに参加できません。水魚スコアツールの Web サイトのプロフィールで無効にしてから再度お試しください。';

  @override
  String songScoreIllegalWarning(String p0) {
    return 'このスコアは異常です：$p0。ランキングにはアップロードされません。';
  }

  @override
  String songScoreIllegalAchievement(String p0) {
    return '達成率が上限 $p0% を超えています';
  }

  @override
  String songScoreIllegalDx(String p0) {
    return 'DX スコアが譜面の上限 $p0 を超えています';
  }

  @override
  String songScoreIllegalUnreleased(String p0) {
    return '譜面はまだ中国版で公開されていません（$p0）';
  }

  @override
  String flowDXScoreMAXOverP0(String p0) {
    return 'でらっくスコア（MAX +$p0）';
  }

  @override
  String get rankingUploadIncompleteTitle => 'ランキングへのアップロードが完了しませんでした';

  @override
  String get rankingUploadIncompleteLead =>
      'スコアは更新・保存されました。ランキングへのアップロードはすべて完了していません。';

  @override
  String rankingAwmcReauthorize(String qq) {
    return 'ランキングへの送信には AWMC フォーラムの認証が必要です。QQ $qq に紐づくフォーラムアカウントで再認証してください。アプリに戻り、同じアカウントを選んでデータを更新してください。再スキャンは不要です。';
  }

  @override
  String get rankingAwmcMismatch =>
      'フォーラムのアカウントが成績を更新したアカウントと異なります。元の連携は保持されています。ブラウザでアカウントを切り替えて再認証してください。';

  @override
  String get participationTitle => 'アカウントの利用制限';

  @override
  String get participationNormal => '現在のアカウントに利用制限はありません。';

  @override
  String get participationLogin => '現在のデータソースにログインしてから、もう一度お試しください。';

  @override
  String get participationUnknown => 'アカウントの状態を確認できません。しばらくしてから再度開いてください。';

  @override
  String get participationAppeal => '報告・再審査の申請';

  @override
  String get participationHelp => '再審査は設定の「アカウントの利用制限」から申請してください。';

  @override
  String get participationPrivacy =>
      'タイトル、本文、画像は公開されます。アカウントは開発者のみが閲覧できる連絡先に入力済みです。公開内容にアカウント、認証情報、QR コードを含めないでください。';

  @override
  String get participationFrozen =>
      '審査中のため、ランキングと公開プロフィールは非表示となり、順位の登録、経験値と報酬の付与は停止中です。同期、コメント、評価、マルチプレイは利用できます。';

  @override
  String get participationBlocked =>
      '管理者によりランキング参加、プロフィール公開、コメント、評価、着せ替え変更、経験値・報酬の獲得、マルチプレイ、自動同期、機能リクエストが制限されています。手動同期、スコア確認、閲覧、報告は利用できます。';

  @override
  String get participationDenied =>
      '公開機能への参加と自動同期が制限されています。手動でスコアを確認できます。再審査は設定の「アカウントの利用制限」から申請してください。';

  @override
  String get participationSince => '制限開始日時';

  @override
  String get participationUntil => '解除時期は管理者の審査で決まります。';

  @override
  String get rankingGuardFrozen =>
      'ランキングへのアップロード資格を一時停止し、手動で審査しています。審査中はランキング上のデータが非表示になります。';

  @override
  String get rankingGuardBlacklisted => 'このアカウントはランキングへの参加が禁止されています。';

  @override
  String get rankingGuardUpgradeRequired => '最新バージョンに更新してからランキングにアップロードしてください。';

  @override
  String rankingGuardRejected(String p0, String p1) {
    return '今回のランキングアップロードはすべて拒否されました：$p0。警告はあと $p1 回で、使い切るとアップロード資格が停止され手動審査になります。';
  }

  @override
  String get rankingGuardReasonRating => 'Rating が現在の理論値を超えています';

  @override
  String rankingGuardReasonUnknownSong(String p0) {
    return '楽曲リストに存在しない曲が含まれています（$p0）';
  }

  @override
  String rankingGuardReasonUnreleased(String p0) {
    return 'まだ配信されていない曲が含まれています（$p0）';
  }

  @override
  String rankingGuardReasonLevel(String p0) {
    return '存在しない難易度です（$p0）';
  }

  @override
  String rankingGuardReasonAchievement(String p0) {
    return '達成率が上限を超えています（$p0）';
  }

  @override
  String rankingGuardReasonDx(String p0) {
    return 'DX スコアが譜面の上限を超えています（$p0）';
  }

  @override
  String get rankingGuardReasonInvalid => 'スコアデータが無効です';

  @override
  String get flowShowNicknameOtherwiseShownAsAnonymous => 'ニックネームを公開（無効時は匿名表示）';

  @override
  String get flowScoresFetchedLinkYourDivingFishAccount =>
      '成績を取得しました。水魚に送信するにはアカウントを連携してください：';

  @override
  String get flowDivingFishUsername => '水魚ユーザー名';

  @override
  String get flowEnterDivingFishUsername => '水魚のユーザー名を入力';

  @override
  String get flowDivingFishPassword => '水魚パスワード';

  @override
  String get flowEnterDivingFishPassword => '水魚のパスワードを入力';

  @override
  String get flowSyncInProgressPleaseWaitAndAvoid => '同期中です。他の操作をせずにお待ちください';

  @override
  String get flowScoresSyncedViewThemOnDivingFish => '成績を同期しました。水魚で確認できます';

  @override
  String flowOKP0(String p0) {
    return '確認（$p0）';
  }

  @override
  String get flowSkip => 'スキップ';

  @override
  String get flowLinking => '連携中…';

  @override
  String get flowLinkAndSync => '連携して同期';

  @override
  String flowDoneP0ScoresSyncedAndLocalData(String p0) {
    return '完了しました。$p0件の成績を同期し、ローカルデータを更新しました';
  }

  @override
  String get flowStartSync => '同期を開始';

  @override
  String get flowPasteTheMaimaiCHUNITHMLoginQRString =>
      '先に maimai・CHUNITHM のログイン QR 文字列を貼り付けてください';

  @override
  String get flowSignedIn => 'ログイン済み';

  @override
  String get flowEnterYourDivingFishCredentialsToObtain =>
      'ImportToken を取得するため、水魚アカウントの認証情報を入力してください：';

  @override
  String get flowUsername => 'ユーザー名';

  @override
  String get flowDivingFishUsername2 => '水魚ユーザー名';

  @override
  String get flowPassword => 'パスワード';

  @override
  String get flowDivingFishPassword2 => '水魚パスワード';

  @override
  String get flowImportTokenRetrievedAndSaved => 'ImportToken を取得して保存しました';

  @override
  String get flowYouCanNowSyncScoresToDiving => '「成績を同期」から水魚に同期できます';

  @override
  String get flowSigningIn => 'ログイン中…';

  @override
  String get flowSignIn => 'ログイン';

  @override
  String get flowDataRefreshed => 'データを更新しました';

  @override
  String get flowDivingFishProfile => '水魚 成績取り込み Token';

  @override
  String get flowNotSignedInToDivingFishOnly => '水魚に未ログインのため、落雪の設定のみ表示します';

  @override
  String get flowNoQQIDFoundRefreshDataOr =>
      '連携済みの QQ 番号が見つかりません。水魚サイトで QQ を設定してから再度 OAuth 認可を行ってください。';

  @override
  String get flowAuthorized => '認証済み';

  @override
  String get flowNotAuthorized => '未認証';

  @override
  String get flowReadingDivingFishScoresRequiresBrowserAuthorization =>
      '水魚の成績を読み込むには、ブラウザーで本アプリを認証してください。下のリンクを開き、水魚にログインして許可してください。';

  @override
  String get flowDivingFishAuthorization => '水魚の認証';

  @override
  String get flowAuthorizationOpenedCompleteItInYourBrowser =>
      '認証ページを開きました。ブラウザーで認証後、戻ってください';

  @override
  String get flowCouldNotStartAuthorizationTryAgain =>
      '認証を開始できませんでした。再試行してください';

  @override
  String get flowAuthorizeAgain => '再認証';

  @override
  String get flowOpenAuthorizationLink => '認証リンクを開く';

  @override
  String get flowLXNSPersonalAPIKey => '落雪の個人 API キー';

  @override
  String get flowVisit2 => 'アクセス：';

  @override
  String get flowAndScrollToTheBottomToGet => '。最下部でキーを取得できます。';

  @override
  String get flowPasteYourLXNSPersonalAPIKey => '落雪の個人 API キーを貼り付け…';

  @override
  String get flowEnterYourAPIKeyFirst => '先に API キーを入力してください';

  @override
  String get flowClearKey => 'キーを削除';

  @override
  String get flowRefreshImportToken => 'ImportToken を更新';

  @override
  String get flowCouldNotRefreshImportTokenTryAgain =>
      'ImportToken を更新できませんでした。再試行してください';

  @override
  String get flowCopyImportToken => 'ImportToken をコピー';

  @override
  String get flowImportTokenCopied => 'ImportToken をコピーしました';

  @override
  String get flowConfirmRefresh => '更新を確認';

  @override
  String get flowThisClearsAllMaidataCachesAndDownloads =>
      'キャッシュ済みの maidata をすべて削除し、軽量譜面カタログを再取得します。各譜面は利用時にオンデマンドでダウンロードされます。\n\n更新しますか？';

  @override
  String get flowMaidataRefreshed => 'maidata を更新しました';

  @override
  String flowRefreshFailedP0(String p0) {
    return '更新失敗：$p0';
  }

  @override
  String flowCouldNotOpenABrowserWebsiteLink(String p0) {
    return 'ブラウザーを開けないためリンクをコピーしました。$p0 を手動で開いてください';
  }

  @override
  String get flowConfirmSignOut => 'ログアウトの確認';

  @override
  String get flowSigningOutClearsSavedLoginDetailsAnd =>
      'ログアウトすると現在の水魚アカウントの OAuth セッション・ローカル成績キャッシュ・旧認証情報を削除します（同じソースの他アカウントには影響しません）。続けますか？';

  @override
  String get flowSignOut => 'ログアウト';

  @override
  String get flowAccountChangedChooseYourAppearanceAgain =>
      'アカウントが変わりました。装飾を選び直してください';

  @override
  String get flowCouldNotSaveYourAppearanceChooseAgain =>
      '装飾を保存できません。アカウントを確認し、選び直して保存してください。';

  @override
  String get flowChooseWhereToSaveLogs => 'ログの保存先を選択';

  @override
  String get flowLogsExported => 'ログを書き出しました';

  @override
  String flowCouldNotExportLogsP0(String p0) {
    return 'ログの書き出し失敗：$p0';
  }

  @override
  String flowCouldNotOpenABrowserP0Copied(String p0) {
    return 'ブラウザーを開けないため $p0 をコピーしました。手動で開いてください';
  }

  @override
  String get flowBaseNoteMaidataDownloadedAgain => '基本物量の maidata を再取得しました';

  @override
  String flowDownloadFailedP0(String p0) {
    return '再取得失敗：$p0';
  }

  @override
  String flowPlayCountsUpdatedP0Records(String p0) {
    return 'プレイ回数を更新しました（$p0件）';
  }

  @override
  String flowCouldNotReadPlayCountsP0(String p0) {
    return 'プレイ回数の取得失敗：$p0';
  }

  @override
  String get flowNoConnectionConnectAndTryAgain => '通信できません。接続後に再試行してください';

  @override
  String get flowMaimaiScoreHubSignInSavedOCR =>
      'maimai Score Hub のログイン状態を保存しました。OCR を利用できます';

  @override
  String get flowSignOutOfDivingFish => '水魚からログアウトしますか？';

  @override
  String flowCouldNotSignOutOfDivingFish(String p0) {
    return '水魚のログアウト失敗：$p0';
  }

  @override
  String get flowCannotSave => '保存できません';

  @override
  String get flowEnterYourAWMCNETScoreImportToken =>
      'AWMC NET 成績取り込み Token を入力してください';

  @override
  String get flowAWMCNETScoreImportTokenSaved =>
      'AWMC NET 成績取り込み Token を保存しました';

  @override
  String get flowAWMCNETScoreImportTokenCleared =>
      'AWMC NET 成績取り込み Token を削除しました';

  @override
  String get flowSignedInToDivingFish => '水魚にログインしました';

  @override
  String get flowScoreImportToken => '成績取り込み Token';

  @override
  String get flowPasteATokenGeneratedInAWMCNET =>
      'AWMC NET の設定で生成した Token を貼り付け';

  @override
  String get flowSaveToken => 'Token を保存';

  @override
  String flowP0AutoSyncEnabledScheduledDailyBetween(String p0) {
    return '$p0 の自動同期を有効にしました。毎日中国時間08:00～24:00に順次処理します';
  }

  @override
  String flowP0AutoSyncDisabledHostedCredentialsDeleted(String p0) {
    return '$p0 の自動同期を無効にし、サーバー上の認証情報を削除しました';
  }

  @override
  String get flowAutoSyncTemporarilyLimited => '自動同期は一時的に制限されています';

  @override
  String get flowCouldNotConfigureAutoSyncCheckYour =>
      '自動同期を設定できませんでした。アカウントを確認して再試行してください';

  @override
  String get flowRefreshStatus => '状態を更新';

  @override
  String get flowQueueStatus => 'キューの状況';

  @override
  String get flowSyncSources => '同期するデータソース';

  @override
  String get flowLoading => '読み込み中…';

  @override
  String get flowSourcesEnabled => '個のソースが有効';

  @override
  String get flowScheduledQueueWindow => '定時処理の時間帯';

  @override
  String get officialTitle => '公式大会とイベント';

  @override
  String get officialCompetition => '自分の大会成績';

  @override
  String get officialRanking => 'ゲーム内ランキング';

  @override
  String get officialEvents => 'ゲームイベント';

  @override
  String get officialCompetitionId => '大会 ID（空欄で既定の大会）';

  @override
  String get officialType => 'ランキング種別 ID';

  @override
  String get officialParams => 'AWMC が提供する数字の ID を入力してください。';

  @override
  String get officialHint => '筐体の公式データはアプリのランキングには反映されません。';

  @override
  String get officialTotal => '合計スコア';

  @override
  String get officialKnowledge => 'カテゴリ横断検索';

  @override
  String get officialSearch => 'リソース名';

  @override
  String get officialSearchHint => '名前で検索できます。QR コードは不要です。次回は前回の検索結果を表示します。';

  @override
  String get officialSearchAction => '検索';

  @override
  String get officialInvalid => '有効な名前または ID を入力してください。';

  @override
  String get officialGateway => 'AWMC サービスの状態';

  @override
  String get officialGatewayHint => '接続状態 · DX 2027 機能 · 全体の失敗率';

  @override
  String get officialUp => 'AWMC に接続済み';

  @override
  String get officialDown => 'AWMC への接続を確認できません';

  @override
  String get officialHold => '復旧までスキャンをお待ちください。';

  @override
  String get officialScanNote => '利用可能と確認された後にスキャンしてください。';

  @override
  String get officialEnabled => '利用可能';

  @override
  String get officialDisabled => '現在利用不可';

  @override
  String get officialStats => 'AWMC 全体の失敗率';

  @override
  String get officialHour => '直近1時間';

  @override
  String get officialWeek => '直近7日間';

  @override
  String get officialCalls => 'リクエスト';

  @override
  String get officialBusiness => '処理失敗';

  @override
  String get officialServer => 'サーバーエラー';

  @override
  String get officialAsOf => '集計終了';

  @override
  String get officialNoSamples => 'リクエストなし';

  @override
  String get officialUnknown => 'AWMC でこの番号の意味は未公開です。既知の番号で検索してください。';

  @override
  String get cabinetFriends => '筐体のフレンド';

  @override
  String get cabinetRivals => 'お気に入りのライバル';

  @override
  String get cabinetPoints => 'フレンドポイント';

  @override
  String get cabinetBenchmark => '筐体の譜面基準';

  @override
  String get cabinetMe => '自分';

  @override
  String get cabinetRival => 'ライバル';

  @override
  String get cabinetAchievement => '達成率';

  @override
  String get cabinetGap => '差（自分 − 基準）';

  @override
  String get cabinetCompareHint =>
      '現在のデータソースの端末内成績から共通の通常譜面の達成率と DX スコアを比較します。勝敗は達成率で判定します。QR コードは不要です。';

  @override
  String get cabinetNext => '次のページ';

  @override
  String get cabinetPartial => '未取得の成績があります。集計は取得済みのページのみです。';

  @override
  String get cabinetNoMine => '先に自分の成績を更新してください。';

  @override
  String get cabinetUnknown => '確認できる基準データがありません。平均や順位は推測しません。';

  @override
  String get cabinetDataTitle => '筐体の個人データ';

  @override
  String get cabinetDataGates => 'KALEIDXSCOPE の進捗';

  @override
  String get cabinetDataFavorites => '筐体のお気に入り楽曲';

  @override
  String get cabinetDataRating => '公式 Rating おすすめ';

  @override
  String get cabinetDataSelect => '公式おすすめ楽曲';

  @override
  String get cabinetDataCards => 'トラベルカード';

  @override
  String get cabinetDataTickets => '所持チケット';

  @override
  String get cabinetDataProgress => '進捗';

  @override
  String get cabinetDataStatus => '状態';

  @override
  String get cabinetDataCleared => 'クリア済み';

  @override
  String get cabinetDataNotCleared => '未クリア';

  @override
  String get cabinetDataCount => '所持数';

  @override
  String get cabinetDataExpires => '有効期限';

  @override
  String get cabinetDataGateHint => 'フル同期で個人の進捗を取得します。返されなかった扉の状態は不明です。';

  @override
  String get cabinetDataLocalHint =>
      '楽曲を開くと成績を確認できます。難易度を選択すると該当譜面を端末の「筐体のお気に入り楽曲」に追加します。筐体への書き込みはありません。';

  @override
  String get cabinetDataDirect => '個別照会';

  @override
  String get cabinetDataBoth => '両方のおすすめに掲載';

  @override
  String get cabinetDataCopy => '難易度別に端末のお気に入りへコピー';

  @override
  String get cabinetDataCopied => '追加した譜面';

  @override
  String get communityTitle => 'サークルと Festa';

  @override
  String get communityCircle => '自分のサークルとメンバー順位';

  @override
  String get communityPoints => 'メンバーのポイント詳細';

  @override
  String get communityRanking => '先月のポイントと順位';

  @override
  String get communityFesta => 'サークル Festa';

  @override
  String get communityGame => 'イベントとチーム状況';

  @override
  String get communitySummary => 'フル同期の概要';

  @override
  String get communityNotice =>
      '読み取り専用です。更新のたびにご本人の新しい QR コードが必要です。前回の結果は端末に保存されますが、QR コードは保存されません。';

  @override
  String get awmcQueryCacheSaveFailed =>
      '結果を端末に保存できませんでした。このページで結果を確認できます。後でもう一度照会してキャッシュを更新してください。';

  @override
  String get communityNeedId => '先に自分のサークルを照会してサークル ID を取得してください。';

  @override
  String get communityOffline => '現在は照会できません。スキャンは不要です。';

  @override
  String get communityEmpty => '表示できるデータがありません。前回の結果を保持します。';

  @override
  String get communityMembers => 'メンバー数';

  @override
  String get communityReward => '報酬の状態';

  @override
  String get communityReceived => '受取済み';

  @override
  String get communityPending => '未受取';

  @override
  String get communityStart => '開始';

  @override
  String get communityEnd => '終了';

  @override
  String get communityResult => '照会結果';

  @override
  String get communityFailed => '照会できませんでした。QR コードを再利用しないでください。';

  @override
  String get fullSyncTitle => '一括フル同期';

  @override
  String get fullSyncDescription =>
      '1回のスキャンで選択先に成績を送信します。プロフィール、アイテム、地域、サークル、Festa、扉の進捗、お気に入り、おすすめ、カード、チケットは取得できた項目のみ端末に保存します。筐体のデータは読み取り専用です。フル同期で受け取ったフレンドとお気に入りのライバルは端末の安全な領域にのみ保存されます。';

  @override
  String get fullSyncUnavailable => 'フル同期を利用できません。通常の成績同期を選択してください。';

  @override
  String get fullSyncKept => '更新できなかった項目はキャッシュを保持します。';

  @override
  String get fullSyncMissing => '未更新';

  @override
  String get fullSyncProfile => 'プロフィール';

  @override
  String get fullSyncItems => 'アイテム';

  @override
  String get fullSyncRegions => '地域';

  @override
  String get fullSyncCircle => 'サークル';

  @override
  String get fullSyncPlays => 'プレイ回数';

  @override
  String get fullSyncPoints => 'ポイント';

  @override
  String get fullSyncRank => '順位';

  @override
  String get fullSyncApHint =>
      'クイック同期では新しい AP を取得できません。DX 2027 Rating に影響するため、QR コードで同期してください。';

  @override
  String get fullSyncTimeout =>
      'フル同期がタイムアウトしました。成績を更新して確認し、QR コードは再利用しないでください。';

  @override
  String get fullSyncChanged => 'アカウントが変わったため、端末への同期を停止しました。';

  @override
  String get flowChinaTimeUTC8OnceDailyQuick => '中国時間（UTC+8）・毎日1回・クイック同期のみ';

  @override
  String get flowCredentialsAreEncryptedAndHostedWhileEnabled =>
      '有効時は自動同期に必要な認証情報を必要に応じて暗号化保管し、無効にすると削除します。';

  @override
  String get flowAboutSync => '同期について';

  @override
  String get flowUsersAreProcessedInDailyBatchesNew =>
      '毎日グループごとに処理します。新規の方は現在の列の最後に入り、次の回で順番をランダムに決めます。混雑時は次の時間帯に繰り越されます。';

  @override
  String get flowEachUserBatchHasAProcessingLimit =>
      '待ち時間を除き各回に制限時間があります。読み込みの遅延、利用上限、大量の送信で早く終了する場合は前回の結果を確認してください。翌日に処理が続きます。';

  @override
  String flowAfterReadingCabinetScoresEachUserHas(String p0) {
    return '筐体成績の取得後はユーザーごとに最大$p0分処理します。取得前のキュー・割当待ちは含みません。制限時間や当日の終了時刻を超えると翌日に続きます。';
  }

  @override
  String get flowLinkYourCabinetIdentityUsingAQR =>
      'QR コードで筐体 ID を連携すると、3つのソースで認証情報を共有できます。通常の QR 同期でも自動連携します。水魚は読み書き権限付きの OAuth 認可、AWMC NET は QQ 紐付け（ともにインポート Token 不要）が必要で、落雪の自動同期のみ本ページでの個人 API キー設定が必要です。\n\n毎日中国時間08:00～24:00にクイック同期します。同一ユーザーの3ソースは筐体成績を1回だけ取得し、各サービスの成績と比較して変更分を送信します。\n\n処理段階・取得ページ数・アップロード件数・送信済み件数・経過時間を表示します。サービスの復旧待ちでは理由と再試行予定時刻を表示し、前回結果には所要時間・筐体データ取得時刻・次回再試行時刻を表示します。\n\n自動同期には利用上限があり、メンテナンス・上限到達・通信エラーでは理由を表示して一時停止します。連続再試行はしません。\n\n実行中に無効にすると後続バッチを停止します。送信済みの成績は保持し、結果が不明な送信は確認してから再試行します。';

  @override
  String get flowSaving => '保存中…';

  @override
  String flowP0AutoSync(String p0) {
    return '$p0 の自動同期';
  }

  @override
  String flowRoundStartedP0(String p0) {
    return '今回の開始：$p0';
  }

  @override
  String flowNextRunP0(String p0) {
    return '次回実行：$p0';
  }

  @override
  String get flowLoadingSyncStatus => '同期状態を読み込み中…';

  @override
  String get flowOffEnableAnytime => '無効・いつでも有効にできます';

  @override
  String flowSyncSucceededButLocalRefreshWasIncomplete(String p0) {
    return '同期は成功しましたが、ローカル更新は未完了です：$p0';
  }

  @override
  String get flowTheQueueIsBusyYourRunMay => '混雑のため、後の処理時間帯に延期される場合があります';

  @override
  String flowLastProgressP0(String p0) {
    return '前回の進捗：$p0';
  }

  @override
  String flowP0NoExecutionSlotIsUsedWhile(String p0) {
    return '$p0。待機中は実行枠を使用しません';
  }

  @override
  String flowRunTimeP0(String p0) {
    return '実行時刻：$p0';
  }

  @override
  String flowCabinetDataCollectedP0(String p0) {
    return '筐体データ取得：$p0';
  }

  @override
  String get flowTheRoundExceededItsTimeLimitAnd =>
      '今回の制限時間を超えたため終了しました。未完了分は次の定時実行に続きます。';

  @override
  String flowTheRoundExceededItsP0MinuteLimit(String p0) {
    return '今回の$p0分の制限を超えたため終了しました。未完了分は次の定時実行に続きます。';
  }

  @override
  String get flowNextAutomaticRetry => '次回自動再試行';

  @override
  String get flowNextRun => '次回実行';

  @override
  String flowP0Queue(String p0) {
    return '$p0のキュー';
  }

  @override
  String get flowNextRound => '次回';

  @override
  String get flowThisRound => '今回';

  @override
  String get flowChinaTimeUTC8 => '中国時間（UTC+8）';

  @override
  String flowLimitP0MinutesPerRound(String p0) {
    return '・1回最大$p0分';
  }

  @override
  String get flowWaitingForUpstreamRecovery => '同期サービスの復旧待ち';

  @override
  String get flowPreviousRoundQueue => '前回の処理結果';

  @override
  String get autoSyncCurrentBatchResults => '今回の処理結果';

  @override
  String get autoSyncCompleteSuccess => 'すべて成功';

  @override
  String get autoSyncPartialSuccess => '一部成功';

  @override
  String get autoSyncCompleteFailure => 'すべて失敗';

  @override
  String get flowLoadingPreviousRoundStatistics => '前回の統計を読み込み中…';

  @override
  String get flowStatisticsUnavailableRetryingAutomatically =>
      '統計を取得できません。自動的に再試行します';

  @override
  String get flowNoPreviousRound => '前回の記録なし';

  @override
  String flowSubmittedP0SkippedP1P2(String p0, String p1, String p2) {
    return '送信 $p0件・スキップ $p1件・$p2';
  }

  @override
  String get flowCabinetIdentityLinked => '筐体 ID 連携済み';

  @override
  String get flowLinkCabinetIdentityFirst => '先に筐体 ID を連携';

  @override
  String get flowRequestAndOpenALoginQRCode2 =>
      '「舞萌・中二」公式 WeChat のログイン QR コードを開き、SGWCMAID で始まる文字列を入力してください。3つのソースで連携を共有し、QR コード自体は保存しません。通常の QR 同期でも自動連携します。';

  @override
  String get flowCabinetLoginQRCode => '筐体ログイン QR コード';

  @override
  String get flowLinking2 => '連携中…';

  @override
  String get flowLinkCabinetIdentity => '筐体 ID を連携';

  @override
  String flowEnterYourP0PersonalKeyToo(String p0) {
    return '$p0 の個人キーも入力してください';
  }

  @override
  String get flowOpenDivingFish => '水魚を開く';

  @override
  String get flowOpenKeyPage => 'キー取得ページを開く';

  @override
  String get flowPersonalKey => '個人キー';

  @override
  String get flowPasteImportToken => 'ImportToken を貼り付け…';

  @override
  String get flowSavePersonalKey => '個人キーを保存';

  @override
  String get flowInvalidCabinetLoginQRCode => '筐体ログイン QR コードが無効です';

  @override
  String flowSyncFailedP0(String p0) {
    return '同期失敗：$p0';
  }

  @override
  String flowAWMCGatewayUnavailableP0(String p0) {
    return 'AWMC 成績サービスに接続できません。通信環境を確認し、後でお試しください。$p0';
  }

  @override
  String get flowThisReadsOnlyTheActiveAccountPlay =>
      '現在のアカウントのプレイ回数だけを一度確認します。発行したばかりの QR コードを使ってください。';

  @override
  String get flowMaimaiDXCHUNITHMLoginQRSGWCMAID2 =>
      'maimai DX・CHUNITHM ログイン QR（SGWCMAID…）';

  @override
  String get flowEnterAValidSGWCMAIDCabinetLoginQR =>
      'maimai 公式アカウントで新しく発行した筐体ログイン QR コードの画像全体を使ってください。';

  @override
  String get flowReadPlayCount => '回数を取得';

  @override
  String get flowNone => '（なし）';

  @override
  String get flowViewFullData => '全データを表示';

  @override
  String get flowDataIsShownOnlyOnThisDevice => 'データはこの端末のみで表示し、第三者に送信しません。';

  @override
  String get flowSetGatewayToken => 'ゲートウェイ Token を設定';

  @override
  String get flowQRCodeContent => 'QR コードの内容';

  @override
  String get flowInvalidQRFormatMustStartWithSGWCMAID =>
      'QR の形式が不正です（SGWCMAID で始まる必要があります）';

  @override
  String get flowConfirmAction => '実行を確認';

  @override
  String get flowNoCharge => '課金なし';

  @override
  String get flowShow => '表示';

  @override
  String get flowFullData => '全データ';

  @override
  String flowP0P1CharactersP2LinesShownOnly(String p0, String p1, String p2) {
    return '$p0・$p1文字 / $p2行\nこの端末のみで表示し、第三者に送信しません。';
  }

  @override
  String get flowEnterYourAWMCNETScoreImportToken2 =>
      'AWMC NET 成績取り込み Token を入力してください';

  @override
  String get flowImportTokenSaved => '取り込み Token を保存しました';

  @override
  String get flowPasteOrScanACabinetLoginQR =>
      'SGWCMAID で始まる筐体ログイン QR を貼り付けるか読み取ってください';

  @override
  String get flowSetYourAWMCNETScoreImportToken =>
      '先に AWMC NET 成績取り込み Token を設定してください';

  @override
  String get flowRequestAndOpenALoginQRIn =>
      '「舞萌・中二」公式 WeChat でログイン QR を発行して開き、下に貼り付けるか、スキャン・画像認識を使ってください。';

  @override
  String get flowMaimaiDXCHUNITHMLoginQRSGWCMAID3 =>
      'maimai DX・CHUNITHM ログイン QR（SGWCMAID…）';

  @override
  String get flowScoreImportTokenSet => '成績取り込み Token 設定済み';

  @override
  String get flowSetAWMCNETScoreImportToken => 'AWMC NET 成績取り込み Token を設定';

  @override
  String get flowChange => '変更';

  @override
  String get flowPasteScoreImportToken => '成績取り込み Token を貼り付け…';

  @override
  String get flowGenerateYourOwnTokenOnAWMCNET =>
      'AWMC NET でご自身の Token を生成してください（プロジェクト付属のキーは使えません）：';

  @override
  String get flow1OpenTheAWMCNETSettingsLink => '① 下のリンクから AWMC NET の設定を開く';

  @override
  String get flow2ScrollToTheBottomAndGenerate => '② 最下部の「Token を生成・更新」を押す';

  @override
  String get flow3CopyTheTokenAndPasteIt => '③ 生成した Token をコピーしてここに貼り付ける';

  @override
  String get flowCabinetScoresTakePriorityAndOverwriteMatching =>
      '筐体の成績を優先し、AWMC NET の対応する成績を上書きします。';

  @override
  String flowCouldNotOpenABrowserVisitP0(String p0) {
    return 'ブラウザーを開けません。$p0 に手動でアクセスしてください';
  }

  @override
  String flowClearP0AccountData(String p0) {
    return '$p0 のアカウントデータを削除';
  }

  @override
  String flowThisDeletesLocalP0CachesScoresBest50(String p0) {
    return '$p0 のローカルキャッシュ（成績・Best50・プロフィール・おすすめ等）を削除します。ログイン状態は保持します。\n\n次にこのアカウントを使う際はデータ更新が必要です。削除しますか？';
  }

  @override
  String get flowClear => '削除';

  @override
  String flowCouldNotClearP0(String p0) {
    return '削除失敗：$p0';
  }

  @override
  String flowClearedP0AccountData(String p0) {
    return '$p0 のアカウントデータを削除しました';
  }

  @override
  String flowSwitchedToP0Account(String p0) {
    return '$p0 のアカウントに切り替えました';
  }

  @override
  String get flowAccountSwitchFailedAttemptedToRestoreThe =>
      '切り替えに失敗しました。元のアカウントへの復元を試みました';

  @override
  String get flowSwitchingPleaseWait => '切り替え中です。お待ちください';

  @override
  String get accountSwitchSheetBusy => 'アカウントを切り替えています。完了するとこのパネルを閉じられます。';

  @override
  String get flowNoCachedDataForThisAccount => 'このアカウントのキャッシュはありません';

  @override
  String flowNoDataHasBeenCachedForP0(String p0) {
    return '$p0 のデータはまだ保存されていません。今すぐ更新しますか？';
  }

  @override
  String get flowRefreshNow => 'データを更新';

  @override
  String get flowSwitchAccount => 'アカウント切り替え';

  @override
  String flowSwitchingToP0(String p0) {
    return '$p0 に切り替え中…';
  }

  @override
  String get flowTapAnAccountToSwitchSourceAnd =>
      'アカウントを押すと、通信せずローカルデータでソースとプロフィールを切り替えます';

  @override
  String get flowRefreshToUpdateTheActiveAccountDiving =>
      '同一データソースで複数アカウントの登録・切替に対応しており、キャッシュと認可情報はアカウントごとに独立して保存されます。「アカウントを追加」で追加でき、更新は現在のアカウントのみに反映されます。';

  @override
  String get flowCurrent => '現在';

  @override
  String get flowNoCache => 'キャッシュなし';

  @override
  String flowCopiedP0(String p0) {
    return 'コピーしました：$p0';
  }

  @override
  String flowAWMCBOTQQIDCopiedP0(String p0) {
    return 'AWMC BOT の QQ 番号をコピーしました：$p0';
  }

  @override
  String flowCopyP0(String p0) {
    return '$p0 をコピー';
  }

  @override
  String get flowOpenLXNS => '落雪を開く';

  @override
  String get flowSendMymaiFirstIfNoAccountRecord =>
      '先に mymai を送信してください。アカウントの記録がない場合はボットが手順を返信します。';

  @override
  String get flowThenSendMaiAndFollowTheInstructions =>
      '次に mai绑定 を送信し、案内に従ってプロフィールを作成してください。';

  @override
  String get flowOpenAWMCNET => 'AWMC NET を開く';

  @override
  String get flowTapAnImageToEnlargeIt => '画像をタップすると拡大できます';

  @override
  String get flowEnlargeImage => '画像を拡大';

  @override
  String get flowNotSignedInToDivingFish => '水魚に未ログイン';

  @override
  String get flowYourDivingFishAccountHasNoLinked => '水魚アカウントに QQ 番号が連携されていません';

  @override
  String get flowLinkQQOnDivingFish => '水魚で QQ を連携';

  @override
  String get flowISavedItReadAgain => '入力済み・再取得';

  @override
  String get flowAccount => 'アカウント';

  @override
  String get flowCheckingAuthorization => '認証状態を確認中…';

  @override
  String get flowAuthorizationOpenedFinishInYourBrowserThen =>
      '認証ページを開きました。ブラウザーで完了後、再確認してください';

  @override
  String get flowReadingScoresRequiresAuthorizationRefreshWillFail =>
      '成績の取得には認証が必要です。未認証では更新できません';

  @override
  String get flowAuthorizedCheckAgain => '認証済み・再確認';

  @override
  String get flowAuthorize => '認証する';

  @override
  String get flowCouldNotOpenABrowserLinkCopied =>
      'ブラウザーを開けないためリンクをコピーしました。手動で開いてください';

  @override
  String flowP0ReusesThisDeviceSMaimaiScore(String p0) {
    return '$p0 はこの端末に保存した maimai Score Hub のログイン状態を利用します。\n\n有効なログイン状態がありません。まず新しい筐体 QR コードでログインしてください。その後の同期には成績取得用の別の新しい QR コードが必要です。同じコードはログインと同期で兼用できません。\n\nログイン状態は端末に保存され、以後の経路2では再ログイン不要です。';
  }

  @override
  String get flowRoute2Sync => '経路2の同期';

  @override
  String flowP0Sync(String p0) {
    return '$p0 の同期';
  }

  @override
  String get flowTipGenerateTwoDifferentLoginQRCodes =>
      'ヒント：読み取る前に異なるログイン QR コードを2枚発行してください。';

  @override
  String get flowSignInFirst => 'ログインへ';

  @override
  String get flowSignedInToMaimaiScoreHub => 'maimai Score Hub にログインしました';

  @override
  String get flowSignInSavedForOCRAndRoute =>
      'OCR に使うログイン状態を保存しました。\n再ログインのためのスキャンは不要です。';

  @override
  String get flowAuthenticatesWithMaimaiScoreHubOnlyNo =>
      'maimai Score Hub の認証のみ行います。成績の取得や同期はしません。';

  @override
  String get flowInvalidQRCodeUseALoginQR =>
      'QR コードが無効です。「舞萌・中二」公式 WeChat のログイン QR を使ってください';

  @override
  String get flowSetLXNSPersonalAPIKey => '落雪の個人 API キーを設定';

  @override
  String get flowExportingToLXNSRequiresYourPersonalAPI =>
      '落雪への書き出しには、パスワードではなく個人 API キーが必要です：';

  @override
  String get flow1OpenTheLXNSProfileLinkBelow => '① 下のリンクから落雪の個人ページを開く';

  @override
  String get flow2ScrollToTheBottomAndCopy => '② 最下部の「個人 API キー」をコピー';

  @override
  String get flow3ReturnToAccountManagementLXNSAPI =>
      '③ アプリの「成績取り込み認証情報 → 落雪 API キー」に貼り付けて保存';

  @override
  String get flowReopenThisDialogAfterSavingToSync =>
      '保存後、このダイアログを開き直すと同期できます。';

  @override
  String get flowLinkYourDivingFishAccountToObtain =>
      'ImportToken を取得するため水魚アカウントを連携してください：';

  @override
  String flowSyncSucceededButDataRefreshFailedP0(String p0) {
    return '同期は成功しましたがデータ更新に失敗しました：$p0';
  }

  @override
  String get flowSignInToYourDivingFishAccount => '同期する前に水魚アカウントにログインしてください。';

  @override
  String get flowAccountMismatch => 'アカウントが一致しません';

  @override
  String flowTheSignedInDivingFishQQP0(String p0, String p1) {
    return 'ログイン中の水魚の QQ（$p0）と端末に保存した QQ（$p1）が異なります。\n\nログアウトして正しいアカウントにログインしてから同期してください。';
  }

  @override
  String flowSyncCompleteP0ScoresSyncedAndLocal(String p0) {
    return '同期完了。$p0件の成績を同期し、ローカルデータを更新しました';
  }

  @override
  String flowSyncCompleteP0ScoresSentToDiving(String p0) {
    return '同期完了。水魚に$p0件の成績を送信しました';
  }

  @override
  String flowSyncCompleteP0ScoresExportedToLXNS(String p0) {
    return '同期完了。落雪に$p0件の成績を書き出しました';
  }

  @override
  String flowEnterANewQRCodeForP0(String p0) {
    return '$p0 用の新しい QR コードを入力';
  }

  @override
  String flowMultiPlatformSyncCompleteP0(String p0) {
    return '複数サービスへの同期完了：$p0';
  }

  @override
  String flowSyncCompleteP0P1P2(String p0, String p1, String p2) {
    return '同期完了：$p0$p1$p2';
  }

  @override
  String get flowNone2 => 'なし';

  @override
  String flowSyncFailedP02(String p0) {
    return '\n\n同期失敗：\n$p0';
  }

  @override
  String flowSyncSucceededButRefreshFailedP0(String p0) {
    return '\n\n同期は成功しましたが更新に失敗しました：\n$p0';
  }

  @override
  String get flowCouldNotSaveCredentialsTryAgain =>
      '認証情報を保存できませんでした。再試行してください。';

  @override
  String flowCouldNotOpenTheWebsiteVisitP0(String p0) {
    return 'サイトを開けません。ブラウザーで $p0 にアクセスしてください。';
  }

  @override
  String get flowRoute1 => '経路1';

  @override
  String get flowRoute2 => '経路2';

  @override
  String flowCurrentP0P1(String p0, String p1) {
    return '現在：$p0・$p1';
  }

  @override
  String get flowQuickSyncAlwaysUsesRoute1 => 'クイック同期は経路1を使用します';

  @override
  String get flowAvailable => '保存済み';

  @override
  String get flowMissing => '未入力';

  @override
  String get flowFillInCredentialsToSelectThisSource => '認証情報を入力すると選択できます';

  @override
  String get flowCollapse => '閉じる';

  @override
  String get flowFillInMissingCredentials => '不足する認証情報を入力';

  @override
  String get flowGetYourImportTokenFromTheDivingFish =>
      '水魚のサイトで ImportToken を取得してください。アプリのログインで保存した認証情報も自動検出します。';

  @override
  String get flowSignInToLXNSAndGetYour =>
      '落雪にログインし、アカウント設定で個人 API キーを取得してください。';

  @override
  String get flowEnterTheQQLinkedToAWMCNET =>
      'AWMC NET に連携した QQ を入力してください。取り込みには公式サイト設定の最下部で生成した Import-Token も必要です。';

  @override
  String get flowOpenWebsite => '公式サイトを開く';

  @override
  String get flowAWMCNETQQID => 'AWMC NET の QQ 番号';

  @override
  String get flowSaveAndSelect => '保存して選択';

  @override
  String get flowNormalSyncRequiresANewCabinetQR =>
      '通常同期は対象ごとに新しい筐体 QR が必要です。同じコードは2回目のリクエストに使いません。クイック同期は QR 不要です。';

  @override
  String get flowSourcesWithSavedCredentialsAreSelectedBy =>
      '保存した認証情報があるサービスを初期選択します。水魚 → 落雪 → AWMC NET の順に同期します。';

  @override
  String get flowReloadCredentials => '認証情報を再取得';

  @override
  String get flowAWMCNETOverwritesMatchingRecordsWithCabinet =>
      'AWMC NET の対応する成績を筐体成績で上書きします。';

  @override
  String flowStartSyncP0(String p0) {
    return '同期を開始（$p0）';
  }

  @override
  String get flowRefreshDataAfterSync => '同期後にデータを更新';

  @override
  String get flowRefreshAutomaticallyAfterUploadRefreshErrorsAre =>
      '送信成功後に自動更新します。更新の失敗は別途通知します。';

  @override
  String get flowCouldNotReadRefreshSettingsUploadCan =>
      '更新設定を取得できません。送信は続行でき、更新エラーは別途通知します。';

  @override
  String get flowReloadRefreshSettings => '更新設定を再取得';

  @override
  String get flowQuickSync => 'クイック同期';

  @override
  String get flowCheckingCachedUserCredentials => '保存したユーザー認証情報を確認中…';

  @override
  String get flowCabinetIdentityLinkedNoQRNeededThis =>
      '筐体 ID は連携済みです。今回は QR 不要です';

  @override
  String get flowChooseASyncSourceFirst => '先に同期先を選んでください';

  @override
  String get flowEnterAQRToLinkCabinetIdentity => 'QR を入力して筐体 ID を連携できます';

  @override
  String get flowUserCredentialsCached => 'ユーザー認証情報を保存済み';

  @override
  String get flowUserCredentialsNotCached => 'ユーザー認証情報が未保存';

  @override
  String get flowValidatingQRCode => 'QR コードを検証中…';

  @override
  String get flowLinkCabinetIdentityUsingQR => 'QR で筐体 ID を連携';

  @override
  String get flowUpdatesAchievementAndDXScoresComboAnd =>
      '達成率と DX スコアを更新します。コンボ・シンクのマークは各サービスの既存値を保持します。宴譜面とプレイ回数は未対応です。';

  @override
  String get flowCouldNotDeleteCredentialsTryAgain =>
      '同期情報を削除できません。アカウントと自動同期の状態を確認してから操作してください。';

  @override
  String get flowDeleteUserCredentials => 'ユーザー認証情報を削除';

  @override
  String get flowAllThreeSourcesShareTheseCredentialsDeleting =>
      '3つのソースで共有する認証情報です。削除するとすべての自動同期を無効にします。';

  @override
  String get flowCabinetIdentityCachedQuickSyncIsReady =>
      '筐体 ID を保存しました。クイック同期を利用できます';

  @override
  String flowCouldNotLinkCabinetIdentityP0(String p0) {
    return '筐体 ID の連携失敗：$p0';
  }

  @override
  String get flowReadsOnlyUserIdForQuickSyncDoes =>
      'クイック同期用の userId のみ取得します。成績の取得や通常同期は行いません。';

  @override
  String get flowVerifyAndSave => '検証して保存';

  @override
  String get flowValidQRStringDetectedAndFilledIn => '有効な QR 文字列を検出し、自動入力しました';

  @override
  String get flowClipboardIsEmpty => 'クリップボードが空です';

  @override
  String get flowClipboardContentIsNotAValidLogin =>
      'クリップボードは有効なログイン QR ではありません。そのまま入力しますか？';

  @override
  String get flowFillIn => '入力する';

  @override
  String get flowNoQRCodeFoundInTheImage => '画像に QR コードがありません';

  @override
  String get flowCouldNotReadQRContentFromThe => '画像から QR の内容を読み取れませんでした';

  @override
  String get flowQRCodeDetectedAndFilledIn => 'QR コードを検出し、自動入力しました';

  @override
  String flowRecognitionFailedP0(String p0) {
    return '認識失敗：$p0';
  }

  @override
  String flowScanFailedP0(String p0) {
    return 'スキャン失敗：$p0';
  }

  @override
  String get flowReadClipboard => 'クリップボード';

  @override
  String get flowReadFromGallery => 'アルバムから認識';

  @override
  String get flowScanQRCode => 'QR をスキャン';

  @override
  String flowCameraErrorP0(String p0) {
    return 'カメラエラー：$p0';
  }

  @override
  String get flowBack => '戻る';

  @override
  String get flowCouldNotOpenTheLinkCopiedTo =>
      'リンクを開けないためコピーしました。ブラウザーに貼り付けて開いてください';

  @override
  String get flowStillNoQQIDFoundCheckThat =>
      'QQ 番号を取得できません。水魚で保存したか確認するか、再ログインしてください';

  @override
  String flowLinkedQQFoundP0(String p0) {
    return '連携した QQ を取得しました：$p0';
  }

  @override
  String get flowNoQQIDFound => 'QQ 番号がありません';

  @override
  String get flowAuthorizationOpenedReturnAfterAuthorizingAndTap =>
      '認証ページを開きました。認証後に戻り「認証済み・再確認」を押してください';

  @override
  String get flowAuthorizedYouCanNowRefreshData => '認証しました。データを更新できます';

  @override
  String get flowAuthorizationNotDetectedApproveAccessInYour =>
      '認証を確認できません。ブラウザーで「同意」を押したか確認してください';

  @override
  String get flowCheckFailedVerifyYourConnectionAndTry =>
      '確認できませんでした。通信状態を確認して再試行してください';

  @override
  String get flowCurrentDataSource => '現在のデータソース：';

  @override
  String get flowConfirm => '確認';

  @override
  String get flowLXNSAuthorizationSavedItRenewsAutomaticallyNo =>
      '落雪 OAuth 認可を保存しました。今後は自動更新されます。';

  @override
  String get flowAuthorize2 => '認証へ';

  @override
  String get flowAuthorizationButtonNotWorking => '認証ボタンが反応しない場合';

  @override
  String get flowCopyThisLinkAndOpenItManually => 'リンクをコピーしてブラウザーで開き、認証してください：';

  @override
  String get flowCopyAuthorizationLink => '認証リンクをコピー';

  @override
  String get flowAuthorizationLinkCopiedPasteItIntoYour =>
      '認証リンクをコピーしました。ブラウザーに貼り付けてください';

  @override
  String get flowAfterAuthorizingCopyTheCodeShownOn =>
      '認証後に表示されるコードをコピーして下に貼り付けてください';

  @override
  String get flowEnterAuthorizationCode => '認証コードを入力してください';

  @override
  String get flowPasteAuthorizationCode => '認証コードを貼り付け';

  @override
  String get flowQQID => 'QQ 番号';

  @override
  String get flowEnterAQQIDAlreadyLinkedOn => 'AWMC NET に連携済みの QQ 番号を入力';

  @override
  String get flowNoSignInNeeded => 'ログイン不要';

  @override
  String get flowAWMCNETIsAThirdPartyScore =>
      'AWMC NET（net.wmc.pub）は外部スコア管理サービスです。QQ メール（数字@qq.com）を連携済みの AWMC フォーラムアカウントで OAuth 2.0 認証を行ってください。\n初回でプロフィールやスコアがない場合も、認証後に QR 同期で自動作成するか、連携済みの水魚 / 落雪のスコアからワンタップで初期化できます。';

  @override
  String get flowLinkQQUploadScoresOnAWMCNET => 'AWMC NET で連携・成績送信';

  @override
  String get flowForceFullRefreshIgnoreStaticCaches => '完全更新を強制（静的キャッシュを無視）';

  @override
  String get flowMaidataStillUpdatesAsASeparateBackground =>
      'maidata は引き続き別のバックグラウンド処理で更新します';

  @override
  String get flowSignInThroughMeSignInTo =>
      '先に「マイページ → アカウントと認証 → 連携と認証の管理」で水魚 OAuth 認可を完了してください';

  @override
  String get flowYourDivingFishAccountHasNoQQ =>
      '水魚アカウントに QQ がありません。公式サイトのプロフィール編集で入力してください';

  @override
  String get flowEnterYourLXNSAuthorizationCodeFirst => '先に落雪の認証コードを入力してください';

  @override
  String get flowEnterYourAWMCNETQQID => 'AWMC NET の QQ 番号を入力してください';

  @override
  String get flowInvalidQQID512DigitsRequired => 'QQ 番号は5～12桁の数字で入力してください';

  @override
  String get flowCannotRefreshWithoutAConnectionConnectAnd =>
      '通信できないため更新できません。接続後に再試行してください。';

  @override
  String get flowCouldNotOpenABrowserLinkCopied2 =>
      'ブラウザーを開けないためリンクをコピーしました。ブラウザーに貼り付けてください';

  @override
  String get flowAWMCNETOffersPublicScoreLookupBy =>
      'AWMC NET はログインや認証なしで QQ から公開成績を照会します。\nnet.wmc.pub で QQ を連携し成績を送信済みである必要があります。';

  @override
  String get flowForceRefreshCachedData => 'キャッシュデータを強制更新';

  @override
  String get flowDeselectAll => 'すべて解除';

  @override
  String get flowSelectAll => 'すべて選択';

  @override
  String get flowSelectedCachesAreIgnoredAndFetchedFrom =>
      '選択したキャッシュは今回無視して通信で取得します。未選択の項目は利用可能なキャッシュを再利用します。';

  @override
  String get flowLoading2 => '読み込み中…';

  @override
  String flowConnectedP0P1Ms(String p0, String p1) {
    return '接続成功：$p0・$p1 ms';
  }

  @override
  String flowFailedP0P1Ms(String p0, String p1) {
    return '失敗：$p0（$p1 ms）';
  }

  @override
  String get flowTest => 'テスト';

  @override
  String get flowRoute => '経路';

  @override
  String flowP0LastRefreshFailedShowingOlderData(String p0) {
    return '$p0・前回の更新失敗のため古いデータを表示';
  }

  @override
  String flowP0Last100P1SamplesAvgP2(
      String p0, String p1, String p2, String p3) {
    return '$p0：直近100回 / $p1件 / 平均$p2 / 成功$p3%';
  }

  @override
  String get flowSyncStatistics => '同期統計';

  @override
  String flowTracksDurationAndOutcomeForTheLatest(String p0) {
    return '直近$p0回の同期時間と結果を記録します。全ユーザー共通で、QR やアカウント情報は含みません。';
  }

  @override
  String flowNormalSyncP0(String p0) {
    return '通常同期・$p0';
  }

  @override
  String get flowStatisticsUnavailable => '統計を取得できません';

  @override
  String get flowNoRecordsYet => '記録はありません';

  @override
  String get flowFailed => '失敗';

  @override
  String flowP0P1UsersQueuedP2ItemsProcessing(String p0, String p1, String p2) {
    return '$p0：$p1人待ち・$p2件処理中';
  }

  @override
  String flowP0P1ChinaTime(String p0, String p1) {
    return '\n$p0：$p1（中国時間）';
  }

  @override
  String get flowDifficultyFilter => '難易度フィルター';

  @override
  String get flowRecentSearches => '最近の検索';

  @override
  String get flowEG137Or134 => '例：13.7 または 13.4-14';

  @override
  String flowClearP0Constant(String p0) {
    return '$p0 の定数をクリア';
  }

  @override
  String get flowEveryEnteredDifficultyMustMatchBlankFields =>
      '入力した難易度をすべて満たす必要があります。空欄は制限なしです。上の難易度や他の条件と併せて絞り込みます。';

  @override
  String get flowUTAGEIsFilledInSoNormalDifficulties =>
      'UTAGE を入力中のため通常難易度は無効です。クリアすると戻ります。';

  @override
  String get flowNormalDifficultiesAreFilledInSoUTAGE =>
      '通常難易度を入力中のため UTAGE は無効です。すべてクリアすると戻ります。';

  @override
  String get flowConstantFilter => '定数フィルター';

  @override
  String get flowAnyDifficulty => 'いずれかの難易度';

  @override
  String get flowDifficultyCombination => '難易度の組み合わせ';

  @override
  String get flowClearConstants => '定数をクリア';

  @override
  String get flowMinimum => '最小値';

  @override
  String get flowMaximum => '最大値';

  @override
  String get flowNoteCountFilter => 'ノーツ数フィルター';

  @override
  String get flowMinimumNotes => '最小ノーツ数';

  @override
  String get flowMaximumNotes => '最大ノーツ数';

  @override
  String get flowBPMFilter => 'BPM フィルター';

  @override
  String get flowMinimumBPM => '最小 BPM';

  @override
  String get flowMaximumBPM => '最大 BPM';

  @override
  String get flowVersionFilter => 'バージョンフィルター';

  @override
  String get flowGenreFilter => 'ジャンルフィルター';

  @override
  String get flowTagFilter => 'タグフィルター';

  @override
  String get flowNoTagData => 'タグデータがありません';

  @override
  String get charterNew => '修正を提案';

  @override
  String get charterEmpty => '該当する提案はありません';

  @override
  String get charterProfile => '譜面制作者プロフィール';

  @override
  String get charterAlias => '別名義';

  @override
  String get charterNickname => '通称';

  @override
  String get charterKeyword => '検索語';

  @override
  String get charterCredit => '元の名義';

  @override
  String get charterHistory => '使用名義';

  @override
  String get charterPartners => '合作相手';

  @override
  String get charterWorks => '担当譜面';

  @override
  String get charterSources => '帰属の根拠';

  @override
  String get charterOfficial => '公式情報';

  @override
  String get charterCommunity => 'コミュニティ資料';

  @override
  String get charterCommunityHint => '公開の譜面一覧に基づく情報です。公式発表は未確認です。';

  @override
  String get charterListed => '名義に基づく情報';

  @override
  String get charterPending => '担当者未確認';

  @override
  String get charterPendingHint => '担当者が未確認のため、個人の作品には含めません。';

  @override
  String get charterHistoryHint => '名義を選ぶと、対象譜面と帰属の根拠を確認できます。';

  @override
  String get charterSearchOnly => '通称と検索語は検索専用です。譜面の名義には含めません。';

  @override
  String get charterSeeAll => '全員を表示';

  @override
  String get charterEntry => 'プロフィールを見る';

  @override
  String get charterData => '曲データの名義';

  @override
  String get charterSolo => '個人';

  @override
  String get charterCollaboration => '合作';

  @override
  String get charterExact => '代表名義のみ';

  @override
  String get charterContribute => '譜面制作者情報の修正・投票';

  @override
  String get charterProposalTitle => '制作者名と修正案';

  @override
  String get charterEvidence => '元の名義、曲名、譜面タイプ、難易度、確認できる出典を記入してください。';

  @override
  String get charterReview =>
      '提案は公開されます。プレイヤーは投票や情報提供ができ、管理者の確認後に反映されます。公開名義のみ使用してください。';

  @override
  String get flowCharterFilter => '譜面制作者フィルター';

  @override
  String get flowArtistFilter => 'アーティストフィルター';

  @override
  String get flowClearSelection => '選択をクリア';

  @override
  String flowLevelP0(String p0) {
    return 'レベル $p0';
  }

  @override
  String get flowDXChartsOnly => 'DX 譜面のみ';

  @override
  String get flowTitlesOnly => '曲名のみ';

  @override
  String get flowSearching => '検索中…';

  @override
  String get flowEnterASearchKeyword => 'キーワードを入力してください';

  @override
  String flowP0SongsInTheLibraryEnterA(String p0) {
    return '曲庫は$p0曲です。キーワードを入力してください';
  }

  @override
  String flowP0SongsFound15PerPage(String p0) {
    return '$p0曲が見つかりました・1ページ15曲';
  }

  @override
  String get flowReset => 'リセット';

  @override
  String get flowNoSongsMatchTheseFilters => '条件に一致する楽曲がありません';

  @override
  String get flowTryAWiderConstantRangeOrClear => '定数の範囲を広げるかフィルターを解除してください';

  @override
  String get flowPrevious => '前へ';

  @override
  String get flowNext => '次へ';

  @override
  String flowCoverIndexReadyProcessedP0Covers(String p0) {
    return 'ジャケット索引を作成しました。$p0枚を処理しました';
  }

  @override
  String flowCouldNotBuildIndexP0(String p0) {
    return '索引の作成失敗：$p0';
  }

  @override
  String get flowChooseImageSource => '画像の取得元を選択';

  @override
  String get flowTakePhoto => '写真を撮る';

  @override
  String get flowPhotographCoverArt => 'カメラでジャケットを撮影';

  @override
  String get flowChooseACoverScreenshotFromYourGallery => 'アルバムからジャケット画像を選択';

  @override
  String get flowCameraPermissionRequired => 'カメラの許可が必要です';

  @override
  String flowCouldNotSelectImageP0(String p0) {
    return '画像の選択失敗：$p0';
  }

  @override
  String get flowRecognitionFailedTryAgain => '認識できませんでした。再試行してください';

  @override
  String flowRecognitionErrorP0(String p0) {
    return '認識エラー：$p0';
  }

  @override
  String get flowRebuildCoverIndex => 'ジャケット索引を再作成';

  @override
  String get flowThisClearsTheIndexAndRecalculatesHashes =>
      '現在の索引を削除して全ジャケットのハッシュを再計算します。数十秒かかる場合があります。続けますか？';

  @override
  String get flowRebuild => '再作成';

  @override
  String get flowLoading3 => '読み込み中…';

  @override
  String get flowBuildingCoverIndex => 'ジャケット索引を作成中…';

  @override
  String flowComputingFeaturesForP0Covers(String p0) {
    return '$p0枚のジャケットの特徴を計算';
  }

  @override
  String get flowNeededOnlyOncePleaseWait => '初回のみ必要です。お待ちください';

  @override
  String get flowTakeOrChooseACoverImage => 'ジャケット画像を撮影・選択';

  @override
  String get flowCropTheCoverRegionAfterSelectingFor =>
      '選択後にジャケット部分を切り抜くと認識精度が上がります';

  @override
  String get flowImageReady => '画像の準備完了';

  @override
  String get flowMatchConfidenceIsTooLowThisMay =>
      '一致度が低いため、ジャケット以外の可能性があります。切り抜く範囲を調整して再試行してください';

  @override
  String get flowInputImage => '入力画像';

  @override
  String get flowMatchedCover => '一致したジャケット';

  @override
  String get flowCombinedMatchUnreliable => '総合一致（信頼度低）';

  @override
  String get flowCombinedMatch => '総合一致';

  @override
  String get flowTop10Matches => '認識結果 上位10件';

  @override
  String flowSongP0(String p0) {
    return '楽曲 #$p0';
  }

  @override
  String get flowChooseImage => '画像を選択';

  @override
  String get flowRecognizing => '認識中…';

  @override
  String get flowStartRecognition => '認識を開始';

  @override
  String get flowCropAgain => '再切り抜き';

  @override
  String get flowChooseAgain => '選び直す';

  @override
  String get flowRecognizeAgain => '再認識';

  @override
  String get flowChooseAnother => '別の画像を選択';

  @override
  String get flowCoverIndexReady => 'ジャケット索引の準備完了';

  @override
  String get flowIndexNotBuilt => '索引未作成';

  @override
  String get flowRebuildIndex => '索引を再作成';

  @override
  String get flowCannotReadThisImageTryAnother => '画像を読み込めません。別の画像を試してください';

  @override
  String get flowCropFailedContinuingWithTheOriginalImage =>
      '切り抜きに失敗したため元の画像を使います';

  @override
  String get flowDragTheCornersToSelectCoverArt => '角をドラッグしてジャケット部分を選択';

  @override
  String get flowProcessing => '処理中…';

  @override
  String get flowDragCornersToResizeDragInsideTo => '四隅でサイズ変更・枠内で移動';

  @override
  String get flowNoDivingFishImportTokenSignIn =>
      '単曲 OCR アップロードには水魚の Import-Token が必要です。水魚サイトのプロフィール編集からコピーし、自動同期の個人キー設定に保存してください。';

  @override
  String flowAddedToDivingFishP0(String p0) {
    return '水魚に追加しました：$p0';
  }

  @override
  String flowDivingFishScoreUpdatedP0(String p0) {
    return '水魚の成績を更新しました：$p0';
  }

  @override
  String get flowCannotParseSongIDForLXNSSync => '楽曲 ID を解析できないため落雪に同期できません';

  @override
  String get flowNoLXNSPersonalAPIKeySetIt =>
      'LXNS アカウントが未認可です。先に「連携・認可管理」で LXNS OAuth 認可を完了してください';

  @override
  String get flowPhotographTheCabinetResultScreen => '筐体のリザルトを撮影';

  @override
  String get flowChooseAPhotographedResultScreen => '撮影済みのリザルトを選択';

  @override
  String get flowNoScoreRecognizedCropCloserToThe =>
      '成績を認識できません。リザルト部分をより近く切り抜いて再試行してください';

  @override
  String get flowCorrectRecognitionResults => '認識結果を修正';

  @override
  String get flowRecognitionIsNotAlwaysAccurateEditedValues =>
      '認識には誤りがあり得ます。編集した値はカードの表示に直接反映されます';

  @override
  String get flowDifficulty => '難易度';

  @override
  String get flowSelectASongFirstToListIts => '先に楽曲を選ぶと、その楽曲の難易度を表示します';

  @override
  String flowConstantP0(String p0) {
    return '定数 $p0';
  }

  @override
  String flowConstantP02(String p0) {
    return '・定数 $p0';
  }

  @override
  String get flowAchievement => '達成率（%）';

  @override
  String get flowDXScore => 'DX スコア';

  @override
  String get flowCombo => 'コンボ';

  @override
  String get flowSync => 'シンク';

  @override
  String get flowEmptyMeansNoMarkerSyncMarkersUse =>
      '「なし」はマーク未設定です。シンクは水魚の値（FS / FS+ / FDX / FDX+ / SYNC）で送信します。';

  @override
  String get flowRestoreRecognizedValues => '認識結果に戻す';

  @override
  String get flowEmpty => 'なし';

  @override
  String get flowNoSongData => '楽曲データがありません';

  @override
  String get flowNoMatchingSong => '一致する楽曲がありません';

  @override
  String get flowRecognizingScores => '成績を認識中';

  @override
  String get flowMatchingCoverArtAndTitlesUsuallyTakes =>
      'ジャケットと曲名で照合します。通常は数秒かかります';

  @override
  String get flowPhotographACabinetResultScreen => '筐体リザルトを撮影してください';

  @override
  String get flowRecognizesTitleAchievementDXScoreDifficultyAnd =>
      '曲名・達成率・DX スコア・難易度・FC/FS を認識';

  @override
  String get flowImageReadyTapStartRecognitionBelow =>
      '画像の準備ができました。下の「認識を開始」を押してください';

  @override
  String flowRecognitionCompleteP0P1Succeeded(String p0, String p1) {
    return '認識完了・$p0/$p1件成功';
  }

  @override
  String get flowCouldNotRecognizeAScore => '成績を認識できませんでした';

  @override
  String get flowSongTitleNotRecognized => '曲名を認識できませんでした';

  @override
  String get flowAchievement2 => '達成率';

  @override
  String flowMatchSourceP0(String p0) {
    return '一致した情報：$p0';
  }

  @override
  String get flowEditThisResult => 'この項目を編集';

  @override
  String get flowSyncing => '同期中…';

  @override
  String get flowSyncToDivingFish => '水魚に同期';

  @override
  String get flowSyncToLXNS => '落雪に同期';

  @override
  String flowCannotSyncYetP0(String p0) {
    return 'まだ同期できません：$p0';
  }

  @override
  String flowOtherCandidatesP0(String p0) {
    return '他の候補：$p0';
  }

  @override
  String get flowRecognizeAgain2 => '再認識';

  @override
  String get flowUseAnotherImage => '別の画像に変更';

  @override
  String get flowClearAndChooseAgain => 'クリアして選び直す';

  @override
  String get flowSignInToMaimaiScoreHubFirst => '先に maimai Score Hub にログイン';

  @override
  String get flowResultRecognitionRequiresSignInRequestA =>
      'リザルト認識にはログインが必要です。「舞萌・中二」公式 WeChat のログイン QR を開き、読み取った文字列を入力してください。認証のみ行い、成績の取得や同期はしません。ログイン状態は端末に保存します。';

  @override
  String get flowSigningIn2 => 'ログイン中…';

  @override
  String get flowDragCornersToSelectTheResultArea => '角をドラッグしてリザルト部分を選択';

  @override
  String get flowStoragePermissionIsNeededToSaveVersion =>
      'バージョン画像を保存するにはストレージの許可が必要です。設定で有効にしてください';

  @override
  String get flowImageSavedToGallery => '画像をアルバムに保存しました';

  @override
  String get flowPhotoLibraryAddPermissionRequired =>
      'システム設定で ChiffonMai に写真の追加を許可してください。';

  @override
  String get flowCouldNotSaveToPhotoLibrary => '画像を写真ライブラリに保存できませんでした。';

  @override
  String flowSaveFailedP0(String p0) {
    return '「$p0」を保存できません。空き容量を確認し、画面を開き直してから再試行してください。';
  }

  @override
  String get flowSaveImage => '画像を保存';

  @override
  String get flowJapan => '日本版';

  @override
  String get flowChina => '中国版';

  @override
  String get flowJapanVersion => '日本版バージョン';

  @override
  String get flowChinaVersion => '中国版バージョン';

  @override
  String flowP0VersionsInReleaseOrderTapAn(String p0) {
    return 'リリース順に$p0バージョンを表示します。画像を押すと拡大・保存できます。';
  }

  @override
  String flowP0VersionImageNotAvailableYet(String p0) {
    return '$p0、バージョン画像は準備中';
  }

  @override
  String flowP0ViewVersionImage(String p0) {
    return '$p0、バージョン画像を表示';
  }

  @override
  String get flowImagePending => '画像準備中';

  @override
  String get flowVersionImageNotAvailableYet => 'バージョン画像は準備中です';

  @override
  String get flowTapToEnlarge => 'タップして拡大';

  @override
  String get flowAboutThisComparison => '比較基準について';

  @override
  String get flowNoSongsInThisSection => 'この範囲に楽曲はありません';

  @override
  String get flowChinaDivingFishUpdateFrontier => '中国版（水魚）の更新到達点';

  @override
  String flowJapanDebutP0P1(String p0, String p1) {
    return '日本版初登場 $p0・$p1';
  }

  @override
  String get flowFirstReleaseMeansTheJapanReleaseDate =>
      '初登場日は日本版の日時で、中国版の日時ではありません。候補は初登場日と確認済み未収録バッチから選び、日付がない場合のみ ID を参照します。ID が小さい新曲も含みます。';

  @override
  String flowExcludedP0SongsReleasedEarlyInChina(String p0, String p1) {
    return '中国版先行の$p0曲（$p1）を除外しました。到達点が押し上げられ、未収録曲が候補から外れるのを防ぎます。';
  }

  @override
  String flowP0P1JapanP2(String p0, String p1, String p2) {
    return '#$p0・$p1・日本版 $p2';
  }

  @override
  String get flowNoCachedLibraryYet => '曲庫のキャッシュがありません';

  @override
  String get flowThisPageUsesTheLocalDivingFish =>
      'このページは水魚＋union のローカル曲庫を使用します。\n先にホームで「成績取得とデータ更新」を実行してから戻ってください。';

  @override
  String get flowHowThisPageWorks => 'このページの基準';

  @override
  String get flow1DataSources => '1. データの取得元';

  @override
  String get flowTheLocalLibraryCombinesDivingFishAll =>
      'ローカル曲庫は水魚（中国版全曲）と union（全曲）を統合しています。union のみの曲には isExtra を付け、確認済み中国先行曲の一覧を優先します。このページは完全にオフラインで使えます。';

  @override
  String get flow2DefiningTheUpdateFrontier => '2. 更新到達点の決め方';

  @override
  String get flowRegularChinaSongsInDivingFishAre =>
      '水魚の中国版通常曲を初登場日の新しい順に並べ、先頭を中国版の到達点とします。日付がない・不正な場合は ID を参照します。\n宴（6桁 ID）と maidata 追加曲は対象外です。\n中国版先行曲も除き、実際の未収録曲が隠れないようにします。';

  @override
  String get flow3CompletingTheCandidateList => '3. 候補の補完';

  @override
  String get flowStartWithUnionOnlyRegularSongsUsing =>
      'union のみの通常曲を取り、到達点の日本版初登場日を基準にします。確認済み未収録バッチに古い曲があれば、その最古の日付まで広げます。\n同日や小さい ID も含め、基準日以降の曲をすべて採用します。\n日付がない・不正な場合のみ ID を参照し、確認済み未収録曲は必ず残します。\n古い曲は別に表示し、地域限定とは断定しません。候補は参考で、実際の更新は公式告知に従います。';

  @override
  String get flow4WhatFirstReleaseMeans => '4. 初登場日について';

  @override
  String get flowTheDebutDatesFromDivingFishAnd =>
      '水魚と union の初登場日は日本版の日付で、中国版の配信日ではありません。楽曲詳細の初登場日だけでは中国版の収録状況を判断できないのはこのためです。';

  @override
  String get flowUpdateDataTemporarilyUnavailable => '更新データを取得できません';

  @override
  String get flowRetry => '再試行';

  @override
  String get flowReleaseContents => '配信内容';

  @override
  String get flowCouldNotLoadReleaseDataRetry => '配信データを読み込めません。再試行してください';

  @override
  String get flowNoContentDetails => '内容の詳細はありません';

  @override
  String flowP0OtherItemsNotShown(String p0) {
    return '他$p0件は省略';
  }

  @override
  String get flowLXNSMaimaiDXScoreTracker => '落雪 maimai DX スコアサービス';

  @override
  String get flowPreviousMonthWithUpdates => '更新のある前の月';

  @override
  String flowChooseYearAndMonthCurrentP0P1(String p0, String p1) {
    return '年月を選択。現在：$p0年$p1月';
  }

  @override
  String flowP0P1(String p0, String p1) {
    return '$p0年$p1月';
  }

  @override
  String get flowReleaseRecordOnly => '配信記録のみ';

  @override
  String flowP0UpdatesP1Songs(String p0, String p1) {
    return '$p0回更新・$p1曲';
  }

  @override
  String get flowNextMonthWithUpdates => '更新のある次の月';

  @override
  String get flowRelease => '配信';

  @override
  String flowP0P1P2P3(String p0, String p1, String p2, String p3) {
    return '$p0月$p1日$p2$p3';
  }

  @override
  String flowP0Songs(String p0) {
    return '、$p0曲';
  }

  @override
  String get flowReleaseRecorded => '、配信記録あり';

  @override
  String get flowNotReleasedYet => '  未配信';

  @override
  String get flowReleaseRecord => '配信記録';

  @override
  String flowP0SongsP1Charts(String p0, String p1) {
    return '$p0曲・$p1譜面';
  }

  @override
  String flowMonthP0(String p0) {
    return '$p0月';
  }

  @override
  String get flowChooseYearAndMonth => '年月を選択';

  @override
  String flowYearP0(String p0) {
    return '$p0年';
  }

  @override
  String get flowNoData => 'データがありません';

  @override
  String flowLvP0P1SongsP2Played(String p0, String p1, String p2) {
    return 'Lv.$p0\n全$p1曲\nプレイ済み$p2曲';
  }

  @override
  String flowLvP0P1P2Songs(String p0, String p1, String p2) {
    return 'Lv.$p0 $p1（全$p2曲）';
  }

  @override
  String get flowFilterTitleBackgroundColors => '称号の背景色で絞り込み';

  @override
  String get flowChooseMultipleColors => '複数の色を選択できます';

  @override
  String get flowApply => '適用';

  @override
  String get flowCacheClearedReloading => 'キャッシュを削除しました。再読み込み中…';

  @override
  String get flowCouldNotClearCache =>
      'キャッシュを削除できません。ダウンロード完了後に再試行してください。アプリデータの削除は不要です。';

  @override
  String get flowSearchCollectibleNamesDescriptionsOrIDs => 'コレクション名・説明・ID で検索';

  @override
  String get flowSongRequirements => '楽曲条件あり';

  @override
  String get flowBackgroundColor => '背景色';

  @override
  String get flowIDDescending => 'ID 降順';

  @override
  String get flowIDAscending => 'ID 昇順';

  @override
  String flowP0Items(String p0) {
    return '$p0件';
  }

  @override
  String get flowHasUnlockRequirements => '獲得条件あり';

  @override
  String get flowNoMatchingCollectibles => '一致するコレクションがありません';

  @override
  String get flowClearCacheAndReload => 'キャッシュを削除して再読み込み';

  @override
  String get flowPermissionRequired => '許可が必要です';

  @override
  String get flowStoragePermissionIsNeededToSaveImages =>
      '画像の保存にはストレージの許可が必要です。設定で有効にしてください';

  @override
  String get flowExcludedSongs => '対象外の楽曲';

  @override
  String flowP0SongsExcludedFromRequirements(String p0) {
    return '全$p0曲、条件には含みません';
  }

  @override
  String get flowSongList => '楽曲一覧';

  @override
  String flowP0SongsTotal(String p0) {
    return '合計$p0曲';
  }

  @override
  String flowTranslatedFromP0ByBaiduSLanguage(String p0) {
    return 'AI言語モデルで$p0から翻訳';
  }

  @override
  String get flowTranslateToChinese => '中国語に翻訳';

  @override
  String get flowSaving2 => '保存中';

  @override
  String get flowSaveToGallery => 'アルバムに保存';

  @override
  String get flowCopyLink => 'リンクをコピー';

  @override
  String get flowDescription => '説明';

  @override
  String get flowUnlockRequirements => '獲得条件';

  @override
  String flowP0Details(String p0) {
    return '$p0の詳細';
  }

  @override
  String get flowCollectibleNotFound => 'コレクション情報がありません';

  @override
  String get flowCouldNotRefreshData => 'データを更新できませんでした';

  @override
  String flowQQP0HasNotAuthorizedThisApp(String p0) {
    return 'QQ $p0 は本アプリを未認証です。「アカウントと同期」で認証してください';
  }

  @override
  String get flowAuthorizationNeeded => '認証が必要です';

  @override
  String get flowThisQQHasNotAuthorizedTheApp =>
      'この QQ は本アプリを未認証です。認証ページで完了後、再度データを更新してください';

  @override
  String get flowThisQQHasNotAuthorizedTheApp2 =>
      'この QQ は本アプリを未認証です。ブラウザーで認証ページを開いて連携してください';

  @override
  String flowCouldNotRefreshDataP0(String p0) {
    return 'データの更新失敗：$p0';
  }

  @override
  String get flowSigningOutOfDivingFish => '水魚からログアウト中…';

  @override
  String get flowEnterYourDivingFishUsernameAndPassword =>
      '水魚のユーザー名とパスワードを入力してください';

  @override
  String get flowCouldNotLinkDivingFishTryAgain => '水魚を連携できませんでした。再試行してください';

  @override
  String get flowSyncSucceededRefreshingLocalData => '同期しました。ローカルデータを更新中…';

  @override
  String get flowExportFailedTryAgain => '書き出しに失敗しました。再試行してください';

  @override
  String get flowPreparingSync => '同期の準備中…';

  @override
  String flowP0ScoresSentToDivingFishSign(String p0) {
    return '水魚に$p0件の成績を送信しました。\nローカルデータの自動更新には水魚へのログインが必要です。';
  }

  @override
  String get flowSyncCancelled => '同期をキャンセルしました';

  @override
  String get flowEnterUsernameAndPassword => 'ユーザー名とパスワードを入力してください';

  @override
  String flowWelcomeP0P1(String p0, String p1) {
    return 'ようこそ、$p0$p1';
  }

  @override
  String get flowAdvancedDataRefreshInProgress => '詳細データ更新中…';

  @override
  String get flowRefreshingData => 'データ更新中…';

  @override
  String flowCouldNotLoadAccountDetailsP0(String p0) {
    return 'アカウント情報を取得できません（$p0）';
  }

  @override
  String get flowNickname => 'ニックネーム';

  @override
  String get flowVersionTitle => 'バージョン称号';

  @override
  String get flowRatingRank => 'Rating 段位';

  @override
  String get flowLinkedQQ => '連携 QQ';

  @override
  String get flowChannelID => 'チャンネル ID';

  @override
  String get flowBeginner => '初心者';

  @override
  String get flow1stDan => '初段';

  @override
  String get flow2ndDan => '二段';

  @override
  String get flow3rdDan => '三段';

  @override
  String get flow4thDan => '四段';

  @override
  String get flow5thDan => '五段';

  @override
  String get flow6thDan => '六段';

  @override
  String get flow7thDan => '七段';

  @override
  String get flow8thDan => '八段';

  @override
  String get flow9thDan => '九段';

  @override
  String get flow10thDan => '十段';

  @override
  String get flowShin1stDan => '真初段';

  @override
  String get flowShin2ndDan => '真二段';

  @override
  String get flowShin3rdDan => '真三段';

  @override
  String get flowShin4thDan => '真四段';

  @override
  String get flowShin5thDan => '真五段';

  @override
  String get flowShin6thDan => '真六段';

  @override
  String get flowShin7thDan => '真七段';

  @override
  String get flowShin8thDan => '真八段';

  @override
  String get flowShin9thDan => '真九段';

  @override
  String get flowShin10thDan => '真十段';

  @override
  String get flowShinKaiden => '真皆伝';

  @override
  String get flowUraKaiden => '裏皆伝';

  @override
  String get flowRefreshingMaidata => 'maidata 更新中…';

  @override
  String flowCouldNotOpenQQGroupIDP0(String p0) {
    return 'QQ を開けません。グループ番号 $p0 をコピーしました。QQ で検索して参加してください';
  }

  @override
  String get flowSongSearchFailedTheLibraryMayNot =>
      '楽曲検索に失敗しました。曲庫の読み込みが終わっていない可能性があります';

  @override
  String get flowPreparingToReadCabinetPlayCount => '筐体プレイ回数の取得準備中…';

  @override
  String get flowSigningOutOfDivingFish2 => '水魚からログアウト中…';

  @override
  String get flowStartQRSyncFromHome => 'ホームの同期入口から QR 同期を開始してください';

  @override
  String get flowStartSyncFromHome => 'ホームの同期入口から開始してください';

  @override
  String get flowEnterYourPersonalKeyAboveToEnable => '上の個人キーを入力すると有効にできます';

  @override
  String flowNoP0AccountYetSignInThrough(String p0) {
    return '$p0 のアカウントがありません。「連携と認証の管理」でログインし、データを更新してください';
  }

  @override
  String get flowSyncCredentialsReady => '同期用認証情報の準備完了';

  @override
  String get flowLinkTheCabinetIdentityAboveToEnable => '上の筐体 ID を連携すると有効にできます';

  @override
  String get flowCouldNotReadSyncCredentialsTryAgain =>
      '同期用認証情報を取得できません。再試行してください';

  @override
  String get flowCouldNotReadAutoSyncStatusTry => '自動同期の状態を取得できません。再試行してください';

  @override
  String get flowLinkCabinetIdentityAboveFirst => '先に上で筐体 ID を連携してください';

  @override
  String get flowSyncSetupIncomplete => '同期の設定が未完了';

  @override
  String flowAccountEndingInP0(String p0) {
    return 'アカウント末尾 $p0';
  }

  @override
  String get flowStatusNotConfirmedYet => '状態は未確認です';

  @override
  String flowP0QueueUserPositionP1(String p0, String p1) {
    return '$p0のキュー・ユーザー$p1番目';
  }

  @override
  String get flowEnabledWaitingForSchedule => '有効・定時実行待ち';

  @override
  String get flowSyncing2 => '同期中';

  @override
  String get flowPreviousRoundNoRunYet => '前回・実行記録なし';

  @override
  String get flowPreviousRoundUpToDateNoUpload => '前回は最新・送信不要';

  @override
  String flowPreviousRoundCompleteSubmittedP0(String p0) {
    return '前回完了・$p0件送信';
  }

  @override
  String flowPreviousRoundIncompleteP0(String p0) {
    return '前回未完了$p0';
  }

  @override
  String flowSubmittedP0(String p0) {
    return '・$p0件送信済み';
  }

  @override
  String flowPreviousRoundP0(String p0) {
    return '前回・$p0';
  }

  @override
  String get flowLoadingStatistics => '統計を読み込み中';

  @override
  String get flowUpdateFailed => '更新失敗';

  @override
  String get flowUpdatesEvery3Seconds => '3秒ごとに更新';

  @override
  String get flowQueuedUsers => '待機ユーザー';

  @override
  String get flowPendingTasks => '待機タスク';

  @override
  String get flowProcessing2 => '処理中';

  @override
  String get flowProcessedUsers => '処理済みユーザー';

  @override
  String get flowSuccessfulUsers => '成功ユーザー';

  @override
  String get flowFailedUsers => '失敗ユーザー';

  @override
  String flowSubmittedP0P1(String p0, String p1) {
    return '$p0件送信済み$p1';
  }

  @override
  String flowSkippedP0UnsupportedCharts(String p0) {
    return '、未対応譜面$p0件をスキップ';
  }

  @override
  String flowConfirmedP0Submitted(String p0) {
    return '（$p0件の送信を確認済み）';
  }

  @override
  String get flowWaitingForScheduledRun => '定時実行待ち';

  @override
  String get flowWaitingToBeScheduled => '実行予定待ち';

  @override
  String get flowEnterACabinetLoginQRCodeFirst => '先に筐体ログイン QR を入力してください';

  @override
  String get flowLinkFailedCheckTheQRHasNot =>
      '連携状態を確認し、未連携なら通信環境を確認して新しい QR コードでお試しください。';

  @override
  String get flowEnterYourPersonalKeyFirst => '先に個人キーを入力してください';

  @override
  String get flowAccountChangedRefreshThisPageAndEnter =>
      'アカウントが変わりました。ページを更新して再入力してください';

  @override
  String get flow1SignInThroughMeSignIn =>
      '① 水魚チャ分器（diving-fish.com/maimaidx/prober/）にログインし「プロフィール編集」を開きます。\n②「成績取り込み Token」を発行またはコピーします。\n③ ここに貼り付けて保存します（水魚 OAuth の書き込み権限を認可済みの場合は不要です）。';

  @override
  String get flowQuickSyncing => 'クイック同期中…';

  @override
  String get flowCheckingAWMCGateway => 'AWMC 成績サービスに接続中…';

  @override
  String flowAWMCGatewayUnavailableP0SyncCancelledNo(String p0) {
    return 'AWMC 成績サービスに接続できず、同期は開始されませんでした。通信環境を確認し、後でお試しください。$p0';
  }

  @override
  String flowSyncingToP0ThroughAWMCGateway(String p0) {
    return 'AWMC 経由で $p0 に同期中…';
  }

  @override
  String flowP0ScoresAreUpToDateNo(String p0) {
    return '$p0 の成績は最新です。送信不要です';
  }

  @override
  String flowQuickSyncCompleteSubmittedP1ChangedScores(String p0, String p1) {
    return 'クイック同期完了。$p0に変更のある成績を$p1件送信しました';
  }

  @override
  String flowP0ScoresTotal(String p0) {
    return '合計$p0件の成績';
  }

  @override
  String get flowSentToDivingFishThroughAWMCGateway =>
      'AWMC 経由で Diving Fish に同期しました';

  @override
  String get flowExportedToLXNSThroughAWMCGateway => 'AWMC 経由で LXNS に同期しました';

  @override
  String flowSyncCompleteP0P1(String p0, String p1) {
    return '同期完了。$p0$p1';
  }

  @override
  String get flowNoCachedDivingFishImportTokenSignIn =>
      '水魚の ImportToken が未保存です。経路2（maimai Score Hub）で一度ログイン・同期すると端末に保存されます。';

  @override
  String get flowNoCachedLXNSPersonalAPIKeySync =>
      '落雪の個人 API キーが未保存です。一度同期してキーを入力すると端末に保存されます。';

  @override
  String get flowReadingCabinetPlayCount => '筐体プレイ回数を取得中…';

  @override
  String get flowEndpoint => 'エンドポイント';

  @override
  String get flowResult => '結果';

  @override
  String get flowBusinessOperationSucceeded => '処理成功';

  @override
  String flowUpstreamMessageTruncatedFullLengthP0Characters(String p0) {
    return '返信の一部のみ表示しています（全 $p0 文字）';
  }

  @override
  String get flowDuration => '所要時間';

  @override
  String get flowBilling => '料金';

  @override
  String get flowGetThisTokenFromTheAWMCConsole =>
      'AWMC コンソール（api.wmc.pub）で取得する gw_xxxx 形式の Token です。\n\n⚠️ アカウント操作と残高を利用できる情報です。スクリーンショットやチャット・公開リポジトリへの貼り付けは避けてください。漏えいが疑われる場合はコンソールで失効させ、再発行してください。';

  @override
  String get flowTokenStaysOnThisDeviceCanBe =>
      'Token はこの端末に保存し、いつでも削除できます。バックアップには含みません。';

  @override
  String get flowEnterCabinetQRCode => '筐体 QR コードを入力';

  @override
  String get flowUsedOnlyForThisOperationThenDiscarded =>
      '今回の操作にのみ使用し、保存せず破棄します。次回は改めて入力してください。';

  @override
  String get flowUse => '使用';

  @override
  String get flowThisKeyIsSentOnlyWithThis =>
      '今回の同期でのみ AWMC 経由でキーを渡し、端末には保存しません。';

  @override
  String get flowContinue => '続行';

  @override
  String get flowReversible => '取り消し可否';

  @override
  String get flowYesUploadAgainToOverwrite => '可能（再送信で上書き）';

  @override
  String get flowNo => '不可';

  @override
  String get flowIUnderstandTheEffectsAboveAndConfirm =>
      '上記の影響を確認し、自分のアカウントの QR であることを確認しました';

  @override
  String get flowWrite => '書き込み';

  @override
  String flowImportingScoresWaitingP0Seconds(String p0) {
    return '成績を取り込み中… $p0秒待機';
  }

  @override
  String get flowImportFailed => '取り込み失敗';

  @override
  String get flowScoresAreUpToDateNoUpload => '成績は最新です。送信不要です';

  @override
  String flowQuickSyncCompleteSubmittedP0ChangedScores(String p0) {
    return 'クイック同期完了。変更のある成績を$p0件送信しました';
  }

  @override
  String flowImportCompleteAddedP0UpdatedP1(String p0, String p1) {
    return '取り込み完了。追加$p0件 / 更新$p1件';
  }

  @override
  String flowSkippedP0(String p0) {
    return ' / スキップ$p0件';
  }

  @override
  String flowP0Seconds(String p0) {
    return '（$p0秒）';
  }

  @override
  String flowP0ChartsAreNotYetInAWMC(String p0) {
    return '。$p0譜面は AWMC NET に未収録です';
  }

  @override
  String flowP0Account(String p0) {
    return '$p0 アカウント';
  }

  @override
  String get flowNotLinked => '未連携';

  @override
  String get flowThenChooseRegisterUnderQuickActionsOn =>
      '。右側の「クイック操作」から「登録」を選んでください。';

  @override
  String get flowFollowThePageInstructionsToRegisterA =>
      'ページの案内に従って水魚アカウントを登録してください。';

  @override
  String get flowAfterSigningInOpenEditProfileAt =>
      'ログイン後、右上のプロフィール編集を開き、次の項目を設定してください：';

  @override
  String get flowScoreImportTokenRotateItUsingThe =>
      '成績取り込み Token：通常のスコア取得はパスワード不要の OAuth 認可に移行したため、再発行や入力は不要です（手動 OCR アップロードなど旧機能利用時のみ必要）。';

  @override
  String get flowLinkedQQRequiredAvoidUsingTheSame =>
      '連携 QQ：必須です。サブアカウントと同じ QQ は避けてください。';

  @override
  String get flowNicknameRecommendedWithoutOneTheAppSaves =>
      'ニックネーム：入力を推奨します。空欄の場合は shuiyu:QQ 形式で保存します。';

  @override
  String get flowChannelIDAndRankNoSpecificRequirements =>
      'チャンネル ID と段位：特に指定はありません。';

  @override
  String get flowDisablePreventPublicAPIsFromUsingMy =>
      '「公開 API に自分の成績を使用させない」は無効にしてください。';

  @override
  String get flowDisableMaskingScoresForNonWebQueries =>
      '「ウェブ以外の照会では成績をマスクする」は無効を推奨します。マスクはランキングに影響します。';

  @override
  String get flowRememberToSaveAfterMakingChanges => '変更後は忘れずに保存してください。';

  @override
  String get flowThenChooseNewUserRegistrationInThe =>
      '。左の「新規登録」または中央の「maimai DX アカウント登録」を選んでください。';

  @override
  String get flowFollowThePageInstructionsToRegisterAn =>
      'ページの案内に従って落雪アカウントを登録してください。';

  @override
  String get flowAfterSigningInOpenAccountDetailsIn =>
      'ログイン後、左のアカウント詳細から「外部アプリ」を開いてください：';

  @override
  String get flowOAuthInMeRefreshDataChooseLXNS =>
      'OAuth 認可：アプリの「マイページ → アカウントと認証 → 連携と認証の管理」で落雪ワンタップ認可を選択して完了してください。認可後、ここの OAuth アプリ一覧に ChiffonMai が表示されます。';

  @override
  String get flowPersonalAPIKeyResetItThenPaste =>
      '個人 API キー：落雪の自動同期を使う場合のみ必要です。「API キーをリセット」で発行し、「自動同期」ページに貼り付けて保存してください。手動同期は上の OAuth 認可だけで利用できます。';

  @override
  String get flowYouCanAlsoVisitChiffonChuFromThe =>
      '「プレイ → アーケード」のバナーから ChiffonChu にもアクセスできます。';

  @override
  String get flowMessage => '個別チャット：';

  @override
  String get flowPrivatelyOrFollowTheseStepsInA =>
      '、またはボットのいるグループで次の手順を進めてください：';

  @override
  String get flowSendTheSGWCMAIDStringOrMaimaiQR =>
      '案内に従って SGWCMAID 文字列か maimai QR を送信し、ボットの完了返信を待ってください。';

  @override
  String get flowAndConfigureTheseSettings => '。次の項目を設定してください：';

  @override
  String get flowEnableMakeMyScoresPublicOrScores =>
      '「自分の成績を公開する」を必ず有効にしてください。無効では成績を取得できません。';

  @override
  String get flowImportTokenRegenerateItThenPasteIt =>
      '同期について：AWMC NET の成績同期はインポート Token 不要で利用できます。アプリの「マイページ → アカウントと連携 → 連携・認可管理」で QQ 番号を紐付けるだけで利用できます。';

  @override
  String get flowRotatingATokenReplacesTheOldOne =>
      'Token を再発行すると以前の Token は置き換わります。アプリ内も手動更新してください。未更新では同期できません。';

  @override
  String get flowJoin => '参加：';

  @override
  String get flowCouldNotOpenQQAWMCGroup1 =>
      'QQ を開けません。AWMC グループ1の番号をコピーしました。QQ で検索して参加してください';

  @override
  String get flowCouldNotOpenQQAWMCGroup2 =>
      'QQ を開けません。AWMC グループ2の番号をコピーしました。QQ で検索して参加してください';

  @override
  String get flowCloseImage => '画像を閉じる';

  @override
  String get flowTheAppNeedsYourLinkedQQBefore =>
      '水魚の成績を取得する前に、水魚アカウントセンターで OAuth 認可ログインを行い、連携済みの QQ 番号を読み取る必要があります。';

  @override
  String get flowTheAppIdentifiesYourDivingFishAccount =>
      '本アプリは QQ で水魚アカウントを識別しますが、連携 QQ が空欄です。\nログインの問題ではありません。プロフィールの QQ を入力すると成績を取得できます。';

  @override
  String get flow1OpenDivingFishAndSignIn => '① 水魚の公式サイトを開いてログイン';

  @override
  String get flow2OpenEditProfileEnterLinkedQQ => '② プロフィール編集で連携 QQ を入力して保存';

  @override
  String get flow3ReturnAndTapISavedIt => '③ 戻って「入力済み・再取得」を押す';

  @override
  String get flowSignInToMaimaiScoreHubFirst2 =>
      '先に maimai Score Hub にログインしてください';

  @override
  String get flowPasteOrScanALoginQRCode => 'ログイン QR を貼り付けるか読み取ってください';

  @override
  String get flowUseALoginQRFromTheMaimai =>
      '「舞萌・中二」公式 WeChat のログイン QR を使用してください';

  @override
  String get flowMaimaiScoreHubSignInFailedThe =>
      'ログインできません。新しい maimai の QR コードで maimai Score Hub にログインしてください。';

  @override
  String flowSignInFailedP0(String p0) {
    return 'ログイン失敗：$p0';
  }

  @override
  String get flowNoLXNSPersonalAPIKeySetConfigure =>
      'LXNS アカウントの認可が未完了です。先に「連携・認可管理」で LXNS OAuth 認可を完了してください';

  @override
  String get flowQuickSyncSupportsRoute1Only => 'クイック同期は経路1のみ対応です';

  @override
  String get flowMaimaiScoreHubSessionExpiredSignIn =>
      'maimai Score Hub のログイン期限が切れました。経路2の同期前に再ログインしてください';

  @override
  String get flowSyncCompleteRefreshingLocalData => '同期完了。ローカルデータを更新中…';

  @override
  String get flowLinkDivingFishToObtainAnImportToken =>
      'ImportToken の取得に水魚の連携が必要です。「水魚に同期」を開き直して連携してください';

  @override
  String get flowDoneLocalDataRefreshed => '完了しました。ローカルデータを更新しました';

  @override
  String get flowSyncComplete => '同期完了！';

  @override
  String flowP0ScoresSentToDivingFishData(String p0, String p1) {
    return '水魚に$p0件送信しました。\nデータ更新失敗：$p1';
  }

  @override
  String get flowDivingFishRoute2 => '水魚 経路2';

  @override
  String get flowSyncingScores => '成績を同期中…';

  @override
  String get flowLXNSRoute2 => '落雪 経路2';

  @override
  String get flowPreparingSync2 => '同期の準備中…';

  @override
  String get flowMultiPlatformRoute2 => '複数サービス 経路2';

  @override
  String flowEnterANewQRForP0P1(String p0, String p1) {
    return '$p0（$p1）用の新しい QR を入力してください…';
  }

  @override
  String flowThisQRIsUsedOnlyForThis(String p0, String p1) {
    return 'この QR は今回の$p0（$p1）にのみ使います。他の対象に使った QR は再利用できません。';
  }

  @override
  String get flowDirectQRUpload => 'QR 直接送信';

  @override
  String flowSyncingToP0P1(String p0, String p1) {
    return '$p0（$p1）に同期中…';
  }

  @override
  String flowP0UpToDate(String p0) {
    return '$p0（最新）';
  }

  @override
  String flowP0QuickSyncUpdatedP1(String p0, String p1) {
    return '$p0（クイック同期、$p1件更新）';
  }

  @override
  String flowP0Route1P1(String p0, String p1) {
    return '$p0（経路1）：$p1';
  }

  @override
  String flowP0Route1P1P2(String p0, String p1, String p2) {
    return '$p0（経路1）：$p1 $p2%';
  }

  @override
  String flowP0Route1(String p0) {
    return '$p0（経路1）';
  }

  @override
  String get flowNotSignedInToMaimaiScoreHub =>
      'maimai Score Hub に未ログインのため、水魚の経路2をスキップしました';

  @override
  String flowDivingFishRoute2P0P1(String p0, String p1) {
    return '水魚（経路2）：$p0 $p1%';
  }

  @override
  String flowDivingFishP0(String p0) {
    return '水魚：$p0';
  }

  @override
  String flowDivingFishRoute2P0Scores(String p0) {
    return '水魚（経路2、$p0件）';
  }

  @override
  String get flowNotSignedInToMaimaiScoreHub2 =>
      'maimai Score Hub に未ログインのため、落雪の経路2をスキップしました';

  @override
  String flowLXNSP0(String p0) {
    return '落雪：$p0';
  }

  @override
  String flowLXNSRoute2P0P1(String p0, String p1) {
    return '落雪（経路2）：$p0 $p1%';
  }

  @override
  String flowLXNSRoute2P0Scores(String p0) {
    return '落雪（経路2、$p0件）';
  }

  @override
  String get flowAWMCNETScoreImportTokenNotSet =>
      'AWMC NET 成績取り込み Token が未設定です';

  @override
  String get flowCouldNotReadSavedCredentialsTryAgain =>
      '保存した認証情報を取得できません。再試行してください。';

  @override
  String flowEnterP0(String p0) {
    return '$p0 を入力してください';
  }

  @override
  String get flowPersonalAPIKey => '個人 API キー';

  @override
  String get flowEnterA512DigitQQID => '5～12桁の QQ 番号を入力してください';

  @override
  String get flowCouldNotSaveQQID => 'QQ 番号を保存できませんでした';

  @override
  String get flowSelectAtLeastOneSourceWithCredentials =>
      '認証情報が揃ったソースを1つ以上選択してください';

  @override
  String get flowLXNSAuthorizationCodeMissing => '先に落雪 OAuth 認可を完了してください';

  @override
  String flowNoLookupIDObtainedForP0(String p0) {
    return '$p0 の照会 ID を取得できませんでした';
  }

  @override
  String get flowStartingDataRefresh => 'データ更新を開始…';

  @override
  String get flowDataRefreshComplete => 'データ更新完了';

  @override
  String get flowClearingCaches => 'キャッシュを削除中…';

  @override
  String get flowRefreshingDataInParallel => 'データを並列更新中…';

  @override
  String get flowSongDataRefreshed => '楽曲データ更新済み';

  @override
  String get flowDifficultyDataRefreshed => '難易度データ更新済み';

  @override
  String get flowTagDataRefreshed => 'タグデータ更新済み';

  @override
  String get flowUserDataRetrieved => 'ユーザーデータ取得済み';

  @override
  String get flowCollectibleDataRefreshed => 'コレクション更新済み';

  @override
  String get flowAliasDataRefreshed => '別名データ更新済み';

  @override
  String get flowUnionDataRefreshed => 'Union データ更新済み';

  @override
  String get flowCouldNotFetchDivingFishScores => '水魚の成績を取得できませんでした';

  @override
  String get flowCalculatingRating => 'Rating を計算中…';

  @override
  String get flowSavingData => 'データを保存中…';

  @override
  String flowUploadingSongRankingsP0P1(String p0, String p1) {
    return '単曲ランキングを送信中 $p0/$p1…';
  }

  @override
  String get flowCouldNotRemoveLeaderboardEntries => 'ランキングを削除できませんでした';

  @override
  String get flowAWMCNETScoresRetrieved => 'AWMC NET 成績取得済み';

  @override
  String get flowObtainingAccessToken => 'アクセストークンを取得中…';

  @override
  String get flowRenewingAccessToken => 'アクセストークンを更新中…';

  @override
  String get flowAuthorizationFailedCheckYourCode => '認証に失敗しました。認証コードを確認してください';

  @override
  String get flowLXNSAuthorizationExpiredEnterANewAuthorization =>
      '落雪の認証期限が切れました。再度認証してからお試しください';

  @override
  String get flowAuthorizedRefreshingDataInParallel => '認証しました。データを並列更新中…';

  @override
  String get flowPreparingLXNSData => '落雪のデータを準備';

  @override
  String get flowLXNSProfileRetrieved => '落雪のプレイヤー情報取得済み';

  @override
  String get flowLXNSScoresRetrieved => '落雪の成績取得済み';

  @override
  String get flowCouldNotFetchLXNSProfileOrScores =>
      '落雪のプロフィールまたは成績を取得できませんでした';

  @override
  String get flowCouldNotConvertLXNSScores => '落雪の成績を変換できませんでした';

  @override
  String get flowCalculatingBest50 => 'Best50 を計算中…';

  @override
  String get flowMissingSongDataCannotCalculateLXNSRating =>
      '楽曲データがないため落雪の Rating を計算できません';

  @override
  String get flowInvalidBest50Data => 'Best50 データが不正です';

  @override
  String get flowInvalidBest35Data => 'Best35 データが不正です';

  @override
  String get flowInvalidBest15Data => 'Best15 データが不正です';

  @override
  String flowP0CheckForInvalidData(String p0) {
    return '$p0。不正なデータがないか確認してください';
  }

  @override
  String flowCouldNotUpdateLeaderboardDataP0(String p0) {
    return 'ランキングデータの更新失敗：$p0';
  }

  @override
  String flowLeaderboardUpdateErrorP0(String p0) {
    return 'ランキング更新エラー：$p0';
  }

  @override
  String get flowSongsAndCharts => '楽曲と譜面';

  @override
  String get flowTagsAndAliases => 'タグと別名';

  @override
  String get flowCollectibles => 'コレクション';

  @override
  String get flowMetadataAndExtras => 'メタデータと補助情報';

  @override
  String get flowNormal => '通常';

  @override
  String get flowQuick => 'クイック';

  @override
  String flowLoadingP0Statistics(String p0) {
    return '$p0の統計を読み込み中…';
  }

  @override
  String flowP0StatisticsUnavailable(String p0) {
    return '$p0の統計を取得できません';
  }

  @override
  String flowP0Last100NoRecords(String p0) {
    return '$p0：直近100回 / 記録なし';
  }

  @override
  String flowP0Last100P1SamplesAvgP22(
      String p0, String p1, String p2, String p3) {
    return '$p0：直近100回 / $p1件 / 平均$p2 / 成功$p3';
  }

  @override
  String get flowAverageDuration => '平均時間';

  @override
  String get flowSuccessRate => '成功率';

  @override
  String get flowSuccessfulSamples => '成功件数';

  @override
  String get flowLatestRun => '最近の実行';

  @override
  String get flowStatusUnconfirmed => '状態未確認';

  @override
  String get flowExpectedRetry => '再試行予定';

  @override
  String get flowLastRun => '最近の実行';

  @override
  String get flowRefreshPending => '更新待ち';

  @override
  String get flowStatusRefreshFailedTapToViewOr =>
      '状態を更新できません。タップして確認・再試行してください。以前の結果は今回確認された状態ではありません';

  @override
  String get flowSyncStatusNotReadYet => '同期状態はまだ未取得です';

  @override
  String flowP0UserP1OfP2(String p0, String p1, String p2) {
    return '$p0：ユーザー$p1番目 / $p2人';
  }

  @override
  String flowPreviousRoundP02(String p0) {
    return '前回：$p0';
  }

  @override
  String flowSuccessP0P1(String p0, String p1) {
    return '成功・$p0・$p1';
  }

  @override
  String flowFailedP0P1(String p0, String p1) {
    return '失敗・$p0・$p1';
  }

  @override
  String flowP0UserPositionP1(String p0, String p1) {
    return '$p0：ユーザー$p1番目';
  }

  @override
  String flowSyncFailedP03(String p0) {
    return '同期失敗・$p0';
  }

  @override
  String get flowSyncSucceeded => '同期成功';

  @override
  String flowSyncSucceededP0(String p0) {
    return '同期成功・$p0';
  }

  @override
  String get flowCorrectTheDifficultyCombinationConstantsFirst =>
      '先に難易度の組み合わせの定数入力を修正してください';

  @override
  String flowSearchFailedP0(String p0) {
    return '検索失敗：$p0';
  }

  @override
  String get flowAny => '制限なし';

  @override
  String get flowChooseACharter => '譜面制作者を選択';

  @override
  String get flowSelectCharter => '譜面制作者を選択';

  @override
  String get flowSearchCharters => '譜面制作者を検索';

  @override
  String get flowFilterByCharterName => '譜面制作者の名前で絞り込み…';

  @override
  String get flowChooseAnArtist => 'アーティストを選択';

  @override
  String get flowSelectArtist => 'アーティストを選択';

  @override
  String get flowSearchArtists => 'アーティストを検索';

  @override
  String get flowFilterByArtistName => 'アーティストの名前で絞り込み…';

  @override
  String flowP0Items2(String p0) {
    return '$p0項目';
  }

  @override
  String get flowByDifficulty => '難易度別';

  @override
  String get flowConstant => '定数';

  @override
  String get flowVersion => 'バージョン';

  @override
  String get flowGenre => 'ジャンル';

  @override
  String get flowNotes => 'ノーツ数';

  @override
  String get flowTags => 'タグ';

  @override
  String get flowCharter => '譜面制作者';

  @override
  String get flowArtist => 'アーティスト';

  @override
  String get flowSongID => '楽曲 ID';

  @override
  String get flowSongTitle => '曲名';

  @override
  String get flowArtist2 => 'アーティスト';

  @override
  String get flowAlias => '別名';

  @override
  String get flowTakeAPhotoOrChooseAnImage => '撮影または画像を選択';

  @override
  String get flowCropTheCoverArtInTheImage => '画像内のジャケット部分を切り抜く';

  @override
  String get flowRecognizeAndViewTheClosestSongs => '認識して最も近い楽曲を表示';

  @override
  String get flowTexture => '模様';

  @override
  String get flowColor => '色';

  @override
  String get flowEnterANumber => '数値を入力してください';

  @override
  String get flowCannotBeNegative => '負の数は入力できません';

  @override
  String flowMustNotExceedP0(String p0) {
    return '$p0以下で入力してください';
  }

  @override
  String flowDifficultyP0(String p0) {
    return '難易度 $p0';
  }

  @override
  String get flowLocalLibraryIsEmptyRefreshItFrom =>
      'ローカル曲庫が空です。先にホームで更新してください';

  @override
  String get flowNoSongMatchedTapEditThisResult =>
      '一致する曲がありません。「この項目を編集」で指定してください';

  @override
  String get flowDifficultyNotRecognizedUTAGESyncIsUnsupported =>
      '難易度を認識できません（宴譜面の同期は未対応です）';

  @override
  String get flowNoChartInformationForThisSongIn => '曲庫にこの曲の譜面情報がありません';

  @override
  String flowDifficultyP0DoesNotExistOnlyP1(String p0, String p1) {
    return '難易度$p0はありません（譜面は$p1個のみ）';
  }

  @override
  String get flowAchievementMissingTapEditThisResultTo =>
      '達成率がありません。「この項目を編集」で入力してください';

  @override
  String flowUpdatedOnLXNSP0(String p0) {
    return '落雪を更新しました：$p0';
  }

  @override
  String flowSyncedToLXNSUnchangedP0(String p0) {
    return '落雪に同期済み（変更なし）：$p0';
  }

  @override
  String flowAchievementP0P1(String p0, String p1) {
    return '達成率 $p0% → $p1%';
  }

  @override
  String flowAchievementP0(String p0) {
    return '達成率 $p0%';
  }

  @override
  String flowDXScoreP0P1(String p0, String p1) {
    return 'DX スコア $p0 → $p1';
  }

  @override
  String flowDXScoreP0(String p0) {
    return 'DX スコア $p0';
  }

  @override
  String flowMaximumP0(String p0) {
    return '上限 $p0%';
  }

  @override
  String flowMaximumP02(String p0) {
    return '上限 $p0';
  }

  @override
  String get flowPhotographOrChooseAResultScreen => 'リザルトを撮影・選択';

  @override
  String get flowPhotographStraightAndClearlyForBetterRecognition =>
      '正面から鮮明に撮ると認識精度が上がります';

  @override
  String get flowCheckResultsThenSyncToDivingFish => '結果を確認して水魚・落雪に同期';

  @override
  String get flowStandard => 'スタンダード';

  @override
  String get flowConfidence => '信頼度 —';

  @override
  String flowConfidenceP0(String p0) {
    return '信頼度 $p0%';
  }

  @override
  String get flowCoverArt => 'ジャケット';

  @override
  String get flowTitle => '曲名';

  @override
  String get flowSignInFailedTheQRMayHave =>
      'ログインできません。新しいログイン QR コードを取得し、他の人には共有しないでください。';

  @override
  String get flowAllSongs => '全曲';

  @override
  String get flowInChina => '中国版収録済み';

  @override
  String get flowPendingRelease => '配信待ち';

  @override
  String get flowNotIncluded => '未収録';

  @override
  String get flowNextUpdateCandidates => '次回更新候補';

  @override
  String get flowOlderSongsMissingInChina => '中国版未収録の旧曲';

  @override
  String get flowUTAGE => '宴会場';

  @override
  String get flowChinaRegularSongs => '中国版通常曲';

  @override
  String get flowEarlyChinaReleases => '中国版先行曲';

  @override
  String get flowNoMissingRegularSongsInTheCurrent => '現在の参照範囲に未収録の通常曲はありません。';

  @override
  String flowSortedByIDNotReleaseOrderOfficial(String p0) {
    return 'ID 順で表示します。配信順ではありません。実際の更新は公式告知に従います。$p0';
  }

  @override
  String get flowTheseSongsPredateTheReferenceStartOr =>
      '参照開始日より古い曲、または日付がなく ID が小さい曲です。地域限定・コラボ限定・未追加の旧曲の可能性がありますが、今後配信されないとは限りません。';

  @override
  String get flowUTAGEDoesNotFollowVersionUpdatesListed =>
      '宴譜面はバージョン更新と連動しません。参考として表示しています。';

  @override
  String get flowRegularDivingFishChinaSongsNewestDebut =>
      '水魚の中国版通常曲を初登場日の新しい順に表示します。先頭がこのページの更新到達点です。';

  @override
  String get flowTheseSongsReachedChinaBeforeJapanTheir =>
      '日本版より先に中国版へ配信された曲です。新しい ID が到達点を押し上げて未収録曲を隠すため、別に表示します。';

  @override
  String flowVersionsInvolvedP0(String p0) {
    return '\n対象バージョン：$p0';
  }

  @override
  String flowP0P1Songs(String p0, String p1) {
    return '$p0：$p1曲';
  }

  @override
  String get flowChartDateSource => '譜面の日付の取得元：';

  @override
  String get flowReleaseDataSource => '配信データの取得元：';

  @override
  String get flowUpdatesOnThisDay => '当日の更新';

  @override
  String flowP0P1P2(String p0, String p1, String p2) {
    return '$p0月$p1日（$p2）';
  }

  @override
  String get flowAll => 'すべて';

  @override
  String get flowPlayed => 'プレイ済み';

  @override
  String get flowUnplayed => '未プレイ';

  @override
  String flowP0Types(String p0) {
    return '$p0種類';
  }

  @override
  String get flowThisCollectibleHasNoImage => 'このコレクションに画像はありません';

  @override
  String flowCouldNotSaveImageP0(String p0) {
    return '画像の保存失敗：$p0';
  }

  @override
  String get flowThisCollectibleHasNoImageLink => 'このコレクションに画像リンクはありません';

  @override
  String get flowLinkCopied => 'リンクをコピーしました';

  @override
  String get flowCouldNotCopyLink => 'リンクをコピーできませんでした';

  @override
  String get flowRequiredDifficulty => '必要な難易度';

  @override
  String get flowMinimumAchievement => '最低達成率';

  @override
  String get flowRequiredNoteSpeed => '必要なノーツ速度';

  @override
  String get flowRequiredCombo => '必要なコンボ';

  @override
  String get flowRequiredSync => '必要なシンク';

  @override
  String get flowJapaneseEnglish => '日本語＋英語';

  @override
  String get flowEnglish => '英語';

  @override
  String get flowJapanese => '日本語';

  @override
  String flowP0Seconds2(String p0) {
    return '$p0秒';
  }

  @override
  String flowP0Minutes(String p0) {
    return '$p0分';
  }

  @override
  String flowP0MinP1Sec(String p0, String p1) {
    return '$p0分$p1秒';
  }

  @override
  String flowP0Hours(String p0) {
    return '$p0 時間';
  }

  @override
  String flowP0HoursP1Min(String p0, String p1) {
    return '$p0 時間 $p1 分';
  }

  @override
  String get flowJustNow => 'たった今';

  @override
  String get flowWaitingForUpstreamQuota => '同期可能になるまで待機中';

  @override
  String get flowWaitingForUpstreamService => '成績サービスの復旧待ち';

  @override
  String get flowWaitingForUpstreamGateway => '成績サービスへの再接続待ち';

  @override
  String get flowWaitingForUpstreamProcessing => '成績の処理待ち';

  @override
  String flowP0RetryAroundP1(String p0, String p1) {
    return '$p0、$p1頃に再試行';
  }

  @override
  String flowP0RetryingSoon(String p0) {
    return '$p0、まもなく再試行';
  }

  @override
  String get flowProcessingTimedOut => '処理タイムアウト';

  @override
  String get flowQuotaInsufficient => '現在同期の利用枠がありません';

  @override
  String get flowUpstreamUnavailable => '成績サービスが一時的に利用できません';

  @override
  String get flowUploadIncomplete => 'アップロード未完了';

  @override
  String get flowUploadCredentialsExpired => 'アップロード認証情報の期限切れ';

  @override
  String get flowCouldNotReadTargetScores => '対象の成績を取得できません';

  @override
  String get flowCouldNotReadLibrary => '曲庫を取得できません';

  @override
  String get flowCouldNotReadCabinetData => '筐体データを取得できません';

  @override
  String get flowNoScoresToSync => '同期できる成績がありません';

  @override
  String get flowInterruptedByServiceRestart => 'サービス再起動で中断';

  @override
  String get flowProcessingWindowEnded => '処理時間帯が終了';

  @override
  String get flowRoundDataExpired => '今回のデータは失効しました';

  @override
  String get flowTaskCancelled => 'タスクをキャンセルしました';

  @override
  String get flowPreparingQuickSync => 'クイック同期を準備中…';

  @override
  String flowElapsedP0P1(String p0, String p1) {
    return '経過 $p0$p1';
  }

  @override
  String flowLimitP0Min(String p0) {
    return ' / 上限$p0分';
  }

  @override
  String get flowWaitingForProcessingToStart => '処理開始待ち';

  @override
  String flowCabinetDataCollectedP02(String p0) {
    return '筐体データ取得 $p0';
  }

  @override
  String flowUploadingP0P1P2(String p0, String p1, String p2) {
    return 'アップロード $p0/$p1件$p2';
  }

  @override
  String flowReadingCabinetScoresPageP0(String p0) {
    return '筐体成績を取得・$p0ページ';
  }

  @override
  String flowSubmittedP02(String p0) {
    return '$p0件送信';
  }

  @override
  String flowSkippedP0UnsupportedCharts2(String p0) {
    return '未対応譜面$p0件をスキップ';
  }

  @override
  String flowUnchangedP0(String p0) {
    return '変更なし$p0件';
  }

  @override
  String flowP0TookP1(String p0, String p1) {
    return '$p0・所要時間 $p1';
  }

  @override
  String get flowAccountAndSync => 'アカウントと同期';

  @override
  String get flowAccountAndSyncHint => 'アカウント・認証・成績同期を管理';

  @override
  String get flowFishAccount => '水魚アカウント';

  @override
  String get flowReadingAccountState => 'アカウント状態を確認中';

  @override
  String get flowNotSignedIn => '未ログイン';

  @override
  String get flowSignInFishAgain => '水魚に再ログイン';

  @override
  String get flowUseFishForToken => '水魚の認証情報で ImportToken を取得';

  @override
  String get flowScoreSync => '成績同期';

  @override
  String get flowSyncSourcesHint => 'maimai の成績を外部サービスに同期';

  @override
  String get flowImportTokenNotSet => '成績取り込み Token 未設定';

  @override
  String get flowTitleCollectible => '称号';

  @override
  String get flowIconCollectible => 'アイコン';

  @override
  String get flowPlateCollectible => 'ネームプレート';

  @override
  String get flowFrameCollectible => 'フレーム';

  @override
  String get flowTravelBuddyCollectible => 'つあーメンバー';

  @override
  String get flowPartnerCollectible => 'パートナー';

  @override
  String get flowAwmcGateway => 'AWMC 成績サービス';

  @override
  String get flowNormalSource => '中国版曲庫';

  @override
  String get flowExtraSource => '海外版曲庫';

  @override
  String get flowQrPrivateNotice =>
      '成績同期と同じ SGWCMAID で始まる QR 文字列です。WeChat やカメラの認識結果からコピーできます。\n\n⚠️ 筐体のログイン認証情報です。自分のアカウントにのみ使用してください。';

  @override
  String get flowReadingExistingScoresOnTheTargetAccount => '対象アカウントの既存成績を取得中…';

  @override
  String get flowCheckingChartsSupportedByTheTarget => '対象サービスの対応譜面を確認中…';

  @override
  String flowReadingCabinetScoresP0PagesRead(String p0) {
    return '筐体の成績を取得中・$p0ページ取得済み';
  }

  @override
  String get flowReadingCabinetScores => '筐体の成績を取得中…';

  @override
  String get flowPreparingChartsComboAndSyncMarkers => '譜面・コンボ・シンク情報を整理中…';

  @override
  String flowUploadingScoresP0P1P2(String p0, String p1, String p2) {
    return '成績をアップロード中（$p0 / $p1件$p2）';
  }

  @override
  String flowP0Submitted(String p0) {
    return '、$p0件送信済み';
  }

  @override
  String get flowSyncComplete2 => '同期完了';

  @override
  String get flowWaitingForUpstreamQuota2 => '同期可能になるまで待機中…';

  @override
  String get flowWaitingForUpstreamService2 => '成績サービスの復旧待ち…';

  @override
  String flowReadingExistingScoresOnP0(String p0) {
    return '$p0 の既存成績を取得中…';
  }

  @override
  String flowCheckingChartsSupportedByP0(String p0) {
    return '$p0 の対応譜面を確認中…';
  }

  @override
  String get flowComparingChangesAndPreparingUploads => '変更を比較して送信内容を準備中…';

  @override
  String flowUploadingToP0P1P2P3(String p0, String p1, String p2, String p3) {
    return '$p0 にアップロード中：$p1 / $p2件$p3';
  }

  @override
  String get flowValidatingQRCode2 => 'QR コードを確認中…';

  @override
  String get flowCreatingScoreFetchTask => '成績取得タスクを作成中…';

  @override
  String get flowBotIsSendingAFriendRequest => 'ボットがフレンド申請を送信中…';

  @override
  String get flowFriendAddedCreatingScoreFetchTask =>
      'フレンドを追加しました。成績取得タスクを作成中…';

  @override
  String get flowSyncingToDivingFish => '水魚に同期中…';

  @override
  String flowSyncCompleteP0ScoresSynced(String p0) {
    return '同期完了。$p0件の成績を同期しました';
  }

  @override
  String get flowSubmittingQRCode => 'QR コードを送信中…';

  @override
  String get flowSyncingToLXNS => '落雪に同期中…';

  @override
  String flowSyncCompleteP0ScoresSyncedToLXNS(String p0) {
    return '同期完了。落雪に$p0件の成績を同期しました';
  }

  @override
  String get flowAcceptTheFriendRequestOnNETOr => 'NET または筐体でフレンド申請を承認してください';

  @override
  String flowFetchingScoresP0P1(String p0, String p1) {
    return '成績を取得中…（$p0/$p1）';
  }

  @override
  String get flowFetchingScores => '成績を取得中…';

  @override
  String get flowFetchingFriendList => 'フレンド一覧を取得中…';

  @override
  String get flowTaskQueuedWaitingForProcessing => 'タスクがキューに入りました。処理待ち…';

  @override
  String get flowPreviewingData => 'データを確認中…';

  @override
  String get flowSigningIn3 => 'ログイン中…';

  @override
  String flowReadingChartScoresP0Records(String p0) {
    return '譜面成績を取得中…（$p0件）';
  }

  @override
  String get flowReadingChartScores => '譜面成績を取得中…';

  @override
  String get flowSigningOut => 'ログアウト中…';

  @override
  String get flowCleaningUp => '後処理中…';

  @override
  String flowSavingScoresP0Records(String p0) {
    return '成績を保存中…（$p0件）';
  }

  @override
  String get flowSavingScores => '成績を保存中…';

  @override
  String flowReadingComboAndSyncMarkersFromP0(String p0) {
    return '$p0 のコンボ・シンク情報を取得中…';
  }

  @override
  String flowCheckingChartsSupportedByP02(String p0) {
    return '$p0 の対応譜面を確認中…';
  }

  @override
  String get flowReadingCabinetScoresForThisRound => '今回の筐体成績を取得中…';

  @override
  String flowUpdatingP0ScoresP1P2(String p0, String p1, String p2) {
    return '$p0 の成績を更新中（$p1/$p2）…';
  }

  @override
  String flowQuickSyncCompleteUpdatedP0Scores(String p0) {
    return 'クイック同期完了：$p0件更新';
  }

  @override
  String flowSkippedP0UnchangedScores(String p0) {
    return '、変更のない$p0件をスキップ';
  }

  @override
  String flowP0ChartsUnmatchedOrUnsupported(String p0) {
    return '、$p0譜面は未一致または未対応';
  }

  @override
  String get flowCheckingAWMCGateway2 => 'AWMC 成績サービスに接続中…';

  @override
  String get flowQuicklyReadingCabinetScores => '筐体成績をクイック取得中…';

  @override
  String get flowClearSignIn => '現在のログイン状態を解除';

  @override
  String flowBoundQq(String qq) {
    return '連携 QQ：$qq';
  }

  @override
  String get flowStatsNotUpdated => '未更新';

  @override
  String get flowStatsJustUpdated => '更新したばかり';

  @override
  String flowStatsSecondsAgo(String count) {
    return '$count秒前に更新';
  }

  @override
  String flowStatsMinutesAgo(String count) {
    return '$count分前に更新';
  }

  @override
  String flowStatsHoursAgo(String count) {
    return '$count時間前に更新';
  }

  @override
  String get flowCacheNeverExpires => '有効期限なし';

  @override
  String get flowCacheNoTimestamp => 'キャッシュの日時なし';

  @override
  String get flowCacheAbsent => 'キャッシュなし';

  @override
  String get flowCacheExpiredPrefix => '期限切れ';

  @override
  String flowCacheExpired(String duration) {
    return '$duration前に期限切れ';
  }

  @override
  String flowCacheRemaining(String duration) {
    return '残り$duration';
  }

  @override
  String flowCacheDaysHours(String days, String hours) {
    return '$days日$hours時間';
  }

  @override
  String flowCacheDays(String days) {
    return '$days日';
  }

  @override
  String flowCacheHoursMinutes(String hours, String minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String flowCacheHours(String hours) {
    return '$hours時間';
  }

  @override
  String flowCacheMinutes(String minutes) {
    return '$minutes分';
  }

  @override
  String get flowRankingShowIdentity => 'ニックネームとアイコンを公開';

  @override
  String get flowRankingIdentityHint =>
      '無効時は匿名名と初期アイコンを表示します。選択したアイコンは保存・同期します。';

  @override
  String get flowRankingShowBrief => 'ランキングの簡易プロフィールを公開';

  @override
  String get flowRankingBriefHint =>
      '称号・装飾・つあーメンバー・パートナー・レベル・ベスト成績を公開します。ログインか本人確認が必要です。初期設定は無効です。';

  @override
  String get flowCacheFishSongs => '楽曲（水魚）';

  @override
  String get flowCacheUnionSongs => '楽曲（Union）';

  @override
  String get flowCacheDifficulties => '譜面定数';

  @override
  String get flowCacheTags => 'タグ';

  @override
  String get flowCacheAlias1 => '別名：取得元1';

  @override
  String get flowCacheAlias2 => '別名：取得元2';

  @override
  String get flowCacheAlias3 => '別名：取得元3';

  @override
  String get flowCacheTitles => 'コレクション：称号';

  @override
  String get flowCacheIcons => 'コレクション：アイコン';

  @override
  String get flowCachePlates => 'コレクション：ネームプレート';

  @override
  String get flowCacheFrames => 'コレクション：フレーム';

  @override
  String get flowCacheTravelBuddies => 'コレクション：つあーメンバー';

  @override
  String get flowCachePartners => 'コレクション：パートナー';

  @override
  String get flowCacheUnionMetadata => 'Union メタデータ';

  @override
  String get flowCacheFishDescription => '全楽曲データ（水魚）';

  @override
  String get flowCacheUnionDescription => '追加の独自楽曲（godserver）';

  @override
  String get flowCacheConstantDescription => '譜面定数（水魚 chart_stats）';

  @override
  String get flowCacheTagDescription => 'DXRating 譜面タグ';

  @override
  String get flowCacheTitleDescription => '落雪の称号';

  @override
  String get flowCacheIconDescription => '落雪のアイコン';

  @override
  String get flowCachePlateDescription => '落雪のネームプレート';

  @override
  String get flowCacheFrameDescription => '落雪のフレーム';

  @override
  String get flowCacheTravelBuddyDescription => 'AWMC つあーメンバー';

  @override
  String get flowCachePartnerDescription => 'AWMC パートナー';

  @override
  String get flowCacheMetadataDescription => 'プレイ可能地域（cn/jp）など';

  @override
  String get flowCacheMaidataDescription => '譜面カタログ（単曲譜面はオンデマンド取得）';

  @override
  String get flowSongDetails => '楽曲詳細';

  @override
  String get flowExpandOrCollapseSongInformation => '楽曲情報を開閉';

  @override
  String get flowFavorited => 'お気に入り登録済み';

  @override
  String get flowAddToAFavoritesFolder => 'お気に入りフォルダに追加';

  @override
  String flowCreatedP0AndAddedThisChart(String p0) {
    return '「$p0」を作成し、この譜面を追加しました';
  }

  @override
  String get flowNoFavoritesFoldersYet => 'お気に入りフォルダがありません';

  @override
  String get flowCreateAFavoritesFolderFirst => '先にお気に入りフォルダを作成してください';

  @override
  String flowP0Charts(String p0) {
    return '$p0譜面';
  }

  @override
  String get flowNewFavoritesFolder => 'お気に入りフォルダを作成';

  @override
  String get flowEnterAFolderName => 'フォルダ名を入力してください';

  @override
  String get flowCreate => '作成';

  @override
  String get flowPause => '一時停止';

  @override
  String get flowPlay => '再生';

  @override
  String flowP0P1SBufferedAhead(String p0, String p1) {
    return '$p0：$p1秒先までバッファ済み';
  }

  @override
  String get flowCouldNotLoadThePVCheckYour =>
      'PVを読み込めませんでした。接続を確認して再試行してください。';

  @override
  String get flowBackToSongDetails => '楽曲詳細に戻る';

  @override
  String get flowCopiedToClipboard => 'クリップボードにコピーしました';

  @override
  String get flowExportZIPZip => 'ZIPで書き出す (.zip)';

  @override
  String get flowMaidataTxtCoverArtAndAudioIn =>
      'maidata.txt・ジャケット・音源（pv.mp4 は任意）の汎用譜面パッケージ';

  @override
  String get flowExportAstroDXChartAdx => 'AstroDX譜面を書き出す (.adx)';

  @override
  String get flowOpenInAstroDXToInstallTheChart => 'AstroDXで開くと譜面をインストールできます';

  @override
  String get flowChooseWhereToSaveTheChartPackage => '譜面パッケージの保存先を選択';

  @override
  String get flowChooseWhereToSaveTheAstroDXChart => 'AstroDX譜面の保存先を選択';

  @override
  String flowExportFailedP0(String p0) {
    return '書き出しに失敗しました：$p0';
  }

  @override
  String get flowSelectDifficulty => '難易度を選択';

  @override
  String get flowRenderedChartsAreForReferenceAndMay =>
      '表示される譜面は参考用で、公式譜面とは異なる場合があります。高密度の譜面では、アプリの停止や終了を防ぐため、再生位置を頻繁に変更しないでください。';

  @override
  String get flowLoadAudio => '音源を読み込む';

  @override
  String get flowTurnOffToLoadTheChartWithout => 'オフにすると音源をダウンロードせずに譜面を読み込みます';

  @override
  String get flowFetchingChartConstants => '譜面定数を取得中…';

  @override
  String flowSongIDP0(String p0) {
    return '楽曲ID $p0';
  }

  @override
  String get flowChartCode => '譜面コード';

  @override
  String get flowCopy => 'コピー';

  @override
  String get flowExporting => '書き出し中';

  @override
  String get flowExport => '書き出す';

  @override
  String get flowRender => '表示';

  @override
  String flowVideoGeneratedTapSaveToPhotosOn(String p0, String p1, String p2) {
    return '動画を生成しました。書き出しページの「写真に保存」を押してください：$p0×$p1・$p2 MB';
  }

  @override
  String flowLoadedMaidataWithP0Difficulties(String p0) {
    return 'maidataを読み込み、$p0個の難易度を解析しました';
  }

  @override
  String get flowUnsupportedEncodingUseUTF8OrShift =>
      '文字コードに対応していません。UTF-8またはShift-JISを使用してください。';

  @override
  String flowCouldNotOpenTheFilePickerP0(String p0) {
    return 'ファイル選択を開けませんでした：$p0';
  }

  @override
  String get flowCoverArtSelected => 'ジャケットを選択しました';

  @override
  String get flowCoverArtSelectedUsingItsOriginalPath => '元のパスでジャケットを選択しました';

  @override
  String flowCouldNotOpenTheImagePickerP0(String p0) {
    return '画像選択を開けませんでした：$p0';
  }

  @override
  String get flowAudioSelected => '音源を選択しました';

  @override
  String get flowAudioSelectedUsingItsOriginalPath => '元のパスで音源を選択しました';

  @override
  String flowCouldNotOpenTheAudioPickerP0(String p0) {
    return '音源選択を開けませんでした：$p0';
  }

  @override
  String flowTheFileForP0IsMissingAnd(String p0) {
    return '「$p0」のファイルが見つからないため、一覧から削除しました';
  }

  @override
  String flowCouldNotParseAgainP0(String p0) {
    return '再解析に失敗しました：$p0';
  }

  @override
  String get flowDeleteThisRecord => 'この記録を削除';

  @override
  String flowRemoveP0FromRecentlyParsedChartsAnd(String p0) {
    return '「$p0」を最近の解析から削除し、保存したファイルも削除しますか？';
  }

  @override
  String get flowDelete => '削除';

  @override
  String get flowCouldNotReadThisFileTryAnother =>
      'ファイルを読み込めませんでした。別の取得元をお試しください。';

  @override
  String flowImportFailedP0(String p0) {
    return '読み込みに失敗しました：$p0';
  }

  @override
  String get flowNoMaidataTxtFoundThisIsNot =>
      'maidata.txt がありません。譜面パックにファイルが含まれているか確認してから取り込んでください。';

  @override
  String get flowUnsupportedMaidataTxtEncodingUseAUTF =>
      'maidata.txtの文字コードに対応していません。UTF-8またはShift-JISの譜面パッケージを使用してください。';

  @override
  String flowImportedAllThreeFilesFromP0Found(String p0, String p1) {
    return '$p0から3ファイルを読み込み、$p1個の難易度を解析しました';
  }

  @override
  String flowImportedMaidataP0DifficultiesNoP1In(String p0, String p1) {
    return 'maidata（$p0難易度）を読み込みました。パッケージ内に$p1がないため、必要に応じて手動で選択してください。';
  }

  @override
  String get flowRecentlyParsed => '最近の解析';

  @override
  String get flowTapToParseTheArchivedFilesAgain => 'タップで保存ファイルを再解析、長押しで削除';

  @override
  String get flowSelectAMaidataFileFirst => '先にmaidataファイルを選択してください';

  @override
  String get flowNoValidDifficultiesFound => '有効な難易度がありません';

  @override
  String get flowTurnOffToLoadTheChartWithout2 => 'オフにすると音源なしで譜面を読み込みます';

  @override
  String get flowSelectionCleared => '選択を解除しました';

  @override
  String get flowCustomChart => 'カスタム譜面';

  @override
  String get flowImportAChartPackage => '譜面パッケージを読み込む';

  @override
  String get flowSelectAnAdxOrZipPackageTo =>
      '.adxまたは.zipを選択すると、maidata.txt・ジャケット・音源を展開します';

  @override
  String get flowExtracting => '展開中…';

  @override
  String get flowSelectChartPackage => '譜面パッケージを選択';

  @override
  String get flowOrSelectTheThreeFilesSeparately => 'または3ファイルを個別に選択';

  @override
  String get flowSelectMaidataTxt => 'maidata.txtを選択';

  @override
  String get flowRequiredATextFileContainingChartData => '必須：譜面データを含むtxtファイル';

  @override
  String get flowSelectCoverArt => 'ジャケットを選択';

  @override
  String get flowOptionalChartBackgroundImagePNGJPG => '任意：譜面の背景画像（png/jpg）';

  @override
  String get flowSelectAudio => '音源を選択';

  @override
  String get flowOptionalChartMusicMP3WAVOGG => '任意：譜面の音源（mp3/wav/ogg）';

  @override
  String get flowParsedDifficulties => '解析した難易度：';

  @override
  String get flowStartPlayback => '再生開始';

  @override
  String get flowInstructions => '使い方：';

  @override
  String get flowOption1SelectAnAdxOrZip =>
      '方法1：「譜面パッケージを選択」で.adxや.zipを選び、3ファイルをまとめて読み込みます';

  @override
  String get flowOption2TapARecentlyParsedEntry =>
      '方法2：「最近の解析」の記録から、以前使用したパッケージを再解析します';

  @override
  String get flowOption3SelectMaidataTxtCoverArt =>
      '方法3：maidata.txt・ジャケット・音源を個別に選択します';

  @override
  String get flow1MaidataTxtIsRequiredTheOther =>
      '1. maidata.txtは必須です。他の2ファイルは省略できます';

  @override
  String get flow2DifficultiesAreDetectedAutomatically => '2. 譜面の難易度は自動で解析されます';

  @override
  String get flow3SelectADifficultyThenStartPlayback => '3. 表示したい難易度を選択して再生します';

  @override
  String flowSelectedP0(String p0) {
    return '選択済み：$p0';
  }

  @override
  String get flowChooseAgain2 => '選び直す';

  @override
  String get flowChooseFile => 'ファイルを選択';

  @override
  String get flowChooseWhereToSaveTheSong => '楽曲の保存先を選択';

  @override
  String get flowDownloaded => 'ダウンロードしました';

  @override
  String get flowGoToCurrentSong => '再生中の楽曲へ移動';

  @override
  String get flowRebuildLibrary => 'ライブラリを再構築';

  @override
  String get flowMusicPlayerSettings => '音楽プレイヤー設定';

  @override
  String get flowShowFloatingPlayerAfterLeavingThisPage =>
      'ページを離れたときにフローティングプレイヤーを表示';

  @override
  String get flowWhenOffLeavingTheMusicPlayerWill =>
      'オフにすると、音楽プレイヤーを離れてもフローティングプレイヤーを表示しません';

  @override
  String get flowSearchTitleArtistGenreAliasBPMID =>
      '曲名・アーティスト・ジャンル・別名・BPM・IDで検索';

  @override
  String get flowNowPlaying => '再生中';

  @override
  String get flowPaused => '一時停止中';

  @override
  String get flowUnknownArtist => '不明なアーティスト';

  @override
  String get flowDownloadSong => '楽曲をダウンロード';

  @override
  String get flowAddToPlayNext => '次に遊びたい曲に追加';

  @override
  String get flowAddedToPlayNext => '次に遊びたい曲に追加しました';

  @override
  String get flowPlayMusic => '音楽を再生';

  @override
  String get flowNothingPlayingYet => '再生中の音楽がありません';

  @override
  String get flowPreparingAudio => '音源を準備中…';

  @override
  String get flowPrevious2 => '前の曲';

  @override
  String get flowNext2 => '次の曲';

  @override
  String get flowChooseSortOrder => '並び順を選択';

  @override
  String get flowDXScoreRate => 'でらっくスコア率';

  @override
  String get flowAchievementFilter => '達成率で絞り込み';

  @override
  String get flowComboSyncFilter => 'コンボ・シンクで絞り込み';

  @override
  String get flowAnyOptionWithinAGroupMatchesWhen =>
      '同じグループ内はどれかに一致すれば対象になります。コンボとシンクの両方を選ぶと、両条件を満たす必要があります。';

  @override
  String get flowCloseSearch => '検索を閉じる';

  @override
  String get flowSearchSongTitleOrConstant => '曲名や定数で検索';

  @override
  String get flowNoCachedDataFound => 'キャッシュデータがありません';

  @override
  String get flowTapASegmentOrStatisticToFilter => '色や集計項目をタップで絞り込み・計';

  @override
  String get flowEntries => '件';

  @override
  String flowFilteredByP0TapAgainToClear(String p0) {
    return '$p0で絞り込み中・再タップで解除';
  }

  @override
  String flowP0P1EntriesTapToFilter(String p0, String p1) {
    return '$p0 $p1件、タップして絞り込み';
  }

  @override
  String get flowComboSync => 'コンボ・シンク';

  @override
  String get flowPerPage => '1ページの件数';

  @override
  String flowP0Entries(String p0) {
    return '計$p0件';
  }

  @override
  String get flowList => '一覧';

  @override
  String get flowUnknownSong => '不明な楽曲';

  @override
  String get flowSelectMultipleAnySelectedOptionMatches =>
      '複数選択可。いずれかに一致すれば対象です';

  @override
  String flowClearP0(String p0) {
    return '$p0を解除';
  }

  @override
  String get flowQuickOptions => 'クイック選択';

  @override
  String get flowCustomRange => '範囲を指定';

  @override
  String get flowExportAsImage => '画像で書き出す';

  @override
  String get flowSelectCategory => '種類を選択';

  @override
  String get flowLevel => 'レベル';

  @override
  String get flowNoChartDesignerDataFound => '譜面制作者のデータがありません';

  @override
  String get flowSelectVersion => 'バージョンを選択';

  @override
  String get flowNoComposerDataFound => 'アーティストのデータがありません';

  @override
  String get flowNoGenreDataFound => 'ジャンルのデータがありません';

  @override
  String get flowSelectGenre => 'ジャンルを選択';

  @override
  String flowP0P1Songs2(String p0, String p1) {
    return '$p0（$p1曲）';
  }

  @override
  String get flowSelectLevel => 'レベルを選択';

  @override
  String get flowNoCompletedSongsYet => '達成済みの楽曲がありません';

  @override
  String get flowNoIncompleteSongs => '未達成の楽曲がありません';

  @override
  String get flowStoragePermissionIsRequiredToExportImages =>
      '写真への書き出しにはストレージ権限が必要です。設定で許可してください。';

  @override
  String get flowPersonalizedScores => '条件別成績';

  @override
  String flowExportFailedP02(String p0) {
    return '書き出しに失敗しました：$p0';
  }

  @override
  String get flowCouldNotOpenTheAuthorizationPageLink =>
      '認証ページを開けませんでした。リンクをコピーしました。';

  @override
  String get flowFetchingFriendDataAndComparing => 'フレンドのデータを取得・比較中…';

  @override
  String flowCompareMyP0ScoresWithMyFriend(String p0) {
    return '自分の$p0の成績と、この取得元のフレンドの成績を比較';
  }

  @override
  String flowEnterYourFriendSP0(String p0) {
    return 'フレンドの$p0を入力';
  }

  @override
  String get flowCompare => '比較する';

  @override
  String get flowCompareWithAFriend => 'フレンドと比較';

  @override
  String flowEnterYourFriendSP0ToCompare(String p0, String p1) {
    return 'フレンドの$p0を入力して比較します\nフレンドは$p1にデータが必要です';
  }

  @override
  String get flowClearHistory => '履歴を消去';

  @override
  String get flowClearAllHistory => '履歴をすべて消去しますか？';

  @override
  String get flowPastComparisons => '比較履歴';

  @override
  String flowP0P1P2SongsInCommon(String p0, String p1, String p2) {
    return '$p0・$p1・共通$p2曲';
  }

  @override
  String get flowPrivate => '非公開';

  @override
  String get flowSameScore => '同点';

  @override
  String get flowMyCharts => '自分の譜面';

  @override
  String get flowFriendSCharts => 'フレンドの譜面';

  @override
  String get flowSharedCharts => '共通の譜面';

  @override
  String get flowAllDifficulties => 'すべての難易度';

  @override
  String flowConstantHighToLowShowingP0P1(String p0, String p1) {
    return '定数の高い順・表示$p0 / $p1';
  }

  @override
  String get flowNoMatchingCharts => '条件に合う譜面がありません';

  @override
  String flowLoadMoreP0P1(String p0, String p1) {
    return 'さらに読み込む（$p0 / $p1）';
  }

  @override
  String get flowTie => '引き分け';

  @override
  String get flowSelectFirstCharacter => '頭文字を選択';

  @override
  String flowP0SongsExcludedFromPlateProgress(String p0) {
    return '$p0曲、プレート進捗には含みません';
  }

  @override
  String flowP0P1P2Statistics(String p0, String p1, String p2) {
    return '$p0$p1（$p2）集計';
  }

  @override
  String get flowRecommendationSettings => 'おすすめ条件';

  @override
  String flowConstantsP0P1P2Results(String p0, String p1, String p2) {
    return '定数$p0～$p1・$p2件';
  }

  @override
  String get flowTargetRating => '目標Rating';

  @override
  String get flowRecommend => 'おすすめ';

  @override
  String get flowLoadingRecommendations => 'おすすめを読み込み中…';

  @override
  String get flowNoRecommendationsCheckTheRatingYouEntered =>
      'おすすめがありません。入力したRatingを確認してください。';

  @override
  String flowCouldNotSaveHistoryP0(String p0) {
    return '履歴を保存できませんでした：$p0';
  }

  @override
  String flowCouldNotDeleteDataPointP0(String p0) {
    return '記録点を削除できませんでした：$p0';
  }

  @override
  String get flowLinkYourQQThroughSyncScoresTo =>
      'AWMC NET が未連携です。先に「マイページ → アカウントと認証 → 連携と認証の管理」から AWMC フォーラム認可を行ってください。';

  @override
  String flowNoRatingRecordsForQQP0On(String p0) {
    return 'AWMC NETにQQ $p0の直近90日間のRating記録がありません';
  }

  @override
  String flowSyncedRatingHistoryFromAWMCNETAdded(String p0) {
    return 'AWMC NETからRating履歴を同期し、$p0件追加しました';
  }

  @override
  String flowNoNewAWMCNETPointsP0Already(String p0) {
    return 'AWMC NETに新しい記録点はありません（$p0件は記録済み）';
  }

  @override
  String get flowSyncRatingHistoryFromAWMCNET => 'AWMC NETからRating履歴を同期';

  @override
  String get flowAddHistoryRecord => '履歴を追加';

  @override
  String flowCurrentSourceP0(String p0) {
    return '現在の取得元：$p0';
  }

  @override
  String flowBaselinesForP0ChartsP1ScoreChanges(String p0, String p1) {
    return '$p0譜面の基準成績・$p1回の成績変化を記録（楽曲詳細の達成率・でらっくスコアの推移に使用）';
  }

  @override
  String flowDivingFishLXNSAWMCNETHistoryIs(String p0) {
    return '水魚・落雪・AWMC NETの履歴はアカウントごとに記録します。$p0（AWMC NETでは右上のクラウド同期から過去の推移を取得できます）';
  }

  @override
  String flowDivingFishLXNSAWMCNETHistoryIs2(String p0) {
    return '水魚・落雪・AWMC NETの履歴はアカウントごとに記録します。$p0（水魚と落雪には過去成績のAPIがないため、記録開始後の履歴のみです）';
  }

  @override
  String get flowHighest => '最高';

  @override
  String get flowDataPoints => '記録点';

  @override
  String flowP0EntriesShowingTheLatest30(String p0) {
    return '計$p0件、最新30件を表示';
  }

  @override
  String get flowNoHistoryYet => '履歴がありません';

  @override
  String get flowEachDataRefreshRecordsAPointAutomatically =>
      '「成績取得とデータ更新」のたびに自動で記録します。\n時刻は秒単位です。同じ秒の更新は上書きし、異なる時刻の変化は別々に保存します。';

  @override
  String get flowAddRatingHistory => 'Rating履歴を追加';

  @override
  String get flowCurrentTheoreticalRating => '現在の理論Rating';

  @override
  String get flowBest35Optional => 'Best35（任意）';

  @override
  String get flowCurrentTheoreticalB35 => '現在の理論B35';

  @override
  String get flowBest15Optional => 'Best15（任意）';

  @override
  String get flowCurrentTheoreticalB15 => '現在の理論B15';

  @override
  String get flowAboutScoreImprovementHistory => '成績向上履歴について';

  @override
  String get flowLocalScoreHistoryForThisAccount => 'このアカウントのローカル成績履歴';

  @override
  String get flowRecordingStartsAfterADataRefreshThe =>
      'データ更新後から記録します。過去の成績がない初回は基準のみ作成します。';

  @override
  String flowRecordedSinceP0SameDayChangesTo(String p0) {
    return '$p0から記録・同じ日の同一譜面は統合';
  }

  @override
  String get flowCharts => '譜面';

  @override
  String get flowImprovement => '向上';

  @override
  String get flowChanges => '変化回数';

  @override
  String get flowRecordingRules => '記録ルール';

  @override
  String flowLoadMoreFromThisDayP0Charts(String p0) {
    return 'この日の記録をさらに読み込む（残り$p0譜面）';
  }

  @override
  String get flowNoRatingsYet => '評価履歴がありません';

  @override
  String get flowNoCommentsYet => 'コメントがありません';

  @override
  String get flowNoBest50DataYet => 'Best50のデータがありません';

  @override
  String get flowReturnHomeAndTapRefreshData => 'ホームに戻り「成績取得とデータ更新」を押してください';

  @override
  String get flowTheoreticalRatingBest50 => '理論Rating Best50';

  @override
  String get flowSaveCurrentRecord => '現在の記録を保存';

  @override
  String get flowHistory => '履歴';

  @override
  String get flowAccountDataChangedReopenBest50BeforeSaving =>
      'アカウントのデータが更新されました。Best50を開き直してから保存してください。';

  @override
  String flowBest50RecordSavedP0(String p0) {
    return 'Best50の記録を保存しました（$p0）';
  }

  @override
  String get flowBest50History => 'Best50履歴';

  @override
  String get flowNoSavedRecordsTapSaveCurrentRecord =>
      '保存した記録がありません。「現在の記録を保存」から保存できます。';

  @override
  String flowTheoreticalRatingAverageP0(String p0) {
    return '理論Rating（平均$p0）';
  }

  @override
  String flowCurrentRatingAverageP0(String p0) {
    return '現在のRating（平均$p0）';
  }

  @override
  String get flowTheoretical => '理論値';

  @override
  String get flowAverageAchievementDXScoreRate => '平均達成率・でらっくスコア率';

  @override
  String get flowTagStatistics => 'タグ集計';

  @override
  String get flowTheoreticalBest50 => '理論Best50';

  @override
  String get flowCalculatingFittedBest50 => '推定Best50を計算中…';

  @override
  String get flowNoFittedBest50DataYet => '推定Best50のデータがありません';

  @override
  String flowFittedTotalRatingDifferenceFromBest50Average(String p0) {
    return '推定合計Rating・Best50との差（平均$p0）';
  }

  @override
  String flowModeP0(String p0) {
    return 'モード$p0';
  }

  @override
  String get flowNoDataToExport => '書き出すデータがありません';

  @override
  String flowCategoryChartDesigner50P0(String p0) {
    return '種類：譜面制作者50 - $p0';
  }

  @override
  String flowCategoryVersion50P0(String p0) {
    return '種類：バージョン50 - $p0';
  }

  @override
  String flowCategoryGenre50P0(String p0) {
    return '種類：ジャンル50 - $p0';
  }

  @override
  String flowCategoryStar50P0(String p0) {
    return '種類：スター50 - $p0';
  }

  @override
  String flowCategoryTag50P0(String p0) {
    return '種類：タグ50 - $p0';
  }

  @override
  String get flowCategoryRandom50 => '種類：ランダム50';

  @override
  String get flowCategoryOverreach50 => '種類：背伸び50';

  @override
  String flowCategoryDifficulty50P0(String p0) {
    return '種類：難易度50 - $p0';
  }

  @override
  String flowCategoryBestP0(String p0) {
    return '種類：Best $p0';
  }

  @override
  String flowCategoryP0(String p0) {
    return '種類：$p0';
  }

  @override
  String get flowChooseCategory => '種類を選択';

  @override
  String get flowNoVersionDataFound => 'バージョンのデータがありません';

  @override
  String get flowSelectStars => 'スター数を選択';

  @override
  String get flowGenerateBestN => 'Best Nを生成';

  @override
  String get flowEnterAnIntegerOf1OrMore => '1以上の整数を入力してください';

  @override
  String get flowNoTagDataFound => 'タグのデータがありません';

  @override
  String get flowSelectTag => 'タグを選択';

  @override
  String get flowNoMatchingChartDesigners => '条件に合う譜面制作者がいません';

  @override
  String flowP0P1Charts(String p0, String p1) {
    return '$p0（$p1譜面）';
  }

  @override
  String get flowTotalCharts => '総譜面数';

  @override
  String get flowAverageRA => '平均RA';

  @override
  String get flowInclusionMode => '包含関係モード';

  @override
  String get flowDrawAgain => 'もう一度抽選';

  @override
  String flowNoChartDesigner50DataForP0(String p0) {
    return '譜面制作者50 - $p0のデータがありません';
  }

  @override
  String flowNoVersion50DataForP0(String p0) {
    return 'バージョン50 - $p0のデータがありません';
  }

  @override
  String flowNoGenre50DataForP0(String p0) {
    return 'ジャンル50 - $p0のデータがありません';
  }

  @override
  String flowNoStar50DataForP0(String p0) {
    return 'スター50 - $p0のデータがありません';
  }

  @override
  String flowNoP0DataYet(String p0) {
    return '$p0のデータがありません';
  }

  @override
  String get flowRefreshArcadePlayCountsFromMeBefore =>
      'PC50を見る前に「マイページ」で「楽曲プレイ回数を同期」を実行してください';

  @override
  String flowSelectTagP0(String p0) {
    return 'タグを選択：$p0';
  }

  @override
  String get flowCalculatingPersonalizedFittedBest50 => '条件別推定Best50を計算中…';

  @override
  String get flowSelectATagFirst => '先にタグを選択してください';

  @override
  String get flowSelectATagToShowYourTop =>
      'タグを選ぶと、そのタグを含むプレイ済み譜面を推定定数のRA順で上位50件表示します';

  @override
  String flowNoFittedBest50DataForTagP0(String p0) {
    return 'タグ「$p0」の推定Best50データがありません';
  }

  @override
  String get flowNoMatchingPlayRecordsMayExistTry =>
      '対象のプレイ記録がない可能性があります。\n別のタグをお試しください。';

  @override
  String get flowChangeTag => 'タグを変更';

  @override
  String flowFittedTotalRatingDifferenceFromThisTag(String p0) {
    return '推定合計Rating・このタグのBest50との差（平均$p0）';
  }

  @override
  String get flowNoCachedPlayData => 'プレイデータのキャッシュがありません';

  @override
  String get flowIdealRatingRaiseNonSSSScoresTo =>
      '理想Rating・SSS+未満の成績を次のランクの下限まで引き上げ';

  @override
  String get flowOriginalRating => '元のRating';

  @override
  String get flowNewEntries => '新規ランクイン';

  @override
  String flowNewEntriesThisTimeP0Songs(String p0) {
    return '今回の新規ランクイン（$p0曲）';
  }

  @override
  String get flowNoNewEntriesTheSameChartsRemain => '新規ランクインなし（ランク上昇後も対象譜面は同じ）';

  @override
  String flowConstantP0RAP1P2(String p0, String p1, String p2) {
    return '定数$p0・RA $p1 → $p2';
  }

  @override
  String get flowNoData2 => 'データなし';

  @override
  String flowSlotP0(String p0) {
    return '枠$p0';
  }

  @override
  String get flowNotSelected => '未選択';

  @override
  String flowP0P1ConstantP2(String p0, String p1, String p2) {
    return '$p0・$p1・定数$p2';
  }

  @override
  String get flowSelectASongFirst => '先に楽曲を選択してください';

  @override
  String flowInvalidAchievementExceedsP0(String p0) {
    return '無効なデータ：達成率が$p0%を超えています';
  }

  @override
  String flowInvalidDXScoreExceedsTheChartMaximum(String p0) {
    return '無効なデータ：でらっくスコアが譜面上限$p0を超えています';
  }

  @override
  String get flowClearThisCard => 'このカードを消去';

  @override
  String get flowNoCardsFilledInYet => '入力済みのカードがありません';

  @override
  String flowByP0(String p0) {
    return '$p0順';
  }

  @override
  String get flowClearAll => 'すべて消去';

  @override
  String get flowClearAll50SlotsThisCannotBe => '50枠すべてを消去しますか？この操作は取り消せません。';

  @override
  String get flowCustomBest50TotalRA => 'カスタムBest50の合計RA';

  @override
  String flowCurrentOrderP0ClearedWhenCardsChange(String p0) {
    return '現在の並び順：$p0（カードの変更で解除）';
  }

  @override
  String get flowAutoSort => '自動並べ替え';

  @override
  String get flowTapToFillIn => 'タップして入力';

  @override
  String flowP0Passed(String p0) {
    return '/ $p0合格済み';
  }

  @override
  String flowRedPassP0(String p0) {
    return '赤合格$p0';
  }

  @override
  String flowFailedP0(String p0) {
    return '不合格$p0';
  }

  @override
  String get flowDanCourseSongs => '段位の楽曲';

  @override
  String get flowDanCertification => '段位認定';

  @override
  String get flowMyChallenges => '自分の挑戦';

  @override
  String get flowEstimatedResult => '予測結果';

  @override
  String get flowFailed2 => '不合格';

  @override
  String get flowPassed => '合格';

  @override
  String get flowTotalAchievement => '合計達成率';

  @override
  String get flowRemainingLife => '残りライフ';

  @override
  String flowSongP02(String p0) {
    return '楽曲$p0';
  }

  @override
  String get flowEstimatedMinimumLifeLoss => '予測最小ライフ減少';

  @override
  String get flowLifeSettings => 'ライフ設定';

  @override
  String get flowStartingLife => '初期ライフ';

  @override
  String get flowClearRecovery => 'クリア時の回復';

  @override
  String get flowNoDanDataFound => '段位データがありません';

  @override
  String get flowYouAreOutsideTheTop100 => '上位100名に入っていません';

  @override
  String flowP0Entries2(String p0) {
    return '$p0件';
  }

  @override
  String get flowNoRankingDataYet => 'ランキングデータがありません';

  @override
  String get flowRefresh => '更新';

  @override
  String get flowGoToMyRank => '自分の順位へ移動';

  @override
  String flowDifferenceFromBest50P0P1(String p0, String p1) {
    return 'Best50との差$p0$p1';
  }

  @override
  String flowModeP02(String p0) {
    return 'モード$p0';
  }

  @override
  String get flowDisclaimer => '免責事項';

  @override
  String get flowThisLeaderboardIsForReferenceAndEntertainment =>
      'このランキングは参考・娯楽用で、公式または権威ある順位を示すものではありません。プレイヤーが任意で公開したデータに基づくため、誤差や遅延が生じる場合があります。順位を過度に気にせず、ゲームをお楽しみください。';

  @override
  String get flowDoNotShowAgain => '今後表示しない';

  @override
  String flowDXScoreDisplayP0TapToSwitch(String p0) {
    return 'でらっくスコア表示：$p0（タップで切替）';
  }

  @override
  String get flowDXScoreRanking => 'でらっくスコアランキング';

  @override
  String get flowAchievementRanking => '達成率ランキング';

  @override
  String get flowNoOneIsRankedYetBeThe => 'まだ誰もランクインしていません。最初の一人になりましょう！';

  @override
  String get flowYourPlayDataForThisChartAppears =>
      'この譜面のプレイデータに異常があります。確認してください。';

  @override
  String get flowChooseRankingType => 'ランキングの種類を選択';

  @override
  String get flowReverse => '逆順';

  @override
  String get flowForward => '正順';

  @override
  String get flowShowingPreviouslySavedDataRefreshWhenConnected =>
      '前回保存したデータを表示しています。接続後に更新できます。';

  @override
  String get flowNoLeaderboardDataYetTryRefreshingLater =>
      'ランキングデータがありません。しばらくしてから更新してください。';

  @override
  String get flowBilibiliChartVideoViews => 'Bilibili譜面確認動画の再生数';

  @override
  String flowDifficultyP02(String p0) {
    return '難易度：$p0';
  }

  @override
  String flowCurrentViewsP0(String p0) {
    return '現在の再生数：$p0';
  }

  @override
  String flowBVIDP0(String p0) {
    return 'BV番号：$p0';
  }

  @override
  String flowSourceP0(String p0) {
    return '取得元：$p0';
  }

  @override
  String get flowLoadingViews => '再生数を読み込み中…';

  @override
  String get flowNoViewDataYet => '再生数のデータがありません';

  @override
  String get flowEnterBVIDManually => 'BV番号を手動入力';

  @override
  String get flowIfViewsCannotBeFetchedAutomaticallyEnter =>
      '再生数を自動取得できない場合は、この楽曲の譜面確認動画のBV番号を入力できます。';

  @override
  String get flowExampleBV1xx411c7mD => '例：BV1xx411c7mD';

  @override
  String flowViewsP0(String p0) {
    return '再生数：$p0';
  }

  @override
  String flowP010000(String p0) {
    return '$p0万';
  }

  @override
  String get flowCheckBVID => 'BV番号を確認';

  @override
  String get flowBVIDUploaded => 'BV番号を送信しました';

  @override
  String get flowConfirmUpload => '送信を確定';

  @override
  String get flowChartScoreCard => '譜面成績カード';

  @override
  String get flowScoreShareCard => '成績共有カード';

  @override
  String get flowSongInformation => '楽曲情報';

  @override
  String get flowSongInformationImage => '楽曲情報の画像';

  @override
  String get flowStoragePermissionIsRequiredToSaveImages =>
      '画像の保存にはストレージ権限が必要です';

  @override
  String get flowCouldNotLoadCoverArt => 'ジャケットを読み込めませんでした';

  @override
  String get flowCoverArtSavedToPhotos => 'ジャケットを写真に保存しました';

  @override
  String flowSaveFailedP02(String p0) {
    return '保存に失敗しました：$p0';
  }

  @override
  String get flowPlayPV => 'PVを再生';

  @override
  String get flowChooseHowToPlayThePV => 'PVの再生方法を選択';

  @override
  String get flowOpenBilibili => 'Bilibiliを開く';

  @override
  String get flowPlayInApp => 'アプリ内で再生';

  @override
  String get flowPleaseWait => 'お待ちください';

  @override
  String get flowLoadingRelatedCollectibles => '関連コレクションを読み込み中…';

  @override
  String get flowError => 'エラー';

  @override
  String get flowCouldNotLoadRelatedCollectiblesTryAgain =>
      '関連コレクションを取得できませんでした。後でもう一度お試しください。';

  @override
  String get flowChartNotes => '譜面メモ';

  @override
  String get flowAddChartNotes => '譜面メモを追加';

  @override
  String get flowWriteYourNotesForThisChartHere =>
      'この譜面のメモを入力…\n例：最後のスライドの運指に注意';

  @override
  String flowCreatedP0P1(String p0, String p1) {
    return '作成：$p0$p1';
  }

  @override
  String flowUpdatedP0(String p0) {
    return '\n更新：$p0';
  }

  @override
  String get flowConfirmDeletion => '削除の確認';

  @override
  String get flowDeleteTheNotesForThisChartThis =>
      'この譜面のメモを削除しますか？この操作は取り消せません。';

  @override
  String get flowRelatedCollectibles => '関連コレクション';

  @override
  String get flowNoCollectiblesLinkedToThisSong => 'この楽曲に関連するコレクションがありません';

  @override
  String get flowRefreshDataOnTheHomePageTo => '先にホームでデータを更新し、ユーザー情報を取得してください';

  @override
  String get flowRatingSubmitted => '評価を送信しました';

  @override
  String get flowCouldNotSubmitRating => '評価を送信できませんでした';

  @override
  String get flowDeleteYourRating => '自分の評価を削除しますか？';

  @override
  String get flowRatingDeleted => '評価を削除しました';

  @override
  String get flowCouldNotDeleteRating => '評価を削除できませんでした';

  @override
  String get flowChartRating => '譜面評価';

  @override
  String flowP0Ratings(String p0) {
    return '（$p0人が評価）';
  }

  @override
  String get flowDistribution => '分布';

  @override
  String get flowRatingsAreForReferencePleaseRateObjectively =>
      '評価は参考用です。客観的に評価してください。';

  @override
  String get flowRefreshRatings => '評価を更新';

  @override
  String get flowMyRecentRatings => '最近の自分の評価';

  @override
  String get flowMyRatingTapToEdit => '自分の評価（タップで変更）';

  @override
  String get flowRateThisChart => 'この譜面を評価';

  @override
  String get flowDeleteRating => '評価を削除';

  @override
  String get flowUpdate => '更新';

  @override
  String get flowSubmit => '送信';

  @override
  String get flowRefreshDataOnTheHomePageTo2 =>
      '評価する前にホームでデータを更新し、ユーザー情報を取得してください';

  @override
  String get flowNoRatingsYet2 => '評価データがありません';

  @override
  String get flowRatingDistribution => '評価分布';

  @override
  String flowP0Ratings2(String p0) {
    return '$p0人が評価';
  }

  @override
  String flowAverageP0(String p0) {
    return '平均$p0';
  }

  @override
  String get flowSetYourIdentityFirst => '先にユーザー情報を設定してください';

  @override
  String get flowCommentPosted => 'コメントを投稿しました';

  @override
  String get flowCouldNotPostComment => 'コメントを投稿できませんでした';

  @override
  String flowCouldNotPostCommentP0(String p0) {
    return 'コメントを投稿できませんでした：$p0';
  }

  @override
  String get flowCannotDeleteIdentityInformationIsMissing =>
      'ユーザー情報がないため削除できません';

  @override
  String get flowDeleteThisComment => 'このコメントを削除しますか？';

  @override
  String get flowCommentDeleted => 'コメントを削除しました';

  @override
  String get flowCouldNotDeleteComment => 'コメントを削除できませんでした';

  @override
  String get flowComments => 'コメント';

  @override
  String flowP0Comments(String p0) {
    return '（$p0件のコメント）';
  }

  @override
  String get flowCommentsRefreshed => 'コメントを更新しました';

  @override
  String get flowRefreshComments => 'コメントを更新';

  @override
  String get flowCommentsAreForReferencePleaseBeRespectful =>
      'コメントは参考用です。マナーを守って投稿してください。';

  @override
  String get flowRefreshDataOnTheHomePageTo3 =>
      'コメントする前にホームでデータを更新し、ユーザー情報を取得してください';

  @override
  String get flowEnterYourComment => 'コメントを入力…';

  @override
  String get flowPost => '投稿';

  @override
  String get flowNoCommentsYetBeTheFirstTo => 'コメントがありません。最初のコメントを投稿しましょう！';

  @override
  String get flowMe => '自分';

  @override
  String get flowViewNotes => 'メモを見る';

  @override
  String get flowAddNotes => 'メモを追加';

  @override
  String get flowExportSongInformation => '楽曲情報を書き出す';

  @override
  String get flowShareScore => '成績を共有';

  @override
  String get flowEnlargeCoverArt => 'ジャケットを拡大';

  @override
  String get flowSwitchToDX => 'DXに切替';

  @override
  String get flowSwitchToST => 'STに切替';

  @override
  String flowP0LevelP1(String p0, String p1) {
    return '$p0 レベル$p1';
  }

  @override
  String flowNoScoreForP0Yet(String p0) {
    return '$p0の成績がありません';
  }

  @override
  String get flowPlayAndSyncToSeeYourScore => 'プレイ後に同期すると、ここに成績が表示されます';

  @override
  String flowDXScoreMAXP0(String p0) {
    return 'でらっくスコア（MAX -$p0）';
  }

  @override
  String get flowShowStarBonus => 'スターのボーナスを表示';

  @override
  String get flowShowPointsNeededForTheNextStar => '次のスターまでの必要点を表示';

  @override
  String get flowRatingPotential => 'Rating向上の余地';

  @override
  String get flowBasicInformation => '基本情報';

  @override
  String get flowNoteDistribution => 'ノーツ分布';

  @override
  String get flowBREAKDistribution => 'BREAK分布';

  @override
  String get flowNoGlobalGradeOrComboDistributionData =>
      'この譜面の全体ランク・コンボ分布データはまだありません';

  @override
  String get flowTAPGREATsAllBREAKsCriticalPerfect =>
      ' TAP GREAT（BREAKはすべてCRITICAL PERFECT）';

  @override
  String get flowOpenCalculatorWithThisChartSNotes =>
      'この譜面のノーツ数と成績を引き継いで計算機を開く';

  @override
  String get flowNoTagsYet => 'タグがありません';

  @override
  String get flowTagDataFrom => 'タグのデータ提供元：';

  @override
  String get flowUnknownTag => '不明なタグ';

  @override
  String get flowConstantHistory => '定数の履歴';

  @override
  String get flowStarsDXScoreTable => 'スター・でらっくスコア対応表';

  @override
  String get flowStars => 'スター数';

  @override
  String get flowDXScore2 => 'でらっくスコア';

  @override
  String get flowPlayers => 'プレイヤー';

  @override
  String get flowAchievementScoreTable => '達成率・得点対応表';

  @override
  String get flowScore => '得点';

  @override
  String get flowJudgmentAllowance => '許容判定の計算';

  @override
  String get flowNoteType => 'ノーツの種類：';

  @override
  String get flowShareOfTotalWeight => '合計重みに占める割合：';

  @override
  String get flowBREAKLossSoFar => '現在のBREAK損失';

  @override
  String get flow50PointLosses => '50落ちの数';

  @override
  String get flowInvalid => '無効';

  @override
  String get flow100PointLosses => '100落ちの数';

  @override
  String get flow80GREATCount => '80% GREATの数';

  @override
  String get flow60GREATCount => '60% GREATの数';

  @override
  String get flow50GREATCount => '50% GREATの数';

  @override
  String get flowGOODCount => 'GOODの数';

  @override
  String get flowMISSCount => 'MISSの数';

  @override
  String get flowTotalBREAKLoss => 'BREAKの合計損失：';

  @override
  String get flowRemainingBudgetSSS => '残り許容損失（SSS+）：';

  @override
  String get flowRemainingBudgetSSS2 => '残り許容損失（SSS）：';

  @override
  String get flowRemainingBudgetSS => '残り許容損失（SS+）：';

  @override
  String get flowRemainingBudgetSS2 => '残り許容損失（SS）：';

  @override
  String get flowGREATLoss => 'GREATの損失';

  @override
  String get flowGOODLoss => 'GOODの損失';

  @override
  String get flowMISSLoss => 'MISSの損失';

  @override
  String get flowSSSGREATAllowance => 'SSS+の許容GREAT';

  @override
  String get flowSSSGOODAllowance => 'SSS+の許容GOOD';

  @override
  String get flowSSSMISSAllowance => 'SSS+の許容MISS';

  @override
  String flowP0(String p0) {
    return '$p0個';
  }

  @override
  String get flowSSSGREATAllowance2 => 'SSSの許容GREAT';

  @override
  String get flowSSSGOODAllowance2 => 'SSSの許容GOOD';

  @override
  String get flowSSSMISSAllowance2 => 'SSSの許容MISS';

  @override
  String get flowSSGREATAllowance => 'SS+の許容GREAT';

  @override
  String get flowSSGOODAllowance => 'SS+の許容GOOD';

  @override
  String get flowSSMISSAllowance => 'SS+の許容MISS';

  @override
  String get flowSSGREATAllowance2 => 'SSの許容GREAT';

  @override
  String get flowSSGOODAllowance2 => 'SSの許容GOOD';

  @override
  String get flowSSMISSAllowance2 => 'SSの許容MISS';

  @override
  String get flow50PointLoss => '50落ちの損失';

  @override
  String get flow100PointLoss => '100落ちの損失';

  @override
  String get flow80GREATLoss => '80% GREATの損失';

  @override
  String get flow60GREATLoss => '60% GREATの損失';

  @override
  String get flow50GREATLoss => '50% GREATの損失';

  @override
  String get flow0580GREATAllowance => '-0.5%の許容80% GREAT';

  @override
  String get flow0560GREATAllowance => '-0.5%の許容60% GREAT';

  @override
  String get flow0550GREATAllowance => '-0.5%の許容50% GREAT';

  @override
  String get flow05Allowance => '-0.5%の許容数';

  @override
  String get flow180GREATAllowance => '-1%の許容80% GREAT';

  @override
  String get flow160GREATAllowance => '-1%の許容60% GREAT';

  @override
  String get flow150GREATAllowance => '-1%の許容50% GREAT';

  @override
  String get flow1Allowance => '-1%の許容数';

  @override
  String get flowGradeDistributionReferenceOnly => 'ランク分布（参考用）';

  @override
  String get flowComboDistributionReferenceOnly => 'コンボ分布（参考用）';

  @override
  String get flowInTheOrderBPMMarkersAppearIn => 'この譜面内でBPM指定が現れる順';

  @override
  String get chartBpmTimeRange => '譜面の時間区間';

  @override
  String get chartMetronome => 'メトロノーム';

  @override
  String get chartPlayerCreditDetails => '譜面解析とプレーヤーを提供。MIT ライセンス';

  @override
  String get flowChangeIndex => '変更順';

  @override
  String get flowPlayOnBilibili => 'Bilibiliで再生';

  @override
  String get flowPlayableRegions => 'プレイ可能地域';

  @override
  String get flowParsingDataUnavailable => '解析データがありません';

  @override
  String get flowExcludesSLIDETOUCHAndBREAKStars =>
      'SLIDE・TOUCH・BREAKスターを除きます。';

  @override
  String get flowAliasesNone => '別名：なし';

  @override
  String flowAliasesForP0(String p0) {
    return '$p0の別名';
  }

  @override
  String get flowTapAnyAliasToCopy => '別名をタップしてコピー';

  @override
  String flowViewAliasesP0(String p0) {
    return '別名を見る（$p0）';
  }

  @override
  String flowDXScoreP02(String p0) {
    return 'でらっくスコア$p0%';
  }

  @override
  String flowRankP0P1RatingP2(String p0, String p1, String p2) {
    return '$p0位、$p1、Rating $p2';
  }

  @override
  String get flowRatingHeadroom => 'Rating向上の余地';

  @override
  String flowRaiseToP0P1(String p0, String p1) {
    return '$p0（$p1%）まで向上';
  }

  @override
  String flowDXScoreP0P12(String p0, String p1) {
    return 'でらっくスコア$p0 / $p1';
  }

  @override
  String get flowViewSongDetails => '楽曲詳細を見る';

  @override
  String flowP0SongsRemaining(String p0) {
    return '残り$p0曲';
  }

  @override
  String flowP0EqualToTheLastChartOn(String p0) {
    return '$p0、リスト末尾の譜面と同値';
  }

  @override
  String flowP0ConstantP1RAP2(String p0, String p1, String p2) {
    return '$p0・定数$p1・RA $p2';
  }

  @override
  String get flowAddScoreHistory => '成績履歴を追加';

  @override
  String flowScoreHistoryP0(String p0) {
    return '成績履歴（$p0）';
  }

  @override
  String get flowTheCurveDropsInGameScoresKeep =>
      '推移が低下しています。ゲーム内では最高成績が保持されるため、取得元やアカウントの切替による記録の差であることが多いです。';

  @override
  String get flowUnknownDate => '日時不明';

  @override
  String flowShowAllP0Entries(String p0) {
    return 'すべて表示（$p0件）';
  }

  @override
  String get flowAddChartScoreHistory => '譜面の成績履歴を追加';

  @override
  String get flowAchievement3 => '達成率（%）';

  @override
  String get flowSumOfUTAGESubcharts => '宴会場の子譜面の合計';

  @override
  String get flowNormalChartLimit => '通常譜面の上限';

  @override
  String get flowDXScoreOptional => 'でらっくスコア（任意）';

  @override
  String get flowChartMaximumScore => '譜面の満点';

  @override
  String get flowSelectTime => '時刻を選択';

  @override
  String get flowSeconds059 => '秒（0～59）';

  @override
  String get flowDeleteThisDataPoint => 'この記録点を削除しますか？';

  @override
  String get flowThisCannotBeUndoneIfThisIs =>
      '削除は取り消せません。自動記録された現在の成績の場合、次回の更新で再度記録されることがあります。';

  @override
  String get flowDataVoluntarilyUploadedByPlayersForReference =>
      'プレイヤーが任意で公開したデータです。参考・娯楽用としてご覧ください';

  @override
  String get flowBriefProfilesAreHiddenForAnonymousPlayers =>
      '匿名プレイヤーの簡易プロフィールは表示しません';

  @override
  String get flowCouldNotLoadTheBriefProfileTry =>
      '簡易プロフィールを読み込めませんでした。後でもう一度お試しください。';

  @override
  String get flowReload => '再読み込み';

  @override
  String get flowUnknownPlayer => '不明なプレイヤー';

  @override
  String get flowNoTitleSet => '称号未設定';

  @override
  String get flowB1IsTheChartWithTheHighest =>
      'B1は該当するBestリストの中で単曲Ratingが最も高い譜面です。';

  @override
  String get flowNoScoresYet => '成績がありません';

  @override
  String get flowDanCompletion => '段位の達成状況';

  @override
  String get flowTotalAchievementUpTo4040000 => '合計達成率（最大404.0000%）';

  @override
  String get flowCompletionRate => '達成率';

  @override
  String flowP0Songs2(String p0) {
    return '$p0曲';
  }

  @override
  String get flowExcluded => '対象外';

  @override
  String get flowCompleted => '達成済み';

  @override
  String get flowIncomplete => '未達成';

  @override
  String get flowLoading4 => '読み込み中';

  @override
  String get flowFirstRecord => '初回記録';

  @override
  String flowP0P1Changes(String p0, String p1) {
    return '−$p0・$p1回変化';
  }

  @override
  String get flowRecorded => ' 記録';

  @override
  String get flowTheScoreChangedDuringTheDayBut =>
      '日中に成績が変化しましたが、最新値はその日の初期値に戻っています。';

  @override
  String get flowNoChange => '変化なし';

  @override
  String get flowPlaybackProgressDragTheOuterRingTo =>
      '再生進捗：外周をドラッグして位置を調整、ジャケットを左右にスワイプして曲を切替';

  @override
  String get flowElapsed => '再生済み';

  @override
  String get flowDuration2 => '総時間';

  @override
  String get flowQueue => 'キュー';

  @override
  String get flowLoadingAudio => '音源を読み込み中';

  @override
  String get flowOpenPlaybackQueue => '再生キューを開く';

  @override
  String get flowPlaybackQueue => '再生キュー';

  @override
  String flowPlaybackModeP0TapToSwitchAnd(String p0) {
    return '再生モード：$p0（タップで切替・展開）';
  }

  @override
  String get flowRepeatCount => '繰り返し回数';

  @override
  String get flowNotSet2 => '設定なし';

  @override
  String flowP0Times(String p0) {
    return '$p0回';
  }

  @override
  String get flowUnlimited => '回数指定なし';

  @override
  String get flowRepeatTheCurrentSongIndefinitely => '現在の楽曲を繰り返し再生';

  @override
  String get flowSetCount => '回数を設定';

  @override
  String get flowDecreaseCount => '回数を減らす';

  @override
  String get flowIncreaseCount => '回数を増やす';

  @override
  String get flowHideFloatingPlayer => 'フローティングプレイヤーを隠す';

  @override
  String get flowPlaylist => 'プレイリスト';

  @override
  String get flowKeepPlayingAndReopenTheFloatingPlayer =>
      '再生を続けて後から音楽プレイヤーで再表示するか、一時停止して音楽通知も削除できます。';

  @override
  String get flowKeepPlaying => '再生を続ける';

  @override
  String get flowPauseAndRemove => '一時停止して削除';

  @override
  String get flowSongTitle2 => '楽曲タイトル';

  @override
  String get flowTranslatedByBaiduSLanguageModel => 'AI言語モデルによる翻訳';

  @override
  String get flowTranslating => '翻訳中…';

  @override
  String get flowDifficultiesToPlayMultipleSelections => '遊びたい難易度（複数選択可）';

  @override
  String get flowNotesOptional => 'メモ（任意）';

  @override
  String get flowExamplePlayWithFriends => '例：フレンドと一緒に遊ぶ';

  @override
  String get flowAdd => '追加';

  @override
  String get flowTotalSongs => '総楽曲数';

  @override
  String get flowPathCopiedToClipboard => 'パスをクリップボードにコピーしました';

  @override
  String get flowNoAppAvailableToViewImages => '写真またはファイルアプリで保存先の画像を確認してください。';

  @override
  String get flowCopied => 'コピーしました';

  @override
  String get flowCopyPath => 'パスをコピー';

  @override
  String get flowOpenExportFolder => 'フォルダを開く';

  @override
  String get flowCouldNotOpenExportFolder =>
      'フォルダを開けませんでした。パスをコピーしてファイルマネージャーで探してください。';

  @override
  String flowPublicDirectoryIsNotWritableSavedTo(String p0) {
    return '公開フォルダに書き込めないため、代替パスに保存しました：$p0';
  }

  @override
  String get flowViewImage => '画像を見る';

  @override
  String get flowPerRow => '1行あたり';

  @override
  String get flowFewerAvatarsPerRow => '1行のアイコン数を減らす';

  @override
  String get flowMoreAvatarsPerRow => '1行のアイコン数を増やす';

  @override
  String get flowChooseAppearance => '装飾を選択';

  @override
  String flowSearchP0ByNameDescriptionOrID(String p0) {
    return '$p0の名前・説明・番号で検索';
  }

  @override
  String flowP0Items3(String p0) {
    return '計$p0件';
  }

  @override
  String flowLoadingP0(String p0) {
    return '$p0を読み込み中…';
  }

  @override
  String flowNoP0YetRefreshCollectibleDataFirst(String p0) {
    return '$p0がありません。先にコレクションデータを更新してください。';
  }

  @override
  String flowNoMatchingP0(String p0) {
    return '一致する$p0がありません';
  }

  @override
  String get flowPNGLosslessOriginalQuality => 'PNG可逆圧縮（元の画質）';

  @override
  String get flowJPEGHighQuality => 'JPEG高画質';

  @override
  String get flowJPEGStandard => 'JPEG標準';

  @override
  String get flowJPEGCompressed => 'JPEG高圧縮';

  @override
  String get flowChooseExportQuality => '書き出し品質を選択';

  @override
  String flowExportingP0(String p0) {
    return '書き出し中：$p0';
  }

  @override
  String get flowImageTheme => '画像テーマ';

  @override
  String get exportImageBackground => '画像の背景';

  @override
  String get exportNoBackground => '背景なし';

  @override
  String get flowThunderMode => 'サンダーモード';

  @override
  String get flowArrangeCardsIn50RowsOr50 => 'カードを50行1列または1行50列に配置し、細長い画像にします';

  @override
  String get flowExportPreview => '書き出しプレビュー';

  @override
  String get flowConfirmExport => '書き出す';

  @override
  String flowCouldNotGeneratePreviewP0(String p0) {
    return 'プレビューを生成できませんでした：$p0';
  }

  @override
  String flowP0P1EstimatedP2(String p0, String p1, String p2) {
    return '$p0、$p1、推定$p2';
  }

  @override
  String flowAboutP0(String p0) {
    return '約$p0';
  }

  @override
  String get flowQuestionPool => '出題範囲';

  @override
  String get flowGameRules => 'ゲームルール';

  @override
  String get flowMaximumGuesses => '最大回答回数';

  @override
  String get flowTimeLimit => '制限時間';

  @override
  String get flowTo => '～';

  @override
  String get flowEnter10150ThenTap => '1.0～15.0で入力し、他の場所をタップするかEnterで確定';

  @override
  String get flowBest35ConstantRange => 'Best35の定数範囲';

  @override
  String get flowBest15ConstantRange => 'Best15の定数範囲';

  @override
  String get flowBest50Average => 'Best 50平均';

  @override
  String get flowBest35Average => 'Best 35平均';

  @override
  String get flowBest15Average => 'Best 15平均';

  @override
  String get flowSSSCountIn50Charts => '50譜面のSSS+数';

  @override
  String get flowSSSCountIn50Charts2 => '50譜面のSSS数';

  @override
  String get flowPotentialConstantRATable => '向上可能な定数・RA対応表';

  @override
  String get flowFittedTotalRating => '推定合計Rating';

  @override
  String get flowDifferenceFromBest50 => 'Best50との差';

  @override
  String get flowAverageAchievementDXScoreRate2 => '平均達成率・でらっくスコア率';

  @override
  String flowCurrentOrderP0(String p0) {
    return '現在の並び順：$p0';
  }

  @override
  String get flowTotalRA => '合計RA';

  @override
  String get flowSongs => '楽曲数';

  @override
  String get flowComparedWithThisTagSBest50 => 'このタグのBest50との差';

  @override
  String get flowSongAchievement => '単曲達成率';

  @override
  String flowTotalRatingP0(String p0) {
    return '合計Rating $p0';
  }

  @override
  String flowP0ConstantP1(String p0, String p1) {
    return '$p0（定数$p1）';
  }

  @override
  String get flowNoteStatistics => 'ノーツ集計';

  @override
  String get flowBREAKStatistics => 'BREAK集計';

  @override
  String flowP0P1P2Statistics2(String p0, String p1, String p2) {
    return '$p0 $p1（$p2）集計';
  }

  @override
  String flowChartDesignerP0(String p0) {
    return '譜面制作者：$p0';
  }

  @override
  String flowVersionP0(String p0) {
    return 'バージョン：$p0';
  }

  @override
  String flowGenreP0(String p0) {
    return 'ジャンル：$p0';
  }

  @override
  String flowComposerP0(String p0) {
    return 'アーティスト：$p0';
  }

  @override
  String flowP0P1P2SongsTotal(String p0, String p1, String p2) {
    return '$p0$p1・計$p2曲';
  }

  @override
  String get flowFolderNameCannotBeEmpty => 'フォルダ名を入力してください';

  @override
  String get flowNoAudioIsAvailableForThisSong => 'この楽曲の音源はまだありません';

  @override
  String get flowCouldNotLoadAudioTryAgainLater =>
      '音源を読み込めませんでした。後でもう一度お試しください。';

  @override
  String get flowReadingLocalVideo => 'ローカル動画を読み込み中…';

  @override
  String get pvFullscreen => '横画面で全画面表示';

  @override
  String get pvExitFullscreen => '全画面表示を終了';

  @override
  String get pvAudioDelay => '音声の遅延';

  @override
  String get pvAudioDelayHint => '正の値で音声を遅らせ、負の値で早めます。曲ごとに保存されます。';

  @override
  String get flowBufferingVideo => '動画をバッファ中…';

  @override
  String get flowNoMatchingChartCodeFound => '一致する譜面コードがありません';

  @override
  String flowCouldNotFetchChartCodeP0(String p0) {
    return '譜面コードを取得できませんでした：$p0';
  }

  @override
  String get flowExporting2 => '書き出し中…';

  @override
  String get flowNoChartCodeAvailable => '譜面コードがありません';

  @override
  String get flowAudio => '音源';

  @override
  String flowCouldNotFetchP0ThePackageOnly(String p0) {
    return '$p0を取得できませんでした。パッケージには譜面データのみ含まれます。正常に遊ぶには、読み込み後に不足ファイルを追加してください。';
  }

  @override
  String get flowPreparingChart => '譜面を準備中…';

  @override
  String get flowReadingChartSettings => '譜面設定を読み込み中…';

  @override
  String get flowFindingAudio => '音源を検索中…';

  @override
  String get flowPreparingCoverArt => 'ジャケットを準備中…';

  @override
  String get flowParsingChartData => '譜面データを解析中…';

  @override
  String get flowAudioLoadedFromLocalCache => 'ローカルキャッシュから音源を読み込みました';

  @override
  String get flowAnd => 'と';

  @override
  String flowP0MinutesAgo(String p0) {
    return '$p0分前';
  }

  @override
  String flowP0HoursAgo(String p0) {
    return '$p0時間前';
  }

  @override
  String flowP0DaysAgo(String p0) {
    return '$p0日前';
  }

  @override
  String get flowCustomChart2 => 'カスタム譜面';

  @override
  String get flowMaidataFileSelected => 'maidataファイルを選択済み';

  @override
  String get flowTheLibraryIsNotReadyRefreshData =>
      'ライブラリの準備ができていません。ホームで「成績取得とデータ更新」を実行するか、接続を確認して再試行してください。';

  @override
  String flowCouldNotLoadLibraryP0(String p0) {
    return 'ライブラリを読み込めませんでした：$p0';
  }

  @override
  String get flowNotificationPermissionWasNotGrantedBackgroundPlayback =>
      '通知が許可されていません。バックグラウンド再生はできますが、通知プレイヤーは表示されません。';

  @override
  String get flowDownloaded2 => 'ダウンロード済み';

  @override
  String flowDownloadFailedP02(String p0) {
    return 'ダウンロードに失敗しました：$p0';
  }

  @override
  String get flowTheCurrentSongIsNotInThis => '再生中の楽曲はこの一覧にありません';

  @override
  String get flowNoPlayableSongs => '再生できる楽曲がありません';

  @override
  String get flowNoMatchingSongs => '一致する楽曲がありません';

  @override
  String flowP0PlayableSongs(String p0) {
    return '再生可能な楽曲：計$p0曲';
  }

  @override
  String flowExcludedP0UTAGESongs(String p0) {
    return '宴会場の$p0曲を除外';
  }

  @override
  String flowP0SongsHaveNoDivingFishEntry(String p0) {
    return '水魚に対応するデータがない楽曲：$p0曲';
  }

  @override
  String get flowCalculating => '計算中';

  @override
  String get flowSwitchingSongs => '楽曲を切り替え中…';

  @override
  String get flowThisIsTheLastSong => '最後の楽曲です';

  @override
  String get flowUpNext => '次の曲';

  @override
  String get flowUpToOneDecimalPlaceLeaveBlank => '小数第1位まで。空欄は初期値を使用します。';

  @override
  String get flowUpToFourDecimalPlacesLeaveBlank => '小数第4位まで。空欄は初期値を使用します。';

  @override
  String get flowGrade => 'ランク';

  @override
  String get flowLowerBound => '下限';

  @override
  String get flowUpperBound => '上限';

  @override
  String get flowCategory => '種類';

  @override
  String get flowSelectALevel => 'レベルを選択してください';

  @override
  String get flowSelectAVersion => 'バージョンを選択してください';

  @override
  String get flowSelectAGenre => 'ジャンルを選択してください';

  @override
  String get flowTitleType => '称号の種類';

  @override
  String get flowNoMatchingChartDesigners2 => '一致する譜面制作者がいません';

  @override
  String get flowNoMatchingComposers => '一致するアーティストがいません';

  @override
  String get flowSongs2 => '曲';

  @override
  String get flowNoSongsMatchThisLevel => 'このレベルに一致する楽曲がありません';

  @override
  String get flowNoSongsMatchThisChartDesigner => 'この譜面制作者に一致する楽曲がありません';

  @override
  String get flowNoSongsMatchThisVersion => 'このバージョンに一致する楽曲がありません';

  @override
  String get flowNoSongsMatchThisGenre => 'このジャンルに一致する楽曲がありません';

  @override
  String get flowNoSongsMatchThisComposer => 'このアーティストに一致する楽曲がありません';

  @override
  String flowLvP0P1P2TitleStatistics(String p0, String p1, String p2) {
    return 'Lv.$p0（$p1）の$p2称号集計';
  }

  @override
  String flowChartDesignerP0P1P2TitleStatistics(
      String p0, String p1, String p2) {
    return '譜面制作者$p0（$p1）の$p2称号集計';
  }

  @override
  String flowVersionP0P1P2TitleStatistics(String p0, String p1, String p2) {
    return 'バージョン$p0（$p1）の$p2称号集計';
  }

  @override
  String flowGenreP0P1P2TitleStatistics(String p0, String p1, String p2) {
    return 'ジャンル$p0（$p1）の$p2称号集計';
  }

  @override
  String flowComposerP0P1P2TitleStatistics(String p0, String p1, String p2) {
    return 'アーティスト$p0（$p1）の$p2称号集計';
  }

  @override
  String get flowFriendCode => 'フレンドコード';

  @override
  String flowEnterYourFriendSP02(String p0) {
    return 'フレンドの$p0を入力してください';
  }

  @override
  String flowMeP0(String p0) {
    return '自分・$p0';
  }

  @override
  String get flowMyWins => '自分の勝ち';

  @override
  String get flowFriendSWins => 'フレンドの勝ち';

  @override
  String get flowFriend => 'フレンド';

  @override
  String get flowFirstCharacter => '頭文字';

  @override
  String get flowSelectAFirstCharacter => '頭文字を選択してください';

  @override
  String get flowNoSongsMatchThisDifficulty => 'この難易度に一致する楽曲がありません';

  @override
  String get flowByAverageAchievement => '平均達成率でおすすめ';

  @override
  String get flowByConstantDifference => '定数差でおすすめ';

  @override
  String get flowAvgAchievement => '平均達成率';

  @override
  String get flowConstantDifference => '定数差';

  @override
  String flowPersonalBestP0(String p0) {
    return '自己ベスト$p0%';
  }

  @override
  String get flowLast30Days => '直近30日';

  @override
  String get flowLast90Days => '直近90日';

  @override
  String flowLimitP0TheoreticalValueUnavailable(String p0) {
    return '上限$p0（理論値を取得できません）';
  }

  @override
  String flowCouldNotLoadImprovementHistoryP0(String p0) {
    return '向上履歴を読み込めませんでした：$p0';
  }

  @override
  String get flowChangesAreRecordedAutomaticallyAfterYourScores =>
      '自分の成績の更新に成功すると自動で記録します。水魚・落雪・AWMC NETの記録は取得元・アカウント別に保存します。\n\n過去成績がない初回は基準のみを作成し、変化のない更新では記録を追加しません。同じ日の同一譜面の変化は1枚に統合し、最初の変化前と最新の値を表示します。\n\n更新時の端末の日付で分類します。時刻は変化を検出した時点で、実際のプレイ時刻ではありません。前後の値に応じて向上・低下・変化なし・混合の変化を表示し、初めて取得した譜面には初回記録と記します。\n\nRatingはその譜面の値で、合計Ratingの増分ではありません。履歴はこの端末だけに保存され、記録開始前の成績は取得しません。';

  @override
  String get flowNoScoreImprovementRecordsYet => '成績向上の記録がありません';

  @override
  String get flowNoMatchingRecords => '条件に合う記録がありません';

  @override
  String get flowBestScoresThatChangeAfterASuccessful =>
      '更新成功後に変化したベスト成績がここに表示されます。';

  @override
  String get flowTryAnotherKeywordOrDate => '別のキーワードや日付をお試しください。';

  @override
  String get flowCouldNotLoad => '読み込みに失敗しました';

  @override
  String flowRequestFailedP0(String p0) {
    return 'リクエストに失敗しました（$p0）';
  }

  @override
  String flowNetworkErrorP0(String p0) {
    return '通信エラー：$p0';
  }

  @override
  String flowP0MinutesAgo2(String p0) {
    return '$p0分前';
  }

  @override
  String flowP0HoursAgo2(String p0) {
    return '$p0時間前';
  }

  @override
  String flowP0DaysAgo2(String p0) {
    return '$p0日前';
  }

  @override
  String flowP0User(String p0) {
    return '$p0ユーザー';
  }

  @override
  String flowCouldNotSaveSnapshotP0(String p0) {
    return 'スナップショットを保存できませんでした：$p0';
  }

  @override
  String get flowHighestConstantsFromOlderVersions => '旧バージョンの最高定数';

  @override
  String get flowBestScoresFromOlderVersions => '旧バージョンのベスト成績';

  @override
  String get flowHighestConstantsFromThisVersion => '現バージョンの最高定数';

  @override
  String get flowBestScoresFromThisVersion => '現バージョンのベスト成績';

  @override
  String get flowPattern => '配置';

  @override
  String get flowEvaluation => '評価';

  @override
  String get flowModeATakeTheTop50Charts =>
      'モードA：Best35とBest15を分けず、推定定数でのRating上位50譜面を選びます。';

  @override
  String get flowModeBReplaceConstantsInYourOfficial =>
      'モードB：公式Best35・Best15の定数を推定定数に置き換え、Ratingを再計算して降順に並べます。';

  @override
  String get flowModeCTakeTheTop35Older =>
      'モードC：推定定数でのRatingから、旧バージョンの上位35譜面と現バージョンの上位15譜面を選びます。';

  @override
  String get flowTop35FromOlderVersions => '旧バージョンの上位35';

  @override
  String get flowTop15FromThisVersion => '現バージョンの上位15';

  @override
  String flowP0ChartsHaveNoFittedConstantOfficial(String p0) {
    return '$p0譜面に推定定数がないため、公式定数を使用しています。';
  }

  @override
  String flowIncludesP0(String p0) {
    return '含む：$p0';
  }

  @override
  String flowChartDesigner50P0(String p0) {
    return '譜面制作者50 - $p0';
  }

  @override
  String flowVersion50P0(String p0) {
    return 'バージョン50 - $p0';
  }

  @override
  String flowGenre50P0(String p0) {
    return 'ジャンル50 - $p0';
  }

  @override
  String flowStar50P0(String p0) {
    return 'スター50 - $p0';
  }

  @override
  String flowTag50P0(String p0) {
    return 'タグ50 - $p0';
  }

  @override
  String flowPersonalizedBest50P0(String p0) {
    return '条件別Best50 - $p0';
  }

  @override
  String flowChartDesigner50P0Statistics(String p0) {
    return '譜面制作者50 - $p0 集計';
  }

  @override
  String flowVersion50P0Statistics(String p0) {
    return 'バージョン50 - $p0 集計';
  }

  @override
  String flowGenre50P0Statistics(String p0) {
    return 'ジャンル50 - $p0 集計';
  }

  @override
  String flowStar50P0Statistics(String p0) {
    return 'スター50 - $p0 集計';
  }

  @override
  String flowTag50P0Statistics(String p0) {
    return 'タグ50 - $p0 集計';
  }

  @override
  String flowP0Statistics(String p0) {
    return '$p0 集計';
  }

  @override
  String flowPersonalizedFittedBest50P0(String p0) {
    return '条件別推定Best50 - $p0';
  }

  @override
  String flowTagP0P1ChartsTop50By(String p0, String p1) {
    return 'タグ：$p0・計$p1譜面・推定定数の単曲Rating上位50譜面';
  }

  @override
  String get flowAverage => '平均';

  @override
  String get flowOlderVersions => '旧バージョン';

  @override
  String get flowCurrentVersion => '現バージョン';

  @override
  String flowP0InvalidEntriesAchievementOrDXScore(String p0) {
    return '⚠ 無効なデータが$p0件あります（達成率やでらっくスコアが譜面の上限を超えています）';
  }

  @override
  String get flowEG1005 => '例：100.5';

  @override
  String get flowEG3000 => '例：3000';

  @override
  String get flowEnterAchievement => '達成率を入力してください';

  @override
  String flowDifficultyP03(String p0) {
    return '難易度$p0';
  }

  @override
  String get flowRADescending => 'RAの高い順';

  @override
  String get flowRAAscending => 'RAの低い順';

  @override
  String get flowConstantDescending => '定数の高い順';

  @override
  String get flowConstantAscending => '定数の低い順';

  @override
  String get flowFilled => '入力済み';

  @override
  String flowCouldNotLoadP0(String p0) {
    return '読み込みに失敗しました：$p0';
  }

  @override
  String get flowModeATop50ByFittedRating => 'モードA：区分なしで推定Rating上位50譜面';

  @override
  String get flowModeBRecalculateOfficialBest35Best15Using =>
      'モードB：公式Best35・Best15を推定定数で再計算';

  @override
  String get flowModeCTop35OlderChartsAnd => 'モードC：旧曲上位35譜面・新曲上位15譜面';

  @override
  String get flow6MaximumReached => '✦ 6 到達済み';

  @override
  String get flowCouldNotLoadLeaderboardData => 'ランキングデータを読み込めませんでした';

  @override
  String get flowAchievementRanking2 => '達成率ランキング';

  @override
  String get flowDXScoreRanking2 => 'でらっくスコアランキング';

  @override
  String flowCouldNotFetchLeaderboardP0(String p0) {
    return 'ランキングを取得できませんでした：$p0';
  }

  @override
  String get flowBREAKShareRanking => 'BREAK割合ランキング';

  @override
  String get flowSameSongDifficultyGapRanking => '同曲の難易度差ランキング';

  @override
  String get flowSLIDEShareRanking => 'SLIDE割合ランキング';

  @override
  String get flowTOUCHShareRanking => 'TOUCH割合ランキング';

  @override
  String get flowTAPShareRanking => 'TAP割合ランキング';

  @override
  String get flowHOLDShareRanking => 'HOLD割合ランキング';

  @override
  String get flowBREAKCountRanking => 'BREAK数ランキング';

  @override
  String get flowNormalChartBREAKCountRanking => '通常譜面のBREAK数ランキング';

  @override
  String get flowConstantDifferenceRanking => '定数差ランキング';

  @override
  String get flowMASTERReMASTERConstantDifferenceRanking =>
      'MASTER/Re:MASTER定数差ランキング';

  @override
  String get flowEXPERTConstantDifferenceRanking => 'EXPERT定数差ランキング';

  @override
  String get flowSampleCountRanking => 'サンプル数ランキング';

  @override
  String get flowNoteCountRanking => 'ノーツ数ランキング';

  @override
  String get flowMASTERReMASTERAverageAchievementRanking =>
      'MASTER/Re:MASTER平均達成率ランキング';

  @override
  String get flowEXPERTAverageAchievementRanking => 'EXPERT平均達成率ランキング';

  @override
  String get flowBPMRanking => 'BPMランキング';

  @override
  String get flowBREAKShare => 'BREAK割合';

  @override
  String get flowConstantGap => '定数差';

  @override
  String get flowSLIDEShare => 'SLIDE割合';

  @override
  String get flowTOUCHShare => 'TOUCH割合';

  @override
  String get flowTAPShare => 'TAP割合';

  @override
  String get flowHOLDShare => 'HOLD割合';

  @override
  String get flowBREAKCount => 'BREAK数';

  @override
  String get flowSampleCount => 'サンプル数';

  @override
  String get flowRankByBREAKCountOrderCanBe => 'BREAK数で順位付け（正順・逆順を切替可能）';

  @override
  String get flowRankByBREAKCountExcludingUTAGEOrder =>
      '宴会場を除くBREAK数で順位付け（正順・逆順を切替可能）';

  @override
  String get flowBREAKCountTotalNotesRankedAsA =>
      'BREAK数÷総ノーツ数の割合で順位付け（正順・逆順を切替可能）';

  @override
  String get flowTAPCountTotalNotesIncludesSTDX =>
      'TAP数÷総ノーツ数。ST・DX・UTが対象（正順・逆順を切替可能）';

  @override
  String get flowHOLDCountTotalNotesIncludesSTDX =>
      'HOLD数÷総ノーツ数。ST・DX・UTが対象（正順・逆順を切替可能）';

  @override
  String get flowSLIDECountTotalNotesIncludesSTDX =>
      'SLIDE数÷総ノーツ数。ST・DX・UTが対象（正順・逆順を切替可能）';

  @override
  String get flowTOUCHCountTotalNotesIncludesDXUT =>
      'TOUCH数÷総ノーツ数。DX・UTが対象、STは除外（正順・逆順を切替可能）';

  @override
  String get flowOfficialConstantGapForEXPERTMASTERAnd =>
      '同曲のEXPERT→MASTER・MASTER→Re:MASTERの公式定数差（後者－前者、正順・逆順を切替可能）';

  @override
  String get flowRankByFittedMinusOfficialConstantOrder =>
      '推定定数と公式定数の差で順位付け（正順・逆順を切替可能）';

  @override
  String get flowMASTERReMASTEROnlyOrderCanBe =>
      'MASTER・Re:MASTERのみ（正順・逆順を切替可能）';

  @override
  String get flowEXPERTOnlyOrderCanBeReversed => 'EXPERTのみ（正順・逆順を切替可能）';

  @override
  String get flowRankByTotalPlayerSamplesOrderCan =>
      'プレイヤーのサンプル総数で順位付け（正順・逆順を切替可能）';

  @override
  String get flowRankByTheTotalOfAllFive => '5種類のノーツ合計で順位付け（正順・逆順を切替可能）';

  @override
  String get flowRankByAverageAchievementOrderCanBe => '平均達成率で順位付け（正順・逆順を切替可能）';

  @override
  String get flowRankBySongBPMOrderCanBe => '楽曲のBPMで順位付け（正順・逆順を切替可能）';

  @override
  String get flowEnterABVID => 'BV番号を入力してください';

  @override
  String get flowInvalidBVIDExpectedBVFollowedBy => 'BV番号の形式が正しくありません（BV＋10文字）';

  @override
  String get flowCheckFailedVideoInformationUnavailableTheBV =>
      '確認失敗：動画情報を取得できません（BV番号が存在しない可能性があります）';

  @override
  String flowVerifiedVideoTitleP0(String p0) {
    return '確認できました！動画タイトル：「$p0」';
  }

  @override
  String flowCheckFailedVideoTitleP0DoesNot(String p0, String p1) {
    return '確認失敗：動画タイトル「$p0」に曲名「$p1」が含まれていません';
  }

  @override
  String flowVerificationErrorP0(String p0) {
    return '確認中にエラーが発生しました：$p0';
  }

  @override
  String get flowSongPV => '楽曲PV';

  @override
  String get flowPlayThisChartAtLeastOnceBefore =>
      '評価するには、この譜面を1回以上プレイする必要があります';

  @override
  String get flowInvalidScorePleaseCheckIt => '成績が正しくありません。確認してください。';

  @override
  String get flowContentCannotBeEmpty => '内容を入力してください';

  @override
  String get flowCommentsCannotExceed500Characters => 'コメントは500文字以内で入力してください';

  @override
  String get flowSending => '送信中…';

  @override
  String get songChartConfirmationBilibili => 'Bilibiliで譜面確認動画を見る';

  @override
  String get songChartPlaybackInApp => '譜面をレンダリング';

  @override
  String get announcementCenter => 'お知らせ';

  @override
  String get announcementCenterSubtitle => 'サービスやプロジェクトのお知らせを見る';

  @override
  String get announcementDetail => 'お知らせの詳細';

  @override
  String get announcementEmpty => 'お知らせはありません';

  @override
  String get announcementLoadFailed => 'お知らせを読み込めませんでした';

  @override
  String get announcementLoadMore => 'さらに読み込む';

  @override
  String get flowOpenBilibili2 => 'Bilibiliを開く';

  @override
  String flowRelatedCollectiblesP0(String p0) {
    return '関連コレクション$p0';
  }

  @override
  String flowMyScoreP0(String p0) {
    return '自分の成績・$p0';
  }

  @override
  String flowPlayedP0Times(String p0) {
    return 'プレイ回数$p0回';
  }

  @override
  String flowFittedP0P1(String p0, String p1) {
    return '推定$p0$p1';
  }

  @override
  String get flowDuration3 => '長さ';

  @override
  String get flowScoreHistory => '成績履歴';

  @override
  String get flowData => 'データ';

  @override
  String get flowCommunity => 'コミュニティ';

  @override
  String get flowTools => 'ツール';

  @override
  String get flowTrueBREAKTAP => '通常BREAK TAP';

  @override
  String get flowTrueBREAKHOLD => '通常BREAK HOLD';

  @override
  String get flowProtectedBREAK => '保護付きBREAK';

  @override
  String get flowBREAKStar => 'BREAKスター';

  @override
  String get flowCategory2 => '種類';

  @override
  String get flowTotal => '計';

  @override
  String get flowSSSAllowance => 'SSS+許容数';

  @override
  String get flowSSSAllowance2 => 'SSS許容数';

  @override
  String get flowChartTagsReferenceOnly => '譜面タグ（参考用）';

  @override
  String get flowPreview => '試聴';

  @override
  String get flowMore => 'その他';

  @override
  String get flowViewChartCode => '譜面コードを見る';

  @override
  String get flowUTAGESongsAreExcludedFromBest50 => '宴会場の楽曲はBest50の対象外です';

  @override
  String flowThisChartIsAlreadyWithinP0With(String p0) {
    return 'この譜面はすでに$p0内にあり、向上の余地がありません';
  }

  @override
  String flowThisChartCannotEnterP0(String p0) {
    return 'この譜面は$p0に入れません';
  }

  @override
  String flowReachP0ToP1P2(String p0, String p1, String p2) {
    return '$p0%で$p1 $p2';
  }

  @override
  String get flowEnter => 'ランクイン';

  @override
  String flowThisChartHasRAP0ReachingThe(String p0, String p1) {
    return 'この譜面の現在のRAは$p0です。以下の達成率で$p1の合計に加算できる値：';
  }

  @override
  String flowThisChartIsNotInP0The(String p0, String p1) {
    return 'この譜面は$p0の対象外で、末尾はRA $p1です。以下の達成率で入れ替えた場合に合計に加算できる値：';
  }

  @override
  String flowP0BaseP1(String p0, String p1) {
    return '$p0（基準$p1）';
  }

  @override
  String get flowUserUpload => 'ユーザー投稿';

  @override
  String get flowRedisCache => 'Redisキャッシュ';

  @override
  String get flowAutomaticLookup => '自動取得';

  @override
  String get flowUnknownType => '不明な種類';

  @override
  String get flowCountCannotBeNegative => '個数に負の値は指定できません';

  @override
  String flowPlayedCountP0CannotExceedTheTotal(String p0, String p1) {
    return '判定済みの合計（$p0）はBREAKの総数（$p1）を超えられません';
  }

  @override
  String flowBREAKLossIsP0BeyondTheSS(String p0) {
    return 'BREAK損失が$p0%でSS（-2%）の上限を超えています。許容できる判定はありません。';
  }

  @override
  String flowP0DaysApart(String p0) {
    return '（$p0日の差）';
  }

  @override
  String flowFirstReleaseP0(String p0) {
    return '初登場$p0';
  }

  @override
  String get flowBase => '基準';

  @override
  String get flowProtectedNOTEDistribution => '保護付きNOTE分布';

  @override
  String get flowProtectedTAP => '保護付きTAP';

  @override
  String get flowProtectedHOLD => '保護付きHOLD';

  @override
  String get flowUnprotectedNOTEDistribution => '保護なしNOTE分布';

  @override
  String get flowUnprotectedTAP => '保護なしTAP';

  @override
  String get flowUnprotectedHOLD => '保護なしHOLD';

  @override
  String get flowTwoColumns => '2列';

  @override
  String get flowOneColumn => '1列';

  @override
  String flowP00Songs(String p0) {
    return '$p0 0曲';
  }

  @override
  String flowP0P1SongsMinP2AvgP3(String p0, String p1, String p2, String p3) {
    return '$p0 $p1曲・最低$p2・平均$p3・カードをタップして向上の余地を確認';
  }

  @override
  String get flowSongLimitReached => '単曲の上限に到達済み';

  @override
  String flowChartHistoryCouldNotReadChartHistoryIgnored(String p0) {
    return '[ChartHistory] 譜面履歴の読み込み失敗（無視）：$p0';
  }

  @override
  String flowP0AchievementP1P2(String p0, String p1, String p2) {
    return '$p0\n達成率$p1%$p2';
  }

  @override
  String flowDXScoreP03(String p0) {
    return '・でらっくスコア$p0';
  }

  @override
  String get flow1DataPoint => '記録点1件';

  @override
  String flowP0Changes(String p0) {
    return '$p0回の変化';
  }

  @override
  String get flowDXScoreOfMaximum => 'でらっくスコア（満点比%）';

  @override
  String flowP0AchievementP1DXScoreP2(String p0, String p1, String p2) {
    return '$p0\n達成率$p1%\nでらっくスコア$p2';
  }

  @override
  String get flowChartLimit => '譜面の上限';

  @override
  String get flowDeleteThisDataPoint2 => 'この記録点を削除';

  @override
  String get flowPlayerBriefProfile => 'プレイヤーの簡易プロフィール';

  @override
  String get flowBriefProfileUnavailable => '簡易プロフィールを取得できません';

  @override
  String get flowLoadingBriefProfile => '簡易プロフィールを読み込み中…';

  @override
  String get flowNoBackgroundSet => '背景未設定';

  @override
  String get flowLoadingBackground => '背景を読み込み中';

  @override
  String get flowBackgroundUnavailable => '背景を表示できません';

  @override
  String get flowNoNameplateSet => 'ネームプレート未設定';

  @override
  String get flowLoadingNameplate => 'ネームプレートを読み込み中';

  @override
  String get flowNameplateUnavailable => 'ネームプレートを表示できません';

  @override
  String flowTitleP0(String p0) {
    return '称号 #$p0';
  }

  @override
  String get flowNotAttempted => '未挑戦';

  @override
  String get flowRedPass => '赤合格';

  @override
  String get flowEnterAValidTotalAchievement => '有効な合計達成率を入力してください';

  @override
  String get flowTotalAchievementMustBeBetween0And => '合計達成率は0～404%で入力してください';

  @override
  String get flowTotalAchievementSupportsUpToFourDecimal =>
      '合計達成率は小数第4位まで入力できます';

  @override
  String get flowTotal2 => '合計';

  @override
  String get flowByLevel => 'レベル別';

  @override
  String get flowByConstant => '定数別';

  @override
  String get flowRegression => '低下';

  @override
  String get flowChange2 => '変化';

  @override
  String get flowClosePlaybackModeSelection => '再生モードの選択を閉じる';

  @override
  String get flowSequential => '順番に再生';

  @override
  String get flowShuffle => 'シャッフル';

  @override
  String get flowRepeatOne => '1曲リピート';

  @override
  String get flowTranslationIsUnavailableTryAgainLater =>
      '現在翻訳できません。後でもう一度お試しください。';

  @override
  String get flowTranslationFailedTryAgainLater =>
      '翻訳できません。通信環境を確認してから曲名翻訳を開き直してください。';

  @override
  String get flowNumberOfEntries => '追加回数';

  @override
  String flowSourceP02(String p0) {
    return '取得元 $p0';
  }

  @override
  String flowGeneratedByChiffonMaiCommunityGroupP0(String p0) {
    return 'Generated by ChiffonMai・交流グループ$p0';
  }

  @override
  String get flowExportSuccessful => '書き出しました';

  @override
  String get flowExported => '書き出し済み';

  @override
  String get flow50Rows1Column => '50行1列';

  @override
  String get flow1Row50Columns => '1行50列';

  @override
  String get flowZoomOut => '縮小';

  @override
  String get flowZoomIn => '拡大';

  @override
  String get flowFitToWindow => 'ウィンドウに合わせる';

  @override
  String get flowMustBeGreaterThan0 => '0より大きい値にしてください';

  @override
  String flowMustNotExceedP0P1(String p0, String p1) {
    return '$p0$p1以下にしてください';
  }

  @override
  String flowLimitP0P1(String p0, String p1) {
    return '上限$p0（$p1）';
  }

  @override
  String flowRatingP0Best35P1Best15P2Average(
      String p0, String p1, String p2, String p3, String p4) {
    return 'Rating $p0\nBest35 $p1・Best15 $p2\n平均達成率$p3%\n平均でらっくスコア率$p4%';
  }

  @override
  String get flowTheoreticalBest35HighestConstantsFromOlderVersions =>
      '理論Best35・旧バージョンの最高定数';

  @override
  String get flowBest35BestScoresFromOlderVersions => 'Best35・旧バージョンのベスト成績';

  @override
  String get flowTheoreticalBest15HighestConstantsFromThisVersion =>
      '理論Best15・現バージョンの最高定数';

  @override
  String get flowBest15BestScoresFromThisVersion => 'Best15・現バージョンのベスト成績';

  @override
  String flowAverageP02(String p0) {
    return '平均$p0';
  }

  @override
  String flowFittedRatingP0AverageRatingP1Average(
      String p0, String p1, String p2, String p3) {
    return '推定Rating $p0\n平均Rating $p1\n平均達成率$p2%\n平均でらっくスコア率$p3%';
  }

  @override
  String get flowBest50BasedOnFittedConstants => '推定定数に基づくBest50';

  @override
  String flowP0ChartsTotalRatingP1AverageDX(String p0, String p1, String p2) {
    return '計$p0譜面\n合計Rating $p1\n平均でらっくスコア率$p2%';
  }

  @override
  String flowAverageRAP0(String p0) {
    return '平均RA $p0';
  }

  @override
  String flowFittedRatingP0VsThisTagS(
      String p0, String p1, String p2, String p3, String p4, String p5) {
    return '推定Rating $p0（このタグのBest50比$p1$p2）\n平均Rating $p3\n平均達成率$p4%\n平均でらっくスコア率$p5%';
  }

  @override
  String get flowChartType => '譜面タイプ';

  @override
  String get flowReferenceDuration => '参考時間';

  @override
  String get flowNOTECountsAndTotalNotes => 'NOTE数と総ノーツ数';

  @override
  String get flowBREAKCounts => 'BREAK数';

  @override
  String get flowTotalNotes => '総ノーツ数';

  @override
  String get flowOfficialConstant => '公式定数';

  @override
  String get flowFittedConstant => '推定定数';

  @override
  String get flowTotal3 => '合計';

  @override
  String get flowRequestingStoragePermission => 'ストレージ権限を確認中…';

  @override
  String get flowBuildingExportContent => '書き出し内容を構築中…';

  @override
  String get flowPreloadingImages => '画像を事前読み込み中…';

  @override
  String get flowRenderingExportContent => '書き出し内容を描画中…';

  @override
  String get flowGeneratingImage => '画像を生成中…';

  @override
  String get flowSavingImage => '画像を保存中…';

  @override
  String get flowExportComplete => '書き出し完了';

  @override
  String get flowBPMRange => 'BPM範囲';

  @override
  String get flowBaseBPM => '基準BPM';

  @override
  String get flowSOrLower => 'S+以下';

  @override
  String get flowNoCombo => 'コンボなし';

  @override
  String get flowNoSync => 'シンクなし';

  @override
  String flowCouldNotLoadDataP0(String p0) {
    return 'データを読み込めませんでした：$p0';
  }

  @override
  String get flowUncategorized => '未分類';

  @override
  String get flowNarrowPass50 => 'ぎりぎり達成50';

  @override
  String get flowJustShort50 => '寸止め50';

  @override
  String get flowNarrowSSS50 => 'ぎりぎりSSS+50';

  @override
  String get flowJustShortOfSSS50 => 'SSS+寸止め50';

  @override
  String get flowNarrowSSS502 => 'ぎりぎりSSS50';

  @override
  String get flowJustShortOfSSS502 => 'SSS寸止め50';

  @override
  String get flowChartDesigner50 => '譜面制作者50';

  @override
  String get flowGenre50 => 'ジャンル50';

  @override
  String get flowVersion50 => 'バージョン50';

  @override
  String get flowLevel50 => 'レベル50';

  @override
  String flowLevel50P0(String p0) {
    return 'レベル50 - $p0';
  }

  @override
  String flowCategoryLevel50P0(String p0) {
    return '種類：レベル50 - $p0';
  }

  @override
  String get flowStar50 => 'スター50';

  @override
  String get flowTag50 => 'タグ50';

  @override
  String get flowRandom50 => 'ランダム50';

  @override
  String get flowOverreach50 => '背伸び50';

  @override
  String get flowDifficulty50 => '難易度50';

  @override
  String get flowDan => '段位';

  @override
  String get flowTrueDan => '真段位';

  @override
  String get flowOverallRanking => '総合ランキング';

  @override
  String get flowStarBonus => 'スターボーナス';

  @override
  String get flowToNextStar => '次のスターまで';

  @override
  String get flowPNGLossless => 'PNG可逆圧縮';

  @override
  String get flowOriginalQuality => '元の画質';

  @override
  String get flowClearImageSmallerFile => '鮮明でファイルサイズを抑える';

  @override
  String get flowGoodForSharing => '共有に最適';

  @override
  String get flowSmallestFile => '最小サイズ';

  @override
  String get detailChartBpm => '譜面';

  @override
  String get bestDisplayCover => '画像';

  @override
  String get bestDisplayTwoColumns => '2列';

  @override
  String get bestDisplayOneColumn => '1列';

  @override
  String rankingServiceUnavailable(String code) {
    return 'ランキングサービスを利用できません（$code）';
  }

  @override
  String get rankingInvalidResponse => 'ランキングの応答形式が正しくありません';

  @override
  String get ratingFetchFailed => '評価を取得できません。通信を確認し、後でこの譜面を開き直してください。';

  @override
  String commentPostHttpFailed(String code) {
    return 'コメントを投稿できませんでした（$code）';
  }

  @override
  String commentDeleteHttpFailed(String code) {
    return 'コメントを削除できませんでした（$code）';
  }

  @override
  String get unknownDataSource => '不明な取得元';

  @override
  String get exportBlackTheme => '黒';

  @override
  String get songTabHistory => '履歴';

  @override
  String get songTabCommunity => '交流';

  @override
  String get flowUnknown => '不明';

  @override
  String get flowChooseDownloadMethod => 'ダウンロード方法を選択';

  @override
  String get flowDownloadInBrowser => 'ブラウザでダウンロード';

  @override
  String get flowOpenDownloadPage => 'ダウンロードページを開く';

  @override
  String get flowDownloadInApp => 'アプリ内でダウンロード';

  @override
  String get flowDownloadInTheBackgroundWhileYouKeep =>
      'アプリを使いながらバックグラウンドでダウンロード';

  @override
  String get flowChooseDownloadRoute => 'ダウンロード経路を選択';

  @override
  String get flowCouldNotConnectToTheServerCheck =>
      'サーバーに接続できません。接続を確認して再試行してください。';

  @override
  String get flowYouAreUpToDate => '最新バージョンです';

  @override
  String flowCurrentVersionP0BuildP1(String p0, String p1) {
    return '現在のバージョン：$p0（ビルド：$p1）';
  }

  @override
  String flowLatestVersionP0BuildP1(String p0, String p1) {
    return '最新バージョン：$p0（ビルド：$p1）';
  }

  @override
  String flowLatestChangesP0(String p0) {
    return '最新の更新内容：\n$p0';
  }

  @override
  String get flowHideFor3Days => '3日間表示しない';

  @override
  String get flowDownloadNow => '今すぐダウンロード';

  @override
  String flowCouldNotOpenLinkP0(String p0) {
    return 'リンクを開けませんでした：$p0';
  }

  @override
  String get flowEmailAddressCopied => 'メールアドレスをコピーしました';

  @override
  String get flowCreationAndSupport => '制作と支援';

  @override
  String get flowSupporterAcknowledgments => '支援者への謝辞';

  @override
  String get flowDataAndServices => 'データとサービス';

  @override
  String get flowDesignInspiration => 'デザインの参考';

  @override
  String get flowThankYouForEveryContributionThatHelps =>
      'ChiffonMaiの成長を支えてくださる皆様に感謝します。';

  @override
  String get flowHereForEveryMaimaiVisit => 'maimaiを遊ぶ毎日のお供に';

  @override
  String get flowReadingVersion => 'バージョンを読み込み中…';

  @override
  String flowVersionP02(String p0) {
    return 'バージョン$p0';
  }

  @override
  String get flowAppRegistrationICP20240152563A =>
      'アプリ登録番号：津ICP备2024015256号-3A';

  @override
  String get flowDevelopmentAndMaintenance => '開発と保守';

  @override
  String get flowLeadDevAndAndroidBuild => 'メイン開発とAndroid版のビルド';

  @override
  String get flowIosBuildAndMaintenance => 'iOS版のビルドと保守';

  @override
  String get flowInputError => '入力エラー';

  @override
  String get flowTargetAchievement => '目標達成率';

  @override
  String get flowEG1005000 => '例：100.5000';

  @override
  String get flowJudgmentDetails => '判定の内訳';

  @override
  String get flowForBREAKEnterTheMainJudgmentCounts =>
      'BREAKは大分類の判定数のみ入力します。50落ち・100落ちとGREATの内訳は逆算します。';

  @override
  String get flowCalculating2 => '計算中…';

  @override
  String get flowCalculateBREAKDetails => 'BREAKの内訳を計算';

  @override
  String get flowSolutionFoundError00001 => '解が見つかりました（誤差≤0.0001%）';

  @override
  String get flowNoExactSolutionShowingTheClosestResult =>
      '完全一致の解がないため、最も近い結果を表示します';

  @override
  String flowTargetP0BaseP1ExtraP2(String p0, String p1, String p2) {
    return '目標$p0%・基礎$p1%・追加$p2%';
  }

  @override
  String flowTotalAchievementP0P1P2(String p0, String p1, String p2) {
    return '合計達成率$p0%・$p1 $p2%';
  }

  @override
  String get flowError2 => '誤差';

  @override
  String get flowMinimumError => '最小誤差';

  @override
  String get flowJudgmentLossPerNote => '1ノーツの判定損失';

  @override
  String flowP0BREAKsBaseBonusScoreRatiosBelow(String p0) {
    return 'BREAK計$p0個・各行の下に基礎点／ボーナス点の割合を表示';
  }

  @override
  String flowP0P1NotesRedValuesShowAchievement(String p0, String p1) {
    return '$p0 計$p1個・赤字はその判定で失う達成率';
  }

  @override
  String get flowViewPerNoteLoss => '1ノーツの損失を見る';

  @override
  String get flowLiveAchievement => 'リアルタイム達成率';

  @override
  String get flowEnterJudgmentCountsBelowToCalculateAutomatically =>
      '各判定の個数を入力すると自動で計算します';

  @override
  String flowTotalAchievementP0GradeP1(String p0, String p1) {
    return '合計達成率$p0%、ランク$p1';
  }

  @override
  String flowBaseP0BonusP1(String p0, String p1) {
    return '基礎$p0%・ボーナス$p1%';
  }

  @override
  String get flowAlreadyAtTheHighestGradeSSS => '最高ランクのSSS+に到達済み';

  @override
  String flowP2NeededForP0P1(String p0, String p1, String p2) {
    return '$p0（$p1%）まであと$p2%';
  }

  @override
  String get flowAlternatingPlayRestSegmentsLetTheWheel =>
      '遊ぶ・休むを交互に並べたルーレットで、今日のゲーセン行きを決めましょう。';

  @override
  String get flowSegments => '区画数';

  @override
  String get flowFewerSegments => '区画を減らす';

  @override
  String get flowMoreSegments => '区画を増やす';

  @override
  String get flow20ByDefaultUpTo100Changes =>
      '初期値は20、最大100区画。交互の配置を保つため2区画ずつ変更します。';

  @override
  String get flowSpinning => '回転中…';

  @override
  String get flowStartWhenYouAreReady => '準備ができたら始めましょう';

  @override
  String flowThisSpinP0(String p0) {
    return '今回：$p0';
  }

  @override
  String get flowSpin => '回す';

  @override
  String get flowError3 => '誤差＋';

  @override
  String get flowEG5 => '例：5';

  @override
  String get flowNoMatchingResults => '条件に合う結果がありません';

  @override
  String get flowBREAKDistributionCalculator => 'BREAK分布の計算';

  @override
  String get flowTAPGREATAllowance => ' TAP GREATの許容数';

  @override
  String get flowUserData => 'ユーザーデータ';

  @override
  String flowP0TAPGREATs(String p0) {
    return 'TAP GREAT $p0個';
  }

  @override
  String get flowTodaySRecommendations => '今日のおすすめ';

  @override
  String get flowPreparingTodaySRecommendations => '今日のおすすめを準備中…';

  @override
  String get flowAnotherBatch => '別の候補';

  @override
  String get flowPickingTodaySRecommendations => '今日のおすすめを選択中…';

  @override
  String get flowNoChartsToRecommendYetRefreshData =>
      'おすすめの譜面がありません。\n先にホームでデータを更新してください。';

  @override
  String get flowBackupsExportFavoritesChartNotesAccountProfiles =>
      'お気に入り・譜面メモ・アカウント情報・設定・曲当て統計・成績とRatingの履歴・カスタム背景・保存済みローカル譜面パッケージをJSONに書き出します。\n\nログイン情報・個人キー・自動同期の認証情報は含まれず、新しい端末で再認証が必要です。楽曲データ・maidata・音源・PV・ランキングなど再取得できるキャッシュも含みません。\n\n旧形式のバックアップにも対応しますが、当時含まれていた設定・データのみ復元できます。ファイル上限は50 MBです。';

  @override
  String get flowExportBackup => 'バックアップを書き出す';

  @override
  String get flowExportLocalDataAsAJSONFile => 'ローカルデータをJSONファイルに書き出す';

  @override
  String flowExportedToP0(String p0) {
    return '書き出し先：$p0';
  }

  @override
  String get flowImportBackup => 'バックアップを読み込む';

  @override
  String get flowRestoreDataFromAJSONBackup => 'JSONバックアップからデータを復元';

  @override
  String get flowChooseWhereToSaveTheBackup => 'バックアップの保存先を選択';

  @override
  String get flowExportCancelled => '書き出しをキャンセルしました';

  @override
  String get flowConfirmRestore => '復元の確認';

  @override
  String get flowRestoringOverwritesCurrentLocalSettingsAndProfiles =>
      '復元すると現在のローカル設定とユーザー情報を上書きします。v3ではユーザーファイルも復元します。旧形式は元々含まれている内容のみ復元します。先に現在のバックアップを書き出すことをおすすめします。';

  @override
  String flowBackupVersionVP0(String p0) {
    return 'バックアップのバージョン：v$p0';
  }

  @override
  String flowExportedP0(String p0) {
    return '書き出し日時：$p0';
  }

  @override
  String flowContainsP0DataItems(String p0) {
    return '$p0件のデータを含みます';
  }

  @override
  String flowUserFilesP0(String p0) {
    return 'ユーザーファイル：$p0件';
  }

  @override
  String flowExcludedP0CacheItems(String p0) {
    return 'キャッシュ$p0件を除外';
  }

  @override
  String get flowSongMaidataAndLeaderboardCachesAreExcluded =>
      '楽曲・maidata・ランキングなどのキャッシュは含まれず、復元後に必要に応じて再取得します。初回の読み込みは遅くなる場合があります。ログイン情報は復元しません。';

  @override
  String get flowThisCannotBeUndoneContinue => 'この操作は取り消せません。続行しますか？';

  @override
  String get flowRestore => '復元';

  @override
  String flowRestoredP0SettingsAndP1UserFiles(String p0, String p1) {
    return '設定$p0件とユーザーファイル$p1件を復元しました。\nすべての変更を反映するにはアプリを再起動してください。';
  }

  @override
  String flowImportFailedP02(String p0) {
    return '読み込みに失敗しました：$p0';
  }

  @override
  String get flowMinimumConstant => '最低定数';

  @override
  String get flowMaximumConstant => '最高定数';

  @override
  String get flowNoRecommendationsCheckTheConstantRange =>
      'おすすめがありません。定数の範囲を確認してください。';

  @override
  String get flowRenameFavoritesFolder => 'お気に入りフォルダの名前を変更';

  @override
  String get flowEnterANewName => '新しい名前を入力してください';

  @override
  String get flowDeleteFavoritesFolder => 'お気に入りフォルダを削除';

  @override
  String flowDeleteP0ChartsWillRemainButWill(String p0) {
    return '「$p0」を削除しますか？\n譜面は削除されませんが、グループから外れます。';
  }

  @override
  String flowDeletedP0(String p0) {
    return '「$p0」を削除しました';
  }

  @override
  String get flowImportFavorites => 'お気に入りを読み込む';

  @override
  String get flowAddChartsToFavoritesFoldersFromSong =>
      '楽曲詳細から譜面をお気に入りフォルダに追加できます';

  @override
  String flowOrUseImportFavoritesAboveP0(String p0) {
    return 'または上の「お気に入りを読み込む」から、$p0';
  }

  @override
  String get flowRemoveChart => '譜面を削除';

  @override
  String flowRemoveP1FromP0(String p0, String p1) {
    return '「$p0」から「$p1」を削除しますか？';
  }

  @override
  String get flowRemove => '削除';

  @override
  String get flowRemoved => '削除しました';

  @override
  String get flowSortOrder => '並び順';

  @override
  String get flowExportFavorites => 'お気に入りを書き出す';

  @override
  String get flowFavoritesFolderIsEmpty => 'お気に入りフォルダは空です';

  @override
  String get flowRemoveFromFavoritesFolder => 'お気に入りフォルダから削除';

  @override
  String flowP0Selected(String p0) {
    return '$p0件選択中';
  }

  @override
  String get flowMove => '移動';

  @override
  String get flowRemoveMultipleCharts => '譜面をまとめて削除';

  @override
  String flowRemoveP1ChartsFromP0(String p0, String p1) {
    return '「$p0」から$p1譜面を削除しますか？';
  }

  @override
  String flowRemovedP0Charts(String p0) {
    return '$p0譜面を削除しました';
  }

  @override
  String get flowNoOtherFoldersToMoveTo => '移動先のフォルダがありません';

  @override
  String get flowMoveTo => '移動先…';

  @override
  String flowMovedP0Charts(String p0) {
    return '$p0譜面を移動しました';
  }

  @override
  String get flowThisFolderIsEmptyThereAreNo => 'このフォルダは空のため、書き出す譜面がありません。';

  @override
  String get flowChooseWhereToExportFavorites => 'お気に入りの書き出し先を選択';

  @override
  String flowExportedP02(String p0) {
    return '$p0を書き出しました';
  }

  @override
  String get flowImportItInTheAppOrOpen =>
      'アプリの「お気に入りを読み込む」、またはファイル管理アプリでこのファイルを開くと直接読み込めます。';

  @override
  String get flowFileSavedTo => 'ファイルの保存先：';

  @override
  String get flowThePublicDirectoryIsNotWritableSaved =>
      '公開フォルダに書き込めないため、アプリの専用フォルダに保存しました。ファイル管理アプリから見えない場合があります。';

  @override
  String get flowInvalidLink => '無効なリンク';

  @override
  String get flowCouldNotOpenABrowserLinkCopied3 =>
      'リンクをコピーしました。ブラウザのアドレス欄に貼り付けて開いてください。';

  @override
  String get flowRelatedCommunityProjectsTapACardTo =>
      '関連するコミュニティのプロジェクトです。カードをタップするとブラウザで開きます。';

  @override
  String flowSkippedP0ForThisSession(String p0) {
    return '今回のみ$p0をスキップしました';
  }

  @override
  String flowCouldNotSaveFeedbackP0(String p0) {
    return 'フィードバックを保存できませんでした：$p0';
  }

  @override
  String flowStoppedRecommendingP0UndoInFeedbackManagement(String p0) {
    return '$p0のおすすめを停止しました（フィードバック管理で解除できます）';
  }

  @override
  String flowPausedRecommendationsForP0For14Days(String p0) {
    return '$p0のおすすめを14日間停止しました';
  }

  @override
  String get flowUndo => '元に戻す';

  @override
  String get flowManageFeedback => 'フィードバック管理';

  @override
  String get flowNoChartsCanDirectlyRaiseYourRating =>
      '今すぐRatingを上げられる譜面がありません。\n成績を更新してから確認してください。';

  @override
  String get flowNoUnseenCandidatesMatchStartOverOr =>
      '条件に合う未表示の候補がありません。\n最初からやり直すか、フィードバック管理で除外を解除してください。';

  @override
  String get flowTotalGainIfAllTargetsOnThis =>
      'このページの目標をすべて達成した場合の合計（B50を順に再計算し、入れ替わりを考慮）';

  @override
  String flowBatchP0P1EntriesEachGainIs(String p0, String p1) {
    return '第$p0組・$p1件（各増分は独立しており、そのまま合計できません）';
  }

  @override
  String get flowStartOver => '最初から';

  @override
  String get flowNoMore => 'これ以上ありません';

  @override
  String get flowCurrentB50 => '現在のB50';

  @override
  String flowB35CutoffP0(String p0) {
    return 'B35・下限$p0';
  }

  @override
  String flowB15CutoffP0(String p0) {
    return 'B15・下限$p0';
  }

  @override
  String flowCountedB35P0P1B15P2P3(String p0, String p1, String p2, String p3) {
    return '集計済み：B35 $p0/$p1・B15 $p2/$p3';
  }

  @override
  String get flowNetGain => '純増';

  @override
  String get flowFeedback => 'フィードバック';

  @override
  String get flowSkipThisTime => '今回はスキップ';

  @override
  String get flowTemporarilyStuck14Days => '一時的に行き詰まり（14日間）';

  @override
  String get flowDislikeThisChart => 'この譜面は好みではない';

  @override
  String flowNoScoreRecordedReferenceTargetP0(String p0) {
    return '記録なし→参考目標$p0%';
  }

  @override
  String flowP0P1GainP2(String p0, String p1, String p2) {
    return '$p0% → $p1%（上昇$p2%）';
  }

  @override
  String get flowSteadyTargetImprovement020Challenge0 =>
      '堅実＝目標上昇幅≤0.20%、挑戦＝≤0.80%、探索＝成績未記録で、同定数の自己成績中央値から推定。「堅実」は差が小さいことを示し、成功率ではありません。\nローカルの成績キャッシュに基づき、データ更新後に結果も変わります。';

  @override
  String get flowRatingGainRecommendationsPoweredByAWMC =>
      'Rating向上おすすめアルゴリズム：AWMC提供';

  @override
  String get flowUndoingDoesNotInsertChartsBackInto =>
      '解除した譜面は現在の組には戻りません。次の組や最初からやり直した際に再び表示されます。';

  @override
  String get flowNoFeedbackYet => 'フィードバックがありません';

  @override
  String get flowDislikedUntilUndone => '好みではない・解除まで';

  @override
  String flowTemporarilyStuckClearsAutomaticallyOnP0(String p0) {
    return '一時停止・$p0に自動解除';
  }

  @override
  String flowP0ArcadesTapToExpand(String p0) {
    return '$p0店舗、タップで展開';
  }

  @override
  String get flowTurnOnDeviceLocationServicesFirst => '先に端末の位置情報サービスを有効にしてください';

  @override
  String get flowLocationPermissionIsPermanentlyDeniedEnableIt =>
      '位置情報の権限が拒否されています。システム設定で許可してください。';

  @override
  String get flowCouldNotGetYourLocationCheckThat =>
      '端末から現在地を取得できませんでした。しばらくしてから再試行してください。';

  @override
  String get arcadeLocationPermissionUnavailable =>
      '位置情報の利用が許可されていません。端末の設定を確認してください。';

  @override
  String flowLocationFailedP0(String p0) {
    return '位置情報の取得に失敗しました：$p0';
  }

  @override
  String get flowFiltered => '（絞り込み中）';

  @override
  String flowP0ArcadesInViewNearbyPointsGrouped(String p0) {
    return '表示範囲内$p0店舗（近い地点は自動で統合）';
  }

  @override
  String flowLastUpdatedP0(String p0) {
    return '最終更新：$p0';
  }

  @override
  String get flowSearchArcadeNameOrAddress => '店舗名や住所で検索';

  @override
  String get flowMachineFilters => '筐体の絞り込み';

  @override
  String get flowNoArcadeDataYet => '店舗データがありません';

  @override
  String get flowMachines => '🎮 筐体：';

  @override
  String get flowCouldNotOpenTheLinkTryAgain =>
      'リンクを開けません。既定のブラウザを確認して開き直してください。';

  @override
  String get flowCouldNotLoadDocumentTapToRetry => '文書を読み込めません。タップして再試行。';

  @override
  String get flowSubmitALoadingQuote => '読み込みメッセージを投稿';

  @override
  String get flowAddALocalQuote => 'ローカルメッセージを追加';

  @override
  String get flowUploadFailedTryAgainLater => '送信できませんでした。後でもう一度お試しください。';

  @override
  String flowSubmittedForReviewP0ShownOnlyAfter(String p0) {
    return '審査に送信しました（$p0）。承認後に表示されます';
  }

  @override
  String get flowLocalQuoteAdded => 'ローカルメッセージを追加しました';

  @override
  String get flowCouldNotFetchLoadingQuotesKeptThe =>
      '読み込みメッセージを取得できませんでした。ローカルキャッシュを保持しました。';

  @override
  String get flowRefreshQuotes => 'メッセージを更新';

  @override
  String flowP0QuotesEnabled(String p0) {
    return '/ $p0件有効';
  }

  @override
  String get flowAddLocally => 'ローカルに追加';

  @override
  String get flowUploadToCloud => 'クラウドに投稿';

  @override
  String get flowDeleteLocalQuote => 'ローカルメッセージを削除';

  @override
  String get flowEnterALoadingQuote => '読み込みメッセージを入力';

  @override
  String get flowDataFromIsMaiDownByChongxi => 'データ提供：ChongxiのisMaiDown';

  @override
  String get flowServiceStatus => 'サービス状態';

  @override
  String get flowReadingServerStatus => 'サーバー状態を取得中…';

  @override
  String flowUpdatedP02(String p0) {
    return '更新日時：$p0';
  }

  @override
  String get flowDifficultyNotSpecified => '難易度未指定';

  @override
  String flowNoteP0(String p0) {
    return 'メモ：$p0';
  }

  @override
  String get flowRemoveThisEntry => 'この1件を削除';

  @override
  String get flowMeetChiffonMai => 'ChiffonMaiを知ろう';

  @override
  String get flowFiveTabsKeepEverythingWithinReach => '5つのタブから必要な機能を見つけられます。';

  @override
  String get flowRefreshDataThenStartExploring => 'データを更新してから始めましょう';

  @override
  String get flowARefreshPreparesSongsConstantsTagsAnd =>
      'データ更新で楽曲・定数・タグ・成績を準備します。\nログインせずに見ることもできます。';

  @override
  String get flowMakeItFeelLikeYourApp => '自分好みの使い心地に';

  @override
  String get flowFindTheseOptionsInMeSettingsAnd => '「マイページ」の設定からいつでも変更できます。';

  @override
  String get flowPhotosAndMedia => '写真とメディア';

  @override
  String get flowChooseCoverArtAndSaveExportedSong =>
      'ジャケットを選択し、書き出した楽曲情報や成績画像を保存します。';

  @override
  String get flowCamera => 'カメラ';

  @override
  String get flowCaptureCoverArtOrScoreImagesFor => 'ジャケットや成績を撮影して画像認識に使います。';

  @override
  String get flowLocation => '位置情報';

  @override
  String get flowUsedForLocationFeaturesOnTheGlobal => '世界のゲーセンマップで現在地を利用します。';

  @override
  String get flowNotifications => '通知';

  @override
  String get flowShowPlaybackControlsDuringBackgroundMusicPlayback =>
      'バックグラウンド再生中に通知プレイヤーを表示します。';

  @override
  String get flowCouldNotSaveConfirmationPleaseRetry =>
      '確認内容を保存できません。空き容量を確認してからもう一度確定してください。';

  @override
  String get flowSeparateGuardianConsent => '保護者による個別の同意';

  @override
  String get flowPleaseHandTheDeviceToAGuardian =>
      '端末を保護者に渡してください。保護者は以下の文書を読み、処理する情報・利用目的・情報の照会や削除方法を確認してください。';

  @override
  String get flowIAmThisUserSGuardianI =>
      '私はこのユーザーの保護者です。利用規約とプライバシーポリシーを読み、同意し、機能の提供に必要な被保護者の個人情報の処理に同意します。';

  @override
  String get flowAfterConsentPermissionsAndFeaturesRemainOptional =>
      '同意後も権限や機能は必要に応じて選べます。プライバシーポリシーに従って同意の撤回や情報の削除も申請できます。';

  @override
  String get flowGuardianConsent => '保護者の同意';

  @override
  String get flowGoBackOnceMoreToExit => 'もう一度戻るとアプリを終了します';

  @override
  String get flowGettingStartedWithChiffonMai => 'ChiffonMaiをはじめる';

  @override
  String get flowPrevious3 => '前へ';

  @override
  String get flowStartExploring => '始める';

  @override
  String get flowNext3 => '次へ';

  @override
  String get flowWelcomeToChiffonMai => 'ChiffonMaiへようこそ';

  @override
  String get flowSongsChartsScoresAndUsefulToolsAll =>
      '楽曲・譜面・成績・便利なツールをひとつに。\nまずは1曲から、ゆっくり使ってみましょう。';

  @override
  String get flowAllSet => '準備完了！';

  @override
  String get flowStartExploringWithASong => 'さっそく楽曲を探してみましょう。';

  @override
  String flowCouldNotRequestPermissionP0(String p0) {
    return '権限をリクエストできませんでした：$p0';
  }

  @override
  String get flowAgreementsAndPermissions => '利用規約とプライバシー';

  @override
  String get flowAgreeToTheDocumentsFirstYouCan =>
      '規約に同意すると続行できます。写真・カメラ・位置情報・通知などの権限は、対応する機能を使う際に必要なタイミングでのみ確認します。';

  @override
  String get flowTheSystemManagesNetworkAccessBackgroundPlayback =>
      '許可した権限はいつでも端末の設定から管理・取り消しできます。';

  @override
  String get flowIHaveReadAndAgreeTo => '読み、同意します：';

  @override
  String get flowUserAgreement => '利用規約';

  @override
  String get flowPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get flowToProvideTheGameServiceWeProcess =>
      'ゲームサービスの提供に必要なプレイ記録・楽曲成績・アカウントおよび端末の識別子などを処理します。マルチプレイでは、オンライン機能の維持に必要な対戦通信データをリアルタイムで送信します。';

  @override
  String get flowUsersUnder18ShouldUseTheApp =>
      '18歳未満の方は保護者の指導のもとで使用してください。14歳未満の方には保護者による個別の同意が必要です。';

  @override
  String get flowGuardianHasGivenSeparateConsent => '保護者が個別に同意済み';

  @override
  String get flowUnder14GuardianMustProvideConsent => '14歳未満：保護者による同意が必要';

  @override
  String flowP0SelectAllowFullAccessInThe(String p0) {
    return '$p0 システムの画面で「フルアクセスを許可」を選択してください。';
  }

  @override
  String get flowAccessIsCurrentlyLimitedChangeToAllow =>
      '現在はアクセスが制限されています。システム設定でフルアクセスを許可してください。';

  @override
  String get flowNotAuthorizedYetPermissionWillBeRequested =>
      'まだ許可されていません。対象機能の利用時に再度リクエストします。';

  @override
  String get flowOpenSettings => '設定を開く';

  @override
  String get flowAllow => '許可';

  @override
  String flowDrawFailedP0(String p0) {
    return '抽選に失敗しました：$p0';
  }

  @override
  String get flowNumberToDraw => '抽選数';

  @override
  String get flowPreparing => '準備中…';

  @override
  String get flowStop => 'ストップ！';

  @override
  String get flowStartDrawing => '抽選開始';

  @override
  String get flowDrawResults => '抽選結果';

  @override
  String flowP0SongsDrawn(String p0) {
    return '今回の抽選：$p0曲';
  }

  @override
  String get flowDrawHistory => '抽選履歴';

  @override
  String get flowNoHistoryYet2 => '履歴がありません';

  @override
  String get flowRecommendationRange => 'おすすめ範囲';

  @override
  String get flowPrioritizeChartsInRange => '範囲内の譜面を優先';

  @override
  String get flowRecalculateByTargetRating => '目標Ratingで再計算';

  @override
  String get flowRecalculateByConstantRange => '定数の範囲で再計算';

  @override
  String get flowCalculatingRecommendations => 'おすすめを計算中…';

  @override
  String get flowSongConstant => '楽曲定数';

  @override
  String get flowSongRating => '単曲Rating';

  @override
  String get flowMultiplier => '係数';

  @override
  String get flowEnterConstantAndAchievementToCalculateSong =>
      '定数と達成率を入力すると自動計算・単曲Rating＝定数×係数×達成率（切り捨て）';

  @override
  String get flowSongRatingConstantMultiplierAchievementRoundedDown =>
      '単曲Rating＝定数×係数×達成率（切り捨て）';

  @override
  String get flowEquivalentConstants => '等価定数の対応表';

  @override
  String flowEquivalentToP0(String p0) {
    return '$p0に相当';
  }

  @override
  String get flowMultiplierTable => '係数の対応表';

  @override
  String get flowUseTheMultiplierWhenAchievementMeetsThe =>
      '達成率が左列以上の場合に対応する係数を使用します。100.5%を超える値は100.5%として計算します。';

  @override
  String get flowAchievement4 => '達成率≥';

  @override
  String get flowChooseWhereToSaveTheSupportQR => '支援用QRコードの保存先を選択';

  @override
  String get flowSupportQRCodeSaved => '支援用QRコードを保存しました';

  @override
  String get flowThePublicDirectoryIsNotWritableSaved2 =>
      '公開フォルダに書き込めないため、アプリの書類フォルダに保存しました。共有やアプリのファイル機能から取得できます。';

  @override
  String get flowChiffonMaiIsAFreeOpenSourceTool =>
      'ChiffonMaiは無料のオープンソースツールです。お役に立てましたら、開発をご支援いただけると嬉しいです！';

  @override
  String get flowWeChatSupportQRCode => 'WeChatの支援用QRコード';

  @override
  String get flowDownloadQRImage => 'QR画像をダウンロード';

  @override
  String get flowOrSupportMeOnAfdian => 'またはAfdianで支援';

  @override
  String get flowOpenAfdian => 'Afdianを開く';

  @override
  String get flowYourSupportKeepsDevelopmentAndMaintenanceGoing =>
      '皆様のご支援が、開発と保守を続ける励みになります。ありがとうございます！❤️';

  @override
  String get flowYouAlreadyGuessedThisSong => 'この楽曲はすでに回答済みです！';

  @override
  String get flowHowToPlay => 'ルール説明';

  @override
  String get flowGreenTheAttributeMatchesTheTargetExactly =>
      '緑：回答の属性が正解と完全に一致しています。';

  @override
  String get flowOrangeTheAttributeIsCloseToThe => 'オレンジ：回答の属性が正解に近い状態です：';

  @override
  String get flowBPMDiffersByNoMoreThan20 => 'BPMの差が±20以内';

  @override
  String get flowMASTEROrReMASTERDifficultyDiffersBy =>
      'MASTERまたはRe:MASTERの難易度差が±0.4以内';

  @override
  String get flowVersionsAreOneGenerationApartEG =>
      'バージョンが1世代違い（例：maimai ← maimai PLUS → maimai GreeN）';

  @override
  String get flowGrayTheAttributeIsFarFromThe => '灰色：回答の属性が正解から離れています。';

  @override
  String get flowArrows => '矢印：';

  @override
  String get flowTargetValueIsHigherThanYourGuess => '↑ 正解の値が回答より高い';

  @override
  String get flowTargetValueIsLowerThanYourGuess => '↓ 正解の値が回答より低い';

  @override
  String get flowDesignInspiration2 => 'デザインの参考：';

  @override
  String get flowCouldNotOpenThisLinkLinkCopied =>
      'リンクを開けませんでした。クリップボードにコピーしました。';

  @override
  String get flowNoSongsMatchTheseFiltersBroadenYour =>
      '条件に合う楽曲がありません。絞り込みを緩めてください。';

  @override
  String get flowGameSettings => 'ゲーム設定';

  @override
  String get flowAppliesFromTheNextGame => '次のゲームから適用';

  @override
  String get flowSettingsSavedTheyApplyFromTheNext => '設定を保存しました。次のゲームから適用します。';

  @override
  String get flowLoading5 => '読み込み中…';

  @override
  String get flowRules => 'ルール';

  @override
  String get flowSettings => '設定';

  @override
  String get flowNewQuestion => '別の問題';

  @override
  String get flowYouGotIt => '正解です！';

  @override
  String get flowThisGameSAnswer => '今回の正解';

  @override
  String get flowSearchTitleAliasIDAndMore => '曲名・別名・番号などで検索';

  @override
  String get flowModeSettings => 'このモードの設定';

  @override
  String get flowDestruction => '破壊度';

  @override
  String get flowBlur => 'ぼかし';

  @override
  String get flowCoverArtIsTurnedIntoAPixel =>
      '設定した破壊度でジャケットをモザイク化します。色の塊や輪郭から曲名を当ててください。0%は元画像で、値が高いほどピクセルが大きくなります。';

  @override
  String get flowTheOriginalCoverAppearsAfterACorrect =>
      '正解・降参・ラウンド終了後に元のジャケットを表示します。';

  @override
  String flowDestructionP0(String p0) {
    return '破壊度$p0%';
  }

  @override
  String get flowARandomSongIsChosenFromYour =>
      'キャッシュ済みの譜面からランダムに1曲選び、音のない譜面の一部を再生します。';

  @override
  String get flowWatchNoteDensityPatternsAndReachTo =>
      'ノーツの密度・配置・手の動きを見て楽曲を当ててください。';

  @override
  String flowYouMayReplayTheExcerptUpTo(String p0) {
    return 'この抜粋は最大$p0回まで再生し直せます。';
  }

  @override
  String get flowTags2 => 'タグ：';

  @override
  String get flowShowsPatternDifficultyAndEvaluationTagsFor =>
      '回答した楽曲のMASTER譜面の配置・難易度・評価タグを表示します。';

  @override
  String get flowATagTurnsGreenWhenItMatches => '正解の属性と一致するタグは緑になります。';

  @override
  String get flowSomeSongsMayNotHaveTags => 'タグが付いていない楽曲もあります。';

  @override
  String get flowNoSongsMatchBroadenTheDifficultyPool =>
      '条件に合う楽曲がありません。難易度候補・定数範囲・絞り込みを緩めてください。';

  @override
  String get flowExcerptLength => '抜粋の長さ';

  @override
  String get flowNoChartsAvailableCacheMaidataInThe =>
      '利用できる譜面がありません。先に譜面ライブラリでmaidataをキャッシュしてください。';

  @override
  String get flowExcerptFinished => '抜粋の再生が終了しました';

  @override
  String get flowLoadingAudio2 => '音源を読み込み中…';

  @override
  String get flowReplayExcerptAudioUnavailable => '抜粋を再生（音源なし）';

  @override
  String get flowReplayExcerptWithAudio => '抜粋を音源付きで再生';

  @override
  String get flowReplayExcerpt => '抜粋を再生し直す';

  @override
  String get flowPlayExcerpt => '抜粋を再生';

  @override
  String flowReplayP0(String p0) {
    return '再生し直す$p0';
  }

  @override
  String get flowTheCoverFlashesBrieflyAtTheStart =>
      '開始時にジャケットが一瞬だけ表示され、その後消えます。表示時間は設定で変更できます。';

  @override
  String get flowRememberTheCoverThenSearchBelowAnd =>
      'ジャケットを覚え、下の検索から楽曲を当ててください。';

  @override
  String get flowFlashDuration => '表示時間';

  @override
  String get flowPlaybackLength => '再生時間';

  @override
  String flowAudioPlaybackFailedP0(String p0) {
    return '音源の再生に失敗しました：$p0';
  }

  @override
  String get flowTheCoverIsSplitIntoTilesAt =>
      'ジャケットを分割し、一定間隔でランダムな部分を公開します。公開済みの部分は残り、少しずつ全体が見えてきます。';

  @override
  String get flowEarlierGuessesImproveYourScoreAverageTime =>
      '早く当てるほど成績（平均時間）が良くなります。画像が見えやすくなるまで待つこともできます。';

  @override
  String get flowTileCount => '分割数';

  @override
  String get flowRevealInterval => '公開間隔';

  @override
  String flowP0RevealedP1P2Tiles(String p0, String p1, String p2) {
    return '$p0%公開済み（$p1 / $p2マス）';
  }

  @override
  String get flowRevealPaused => '公開を一時停止中';

  @override
  String flowNextRevealInP0S(String p0) {
    return '次の公開まで$p0秒';
  }

  @override
  String get flowResumeReveal => '公開を再開';

  @override
  String get flowPauseReveal => '公開を一時停止';

  @override
  String get flowCouldNotReloadSongsCheckYourConnection =>
      '楽曲を再取得できませんでした。接続を確認して再試行してください。';

  @override
  String get flowFetchingSongs => '楽曲を取得中…';

  @override
  String get flowReloadSongs => '楽曲を再取得';

  @override
  String get flowOpenSettings2 => '設定を開く';

  @override
  String get flowSettingsSavedLocally => '設定を端末に保存しました';

  @override
  String get flowChangesSaveAutomaticallyAndApplyToThe =>
      '変更は自動で保存し、次のゲームから適用します。';

  @override
  String get flowSongExcerptsReverseAndSpeedPitch => '楽曲の抜粋・逆再生・速度と音程';

  @override
  String get flowChartExcerpt => '譜面の抜粋';

  @override
  String get flowCoverModes => 'ジャケットのモード';

  @override
  String get flow0ShowsTheOriginalHigherValuesCreate =>
      '0%は元画像で、値が高いほどピクセルが大きくなります。';

  @override
  String get flowRevealLetters => '文字開き';

  @override
  String get flowDefaultSettingsRestored => '初期設定に戻しました';

  @override
  String get flowEnterOneCharacter => '1文字を入力してください！';

  @override
  String get flowEnterASongTitle => '曲名を入力してください！';

  @override
  String get flowCorrect => '正解！';

  @override
  String flowGuessP0(String p0) {
    return '回答 #$p0';
  }

  @override
  String flow1TheGameRandomlySelectsP0Songs(String p0) {
    return '1. maimaiの楽曲からランダムに$p0曲を選びます。';
  }

  @override
  String get flow2SendXWhereXIsOne =>
      '2. 「开字母 X」を送信します。Xには漢字・日本語・数字・記号など1文字を指定します。';

  @override
  String get flow3IfATitleContainsThatCharacter =>
      '3. 曲名にその文字が含まれていると、該当する位置を公開します。';

  @override
  String get flow4IfNoTitleContainsItNo => '4. 含まれていない場合はヒントが出ません。';

  @override
  String get flow5UseTheRevealedCharactersToInfer =>
      '5. 公開された文字から曲名を推測し、「回答 曲名/別名」で回答します。';

  @override
  String get flow6GuessEverySongOrSurrenderTo => '6. 全曲正解するか降参すると終了し、結果を表示します。';

  @override
  String get flowSongsPerGame => '1ゲームの曲数';

  @override
  String get flowNonEnglishCharacterFilterPercentage => '英字以外の文字を隠す割合';

  @override
  String get flowEnterOneCharacter2 => '1文字を入力';

  @override
  String get flowSurrender => '降参';

  @override
  String get flowNewGame => '新しいゲーム';

  @override
  String get flowGuessHistory => '回答履歴';

  @override
  String get flowBlueGateDetails => '青の扉の詳細';

  @override
  String get flowWhiteGateDetails => '白の扉の詳細';

  @override
  String get flowPurpleGateDetails => '紫の扉の詳細';

  @override
  String get flowBlackGateDetails => '黒の扉の詳細';

  @override
  String get flowYellowGateDetails => '黄の扉の詳細';

  @override
  String get flowRedGateDetails => '赤の扉の詳細';

  @override
  String get flowPrismTowerDetails => 'プリズムタワーの詳細';

  @override
  String get flowGlitchGateDetails => '文字化けの扉の詳細';

  @override
  String get flowHopeGateDetails => '希望の扉の詳細';

  @override
  String get flowFinalPhaseDetails => '最終相の詳細';

  @override
  String get flowNoActiveChallengesCheckTheScheduleBelow =>
      '開催中のチャレンジはありません。以下の日程をご確認ください。';

  @override
  String get flowCurrentPhase => '現在のフェーズ';

  @override
  String get flowLIFEPhase1Phase2 => 'LIFE 第1段階／第2段階';

  @override
  String get flowInProgress => '開催中';

  @override
  String flowPhase1P0(String p0) {
    return '第1段階 $p0';
  }

  @override
  String flowPhase2P0(String p0) {
    return '第2段階 $p0';
  }

  @override
  String flowMarkedP0P1(String p0, String p1) {
    return '記録済み$p0 / $p1';
  }

  @override
  String get flowTapASongToToggleCompletion => '楽曲をタップして達成状態を切替';

  @override
  String get flowEnableMarkingThenTapSongsToRecord =>
      '記録モードを有効にして楽曲をタップすると達成状態を記録できます';

  @override
  String get flowMarkingMode => '記録モード';

  @override
  String get flowCouldNotLoadTheGuideTryAgain =>
      '攻略情報を読み込めませんでした。後でもう一度お試しください。';

  @override
  String flowSongIDP02(String p0) {
    return '楽曲ID $p0';
  }

  @override
  String get flowRefreshTheLibraryToShowSongInformation =>
      '楽曲情報を表示するにはライブラリを更新してください';

  @override
  String get flowRefreshGateList => '扉の一覧を更新';

  @override
  String get flowEnterYourLXNSPersonalAPIKey => '落雪の個人APIキーを入力してください';

  @override
  String get flowLXNSAPIKeySaved => '落雪のAPIキーを保存しました';

  @override
  String get flowSavedLocallyItWillBeLinkedTo => '端末に保存しました。同期時にクラウドと自動で連携します';

  @override
  String get flowSetYourLXNSPersonalAPIKeyFirst => '先に落雪の個人APIキーを設定してください';

  @override
  String get flowHowDoIGetIt => '取得方法';

  @override
  String get flowThenScrollToTheBottomToFind =>
      'を開き、最下部までスクロールすると個人APIキーがあります。';

  @override
  String get flowLXNSAPIKeyIsSet => '落雪のAPIキーは設定済みです';

  @override
  String flowClosesAutomaticallyInP0S(String p0) {
    return '$p0秒後に自動で閉じます';
  }

  @override
  String flowP0GotItP1Points(String p0, String p1) {
    return '🎉 $p0さんが正解！＋$p1点';
  }

  @override
  String get flowNoConfirmationReceivedCheckYourConnectionAnd =>
      '確認応答がありません。接続を確認して再試行してください。';

  @override
  String get flowTimingStartsWhenTheRoundBeginsNot =>
      '計測は前の曲の正解時ではなく、ラウンド開始時からです。そのため、後の曲ほど記録時間が長くなります。';

  @override
  String get flowConfirmLeaving => '退出の確認';

  @override
  String get flowLeaveThisRoom => 'このルームから退出しますか？';

  @override
  String get flowLeave => '退出';

  @override
  String get flowNoConfirmationOfLeavingReceivedPleaseRetry =>
      '退出の確認応答がありません。再試行してください。';

  @override
  String flowCouldNotLeaveRoomP0(String p0) {
    return 'ルームから退出できませんでした：$p0';
  }

  @override
  String get flowRestoringGame => '対戦を復元中…';

  @override
  String get flowWaitingForTheGameToStart => 'ゲームの開始を待っています…';

  @override
  String get flowGameOver => 'ゲーム終了！';

  @override
  String get flowPlayAgain => 'もう一度';

  @override
  String get flowRoundOver => 'ラウンド終了！';

  @override
  String get flowNextRound2 => '次のラウンド';

  @override
  String get flowYouSurrenderedWaitingForOtherPlayers =>
      '降参しました。他のプレイヤーを待っています…';

  @override
  String flowTimeRemainingP0S(String p0) {
    return '⏱️ 残り時間：$p0秒';
  }

  @override
  String get flowWaitingForServerConfirmation => 'サーバーの確認を待っています…';

  @override
  String get flowTimeIsUpWaitingForRoundResults => '時間切れです。ラウンドの集計を待っています…';

  @override
  String get flowSearchSongIDBPMChartDesignerAnd => '曲名・ID・BPM・譜面制作者などで検索';

  @override
  String get flowTimeLeft => '残り時間';

  @override
  String get flowGuessesLeft => '残り回数';

  @override
  String flowP0Points(String p0) {
    return '$p0点';
  }

  @override
  String flowThisSongHasP0Aliases(String p0) {
    return 'この楽曲には$p0個の別名があります';
  }

  @override
  String get flowNoAliasesAvailableGuessFromTheSong =>
      '別名データがありません。楽曲情報から推測してください。';

  @override
  String get flowThisRoundHasEnded => 'このラウンドは終了しました';

  @override
  String flowP0P1SongsRemaining(String p0, String p1) {
    return '残り$p0 / $p1曲';
  }

  @override
  String get flowRevealed => '公開済み：';

  @override
  String get flowCharacters => '文字';

  @override
  String get flowPreparingCoverClue => 'ジャケットのヒントを準備中…';

  @override
  String get flowWaitingForPlayersToLoadTheCover => 'プレイヤーのジャケット読み込みを待っています…';

  @override
  String get flowFlashingRememberIt => '表示中…覚えてください！';

  @override
  String get flowTheCoverIsHiddenGuessFromMemory =>
      'ジャケットが消えました。記憶を頼りに回答してください。';

  @override
  String flowP0P1TilesRevealedP2(String p0, String p1, String p2) {
    return '$p0 / $p1マス公開済み$p2';
  }

  @override
  String get flowPaused2 => '（一時停止中）';

  @override
  String get flowPreparingChartExcerpt => '譜面の抜粋を準備中…';

  @override
  String get flowNoReplaysLeft => '再生し直せる回数が残っていません';

  @override
  String get flowGuessTheSongFromThisCoverFragment => 'ジャケットの一部から曲名を当ててください';

  @override
  String get flowOriginalCover => '元のジャケット';

  @override
  String flowBlurP0(String p0) {
    return 'ぼかし：$p0%';
  }

  @override
  String get flowSongExcerpt => '楽曲の抜粋';

  @override
  String get flowTheGameHasEnded => 'ゲームは終了しました';

  @override
  String get flowReplay => '再生し直す';

  @override
  String get flowPlaySongExcerpt => '楽曲の抜粋を再生';

  @override
  String get flowMultiplayerRoom => 'マルチプレイルーム';

  @override
  String flowP0RoundP1P2(String p0, String p1, String p2) {
    return '$p0・第$p1/$p2ラウンド';
  }

  @override
  String get flowReconnect => '再接続';

  @override
  String flowCouldNotCreateRoomP0(String p0) {
    return 'ルームを作成できませんでした：$p0';
  }

  @override
  String flowCouldNotJoinRoomP0(String p0) {
    return 'ルームに参加できませんでした：$p0';
  }

  @override
  String flowYouAreStillInRoomP0(String p0) {
    return 'ルーム$p0に参加中です';
  }

  @override
  String flowP0P1PlayersTapToReturn(String p0, String p1) {
    return '$p0・$p1人・タップして戻る';
  }

  @override
  String get flowCreateRoom => 'ルームを作成';

  @override
  String get flowChooseAModeAndRulesThenInvite => 'モードとルールを選び、フレンドを招待';

  @override
  String get flowJoinRoom => 'ルームに参加';

  @override
  String get flowEnterARoomCodeSharedByA => 'フレンドが共有したルームコードを入力';

  @override
  String get flowCouldNotCreateRoom => 'ルームを作成できませんでした';

  @override
  String flowCouldNotCreateRoomP02(String p0) {
    return 'ルームを作成できませんでした：$p0';
  }

  @override
  String get flow0ShowsTheOriginalHigherValuesCreate2 =>
      '0%は元画像で、値が高いほどピクセルが大きくなります。ルーム内の全員に同じ破壊度を適用します。';

  @override
  String get flowSpeedPitchMultiplier => '速度・音程の倍率';

  @override
  String get flowRestoreDefaults => '初期設定に戻す';

  @override
  String get flowGameMode => 'ゲームモード';

  @override
  String get flowMaximumPlayers => '最大人数';

  @override
  String flowP0Settings(String p0) {
    return '$p0の設定';
  }

  @override
  String get flowEnterRoomCode => 'ルームコードを入力';

  @override
  String get flowEnterA6DigitCodeOrThe => '6桁のコード、または完全なルームIDを入力';

  @override
  String get flowPasteRoomCode => 'ルームコードを貼り付け';

  @override
  String get flowHowDoIGetARoomCode => 'ルームコードの取得方法';

  @override
  String get flowUpdateDownloadedInstallWhenConvenient =>
      '更新をダウンロードしました。都合のよい時にインストールできます。';

  @override
  String get flowViewInstallation => 'インストールを確認';

  @override
  String get flowView => '表示';

  @override
  String get flowPreparingTheUpdateInTheBackgroundYou =>
      'バックグラウンドで更新を準備中です。引き続きアプリを使えます。';

  @override
  String flowExportingP0InTheBackgroundYouCan(String p0) {
    return 'バックグラウンドで$p0を書き出し中です。他の操作を続けられます。';
  }

  @override
  String flowCouldNotExportP0PleaseRetry(String p0) {
    return '$p0を書き出せませんでした。再試行してください。';
  }

  @override
  String flowCouldNotExportP0CheckStoragePermission(String p0) {
    return '$p0を書き出せませんでした。ストレージ権限を確認して再試行してください。';
  }

  @override
  String flowP0Exported(String p0) {
    return '$p0を書き出しました';
  }

  @override
  String flowCouldNotExportP0P1(String p0, String p1) {
    return '$p0を書き出せませんでした：$p1';
  }

  @override
  String get flowCouldNotLoadAppearanceReopenThisPage =>
      '装飾を読み込めませんでした。このページを開き直してください。';

  @override
  String get flowChiffonMaiClosedUnexpectedlyLastTime =>
      '前回ChiffonMaiが予期せず終了しました';

  @override
  String flowReasonP0AutomaticLogExportFailedExport(String p0) {
    return '原因：$p0。\nログの自動書き出しに失敗しました。「マイページ→ログを書き出す」から手動で書き出せます。';
  }

  @override
  String get flowChiffonChuAnAllInOneCHUNITHMTool =>
      'CHUNITHM向けの総合ツール、ChiffonChu';

  @override
  String get flowWebMiniGamesFromTheAWMCCommunity =>
      'AWMCコミュニティが制作する、更新中のブラウザミニゲーム！';

  @override
  String get flowAnInnovativeRhythmGameInspiredByRailways =>
      '鉄道の要素を取り入れた新しいリズムゲーム';

  @override
  String get flowAnOfflineMaimaiLibraryWithQuickCover =>
      'ジャケットからすばやく検索できるオフラインmaimaiライブラリ';

  @override
  String flowRefusedRequestToANonGatewayAddress(String p0) {
    return 'ゲートウェイ以外へのリクエストを拒否しました：$p0';
  }

  @override
  String flowUnsupportedMethodP0(String p0) {
    return '未対応のメソッド：$p0';
  }

  @override
  String flowRequestTimedOutP0S(String p0) {
    return 'リクエストがタイムアウトしました（$p0秒）';
  }

  @override
  String flowCouldNotScheduleWriteP0(String p0) {
    return '書き込みを予約できませんでした：$p0';
  }

  @override
  String flowMusicListMustContain14EntriesCurrently(String p0) {
    return 'musicListの件数は1～4件にしてください（現在$p0件）';
  }

  @override
  String get flowOnlyChargeId235IsSupported =>
      'chargeIdは2・3・5のみ対応しています（2倍・3倍・5倍チケット）';

  @override
  String flowOrderP0(String p0) {
    return '並び順：$p0';
  }

  @override
  String flowSourceP0ExportedP1GeneratedByChiffonMai(
      String p0, String p1, String p2) {
    return '取得元：$p0\n書き出し日時：$p1\nGenerated by ChiffonMai\n交流グループ：$p2';
  }

  @override
  String get flowCouldNotCreateRoomEnvironmentIDIs => 'ルームを作成できません：環境IDが未設定です';

  @override
  String get flowCouldNotCreateRoomNotSignedIn => 'ルームを作成できません：ログインしていません';

  @override
  String flowCouldNotJoinRoomP02(String p0) {
    return 'ルームに参加できませんでした：$p0';
  }

  @override
  String flowCouldNotRejoinRoomP0(String p0) {
    return 'ルームに再参加できませんでした：$p0';
  }

  @override
  String flowCouldNotChangeReadyStatusP0(String p0) {
    return '準備状態を変更できませんでした：$p0';
  }

  @override
  String flowCouldNotChangeSurrenderStatusP0(String p0) {
    return '降参状態を変更できませんでした：$p0';
  }

  @override
  String flowCouldNotStartGameP0(String p0) {
    return 'ゲームを開始できませんでした：$p0';
  }

  @override
  String flowCouldNotStartNextRoundP0(String p0) {
    return '次のラウンドを開始できませんでした：$p0';
  }

  @override
  String flowCouldNotSubmitGuessP0(String p0) {
    return '回答を送信できませんでした：$p0';
  }

  @override
  String flowCouldNotRevealLetterP0(String p0) {
    return '文字を開けませんでした：$p0';
  }

  @override
  String flowCouldNotSurrenderP0(String p0) {
    return '降参できませんでした：$p0';
  }

  @override
  String flowCouldNotUploadSongsP0(String p0) {
    return '楽曲を送信できませんでした：$p0';
  }

  @override
  String flowCouldNotGetSongCountP0(String p0) {
    return '楽曲数を取得できませんでした：$p0';
  }

  @override
  String flowCouldNotParseMessageP0(String p0) {
    return 'メッセージを解析できませんでした：$p0';
  }

  @override
  String get flowYellow => '黄';

  @override
  String get flowCurrentSaveLocation => '現在の保存先';

  @override
  String get flowUseTheDefaultPublicDirectoryOrChoose =>
      '標準の公開フォルダを使うか、別のフォルダを選択できます。';

  @override
  String flowCouldNotChooseSaveFolderP0(String p0) {
    return '保存先を選択できませんでした：$p0';
  }

  @override
  String get flowChooseAnotherFolder => '別のフォルダを選択';

  @override
  String get flowUseDefaultPath => '標準のパスを使用';

  @override
  String get flowThisFolderIsNotWritableChooseAnother =>
      'このフォルダに書き込めません。別のフォルダを選択してください。';

  @override
  String get flowCannotImport => '読み込めません';

  @override
  String flowImportCompleteP0(String p0) {
    return '読み込み完了：$p0';
  }

  @override
  String flowP0FoldersP1Charts(String p0, String p1) {
    return 'フォルダ$p0個、譜面$p1個';
  }

  @override
  String flowP0P1Charts2(String p0, String p1) {
    return '・$p0（$p1譜面）';
  }

  @override
  String flowP0MoreFolders(String p0) {
    return '・ほか$p0フォルダ…';
  }

  @override
  String get flowMergeWithExistingFolders => '既存のフォルダに統合';

  @override
  String get flowFoldersWithTheSameNameAreMerged =>
      '同名のフォルダを統合し、重複する譜面はスキップします。';

  @override
  String get flowReplaceExistingFavorites => 'お気に入りを置き換え';

  @override
  String get flowClearAllCurrentFoldersThenImportThe =>
      '現在の全フォルダを消去してから、ファイルを読み込みます。';

  @override
  String get flowImport => '読み込む';

  @override
  String flowP0Loading(String p0) {
    return '$p0、読み込み中';
  }

  @override
  String get flowUnavailable => '利用できません';

  @override
  String get flowIncrease => '、増加';

  @override
  String get flowDecrease => '、減少';

  @override
  String flowP0P1P2BeijingTime(String p0, String p1, String p2) {
    return '$p0-$p1-$p2・北京時間';
  }

  @override
  String get flowDoNotShowThisAnnouncementAgain => 'このお知らせを今後表示しない';

  @override
  String get flowCouldNotLoadImageTapToRetry => '画像を読み込めません。タップして再試行。';

  @override
  String get flowEnlargeAnnouncementImage => 'お知らせの画像を拡大';

  @override
  String flowDecreaseP0ByOne(String p0) {
    return '$p0を1減らす';
  }

  @override
  String flowIncreaseP0ByOne(String p0) {
    return '$p0を1増やす';
  }

  @override
  String get flowInstallUpdate => '更新をインストール';

  @override
  String get flowDownloadUpdateInBackground => '更新をバックグラウンドでダウンロード';

  @override
  String get flowNoDownloadTask => 'ダウンロード中のタスクはありません';

  @override
  String get flowKeepUsingTheApp => 'アプリを使い続ける';

  @override
  String get flowCancelInstallationTask => 'インストールの予約を取り消す';

  @override
  String get flowCancelDownload => 'ダウンロードをキャンセル';

  @override
  String get flowDownloadAgain => '再ダウンロード';

  @override
  String get flowAllowInstallation => 'インストールを許可';

  @override
  String get flowInstallNow => '今すぐインストール';

  @override
  String get flowCalculatingCacheSize => 'キャッシュ容量を集計中…';

  @override
  String flowTotalUsageP0(String p0) {
    return '合計使用量$p0';
  }

  @override
  String get flowAudioCache => '音源キャッシュ';

  @override
  String get flowCalculating3 => '集計中…';

  @override
  String flowP0FilesTotalP1(String p0, String p1) {
    return '$p0ファイル\n合計$p1';
  }

  @override
  String get flowPVCache => 'PVキャッシュ';

  @override
  String get flowMaidataCache => 'maidataキャッシュ';

  @override
  String get flowReloadBaseMaidata => '基本maidataを再取得';

  @override
  String flowCleaningP0(String p0) {
    return '削除中…$p0%';
  }

  @override
  String get flowCleaning => '削除中…';

  @override
  String get flowClear2 => '削除';

  @override
  String flowNoteSpeedP0P1(String p0, String p1) {
    return 'ノーツ速度$p0・$p1';
  }

  @override
  String get flowNoteSpeed => 'ノーツ速度';

  @override
  String get flowMirror => 'ミラー';

  @override
  String get flowRandomDifficultyPool => '難易度の抽選候補';

  @override
  String flowP0ConstantP12(String p0, String p1) {
    return '$p0 定数$p1';
  }

  @override
  String get flowUTAGE2 => '宴会場';

  @override
  String get flowResetTodaySStatistics => '今日の統計をリセットしますか？';

  @override
  String get flowClearTodaySCorrectIncorrectGuessesTimes =>
      'このモードの今日の正解・不正解・時間・連続正解の記録を消去します。';

  @override
  String flowP0SRemaining(String p0) {
    return '残り$p0秒';
  }

  @override
  String get flowResetTodaySStatistics2 => '今日の統計をリセット';

  @override
  String get flowResetStatistics => '統計をリセット';

  @override
  String get flowThisGameHasEnded => 'このゲームは終了しました';

  @override
  String flowAnswerP0(String p0) {
    return '正解：$p0';
  }

  @override
  String get flowOriginalAudioExcerpt => '元の音源の抜粋';

  @override
  String get flowPreparingOriginalAudio => '元の音源を準備中…';

  @override
  String get flowTheSameExcerptPlayedForwardAtOriginal =>
      'このラウンドの同じ抜粋を、元の速度で順方向に再生';

  @override
  String get flowSelectAll2 => 'すべて選択';

  @override
  String get flowCurrentAll => '現在：すべて';

  @override
  String flowP0SelectedNoneMeansAll(String p0) {
    return '$p0件選択中、未選択ですべて対象';
  }

  @override
  String get flowMASTERTags => 'MASTERのタグ';

  @override
  String flowGuessHistoryP0(String p0) {
    return '回答履歴（$p0）';
  }

  @override
  String get flowOldestFirst => '古い順';

  @override
  String get flowNewestFirst => '新しい順';

  @override
  String get flowCouldNotOpenTheGuideSourceLink =>
      '攻略情報の出典を開けませんでした。リンクをコピーしました。';

  @override
  String get flowDataSourceAWMCKALEIDXSCOPE => 'データ提供：AWMC KALEIDXSCOPE';

  @override
  String get flowRoom => 'ルーム';

  @override
  String flowP0PlayersP1(String p0, String p1) {
    return '・$p0人・$p1';
  }

  @override
  String get flowCopyRoomCode => 'ルームコードをコピー';

  @override
  String get flowRoomCodeCopied => 'ルームコードをコピーしました';

  @override
  String get flowInviteFriendsToGuessSongsTogether => 'フレンドを招待して一緒に曲当て';

  @override
  String get flowRoomCode => 'ルームコード';

  @override
  String get flowRoomCodeCopiedSendItToA => 'ルームコードをコピーしました。フレンドに送ると参加できます。';

  @override
  String get flowPlayerSlots => 'プレイヤー枠';

  @override
  String flowP0P1PlayersP2(String p0, String p1, String p2) {
    return '$p0 / $p1人$p2';
  }

  @override
  String flowP0Ready(String p0) {
    return '・$p0人準備完了';
  }

  @override
  String get flowWaitingForPlayers => '参加を待っています';

  @override
  String get flowMe2 => '・自分';

  @override
  String get flowNotReady => '準備解除';

  @override
  String get flowReady => '準備完了';

  @override
  String get flowStartGame => 'ゲーム開始';

  @override
  String get flowDecreaseCount2 => '数を減らす';

  @override
  String get flowIncreaseCount2 => '数を増やす';

  @override
  String get flowConnectionRestored => '接続が復旧しました';

  @override
  String get flowOfflineShowingCachedData => 'オフライン・キャッシュデータを表示中';

  @override
  String flowDrawingP0SongsTapStopToReveal(String p0) {
    return '$p0曲を抽選中・「ストップ！」で結果を表示';
  }

  @override
  String flowCardP0WaitingToReveal(String p0) {
    return '$p0枚目、結果の表示待ち';
  }

  @override
  String get flowCyclingCoverArt => 'ジャケットを切り替え中…';

  @override
  String flowSongP0WaitingForYouToStop(String p0) {
    return '$p0曲目・ストップ待ち';
  }

  @override
  String get flowChiffonMaiIsAnAllInOneMobile =>
      'ChiffonMaiはmaimai DXのプレイヤー向け総合モバイルツールです。楽曲検索・成績集計・Rating計算・楽曲のおすすめなどをまとめ、プレイをサポートします。';

  @override
  String get flowProvidedTheBackgroundArtworkAndTheLovely =>
      '背景画像と、とても可愛い戚風のキツネを提供';

  @override
  String get flowContributedValuableIdeasForPersonalizedChartRecommendations =>
      '条件別譜面おすすめ機能の設計に貴重なアイデアを提供';

  @override
  String get flowContributedValuableFeedbackOnPageDesign => 'ページデザインに貴重な意見を提供';

  @override
  String get flowProvidedPersonalPlayDataForDevelopmentAnd =>
      '開発・テスト用の個人プレイデータを提供';

  @override
  String get flowProposedChiffonMaiAndHelpedSparkTheProject =>
      'ChiffonMaiの開発を提案し、プロジェクト誕生のきっかけを提供';

  @override
  String get flowContributedManySuggestionsOnInterfaceDetailsAnd =>
      '画面の細部や操作体験に多くの貴重な提案を提供';

  @override
  String get flowProvidedTechnicalAndFinancialSupportThatGreatly =>
      '開発に技術・資金の支援を提供し、プロジェクトの進行に大きく貢献';

  @override
  String get flowEveryoneInTheChiffonMaiCommunityGroup => 'ChiffonMai交流グループの皆様';

  @override
  String get flowContributedManySuggestionsAndFeedbackDuringDevelopment =>
      '開発に多くの貴重な提案とフィードバックを提供';

  @override
  String get flowDivingFish => '水魚';

  @override
  String get flowProvidesSongAndPlayerScoreDatabases => '楽曲・プレイヤー成績データベースを提供';

  @override
  String get flowProvidesChartTagAndAliasDatabases => '譜面タグ・別名データベースを提供';

  @override
  String get flowProvidesAnAliasDatabase => '別名データベースを提供';

  @override
  String get flowLXNS => '落雪カフェ';

  @override
  String get flowProvidesCollectiblesAudioSongAndPlayerScore =>
      'コレクション・音源・楽曲・プレイヤー成績データを提供';

  @override
  String get flowProvidesChartConversionSupport => '譜面変換をサポート';

  @override
  String get flowProvidesMaimaiServerStatus => 'maimaiのサーバー状態を提供';

  @override
  String get flowProvidesDivingFishLXNSSyncAndFinancial =>
      '水魚・落雪への同期機能と開発資金を支援';

  @override
  String get flowProvidesScoreSyncToDivingFishAnd => '水魚・落雪への成績同期をサポート';

  @override
  String get flowProvidesScoreSyncToLXNS => '落雪への成績同期をサポート';

  @override
  String get flowProvidesASongDatabase => '楽曲データベースを提供';

  @override
  String get flowProvidesWorldwideArcadeData => '世界のゲーセン情報を提供';

  @override
  String get flowProvidesHighResolutionVersionArtwork => '高解像度のバージョン画像を提供';

  @override
  String get flowThankYouForYourDonations => 'ご寄付によるご支援に感謝します';

  @override
  String get flowMaintainer => '管理者';

  @override
  String get flowTheDeveloperBehindChiffonMai => 'ChiffonMaiを開発しています。';

  @override
  String get flowSpecialThanks => '謝辞';

  @override
  String get flowThanksToEveryoneWhoHelpedInNo => 'ご協力いただいた皆様に感謝します。順不同です。';

  @override
  String get flowBilibili => 'Bilibili';

  @override
  String get flowEmail => 'メール';

  @override
  String get flowSignInFailedTryAgainLater => 'ログインできませんでした。後でもう一度お試しください。';

  @override
  String get flowEnterTargetAchievement => '目標達成率を入力してください';

  @override
  String get flowInvalidAchievementEnterANumberSuchAs =>
      '達成率の形式が正しくありません。100.5000のような数値を入力してください。';

  @override
  String get flowEnterAchievementBetween0And101 => '達成率は0～101で入力してください';

  @override
  String get flow50PointLoss2 => '50落ち';

  @override
  String get flow100PointLoss2 => '100落ち';

  @override
  String get flowBase100Bonus100 => '基礎100%・ボーナス100%';

  @override
  String get flowPERFECT50PointLoss => 'PERFECT・50落ち';

  @override
  String get flowBase100Bonus75 => '基礎100%・ボーナス75%';

  @override
  String get flowPERFECT100PointLoss => 'PERFECT・100落ち';

  @override
  String get flowBase100Bonus50 => '基礎100%・ボーナス50%';

  @override
  String get flowBase80Bonus40 => '基礎80%・ボーナス40%';

  @override
  String get flowBase60Bonus40 => '基礎60%・ボーナス40%';

  @override
  String get flowBase50Bonus40 => '基礎50%・ボーナス40%';

  @override
  String get flowBase40Bonus30 => '基礎40%・ボーナス30%';

  @override
  String get flowBase0Bonus0 => '基礎0%・ボーナス0%';

  @override
  String get flowNoLoss => '損失なし';

  @override
  String get flowStayHome => '休む';

  @override
  String get flowScoreTargetsBREAKDistribution => '目標得点・BREAK分布';

  @override
  String get flowRatingTargets => '目標Rating';

  @override
  String get flowCalculationMode => '計算モード';

  @override
  String get flowByAchievement => '達成率から';

  @override
  String get flowByRating => 'Ratingから';

  @override
  String get flowResult2 => '計算結果';

  @override
  String get flowTargetRating2 => '目標Rating';

  @override
  String get flowEG143 => '例：14.3';

  @override
  String get flowEG1005667 => '例：100.5667';

  @override
  String get flowEG321 => '例：321';

  @override
  String flowAchievementP02(String p0) {
    return '達成率$p0';
  }

  @override
  String get flowNoteDistributionEditable => 'ノーツ分布（編集可）';

  @override
  String get flowScoreLossDetails => '得点・失点の内訳';

  @override
  String flowP0P1P2WeekdayP3(String p0, String p1, String p2, String p3) {
    return '$p0年$p1月$p2日 $p3曜日';
  }

  @override
  String get flowExporting3 => '書き出し中…';

  @override
  String get flowExportBackupFile => 'バックアップファイルを書き出す';

  @override
  String get flowRestoringData => 'データを復元中…';

  @override
  String get flowImporting => '読み込み中…';

  @override
  String get flowChooseBackupFile => 'バックアップファイルを選択';

  @override
  String get flowImportClearsAllCurrentLocalDataBefore =>
      '⚠ 読み込み前に現在のローカルデータをすべて消去してから復元します。\nバックアップにない項目やキャッシュも削除します。\n復元中はこのページを離れないでください。';

  @override
  String get flowBackupFile => 'バックアップファイル';

  @override
  String get flowFindTheFileInDownloadsChiffonMaiIn =>
      'ファイル管理アプリの「ダウンロード/ChiffonMai/备份」フォルダに保存しています。';

  @override
  String get flowThePublicDirectoryIsNotWritableSaved3 =>
      '公開フォルダに書き込めないため、アプリの書類フォルダに保存しました。';

  @override
  String get flowRename => '名前を変更';

  @override
  String get flowConstantHighLow => '定数（高い順）';

  @override
  String get flowConstantLowHigh => '定数（低い順）';

  @override
  String get flowAddedNewOld => '追加日時（新しい順）';

  @override
  String get flowAddedOldNew => '追加日時（古い順）';

  @override
  String get flowSongTitleAZ => '曲名（A–Z）';

  @override
  String get flowSignOut2 => 'ログアウト';

  @override
  String get flowGetAnImportTokenForScoreSync => '成績同期用のImportTokenを取得';

  @override
  String get flowOnlineLinksAreUnavailableShowingLocallyCached =>
      'オンラインのリンク一覧を取得できません。ローカルキャッシュを表示しています。';

  @override
  String flowCouldNotGenerateRecommendationsP0(String p0) {
    return 'おすすめを生成できませんでした：$p0';
  }

  @override
  String get flowMixed => '混合';

  @override
  String flowSourceRatingP0DiffersFromTheLocally(String p0) {
    return '取得元のRating $p0と端末での再計算結果が異なるため、再計算結果を使用します。';
  }

  @override
  String flowP0ScoresAreMissingFromTheSong(String p0) {
    return '$p0件の成績が楽曲データにないため旧曲として扱います。ライブラリ更新で精度が向上します。';
  }

  @override
  String flowP0P12(String p0, String p1) {
    return '$p0月$p1日';
  }

  @override
  String flowP0Arcades(String p0) {
    return '$p0店舗';
  }

  @override
  String flowP0ArcadesTotal(String p0) {
    return '計$p0店舗';
  }

  @override
  String get flowDivingFishSignInFailedTryAgain =>
      '水魚にログインできませんでした。後でもう一度お試しください。';

  @override
  String get flowUserAgreement2 => '利用規約';

  @override
  String get flowPrivacyPolicy2 => 'プライバシーポリシー';

  @override
  String flowLocalQuotesP0(String p0) {
    return 'ローカル $p0件';
  }

  @override
  String flowCloudQuotesP0(String p0) {
    return 'クラウド $p0件';
  }

  @override
  String get flowQuoteCannotBeEmpty => 'メッセージを入力してください';

  @override
  String get flowServerStatusIsTemporarilyUnavailable =>
      '外部の監視データを取得できないため、筐体の状態は不明です。';

  @override
  String get flowCouldNotLoadServerStatus => 'サーバー状態を読み込めませんでした';

  @override
  String get flowHealthy => '正常';

  @override
  String get flowUnhealthy => '異常';

  @override
  String get flowLatency => '遅延 --';

  @override
  String flowLatencyP0Ms(String p0) {
    return '遅延$p0 ms';
  }

  @override
  String flowHealthyP0(String p0) {
    return '正常$p0';
  }

  @override
  String flowIssuesP0(String p0) {
    return '異常$p0';
  }

  @override
  String get flowNoSongsAddedYetUseAddTo =>
      '楽曲がまだありません。\n楽曲詳細や音楽プレイヤーで「次に遊びたい曲に追加」を押してください。';

  @override
  String get flowProfileFavoriteFeaturesSyncAndServerStatus =>
      'プロフィール・よく使う機能・同期・サーバー状態';

  @override
  String get flowFindSongsInspectChartsAndBrowseCollectibles =>
      '楽曲・譜面・コレクションを探す';

  @override
  String get flowBest50RatingToolsAndLeaderboards => 'Best50・Rating向上ツール・ランキング';

  @override
  String get flowFindArcadesPlayGuessingGamesAndListen => 'ゲーセン探し・曲当て・音楽再生';

  @override
  String get flowAccountsDataRefreshAndSettings => 'アカウント・データ更新・各種設定';

  @override
  String get flowOpenFromMeOrTapYourRating => '「マイページ」、またはホームのRatingをタップ';

  @override
  String get flowSyncScores => '成績を同期';

  @override
  String get flowDivingFishLXNSAndAWMCNETLink =>
      '水魚・落雪・AWMC NETに対応。先にアカウント連携が必要';

  @override
  String get flowRunsThroughoutTheDayWhenEnabledCheck =>
      '有効にすると毎日時間を分けて処理し、ホームで結果を確認可能';

  @override
  String get flowTheme => 'テーマ';

  @override
  String get flowLightDarkBlackOrSystemThemePlus => 'ライト・ダーク・黒・システム連動とテーマ色の変更';

  @override
  String get flowCustomBackgroundImagesDecorationsAndOverlays =>
      '背景画像・装飾画像・オーバーレイの変更';

  @override
  String get flowNavigation => 'ナビゲーション';

  @override
  String get flowThreeNavigationStylesWithOptionalAnimationAnd =>
      '3種類のナビゲーション。アニメーションやスワイプ切替も設定可能';

  @override
  String get flowConfetti => '紙吹雪';

  @override
  String get flowCelebrateASuccessfulRefreshOrSyncWith => 'データ更新や同期の成功時に紙吹雪を表示';

  @override
  String get flowEverythingIsReadyRememberToRefreshData =>
      '準備ができましたね。最初にデータを更新してくださいね。';

  @override
  String get flowChecking => '確認中';

  @override
  String get flowAllowed => '許可済み';

  @override
  String get flowLimitedAccess => '制限付きアクセス';

  @override
  String get flowOpenSettings3 => '設定を開いてください';

  @override
  String get flowNotAllowed => '未許可';

  @override
  String get flowIHaveReadAndAgreeToThe => '利用規約とプライバシーポリシーを読み、同意します';

  @override
  String get flowChooseYourFiltersThenDrawSomeSongs => '条件を選んで楽曲を抽選しましょう';

  @override
  String get flowEnterAnIntegerFrom2To100 => '2～100の整数を入力してください';

  @override
  String get flowDrawCountMustBeBetween2And => '抽選数は2～100で指定してください';

  @override
  String get flowNoMatchingSongsAdjustTheFilters =>
      '条件に合う楽曲がありません。絞り込みを変更してください。';

  @override
  String get flowSongs3 => '曲';

  @override
  String get flowAllVersions => 'すべてのバージョン';

  @override
  String flowP0VersionsSelected(String p0) {
    return '$p0バージョン選択中';
  }

  @override
  String get flowTypeFilter => 'タイプで絞り込み';

  @override
  String get flowAllTypes => 'すべてのタイプ';

  @override
  String flowP0TypesSelected(String p0) {
    return '$p0タイプ選択中';
  }

  @override
  String get flowConstantRange => '定数の範囲';

  @override
  String get flowAdvancedMASTER => 'MASTER上級';

  @override
  String get flowExpertMASTER => 'MASTER超上級';

  @override
  String flowCouldNotFetchRecommendationsP0(String p0) {
    return 'おすすめを取得できませんでした：$p0';
  }

  @override
  String get flowConstantRange2 => '定数の範囲';

  @override
  String get flowSimilarity => '類似度';

  @override
  String flowCurrentP0TargetP1(String p0, String p1) {
    return '現在$p0% → 目標$p1%';
  }

  @override
  String flowEnterAValidP0(String p0) {
    return '有効な$p0を入力してください';
  }

  @override
  String flowP0MustBeBetweenP1AndP2(String p0, String p1, String p2) {
    return '$p0は$p1～$p2で入力してください';
  }

  @override
  String flowP1ForP0(String p0, String p1) {
    return '$p0の$p1';
  }

  @override
  String get flowMultiPlatformSync => '複数サービスへの同期';

  @override
  String get flowAdvancedDataRefresh => '高度なデータ更新';

  @override
  String get flowReadPlayCounts => 'プレイ回数の取得';

  @override
  String get flowSignOut3 => 'ログアウト';

  @override
  String get flowHomeDataRefresh => 'ホームのデータ更新';

  @override
  String get flowWebsiteLink => '公式サイトのリンク';

  @override
  String get flowFeedbackLink => 'フィードバックのリンク';

  @override
  String get flowGroupNumber => 'グループ番号';

  @override
  String get flowSurveyLink => 'アンケートのリンク';

  @override
  String get flowGatewayCheckBeforeReadingPlayCounts => 'プレイ回数取得前のゲートウェイ接続確認';

  @override
  String get flowReadPlayCountsSeparately => 'プレイ回数のみ取得';

  @override
  String get flowPushToDivingFishThroughTheAWMC => 'AWMCゲートウェイ経由で水魚に送信';

  @override
  String get flowPushToLXNSThroughTheAWMCGateway => 'AWMCゲートウェイ経由で落雪に送信';

  @override
  String get flowCouldNotLoadTheMosaicCoverTry =>
      'モザイク画像を読み込めませんでした。別の問題をお試しください。';

  @override
  String get flow0ShowsTheOriginalHigherValuesCreate3 =>
      '0%は元画像で、値が高いほどピクセルが大きくなります。';

  @override
  String get flowNoCachedChartsCacheMaidataInThe =>
      '譜面キャッシュがありません。先に譜面ライブラリでmaidataをキャッシュしてください。';

  @override
  String get flowNoCachedSongsMatchTheDifficultyPool =>
      '難易度候補・定数範囲に一致するキャッシュ済み譜面がありません。';

  @override
  String get flowCouldNotReadThisSongSChart => 'この楽曲の譜面データを読み込めませんでした';

  @override
  String get flowThisSongHasNoChartsInThe => 'この楽曲に抽選対象の難易度の譜面がありません';

  @override
  String get flowTheChartIsTooShortToExtract => '譜面が短すぎるため抜粋できません';

  @override
  String get flowCouldNotParseChart => '譜面を解析できませんでした';

  @override
  String flowP0ReplaysLeft(String p0) {
    return '（あと$p0回再生可能）';
  }

  @override
  String get flowNoReplaysLeft2 => '（再生回数を使い切りました）';

  @override
  String get flowFiltersUseEachSelectedDifficultySOwn =>
      '選択した各難易度の定数で絞り込みます。EXPERTのみならEXPERTの定数、EXPERT＋MASTERならどちらかが範囲内であれば対象です。';

  @override
  String get flowCouldNotLoadCoverArtPleaseRetry =>
      'ジャケットを読み込めませんでした。再試行してください。';

  @override
  String get flowNoRecognizableCropAreaInThisCover =>
      '識別できる切り抜き領域がありません。再試行するか、絞り込みを緩めてください。';

  @override
  String get flowAudioIsTemporarilyUnavailable => '現在音源を取得できません';

  @override
  String get flowCouldNotReadAudioDuration => '音源の長さを取得できませんでした';

  @override
  String get flowAudioExcerptIsEmpty => '音源の抜粋が空です';

  @override
  String get flowPreparingAudio2 => '音源を準備中…';

  @override
  String flowP0Tiles(String p0) {
    return '$p0マス';
  }

  @override
  String get flowTheSongCacheIsEmptyNoSong => '楽曲キャッシュが空のため抽選できません。';

  @override
  String get flowNoSongsMatchBroadenTheFiltersIn =>
      '条件に合う楽曲がありません。設定で絞り込みを緩めてください。';

  @override
  String get flowCouldNotLoadSettingsPleaseRetry =>
      '設定を読み込めません。ここを押して再読み込みしてから変更してください。';

  @override
  String get flowExcerptPlaybackLength => '抜粋の再生時間';

  @override
  String get flowS => '秒';

  @override
  String get flowBlurredCoverBlur => 'ぼかしジャケット：ぼかし度';

  @override
  String get flowPixelCoverDestruction => 'ピクセルジャケット：破壊度';

  @override
  String get flowFlashCoverDuration => '一瞬ジャケット：表示時間';

  @override
  String get flowTileRevealTileCount => 'ジャケットパズル：分割数';

  @override
  String get flowTiles => 'マス';

  @override
  String get flowTileRevealInterval => 'ジャケットパズル：公開間隔';

  @override
  String get flowNonEnglishCharacterThreshold => '英字以外の文字の割合上限';

  @override
  String get flowExcludeSongsWhoseShareOfJapaneseAnd =>
      '曲名に占める日本語など英字以外の文字（空白を除く）の割合が、この値以上の楽曲を除外します。';

  @override
  String get flowRemainingSongs => '残りの楽曲';

  @override
  String get flowYouGuessedEverySong => '全曲正解です！';

  @override
  String get flowSongsFromAllAreas => 'すべてのエリアの楽曲';

  @override
  String get flowPerfectChallengeSongsFromAllAreas => 'すべてのエリアのパーフェクトチャレンジ楽曲';

  @override
  String get flowFixedTheHiddenSong => '固定：隠し楽曲';

  @override
  String get flowBlueGateEntrance => '青の扉';

  @override
  String get flowSkyStreetArea6 => '天空街エリア6';

  @override
  String get flowWhiteGateEntrance => '白の扉';

  @override
  String get flowHeavenArea8 => '天界エリア8';

  @override
  String get flowPurpleGateEntrance => '紫の扉';

  @override
  String get flowPurpleRoseArea10 => '紫薔薇エリア10';

  @override
  String get flowBlackGateEntrance => '黒の扉';

  @override
  String get flowMetropolisArea9 => '大都会エリア9';

  @override
  String get flowPlayAll11SongsInThePool => '以下の楽曲候補11曲をすべてプレイ';

  @override
  String get flowTrackSkipIsAllowedDanCertificationAnd =>
      'Track Skip可。段位認定と宴会場は対象外です。';

  @override
  String get flowYellowGateEntrance => '黄の扉';

  @override
  String get flowRainbowArea => 'なないろちほー';

  @override
  String get flowAfterTheGateUpdateUseRandomSong =>
      '扉の更新後、ランダム選曲で以下の候補からいずれか1曲を引き、プレイします。';

  @override
  String get flowAnyDifficultyRetryingIsAllowedFavoritesCategories =>
      '（難易度不問。引き直し可。お気に入り分類も利用可能）';

  @override
  String get flowRandomSelectionInTheDepartureArea => '出発エリアでランダム選曲';

  @override
  String get flowRandomPerfectChallengeSongMAXRAGEAndUniTas =>
      '出発エリアのランダムパーフェクトチャレンジ楽曲・MAXRAGE・UniTas';

  @override
  String get flowRedGateEntrance => '赤の扉';

  @override
  String get flowSongPool => '楽曲候補';

  @override
  String get flowGateConditions => '扉の条件';

  @override
  String get flowNotSet3 => '（未設定）';

  @override
  String get flowKeyRequiredToChallenge => 'カギ（挑戦に必要なアイテム）';

  @override
  String get flowKALEIDXSCOPEMode => 'KALEIDXSCOPEモード';

  @override
  String flowFirstSongP0(String p0) {
    return '1曲目：$p0';
  }

  @override
  String flowSecondSongP0(String p0) {
    return '2曲目：$p0';
  }

  @override
  String flowThirdSongP0(String p0) {
    return '3曲目：$p0';
  }

  @override
  String get flowPerfectChallengeSong => 'パーフェクトチャレンジ楽曲';

  @override
  String get flowClearRewardSong => 'クリア解放楽曲';

  @override
  String get flowHiddenSong => '隠し楽曲';

  @override
  String get flowPerfectChallenge => 'パーフェクトチャレンジ';

  @override
  String get flowGuide => '攻略';

  @override
  String get flowSongs4 => '楽曲';

  @override
  String get flowBlueGate => '青の扉';

  @override
  String get flowWhiteGate => '白の扉';

  @override
  String get flowPurpleGate => '紫の扉';

  @override
  String get flowBlackGate => '黒の扉';

  @override
  String get flowYellowGate => '黄の扉';

  @override
  String get flowRedGate => '赤の扉';

  @override
  String get flowCouldNotLoadNewGatesRefreshUsing =>
      '追加の扉を読み込めませんでした。右上のボタンで更新してください。';

  @override
  String get flowDraw => '🤝 引き分け';

  @override
  String get flowJointWinners => '🤝 同点優勝';

  @override
  String get flowYouWon => '🏆 あなたの勝ち！';

  @override
  String flowP0Won(String p0) {
    return '🏆 $p0さんの勝ち';
  }

  @override
  String get flowNoOneScoredInThisGame => 'このゲームでは得点者がいません';

  @override
  String get flowCouldNotConnectToTheRoomCheck =>
      'ルームに接続できませんでした。接続を確認して再試行してください。';

  @override
  String flowP0IsNowTheHost(String p0) {
    return '$p0さんがホストになりました';
  }

  @override
  String get flowNoCoverArtAvailable => '利用できるジャケットがありません';

  @override
  String get flowScoring => '得点ルール';

  @override
  String get flowCorrectAnswer100SecondsSinceTheRound =>
      '正解時の得点＝100－ラウンド開始からの秒数、最低10点。不正解は0点です。';

  @override
  String get flowFasterAnswersScoreHigherInstantAnswersApproach =>
      '早い正解ほど高得点です。即答は100点に近く、最後でも最低10点を獲得できます。';

  @override
  String get flowOnlyYourBestAttemptForEachSong =>
      '同じ楽曲は最も良い1回のみ集計し、繰り返し回答しても得点は増えません。';

  @override
  String get flowOnlyTheFirstCorrectPlayerScoresFor =>
      '各楽曲で最初に正解した人だけが得点し、ほかの人はその曲では0点です。';

  @override
  String get flowIncorrectGuessesDoNotSubtractPoints => '不正解でも減点はありません。';

  @override
  String get flowLetterRevealHasSeveralSongsPerRound =>
      '文字開きは1ラウンドに複数曲あり、それぞれ得点を集計します。ラウンドの満点＝曲数×100点です。';

  @override
  String get flowColorMeanings => '色の意味';

  @override
  String get flowYellowCloseToTheTargetBPMWithin =>
      '黄色：正解に近い属性です。BPM差±20以内、MASTER／Re:MASTERの定数差±0.4以内、または1世代違い（maimai ← maimai PLUS → maimai GreeN）。';

  @override
  String get flowGrayFarFromTheTarget => '灰色：正解から離れています。';

  @override
  String get flowArrows2 => '矢印';

  @override
  String get flowShowsPatternDifficultyAndEvaluationTagsFor2 =>
      '回答した楽曲のMASTER譜面の配置・難易度・評価タグを表示します。';

  @override
  String get flowAMatchingTargetTagTurnsGreen => '正解と一致するタグは緑になります。';

  @override
  String get flowSomeSongsMayNotHaveTags2 => 'タグがない楽曲もあります。';

  @override
  String get flowLetterRevealRules => '文字開きのルール';

  @override
  String get flowTitlesAreMaskedWithAnyoneCanReveal =>
      '曲名を□で隠します。各プレイヤーが文字を開くと、ルーム全体に公開されます。';

  @override
  String get flowEachCharacterCanBeRevealedOnlyOnce => '同じ文字を開けるのは1回だけです。';

  @override
  String get flowOnceASongIsGuessedItsFull => '正解した楽曲の曲名は全員に公開されます。';

  @override
  String get flowGuessingFirstMayRevealTheAnswerBut =>
      '先に正解すると答えが公開される場合がありますが、得点は最初の正解者だけなので、早い回答が有利です。';

  @override
  String get flowTheRoundEndsOnlyWhenEveryTitle => 'すべての曲名を当てるとラウンドが終了します。';

  @override
  String get flowRoomRules => 'ルームのルール';

  @override
  String get flowRemainingGuessesAreSharedByTheWhole =>
      '残り回答回数はルーム全体で共有します。誰が回答しても同じ回数から消費し、使い切るとラウンド終了です。';

  @override
  String get flowAfterSurrenderingYouCannotScoreOrSubmit =>
      '降参後はそのラウンドで得点・回答できませんが、観戦は続けられます。';

  @override
  String get flowWinning => '勝敗の決め方';

  @override
  String get flowTheHighestTotalScoreAfterAllRounds =>
      '全ラウンド終了時に合計得点が最も高い人が勝ちです。';

  @override
  String get flowEqualScoresShareTheWinIfNo => '同点は同点優勝、全員無得点なら引き分けです。';

  @override
  String get flowScoresAreSettledAtTheEndOf =>
      '各ラウンドの終了時に集計し、ランキングには集計後の合計を表示します。';

  @override
  String get flowNoTimeLimit => '時間制限なし';

  @override
  String get flowTimeIsUp => '時間切れ';

  @override
  String get flowAlmostOutOfTime => '残り時間わずか！';

  @override
  String get flowPlentyOfTime => 'まだ余裕があります';

  @override
  String get flowAliasClue => '別名のヒント';

  @override
  String get flowReplayExcerptAudioPreparing => '抜粋を再生（音源準備中）';

  @override
  String flowReplayExcerptP0ReplaysLeft(String p0) {
    return '抜粋を再生（あと$p0回）';
  }

  @override
  String get flowAnswerUnlimitedReplaysChartOnlyAudioUnavailable =>
      '正解公開：何度でも再生可（音源なし、譜面のみ）';

  @override
  String get flowAnswerUnlimitedReplaysWithAudio => '正解公開：音源付きで何度でも再生可';

  @override
  String get flowAnswerUnlimitedReplaysPreparingAudio => '正解公開：何度でも再生可（音源準備中…）';

  @override
  String get flowPlaybackStopsAutomaticallyAtTheEndOf => '抜粋の末尾で自動停止します';

  @override
  String get flowThisChartIsNotCachedOnThis => 'この端末に譜面キャッシュがなく、自動取得もできませんでした。';

  @override
  String get flowNoChartForThisSongMatchesThe => 'この楽曲に難易度候補・定数範囲に合う譜面がありません。';

  @override
  String flowCouldNotReadInoteP0ForThis(String p0) {
    return 'この楽曲のinote_$p0を読み込めませんでした';
  }

  @override
  String get flowCouldNotPlayChartExcerptPleaseRetry =>
      '譜面の抜粋を再生できませんでした。再試行してください。';

  @override
  String get flowInvalidSongID => '無効な楽曲ID';

  @override
  String get flowCouldNotFetchAudioTryAgainLater =>
      '音源を取得できませんでした。後でもう一度お試しください。';

  @override
  String get flowLeavingRoom => 'ルームから退出中…';

  @override
  String get flowRoomDoesNotExistOrCannotBe => 'ルームが存在しないか、参加できません';

  @override
  String get flow2Players => '2人';

  @override
  String get flow3Players => '3人';

  @override
  String get flow4Players => '4人';

  @override
  String get flow5Players => '5人';

  @override
  String get flow6Players => '6人';

  @override
  String get flowRoomCodeCannotBeEmpty => 'ルームコードを入力してください';

  @override
  String get flowAfterCreatingARoomTheHostCan =>
      'ホストはルームを作成すると、ルーム画面からコードをコピーできます。';

  @override
  String get flowAskYourFriendToSendTheCode => 'フレンドからコードを受け取り、上に貼り付けると参加できます。';

  @override
  String get flowCouldNotReadAutomaticInstallationSettingsPlease =>
      '自動インストール設定を読み込めませんでした。再試行してください。';

  @override
  String get flowCouldNotSaveAutomaticInstallationSettingsPlease =>
      '自動インストール設定を保存できませんでした。再試行してください。';

  @override
  String get flowCouldNotOpenInstallationSourceSettingsAllow =>
      'インストール元の設定を開けませんでした。システム設定でChiffonMaiからのインストールを許可してください。';

  @override
  String get flowDownloadCancelledByUser => 'ユーザーがダウンロードをキャンセルしました';

  @override
  String get flowThisVersionHasNotBeenPublishedYet => 'このバージョンはまだ公開されていません';

  @override
  String get flowCouldNotIdentifyASingleAPKFor =>
      'この端末用のAPKを一意に特定できません。Webからダウンロードしてください。';

  @override
  String get flowReleaseAssetLacksValidAPKInformationOr =>
      '公開ファイルに有効なAPK情報またはSHA-256値がありません';

  @override
  String get flowCouldNotFetchGitHubReleaseInformation =>
      'GitHubのリリース情報を取得できませんでした';

  @override
  String get flowFetchingAPKInformation => 'APK情報を取得中…';

  @override
  String get flowPreparingBackgroundDownload => 'バックグラウンドダウンロードを準備中…';

  @override
  String get flowCouldNotStartBackgroundDownload => 'バックグラウンドダウンロードを開始できませんでした';

  @override
  String get flowCouldNotStartBackgroundDownloadPleaseRetry =>
      'バックグラウンドダウンロードを開始できませんでした。再試行してください。';

  @override
  String get flowCouldNotReadExcerptDuration => '抜粋の長さを取得できませんでした';

  @override
  String get flowAudioExcerptIsIncomplete => '音源の抜粋が不完全です';

  @override
  String get flowAudioResponseIsNotAValidWAV => '音源の応答が有効なWAVファイルではありません';

  @override
  String get flowNoAliases => '別名なし';

  @override
  String get flowTooLate => '遅すぎます';

  @override
  String get flowTooEarly => '早すぎます';

  @override
  String get flowInitializationFailed => '初期化に失敗しました';

  @override
  String get flowInitializationTimedOut => '初期化がタイムアウトしました';

  @override
  String flowRepeatOneP0Times(String p0) {
    return '1曲を$p0回リピート';
  }

  @override
  String get flowCurrentSong => '現在の楽曲';

  @override
  String flowLXNSAudioFailedForP0TryingWmc(String p0) {
    return '「$p0」の落雪音源を取得できません。wmcを試しています…';
  }

  @override
  String flowNoAudioAvailableForP0Skipped(String p0) {
    return '「$p0」の音源がないためスキップしました。';
  }

  @override
  String get flowChiffonMaiMusicPlayer => 'ChiffonMai音楽プレイヤー';

  @override
  String get flowSeveralSongsFailedToLoadAutomaticSkipping =>
      '複数の音源の読み込みに失敗したため、自動スキップを停止しました。接続を確認して再試行してください。';

  @override
  String flowNowPlayingP0(String p0) {
    return '再生中：$p0';
  }

  @override
  String flowCouldNotSaveAudioP0(String p0) {
    return '音源を保存できませんでした：$p0';
  }

  @override
  String get flowInvalidAPKDirectoryRange => 'APKのディレクトリ範囲が無効です';

  @override
  String get flowIncompleteAPKDirectoryData => 'APKのディレクトリデータが不完全です';

  @override
  String get flowCouldNotReadAPKZIPDirectory => 'APKのZIPディレクトリを読み込めません';

  @override
  String get flowInvalidAPKManifestSize => 'APKマニフェストのサイズが無効です';

  @override
  String get flowInvalidAPKManifestDirectory => 'APKマニフェストのディレクトリが無効です';

  @override
  String get flowAPKManifestDecompressedSizeMismatch =>
      'APKマニフェストの展開後サイズが一致しません';

  @override
  String get flowUnsupportedAPKManifestCompression => 'APKマニフェストの圧縮形式に対応していません';

  @override
  String get flowIncompleteAPKManifestData => 'APKマニフェストのデータが不完全です';

  @override
  String get flowAPKHasNoVersionManifest => 'APKにバージョンマニフェストがありません';

  @override
  String get flowInvalidBinaryAPKManifest => 'APKのバイナリマニフェストが無効です';

  @override
  String get flowInvalidAPKManifestStringIndex => 'APKマニフェストの文字列索引が無効です';

  @override
  String get flowInvalidAPKManifestChunk => 'APKマニフェストのチャンクが無効です';

  @override
  String get flowInvalidAPKManifestStringTable => 'APKマニフェストの文字列表が無効です';

  @override
  String get flowInvalidAPKManifestAttribute => 'APKマニフェストの属性が無効です';

  @override
  String get flowAPKManifestAttributeOutOfBounds => 'APKマニフェストの属性が範囲外です';

  @override
  String get flowAPKLacksValidVersionInformation => 'APKに有効なバージョン情報がありません';

  @override
  String get flowAPKHasNoAppVersionInformation => 'APKにアプリのバージョン情報がありません';

  @override
  String get flowAPKManifestDataOutOfBounds => 'APKマニフェストのデータが範囲外です';

  @override
  String get blockedContentTitle => '以下の内容を修正してください';

  @override
  String get blockedContentWords => '使用できない表現';

  @override
  String get blockedContentPhones => '電話番号と思われる内容';

  @override
  String get blockedContentDescription => '詳細説明';

  @override
  String get blockedContentSummary => '修正が必要な箇所があります。詳細をご確認ください。';

  @override
  String get flowContentContainsDisallowedWordingEditItAnd =>
      '使用できない表現が含まれています。修正して再試行してください。';

  @override
  String get flowMASTERConstantRange => 'MASTERの定数範囲';

  @override
  String get flowUnlimited2 => '制限なし';

  @override
  String get flowEnterOneValueOrACompleteRange =>
      '13.7、または13.4-14のように単一の値か完全な範囲を入力してください';

  @override
  String get flowConstantMustBeAFiniteNumberGreater => '定数は0より大きい有限の数値にしてください';

  @override
  String get flowLowerBoundCannotExceedUpperBound => '下限は上限以下にしてください';

  @override
  String get flowUnknownDifficulty => '不明な難易度';

  @override
  String get flowUTAGECannotBeCombinedWithNormalDifficulties =>
      'UTAGEと通常難易度は同時に指定できません';

  @override
  String get flowChooseSaveLocation => '保存先を選択';

  @override
  String get flowPublicExportDirectoryIsNotWritableWriting =>
      '公開の書き出し先に書き込めないため、アプリ専用フォルダへの保存を拒否しました。';

  @override
  String flowSupportsChiffonMaiFavoritesFilesSuchAsP0(String p0) {
    return '$p0などのChiffonMaiお気に入りファイルに対応';
  }

  @override
  String get flowCouldNotReadCoverPixels => 'ジャケットのピクセルを読み込めません';

  @override
  String get flowCouldNotReadImageData => '画像データを読み込めません';

  @override
  String get flowDateToBeUpdated => '日程は未定';

  @override
  String get flowLater => '以降';

  @override
  String get flowWaitForRetryAfterSecondsOrQuotaResetAtBefore =>
      '復旧時刻は未定です。後でお試しください。';

  @override
  String flowRetryAfterSecondsP0S(String p0) {
    return '$p0 秒待ってからお試しください。';
  }

  @override
  String flowRetryAfterP0OrP1(String p0, String p1) {
    return '$p0または$p1まで待って再試行してください';
  }

  @override
  String get flowYourSelectionIsActiveButCouldNot =>
      '今回の選択は反映されていますが、保存できませんでした。選択した難易度をもう一度押して再試行してください。';

  @override
  String flowP0ReleasedTapForChanges(String p0) {
    return '$p0を公開しました。タップして更新内容を確認。';
  }

  @override
  String get flowPleaseSignIn => 'ログインしてください';

  @override
  String get flowSettingsWereNotSavedPleaseRetry =>
      '設定が保存されませんでした。空き容量を確認して設定し直してください。';

  @override
  String flowP0Count(String p0) {
    return '$p0の数';
  }

  @override
  String get flowAllowChiffonMaiToInstallUpdates =>
      'ChiffonMaiによる更新のインストールを許可してください';

  @override
  String get flowCouldNotOpenInstaller =>
      'インストール画面を開けません。空き容量を確認して更新画面から再試行してください。';

  @override
  String get flowCouldNotOpenInstallationPermissionSettings =>
      '端末設定で「不明なアプリのインストール」を検索し、ChiffonMai を確認してから許可し、アプリに戻ります。';

  @override
  String get flowActionFailedPleaseRetry => '操作に失敗しました。再試行してください。';

  @override
  String flowCouldNotReadCacheUsageP0(String p0) {
    return 'キャッシュ使用量を読み込めませんでした：$p0';
  }

  @override
  String flowCouldNotClearCacheP0(String p0) {
    return 'キャッシュを削除できませんでした：$p0';
  }

  @override
  String get flowLeftRight => '左右反転';

  @override
  String get flowUpDown => '上下反転';

  @override
  String get flowBoth => '全反転';

  @override
  String get flowNoMirror => 'ミラーなし';

  @override
  String get flowNothingHereYet => 'まだ何もありません';

  @override
  String get flowChoose015SpeedAndPitch =>
      '0.1～5倍を選択できます。速度と音程は連動して変わります。音源が設定時間より短い場合は実際の長さで再生します。';

  @override
  String get flowBPMChanges => 'BPM変化';

  @override
  String get flowNotProvided => '未提供';

  @override
  String get flowYes => 'あり';

  @override
  String get flowNo2 => 'なし';

  @override
  String get flowBPMChangeCount => 'BPM変化回数';

  @override
  String get flowCouldNotLoadCoverArt2 => 'ジャケットを読み込めませんでした';

  @override
  String get flowCorrect2 => '正解数';

  @override
  String get flowAccuracy => '正解率';

  @override
  String get flowAverageTime => '平均時間';

  @override
  String get flowCurrentStreak => '現在の連続正解';

  @override
  String get flowBestStreak => '最多連続正解';

  @override
  String get flowResultOriginalAudio => '結果の原音';

  @override
  String get flowOriginalAudioIsUnavailablePleaseRetry =>
      '元の音源を再生できません。再試行してください。';

  @override
  String get flowPlayOriginalAudio => '元の音源を再生';

  @override
  String get flowTitle2 => '曲名';

  @override
  String get flowType => 'タイプ';

  @override
  String get flowMASTERConstant => 'MASTER定数';

  @override
  String get flowMASTERChartDesigner => 'MASTER譜面制作者';

  @override
  String get flowReMASTERConstant => 'Re:MASTER定数';

  @override
  String get flowReMASTERChartDesigner => 'Re:MASTER譜面制作者';

  @override
  String get flowMatch => '一致';

  @override
  String get flowCloseArrowsPointToTheAnswer => '近い（矢印は正解の方向）';

  @override
  String get flowNoMatch => '不一致';

  @override
  String flowP0SRound(String p0) {
    return '1ラウンド$p0秒';
  }

  @override
  String flowP0Rounds(String p0) {
    return '$p0ラウンド';
  }

  @override
  String flowP0SharedGuessesPerRound(String p0) {
    return '各ラウンドで$p0回の回答を共有';
  }

  @override
  String get flowUnlimitedGuesses => '回答回数無制限';

  @override
  String flowConstantsP0P1(String p0, String p1) {
    return '定数$p0～$p1';
  }

  @override
  String get flowTemporarilyOffline => '一時オフライン';

  @override
  String get flowSurrendered => '降参済み';

  @override
  String get flowShareTheRoomCodeToInviteFriends => 'ルームコードを共有してフレンドを招待';

  @override
  String get flowReady2 => '準備完了';

  @override
  String get flowWaitingToBeReady => '準備待ち';

  @override
  String get flowConfirmingPlayerIdentity => 'プレイヤーの本人確認中…';

  @override
  String get flowShareTheCodeAndInviteAtLeast => 'コードを共有して1人以上のフレンドを招待してください';

  @override
  String flowP0PlayersAreNotReadyYet(String p0) {
    return 'あと$p0人が準備中です';
  }

  @override
  String get flowEveryoneIsReadyYouCanStart => '全員準備完了。開始できます！';

  @override
  String get flowEveryoneIsReadyWaitingForTheHost => '全員準備完了。ホストの開始を待っています。';

  @override
  String get flowCouldNotUpdateSongLeaderboard => '単曲ランキングを更新できませんでした';

  @override
  String get flowRoute1SyncFailed => '経路1の同期に失敗しました';

  @override
  String get flowCoverGuessing => 'ジャケット曲当て';

  @override
  String get flowBlurredCover => 'ぼかしジャケット';

  @override
  String get flowPixelCover => 'ピクセルジャケット';

  @override
  String get flowReverseAudio => '逆再生';

  @override
  String get flowSpeedPitch => '速度・音程';

  @override
  String get flowAliasGuessing => '別名曲当て';

  @override
  String get flowFlashCover => '一瞬ジャケット';

  @override
  String get flowTileReveal => 'ジャケットパズル';

  @override
  String get flowGuessTheSongFromItsInformation => '楽曲情報から曲名を当てる';

  @override
  String get flowGuessTheSongFromACoverFragment => 'ジャケットの一部から曲名を当てる';

  @override
  String get flowGuessTheSongFromABlurredCover => 'ぼかしたジャケットから曲名を当てる';

  @override
  String get flowGuessTheSongFromPixelBlocksAnd => 'ピクセルの色や輪郭から曲名を当てる';

  @override
  String get flowGuessTheSongFromAReversedExcerpt => '逆再生した抜粋から曲名を当てる';

  @override
  String get flowGuessFromAnExcerptWithLinkedSpeed => '速度と音程を連動して変えた抜粋から曲名を当てる';

  @override
  String get flowGuessTheSongFromAnAudioExcerpt => '音源の抜粋から曲名を当てる';

  @override
  String get flowGuessTheSongFromAnAlias => '別名から曲名を当てる';

  @override
  String get flowGuessTheSongFromInitialLetters => '頭文字から曲名を当てる';

  @override
  String get flowRememberABrieflyFlashedCoverToGuess =>
      '一瞬表示されるジャケットを覚えて曲名を当てる';

  @override
  String get flowCoverTilesAreRevealedInBatches => 'ジャケットのパーツを順に公開';

  @override
  String get flowGuessFromASilentChartExcerpt => '無音の譜面の抜粋から曲名を当てる';

  @override
  String get flowAutomaticInstallationTestingRequiresAndroid12Or =>
      '自動インストールのテスト機能にはAndroid 12以降が必要です';

  @override
  String get flowCouldNotSaveAutomaticInstallationSettings =>
      '自動インストール設定を保存できませんでした';

  @override
  String get flowAutomaticInstallationIsOffYouCanInstall =>
      '自動インストールを無効にしました。手動でインストールできます。';

  @override
  String get flowUpdateDownloadedWaitingForTheAppTo =>
      '更新をダウンロードしました。アプリがバックグラウンドでタスクなしの状態を8秒保つと、自動インストールを試みます。';

  @override
  String get flowInstallationTaskInformationIsIncomplete =>
      'インストールタスクの情報が不完全です';

  @override
  String get flowAutomaticInstallationIsOffInstallManually =>
      '自動インストールは無効です。手動でインストールしてください。';

  @override
  String get flowFinishActiveTasksOrPlaybackBeforeUpdating =>
      '更新する前に実行中のタスクや再生を終了してください';

  @override
  String get flowAllowAppsToBeInstalledFromThis =>
      '先にこの提供元からのアプリのインストールを許可してください';

  @override
  String get flowInstallationTaskChangedCheckUpdateStatusAgain =>
      'インストールタスクが変わりました。更新状態を確認し直してください。';

  @override
  String get flowCouldNotMoveTheAppToThe =>
      'アプリをバックグラウンドに移せませんでした。後でもう一度お試しください。';

  @override
  String get flowUpdateDownloadedWaitingForTheAppTo2 =>
      '更新をダウンロードしました。バックグラウンドに移ってから自動インストールを試みます。';

  @override
  String get flowUpdateDownloadedWaitingForTheCurrentTask =>
      '更新をダウンロードしました。現在のタスクが終了してから自動インストールを試みます。';

  @override
  String get flowTheLastAutomaticInstallationDidNotFinish =>
      '前回の自動インストールは完了していません。手動でインストールできます。';

  @override
  String get flowCannotReadTheAPK => 'APKを読み込めません';

  @override
  String get flowThisAPKDoesNotMeetTheSystem =>
      'このAPKは現在のシステムの確認不要インストール要件を満たしません。手動でインストールしてください。';

  @override
  String get flowCouldNotSaveInstallationTask => 'インストールタスクを保存できませんでした';

  @override
  String get flowPreparingAutomaticUpdateInstallation => '更新の自動インストールを準備中…';

  @override
  String get flowAPKVerificationFailedDownloadAgain =>
      'APKの検証に失敗しました。再ダウンロードしてください。';

  @override
  String get flowUpdateDownloadedWaitingForTheAppTo3 =>
      '更新をダウンロードしました。アプリがバックグラウンドでタスクなしの状態を8秒保つとインストールします。';

  @override
  String get flowTheSystemNeedsInstallationConfirmationTapTo =>
      'システムがインストールの確認を求めています。タップして手動でインストールしてください。';

  @override
  String get flowAutomaticInstallationDidNotFinishYouCan =>
      '自動インストールは完了していません。手動でインストールできます。';

  @override
  String get flowUpdateDownloadDirectoryUnavailable => '更新のダウンロード先を利用できません';

  @override
  String get flowInvalidDownloadAddress => '無効なダウンロード先';

  @override
  String get flowInvalidAPKVerificationInformation => 'APKの検証情報が無効です';

  @override
  String get flowUpdateTaskChanged => '更新タスクを切り替えました';

  @override
  String get flowCouldNotRemoveThePreviousUpdateFile => '前回の更新ファイルを削除できませんでした';

  @override
  String get flowDownloadingInTheBackgroundYouCanKeep =>
      'バックグラウンドでダウンロード中です。引き続きアプリを使えます。';

  @override
  String get flowDownloadingUpdateInTheBackground => '更新をバックグラウンドでダウンロード中…';

  @override
  String get flowTheAPKWasRemovedDownloadAgain => 'APKが削除されています。再ダウンロードしてください。';

  @override
  String get flowDownloadCancelled => 'ダウンロードをキャンセルしました';

  @override
  String get flowWaitingForNetworkOrTheSystemTo =>
      'ネットワークまたはシステムによるダウンロードの再開を待っています…';

  @override
  String get flowAutomaticInstallationCancelled => '自動インストールをキャンセルしました';

  @override
  String get flowCheckForUpdatesAgainBeforeDownloading =>
      '更新を再確認してからダウンロードしてください';

  @override
  String get flowDownloadFailed => 'ダウンロードに失敗しました';

  @override
  String get flowVerifyingAPKInTheBackground => 'バックグラウンドでAPKを検証中…';

  @override
  String get flowAPKDownloadIsIncomplete => 'APKのダウンロードが不完全です';

  @override
  String get flowAPKIntegrityCheckFailed => 'APKの完全性検証に失敗しました';

  @override
  String get flowUpdateDownloadFailedPleaseRetry =>
      '更新のダウンロードに失敗しました。再試行してください。';

  @override
  String get flowChiffonMaiUpdateDownloaded => 'ChiffonMaiの更新をダウンロードしました';

  @override
  String get flowChiffonMaiUpdateDownloadFailed => 'ChiffonMaiの更新ダウンロードに失敗しました';

  @override
  String get flowTapToChooseInstallation => 'タップしてインストール方法を選択';

  @override
  String get flowTapForDetailsOrToDownloadAgain => 'タップして詳細確認または再ダウンロード';

  @override
  String get flowSwitchedToManualInstallation => '手動インストールに切り替えました';

  @override
  String get flowCouldNotPrepareUpdateInstallation => '更新のインストールを準備できませんでした';

  @override
  String get flowAPKInformationIsMissing => 'APK情報がありません';

  @override
  String get flowAPKIsOutsideTheUpdateCacheDirectory =>
      'APKが更新キャッシュフォルダの外にあります';

  @override
  String get flowTheDownloadedFileIsNotAValid => 'ダウンロードしたファイルは有効なAPKではありません';

  @override
  String get flowThisAPKDoesNotBelongToChiffonMai =>
      'このAPKはChiffonMaiのものではありません';

  @override
  String get flowAPKVersionDoesNotMatchTheUpdate =>
      'APKのバージョンが更新情報と一致しません。Webからダウンロードしてください。';

  @override
  String get flowAPKSignatureMismatchInstallationStopped =>
      'APKの署名が一致しないため、インストールを停止しました。';

  @override
  String get flowChiffonMaiCrashed => 'ChiffonMaiが異常終了しました';

  @override
  String get flowLogsWillBeExportedWhenYouReopen => 'アプリを再度開くとログを自動で書き出します';

  @override
  String get flowAppCrash => 'アプリの異常終了';

  @override
  String get flowNativeCrash => 'ネイティブの異常終了';

  @override
  String get flowAppNotResponding => 'アプリが応答していません';

  @override
  String get flowCrashAlerts => '異常終了の通知';

  @override
  String get flowOpenTheAppToRefreshData => 'アプリを開いてデータを更新';

  @override
  String get flowUpdatesAutomaticallyWhenOnline => '接続後に自動更新';

  @override
  String get flowOpenTheAppToUpdate => 'アプリを開いて更新';

  @override
  String get flowImageExports => '画像の書き出し';

  @override
  String get flowCouldNotReadSystemWallpaperColors => 'システムの壁紙の色を取得できませんでした';

  @override
  String get flowMusicPlayback => '音楽再生';

  @override
  String get flowShowsTheCurrentSongAndPlaybackControls => '再生中の楽曲と操作ボタンを表示';

  @override
  String get flowMusicPlayerPlaying => '音楽プレイヤー・再生中';

  @override
  String get flowMusicPlayerPaused => '音楽プレイヤー・一時停止中';

  @override
  String get flowSyncNow => '今すぐ同期';

  @override
  String get flowRecognizeScore => '成績を認識';

  @override
  String get flowMaimaiStatus => 'maimaiの状態';

  @override
  String get flowPlayPause => '再生／一時停止';

  @override
  String get flowMaimaiStatusAndSync => 'maimaiの状態と同期';

  @override
  String get flowChiffonMaiOverview => 'ChiffonMai概要';

  @override
  String get flowChiffonMaiDetails => 'ChiffonMai詳細';

  @override
  String get flowShowsYourRating => '自分のRatingを表示';

  @override
  String get flowShowsMaimaiStatusAndAutomaticSync => 'maimaiの状態と自動同期を表示';

  @override
  String get flowRatingMaimaiStatusAndAutomaticSync => 'Rating・maimaiの状態・自動同期';

  @override
  String get flowAddsSourceSyncResultsAndQuickActions => '取得元ごとの同期結果とクイック操作を追加';

  @override
  String flowChiffonMaiVP0Update(String p0) {
    return 'ChiffonMai v$p0の更新';
  }

  @override
  String flowAutomaticInstallationDidNotFinishP0You(String p0) {
    return '自動インストールが完了していません：$p0。手動でインストールできます。';
  }

  @override
  String flowP0P1Healthy(String p0, String p1) {
    return '$p0/$p1正常';
  }

  @override
  String flowTodayP0(String p0) {
    return '今日 $p0';
  }

  @override
  String flowP0P1P22(String p0, String p1, String p2) {
    return '$p0月$p1日 $p2';
  }

  @override
  String flowUpdatedP03(String p0) {
    return '$p0更新';
  }

  @override
  String get flowImageSavedTapToReturnToChiffonMai =>
      '画像を保存しました。タップしてChiffonMaiに戻る。';

  @override
  String get flowNotSupportedByTheSystemRightNow => '現在システムが対応していません';

  @override
  String get svcCheckInIsUnavailableRightNowIt =>
      '現在チェックインできません。次回起動時に自動で再試行します。';

  @override
  String get svcCouldNotReadGrowthRecordsItWill =>
      '成長記録を読み込めませんでした。次回起動時に自動で再試行します。';

  @override
  String get svcCheckedInToday => '本日はチェックイン済み';

  @override
  String get svcSignInToCheckInAndEarn => 'ログインすると、毎日最初の起動時にチェックインしてEXPを獲得できます';

  @override
  String get svcNoGrowthRecordsYetYouWillBe =>
      '成長記録はまだありません。次回起動時に自動でチェックインします。';

  @override
  String get svcCheckingIn => 'チェックイン中…';

  @override
  String get svcCheckInAccountDoesNotMatch => 'チェックインのアカウントが一致しません';

  @override
  String svcCheckedInTodayP0EXP(String p0) {
    return '本日のチェックイン：+$p0 EXP';
  }

  @override
  String get svcSavedOnThisDeviceOnlySyncsAfter =>
      'この端末にのみ保存 · 水魚 OAuth 認可後に自動同期';

  @override
  String get svcSavedOnThisDeviceOnlySignIn =>
      'この端末にのみ保存 · 先に落雪 OAuth 認可とアカウント更新を完了してください';

  @override
  String get svcSavedOnThisDeviceOnlyEnterThe =>
      'この端末にのみ保存 · 先にAWMCフォーラム認可とアカウント更新を完了してください';

  @override
  String get svcLoadingCommunityAppearance => 'コミュニティの装いを読み込み中';

  @override
  String get svcAppearanceWaitingToSync => '装いの同期待ち';

  @override
  String get svcAppearanceWaitingToSyncSignInOr =>
      '装いの同期待ち · 対応するアカウントにログインまたは認証してから再試行してください';

  @override
  String get svcAppearanceWaitingToSyncTapToRetry => '装いの同期待ち · タップして再試行';

  @override
  String get svcSavedOnThisDeviceOnlySignIn2 =>
      'この端末にのみ保存 · 先に対応するアカウントにログインまたは認証してください';

  @override
  String get svcSyncingCommunityAppearance => 'コミュニティの装いを同期中';

  @override
  String get svcCommunityAppearanceSynced => 'コミュニティの装いを同期しました';

  @override
  String get svcAppearanceWaitingToSyncTheServerHas =>
      '装いの同期待ち · 選択した装いはまだサーバーで確認されていません';

  @override
  String get svcCouldNotGetTheAPKVersionsPublished =>
      'GitHubで公開されているAPKのバージョンを取得できませんでした';

  @override
  String get svcCouldNotReadTheActualVersionOf =>
      'GitHubのAPKの実際のバージョンを読み取れませんでした。しばらくしてから再試行してください。';

  @override
  String get svcTheAppOrVersionOfTheGitHub =>
      'GitHubのAPKのアプリまたはバージョンがリリース情報と一致しません';

  @override
  String get svcExperienceImprovements => '使い勝手の改善';

  @override
  String get svcNetworkConnectionFailedCheckYourNetworkAnd =>
      'ネットワークに接続できませんでした。ネットワークを確認して再試行してください。';

  @override
  String svcUpdateCheckFailedP0(String p0) {
    return '更新の確認に失敗しました：$p0';
  }

  @override
  String get svcSwitchRoutesAutomatically => '経路を自動切り替え';

  @override
  String get svcTriesTheMirrorRoutesThenTheOfficial => '高速化経路と公式直接接続を順に試します';

  @override
  String get svcCommonMirrorRoute => '標準の高速化経路';

  @override
  String get svcBackupMirrorRoute => '予備の高速化経路';

  @override
  String get svcGitHubDirect => 'GitHub直接接続';

  @override
  String get svcDownloadDirectlyFromGitHub => 'GitHub公式から直接ダウンロード';

  @override
  String get svcQRCodeEntryCancelled => 'QRコードの入力をキャンセルしました';

  @override
  String svcReasonP0TheLogWasExportedAutomatically(String p0) {
    return '原因：$p0。ログは自動でエクスポートされました：';
  }

  @override
  String get gainRouteStable => '堅実に上げる';

  @override
  String get gainRouteChallenge => '限界突破';

  @override
  String get gainRouteExplore => '探索';

  @override
  String get svcIncorrectUsernameOrPasswordCheckAndTry =>
      'ユーザー名またはパスワードが違います。確認して再試行してください。';

  @override
  String get svcTooManySignInAttemptsTryAgain =>
      'ログインの試行回数が多すぎます。しばらくしてから再試行してください。';

  @override
  String get svcTheDivingFishSignInServiceIs =>
      '水魚のログインサービスは現在利用できません。しばらくしてから再試行してください。';

  @override
  String get svcTheDivingFishSignInServiceReturned =>
      '水魚のログインAPIが異常な応答を返しました。しばらくしてから再試行してください。';

  @override
  String get svcSignedInButNoSessionWasCreated =>
      'ログインしましたが、セッションを確立できませんでした。しばらくしてから再試行してください。';

  @override
  String get svcSignedInButCouldNotGetThe =>
      'ログインしましたが、アカウント情報を取得できませんでした。しばらくしてから再試行してください。';

  @override
  String get svcSignedInButNoImportTokenWasReturned =>
      'ログインしましたが、ImportTokenを取得できませんでした。水魚の公式サイトで再発行して保存してください。';

  @override
  String get svcSignedInButNoLinkedQQNumber =>
      'ログインしましたが、連携済みのQQ番号を取得できませんでした。水魚の公式サイトで入力して保存してください。';

  @override
  String get svcASyncIsAlreadyInProgressTry => '同期はすでに実行中です。しばらくしてから再試行してください。';

  @override
  String get svcTheQRCodeIsInvalidOrHas => 'QRコードが無効か期限切れです。もう一度スキャンしてください。';

  @override
  String get svcMaimaiScoreHubReturnedAnUnexpectedResponse =>
      'maimai Score Hubの応答が異常です（tokenまたはfriendCodeがありません）。しばらくしてから再試行してください。';

  @override
  String get svcCouldNotCreateTheFetchTaskTry =>
      '取得タスクを作成できませんでした。しばらくしてから再試行してください。';

  @override
  String get svcCouldNotCreateTheFriendRequestTry =>
      'フレンド申請を作成できませんでした。しばらくしてから再試行してください。';

  @override
  String get svcMaimaiScoreHubDidNotReturnA =>
      'maimai Score HubからフレンドリクエストのタスクIDが返されませんでした';

  @override
  String get svcFriendRequestTimedOutAcceptTheRequest =>
      'フレンド申請がタイムアウトしました。NETまたは筐体で申請を承認してから再試行してください。';

  @override
  String get svcFriendRequestFailed => 'フレンド申請に失敗しました';

  @override
  String get svcMaimaiScoreHubDidNotReturnA2 =>
      'maimai Score HubからタスクIDが返されませんでした';

  @override
  String svcSyncTimedOutFetchingScoresTookMore(String p0) {
    return '同期がタイムアウトしました。スコア取得に$p0分以上かかっています。Botのフレンド申請が承認されていない可能性があります。NETで申請を確認してから再試行してください。';
  }

  @override
  String get svcCouldNotCheckTheTaskStatusCheck =>
      'タスクの状態を確認できませんでした。ネットワークを確認して再試行してください。';

  @override
  String get svcTaskFailed => 'タスクに失敗しました';

  @override
  String get svcScoresWereFetchedButSyncingToDiving =>
      'スコアは取得できましたが、水魚への同期に失敗しました。後で手動でエクスポートを再試行できます。';

  @override
  String svcDivingFishExportFailedP0(String p0) {
    return '水魚へのエクスポートに失敗しました：$p0';
  }

  @override
  String svcSyncErrorP0(String p0) {
    return '同期エラー：$p0';
  }

  @override
  String get svcNotSignedInToMaimaiScoreHub =>
      'maimai Score Hubにログインしていません。経路2で同期する前にログインしてください。';

  @override
  String get svcCouldNotSubmitTheQRCodeCheck =>
      'QRコードを送信できませんでした。ネットワークを確認して再試行してください。';

  @override
  String svcSyncTimedOutFetchingScoresTookMore2(String p0) {
    return '同期がタイムアウトしました。スコア取得に$p0分以上かかっています。しばらくしてから再試行してください。';
  }

  @override
  String get svcCouldNotSetTheLXNSAPIKey =>
      '落雪APIキーを設定できませんでした。ネットワークを確認して再試行してください。';

  @override
  String svcSyncTimedOutFetchingCabinetScoresTook(String p0) {
    return '同期がタイムアウトしました。筐体スコアの取得に$p0分以上かかっています';
  }

  @override
  String get svcScoresWereFetchedButSyncingToLXNS =>
      'スコアは取得できましたが、落雪への同期に失敗しました。後で手動でエクスポートを再試行できます。';

  @override
  String svcLXNSExportFailedP0(String p0) {
    return '落雪へのエクスポートに失敗しました：$p0';
  }

  @override
  String get svcQueueStatisticsAreUnavailableTryAgainLater =>
      'キューの統計は現在利用できません。しばらくしてから再試行してください。';

  @override
  String get svcCouldNotReadTheAutoSyncSettings =>
      '自動同期の設定を読み込めませんでした。端末のデータを残したまま再試行してください。';

  @override
  String get svcCouldNotReadTheAutoSyncCredentials =>
      '自動同期の認証情報を読み込めませんでした。端末のデータを残したまま再試行してください。';

  @override
  String get svcTheAutoSyncServiceIsUnavailableCheck =>
      '自動同期サービスは現在利用できません。ネットワークを確認して再試行してください。設定状態はまだ確認されていません。';

  @override
  String get svcSyncedButTheLocalDataRefreshDid =>
      '同期しましたが、端末データの更新が完了していません。手動で更新してください。';

  @override
  String get svcPersonalKeySavedOnThisDeviceThe =>
      '個人キーは端末に保存しました。定期タスクの更新待ちです';

  @override
  String get svcTheAccountChangedTurnOffAutoSync =>
      'アカウントが切り替わりました。以前のアカウントの自動同期をオフにしてから、もう一度オンにしてください。';

  @override
  String get svcSaveThePersonalKeyForThisData => 'このデータソースの個人キーをもう一度保存してください';

  @override
  String svcPersonalKeySavedOnThisDeviceThe2(String p0) {
    return '個人キーは端末に保存しました。定期タスクの更新待ちです：$p0';
  }

  @override
  String get svcCheckYourNetworkAndTryAgain => 'ネットワークを確認して再試行してください';

  @override
  String get svcEnterThePersonalKey => '個人キーを入力してください';

  @override
  String get svcPersonalKeySaved => '個人キーを保存しました';

  @override
  String get svcPersonalKeySavedAndTheScheduledTask => '個人キーを保存し、定期タスクを更新しました';

  @override
  String get svcPersonalKeySavedAutoSyncStaysOff => '個人キーを保存しました。自動同期はオフのままです';

  @override
  String get svcPersonalKeyCleared => '個人キーを削除しました';

  @override
  String get svcPersonalKeyClearedAndTheMatchingAuto =>
      '個人キーを削除し、対応する自動同期をオフにしました';

  @override
  String get svcCouldNotVerifyTheTargetAccountScores =>
      '対象アカウントのスコアまたは同期認証情報を確認できませんでした。このデータソースのアカウント状態を確認してください。';

  @override
  String get svcAnAutoSyncTaskAlreadyExistsTrying =>
      '自動同期タスクはすでにあります。現在のユーザーの管理権限を復元しています。';

  @override
  String get svcNoMatchingAutoSyncTaskWasFound =>
      '一致する自動同期タスクが見つかりません。もう一度オンにしてください。';

  @override
  String get svcTheTaskIsRunningRestoreManagementAccess =>
      'タスクを実行中です。後で管理権限を復元してください。';

  @override
  String get svcTheAccountLinkedToTheTaskChanged =>
      'タスクに紐づくアカウントが変わりました。自動同期をオフにしてから、もう一度オンにしてください。';

  @override
  String get svcQuickSyncCredentialsAreIncompleteEnterA =>
      'クイック同期の認証情報が不完全です。先にQRコードを入力して筐体の本人情報を連携してください。';

  @override
  String get svcTooManyRequestsTryAgainLater => '操作が多すぎます。しばらくしてから再試行してください。';

  @override
  String get svcCouldNotReadTheSongLibraryOf =>
      '対象データソースの楽曲ライブラリを読み込めなかったため、今回の同期を中止しました。';

  @override
  String get svcScoreUploadFailedSomeBatchesMayHave =>
      'スコアのアップロードに失敗しました。一部のバッチは送信済みの可能性があります。今回は自動で再試行しません。';

  @override
  String get svcTheAWMCNETImportTokenIsInvalid =>
      'AWMC NET のインポート Token が無効です。「自動同期」ページで AWMC NET の自動同期を一度オフにしてから再度オンにし、Token 不要モードへ切り替えてください';

  @override
  String get svcCouldNotReadCabinetScoresTryAgain =>
      '筐体のスコアを読み込めませんでした。しばらくしてから再試行してください。';

  @override
  String get svcTheUpstreamReturnedPagedScoresReadingStopped =>
      '一部の成績のみ届いたため読み取りを停止しました。次回の同期結果を確認してください。';

  @override
  String get svcNoValidScoresSupportedByTheTarget =>
      '対象データソースが対応する有効なスコアを読み込めませんでした';

  @override
  String get svcAServiceRestartInterruptedTheLastSync =>
      'サービスの再起動で前回の同期が中断されました。次の予定時刻に再開します。';

  @override
  String get svcTheAutoSyncSettingChangedRefreshThe =>
      '自動同期の設定が変わりました。状態を更新してください。';

  @override
  String get svcThisSyncTimedOutAndStoppedIt =>
      '今回の同期処理がタイムアウトしたため停止しました。次の予定時刻に再開します。';

  @override
  String get svcAutoSyncCapacityIsFullTurnIt =>
      '自動同期の受付枠がいっぱいです。しばらくしてからオンにしてください。';

  @override
  String get svcTheUpstreamQuotaCannotBeConfirmedOr =>
      '同期の利用枠が不明か上限に達しました。復旧後は自動再開するため再スキャンは不要です。';

  @override
  String get svcTheUpstreamServiceIsUnavailableTheTask =>
      '現在筐体の成績を取得できません。復旧後に自動再開するため、再設定は不要です。';

  @override
  String get svcThisMorningSProcessingWindowHasEnded =>
      '本日の処理ウィンドウが終了しました。次回に継続します';

  @override
  String get svcTheUploadResultIsUncertainTheNext =>
      'アップロード結果が確定していません。次の回で確認してから処理します。';

  @override
  String get svcTheAutoSyncServiceIsUnavailableTry =>
      '自動同期サービスは現在利用できません。しばらくしてから再試行してください。';

  @override
  String svcSetUpTheSyncCredentialsForP0(String p0) {
    return '先に「自動同期」ページで$p0の個人 API キーを入力してください';
  }

  @override
  String svcSetUpYourP0AccountFirst(String p0) {
    return '先に$p0アカウントを設定してください';
  }

  @override
  String svcRefreshYourP0AccountDataBeforeUsing(String p0) {
    return 'クイック同期を使う前に$p0アカウントのデータを更新してください';
  }

  @override
  String get svcAWMCReportedSuccessWithoutAUserIdThe =>
      'AWMCは成功を返しましたがuserIdがないため、筐体の本人情報を保存していません';

  @override
  String get svcQuickSyncIsInProgressPleaseWait => 'クイック同期を実行中です。しばらくお待ちください。';

  @override
  String get svcUserCredentialsAreNotCachedEnterA =>
      'ユーザー認証情報が保存されていません。先にQRコードを入力して筐体の本人情報を連携してください。';

  @override
  String get svcUpdateTheSongLibraryBeforeUsingQuick =>
      'クイック同期を使う前に楽曲ライブラリを更新してください';

  @override
  String get svcNoValidScoresMatchedTheLocalSong =>
      '有効なスコアが端末の楽曲ライブラリと一致しなかったため、何もアップロードしていません';

  @override
  String svcTheAWMCGatewayIsUnavailableP0(String p0) {
    return 'AWMC 成績サービスに接続できません。$p0';
  }

  @override
  String get svcScorePagingWasAbnormalTheUpdateStopped =>
      'スコアのページ分割が異常なため、更新を中止しました';

  @override
  String get svcTheServerDoesNotOfferQuickSync =>
      'サーバーはまだクイック同期に対応していません。サーバーのプロキシを更新してください。';

  @override
  String get svcTheCurrentGatewayUpstreamCannotReadWithout =>
      '今回は筐体の成績取得にスキャンが必要です。通常の QR 同期を選んでください。';

  @override
  String svcQuickReadFailedP0(String p0) {
    return 'クイック読み込みに失敗しました：$p0';
  }

  @override
  String get svcTheAWMCGatewayReturnedAnInvalidScore =>
      '残りの筐体成績を取得できません。後でお試しください。';

  @override
  String get svcTheAWMCGatewayReturnedPagedResultsReading =>
      '筐体の成績が一部しか届かず読み取りを停止しました。後でお試しください。';

  @override
  String get svcNoValidScoresWereReadNothingWas =>
      '有効なスコアを読み込めなかったため、何もアップロードしていません';

  @override
  String svcCouldNotReadTheP0SongLibrary(String p0) {
    return '$p0の楽曲ライブラリを読み込めなかったため、スコアをアップロードしていません';
  }

  @override
  String svcTheP0SongLibraryIsEmptyNo(String p0) {
    return '$p0の楽曲ライブラリが空のため、スコアをアップロードしていません';
  }

  @override
  String svcCouldNotReadExistingP0ScoresSo(String p0) {
    return '$p0の既存スコアを読み込めなかったため、クイック同期を行っていません。先にこのソースのアカウント状態を確認してください。';
  }

  @override
  String svcP0ReturnedScoresInAnInvalidFormat(String p0) {
    return '$p0から返されたスコアの形式が無効なため、クイック同期を行っていません';
  }

  @override
  String svcP0ScoresAreMissingChartOrCombo(String p0) {
    return '$p0のスコアに譜面またはコンボ・シンクの項目がないため、クイック同期を行っていません';
  }

  @override
  String svcUploadToP0FailedHTTPP1Remaining(String p0, String p1) {
    return '$p0へのアップロードに失敗しました（HTTP $p1）。以降のバッチを停止しました。送信済みのバッチは反映されている可能性があります。';
  }

  @override
  String get svcThereAreNoFavoriteFoldersToExport =>
      'エクスポートできるお気に入りフォルダーがありません';

  @override
  String get svcChooseAChiffonMaiFavoritesFile => 'ChiffonMaiのお気に入りファイルを選択';

  @override
  String get svcCouldNotReadTheSelectedFile => '選択したファイルを読み込めませんでした';

  @override
  String svcFileNotFoundP0(String p0) {
    return 'ファイルが見つかりません：$p0';
  }

  @override
  String svcTheFavoritesFileIsTooLargeLimit(String p0) {
    return 'お気に入りファイルが大きすぎます（上限 $p0 MB）';
  }

  @override
  String get svcThisFileIsNotInTheChiffonMai =>
      'このファイルはChiffonMaiのお気に入り形式ではありません。\n（旧バージョンの.txtテキスト一覧には楽曲IDがないため復元できません。もう一度エクスポートしてください）';

  @override
  String get svcTheFileIsNotValidJSONAnd =>
      'ファイルの内容が正しいJSONではありません。破損している可能性があります';

  @override
  String svcTheFileFormatTagIsP0Not(String p0) {
    return 'ファイル形式の識別子は「$p0」で、ChiffonMaiのお気に入りファイルではありません';
  }

  @override
  String get svcTheFileContentCouldNotBeRecognized => 'ファイルの内容を認識できません';

  @override
  String get svcTheFileHasNoFavoritesData => 'ファイルにお気に入りのデータがありません';

  @override
  String get svcTheFileIsMissingTheFoldersField => 'ファイルにfolders項目がありません';

  @override
  String get svcTheFileIsEmpty => 'ファイルが空です';

  @override
  String get svcTheBackupExceedsThe50MBLimit =>
      'バックアップが50 MBの上限を超えています。カスタム譜面のアーカイブを減らしてから再試行してください。';

  @override
  String svcTheBackupFileIsTooLargeLimit(String p0) {
    return 'バックアップファイルが大きすぎます（上限 $p0 MB）';
  }

  @override
  String get svcInvalidBackupFileMissingTheDataField =>
      '無効なバックアップファイルです：data項目がありません';

  @override
  String get svcInvalidBackupFileMissingTheVersionField =>
      '無効なバックアップファイルです：version項目がありません';

  @override
  String get svcUnsupportedBackupVersionOrAppFormat =>
      '対応していないバックアップのバージョンまたはアプリ形式です';

  @override
  String get svcTheBackupFileIsEmptyThereIs => 'バックアップファイルが空のため、復元するデータがありません';

  @override
  String get svcADataRestoreIsAlreadyInProgress => 'データの復元はすでに実行中です';

  @override
  String get svcSecureCredentialsHaveNotFinishedMigratingTry =>
      '安全な認証情報の移行がまだ完了していません。しばらくしてから復元を再試行してください。';

  @override
  String get svcCouldNotClearTheOldSettings => '古い設定を消去できませんでした';

  @override
  String svcCouldNotWriteTheBackupSettingP0(String p0) {
    return 'バックアップ設定を書き込めませんでした：$p0';
  }

  @override
  String get svcTheBackupHasNoUserSettingsTo =>
      'バックアップに復元できるユーザー設定がないため、現在のデータを残しました';

  @override
  String get svcSignInAndLinkYourDivingFish => '先にログインして水魚のQQを連携してください';

  @override
  String get svcTheCurrentDivingFishUserHasNo =>
      '現在の水魚ユーザーにはプレイデータがありません。先にデータを更新してください。';

  @override
  String get svcNoPlayDataWasFoundForThis =>
      'このフレンドのプレイデータが見つかりません。QQ番号が正しいか確認してください。';

  @override
  String get svcAddYourAWMCNETQQNumberIn =>
      '先に「連携と認証の管理」でAWMCフォーラムOAuth連携を完了してください';

  @override
  String get svcSignInToYourLXNSAccountFirst => '先に落雪アカウントにログインしてください';

  @override
  String get svcCouldNotReadYourLXNSScoresTry =>
      'あなたの落雪スコアを読み込めませんでした。しばらくしてから再試行してください。';

  @override
  String get svcTheSongLibraryHasNotLoadedYet =>
      '楽曲ライブラリがまだ読み込まれていません。しばらくしてから再試行してください。';

  @override
  String get svcTheFriendCodeMustContainOnlyDigits =>
      'フレンドコードは数字のみです。確認して再試行してください。';

  @override
  String svcCouldNotLookUpTheFriendS(String p0) {
    return 'フレンドのスコアを取得できませんでした（HTTP $p0）';
  }

  @override
  String get svcNoLXNSScoresForThisFriendThey =>
      'このフレンドの落雪スコアがありません。フレンドがChiffonMaiのランキングに参加し、データを更新している必要があります。';

  @override
  String get svcChooseAtLeastOneResultScreenImage => '先にリザルト画面の画像を1枚以上選択してください';

  @override
  String svcUpToP0ImagesCanBeRecognized(String p0, String p1) {
    return '一度に認識できるのは$p0枚までです（現在$p1枚選択中）';
  }

  @override
  String svcP0ExceedsThe8MiBLimitP1(String p0, String p1) {
    return '$p0は8 MiBの上限を超えています（$p1 MiB）';
  }

  @override
  String get svcNotSignedInToMaimaiScoreHub2 =>
      'maimai Score Hubにログインしていないため、この認識サービスは使えません';

  @override
  String svcNoImagesOrTooManyImagesP0(String p0) {
    return '画像がないか、枚数が上限を超えています$p0';
  }

  @override
  String get svcYourSignInHasExpiredSignIn =>
      'ログイン状態の有効期限が切れました。maimai Score Hubにもう一度ログインしてください。';

  @override
  String get svcAnImageExceedsThe8MiBLimit => '8 MiBの上限を超える画像があります';

  @override
  String get svcUnsupportedImageFormatOnlyJPEGPNGWebP =>
      '対応していない画像形式です（JPEG / PNG / WebPのみ）';

  @override
  String get svcTheOCRServiceReturnedAResultThat => 'OCRサービスが解析できない結果を返しました';

  @override
  String get svcTheOCRServiceIsUnavailableTryAgain =>
      'OCRサービスは現在利用できません。しばらくしてから再試行してください。';

  @override
  String get svcOCRRecognitionTimedOutTryAgainLater =>
      'OCR認識がタイムアウトしました。しばらくしてから再試行してください。';

  @override
  String svcRecognitionFailedHTTPP0P1(String p0, String p1) {
    return '認識に失敗しました（HTTP $p0）$p1';
  }

  @override
  String get svcAccountDataIsUpdatingTryAgainWhen =>
      'アカウントデータを更新中です。完了してから再試行してください。';

  @override
  String get svcCouldNotSaveAccountRecoveryInformation =>
      'アカウントの復元情報を保存できませんでした';

  @override
  String get svcTheAccountChangedSoTheDataRefresh =>
      'アカウントが切り替わったため、今回の同期後のデータ更新をスキップしました';

  @override
  String get svcTheReturnedDataBelongsToAnotherAccount =>
      '返されたデータは別のアカウントのものなので、今回の自動更新を取り消しました';

  @override
  String get svcCouldNotRollBackTheAccountArchive => 'アカウントの保存データを元に戻せませんでした';

  @override
  String get svcCouldNotIdentifyTheAccountToRestore => '復元するアカウントを特定できませんでした';

  @override
  String get svcCouldNotSaveHistoryMigrationInformation => '履歴の移行情報を保存できませんでした';

  @override
  String get svcUserFilesExceedTheBackupSizeLimit =>
      'ユーザーファイルがバックアップの容量上限を超えています。カスタム譜面のアーカイブを減らしてから再試行してください。';

  @override
  String get svcTheUserFilesInTheBackupHave => 'バックアップ内のユーザーファイルの形式が無効です';

  @override
  String get svcInvalidUserFileEntry => 'ユーザーファイルの項目が無効です';

  @override
  String get svcInvalidUserFilePath => 'ユーザーファイルのパスが無効です';

  @override
  String get svcInvalidUserFileContent => 'ユーザーファイルの内容が無効です';

  @override
  String get svcUserFilesExceedTheBackupSizeLimit2 =>
      'ユーザーファイルがバックアップの容量上限を超えています';

  @override
  String get svcTheUserFileFolderCannotBeA => 'ユーザーファイルのフォルダーをシンボリックリンクにはできません';

  @override
  String get svcUserFilesCannotBeSymbolicLinks => 'ユーザーファイルをシンボリックリンクにはできません';

  @override
  String get svcCouldNotWriteTheAccountArchive => 'アカウントの保存データを書き込めませんでした';

  @override
  String get svcTheAccountArchiveHasAnInvalidFormat => 'アカウントの保存データの形式が無効です';

  @override
  String get svcCouldNotRestoreTheAccountArchive => 'アカウントの保存データを復元できませんでした';

  @override
  String svcRefreshTheTargetP0AccountSData(String p0) {
    return 'その連携アカウントのコンボ・シンクの記録を残すため、先に$p0の対象アカウントのデータを更新してください';
  }

  @override
  String svcTheP0ScoreCacheIsInvalidRefresh(String p0) {
    return '$p0のスコアキャッシュが無効です。先にデータを更新してください。';
  }

  @override
  String svcLoadedP0FromTheLocalCache(String p0) {
    return 'ローカルキャッシュから$p0を読み込みました';
  }

  @override
  String get svcAudio => '音声';

  @override
  String get svcAudioFile => '音声ファイル';

  @override
  String svcDownloadingP0(String p0) {
    return '$p0をダウンロード中…';
  }

  @override
  String get svcTheResponseIsNotAMediaFile => '応答はメディアファイルではありません';

  @override
  String get svcTheMediaFileIsIncompleteOrHas => 'メディアファイルが不完全か形式が無効です';

  @override
  String get svcFileCached => 'ファイルをキャッシュしました';

  @override
  String svcMediaDownloadFailedP0(String p0) {
    return 'メディアのダウンロードに失敗しました：$p0';
  }

  @override
  String svcP0AddedP1UpdatedP2SkippedP3(
      String p0, String p1, String p2, String p3) {
    return '追加 $p0 件 · 更新 $p1 件 · スキップ $p2 件（筐体全体 $p3 件）';
  }

  @override
  String get svcTheAWMCNETScoreImportTokenHas =>
      'AWMC NETのスコアインポートトークンがまだ設定されていません';

  @override
  String get svcPasteOrScanTheCabinetSignIn =>
      '先に筐体のログイン用QRコードを貼り付けるかスキャンしてください';

  @override
  String svcRefusedARequestToANonAWMC(String p0) {
    return 'AWMC NET以外のアドレスへのリクエストを拒否しました：$p0';
  }

  @override
  String svcImportTimedOutAfterP0SecondsLarge(String p0) {
    return 'インポートがタイムアウトしました（$p0秒待機）。筐体のデータが多いと時間がかかります。しばらくしてから再試行してください。';
  }

  @override
  String svcCouldNotConnectToAWMCNETP0(String p0) {
    return 'AWMC NETに接続できませんでした：$p0';
  }

  @override
  String get svcAWMCNETReturnedUnrecognizedData => 'AWMC NETが認識できないデータを返しました';

  @override
  String svcCouldNotParseTheAWMCNETResponse(String p0) {
    return 'AWMC NETの応答を解析できませんでした：$p0';
  }

  @override
  String get svcTheAWMCNETImportTokenIsInvalid2 =>
      'AWMC NETのインポートトークンが無効です。net.wmc.pubの設定ページ最下部で再生成してください。';

  @override
  String get svcTheAWMCNETImportTokenIsMissing => 'AWMC NETのインポートトークンがありません';

  @override
  String get svcTheCabinetQRCodeIsInvalidOr =>
      '筐体のQRコードが無効か期限切れです。公式アカウントまたは筐体で取得し直してから再試行してください。';

  @override
  String svcAWMCNETRejectedTheRequestP0(String p0) {
    return 'AWMC NETがリクエストを拒否しました：$p0';
  }

  @override
  String get svcInvalidParameters => 'パラメーターが不正です';

  @override
  String svcTooManyAWMCNETRequestsTryAgain(String p0) {
    return '現在、AWMC の成績照会は制限されています。\n$p0';
  }

  @override
  String svcAWMCNETChimeUserReadFailed(String p0) {
    return '筐体のスコアを取得できませんでした：Chimeがユーザーを取得できません（コード3002、HTTP $p0）。新しいQRコードで再試行してください。解決しない場合は時間をおくか、連携済みの筐体IDでクイック同期をお試しください。';
  }

  @override
  String svcAWMCNETServerErrorHTTPP0Try(String p0) {
    return 'AWMC NETのサーバーでエラーが発生しました（HTTP $p0）。しばらくしてから再試行してください。';
  }

  @override
  String svcAWMCNETReturnedHTTPP0(String p0) {
    return 'AWMC NETがHTTP $p0を返しました';
  }

  @override
  String get svcNoDivingFishImportTokenYetSign =>
      '水魚の Import-Token が未保存です。水魚サイトのプロフィール編集からコピーし、個人キー設定に保存してください。';

  @override
  String svcCouldNotConnectToDivingFishP0(String p0) {
    return '水魚に接続できませんでした：$p0';
  }

  @override
  String get svcTheImportTokenIsWrongOrThe =>
      'インポートトークンが誤っているか、リクエストの形式が正しくありません';

  @override
  String get svcYourSignInIsInvalidSignIn => 'ログイン状態が無効です。水魚にもう一度ログインしてください。';

  @override
  String svcSyncFailedHTTPP0P1(String p0, String p1) {
    return '同期に失敗しました（HTTP $p0）$p1';
  }

  @override
  String get svcDivingFishDidNotAcceptThisScore =>
      '水魚はこのスコアを受け付けませんでした（楽曲が一致しないか、その難易度が存在しません）。曲名と難易度を確認してください。';

  @override
  String get svcUTAGEChartsCannotBeSyncedLXNSDifficulty =>
      '宴譜面は同期できません：落雪の難易度インデックスは宴に対応していません';

  @override
  String svcDifficultyIndexP0IsOutsideTheLXNS(String p0) {
    return '難易度インデックス$p0は落雪の範囲（0–4）外です';
  }

  @override
  String get svcYourLXNSAccountIsNotAuthorizedComplete =>
      '落雪アカウントが未認証です。「マイページ → アカウントと認証 → 連携と認証の管理」で落雪ワンタップ OAuth 認可を行うか、自動同期で個人 API キーを保存してください。';

  @override
  String svcCouldNotConnectToLXNSP0(String p0) {
    return '落雪に接続できませんでした：$p0';
  }

  @override
  String get svcLXNSAuthorizationExpiredOrTheKeyIs =>
      '落雪の認証が切れたか、キーが無効です。もう一度認証するかキーを貼り付けてください。';

  @override
  String get svcLXNSRejectedThisWriteInsufficientPermissions =>
      '落雪がこの書き込みを拒否しました（権限不足）';

  @override
  String get svcLXNSReturnedAnUnexpectedFormatDataIs => '落雪の応答形式が異常です：dataが空です';

  @override
  String get svcLXNSReturnedAnUnexpectedFormatData0 =>
      '落雪の応答形式が異常です：data[0]がオブジェクトではありません';

  @override
  String get svcThisUserHasNotAuthorizedTheApp =>
      'このユーザーはまだアプリを認可していません。連携を完了してから再試行してください。';

  @override
  String get svcAuthenticationFailedTryAgain => '認証に失敗しました。再試行してください。';

  @override
  String get svcNoPermissionToAccessThisUserS => 'このユーザーのデータにアクセスする権限がありません';

  @override
  String get svcTodaySQueryLimitHasBeenReached =>
      '本日の問い合わせ回数の上限に達しました。しばらくしてから再試行してください。';

  @override
  String svcRequestFailedStatusCodeP0(String p0) {
    return 'リクエストに失敗しました（ステータスコード $p0）';
  }

  @override
  String get svcConnectionCancelled => '接続をキャンセルしました';

  @override
  String get svcDisconnectedReconnectAndTryAgain =>
      '接続が切れました。再接続してから再試行してください。';

  @override
  String get svcDisconnectedTheCoverReadyStatusWasNot =>
      '接続が切れたため、ジャケットの準備状態を送信できませんでした';

  @override
  String get svcDisconnectedThisGuessWasNotSubmittedReconnect =>
      '接続が切れたため、今回の回答は送信されていません。再接続してから再試行してください。';

  @override
  String get svcDisconnectedReconnectBeforeLeavingTheRoom =>
      '接続が切れました。再接続してからルームを退出してください。';

  @override
  String get svcEnterAQQNumber => 'QQ番号を入力してください';

  @override
  String svcAWMCNETQueryTimedOutP0S(String p0) {
    return 'AWMC NETの問い合わせがタイムアウトしました（$p0秒）。ネットワークを確認して再試行してください。';
  }

  @override
  String svcAWMCNETConnectionFailedP0(String p0) {
    return 'AWMC NETへの接続に失敗しました：$p0';
  }

  @override
  String svcAWMCNETReturnedDataThatCouldNot(String p0) {
    return 'AWMC NETが解析できないデータを返しました：$p0';
  }

  @override
  String get svcAWMCNETReturnedAnUnrecognizedDataStructure =>
      'AWMC NETが認識できないデータ構造を返しました（recordsがありません）';

  @override
  String svcAWMCNETHasNoDataForQQ(String p0) {
    return 'AWMC NETにQQ $p0のデータがありません。\nこのQQがnet.wmc.pubで連携され、スコアをアップロード済みか確認してください。';
  }

  @override
  String svcTheAWMCNETDeveloperKeyIsInvalid(String p0) {
    return 'AWMC NETの開発者キーが無効か期限切れです（HTTP $p0）';
  }

  @override
  String svcAWMCNETReturnedAnUnknownStatusHTTP(String p0, String p1) {
    return 'AWMC NETが不明なステータスを返しました：HTTP $p0$p1';
  }

  @override
  String svcInvalidQQNumber512DigitsExpected(String p0) {
    return 'QQ番号の形式が正しくありません（5～12桁の数字）：$p0';
  }

  @override
  String svcAWMCNETHasNoDataForQQ2(String p0) {
    return 'AWMC NETにQQ $p0のデータがありません（net.wmc.pubで連携され、スコアをアップロード済みか確認してください）';
  }

  @override
  String get svcAWMCNETRejectedTheRequestDaysIs =>
      'AWMC NETがリクエストを拒否しました：daysが範囲外です（1～365）';

  @override
  String svcAWMCNETReturnedJSONThatCouldNot(String p0) {
    return 'AWMC NETが解析できないJSONを返しました：$p0';
  }

  @override
  String get svcTheAWMCNETResponseHasNoPoints => 'AWMC NETの応答にpoints配列がありません';

  @override
  String svcP0MsOfflineMode(String p0) {
    return '$p0 ms（オフラインモード）';
  }

  @override
  String get svcLoadingTheSongAliasDatabase => '楽曲の別名データベースを読み込み中...';

  @override
  String get svcInitializingTheMaidataManager => 'maidataマネージャーを初期化中...';

  @override
  String get svcFetchingAllMaidataTheFirstLoadMay =>
      'すべてのmaidataを取得中...\n（初回は時間がかかる場合があります。しばらくお待ちください）';

  @override
  String get svcLoadingMaidataFromCache => 'キャッシュからmaidataを読み込み中...';

  @override
  String get svcSyncingSongInfoAndDifficultyData => '楽曲情報と難易度データを同期中...';

  @override
  String get svcLoadingCollectiblesTagsSongsKnowledgeBaseAnd =>
      'コレクション、タグ、楽曲、ナレッジベースなどのデータを読み込み中...';

  @override
  String get svcBuildingSongMappings => '楽曲の対応関係を作成中...';

  @override
  String get svcTheExportCanvasIsNotReady => 'エクスポート用キャンバスの準備ができていません';

  @override
  String get svcDiscoveringBaseMaidata => '基本のmaidataを検出中…';

  @override
  String svcFetchingMaidataP0P1(String p0, String p1) {
    return 'maidataを取得中：$p0/$p1';
  }

  @override
  String svcFoundP0MaidataFiles(String p0) {
    return '$p0件のmaidataを検出しました';
  }

  @override
  String get svcTheLogWasExportedAutomaticallyYouCan =>
      'ログは自動でエクスポートされました。開発者に送って調査に使えます。';

  @override
  String get svcLogExportFailedYouCanExportIt =>
      'ログのエクスポートに失敗しました。「ログを出力」から手動でエクスポートできます。';

  @override
  String get svcTheGatewayCouldNotReachItsOrigin =>
      'AWMC から結果を取得できません。後でご確認ください。';

  @override
  String svcRequestFailedP0(String p0) {
    return 'リクエストに失敗しました：$p0';
  }

  @override
  String get svcSuccess => '成功';

  @override
  String get svcTheServerHasNoAWMCDeveloperKey =>
      'AWMC 成績サービスの設定が未完了です。開発者にご報告ください。端末設定の変更は不要です。';

  @override
  String get svcHTTP401TokenMissingOrInvalid =>
      'AWMC が今回のリクエストを確認できませんでした。後でお試しください。';

  @override
  String get svcHTTP403InsufficientBalanceRedeemTokensIn =>
      'AWMC が今回のリクエストを処理できませんでした。後でお試しください。';

  @override
  String svcHTTPP0TheGatewayOrUpstreamFailed(String p0) {
    return 'AWMC から結果を取得できません（$p0）';
  }

  @override
  String get svcCouldNotReadTheRefreshSettingsRefresh =>
      '更新設定を読み込めませんでした。手動でデータを更新してください。';

  @override
  String get svcTheRefreshSourceDiffersFromTheSync =>
      '更新元が同期先と異なるため、自動更新をスキップしました';

  @override
  String get svcTheRefreshAccountDiffersFromTheSync =>
      '更新するアカウントが同期先と異なるため、自動更新をスキップしました';

  @override
  String get svcTheAccountOrSyncCredentialsChangedAutomatic =>
      'アカウントまたは同期の認証情報が変わったため、自動更新をスキップしました';

  @override
  String get svcCouldNotLoadTheGateListRight => '扉の一覧を現在読み込めません';

  @override
  String get svcCouldNotLoadTheGuideRightNow => '攻略を現在読み込めません';

  @override
  String get svcTheGuideDataDoesNotMatch => '攻略データが一致しません';

  @override
  String get svcReadAndAcceptTheUserAgreementAnd =>
      '先に利用規約とプライバシーポリシーを読んで同意してください';

  @override
  String get svcCouldNotSaveTheOnboardingConfirmationTry =>
      'ガイドの確認記録を保存できませんでした。再試行してください。';

  @override
  String get svcCreatingTheRoomTimedOutCheckYour =>
      'ルームの作成がタイムアウトしました。接続を確認して再試行してください。';

  @override
  String get svcJoiningTheRoomTimedOutCheckThe =>
      'ルームへの参加がタイムアウトしました。ルームコードとネットワークを確認してください。';

  @override
  String svcCouldNotLoadReleaseDataP0(String p0) {
    return '配信データを読み込めませんでした（$p0）';
  }

  @override
  String get svcInvalidReleaseData => '配信データが無効です';

  @override
  String get svcInvalidFriendLinkDataFormat => 'リンク集のデータ形式が正しくありません';

  @override
  String get svcSaveFailed => '保存に失敗しました';

  @override
  String svcCouldNotParseTheRecognitionResultJSON(String p0) {
    return '認識結果のJSONを解析できませんでした：$p0';
  }

  @override
  String svcRecognitionRequestFailedP0(String p0) {
    return '認識リクエストに失敗しました：$p0';
  }

  @override
  String get gainBelowS => 'S未満';

  @override
  String gainRaiseTo(String p0) {
    return '$p0へ到達';
  }

  @override
  String gainWithinGrade(String p0) {
    return '$p0内でスコアアップ';
  }

  @override
  String gainBasisMember(String p0, String p1, String p2, String p3) {
    return '$p0；$p1内の単曲RA $p2→$p3';
  }

  @override
  String gainBasisReplace(
      String p0, String p1, String p2, String p3, String p4) {
    return '$p0；RA $p1で$p2最下位の「$p3」（RA $p4）と入れ替わり';
  }

  @override
  String gainBasisFill(String p0, String p1, String p2) {
    return '$p0；RA $p1で$p2の空き枠に入る';
  }

  @override
  String gainNetGainReason(String p0, String p1) {
    return '単独での純増 +$p0（$p1）';
  }

  @override
  String gainExploreReason(String p0, String p1) {
    return '同じ定数帯での自己ベストの中央値 $p0% · 単独での純増 +$p1（条件付きの推定で、次回の成功率ではありません）';
  }

  @override
  String gainAlternativeChallenge(String p0, String p1) {
    return '；チャレンジ候補 $p0%（単独での純増 +$p1、堅実目標とは合算しません）';
  }

  @override
  String gainFillNoteExhausted(String p0) {
    return '未表示の対象候補 $p0件、すべて表示済み';
  }

  @override
  String gainFillNoteFiltered(String p0) {
    return '未表示の対象候補 $p0件、残りはフィードバックや条件で除外';
  }

  @override
  String get accountAuthorizeLXNS => 'LXNS アカウント認証';

  @override
  String get accountLinkAWMC => 'AWMC NET アカウントを連携';

  @override
  String get accountSwitchCachedSubtitle => 'ローカルキャッシュでデータソースとプレイヤーを切り替え';

  @override
  String get accountAuthorizeLXNSSubtitle => 'LXNS の成績読み取り認証を管理';

  @override
  String get accountLinkAWMCSubtitle => 'AWMC フォーラム OAuth でスコア照会アカウントを連携';

  @override
  String get accountCabinetIdentitySubtitle => 'クイック同期で共有する筐体 ID を連携';

  @override
  String get accountAuthorizeLXNSFirst =>
      '「マイページ → アカウントと認証 → 連携と認証の管理」で落雪を認証してください。';

  @override
  String get accountLinkAWMCFirst =>
      '「マイページ → アカウントと認証 → 連携と認証の管理」で AWMC NET の QQ ID を設定してください。';

  @override
  String get accountConfigurationSaved => 'アカウント設定を保存しました。データを更新すると成績が反映されます。';

  @override
  String get accountAuthorizationFailed =>
      '認証または保存に失敗しました。再認証する前に連携状態を確認してください。';

  @override
  String get accountLXNSAuthorized => 'LXNS アカウント認証済み';

  @override
  String get accountLXNSAuthorizedSubtitle => '認証済みです。成績を更新できます。タップして再認証します。';

  @override
  String get accountAWMCLinked => 'AWMC NET アカウント連携済み';

  @override
  String accountAWMCLinkedSubtitle(String qq) {
    return '連携済み QQ：$qq。タップしてアカウントを変更します。';
  }

  @override
  String get accountCabinetLinkedSubtitle => 'クイック同期用 ID を保存済みです。タップして再連携します。';

  @override
  String get accountBindingManage => '連携と認証の管理';

  @override
  String get accountBindingManageSubtitle => '各データソースのログイン・認証・連携を管理';

  @override
  String get accountBindingScoreHub => 'maimai Score Hub';

  @override
  String get accountBindingDivingFish => '水魚';

  @override
  String get accountBindingLxns => '落雪';

  @override
  String get accountBindingAwmc => 'AWMC NET';

  @override
  String get accountBindingCabinet => '筐体 ID';

  @override
  String get accountBindingSignedIn => 'ログイン済み';

  @override
  String get accountBindingSignedOut => '未ログイン';

  @override
  String get accountBindingAuthorized => '認証済み';

  @override
  String get accountBindingUnauthorized => '未認証';

  @override
  String get accountBindingLinked => '連携済み';

  @override
  String get accountBindingUnlinked => '未連携';

  @override
  String get accountBindingDivingFishAuth => '水魚認証';

  @override
  String get accountBindingUnknown => '不明';

  @override
  String get accountBindingRecheck => '再確認';

  @override
  String get syncDialogMode => '同期方法';

  @override
  String get syncDialogQrCode => '筐体 QR コード';

  @override
  String get languageTranslationDisclaimer =>
      '簡体字中国語以外の表示は翻訳であり、不正確または不自然な表現を含む場合があります。意味が異なる場合は簡体字中国語の表記が優先されます。楽曲情報、サーバーからの原文、ユーザーのコンテンツは翻訳されません。翻訳の問題は「フィードバックセンター」からお知らせください。';

  @override
  String get accountSwitchSaved => 'アカウント保存済み';

  @override
  String get accountSwitchNotSaved => 'アカウント未保存';

  @override
  String get accountSwitchCurrent => '使用中';

  @override
  String get customTagTitle => 'カスタムタグ';

  @override
  String get customTagFeatureSubtitle => '名前・色・譜面を自由に決めたタグ。タグ絞り込みや統計で使えます';

  @override
  String get customTagGroupName => 'カスタム';

  @override
  String get customTagIntro =>
      'カスタムタグは譜面タグと同様に、楽曲検索のタグ絞り込み、譜面詳細、Best50・お気に入りのタグ統計、個性化 Best50 の「タグ50」に表示されます。この端末にのみ保存され、データバックアップに含まれます。';

  @override
  String get customTagCreate => '新規タグ';

  @override
  String get customTagEdit => 'タグを編集';

  @override
  String get customTagName => 'タグ名';

  @override
  String get customTagColor => 'タグの色';

  @override
  String get customTagHue => '色相';

  @override
  String get customTagPreview => 'プレビュー';

  @override
  String get customTagNameRequired => 'タグ名を入力してください';

  @override
  String get customTagNameDuplicate => '同じ名前のタグがあります';

  @override
  String get customTagSaveFailed => 'タグを保存できません。名前を控え、空き容量を確認してから保存し直してください。';

  @override
  String get customTagForChart => 'この譜面のカスタムタグ';

  @override
  String get customTagEmpty => 'カスタムタグはまだありません。まず作成しましょう。';

  @override
  String get customTagAddToChart => 'カスタムタグを追加';

  @override
  String get customTagManage => '管理';

  @override
  String get customTagSearchHint => '曲名・別名・アーティスト・ID で検索';

  @override
  String get customTagNoSongs => '楽曲が見つかりません';

  @override
  String get customTagChooseDifficulties => '難易度を選択';

  @override
  String get customTagAddCharts => '譜面を追加';

  @override
  String get customTagRemoveChart => 'このタグから外す';

  @override
  String get customTagDelete => '削除';

  @override
  String get customTagDeleteTitle => 'タグを削除';

  @override
  String customTagChartCount(int count) {
    return '$count 譜面';
  }

  @override
  String customTagDeleteMessage(String name) {
    return '「$name」を削除すると、すべての譜面から外れ、元に戻せません。';
  }

  @override
  String accountSwitchCurrentLabel(String name) {
    return '現在：$name';
  }

  @override
  String customTagMarked(String name) {
    return '$name（カスタム）';
  }

  @override
  String get chartCodeFont => 'コードフォント';

  @override
  String get chartCodeSyntaxHighlight => '構文のハイライト';

  @override
  String get chartCodeHighlightSaveFailed => '構文ハイライトの設定を保存できませんでした';

  @override
  String get historyDateRange => '日付範囲';

  @override
  String get historyLatestRecord => '範囲内の最新記録';

  @override
  String get songDurationRanking => '楽曲の長さランキング';

  @override
  String get songDurationRankingDescription => '中国版の楽曲を参考再生時間で並べ替え、同じ楽曲は1回のみ掲載';

  @override
  String get songDurationLongestFirst => '長い順';

  @override
  String get songDurationShortestFirst => '短い順';

  @override
  String get chartCodeFontDefault => 'デフォルト';

  @override
  String get chartCodeFontSaveFailed => 'フォントは変更しましたが、選択を保存できませんでした';

  @override
  String get ratingSegmentTitle => 'レート上昇余地と対照表の区切り';

  @override
  String get ratingSegmentStandard => '標準';

  @override
  String get ratingSegmentDetailed => '詳細';

  @override
  String get ratingSegmentStandardHint => '各ランクに対応する達成率の区切りのみ表示します。';

  @override
  String get ratingSegmentDetailedHint =>
      'ランクの区切りに加えて、Rating が 1 上がるごとに必要な達成率も表示します。';

  @override
  String get searchAvoidKeyboard => '検索エリアをキーボードの上に表示';

  @override
  String get searchAvoidKeyboardHint =>
      'ホーム検索・楽曲検索・海外版楽曲検索・スコア検索で、結果をキーボードの上まで最後までスクロールできます。背景は動きません。';

  @override
  String get arcadeTabInView => '表示範囲';

  @override
  String get arcadeTabFavorites => '保存済み';

  @override
  String get arcadeOpenNow => '営業中';

  @override
  String get arcadeClosedNow => '営業時間外';

  @override
  String get arcadeHoursUnknown => '営業時間不明';

  @override
  String arcadeClosesAt(String p0) {
    return '$p0 閉店';
  }

  @override
  String arcadeOpensAt(String p0) {
    return '$p0 開店';
  }

  @override
  String arcadeOpensTomorrowAt(String p0) {
    return '明日 $p0 開店';
  }

  @override
  String get arcadeClearFilters => '絞り込みを解除';

  @override
  String get arcadeRandomPick => 'ランダムに選ぶ';

  @override
  String get arcadeRandomEmpty => 'この範囲に選べるゲーセンがありません';

  @override
  String get arcadeZoomIn => '拡大';

  @override
  String get arcadeZoomOut => '縮小';

  @override
  String get arcadeResetNorth => '北を上にする';

  @override
  String get arcadeLocate => '現在地へ移動';

  @override
  String get arcadeRegions => '世界の分布';

  @override
  String get arcadeRegionCount => '国と地域';

  @override
  String get arcadeShopCount => 'ゲーセン';

  @override
  String get arcadeMachineCount => '筐体';

  @override
  String get arcadeDownloadData => 'ゲーセンデータをダウンロード';

  @override
  String get arcadeNoDataHint => 'ダウンロードするとオフラインでも閲覧できます。';

  @override
  String arcadeUpdating(String p0, String p1) {
    return '更新中 $p0 / $p1';
  }

  @override
  String get arcadeUpdateFailed => '更新に失敗しました。現在のデータを保持しています。';

  @override
  String get arcadeNoMatchTitle => '条件に合うゲーセンがありません';

  @override
  String get arcadeNoMatchHint => '条件を変えるか、地図を動かしてみてください。';

  @override
  String get arcadeNoFavoritesTitle => '保存したゲーセンはまだありません';

  @override
  String get arcadeNoFavoritesHint => 'よく行くゲーセンに星を付けるとここに表示されます。';

  @override
  String get arcadeNeedsUpdateToFavorite => '保存するには先にゲーセンデータを更新してください。';

  @override
  String get arcadeLegacyHint => 'データが旧形式です。更新すると保存や地下鉄情報が使えます。';

  @override
  String get arcadeNavigate => '経路案内';

  @override
  String get arcadeCopyAddress => '住所をコピー';

  @override
  String get arcadeViewOnNearcade => 'nearcade で見る';

  @override
  String get arcadeCouldNotOpenLink => 'リンクを開けませんでした';

  @override
  String get arcadeHours => '営業時間';

  @override
  String get arcadeEveryDay => '毎日';

  @override
  String get arcadeToday => '今日';

  @override
  String arcadeMetroWalk(String p0, String p1) {
    return '$p0駅 · 徒歩約 $p1 分';
  }

  @override
  String arcadeMetroStation(String p0) {
    return '$p0駅';
  }

  @override
  String get arcadeNote => 'メモ';

  @override
  String arcadeFromYou(String p0) {
    return 'ここから $p0';
  }

  @override
  String get arcadeFilterAction => '絞り込み';

  @override
  String get arcadeFilterSearchHint => '筐体を検索';

  @override
  String get arcadeFilterEmpty => '一致する筐体がありません';

  @override
  String get arcadeChooseMapApp => '地図アプリを選択';

  @override
  String get arcadeMapAmap => 'Amap（高徳地図）';

  @override
  String get arcadeMapBaidu => 'Baidu Maps';

  @override
  String get arcadeMapTencent => 'Tencent Maps';

  @override
  String get arcadeMapGoogle => 'Google マップ';

  @override
  String get arcadeMapApple => 'Apple マップ';

  @override
  String get arcadeMapOther => 'その他の地図アプリ';

  @override
  String get arcadeMapWeb => 'ブラウザで開く';

  @override
  String get communityTravelAppearance => 'つあーメンバーとパートナー';

  @override
  String get communityTravelLocalNote => '簡易プロフィールを公開すると、つあーメンバーとパートナーも表示されます。';

  @override
  String get communityTravelLeader => 'リーダー';

  @override
  String communityTravelSlot(int slot) {
    return 'メンバー $slot';
  }

  @override
  String get communityTravelSwap => '配置を入れ替え';

  @override
  String get communityTravelSetLeader => 'リーダーにする';

  @override
  String get communityTravelEditLevel => 'レベルと覚醒を編集';

  @override
  String get communityTravelSuperCount => '超覚醒回数';

  @override
  String communityTravelSuperBadge(int count) {
    return '超覚醒 ×$count';
  }

  @override
  String communityTravelStars(int count) {
    return '覚醒 $count 回';
  }

  @override
  String communityTravelIntegerRange(int min, int max) {
    return '$min～$max の整数を入力してください';
  }

  @override
  String get communityTravelSearch => 'キャラクター名またはIDで検索';

  @override
  String get cabinetAppearanceSync => '筐体の装飾を同期';

  @override
  String get cabinetAppearanceSubtitle => 'QR コードで筐体で使用中の装飾を取得';

  @override
  String get cabinetAppearanceCheckingCloud => 'クラウドの装飾を確認しています…';

  @override
  String get cabinetAppearanceSignIn =>
      'コミュニティ装飾をクラウドに保存するには、現在のアカウントでログインまたは本人確認してください。';

  @override
  String get cabinetAppearanceCouldNotCheckCloud =>
      'クラウドの装飾を確認できませんでした。しばらくしてからお試しください。';

  @override
  String get cabinetAppearanceQrHint =>
      '装飾を取り込みたい maimai のログイン QR コードを読み取るか貼り付けてください。同期する前に取得した装飾を確認できます。';

  @override
  String get cabinetAppearanceRead => '装飾を取得';

  @override
  String get cabinetAppearanceReading => '筐体の装飾を取得しています…';

  @override
  String get cabinetAppearanceEmpty => '同期できる装飾が返されませんでした。';

  @override
  String get cabinetAppearanceReview => '筐体の装飾を確認';

  @override
  String get cabinetAppearanceCommunityOnly => 'このアプリのコミュニティ装飾専用';

  @override
  String get cabinetAppearanceNotice =>
      '確認すると、下に表示されたコミュニティ装飾が置き換わります。筐体データは変更されません。つあーメンバーのレベルと超覚醒回数は筐体から取得できないため、手動で設定してください。両方の値はコミュニティ装飾と一緒にクラウドに保存されます。';

  @override
  String get cabinetAppearanceKeepCurrent => '現在の設定を保持';

  @override
  String get cabinetAppearanceKeepTeam =>
      '有効で重複しない 5 人のつあーメンバーを取得できなかったため、アプリの編成を保持します。';

  @override
  String get cabinetAppearanceProgressDefaults =>
      '編成済みのメンバーは保存値を引き継ぎます。新しいメンバーはレベル 1、超覚醒 0 回から始まります。各メンバーの編集ボタンから値を変更できます。';

  @override
  String get cabinetAppearanceConfirm => '同期する';

  @override
  String get cabinetAppearanceSaving => 'コミュニティ装飾を保存しています…';

  @override
  String get cabinetAppearanceAccountChanged =>
      'アカウントが切り替わりました。同期画面を開き直してください。';

  @override
  String get cabinetAppearanceFailed =>
      '筐体の装飾を同期できません。アカウントと通信環境を確認してから再同期してください。';

  @override
  String get deleteAccountTitle => 'アカウントを削除';

  @override
  String get deleteAccountHero =>
      'ChiffonMai が保存したアカウントデータを削除します。Diving Fish・LXNS・AWMC NET のアカウント自体は各サイトに残ります。';

  @override
  String get deleteAccountAccountsHeader => '削除するアカウントデータ';

  @override
  String get deleteAccountEmpty => 'この端末に保存されたアカウントはありません。';

  @override
  String get deleteAccountWillDelete => '削除されるもの';

  @override
  String get deleteAccountLocal => '端末内のアカウント情報・ログイントークン・スコアキャッシュ';

  @override
  String get deleteAccountServer => 'ChiffonMai サーバー上のコメント・評価・ランキング記録（可能な範囲）';

  @override
  String get deleteAccountAutoSync => 'このアカウントの自動同期タスク';

  @override
  String get deleteAccountKeep => '残るもの';

  @override
  String get deleteAccountKeepExternal => '外部プラットフォーム上のアカウントとスコア';

  @override
  String get deleteAccountKeepLocal => 'テーマ・お気に入り・カスタムタグなどアカウント以外のデータ';

  @override
  String get deleteAccountExternalHint => '外部アカウントも削除する場合は各サイトで操作してください：';

  @override
  String get deleteAccountOpenFish => 'Diving Fish を開く';

  @override
  String get deleteAccountOpenLxns => 'LXNS を開く';

  @override
  String get deleteAccountOpenAwmc => 'AWMC NET を開く';

  @override
  String get deleteAccountBackupHint => '端末の記録を残す場合は先に「データバックアップ」で書き出してください。';

  @override
  String get deleteAccountButton => 'アカウントとデータを削除';

  @override
  String get deleteAccountConfirmTitle => '削除の確認';

  @override
  String get deleteAccountConfirmBody =>
      '端末内のアカウント・スコアキャッシュ・自動同期タスクが消え、元に戻せません。外部アカウントは影響を受けません。';

  @override
  String get deleteAccountProgressTitle => '削除中';

  @override
  String get deleteAccountProgressHint => 'この画面を開いたままお待ちください。完了後に結果を表示します。';

  @override
  String get deleteAccountResultTitle => '削除しました';

  @override
  String deleteAccountResultCounts(int p0, int p1, int p2) {
    return 'コメント $p0 件・評価 $p1 件・ランキング記録 $p2 件を削除しました。';
  }

  @override
  String get deleteAccountResultFailures => '以下は自動削除できませんでした。メールで申請できます：';

  @override
  String get deleteAccountEmailButton => 'メールで残りの削除を申請';

  @override
  String get deleteAccountEmailSubject => 'ChiffonMai アカウントデータ削除依頼';

  @override
  String get deleteAccountEmailIntro =>
      '次のアカウントの ChiffonMai サーバー側データを削除してください：';

  @override
  String get deleteAccountDone => '完了';

  @override
  String get deleteAccountNothing => '削除するアカウントはありません。';

  @override
  String get deleteAccountFailed =>
      '削除が完了していません。残っている内容を確認し、削除が必要な場合のみ続行してください。';

  @override
  String get commentReport => '通報';

  @override
  String get commentBlock => 'ブロック';

  @override
  String get commentBlocked => 'ブロック中';

  @override
  String get commentUnblock => 'ブロック解除';

  @override
  String get commentReportTitle => 'コメントを通報';

  @override
  String get commentReportHint =>
      '広告・暴言・ネタバレは禁止です。違反は管理者が削除します。理由を選んで送信すると、このコメントを添えたメールが開きます。';

  @override
  String get commentReasonAd => '広告・スパム';

  @override
  String get commentReasonAbuse => '暴言・荒らし';

  @override
  String get commentReasonSpoiler => 'ネタバレ';

  @override
  String get commentReasonOther => 'その他';

  @override
  String get commentReportSubmit => '通報を送信';

  @override
  String get commentReportCopied => '通報内容をコピーしました。連絡先メールへ送ってください。';

  @override
  String get commentBlockToast => 'このユーザーをブロックしました';

  @override
  String get commentUnblockToast => 'ブロックを解除しました';

  @override
  String get blockedUsersTitle => 'ブロックしたユーザー';

  @override
  String get blockedUsersEmpty => 'ブロックしたユーザーはいません。';

  @override
  String get blockedUsersHint => 'ブロックしたユーザーのコメントは一覧に表示されません。';

  @override
  String get blockedUsersEntry => 'ブロックしたユーザー';

  @override
  String get blockedUsersSection => 'コミュニティとコメント';

  @override
  String get featureDeleteAccount => 'アカウントを削除';

  @override
  String get featureDeleteAccountSubtitle => '端末のアカウント・スコアキャッシュ・サーバー記録を削除';

  @override
  String get awmcChartAnalysis => 'AWMC 譜面分析';

  @override
  String get awmcChartRatings => 'AWMC 譜面評価';

  @override
  String get awmcChartComments => 'AWMC コミュニティコメント';

  @override
  String get awmcChartCommunityScores => 'AWMC コミュニティスコア';

  @override
  String get awmcChartCorrections => 'AWMC 修正情報';

  @override
  String get awmcSampleCount => 'サンプル数';

  @override
  String get awmcSnapshot => '取得日時';

  @override
  String get awmcPlayableNotes => 'プレイ可能ノーツ数';

  @override
  String get awmcChartUnavailable =>
      'AWMC のデータを取得できません。通信環境を確認し、後で譜面を開き直してください。';

  @override
  String get awmcGrowthPoster => '成長ポスター';

  @override
  String get awmcGrowthDay => '日';

  @override
  String get awmcGrowthWeek => '週';

  @override
  String get awmcGrowthMonth => '月';

  @override
  String get awmcGrowthYear => '年';

  @override
  String get awmcImprovedCharts => '記録が向上した譜面';

  @override
  String get awmcLocalAliases => '端末内の別名';

  @override
  String get awmcLocalAliasHint => '別名は1行に1つ入力し、端末内に保存します';

  @override
  String get awmcLocalQuizzes => 'オフラインチャレンジ';

  @override
  String get awmcQuizEither => '難しい方を選ぶ';

  @override
  String get awmcQuizTwenty => '20の質問';

  @override
  String get awmcQuizTitleLength => '曲名の長さ';

  @override
  String get awmcQuizHarder => '最大譜面定数が高いのはどちらの曲ですか？';

  @override
  String get awmcQuizDeduction => '質問で候補を絞り、隠された曲を選びます。';

  @override
  String get awmcQuizQuestionsUsed => '使用した質問';

  @override
  String get awmcQuizAnswer => '答え';

  @override
  String get awmcUnlockCandidates => '解禁候補';

  @override
  String get awmcRivalProfile => 'ライバル情報';

  @override
  String get awmcRivalNoCombos => '筐体スコアにFC・FS情報は含まれません';

  @override
  String get awmcRivalIdHint => 'ライバルの筐体ID';

  @override
  String get awmcLocalMusicFallback => '端末の楽曲データを使用中';

  @override
  String get awmcNetSongHistory => 'AWMC NET のクラウド履歴';

  @override
  String get awmcNetViewSongHistory => 'クラウド履歴を見る';

  @override
  String get awmcNetSongHistoryHidden => 'このプロフィールは非公開か、存在しません。';

  @override
  String awmcNetSongRetryIn(String p0) {
    return 'リクエストが多すぎます。$p0 秒後に再試行できます。';
  }

  @override
  String get awmcNetUtageScore => 'AWMC NET のクラウドスコア';

  @override
  String get awmcScoreInsights => '成績分析';

  @override
  String get awmcScoreOverview => '成績概要';

  @override
  String get awmcChartCoverage => 'レベル達成率';

  @override
  String get awmcB50Audit => 'B50 ボーダー確認';

  @override
  String get awmcB50InList => 'B50 に採用';

  @override
  String get awmcCurrentConstants => '現在の譜面定数';

  @override
  String get awmcAuditConstants => '譜面定数のバージョン';

  @override
  String get awmcCurrentChartPools => 'B35/B15 は現在の曲区分を使用';

  @override
  String awmcHistoricalFallback(String p0) {
    return '履歴がない $p0 譜面に現在の定数を使用';
  }

  @override
  String get awmcInsightsNoCache => '先に曲一覧と成績を更新してください';

  @override
  String get awmcLocalScoreSnapshot => '端末に保存された公式譜面と成績で集計';

  @override
  String get awmcNoRecordCharts => '成績未記録の譜面';

  @override
  String awmcRaToEnter(String p0) {
    return '採用まであと $p0 Rating';
  }

  @override
  String get awmcCoopBest50 => '協力 B50';

  @override
  String get awmcSharedContribution => '両者同点';

  @override
  String get awmcPracticeTarget => '練習目標';

  @override
  String awmcPracticeRange(String p0, String p1) {
    return '目標は $p0% より上、$p1% 以下';
  }

  @override
  String get awmcCabinetTitle => 'プレイ地域・所持コレクション同期';

  @override
  String get awmcCabinetPreview => 'プロフィール';

  @override
  String get awmcOwnedItems => '所持アイテム';

  @override
  String get awmcPlayRegions => 'プレイ地域';

  @override
  String get awmcCheckCatalogPage => 'このページのアイテムを照合';

  @override
  String get awmcCatalogExists => 'AWMC 図鑑に登録済み';

  @override
  String get awmcCatalogMissing => 'AWMC 図鑑にありません';

  @override
  String get awmcCatalogCheckUnknown => '照合待ち';

  @override
  String get awmcWeaknessPrescription => '苦手傾向の処方箋';

  @override
  String get awmcWeaknessSubtitle => '同定数帯（±0.3）の自己平均達成率とキャッシュ済みタグを比較し練習譜面を提案';

  @override
  String get awmcWeaknessNoData => 'タグ付きのプレイ記録が不足しています（1タグあたり3譜面以上）';

  @override
  String awmcWeaknessStats(String p0, String p1, String p2) {
    return '$p0 譜面プレイ · 平均 $p1% · SSS $p2';
  }

  @override
  String get awmcUnplayed => '未プレイ';

  @override
  String get flowDivingFishReadAuthorizedNeedWriteReauth =>
      '読み取り権限のみ認可済みです。下の「再認可」を1回完了すると、Import-Token なしでルート1同期が使えます。';

  @override
  String get flowDivingFishWriteConsentRequiredMessage =>
      '水魚アカウントに書き込み権限がまだ付与されていません。ブラウザで再認可を完了してから再試行してください。';

  @override
  String get flowDivingFishWriteAuthDialogTitle => '水魚の書き込み認可が必要です';

  @override
  String get flowDivingFishWriteAuthDialogBody =>
      '水魚ルート1は公式 OAuth による Import-Token 不要の同期に対応しました。ブラウザで書き込み権限の認可を完了してから再試行してください。';

  @override
  String get flowDivingFishWriteAuthDialogBodyWithFallback =>
      '水魚ルート1は公式 OAuth による Import-Token 不要の同期に対応しました。書き込み認可を完了するか、保存済みの Import-Token を使用してください。';

  @override
  String get flowUseImportTokenFallback => 'Import-Token を使用';

  @override
  String get flowLuoXueRoute1AuthDialogTitle => 'LXNS アカウント認可が必要です';

  @override
  String get flowLuoXueRoute1AuthDialogBody =>
      'LXNS ルート1は個人 API キー不要の公式 OAuth 同期に対応しています。「マイページ → アカウントと連携 → 連携・認可管理」から LXNS 認可を完了してください。';

  @override
  String get flowNoDivingFishQqBoundHint =>
      '水魚アカウントに紐付けられた QQ 番号が見つかりません。「連携と認証の管理」で水魚 OAuth 認可を行い、水魚サイトで QQ が設定されているか確認してください。';

  @override
  String flowAWMCNETQQBoundP0(String p0) {
    return '紐付け済み QQ：$p0';
  }

  @override
  String get flowEnterAWMCNETQQNoTokenTitle => 'AWMC フォーラム OAuth で連携（Token 不要）';

  @override
  String get flowAWMCNETQQNoTokenHint =>
      'QQ メールを登録済みの AWMC フォーラムアカウントで認可すると自動連携されます。QQ 番号の手動入力やインポート Token は不要です。';

  @override
  String get flowQQSaved => 'QQ 番号を保存しました';

  @override
  String get flowDivingFishOAuthWriteChip => 'OAuth 読み書き';

  @override
  String get flowLXNSOAuthChip => 'OAuth 読み書き';

  @override
  String get flowMultiFishOAuthWriteMissingHint =>
      '先に水魚アカウントで書き込み権限を含む OAuth 認可を完了してください。';

  @override
  String get flowMultiLxnsOAuthMissingHint =>
      '「認証へ進む」から LXNS OAuth 認可を完了してください。';

  @override
  String get flowOneCabinetQRForAllSelectedRoute1 =>
      '選択したすべてのルート1同期先で 1 つの筐体 QR コードを共有します。';

  @override
  String get flowGoAuthorizeDivingFishWrite => '認証へ進む';

  @override
  String get flowRecheckAuthorizationStatus => '認証状態を再確認';

  @override
  String get flowChangePersonalApiKey => '個人 API キーを変更';

  @override
  String get flowClearPersonalApiKey => '個人 API キーを削除';

  @override
  String get flowClearPersonalApiKeyConfirm =>
      '保存されている落雪の個人 API キーを削除すると、落雪の自動同期が有効な場合は同時にオフになります。続行しますか？';

  @override
  String get displayModeTitle => '表示モード';

  @override
  String get displayModeStandard => '標準モード';

  @override
  String get displayModeSimple => 'シンプルモード';

  @override
  String get displayModeStandardHint => '5つのタブ、背景装飾、詳しい説明、アニメーションを表示します';

  @override
  String get displayModeSimpleHint =>
      '背景装飾・アニメーション・補足説明を省き、プレイの区分をまとめてコンパクトに表示します';

  @override
  String get simpleModeActiveHint => 'シンプルモード中';

  @override
  String get switchToStandardMode => '標準モードへ';

  @override
  String get simpleModeBackgroundHiddenHint =>
      'シンプルモードでは背景画像と装飾画像を非表示にし、標準モードに戻すと復元されます';

  @override
  String get simpleModeCoreFeatures => '主要機能';

  @override
  String simpleModeMoreFeatures(int count) {
    return 'その他の機能（$count）';
  }

  @override
  String get simpleModeMorePages => 'その他のページ';

  @override
  String get simpleModeDefaultShortcutsHint =>
      'デフォルトのショートカットを表示中です。星マークでカスタマイズできます';

  @override
  String get flowBest50EmptySlot => '記録なし';

  @override
  String get commentReportSubmitted => '通報を送信しました。ご協力ありがとうございます';

  @override
  String get commentReportAlreadySubmitted => 'このコメントはすでに通報済みです';

  @override
  String get rankingHideAnonymous => '匿名ユーザーを非表示';

  @override
  String get rankingHideAnonymousTotalHint => '匿名以外の全プレイヤーを表示中';

  @override
  String get rankingHideAnonymousTop100Hint => '匿名以外の上位100名を表示中';

  @override
  String get rankingHideAnonymousDisabledHint => '匿名ユーザーも表示中';

  @override
  String get best50TieSelectTitle => '末尾同点譜面の選択';

  @override
  String get best50TieSelectEntry => '末尾同点カスタム';

  @override
  String best50TieSelectSummary(String label, int total, int selected) {
    return '$label の同点 $total 曲から $selected 曲を選択';
  }

  @override
  String best50TieSelectDialogHint(int count, String label, int selected) {
    return '$label の同点譜面をちょうど $count 曲選んでください（$selected/$count）';
  }

  @override
  String get best50TieCustomizedBadge => 'カスタム';

  @override
  String get best50TieResetDefault => '初期設定に戻す';

  @override
  String best50TieSelectionFull(int count) {
    return '$count 曲選択済みです。他の譜面の選択を解除してください';
  }

  @override
  String get best50TieExportSectionTitle => '末尾同点譜面の構成';

  @override
  String best50TieExportSegmentSummary(
      String segment, String label, int selected, int total) {
    return '$segment · $label（$selected/$total）';
  }

  @override
  String get best50TieSelectAction => '選択';

  @override
  String get flowSearchLoadingQuotes => '読み込み中の名言を検索';

  @override
  String get flowNoMatchingLoadingQuotes => '一致する読み込み中の名言が見つかりません';

  @override
  String get songUnlockCondition => '解禁条件';

  @override
  String get songUnlockNone => '解禁不要';

  @override
  String get songUnlockRequired => '要解禁';

  @override
  String get songUnlockOpenKaleidGuide => 'KALEIDXSCOPE攻略を見る';

  @override
  String get favoriteManagerTitle => 'よく使う機能を管理';

  @override
  String get favoriteManagerSearchHint => '機能名や説明を検索';

  @override
  String favoriteManagerSelectedCount(int count) {
    return '$count件を登録済み';
  }

  @override
  String get favoriteManagerEmptyHint => 'ここをタップしてよく使う機能を管理';

  @override
  String get favoriteManagerOnlyFavorited => '登録済みのみ';

  @override
  String get hubGroupCatalogAndData => '図鑑・データ';

  @override
  String get hubGroupCatalogAndDataSubtitle => '更新カレンダー、コレクション、定数分析';

  @override
  String get hubGroupVersionAndConstant => 'バージョン・定数分析';

  @override
  String get hubGroupVersionAndConstantSubtitle => '中国版更新比較 · バージョン比較 · 定数分布';

  @override
  String get hubLibrarySearchHint => '楽曲・別名・譜面制作者・タグを検索';

  @override
  String get hubScoreBest50AndInsights => 'Best50・分析';

  @override
  String get hubScoreAllRankings => 'すべてのランキング';

  @override
  String get hubMoreActionsTooltip => '詳細と登録を表示';

  @override
  String get hubGroupAttendancePrep => '出勤の基本';

  @override
  String get hubGroupAttendancePrepSubtitle => 'お気に入り、次に遊ぶ曲、店舗マップ';

  @override
  String get hubGroupSongPicks => '選曲・おすすめ';

  @override
  String get hubGroupSongPicksSubtitle => '今日のおすすめ、レート上げ、条件別選曲';

  @override
  String get hubGroupMorePicks => 'その他の選曲・おすすめ';

  @override
  String get hubGroupMorePicksSubtitle => 'ランダム · ルーレット · タグ / 目標レート / 定数範囲';

  @override
  String get hubGroupArcadeMapsSubtitle => '中国音ゲーマップ · 世界ゲームセンターマップ';

  @override
  String get hubGroupSoloGuess => 'ソロ曲当てゲーム';

  @override
  String get hubGroupSoloGuessSubtitle => '文字・ジャケット・音声・譜面の全13モード';

  @override
  String get hubGroupGuessChallenge => '曲当てチャレンジ';

  @override
  String get hubGroupGuessChallengeSubtitle => 'ソロモード、マルチ対戦、ゲーム設定';

  @override
  String get hubPillNoClue => 'ヒントなし';

  @override
  String get hubPillPartialCover => '一部ジャケット';

  @override
  String get hubGroupAccountAndSync => 'アカウント・同期';

  @override
  String get hubGroupAccountAndSyncSubtitle => '成績取得、スコア同期、アカウント管理';

  @override
  String get hubGroupSyncCenterSubtitle => '各プラットフォームの同期統計・一括同期・自動同期';

  @override
  String get hubPillMultiPlatform => '一括';

  @override
  String get hubGroupAccountAuthSubtitle => '連携・認証 · 登録ガイド · アカウント削除';

  @override
  String get hubGroupSettingsAndTools => '設定・ツール';

  @override
  String get hubGroupSettingsAndToolsSubtitle => '設定、筐体ツール、データ管理、コミュニティ';

  @override
  String get hubGroupCabinetAndAwmc => '筐体データ同期';

  @override
  String get hubGroupCabinetAndAwmcSubtitle =>
      '楽曲プレイ回数 · 筐体カスタマイズ · プレイ地域と所持コレクション';

  @override
  String get hubGroupDataAndMaintenance => 'データ・メンテナンス';

  @override
  String get hubGroupDataAndMaintenanceSubtitle =>
      'バックアップ · キャッシュ · 読み込みメッセージ · 状態・ログ';

  @override
  String get hubGroupCommunitySubtitle => '最新のコメント · 最新の評価';

  @override
  String get hubGroupAboutAndUpdates => 'アプリ情報・更新';

  @override
  String get hubGroupAboutAndUpdatesSubtitle => 'アップデート、お知らせ、フィードバック';

  @override
  String get hubGroupAboutAndFeedback => 'アプリ情報・フィードバック';

  @override
  String get hubGroupAboutAndFeedbackSubtitle =>
      'アプリについて · 公式サイト · リンク · QQ · 意見・支援';

  @override
  String get hubGroupLocalAndPrefs => 'ローカル・設定';

  @override
  String get hubGroupProjectAndLinks => 'プロジェクト・リンク';

  @override
  String get hubGroupDataAndCabinet => 'データ・筐体';

  @override
  String get hubGroupDataAndCabinetSubtitle => '成績更新、筐体データ、AWMC 検索';

  @override
  String get hubGroupAboutAndSupport => 'アプリ情報・サポート';

  @override
  String get hubGroupAboutAndSupportSubtitle => '更新、お知らせ、リンク、サポート';

  @override
  String get hubGroupAllBest50Subtitle => '現在・推定・タグ別・カスタム Best50';

  @override
  String get hubGroupAllRankingsSubtitle => 'レート・達成率・特殊ランキング';

  @override
  String get errDetails => '詳細';

  @override
  String get errViewDetails => '詳細を見る';

  @override
  String get errCopyDiagnostic => '診断情報をコピー';

  @override
  String get errDiagnosticCopied => '診断情報をコピーしました。そのまま貼り付けて報告できます';

  @override
  String get errTechnicalDetails => '技術詳細';

  @override
  String get errExportFullLogs => '完全なログを出力';

  @override
  String get errDiagnosticHint =>
      '上記の方法で解決しない場合は、この行のスクリーンショットまたは下の「診断情報をコピー」をご利用ください';

  @override
  String get errNetworkOffline => 'サービスに接続できませんでした。';

  @override
  String get errNetworkTimeout => '時間内に応答がありませんでした。';

  @override
  String get errNetworkTls => '安全な接続を確立できませんでした。';

  @override
  String get errNetworkInterrupted => '通信が途切れたため結果を確認できません。';

  @override
  String get errDataParseFailed => 'データ形式が想定と異なるため読み取れませんでした。';

  @override
  String get errFileIoFailed => 'ローカルファイルの読み書きに失敗しました。空き容量と権限を確認してください';

  @override
  String get errRateLimited => 'リクエストが多すぎます。しばらくしてから再試行してください';

  @override
  String get errServerBusy => 'サービスが一時的に利用できません。時間をおいて再試行してください';

  @override
  String get errServerInternal => 'サーバー側でエラーが発生しました。時間をおいて再試行してください';

  @override
  String get errUnauthorized => 'ログインまたは認証の有効期限が切れました。再ログインしてください';

  @override
  String get errForbidden => 'この操作を実行する権限がありません';

  @override
  String get errNotFound => '指定されたリソースが見つからないか削除されました';

  @override
  String get errExportCanvasNotReady =>
      '書き出し用キャンバスの準備ができていません。読み込み完了後に再試行してください';

  @override
  String get errExportBoundaryMissing => '書き出し領域を取得できませんでした。画面に戻って再試行してください';

  @override
  String get errExportContextLost => '書き出し中に画面が閉じられました。画面を閉じずに再試行してください';

  @override
  String get errExportNoStorageDir =>
      '書き出し先フォルダーにアクセスできません。ストレージ権限と空き容量を確認してください';

  @override
  String get errExportEncodeFailed =>
      '画像の生成またはエンコードに失敗しました。画質や解像度を下げて再試行してください';

  @override
  String get errExportWriteFailed => '書き出しファイルの保存に失敗しました。ストレージ権限と空き容量を確認してください';

  @override
  String get errSuggestionCheckNetwork =>
      'ヒント: Wi-Fi / モバイル通信やプロキシ設定を確認して再試行してください';

  @override
  String get errSuggestionRetryLater =>
      '後でお試しください。繰り返し失敗する場合は操作手順と発生時刻をご報告ください。';

  @override
  String get errSuggestionCheckStorage =>
      'ヒント: ストレージ権限が許可され、十分な空き容量があるか確認してください';

  @override
  String get errSuggestionReauth => 'ヒント: アカウント設定から再ログインまたは再認証を行って再試行してください';

  @override
  String get errSuggestionContactDev =>
      'ヒント: この画面をスクリーンショットするか「診断情報をコピー」して開発者にお送りください';

  @override
  String get songAvgNoteDensity => '平均ノーツ密度';

  @override
  String flowCouldNotExportP0(String p0) {
    return '$p0を書き出せませんでした';
  }

  @override
  String songAvgNoteDensityDetail(
      String notes, String duration, String density) {
    return '総ノーツ数 $notes ÷ 参考時間 $duration = $density ノーツ/秒\n現在の難易度の全ノーツ数と参考時間から算出した目安です。';
  }

  @override
  String get chartPlayLoadPv => 'PV背景を読み込む';

  @override
  String get chartPlayLoadPvSubtitle => 'PVがある場合は筐体風の円形背景としてトリミング再生します';

  @override
  String get chartPlayDifficultySection => '譜面難易度を選択';

  @override
  String get chartPlayOptionsSection => '再生リソース';

  @override
  String get firstBindTitle => 'スコア連携クイック設定';

  @override
  String get firstBindSubtitle =>
      'いずれかのスコアサイトを連携してデータを取得すると、Best50 や自己記録をすぐ確認できます。';

  @override
  String get firstBindRecommended => '最速';

  @override
  String get firstBindReady => '準備完了';

  @override
  String get firstBindNeedAuth => 'ログイン済・要認可';

  @override
  String get firstBindAwmcDesc =>
      'AWMC フォーラムの OAuth 認可で登録済みの QQ メールを自動認識し、成績を取得・同期できます。';

  @override
  String get firstBindFishDesc =>
      '水魚アカウントセンターのワンタップ OAuth 認可でパスワード入力なしに成績の取得・同期ができます。';

  @override
  String get firstBindLxnsDesc =>
      '落雪查分器のワンタップ OAuth 認可でアプリに戻ると自動保存・自動更新されます（手動認可コードも予備として利用可能）。';

  @override
  String get firstBindActionLink => '連携する';

  @override
  String get firstBindActionEdit => '変更';

  @override
  String get firstBindActionSignIn => 'ログイン';

  @override
  String get firstBindActionAuthorize => '認可する';

  @override
  String get firstBindActionReauthorize => '再認可';

  @override
  String get firstBindActionAuthStatus => '認可状況';

  @override
  String get firstBindSelectedForPull => '取得対象に選択中';

  @override
  String get firstBindTapToSelectSource =>
      '準備済みのカードをタップして選択切替（複数プラットフォームをまとめて取得できます）';

  @override
  String get firstBindNoAccountTitle => 'アカウントをお持ちでないですか？';

  @override
  String get firstBindNoAccountSubtitle =>
      'Diving-Fish・LXNS・AWMC NET の登録ガイドを見る';

  @override
  String get firstBindLaterHint =>
      '後から「マイページ → アカウントと認証 → 連携と認証の管理」または「アカウント切替」で複数アカウントや筐体IDを管理できます。';

  @override
  String get firstBindFishAuthPrompt => '上の水魚項目から OAuth 認可を完了してからデータを取得してください。';

  @override
  String firstBindPullAndEnter(String source) {
    return '$source のデータを取得して開始';
  }

  @override
  String firstBindPullMultipleAndEnter(int count) {
    return '$count 件のプラットフォームを一括取得して開始';
  }

  @override
  String get firstBindSelectSourceToPull => '取得するプラットフォームを選択してください';

  @override
  String firstBindPartialFailure(int succeeded, int total, String failed) {
    return '$succeeded/$total 件の取得が完了しました。失敗：$failed';
  }

  @override
  String get firstBindSkipPullEnter => '取得をスキップしてホームへ';

  @override
  String get firstBindSkipForNow => '今はスキップして始める';

  @override
  String get chartPlayPreparingPv => 'PVを準備しています…';

  @override
  String get chartPlayInitializingPv => 'PV映像を初期化しています…';

  @override
  String get chartPlayPvReady => 'PVの準備が完了しました';

  @override
  String get chartPlayPvUnavailable => 'PVを利用できないためジャケット背景を使用します';

  @override
  String get chartPlayWaitingForPv => '譜面と音源の準備完了、PVの読み込みを待機中…';

  @override
  String get chartPlayAudioLoadFailedHint => '音源の読み込みに失敗したため、アンサー音のみで再生します';

  @override
  String get chartPlayPvLoadFailedHint => 'PVの読み込みに失敗したため、ジャケット背景に切り替えました';

  @override
  String get chartPlayPvStreamingFallback => 'PVのストリーミング読み込みに切り替えています…';

  @override
  String get chartMetronomeSpeed => 'メトロノーム速度';

  @override
  String awmcLastFetchedTime(String time) {
    return '前回取得：$time';
  }

  @override
  String get lxnsNoteStyleCreditDetails => 'アーケード風ノーツスタイル・描画比率参考（MIT）';

  @override
  String get chartPlayLxnsNoteStyleCreditPill => 'ノーツスタイル参考 落雪咖啡屋 · MIT';

  @override
  String get chartPlayCellularPvBanner =>
      'モバイルデータ通信中です。PV動画のダウンロードは通信量を多く消費します';

  @override
  String get chartPlayCellularPvDialogTitle => 'モバイルデータ通信の注意';

  @override
  String get chartPlayCellularPvDialogBody =>
      '現在モバイルデータ通信を使用しており、この曲のPVはまだキャッシュされていません。PVのダウンロードは多くの通信量を消費します。続行しますか？';

  @override
  String get chartPlayCellularContinueDownload => 'ダウンロードを続行';

  @override
  String get chartPlayCellularEnterWithoutPv => 'PVなしで開始';

  @override
  String get videoExportPvNeedDownloadTitle => 'PVのダウンロードが必要';

  @override
  String get videoExportPvNeedDownloadBody =>
      'この曲のPVはまだローカルに保存されていません。動画書き出しの背景に使用するには先にダウンロードが必要です。';

  @override
  String get videoExportPvCellularWarning =>
      'モバイルデータ通信中です。PVのダウンロードは通信量を多く消費します。';

  @override
  String get videoExportPvDownloadAction => 'PVをダウンロード';

  @override
  String get videoExportPvDownloading => 'PVをダウンロード中…';

  @override
  String get videoExportPvDownloadFailed =>
      'PVのダウンロードに失敗しました。しばらくしてから再試行してください';

  @override
  String get videoExportPvNotAvailable => 'この曲に利用可能なPVはありません';

  @override
  String get songSearchScope => '検索範囲';

  @override
  String get songSearchScopeAll => 'すべて';

  @override
  String get songSearchScopeTitleAndAlias => '曲名とエイリアス';

  @override
  String get songSearchScopeTitleOnly => '曲名のみ';

  @override
  String get songSearchScopeAliasOnly => 'エイリアスのみ';

  @override
  String get songSearchHintTitleAndAlias => '曲名またはエイリアスで検索';

  @override
  String get songSearchHintAliasOnly => 'エイリアスのみで検索';

  @override
  String get favoriteSortCustom => 'カスタム順';

  @override
  String get favoriteReorderMode => '並び替え';

  @override
  String get favoriteReorderDone => '完了';

  @override
  String get favoriteReorderHint => '右のハンドルをドラッグ・カードを長押し・番号をタップ・ボタンで順番を調整します';

  @override
  String get favoriteMoveUp => '上へ';

  @override
  String get favoriteMoveDown => '下へ';

  @override
  String get favoriteMoveToTop => '先頭へ';

  @override
  String get favoriteMoveToBottom => '末尾へ';

  @override
  String get favoriteMoveToIndex => '番号指定';

  @override
  String get favoriteSwapMode => 'タップ入替';

  @override
  String get favoriteSwapHintIdle => '入れ替える1つ目の項目をタップしてください';

  @override
  String favoriteSwapHintSelected(String position) {
    return '$position 番目を選択中、別の項目をタップして入れ替え';
  }

  @override
  String get favoriteSwapCompleted => '位置を入れ替えました';

  @override
  String get favoriteMoveIndexDialogTitle => '指定した位置へ移動';

  @override
  String favoriteMoveIndexDialogHint(String max) {
    return '1 から $max の番号を入力してください';
  }

  @override
  String favoriteMoveIndexInvalid(String max) {
    return '1〜$max の有効な整数を入力してください';
  }

  @override
  String get favoriteReorderUnavailableEmpty => '並び替えには2件以上の項目が必要です';

  @override
  String get flowPlateTargetGoal => '達成目標';

  @override
  String get flowPlateRuleFullCombo => '全曲 FC 以上';

  @override
  String get flowPlateRuleAllPerfect => '全曲 AP 以上';

  @override
  String get flowPlateRuleFullSyncDx => '全曲 FDX 以上';

  @override
  String get flowPlateRuleClear80 => 'CLEAR ≥ 80%';

  @override
  String get flowPlateRuleAdvanced => '上位目標';

  @override
  String get flowPlateRuleUnofficialShin => '非公式プレート・真神の曲目を使用';

  @override
  String get flowViewPlateProgress => 'プレート進捗を見る';

  @override
  String get flowPressBackAgainToExitApp => 'もう一度戻ると ChiffonMai を終了します';

  @override
  String get flowSwitchToUtage => 'UTAGEに切替';

  @override
  String get flowSwitchChartVersion => '譜面バージョンを切替';

  @override
  String get flowCurrentChart => '現在';

  @override
  String get songLocalAliasAddHint => '新しいローカル別名を入力';

  @override
  String get songLocalAliasAdd => '追加';

  @override
  String get songLocalAliasEmpty => 'ローカル別名はありません。上から追加できます';

  @override
  String songLocalAliasCount(String count, String max) {
    return '$count / $max 件追加済み';
  }

  @override
  String get songLocalAliasDuplicate => 'このローカル別名は既にあります';

  @override
  String songLocalAliasLimitReached(String max) {
    return '1曲につき最大 $max 件まで追加できます';
  }

  @override
  String songLocalAliasManageSubtitle(String count) {
    return 'この曲のローカル別名を管理（現在 $count 件）';
  }

  @override
  String get songLocalAliasEdit => '別名を編集';

  @override
  String get songLocalAliasDelete => '別名を削除';

  @override
  String get songLocalAliasEmptyInput => '別名を入力してください';

  @override
  String get awmcNetSyncChartHistory => 'AWMC NET クラウドから同期';

  @override
  String get awmcNetSyncChartHistoryEmpty => 'AWMC NET にこの譜面のクラウド履歴はありません';

  @override
  String awmcNetSyncChartHistoryAdded(String count) {
    return 'AWMC NET から同期し、$count 件追加しました';
  }

  @override
  String awmcNetSyncChartHistoryUpToDate(String count) {
    return 'クラウド履歴は最新です（全 $count 件）';
  }

  @override
  String get announcementPinned => '固定';

  @override
  String get announcementPinnedTitle => '固定お知らせ';

  @override
  String get announcementTitle => 'お知らせ';

  @override
  String get announcementMarkAllRead => 'すべて既読にする';

  @override
  String get announcementMarkedAllRead => 'すべて既読にしました';

  @override
  String get announcementViewDetail => '詳細を見る';

  @override
  String announcementLastUpdated(String time) {
    return '最終更新 $time';
  }

  @override
  String get announcementRelativeJustNow => 'たった今';

  @override
  String announcementRelativeMinutesAgo(String count) {
    return '$count 分前';
  }

  @override
  String announcementRelativeHoursAgo(String count) {
    return '$count 時間前';
  }

  @override
  String announcementRelativeDaysAgo(String count) {
    return '$count 日前';
  }

  @override
  String get displayScaleSectionTitle => '表示スケーリング';

  @override
  String get displayScaleTitle => 'スマホ表示サイズを統一';

  @override
  String get displayScaleHint =>
      '標準スマホ幅（360dp）を基準に縦画面のUIを等比調整し、端末ごとの表示の縮小を防ぎます。オフにするとシステム標準サイズに従います（タブレット・横画面は対象外）。';

  @override
  String get collectionOwnedBadge => '所持済み';

  @override
  String get collectionOwnedFilterOnly => '所持済みのみ';

  @override
  String get collectionOwnedStatusOwned => 'このコレクションを所持しています';

  @override
  String get collectionOwnedStatusNotOwned => 'まだ所持していません';

  @override
  String get collectionOwnedStatusUnsynced => '所持状況が未同期です';

  @override
  String get collectionOwnedUnsyncedHint => '所持コレクションを同期するとここで確認できます';

  @override
  String collectionOwnedSyncedAt(String time) {
    return '$time に同期';
  }

  @override
  String get collectionOwnedSyncAction => '同期へ';

  @override
  String get collectionOwnedResyncAction => '更新';

  @override
  String get ratingApBonusOption => 'AP / AP+（RA +1）';

  @override
  String get ratingApBonusFormulaHint =>
      '単曲 Rating = 定数 × 乗数 × 達成率（切り捨て）+ 1（AP / AP+）';

  @override
  String ratingApBonusOpportunity(String action, String best) {
    return 'AP / AP+ 達成で$bestを$action';
  }

  @override
  String get ratingApBonusTableNote => '現行ルールでは AP / AP+ 記録に Rating +1 が加算されます';

  @override
  String get nextPlayTargetOptional => '目標達成率（任意）';

  @override
  String nextPlayTargetRangeError(String p0) {
    return '0〜$p0% の間で目標達成率を入力してください';
  }

  @override
  String nextPlayInitialScore(String p0) {
    return '追加時 $p0%';
  }

  @override
  String nextPlayTargetScore(String p0) {
    return '目標 $p0%';
  }

  @override
  String nextPlayCurrentScore(String p0) {
    return '現在 $p0%';
  }

  @override
  String nextPlayRemainingScore(String p0) {
    return 'あと $p0%';
  }

  @override
  String get nextPlayTargetReached => '目標達成済み';

  @override
  String get featureReportFeedbackAndWishesSubtitle => '不具合報告・機能要望の投稿と対応状況の確認';

  @override
  String get issueBoardSubtitle => '公開フィードバック · 対応状況をリアルタイム表示';

  @override
  String get issueNewButton => '報告 / 要望を投稿';

  @override
  String get issueSearchHint => 'タイトル・本文・#番号で検索';

  @override
  String get issueStatsOpen => '未対応';

  @override
  String get issueStatsWorking => '対応中';

  @override
  String get issueStatsResolved => '解決済み';

  @override
  String get issueStatsTotal => '合計';

  @override
  String get issueStatusOpen => '未対応';

  @override
  String get issueStatusTriaging => '確認済み';

  @override
  String get issueStatusInProgress => '対応中';

  @override
  String get issueStatusResolved => '解決済み';

  @override
  String get issueStatusClosed => 'クローズ';

  @override
  String get issueTypeBug => '不具合';

  @override
  String get issueTypeFeature => '機能要望';

  @override
  String get issueTypeOther => 'その他';

  @override
  String get issueFilterAll => 'すべて';

  @override
  String get issueFilterActive => '進行中';

  @override
  String get issueFilterMine => '自分の投稿';

  @override
  String get issueSortUpdated => '更新順';

  @override
  String get issueSortVotes => '賛同順';

  @override
  String get issueSortNewest => '新着順';

  @override
  String get issueLabelSync => 'スコア同期';

  @override
  String get issueLabelUi => 'UI・操作';

  @override
  String get issueLabelScore => 'スコア統計';

  @override
  String get issueLabelChart => '譜面再生';

  @override
  String get issueLabelLibrary => '楽曲データ';

  @override
  String get issueLabelCommunity => 'コミュニティ';

  @override
  String get issueLabelUpdate => 'アップデート';

  @override
  String get issueLabelPerformance => 'パフォーマンス';

  @override
  String get issueEmptyTitle => '一致する報告・要望はありません';

  @override
  String get issueEmptySubtitle => '右下のボタンから不具合報告や機能要望を投稿できます';

  @override
  String get issuePinned => '固定';

  @override
  String get issueHiddenTag => '非表示';

  @override
  String issueTargetVersionBadge(String p0) {
    return '予定 $p0';
  }

  @override
  String get issueLoadMore => 'さらに読み込む';

  @override
  String get issueCreateTitle => '不具合報告・機能要望を投稿';

  @override
  String get issueTitleLabel => 'タイトル（必須）';

  @override
  String get issueTitleHint => '問題や要望を簡潔に要約（3〜120文字）';

  @override
  String get issueBodyLabel => '詳細（必須）';

  @override
  String get issueBodyHintBug => '再現手順・実際の挙動・期待される動作を記入';

  @override
  String get issueBodyHintFeature => '利用シーンや期待する機能を記入';

  @override
  String get issueBodyHintOther => '改善案や翻訳修正などを記入';

  @override
  String get issueLabelsTitle => '関連モジュール（任意・最大3つ）';

  @override
  String get issueIdentityTitle => '投稿情報';

  @override
  String issueIdentityLoggedIn(String p0) {
    return '「$p0」として投稿';
  }

  @override
  String get issueIdentityAnonymousHint => 'ニックネーム（任意）';

  @override
  String get issueContactLabel => '連絡先（任意・開発者のみ閲覧可能）';

  @override
  String get issueContactHint => 'QQ / メール（開発者のみ表示）';

  @override
  String get issueEnvToggleTitle => 'アプリバージョンとOS情報を添付';

  @override
  String get issueSubmitButton => '公開ボードに投稿';

  @override
  String issueSubmitSuccess(String p0) {
    return '#$p0 として投稿しました';
  }

  @override
  String get issueTitleTooShort => 'タイトルは3文字以上で入力してください';

  @override
  String get issueBodyTooShort => '詳細は5文字以上で入力してください';

  @override
  String get issueUpvoteAction => '賛同 / 自分も発生';

  @override
  String get issueUpvotedAction => '賛同済み';

  @override
  String get issueOfficialBadge => '開発者';

  @override
  String get issueAuthorBadge => '投稿者';

  @override
  String get issueAuthorClose => 'クローズする';

  @override
  String get issueAuthorReopen => '再開する';

  @override
  String get issueAuthorCloseConfirmTitle => 'この投稿をクローズしますか？';

  @override
  String get issueAuthorCloseConfirmBody => 'クローズ後もこの画面からいつでも再開できます。';

  @override
  String issueEventStatusChanged(String p0, String p1) {
    return '$p0 がステータスを「$p1」に変更';
  }

  @override
  String issueEventVersionSet(String p0, String p1) {
    return '$p0 が予定バージョンを $p1 に設定';
  }

  @override
  String issueEventVersionCleared(String p0) {
    return '$p0 が予定バージョンを解除';
  }

  @override
  String issueEventPinned(String p0) {
    return '$p0 がこの投稿を固定';
  }

  @override
  String issueEventUnpinned(String p0) {
    return '$p0 が固定を解除';
  }

  @override
  String issueEventClosedByAuthor(String p0) {
    return '$p0 がこの投稿をクローズ';
  }

  @override
  String issueEventReopened(String p0) {
    return '$p0 がこの投稿を再開';
  }

  @override
  String get issueCommentHint => '返信や補足を入力…';

  @override
  String get issueCommentEmptyTip => 'まだコメントはありません。最初の返信を投稿しましょう';

  @override
  String get issueFallbackSurvey => '予備アンケートフォーム';

  @override
  String get issueAdminMode => '開発者管理モード';

  @override
  String get issueAdminModeActiveBanner => '開発者管理モードが有効です（ステータス更新・公式返信が可能）';

  @override
  String get issueAdminModeExit => '終了';

  @override
  String get issueAdminKeyTitle => '開発者管理モードを解除';

  @override
  String get issueAdminKeyHint => 'サーバーの ADMIN_API_KEY を入力';

  @override
  String get issueAdminKeyUnlocked => '開発者管理モードを有効にしました';

  @override
  String get issueAdminKeyCleared => '開発者管理モードを終了しました';

  @override
  String get issueAdminActionButton => '管理操作';

  @override
  String issueAdminPanelTitle(String p0) {
    return '投稿 #$p0 を管理';
  }

  @override
  String get issueAdminTargetVersionLabel => '対応予定バージョン（任意）';

  @override
  String get issueAdminTargetVersionHint => '例: v3.1.2（空欄で解除）';

  @override
  String get issueAdminNoteLabel => '進捗メモ（任意・タイムラインに記録）';

  @override
  String get issueAdminNoteHint => '例: 原因を特定しました。次回アップデートで修正予定です';

  @override
  String get issueAdminPinLabel => '上部に固定';

  @override
  String get issueAdminHideLabel => '非表示にする（管理者のみ閲覧可能）';

  @override
  String get issueAdminSave => '変更を保存';

  @override
  String get issueAdminDelete => '完全削除';

  @override
  String issueAdminDeleteConfirmTitle(String p0) {
    return '#$p0 を完全に削除しますか？';
  }

  @override
  String get issueAdminDeleteConfirmBody =>
      '本文・コメント・タイムライン・賛同記録がすべて削除され、元に戻せません。';

  @override
  String get issueAdminOfficialReplyToggle => '開発者として公式返信する';

  @override
  String issueTimelineTitle(String p0) {
    return '進捗とディスカッション ($p0)';
  }

  @override
  String issuePrivateContactDisplay(String p0) {
    return '非公開連絡先（開発者のみ）: $p0';
  }

  @override
  String get issueImagesSectionTitle => 'スクリーンショット（任意・最大3枚）';

  @override
  String get issueAddImage => '画像を追加';

  @override
  String issueViewImages(String p0) {
    return '画像を見る ($p0)';
  }

  @override
  String get issueImagesFromIssue => '投稿の画像';

  @override
  String get issueImagesFromComment => 'コメントの画像';

  @override
  String get issueImageTooLarge => '1枚あたりの画像サイズは 4 MB 以下にしてください';

  @override
  String get issueImageLimitReached => '画像は最大3枚まで添付できます';

  @override
  String get issueUploadingImages => '画像をアップロード中…';

  @override
  String get issueImageLoadFailed => '画像を読み込めませんでした';

  @override
  String get featureSubMonitorPreview => '上画面コーデ試着';

  @override
  String get featureSubMonitorPreviewSubtitle => 'プレート・アイコン・フレーム・ちほー・楽曲達成率を確認';

  @override
  String get chartPlayKeepScreenOn => '画面を常時点灯';

  @override
  String get chartPlayKeepScreenOnHint => '譜面再生・練習中の自動スリープを防ぎます';

  @override
  String get featureCollectibleProgress => 'コレクション進捗';

  @override
  String get featureCollectibleProgressSubtitle => '楽曲条件付きコレクションの達成進捗を確認';

  @override
  String get collectibleProgressInProgress => '進行中';

  @override
  String get collectibleProgressReadyToClaim => '達成済み・未所持';

  @override
  String get collectibleProgressCompleted => '達成済み';

  @override
  String get collectibleProgressUnstarted => '未着手';

  @override
  String get collectibleProgressOwned => '所持済み';

  @override
  String get collectibleProgressSortSmart => '進捗順';

  @override
  String get collectibleProgressSortPercentDesc => '達成率順';

  @override
  String get collectibleProgressSearchHint => 'コレクション名・曲名・説明・#ID で検索';

  @override
  String get collectibleProgressNoRecordsHint =>
      '端末にスコアがありません。「マイページ」またはホームでスコアを取得すると、通常条件のコレクションの進捗を確認できます。';

  @override
  String get collectibleProgressSpecialConditionNote =>
      '特殊条件の進捗は端末に同期した所持状況で判定します。';

  @override
  String get collectibleProgressAnyDifficulty => '全難易度';

  @override
  String get collectibleProgressPlayRequired => 'プレイで達成';

  @override
  String get collectibleProgressViewProgress => '達成進捗を見る';

  @override
  String get collectibleProgressViewDetail => 'コレクション詳細を見る';

  @override
  String get collectibleProgressEmpty => '条件に一致するコレクションがありません';

  @override
  String collectibleProgressTargetsCount(int completed, int total) {
    return '$completed/$total 件';
  }

  @override
  String collectibleProgressOverviewStats(
      int total, int completed, int inProgress) {
    return '全 $total 件 · 達成 $completed · 進行中 $inProgress';
  }

  @override
  String collectibleProgressOwnedCount(int owned) {
    return '筐体所持 $owned';
  }

  @override
  String songConstantHistoryEmptyRegion(String region) {
    return '$regionの定数履歴はありません';
  }

  @override
  String songConstantHistoryLoadingRegion(String region) {
    return '$regionの定数履歴を読み込み中…';
  }

  @override
  String get fixedOptionsTitle => '宴会場の固定設定';

  @override
  String fixedLife(String p0) {
    return '初期ライフは $p0。0 になると曲が終了します。';
  }

  @override
  String get fixedNoSkip => 'トラックスキップはできません。最後までプレイします。';

  @override
  String get fixedSkipSss => 'SSS（100%）に届かなくなると曲が終了します。';

  @override
  String get fixedBorder => '画面中央に SSS（100%）との差を表示します。';

  @override
  String get fixedMirror => '左右反転でプレイします。';

  @override
  String get fixedNormal => '通常配置に固定され、ミラーは使用できません。';

  @override
  String get extraReference =>
      '楽曲のスコアでは上記の条件を確認できません。端末に同期したコレクションで所持済みなら 100%、未所持または未同期なら 0% です。';

  @override
  String get extraCredit => '1クレジット内ですべての条件を達成';

  @override
  String extraRepeat(String p0) {
    return '1クレジット内で $p0 回プレイ';
  }

  @override
  String extraPlays(String p0) {
    return '合計 $p0 回プレイ';
  }

  @override
  String get extraSpeed => 'スピードを SONIC に設定';

  @override
  String extraStars(String p0) {
    return 'でらっくスコアで星 $p0 個を獲得';
  }

  @override
  String extraMiss(String p0) {
    return 'MISS をちょうど $p0 個出す';
  }

  @override
  String extraPlayers(String p0) {
    return 'ちょうど $p0 人でプレイ';
  }

  @override
  String extraMinimum(String p0) {
    return '$p0 人以上でプレイ';
  }

  @override
  String extraSide(String p0) {
    return '${p0}P 側でプレイ';
  }

  @override
  String get extraMatch => 'マッチングプレイ';

  @override
  String get extraWin => 'マッチングで勝利';

  @override
  String get extraLoss => 'マッチングで敗北';

  @override
  String extraTitle(String p0) {
    return '称号「$p0」をセット';
  }

  @override
  String extraPartner(String p0) {
    return '称号「$p0」をセットした相手と2人でプレイ';
  }

  @override
  String get extraDark => 'ムービーの明るさを「暗い」に設定';

  @override
  String get extraBright => 'ムービーの明るさを「明るい」に設定';

  @override
  String get flowChartTag => '譜面タグ';

  @override
  String flowTagP0(String p0) {
    return 'タグ:$p0';
  }

  @override
  String get flowNoSongsMatchThisTag => 'このタグに一致する楽曲がありません';

  @override
  String flowTagP0P1P2TitleStatistics(String p0, String p1, String p2) {
    return 'タグ「$p0」($p1)の$p2プレート統計';
  }

  @override
  String get customChartBgVideo => '背景動画';

  @override
  String get customChartSelectBgVideo => '背景動画を選択';

  @override
  String get customChartBgVideoDesc => '任意・判定円の背景として再生（MP4 / MOV / WebM など）';

  @override
  String get customChartBgVideoSelected => '背景動画を選択しました';

  @override
  String get customChartBgVideoSelectedOriginal => '背景動画を選択しました（元のパスを使用）';

  @override
  String get customChartBgVideoCleared => '背景動画を解除しました';

  @override
  String get customChartSelectFilesSeparately => 'または各ファイルを個別に選択';

  @override
  String get customChartLoadBgVideo => '背景動画を読み込む';

  @override
  String get customChartLoadBgVideoSubtitle => '選択した動画を円形判定リングの背景として再生';

  @override
  String customChartImportedWithVideo(String p0, String p1) {
    return '$p0 から譜面と背景動画を読み込みました（$p1 難易度）';
  }

  @override
  String get flowRandomDan => 'ランダム段位';

  @override
  String get flowRandomDanCertification => 'ランダム段位認定';

  @override
  String get flowDataSourcePrefix => 'データ出典：';

  @override
  String get flowDrawPool => '選出範囲';

  @override
  String flowExcludedChartsTitle(String p0) {
    return '除外曲（$p0 譜面）';
  }

  @override
  String get flowNoExcludedCharts => 'この範囲に除外曲はありません';

  @override
  String get flowSimulateRandomDan4Songs => 'ランダム選曲で 4 曲シミュレート';

  @override
  String get flowAutoExcludeLockedCharts => '解禁必須譜面を自動除外';

  @override
  String flowRandomNTracks(String p0) {
    return 'ランダム $p0 曲';
  }

  @override
  String flowConstantRangeP0(String p0) {
    return '定数 $p0';
  }

  @override
  String flowChartPoolStats(String p0, String p1) {
    return '全 $p0 譜面 · 抽選対象 $p1 譜面';
  }

  @override
  String flowTrackRecoveryRule(String p0, String p1, String p2, String p3) {
    return '1曲毎 +$p0 · -$p1/-$p2/-$p3';
  }

  @override
  String get flowRandomCourseSourceLabel => 'LXNS maimai DX スコアトラッカー（段位）';

  @override
  String get flowCacheLuoXueSongs => '楽曲データ（LXNS）';

  @override
  String get flowCacheLuoXueSongsDesc => '追加日・ランダム段位解禁情報（lxns）';

  @override
  String get flowLuoXueSongsDataRefreshed => 'LXNS 楽曲データを更新しました';

  @override
  String get wavyProgressBar => '波型プログレスバー';

  @override
  String get wavyProgressBarToggleHint => 'Material 3 スタイルの波型アニメーション進行バーを使用します';

  @override
  String get wavyProgressBarScopeTitle => '適用範囲';

  @override
  String get wavyProgressBarScopeHint =>
      'アプリ更新のダウンロード、スコア同期・自動同期、タスク進行、キャッシュ削除、譜面・PV読み込み、次に遊ぶの目標進捗、ポータブルプレイヤーのシークバー（再生中は波型、一時停止時は直線）にのみ適用されます。評価分布・書き出し画像・極細読み込みバーは直線のまま維持され、「視覚効果を減らす」が有効な場合は静止します。';

  @override
  String get songFilterByVersion => 'バージョンで絞り込む';

  @override
  String get songFilterByArtist => 'アーティストで絞り込む';

  @override
  String get songFilterByCharter => '譜面制作者で絞り込む';

  @override
  String get songFilterByGenre => 'ジャンルで絞り込む';

  @override
  String get songFilterByBpm => 'BPM で絞り込む';

  @override
  String get songFilterByConstant => '譜面定数で絞り込む';

  @override
  String songFilterByBaseBpm(String bpm) {
    return '基準 BPM で絞り込む（$bpm）';
  }

  @override
  String songFilterByBpmRange(String range) {
    return 'BPM 範囲で絞り込む（$range）';
  }

  @override
  String get songSearchScopeVersion => 'バージョン';

  @override
  String get songSearchHintVersionOnly => 'バージョン名で検索（例: DX2022、Splash+）';

  @override
  String get songSearchReturnToInitial => '最初の検索画面に戻る';

  @override
  String songConstantRangeHint(String min, String max) {
    return '範囲 $min～$max';
  }

  @override
  String get songConstantFallbackHint => '例: 13.7、13.7,13.9、13.4-14.0';

  @override
  String get songConstantMultiHint =>
      '複数指定（カンマ区切り）や範囲指定に対応（例: 13.7,13.9,14.0-14.3）';

  @override
  String songConstantOutOfRange(String min, String max) {
    return '有効な定数範囲（$min～$max）を超えています';
  }

  @override
  String songConstantOutOfDifficultyRange(
      String difficulty, String min, String max) {
    return '$difficulty の有効範囲（$min～$max）を超えています';
  }

  @override
  String get songConstantSelectAction => '定数を選択';

  @override
  String songConstantSelectForDifficulty(String difficulty) {
    return '$difficulty の定数を選択';
  }

  @override
  String songConstantSelectedCount(String count) {
    return '$count 件選択中';
  }

  @override
  String get songConstantNoOptions => '選択可能な定数データがありません';

  @override
  String get songConstantInvalidExpression =>
      '有効な定数・カンマ区切り・範囲を入力してください（例: 13.7,13.9 または 13.4-13.8）';

  @override
  String get songConstantFixInputFirst => '定数フィルターの入力を修正してください';

  @override
  String get songSearchSwipeSettingsTitle => '楽曲検索のスワイプ操作';

  @override
  String get songSearchSwipeLeft => '左スワイプ操作';

  @override
  String get songSearchSwipeRight => '右スワイプ操作';

  @override
  String get songSearchSwipeSettingsHint =>
      '楽曲検索の結果リストを左右にスワイプして操作を実行できます。「なし」にするとその方向を無効にします。';

  @override
  String get songSearchSwipeActionFavorite => 'お気に入りに追加';

  @override
  String get songSearchSwipeActionNextPlay => '次に遊ぶに追加';

  @override
  String get songSearchSwipeActionPreview => '楽曲を試聴';

  @override
  String get songSearchSwipeActionCopyTitle => '曲名をコピー';

  @override
  String get songSearchSwipeActionCopyId => '楽曲 ID をコピー';

  @override
  String get songSearchSwipeActionOpenDetail => '楽曲詳細を開く';

  @override
  String get songSearchSwipeActionNone => 'なし';

  @override
  String get surveyStatusOpen => '回答受付中';

  @override
  String get surveyStatusDraft => '下書き';

  @override
  String get surveyStatusClosed => '終了';

  @override
  String get surveyTypeSingle => '単一選択';

  @override
  String get surveyTypeMultiple => '複数選択';

  @override
  String get surveyTypeRating => '評価';

  @override
  String get surveyTypeText => '短文回答';

  @override
  String get surveyTypeTextarea => '自由記述';

  @override
  String get surveyFilterAll => 'すべて';

  @override
  String get surveyFilterOpen => '受付中';

  @override
  String get surveyFilterSubmitted => '回答済み';

  @override
  String get surveyFilterClosed => '終了';

  @override
  String get surveyFilterDraft => '下書き';

  @override
  String get surveyStatsOpen => '受付中';

  @override
  String get surveyStatsSubmitted => '回答済み';

  @override
  String get surveyStatsResponses => '累計回答数';

  @override
  String surveyEstimatedMinutes(String count) {
    return '約 $count 分';
  }

  @override
  String surveyQuestionCount(String count) {
    return '全 $count 問';
  }

  @override
  String surveyParticipantCount(String count) {
    return '$count 人が回答';
  }

  @override
  String get surveySubmittedBadge => '回答済み';

  @override
  String get surveyActionStart => '回答する';

  @override
  String get surveyActionViewResult => '結果を見る';

  @override
  String get surveyActionMyResponse => '自分の回答';

  @override
  String get surveyActionEditResponse => '回答を修正する';

  @override
  String get surveyEmptyTitle => '該当するアンケートがありません';

  @override
  String get surveyEmptySubtitle => '新しいアンケートが公開されるとここに表示されます';

  @override
  String get surveyRequiredBadge => '必須';

  @override
  String get surveyFollowUpBadge => '追加質問';

  @override
  String surveyProgressLabel(String answered, String total) {
    return '$answered / $total 問回答済み';
  }

  @override
  String surveyRemainingRequired(String count) {
    return '必須の残り $count 問';
  }

  @override
  String get surveyAllRequiredDone => '必須項目はすべて完了しました';

  @override
  String surveyMaxSelectHint(String count) {
    return '最大 $count 件選択';
  }

  @override
  String surveyMinSelectHint(String count) {
    return '$count 件以上選択';
  }

  @override
  String get surveyOtherInputLabel => '具体的に入力してください';

  @override
  String surveyRatingSelected(String score) {
    return '$score 点を選択中';
  }

  @override
  String get surveySubmitButton => '送信する';

  @override
  String get surveySaveEditButton => '変更を保存';

  @override
  String get surveySubmitting => '送信中…';

  @override
  String get surveyRequiredMissing => '未回答の必須項目があります。該当箇所へ移動しました';

  @override
  String get surveySubmitSuccessTitle => 'ご回答ありがとうございました！';

  @override
  String get surveyUpdateSuccessTitle => '回答を更新しました。ありがとうございます！';

  @override
  String get surveyDefaultEndMessage =>
      'ご協力ありがとうございます。いただいたご意見は ChiffonMai の改善に役立てます。';

  @override
  String get surveyBackToList => '一覧に戻る';

  @override
  String get surveyLeaveConfirmTitle => 'このアンケートを離れますか？';

  @override
  String get surveyLeaveConfirmBody => '未送信の回答は保存されません。';

  @override
  String get surveyKeepEditing => '入力を続ける';

  @override
  String get surveyLeaveAnyway => '破棄して戻る';

  @override
  String get surveyTabStats => '集計結果';

  @override
  String get surveyTabMyResponse => '自分の回答';

  @override
  String get surveyTotalResponsesLabel => '累計回答数';

  @override
  String get surveyStatsPrivateHint => 'このアンケートの集計結果は公開されていません';

  @override
  String get surveyStatsSubmitFirstHint => '回答すると集計結果を閲覧できます';

  @override
  String surveyAnsweredCount(String count) {
    return '$count 件の回答';
  }

  @override
  String surveyVotesCount(String count) {
    return '$count 票';
  }

  @override
  String get surveyRatingAverage => '平均点';

  @override
  String get surveyTextPrivacyHint => '自由記述の内容は開発者のみ閲覧できます。';

  @override
  String get surveyTextSamplesTitle => '最新の自由記述（開発者のみ）';

  @override
  String get surveyLoadRawResponses => 'すべての生データを表示';

  @override
  String surveyRawResponsesTitle(String count) {
    return '回答一覧 ($count)';
  }

  @override
  String get surveyMyResponseEmpty => '回答履歴がありません';

  @override
  String get surveyNotAnswered => '未回答';

  @override
  String get surveyAdminManage => 'アンケート管理';

  @override
  String get surveyAdminAllowEdit => '送信後の回答編集を許可';

  @override
  String get surveyAdminShowResults => '集計結果を公開する';

  @override
  String get surveyAdminPinLabel => '上部に固定';

  @override
  String get surveyAdminSave => '設定を保存';

  @override
  String get surveyAdminSaved => 'アンケート設定を更新しました';

  @override
  String get surveyAdminDeleteConfirmTitle => 'このアンケートを削除しますか？';

  @override
  String get surveyAdminDeleteConfirmBody => 'すべての回答と集計データが完全に削除され、元に戻せません。';

  @override
  String get surveyAdminDeleted => 'アンケートを削除しました';

  @override
  String get surveyAnonymousNickname => '匿名プレイヤー';

  @override
  String get chartPracticeTools => '譜面練習';

  @override
  String get chartPracticeLoop => 'ループ';

  @override
  String get chartPracticeHere => 'ここを練習';

  @override
  String get chartPracticeBar => 'この小節';

  @override
  String get chartPracticeLead => '2 拍前から再生';

  @override
  String get chartPracticeSnap => '小節に合わせる';

  @override
  String get chartPracticeFaster => '3 周ごとに 0.05× 加速し等速まで';

  @override
  String get chartPracticeStart => 'ループ開始';

  @override
  String get chartPracticeEnd => 'ループ終了';

  @override
  String get chartPracticeRange =>
      '両端をドラッグして範囲を選択し、時間軸をタップして試聴。プレイにも範囲と速度を適用します。';

  @override
  String get chartPracticeSpeed => '練習速度';

  @override
  String get chartPracticeSong => 'この曲';

  @override
  String get chartPracticeVolume => '音量補正';

  @override
  String get chartPracticePv => 'この曲の動画を表示';

  @override
  String get chartPracticeOffset => '譜面の音声補正';

  @override
  String get chartPracticeGlobal => '全体';

  @override
  String get chartPracticeEffective => '適用値';

  @override
  String get chartPracticeSlide => 'スライド表示';

  @override
  String get chartPracticeFull => 'すべて';

  @override
  String get chartPracticeHead => '星のみ';

  @override
  String get chartPracticeTrack => '軌道のみ';

  @override
  String get chartPracticeMask => 'ノーツマスク';

  @override
  String get chartPracticeInner => '内側';

  @override
  String get chartPracticeOuter => '外側';

  @override
  String get chartPracticeSkip => '終了';

  @override
  String get chartPracticeRetry => '再挑戦';

  @override
  String get chartPracticeMistake => '部分練習';

  @override
  String get chartPracticeNoNotes => 'ノーツのある範囲を選択してください';

  @override
  String get chartPracticeTarget => '目標を逃した時';

  @override
  String get chartPracticeAssist => '表示のみ変更し、判定には影響しません。';

  @override
  String get chartPracticeRotation => '盤面回転';

  @override
  String get chartPracticeSlideStyle => '連結スライド矢印';

  @override
  String get chartPracticeSlideStyleClassic => 'クラシック';

  @override
  String get chartPracticeSlideStyleMedium => '補完';

  @override
  String get chartPracticeSlideStylePerfect => '均一';

  @override
  String get chartPracticeSlideStyleHint =>
      'クラシックは連結スライド（FESTiVAL 仕様）のつなぎ目に隙間を入れ、1 本のスライドとして扱います。';

  @override
  String get chartPracticeAppearRate => 'ノーツ出現距離';

  @override
  String get chartPracticeTypeScales => 'ノーツ別サイズ';

  @override
  String get chartTimedNoteLoop => 'この区間をループ';

  @override
  String get chartTimedNoteLoopStarted => 'このメモ区間のループを開始しました';

  @override
  String get scoreChangeSinceLast => '前回との比較';

  @override
  String scoreChangeRating(String before, String after, String delta) {
    return 'Rating $before → $after（$delta）';
  }

  @override
  String scoreChangeImproved(int count) {
    return '$count 譜面で記録更新';
  }

  @override
  String scoreChangeEnteredBest50(int count) {
    return '$count 譜面が Best50 入り';
  }

  @override
  String scoreChangeNewCharts(int count) {
    return '新規記録 $count 譜面';
  }

  @override
  String scoreChangeFirstSssPlus(int count) {
    return '初 SSS+ $count 譜面';
  }

  @override
  String scoreChangeFirstAp(int count) {
    return '初 AP $count 譜面';
  }

  @override
  String get scoreChangeBaseline => '今回から成績の変化を記録します。次回の更新後に前回との比較を確認できます';

  @override
  String get scoreChangeImprovedLabel => '記録更新';

  @override
  String get scoreChangeEnteredBest50Label => 'Best50 入り';

  @override
  String get scoreChangeNewChartsLabel => '新規譜面';

  @override
  String get scoreChangeFirstSssPlusLabel => '初 SSS+';

  @override
  String get scoreChangeFirstApLabel => '初 AP';

  @override
  String get scoreChangeNote => '2 回の更新間のベスト成績の比較で、プレイ回数ではありません';

  @override
  String get dailyRecommendHeroTitle => '今日のおすすめ';

  @override
  String dailyRecommendRatingSummary(
      String p0, String p1, String p2, String p3) {
    return '$p0 曲おすすめ · Rating $p1 に合わせた定数 $p2–$p3';
  }

  @override
  String dailyRecommendRandomSummary(String p0) {
    return '$p0 曲おすすめ · 記録未同期のため全曲ランダム';
  }

  @override
  String get dailyRecommendAllQueue => 'すべて次に遊ぶへ追加';

  @override
  String get dailyRecommendAllQueued => 'すべて追加済み';

  @override
  String dailyRecommendBatchAdded(String p0) {
    return '$p0 譜面を次に遊ぶに追加しました';
  }

  @override
  String get dailyRecommendAlreadyInQueue => 'すでに次に遊ぶに追加済みです';

  @override
  String dailyRecommendPickedBadge(String p0, String p1) {
    return 'おすすめ $p0 $p1';
  }

  @override
  String get randomModeFree => 'フリー抽選';

  @override
  String get randomStartDrawSongs => '抽選開始';

  @override
  String get randomStartDrawDan => '段位曲目を抽選';

  @override
  String get randomStopReveal => 'ストップ！結果を見る';

  @override
  String get randomQueueAllShort => '一括追加';

  @override
  String randomDanRuleMeta(String p0, String p1, String p2) {
    return '定数 $p0 · 初期ライフ $p1 · ランダム $p2 曲';
  }

  @override
  String get randomDanExcludeHint => '解禁・削除・宴譜面を自動除外';

  @override
  String randomHistoryCollapsedSummary(String p0, String p1) {
    return '計 $p0 回 · 最新 $p1';
  }

  @override
  String get nextPlayRemoveFromQueue => '次に遊ぶから削除';

  @override
  String get nextPlayRemovedFromQueue => '次に遊ぶから削除しました';

  @override
  String nextPlayBatchRemoved(String p0) {
    return '$p0 譜面を次に遊ぶから削除しました';
  }

  @override
  String get listSwipeActionsTitle => 'リストスワイプ操作';

  @override
  String get listSwipeActionsToggleHint => '対応リストの項目を左右スワイプして素早く操作します';

  @override
  String get listSwipeActionsScopeHint =>
      '対象は次の4画面のみ：次に遊ぶ（左スワイプで削除・元に戻す可、右スワイプでお気に入り追加）、レート稼ぎおすすめ（左スワイプで今回スキップ、右スワイプで練習目標設定または次に遊ぶ追加）、ポータブル曲一覧（左スワイプで次に遊ぶ追加、右スワイプで楽曲詳細）、スコア検索のリスト表示（左スワイプでお気に入り追加、右スワイプで次に遊ぶ追加、ジャケットグリッドでは無効）。楽曲検索のスワイプ操作は上の個別設定で管理され、メインタブやグリッド表示には影響しません。';

  @override
  String get integrityWarningTitle => 'アプリ整合性の警告';

  @override
  String get integrityWarningSummary =>
      'このインストールパッケージは改変されているか、公式版ではない可能性があります。このまま使用するとアカウント情報や個人データが漏洩するおそれがあります。十分にご注意のうえ、公式配布元から再インストールすることをおすすめします。';

  @override
  String integrityWarningPackageMismatch(String actual, String expected) {
    return 'パッケージ名が一致しません（現在: $actual / 公式: $expected）';
  }

  @override
  String get integrityWarningSignatureMismatch =>
      'アプリ署名の検証に失敗しました（公式リリース署名と不一致）';

  @override
  String get integrityWarningUnknownFailure =>
      'アプリの整合性を検証できませんでした。改変されている可能性があります';

  @override
  String get integrityWarningDownloadOfficial => '公式サイトからダウンロード';

  @override
  String get integrityWarningDownloadGithub => 'GitHub Releases';

  @override
  String get integrityWarningDownloadAppStore => 'App Store で入手';

  @override
  String integrityWarningContinueCountdown(String seconds) {
    return 'リスクを理解して続行 (${seconds}s)';
  }

  @override
  String get integrityWarningContinue => 'リスクを理解して続行';

  @override
  String get integrityWarningLinkCopied => 'ブラウザを開けませんでした。公式ダウンロードリンクをコピーしました';

  @override
  String get helpHeading => 'まず試すこと';

  @override
  String get helpUnknown =>
      '成績や投稿など、操作が反映されていないか先に確認してください。\n解決しない場合は診断情報をコピーし、画面名と操作内容を添えてご報告ください。パスワード、キー、QR コードは送らないでください。';

  @override
  String get helpNetwork =>
      '1. ブラウザで普段使うサイトを開きます。\n2. 開けない場合はモバイル通信か別の Wi-Fi に切り替えます。このアプリだけなら少し待ってください。\n送信済みの場合は再送前に更新して確認してください。';

  @override
  String get helpTls =>
      '端末の日付と時刻を自動設定にし、信頼できる別の回線で試してください。解決しない場合は診断情報を添えてご報告ください。';

  @override
  String get helpWait =>
      '表示された再試行時刻まで待ってください。時刻がない場合は少し時間をおいて確認してください。連続で押しても早くはなりません。';

  @override
  String get helpServer =>
      '少し待ってから画面を開き直してください。送信した場合は二重送信を避けるため結果を先に確認してください。\nこの機能だけ繰り返し失敗する場合は診断情報を添えてご報告ください。';

  @override
  String get helpForbidden =>
      '現在のアカウントで閲覧・編集できるか確認してください。相手の許可が必要なら承認を待ちます。許可済みでも開けない場合は診断情報を添えてご報告ください。';

  @override
  String get helpMissing =>
      '前の画面で一覧を更新し、選び直してください。見つからない場合はリンクが古い可能性があるので、共有した人に新しいリンクを依頼してください。';

  @override
  String get helpAccount =>
      'マイページのアカウントと認証から連携管理を開きます。対象のサービスとログイン中のアカウントを確認し、連携または認証を済ませてホームでデータを更新してください。';

  @override
  String get helpFish =>
      '1. マイページの連携管理で Diving Fish の認証画面を開きます。\n2. ブラウザのアカウントを確認し、認証します。アップロードには成績の書き込みも許可してください。\n3. アプリに戻り、再確認ボタンがあれば押してデータを更新します。';

  @override
  String get helpLx =>
      'マイページの連携管理で LXNS の認証を選びます。ブラウザのアカウントを確認して許可し、アプリで同じアカウントを選んでデータを更新します。';

  @override
  String get helpAwmc =>
      'マイページの連携管理で AWMC NET を選び、AWMC フォーラムにログインして認証します。アプリに戻って連携先を確認し、データを更新します。';

  @override
  String get helpMismatch =>
      '送信を止め、選択中のアカウントと筐体のプレイヤーを確認します。同じ人のアカウントに切り替えてデータを更新してください。他の人の QR コードは使わないでください。';

  @override
  String get helpRefresh =>
      'ホームでサービスとアカウントを選び、データを更新します。成績が表示されたら戻ってください。表示されない場合は連携先のプレイ記録を確認してください。';

  @override
  String get helpSynced =>
      '成績は送信済みです。再スキャンは不要です。\nホームで同じサービスとアカウントを選び、データ更新だけを行ってください。反映されない場合は後で更新するか、連携先で確認してください。';

  @override
  String get helpSync =>
      '再スキャンせず、ホームで同じアカウントを選び、データを更新して成績を確認してください。\n複数の連携先がある場合は個別に確認し、失敗が確定したものだけ再同期します。結果が不明な場合は待ってください。';

  @override
  String get helpAuto =>
      '自動同期で前回の結果と次回の再試行時刻を確認します。待機中なら設定を変えずに待ってください。認証切れの場合は該当アカウントを再認証してください。';

  @override
  String get helpBusy =>
      '進行中の処理が終わってから結果を確認します。完了していれば再操作は不要です。処理中はアカウントを切り替えないでください。';

  @override
  String get helpQr =>
      '自分のアカウントで QR コードを再発行し、四辺が写った鮮明な元画像を選びます。古い画像は使わず、他の人にも送らないでください。';

  @override
  String get helpGateway =>
      '端末でウェブページが開けるか確認し、開ける場合は少し待ってください。筐体の成績取得には AWMC を利用します。再スキャンや再連携では接続は復旧しません。';

  @override
  String get helpBackup =>
      '元ファイルを残し、ChiffonMai の全体バックアップを選びます。お気に入りや譜面パックは各専用メニューから取り込んでください。\n転送した場合は再ダウンロードするか、元の端末で再度書き出してください。';

  @override
  String get helpBackupSize =>
      'ファイルサイズを表示された上限と比較してください。上限を超える場合は元のまま保管し、サイズをご報告ください。編集やファイルの送信は不要です。';

  @override
  String get helpBackupVersion =>
      'ChiffonMai で作成したファイルか確認します。新しい版で作成した場合はアプリを更新してから取り込みます。解決しなければ原本を保管し、両方のバージョンをご報告ください。';

  @override
  String get helpRestore =>
      'バックアップ原本を保管し、アカウント、お気に入り、設定を確認します。上書き、データ消去、アンインストールは避け、不足があれば診断情報と一緒にご報告ください。';

  @override
  String get helpStorage =>
      '端末設定で空き容量を確認します。読み込み時はファイルが端末にあり移動されていないか確認します。保存先を選べる場合は書き込み可能な端末内のフォルダを選んでください。';

  @override
  String get helpCapture =>
      '画面を開き直し、画像と成績の表示を待ってから書き出します。生成中は画面を開いたままにし、選べる場合は解像度を下げてください。';

  @override
  String get helpImage =>
      '写真アプリで元画像が端末にあり鮮明か確認します。元画像を選び直し、反射や遮りを避け、文字やジャケット全体が入るように切り抜いてください。';

  @override
  String get helpOcrLogin =>
      '成績認識画面で MaimaiHub にログインし直し、ログイン済みの表示を確認してから成績画像を選び直してください。';

  @override
  String get helpMedia =>
      '別の曲を試してください。この曲だけ失敗する場合はデータを再取得し、別の配信元があれば切り替えます。解決しない場合は曲名、譜面タイプ、難易度をご報告ください。';

  @override
  String get helpCatalog =>
      '楽曲データを更新し、曲や一覧を開き直します。一部の譜面だけ見つからない場合は曲名、譜面タイプ、難易度をご報告ください。';

  @override
  String get helpCompare =>
      '同じサービスを利用しているか、相手の ID が正しいか確認し、自分の成績を更新します。閲覧制限がある場合は相手に公開の希望を確認してください。';

  @override
  String get helpRoom =>
      'ロビーで部屋が残っているか確認し、ホストに現在の番号を聞いてから参加してください。終了している場合は新しい部屋番号を使います。';

  @override
  String get helpLocation =>
      '端末の位置情報をオンにしてアプリの使用中のみ許可し、地図で再取得します。許可しない場合は地図を手動で動かして探せます。';

  @override
  String get helpUpdate =>
      'アプリの更新を確認し、最新版でこの機能を開き直してください。すでに最新版の場合はバージョンと診断情報をご報告ください。';

  @override
  String get helpQuotaTitle => '現在、このサービスの利用上限に達しています。';

  @override
  String get helpGatewayTitle => '筐体の成績を取得する AWMC に接続できません。';

  @override
  String get helpServiceTitle => '現在サービスから結果を取得できません。';

  @override
  String get helpLaunch =>
      '端末設定で既定のブラウザを選びます。リンクをコピーできる場合はブラウザで開き、完了後にアプリに戻ります。';

  @override
  String get helpRanking =>
      'ランキングのお知らせを確認します。メンテナンス中は終了を待ち、利用制限や成績の却下の場合は再送を繰り返さず理由と診断情報をご報告ください。';

  @override
  String get helpQuick =>
      '自分のアカウントで新しい QR コードを発行し、通常同期を行います。成績の反映を確認してから次回クイック同期を試し、解決しなければ連携先と診断情報をご報告ください。';

  @override
  String get helpCredentials =>
      '連携管理で認証を確認します。同期画面でキーが必要な場合は連携先で有効なキーをコピーし、全文を貼り付けて保存します。報告にはキーを載せないでください。';

  @override
  String get helpSubmit =>
      '一覧や履歴を更新して投稿を確認します。表示された場合は再送不要です。表示されない場合は原文を保存し、時間をおいて試してください。';

  @override
  String get helpSyncResult => '同期結果';

  @override
  String helpRetryAt(Object time) {
    return '端末時刻の $time 以降にお試しください。';
  }

  @override
  String get helpInstall =>
      'インストール許可を押し、設定画面で ChiffonMai であることを確認して許可し、戻ります。失敗が続く場合はアプリを残し、表示内容をご報告ください。';

  @override
  String get helpDownload =>
      '空き容量と通信環境を確認して再ダウンロードしてください。検証に再び失敗した場合はインストールを中止し、現在のバージョンを残して表示内容をご報告ください。';

  @override
  String get helpPack =>
      '完全な譜面パックを端末に保存して取り込みます。解凍や拡張子変更をした場合は元ファイルを取得し直してください。解決しない場合は形式と曲名をご報告ください。';

  @override
  String get helpAwmcAuthTitle => '先に AWMC フォーラムで認証してください。';

  @override
  String get helpProbe =>
      'AWMC に接続できず、同期は開始されていません。ウェブページが開けるか確認し、後で再試行してください。再連携は不要です。';

  @override
  String get helpSyncService => '現在 AWMC から筐体の成績を取得できません。';

  @override
  String get helpRankingRetry =>
      '成績は端末に保存済みで、再スキャンは不要です。後で同じアカウントを選び、ランキング設定を変えずにデータを更新します。失敗が続く場合は時刻とサービス名をご報告ください。';

  @override
  String get helpRankingRemove =>
      '記録がまだ表示されている可能性があります。ランキングに不参加のまま、後で同じアカウントでデータを更新すると、残った記録の削除を再試行します。';

  @override
  String get helpSignOut =>
      'アカウント管理でログイン状態を確認し、ログイン中なら通信の復旧後にログアウトします。端末の記録が失われるためアプリのデータは消去しないでください。';

  @override
  String get helpAccountCheck =>
      '選択中のアカウントを確認します。切り替えた直後は画面を開き直し、同じプレイヤーが表示されてから操作してください。';

  @override
  String get helpNoScores =>
      'このアカウントで筐体でプレイしたか確認してください。プレイ済みなら後で連携先の成績を確認し、空のままならサービス名とプレイ時刻をご報告ください。';

  @override
  String get helpCheckUpdate =>
      'ウェブページが開けるか確認し、後で更新を確認します。更新だけ失敗が続く場合は現在のバージョンをご報告ください。アンインストールは不要です。';

  @override
  String get helpSearch =>
      '絞り込みを解除し、曲名の一部で検索してください。楽曲一覧にもない場合は楽曲データを更新し、成績にだけない場合はアカウントを確認してデータを更新します。';

  @override
  String get helpIndex =>
      '楽曲データを更新し、ジャケットの表示を確認して認識画面を再度開きます。解決しない場合は空き容量を確認し、診断情報をご報告ください。';

  @override
  String get helpRoomCreate =>
      'ロビーに戻り、部屋が作成済みか確認します。なければ通信環境を確認して再試行し、他の人も作成できない場合は発生時刻とアプリのバージョンをご報告ください。';

  @override
  String get helpCheckFields =>
      '入力内容を控え、必須項目、文字数、形式を確認し、指摘された箇所を修正してから送信してください。';

  @override
  String get helpAttachment =>
      '写真アプリで表示を確認し、切り抜きや圧縮で 1 枚を 4 MB 以下にして JPG または PNG で保存し直してください。QR コードやキーなどは隠してください。';

  @override
  String get helpSurveyDone =>
      '回答は送信済みです。再送せず一覧を更新し、反映されない場合はアンケート名と送信時刻をご報告ください。';

  @override
  String get helpSurveyClosed =>
      'このアンケートは受付を終了しました。残したい文章をコピーしてから一覧で新しいアンケートを確認してください。';

  @override
  String get helpDevice =>
      '残したい文章をコピーし、アプリを開き直してください。初回送信時の端末を使い、アプリデータは消去しないでください。';

  @override
  String get helpConflict =>
      '編集内容をコピーし、一覧を更新して最新の内容を確認します。他の変更を上書きしないよう、未反映の部分だけを修正してください。';

  @override
  String get helpDeleted => '一覧を更新し、消えていれば再削除は不要です。残っている場合は削除権限を確認して再試行してください。';

  @override
  String get helpOAuth =>
      '古い認証ページを閉じ、アプリから認証をやり直します。新しい画面でアカウントを確認して許可し、アプリに戻ってください。古いリンクは再利用できません。';

  @override
  String get helpOAuthDenied =>
      '認証は完了していません。自分でキャンセルした場合は戻って構いません。利用する場合はアプリから認証を開き直し、アカウントと権限を確認して許可してください。';

  @override
  String get helpConfig =>
      '現在このサービスは利用できません。端末やアカウントの設定は変えず、他の機能をご利用ください。復旧しない場合は機能名、時刻、アプリのバージョンをご報告ください。';

  @override
  String get helpAutoRunning =>
      '自動同期で登録済みのタスク、アカウントと前回の結果を確認します。実行中は再登録や再スキャンをせず、終了を待ってください。';

  @override
  String get helpAutoRenew =>
      '自動同期でサービスとアカウントを確認し、案内に従い再開または更新します。次回の実行時刻を確認してから画面を閉じてください。';

  @override
  String get helpAutoFull =>
      '自動同期の枠が埋まっています。今は手動で同期し、後で空きを確認してください。再スキャンしても枠は増えません。';

  @override
  String get helpAutoMissing =>
      '自動同期を設定したアカウントを選び、一覧を更新します。タスクがなく自動同期が必要な場合のみ再設定してください。';

  @override
  String get helpRoomReady => '参加人数と準備状態を確認し、必要な人数が揃い全員が準備できたらホストに開始を依頼してください。';

  @override
  String get helpRoomHost =>
      'メンバー一覧でホストを確認し、ホストに操作を依頼してください。交代直後は部屋の情報が更新されるまで待ちます。';

  @override
  String get helpRound =>
      'ラウンドと残り時間を確認します。終了、降参、回答回数切れの場合は次のラウンドを待ち、進行中なら結果が出てから次へ進んでください。';

  @override
  String get helpRoomPool =>
      'ホストに難易度の範囲を広げるか、対象バージョンやジャンルを増やしてもらいます。曲がない場合は楽曲データを更新してください。';

  @override
  String get helpAlreadyIn =>
      'ロビーで参加中の部屋を確認します。別の部屋に入る場合は今の部屋から退出し、退出を確認してから参加します。';

  @override
  String get helpGuess =>
      '出題内容を確認し、余分な空白や重複を除いてください。文字を当てる場合は入力可能な文字を 1 文字ずつ送ります。';

  @override
  String get helpRankingLoad =>
      'ランキングの種類と絞り込みを確認して更新します。集計中なら後で開き直してください。個人成績の再同期は不要です。';

  @override
  String get helpLoad => 'ウェブページを開けるか確認し、この画面を再読み込みします。他の画面が使える場合は後でお試しください。';

  @override
  String get helpCache =>
      'ダウンロードや書き出しが終わってからキャッシュ管理を開き直します。アプリデータの削除やアンインストールは不要です。';

  @override
  String get helpSettings =>
      '端末の空き容量を確認して設定を開き直し、保存されていない変更だけやり直します。アプリデータは消さないでください。';

  @override
  String get helpNote => 'ノートを保存できません。内容をコピーし、空き容量を確認してから保存し直してください。';

  @override
  String get helpPreview => '試聴できません。端末で音声を再生できるか確認し、ファイルを選び直してください。';

  @override
  String get helpLoginQr =>
      'maimai 公式アカウントから新しいログイン QR コードを取得し、画像全体またはログインリンクを使ってください。他の人に共有しないでください。';

  @override
  String get helpQrTitle => 'この QR コードは利用できません。';

  @override
  String get helpPermission => 'アカウントと操作権限を確認し、管理機能の場合は権限のある管理者に依頼してください。';

  @override
  String get helpLarge => '送信内容が大きすぎます。原本を残し、添付数を減らすか画像を圧縮して再送してください。';

  @override
  String get helpReadError => '現在この内容を読み込めません。';

  @override
  String get helpSaveError => '保存結果を確認できませんでした。';

  @override
  String get helpTechnical => '正常な応答を受け取れませんでした。';

  @override
  String get helpClock => '端末の日時を自動設定にし、信頼できる回線で画面を開き直してください。';

  @override
  String get helpFriendConsent =>
      '相手の Diving Fish アカウントを確認し、本人の端末で認証してもらってから比較します。自分の再連携は不要です。相手のログイン QR コードは求めないでください。';

  @override
  String get helpFriendTitle => 'このフレンドの成績を取得できません。';

  @override
  String get helpAuthTitle => '認証が完了していません。';

  @override
  String get helpReadRanking => 'ランキングを取得できません。';

  @override
  String get helpSearchTitle => '検索結果を表示できません。';

  @override
  String get helpOfflineTitle => 'オフラインのプレイヤーがいます。';

  @override
  String get helpOfflinePlayer =>
      'オフラインの人に通信を確認して部屋に戻ってもらい、全員がオンラインで準備できたらホストが開始してください。';

  @override
  String get helpAdminKey =>
      '管理キーの不足や前後の空白を確認してください。管理権限がない場合は戻り、報告にキーを含めないでください。';

  @override
  String get helpSyncSource =>
      '移行元で正しいアカウントと成績を確認してください。空の場合は移行元に同期し、反映後に移行します。';

  @override
  String get helpMigration =>
      '移行先の成績と両方のアカウントの認証を確認します。取り込み失敗が確定した場合だけ移行し直してください。';

  @override
  String get helpAudio =>
      'ダウンロードできません。通信環境と空き容量を確認し、別の曲を試します。この曲だけ失敗する場合は曲名をご報告ください。';

  @override
  String get helpRandom => '譜面を抽選できません。難易度やジャンルの条件を広げ、対象譜面があるか確認してください。';

  @override
  String get helpUnknownShort => '操作が反映されたか確認し、解決しなければ機能名と時刻をご報告ください。';

  @override
  String get helpCamera =>
      'カメラを使用できません。端末設定で ChiffonMai のカメラ権限を確認し、カメラを使う他のアプリを閉じて再試行してください。戻って画像を選ぶこともできます。';

  @override
  String get helpSaveHistory =>
      '成績と日付を控え、履歴を開き直して反映を確認します。変更がなければ空き容量を確認して再試行してください。';

  @override
  String get helpBind =>
      '筐体の本人確認が未完了です。アカウントを確認し、新しい自分の maimai QR コードの画像全体を使用してください。他の人には送らないでください。';

  @override
  String get helpSaveAccount => '認証情報を保存できません。空き容量と連携状態を確認し、未連携の場合のみ再認証してください。';

  @override
  String get helpCacheRead => 'キャッシュ容量を確認できません。';

  @override
  String get helpCacheClear => 'キャッシュの削除が完了しませんでした。';

  @override
  String get helpFullUnavailable =>
      '現在は全体同期が利用できません。成績だけなら通常同期を選び、新しい QR コードを使用してください。送信済みのコードは再利用できません。';

  @override
  String get helpScoreUncertain => '成績が保存されたか確認できません。';

  @override
  String get helpScoreChanged =>
      '同期中に連携先の成績が変わりました。まず更新し、最新の成績を確認してから再同期が必要か判断してください。';

  @override
  String get helpPartialScores =>
      '成績をすべて取得できませんでした。既存の記録を残し、後で連携先を確認してください。同じ譜面が欠ける場合はサービス、曲名、難易度をご報告ください。';

  @override
  String get helpMatchScores =>
      '楽曲データを更新し、両方のサービスに譜面があるか確認します。解決しない場合は曲名、譜面タイプ、難易度をご報告ください。';

  @override
  String get helpSyncHold => '筐体の成績を取得できません。先ほどの QR コードは再送せず、後で結果を確認してください。';

  @override
  String get helpRetryLimit => '現在、利用上限に達しています。';

  @override
  String get helpCheckInAccount =>
      'チェックイン中にアカウントが変わりました。アカウントを確認してから履歴を確認してください。';

  @override
  String get helpPickFile =>
      '端末に完全なファイルをダウンロードし、開けるか確認します。対応形式の原本を選んでください。拡張子を変更しても形式は変わりません。';

  @override
  String get helpSaveFolder =>
      'ファイル選択画面で端末内の書き込み可能なフォルダを選び、許可して再度書き出します。失敗した場合は空き容量や別の保存先を確認してください。';

  @override
  String get helpAfterSync => '成績は同期済みですが端末のデータは未更新です。';

  @override
  String get helpLink => 'リンクを開けません。既定のブラウザを設定し、アプリに戻って開き直してください。';

  @override
  String get helpStyle =>
      '筐体の装飾が反映されたか確認します。変化がなければアカウントと通信環境を確認し、後で再同期してください。';

  @override
  String get helpImageSave => '空き容量と写真の保存権限を確認し、重複しないよう写真アプリを確認してから再保存してください。';

  @override
  String get helpWallpaper =>
      '写真アプリで元画像が端末にあるか確認します。大きい画像は小さめの JPG または PNG に保存して選び直してください。';

  @override
  String get helpPickTitle => '選択したファイルを読み取れません。';

  @override
  String get flowTagSource => 'タグデータソース';

  @override
  String get flowGuessTagSourceHint =>
      'ソロ曲当てのヒントに表示する MASTER 譜面タグの取得元を選択します（次のラウンドから反映）';

  @override
  String guessLockedClues(int count) {
    return '確定ヒント（$count）';
  }

  @override
  String guessFilterSummary(String summary) {
    return '絞込：$summary';
  }

  @override
  String get guessModify => '変更';

  @override
  String get guessAllVersions => '全バージョン';

  @override
  String get guessAllGenres => '全ジャンル';

  @override
  String get guessStageRevealed => '公開済み';

  @override
  String get guessPromptRegion => '出題範囲';

  @override
  String get guessInfoEmptyTitle => 'ヒントなし · まずは1曲予想';

  @override
  String get guessInfoEmptyBody => '下の検索欄から好きな曲を入力し、緑・琥珀・灰と矢印で絞り込みましょう。';

  @override
  String get guessInferenceBoard => '推理ボード';

  @override
  String get guessAudioClipTab => '出題';

  @override
  String get guessAudioOriginalTab => '原曲';

  @override
  String get guessEndedTag => '終了';

  @override
  String get guessRemainingShort => '残';

  @override
  String get guessRemainingSongsShort => '残曲';

  @override
  String get guessDetailsShort => '詳細';

  @override
  String guessHitOnAttempt(int count) {
    return '$count回目で正解';
  }

  @override
  String get guessAlreadyRevealedChars => '公開済み：';

  @override
  String get guessNoLockedCluesYet => '一致ヒントはまだありません。もう1曲予想してみましょう';

  @override
  String get guessCoverHiddenTitle => 'ジャケット非表示';

  @override
  String get guessCoverHiddenBody => '記憶を頼りに下の検索欄から回答してください';

  @override
  String get guessOpenSettingsBroaden => '設定で条件を緩める';

  @override
  String get guessStageCrop => '一部切り抜き';

  @override
  String get guessStageFullCover => 'フルジャケット';

  @override
  String get guessStageFlash => 'フラッシュ記憶';

  @override
  String get guessStageTile => 'タイルめくり';

  @override
  String get guessStageChartPeek => '譜面クリップ';

  @override
  String get guessStageAlias => 'エイリアスヒント';

  @override
  String get guessStageLetters => '文字オープン';

  @override
  String get mpLobbyPlayersRange => '2〜6人対戦';

  @override
  String mpLobbyModesCount(int count) {
    return '$countモード';
  }

  @override
  String get mpLobbySupportedModes => '対応モード一覧';

  @override
  String get mpLobbyReconnectHint => '切断やバックグラウンド移行後も120秒間は座席が保持されます。';

  @override
  String get mpRoomSharedLeft => '共有残';

  @override
  String mpRoomWaitingForHostAction(String action) {
    return 'ホストが「$action」を押すのを待っています…';
  }

  @override
  String get mpRoomSpectating => '降参済み・観戦中';

  @override
  String get mpRoomSpectatingHint => '他のプレイヤーの回答または時間切れを待っています';

  @override
  String get mpRoomStandings => '現在の順位';

  @override
  String get chartExportIncludePv => 'PV 動画 (pv.mp4) を同梱';

  @override
  String get chartExportIncludePvSubtitle =>
      '対応曲の pv.mp4 を同梱します（未キャッシュ時は先にダウンロードし、容量が増えます）';

  @override
  String get chartExportPvUnavailableHint =>
      'PV を取得できませんでした（未対応曲または通信エラー）。pv.mp4 なしで譜面パッケージを書き出しました。';

  @override
  String get issueReportTitle => 'コンテンツを報告';

  @override
  String get issueReportHint =>
      '理由を選んで送信すると、この内容を管理者に送るメールが開きます。違反した内容は管理者が確認のうえ削除します。';

  @override
  String get issueReasonInappropriate => '性的・違法、その他の不適切な内容';

  @override
  String get issueHideContent => 'この内容を非表示';

  @override
  String get issueContentHiddenToast => '非表示にしました';

  @override
  String get issueContentActions => 'その他の操作';

  @override
  String get issueEditTitle => 'フィードバックを編集';

  @override
  String get issueEditAction => '編集';

  @override
  String get issueSaveChanges => '変更を保存';

  @override
  String get issueEditSuccess => '変更を保存しました';

  @override
  String get issueAuthorDelete => '削除';

  @override
  String get issueAuthorDeleteConfirmTitle => 'このフィードバックを削除しますか？';

  @override
  String get issueAuthorDeleteConfirmBody =>
      '本文・添付画像・コメント・投票記録が完全に削除され、元に戻せません。';

  @override
  String get issueAuthorDeletedToast => 'フィードバックを削除しました';

  @override
  String get issueCommentReplyAction => '返信';

  @override
  String issueCommentReplyingTo(String p0) {
    return '$p0 への返信';
  }

  @override
  String issueCommentReplyBanner(String p0) {
    return '$p0 に返信中';
  }

  @override
  String get issueCommentReplyImageFallback => '[画像]';

  @override
  String get nextPlayEditTitle => '次に遊ぶを編集';

  @override
  String get nextPlayEditEntry => '目標やメモを編集';

  @override
  String get nextPlayUpdated => '次に遊ぶを更新しました';

  @override
  String get featureSongBottle => '楽曲ボトル';

  @override
  String get featureSongBottleSubtitle => 'お気に入りの譜面を海へ流し、みんなの推薦を拾おう';

  @override
  String get bottleTabSalvage => '拾う';

  @override
  String get bottleTabCompose => '流す';

  @override
  String get bottleTabMine => '自分';

  @override
  String get bottleOceanActiveTitle => '漂流中のボトル';

  @override
  String get bottleOceanActiveUnit => '本';

  @override
  String get bottleDrawButton => '1本拾う';

  @override
  String get bottleLevelAll => 'すべて';

  @override
  String get bottleLevelLe11 => '≤11';

  @override
  String get bottleLevelUtage => '宴';

  @override
  String get bottleHeldBanner => '手元にキープ中 · プレイ後に感想を書いて流せます';

  @override
  String get bottleHeldCancel => '解除';

  @override
  String get bottleHoldButton => '手元キープ';

  @override
  String get bottleHeldButtonActive => 'キープ中';

  @override
  String get bottleHoldSavedToast => '手元にキープしました';

  @override
  String get bottleHoldClearedToast => 'キープを解除しました';

  @override
  String bottleStampMeta(String p0, String p1, String p2) {
    return '#$p0 · $p1/$p2 駅';
  }

  @override
  String get bottleSenderBadge => '送信者';

  @override
  String get bottleAnonymousName => '匿名プレイヤー';

  @override
  String get bottleAnonymousTag => '匿名';

  @override
  String get bottleViewChart => '譜面を見る';

  @override
  String get bottleAddToNextPlay => '+ 次に遊ぶ';

  @override
  String get bottleWriteAndRelease => '感想を書いて流す';

  @override
  String get bottleSkipAndRelease => '書かずに流す';

  @override
  String get bottleRedraw => '引き直す';

  @override
  String bottleFootprintsTitle(String p0) {
    return '漂流ログ（$p0 件）';
  }

  @override
  String get bottleFootprintsEmpty => 'まだ感想がありません。最初の1人になろう';

  @override
  String get bottleEmptyTitle => 'この海域は静かです';

  @override
  String get bottleEmptySubtitle =>
      '条件に合うボトルが見当たりません。フィルターを広げるか、最初の1本を流してみてください。';

  @override
  String get bottleResetFilterAndSeen => 'フィルターをリセット';

  @override
  String get bottleGoCompose => 'ボトルを流す';

  @override
  String get bottleComposeSongSection => 'おすすめする譜面';

  @override
  String get bottleComposeChangeSong => '曲を変更';

  @override
  String get bottleComposeSelectSongHint => 'タップして曲と難易度を選択';

  @override
  String get bottleComposeMessageLabel => 'メッセージ';

  @override
  String get bottleComposeMessageHint => 'おすすめ理由や練習ポイント、思い出などを書いてみよう…';

  @override
  String get bottleComposeMessageHelper => '5〜300文字・改行可。連絡先や不適切な語句は不可';

  @override
  String get bottleComposeAnonymousTitle => '匿名で流す';

  @override
  String get bottleComposeAnonymousSubtitle => 'アバターとニックネームを非公開にします';

  @override
  String get bottleComposePreviewLabel => '表示プレビュー';

  @override
  String get bottleComposeSubmit => '海へ流す';

  @override
  String get bottleComposeSongRequired => '先に曲と難易度を選んでください';

  @override
  String get bottleComposeMessageTooShort => '5文字以上で入力してください';

  @override
  String bottleComposeSuccess(String p0) {
    return '海へ流しました！#$p0';
  }

  @override
  String get bottlePickerTitle => '曲と難易度を選ぶ';

  @override
  String get bottlePickerSearchHint => '曲名・アーティスト・別名・ID で検索';

  @override
  String get bottlePickerChooseDifficulty => '難易度を選択';

  @override
  String get bottlePickerEmpty => '一致する曲が見つかりません';

  @override
  String get bottleReleaseSheetTitle => '感想を書いて海へ戻す';

  @override
  String get bottleReleaseHint => 'プレイした感想や次のプレイヤーへの一言をどうぞ…';

  @override
  String get bottleReleaseAnonTitle => '匿名で投稿';

  @override
  String get bottleReleaseAnonSubtitle => '匿名プレイヤーとして表示します';

  @override
  String get bottleReleaseSubmitWithMsg => '感想を付けて流す';

  @override
  String get bottleReleaseSubmitPlain => '書かずに流す';

  @override
  String get bottleReleaseMsgTooShort => '2文字以上で入力するか「書かずに流す」を選んでください';

  @override
  String get bottleReleasedWithMsgToast => '感想を添えて海へ戻しました';

  @override
  String get bottleReleasedPlainToast => '海へ戻しました';

  @override
  String get bottleArchivedToast => 'このボトルは旅を終えてアーカイブされました';

  @override
  String bottleMineSentTab(String p0) {
    return '流したボトル ($p0)';
  }

  @override
  String bottleMineRepliedTab(String p0) {
    return '感想 ($p0)';
  }

  @override
  String get bottleMineSentEmpty => 'まだボトルを流していません';

  @override
  String get bottleMineRepliedEmpty => 'まだ感想を書いていません';

  @override
  String bottleStatusDrifting(String p0, String p1) {
    return '漂流中 · $p0/$p1';
  }

  @override
  String get bottleStatusArchived => 'アーカイブ済み';

  @override
  String get bottleRecallButton => '回収';

  @override
  String get bottleRecallConfirmTitle => 'このボトルを回収・削除しますか？';

  @override
  String bottleRecallConfirmBody(String p0) {
    return '#$p0 と紐づく感想を海から完全に削除します。元に戻せません。';
  }

  @override
  String bottleRecalledToast(String p0) {
    return 'ボトル #$p0 を回収しました';
  }

  @override
  String bottleReceivedRepliesCount(String p0) {
    return '$p0 件の感想';
  }

  @override
  String get bottleViewReplies => '感想を見る';

  @override
  String get bottleCollapseReplies => '閉じる';

  @override
  String bottleFromBottleMeta(String p0, String p1) {
    return '#$p0 · $p1 のボトル';
  }

  @override
  String get bottleRulesTitle => '漂流ルールと重み付け';

  @override
  String get bottleRulesWeightTitle => '動的重み付け';

  @override
  String get bottleRulesWeightBody =>
      '新しいボトルは優先的に拾われやすく、回数が増えるにつれて自然に重みが下がります。';

  @override
  String get bottleRulesArchiveTitle => '自動アーカイブ';

  @override
  String get bottleRulesArchiveBody =>
      '20回の漂流、10件の感想、または30日経過で公開プールから外れ、「自分」から振り返れます。';

  @override
  String get bottleRulesPrivacyTitle => '匿名性と安全性';

  @override
  String get bottleRulesPrivacyBody =>
      '送信も感想も匿名を選べます。不適切な内容は右上の「⋯」から報告・ブロックできます。';

  @override
  String get bottleRulesConfirm => '了解';

  @override
  String get bottleHeldGoneToast => 'キープしていたボトルはアーカイブまたは回収されました';

  @override
  String get bottleModHideToast => '非表示にしました';

  @override
  String get bottleReportTitle => 'ボトル内容を報告';

  @override
  String get bottleReportHint =>
      '理由を選ぶと運営に直接通報できます。投稿をすぐに非表示にするには、投稿者もブロックしてください。';

  @override
  String get bottleBlockHint =>
      'この端末では匿名投稿を含め、この人のボトルと感想が非表示になります。画面上部のブロック一覧から解除できます。';

  @override
  String get bottleBlockAuthor => '投稿者をブロック';

  @override
  String get bottleBlocksHint =>
      'この端末のボトルにのみ適用されます。匿名性を守るため、番号と日時のみ表示します。コメントのブロックは設定で管理できます。';

  @override
  String bottleBlockDone(String p0) {
    return '投稿者をブロックしました（#$p0）';
  }

  @override
  String get bottleDeleteNote => 'この感想を削除しますか？元に戻せません。';

  @override
  String get bottleNoteDeleted => '感想を削除しました';

  @override
  String get bottleSafety =>
      '譜面の感想を共有しましょう。嫌がらせ、性的な内容、ヘイトスピーチ、広告、連絡先の交換は禁止です。匿名でも運営は違反の確認にアカウントを特定できます。お問い合わせは下記まで。';

  @override
  String get bottleSafetyReason => '性的な内容・差別・脅迫';

  @override
  String get bottleReleaseConflict =>
      'このボトルは無効です。マイページで感想の投稿状況を確認してから、もう一度拾ってください。';

  @override
  String get bottleModerationUnavailable =>
      'ボトルの管理機能は現在利用できません。しばらくしてからお試しください。通報用のメールアドレスはボトルのルールに記載されています。';

  @override
  String get issueDiagnosticsToggleTitle => '直近の診断ログを添付（任意）';

  @override
  String get issueDiagnosticsToggleSubtitle =>
      '既定ではオフ。開発者のみ閲覧可能で 7 日後に自動失効し、公開本文・コメント・連絡先には表示されません。';

  @override
  String get issueDiagnosticsPrivacyNote =>
      '自動マスクではすべての個人情報を完全に除外できません。送信前にプレビューで確認してください。オフにするか種別を切り替えると一時ログは即座に消去されます。';

  @override
  String get issueDiagnosticsLoading => '直近のログを抽出してマスクしています…';

  @override
  String issueDiagnosticsSummary(String p0, String p1) {
    return '準備完了：$p0 行 · $p1 KB（UTF-8）';
  }

  @override
  String get issueDiagnosticsPreviewButton => '送信するログを確認';

  @override
  String get issueDiagnosticsRemoveButton => '添付を外す';

  @override
  String get issueDiagnosticsPreviewTitle => '送信する診断ログ';

  @override
  String get issueDiagnosticsPreviewNotice =>
      '以下の内容は今回の不具合報告に非公開で添付され、開発者のみ閲覧できます（7 日後に失効）。自動マスクで除外しきれない情報がないかご確認ください。';

  @override
  String get issueDiagnosticsKeepButton => '添付を維持';

  @override
  String get issueDiagnosticsEmpty => '添付できる直近のログはありません。そのまま送信できます。';

  @override
  String get issueDiagnosticsLoadFailed => '直近のログを抽出できませんでしたが、そのまま送信できます。';

  @override
  String get helpIssueSubmitUncertain =>
      '送信が完了したか確認できませんでした。重複送信を避けるため、先に「フィードバックセンター → 自分の投稿」で記録の有無を確認してください。';

  @override
  String issueUnreadBannerTitle(String p0) {
    return 'あなたの投稿 $p0 件に新しい公式更新があります';
  }

  @override
  String get issueUnreadBannerViewMine => '自分の投稿を見る';

  @override
  String get issueUnreadNewReply => '開発者の新着返信';

  @override
  String get issueUnreadStatusChanged => 'ステータス更新';

  @override
  String get issueUnreadVersionChanged => '対象バージョン変更';

  @override
  String get issueUnreadProgressUpdated => '対応状況更新';

  @override
  String get issueUnreadNewTag => '新着';

  @override
  String get artistProfile => 'アーティスト情報';

  @override
  String get artistWorks => '関連楽曲';

  @override
  String get artistCharts => '譜面数';

  @override
  String get artistPlayedCharts => 'プレイ済み';

  @override
  String get artistEntry => 'アーティスト情報を見る';

  @override
  String get artistScoreSectionTitle => 'プレイ状況・成績統計';

  @override
  String get artistScoreNotSyncedTitle => 'ローカル成績が未同期です';

  @override
  String get artistScoreNotSyncedHint =>
      '「マイページ」で成績を更新すると、このアーティストの成績統計を確認できます。';

  @override
  String get artistScoreNeverPlayedTitle => 'このアーティストの譜面は未プレイです';

  @override
  String artistScoreNeverPlayedHint(String p0, String p1) {
    return '収録楽曲 $p0 曲・$p1 譜面。プレイ後に成績を更新すると統計が表示されます。';
  }

  @override
  String artistPlayedProgressLabel(String p0, String p1, String p2, String p3) {
    return 'プレイ済み $p0/$p1 曲 · $p2/$p3 譜面';
  }

  @override
  String get artistAvgAchievement => '平均達成率';

  @override
  String get artistBestAchievement => '最高達成率';

  @override
  String get artistSortVersion => '新バージョン順';

  @override
  String get artistSortConstant => '最高定数順';

  @override
  String get artistSortAchievement => '自己ベスト順';

  @override
  String get artistFilterAllTypes => '全タイプ';

  @override
  String get artistCopyName => 'アーティスト名をコピー';

  @override
  String artistSongPlayedRatio(String p0, String p1) {
    return '$p0/$p1 譜面済';
  }

  @override
  String surveyDeadlineLabel(String p0) {
    return '締切 $p0';
  }

  @override
  String get surveyEndedBannerTitle => 'このイベントまたはアンケートは終了しました';

  @override
  String get surveyEndedBannerBody =>
      '新しい回答や編集の受付は終了しました。公開された統計結果は引き続き閲覧できます。';

  @override
  String get surveyNotStartedBannerTitle => 'このイベントまたはアンケートはまだ開始されていません';

  @override
  String get surveyNotStartedBannerBody => '開始時刻以降にあらためてご参加ください。';

  @override
  String get surveyOpenSongDetail => '楽曲詳細を見る';

  @override
  String get livePortraitTitle => '動く立ち絵プレビュー';

  @override
  String get livePortraitSettingsHint =>
      '完全自社実装の Flutter プレイヤー（chiffon-motion/1）。ローカルの .zip アニメパック読み込み、または HTTPS のリモートカタログからのオンデマンド取得に対応します。';

  @override
  String get livePortraitOpenButton => 'プレビューを開く';

  @override
  String get livePortraitImportButton => '.zip を読み込む';

  @override
  String livePortraitImportSuccess(String p0) {
    return '立ち絵パック「$p0」を読み込みました';
  }

  @override
  String get livePortraitDownloadButton => 'ダウンロード';

  @override
  String get livePortraitUpdateButton => '更新';

  @override
  String get livePortraitUseButton => '使用';

  @override
  String livePortraitDownloadSuccess(String p0) {
    return '立ち絵パック「$p0」をダウンロードしました';
  }

  @override
  String get livePortraitCatalogConfigButton => 'カタログ設定';

  @override
  String get livePortraitCatalogDialogTitle => 'リモートカタログを設定';

  @override
  String get livePortraitCatalogDialogHint =>
      'HTTPS の catalog.json URL を入力してください。空欄の場合はローカル読み込みと内蔵サンプルのみ使用します。';

  @override
  String get livePortraitCatalogUrlError =>
      '有効な https:// URL を入力するか、空欄にしてください。';

  @override
  String get livePortraitTriggerAction => 'リアクション再生';

  @override
  String get livePortraitPause => '一時停止';

  @override
  String get livePortraitResume => '再生';

  @override
  String get livePortraitSourceBuiltin => '内蔵サンプル';

  @override
  String get livePortraitSourceLocal => 'ローカル';

  @override
  String get livePortraitSourceRemote => 'リモート';

  @override
  String get livePortraitProceduralBadge => 'プログラム生成ベクター';

  @override
  String livePortraitModelMeta(String p0, String p1, String p2) {
    return '$p0 ノード · $p1 モーション · $p2';
  }

  @override
  String get livePortraitTapHint =>
      'キャンバスをタップするとランダム動作を再生します。バックグラウンド時や視差効果オフ時は省電力のため自動停止します。';

  @override
  String get livePortraitInstalledTitle => '読み込み済みパック';

  @override
  String get livePortraitRemoteTitle => 'オンデマンド取得';

  @override
  String get livePortraitRemoteEmptyHint =>
      'リモートカタログが未設定です。右上の「カタログ設定」から HTTPS の catalog.json を登録するか、ローカルの .zip パックを読み込んでください。';

  @override
  String get livePortraitRemoteNoItems => 'このカタログに利用可能なパックがありません。';

  @override
  String get livePortraitDeleteTitle => 'パックを削除';

  @override
  String livePortraitDeleteConfirm(String p0) {
    return '「$p0」とローカルキャッシュを削除しますか？';
  }

  @override
  String get livePortraitMute => 'ミュート';

  @override
  String get livePortraitUnmute => '音声をオン';

  @override
  String get livePortraitInUseBadge => '使用中';

  @override
  String get livePortraitSearchHint => 'パートナー名を検索';

  @override
  String get livePortraitSearchEmpty => '該当するパートナーがありません';

  @override
  String livePortraitPartnerCount(String p0) {
    return '$p0 人';
  }

  @override
  String livePortraitMotionVoiceSize(String p0, String p1) {
    return 'アニメ $p0 · 音声 $p1';
  }

  @override
  String get livePortraitVoiceReady => '音声あり';

  @override
  String get livePortraitVoiceMissing => '音声なし';

  @override
  String get livePortraitCatalogResetHint => '空欄にするとデフォルトのサーバーカタログに戻ります。';

  @override
  String livePortraitStorageSummary(String p0, String p1) {
    return '$p0 件キャッシュ · 合計 $p1';
  }

  @override
  String get livePortraitTapHintWithVoice =>
      'キャンバスをタップするとランダム動作と音声を再生します。バックグラウンド時や視差効果オフ時は自動停止します。';

  @override
  String get livePortraitPartnerPickerTitle => 'パートナーを選んでダウンロード';

  @override
  String get livePortraitLocalSectionTitle => '内蔵・ローカル';

  @override
  String get livePortraitVoiceUpdateHint => '音声更新あり';

  @override
  String get settingsAdvancedAppearanceTitle => '高度な外観とエフェクト';

  @override
  String get settingsAdvancedAppearanceSubtitle => '表示モード · 装飾画像 · 紙吹雪・波形バー';

  @override
  String get constantTable => '定数表';

  @override
  String get ocrUploadRejected => '画像を送信できませんでした。JPG または PNG を選び直してください。';

  @override
  String get lxLocal => '落雪の端末内履歴';

  @override
  String get lxKey => '落雪の開発者 API キー';

  @override
  String get lxSaved => '保存したキーを使う場合は空欄';

  @override
  String get lxRecent => '最近のプレイ';

  @override
  String get lxVersion => 'バージョン番号（空欄で中国版を順次確認）';

  @override
  String get lxHint =>
      '現在の落雪アカウントのみ対象です。キーは安全に端末に保存し、落雪にのみ送信します。履歴は端末内のみです。最近のプレイは1回最大50件です。譜面別履歴は楽曲詳細で同期できます。';

  @override
  String get lxClear => 'このアカウントの開発者キーと端末内の落雪履歴をすべて削除しますか？通常のスコアは残ります。';

  @override
  String get lxAccess => '開発者キーを確認し、落雪でスコアと履歴への第三者アクセスを許可して再試行してください。';

  @override
  String get lxAccount => 'スコア同期で自分の落雪アカウントに切り替え、この画面を開き直してください。';

  @override
  String get lxNetwork => '履歴を取得できません。接続とバージョン番号を確認し、後で再同期してください。';

  @override
  String get lxStorage => '保存領域を確認し、画面を開き直して履歴を確認してください。';

  @override
  String get lxUploaded => 'アップロード';

  @override
  String get lxPlayed => 'プレイ';

  @override
  String get xpInteraction =>
      '当日に成長センターを開くと、新規コメントで+3、新規評価で+2（各1日1回）。同じコメントや同じ譜面への再評価は対象外です。';

  @override
  String get exportChartRates => '譜面ごとの達成率を表示';

  @override
  String get exportChartRatesHint => '1行10枚、ジャケットの下に達成率を表示。未プレイは — で表示';

  @override
  String get muriInner => '早判定';

  @override
  String get muriOuter => '外周誤反応';

  @override
  String get muriTail => '巻き込み';

  @override
  String get muriHands => '多押し';

  @override
  String get muriOverlap => '重なり';

  @override
  String get muriDynamic => '主要な干渉';

  @override
  String get muriStatic => '事前警告';

  @override
  String get muriStars => '星ごと';

  @override
  String get muriDynamicHelp => '標準的な動きでシミュレーション。下のラベルで絞り込めます。';

  @override
  String get muriStaticHelp => '譜面時間とセンサーから事前警告します。主要な干渉と重複する場合があります。';

  @override
  String get muriAll => '全動作';

  @override
  String get muriShift => 'タイミング調整';

  @override
  String get muriPlan => '対策案';

  @override
  String get muriLeft => '左手';

  @override
  String get muriRight => '右手';

  @override
  String get muriBoth => '両手';

  @override
  String get muriUnassigned => '未割当';

  @override
  String get muriDetour => '迂回';

  @override
  String get muriButton => '外ボタン';

  @override
  String get muriLate => '開始を遅らせる';

  @override
  String get muriPlanHelp => '外ボタン・遅らせ・タイミング調整・迂回で干渉回避を試みます。速さや手の届く範囲にご注意ください。';

  @override
  String get muriAdjusted => 'おすすめ調整';

  @override
  String get muriUnsolved => '残る干渉';

  @override
  String get riskTitle => '譜面リスク分析';

  @override
  String get riskSubtitle => '巻き込み・早判定・対策をオフライン確認';

  @override
  String get riskSearch => '端末内の曲名・ID を検索';

  @override
  String get riskEmpty => 'キャッシュ済みの譜面がありません';

  @override
  String get riskError => 'この譜面を分析できません';

  @override
  String get riskNoStars => 'この譜面にスライドはありません';

  @override
  String get riskHigh => '高リスク';

  @override
  String get riskNear => '誤反応しやすい';

  @override
  String get riskLow => '低許容度';

  @override
  String get riskClear => '大きなリスクなし';

  @override
  String get riskUnknown => '判定不可';

  @override
  String get riskPeak => '最大リスク';

  @override
  String get riskCount => '標準判定で早く完了';

  @override
  String get riskPartial => '一部の条件で判定不可';

  @override
  String get riskTail => '巻き込み注意';

  @override
  String get riskSlow => '遅い星の警告';

  @override
  String get riskDefault => '標準判定で早く完了';

  @override
  String get riskExtra => '追加試行のみで発生';

  @override
  String get riskRoute => '判定順（… は飛ばした区間）';

  @override
  String get riskHint =>
      '標準モデルで早判定を確認し、遅い星は警告にします。接触範囲とタイミングを変えた試行で6回以上なら「誤反応しやすい」、それ以外は「低許容度」です。A 区通過後 150 ms 以内の打鍵も確認します。練習の目安です。';

  @override
  String get riskMarkers => '再生時に要注意スライドの終点を表示';

  @override
  String get riskShowAll => '全スライドを表示';

  @override
  String get riskNone => '表示できる危険箇所はありません';

  @override
  String get riskEarly => '最大早判定';

  @override
  String get riskTrials => '発生';

  @override
  String get riskCause => '干渉候補';

  @override
  String get riskMixed => '複数の接触';

  @override
  String get riskTips => '巻き込み対策のヒントを表示';

  @override
  String get riskDelay => '終点時刻を保って開始を遅らせる目安';

  @override
  String get riskButton => '外ボタンを使って内画面の誤反応を避けられます。';

  @override
  String get riskJump => 'ここから再生';

  @override
  String get riskTabOverview => 'リスク概要';

  @override
  String get riskTabSolutions => '対策案';

  @override
  String get riskTabStars => '星ごと';

  @override
  String get riskAnalyzing => '譜面の軌道をオフライン分析中…';

  @override
  String get riskErrorHint => '譜面ファイルが揃っているか確認して再試行してください。';

  @override
  String get riskEmptyHint => '楽曲詳細で譜面を一度再生してから、ここで更新してください。';

  @override
  String get riskSearchEmpty => '一致する譜面が見つかりません';

  @override
  String get riskSearchEmptyHint => '別のキーワードを試すか、検索をクリアしてください。';

  @override
  String get riskPickDifficulty => '確認する難易度を選択';

  @override
  String get riskClearTitle => '明らかな無理配置は見つかりません';

  @override
  String get riskClearSummary => '標準的な動きでは早判定や重なりは検出されませんでした。';

  @override
  String riskClearWithHints(int count) {
    return '直接の干渉はありません。下に許容度の参考警告が $count 件あります。';
  }

  @override
  String riskFoundTitle(int count) {
    return '注意が必要な箇所が $count 件';
  }

  @override
  String get riskFoundSummary => '「ここから再生」を押すと、メトロノーム上に位置を表示します。';

  @override
  String get riskStatConflicts => '主要な干渉';

  @override
  String get riskStatRiskyStars => '注意の星';

  @override
  String get riskStatFixes => '対策候補';

  @override
  String get riskSecondaryTitle => '補足警告と許容度の注意';

  @override
  String riskSecondarySubtitle(int count) {
    return '$count 件 · 厳しめの条件や事前計算で検出';
  }

  @override
  String get riskViewDetails => '判定の詳細を見る';

  @override
  String get riskHideDetails => '詳細を閉じる';

  @override
  String get riskPracticeTip => '練習のヒント';

  @override
  String get riskModelInfoTitle => '検出ルールとモデル説明';

  @override
  String get riskRetry => '再分析';

  @override
  String get riskLoop => 'ループ';

  @override
  String get riskAll => 'すべて';

  @override
  String get riskOnlyRisky => '注意の星のみ';

  @override
  String get riskIncludeTight => '低許容度も含む';

  @override
  String riskStarBadge(int num) {
    return '★$num';
  }

  @override
  String riskMetronomeCount(int count) {
    return '$count件の注意';
  }

  @override
  String get riskTagEarly => '早判定';

  @override
  String get riskTagOuter => '外周';

  @override
  String get riskTagTail => '巻込';

  @override
  String get riskTagHands => '多押';

  @override
  String get riskTagOverlap => '重複';

  @override
  String get riskTagSlow => '遅星';

  @override
  String get riskTagTight => '注意';

  @override
  String riskHeadlineSlideEarly(int star, String path, int ms) {
    return '★$star（$path）が約 $ms ms 早く完了する可能性';
  }

  @override
  String riskHeadlineSlideSlow(int star, String path, int ms) {
    return '遅い星 ★$star（$path）が約 $ms ms 早く完了する可能性';
  }

  @override
  String riskHeadlineTail(String target) {
    return '$target がスライド終端に巻き込まれる可能性';
  }

  @override
  String riskHeadlineOuter(String target) {
    return '$target の外ボタン入力が次のノーツを吸う可能性';
  }

  @override
  String riskHeadlineHands(int hands) {
    return '同時に $hands 本の手が必要になります';
  }

  @override
  String riskHeadlineOverlap(String target) {
    return '$target が同じ位置で重なり、抜けや遅れの原因になります';
  }

  @override
  String riskHeadlineStarTail(int star, String path) {
    return '★$star（$path）に巻き込みの注意';
  }

  @override
  String riskDetailAffected(String target) {
    return '対象：$target';
  }

  @override
  String riskDetailTrigger(String source) {
    return '原因：$source';
  }

  @override
  String riskDetailEarlyMs(int ms) {
    return '最大 $ms ms 早い';
  }

  @override
  String riskDetailLateMs(int ms) {
    return '間隔 約 $ms ms';
  }

  @override
  String riskDetailTailAreas(int lane, int ms) {
    return 'A$lane 通過後 $ms ms 以内に打鍵';
  }

  @override
  String riskDetailTrials(int total, int hits) {
    return '$total 試行中 $hits 回発生';
  }

  @override
  String riskDetailRoute(String route) {
    return '判定順：$route';
  }

  @override
  String get riskAdviceButton => '外ボタンで叩いて内画面の誤反応を回避';

  @override
  String riskAdviceDelay(int ms) {
    return '終点は保ちつつ開始を約 $ms ms 遅らせる';
  }

  @override
  String riskAdviceShift(String ms) {
    return 'タイミングを $ms ms 調整してみる';
  }

  @override
  String get riskAdviceDetour => '外側に迂回して干渉するセンサーを避ける';

  @override
  String get riskTileSafe => '明らかな無理配置なし';

  @override
  String riskTileFound(int high) {
    return '高リスク $high 件';
  }

  @override
  String riskTileFoundBoth(int high, int warn) {
    return '高リスク $high 件 · 注意 $warn 件';
  }

  @override
  String riskTileWarn(int warn) {
    return '注意 $warn 件';
  }

  @override
  String get riskTileBadgeSafe => '安全';

  @override
  String riskTileBadgeCount(int count) {
    return '$count 件';
  }

  @override
  String riskHandsCount(int hands) {
    return '$hands手';
  }

  @override
  String get riskNoFixes => '調整が必要な動作はありません';

  @override
  String get riskNoFixesHint => '干渉が残る場合、現在のルールでは回避案が見つかっていません。';

  @override
  String get riskNoRemaining => '調整後の残り干渉はありません';

  @override
  String get riskNoUnassigned => 'すべての動作に左右手を割り当て済みです';

  @override
  String get riskNoRiskyStars => '注意が必要なスライドはありません';

  @override
  String riskNoteKey(String index) {
    return '$index番ボタン';
  }

  @override
  String riskNoteHold(String index) {
    return '$index番ホールド';
  }

  @override
  String riskNoteTouch(String zone) {
    return '$zone タッチ';
  }

  @override
  String riskNoteTouchHold(String zone) {
    return '$zone タッチホールド';
  }

  @override
  String riskNoteSlide(String path) {
    return '$path スライド';
  }

  @override
  String get riskSourceLicenses => '検出の参考元とライセンス';

  @override
  String get riskResetSearch => '検索をクリア';

  @override
  String get riskStatTotalStars => '総星数';

  @override
  String get riskStatHigh => '高リスク';

  @override
  String get riskStatNear => '誤反応';

  @override
  String get riskStatLow => '低許容';

  @override
  String get riskStatTail => '巻込注意';

  @override
  String get lxLimited => 'しばらくしてから再同期してください。';

  @override
  String get lxPartial => '取得済みの履歴を保存しました。後で次のバージョンを再試行してください';

  @override
  String get lxEmpty => '記録が見つかりません。端末内の履歴は保持されています。';

  @override
  String get chartToolsTitle => '譜面ツール';

  @override
  String get chartToolsPracticeSubtitle => 'AB ループ・速度変更練習';

  @override
  String chartToolsLoopRound(int round) {
    return 'ループ $round 周目';
  }

  @override
  String get chartToolsNotesSubtitle => '区間ごとに運指をメモ';

  @override
  String chartToolsNotesCount(int count) {
    return '$count 件メモ済み';
  }

  @override
  String get chartToolsSourceTitle => 'Simai ソース';

  @override
  String get chartToolsSourceSubtitle => '盤面に譜面データを重ね表示';

  @override
  String get homeThemeDialogSubtitle => 'よく使う外観を素早く切替。詳細はシステム設定へ';

  @override
  String get recentPlayTitle => '最近のプレイ';

  @override
  String get recentPlaySubtitle => 'LXNS の直近 50 曲のプレイ履歴を表示';

  @override
  String get recentPlayTabRecent50 => '直近 50 曲';

  @override
  String get recentPlayTabHistory => '送信履歴';

  @override
  String get recentPlayNeedLuoxueTitle => '先に LXNS へ切り替えてください';

  @override
  String get recentPlayNeedLuoxueHint =>
      '最近のプレイ履歴は LXNS から取得します。ホームでデータソースを「LXNS」に切り替え、同期してからご覧ください。';

  @override
  String get recentPlayEmptyTitle => 'プレイ履歴がありません';

  @override
  String get recentPlayEmptyHint =>
      '直近のプレイ記録が見つかりません（LXNS は増分同期された直近 50 曲のみ保持します）。時間をおいて更新するか、単曲の送信履歴は楽曲詳細からご確認ください。';

  @override
  String get recentPlayPrivacyAction => '自分のキーで接続';

  @override
  String get recentPlayPersonalKeyTitle => 'LXNS 開発者キー';

  @override
  String get recentPlayPersonalKeyHint =>
      '端末の安全なストレージにのみ保存され、サーバーやバックアップを経由せず LXNS に直接接続します。「Rating履歴」と共通です。';

  @override
  String get recentPlayPersonalKeySaved => 'キーを保存済み（空欄のまま保存すると維持）';

  @override
  String get recentPlayPersonalKeyInputLabel => 'LXNS 開発者 API キー';

  @override
  String get recentPlayPersonalKeyClear => 'キーを削除';

  @override
  String get recentPlayPersonalKeyCleared => 'キーを削除しました';

  @override
  String get recentPlayPersonalKeySavedToast => 'キーを保存しました';

  @override
  String get recentPlayCacheHint => 'ローカルキャッシュを表示中。引っ張るか更新ボタンで最新化できます。';

  @override
  String recentPlayServerCacheHint(String time) {
    return '$time 更新（キャッシュ）';
  }

  @override
  String recentPlayPlayedAt(String time) {
    return 'プレイ $time';
  }

  @override
  String recentPlayUploadedAt(String time) {
    return '送信 $time';
  }

  @override
  String get recentPlayUsingPersonalKey => '自分のキーで直接接続中';

  @override
  String recentPlayCountSummary(int count) {
    return '$count 件の記録';
  }

  @override
  String get recentPlaySaveAndRefresh => '保存して更新';

  @override
  String get recentPlayRefreshTooltip => '記録を更新';

  @override
  String get b50HistoryImportImage => '画像を追加';

  @override
  String get b50HistoryImportJson => 'JSON を読込';

  @override
  String get b50HistoryExportJson => 'JSON をコピー';

  @override
  String get b50HistoryExportJsonCopied => 'Best50 履歴 JSON をコピーしました';

  @override
  String get b50HistoryBadgeImage => '画像保存';

  @override
  String get b50HistoryBadgeStructured => '完全データ';

  @override
  String get b50HistoryLosslessDetectedTitle => 'ChiffonMai の可逆画像を検出しました';

  @override
  String b50HistoryLosslessDetectedBody(int rating, int sdCount, int dxCount) {
    return 'Rating $rating（旧曲 $sdCount 曲 / 新曲 $dxCount 曲）をそのまま復元できます。完全な履歴スナップショットとして保存しますか？';
  }

  @override
  String get b50HistoryImportImageDialogTitle => '過去の Best50 画像を保存';

  @override
  String get b50HistoryImportImageHint =>
      '元の画像を端末に保存していつでも高画質で見返せます。他ツール製の画像にも対応しています。';

  @override
  String get b50HistoryDateLabel => '記録日';

  @override
  String get b50HistoryRatingOptionalLabel => '合計 Rating（任意）';

  @override
  String get b50HistoryNoteOptionalLabel => 'メモ（任意）';

  @override
  String get b50HistoryImageSaved => 'Best50 画像を保存しました';

  @override
  String get b50HistoryLosslessSaved => 'Best50 履歴を復元して保存しました';

  @override
  String get b50HistoryJsonImported => 'Best50 履歴を読み込みました';

  @override
  String get b50HistoryJsonPasteTitle => 'Best50 JSON を読み込む';

  @override
  String get b50HistoryJsonPasteHint =>
      'アプリからコピーした JSON を貼り付けるか、.json ファイルを選択してください。';

  @override
  String get b50HistoryPickJsonFile => 'JSON ファイルを選択';

  @override
  String get b50HistoryImageMissing => '保存した画像が見つかりません';

  @override
  String get b50HistoryImportFailed => '読み込みに失敗しました。形式を確認して再試行してください。';

  @override
  String get b50HistorySaveAction => '記録を保存';

  @override
  String get b50HistoryRatingUnknown => 'Rating 未入力';

  @override
  String get b50HistoryImportJsonLabel => 'スナップショット JSON';

  @override
  String get livePortraitActionIdle => '待機';

  @override
  String get livePortraitActionWelcome => 'あいさつ';

  @override
  String get livePortraitActionFun => 'よろこび';

  @override
  String get livePortraitActionSad => 'しょんぼり';

  @override
  String get livePortraitVoiceLibraryButton => 'ボイス';

  @override
  String livePortraitVoiceCountBadge(int count) {
    return 'ボイスあり · $count 件';
  }

  @override
  String get livePortraitVoiceSheetTitle => 'パートナーボイス試聴';

  @override
  String get livePortraitVoiceSheetSubtitle => 'タップしたボイスに合わせてリアクションします';

  @override
  String get livePortraitVoiceGroupGreeting => '登場・なかよしボイス';

  @override
  String get livePortraitVoiceGroupGenre => 'ジャンル紹介';

  @override
  String get livePortraitVoiceGroupGameplay => '開始・プレイ中ボイス';

  @override
  String get livePortraitVoiceGroupSystem => '案内・日常セリフ';

  @override
  String livePortraitVoiceCueItem(int index) {
    return 'ボイス #$index';
  }

  @override
  String get scoreChangeHomeCardTitle => '前回の同期から';

  @override
  String get scoreChangeJustNow => 'たった今';

  @override
  String scoreChangeMinutesAgo(int count) {
    return '$count 分前';
  }

  @override
  String scoreChangeHoursAgo(int count) {
    return '$count 時間前';
  }

  @override
  String scoreChangeDaysAgo(int count) {
    return '$count 日前';
  }

  @override
  String scoreChangeNextPlayCompleted(int count) {
    return '予定曲 $count 曲達成';
  }

  @override
  String scoreChangeNextPlayBannerTitle(int count) {
    return '「次に遊ぶ」$count 曲を達成';
  }

  @override
  String get scoreChangeNextPlayViewQueue => '次に遊ぶを見る';

  @override
  String scoreChangeViewAllDetail(int count) {
    return '全 $count 件の詳細を見る';
  }

  @override
  String get scoreChangeDismissTooltip => 'このサマリーを閉じる';

  @override
  String get scoreChangeExpandTooltip => '詳細を展開・折りたたむ';

  @override
  String get livePortraitHomeCompanionTitle => 'ホーム画面パートナー';

  @override
  String get livePortraitHomeCompanionSubtitle =>
      '初期オフ · オンにするとホームで選択中のパートナーと触れ合えます';

  @override
  String get livePortraitHomeCompanionEnabledToast => 'ホーム画面パートナーをオンにしました';

  @override
  String get livePortraitHomeCompanionDisabledToast => 'ホーム画面パートナーをオフにしました';

  @override
  String get livePortraitHomeIdlePrompt => 'タップしてあいさつしよう';

  @override
  String get livePortraitHomeSpeaking => 'ボイス再生中…';

  @override
  String get livePortraitHomeInteractButton => 'ふれあう';

  @override
  String get livePortraitHomeSwitchButton => '切替';

  @override
  String get settingsGroupThemeDisplay => 'テーマと表示';

  @override
  String get settingsGroupBackgroundCompanion => '背景とパートナー';

  @override
  String get settingsGroupMoreDetails => 'その他の詳細';

  @override
  String get settingsGroupSongDetail => '楽曲詳細と譜面';

  @override
  String get settingsGroupSearchGesture => '検索とジェスチャー';

  @override
  String get settingsGroupGeneralUpdate => '一般とアップデート';

  @override
  String get settingsChangeAction => '変更';

  @override
  String get autoSyncCredentialsGroup => '認証情報とID';

  @override
  String get autoSyncQueueAndRulesGroup => 'キューとルール';

  @override
  String get autoSyncCabinetReady => '準備完了';

  @override
  String get autoSyncCabinetPending => '未連携';

  @override
  String get autoSyncCabinetSharedHint => '連携済み · 全データソース共通';

  @override
  String get autoSyncFishAuthReady => 'OAuth 書き込み権限は正常';

  @override
  String get autoSyncLxKeySet => '設定済み · いつでも変更・削除可能';

  @override
  String get autoSyncLxKeyMissing => '未設定 · 個人 API Key を入力してください';

  @override
  String get autoSyncEnterKey => '入力';

  @override
  String get autoSyncTapDetails => 'タップして詳細表示';

  @override
  String get autoSyncRulesSubtitle => '1日1回クイック同期 · 新AP注意';

  @override
  String get guessTabGeneral => '共通ルール';

  @override
  String get guessTabModes => 'モード設定';

  @override
  String get guessModeSectionGroup => '各モード詳細（タップで展開）';

  @override
  String get guessDxRangeHint => '1.0 ～ 15.0';

  @override
  String get backupScopeTitle => 'バックアップ対象と制限';

  @override
  String get backupScopeSummary => '認証情報・キャッシュ除外 · 上限 50 MB';

  @override
  String get backupLocalJsonGroup => 'ローカル JSON バックアップ';

  @override
  String get backupExportShort => '書出';

  @override
  String get backupChooseFileShort => '選択';

  @override
  String flowImageSavedToPrivateDir(String p0) {
    return 'アルバムに保存できないため、アプリ専用フォルダに保存しました：$p0';
  }

  @override
  String get logViewerOpen => 'ログを表示';

  @override
  String get logViewerTitle => 'アプリログ';

  @override
  String get logViewerCurrentSession => '今回';

  @override
  String get logViewerPreviousSession => '前回';

  @override
  String get logViewerEmpty => 'ログはまだありません';

  @override
  String get logViewerCopySummary => '診断要約をコピー';

  @override
  String get logViewerCopyCurrent => '現在のログをコピー';

  @override
  String get logViewerSummaryCopied => 'マスク済み診断要約をコピーしました';

  @override
  String get logViewerCurrentCopied =>
      '今回のログをコピーしました。外部に共有する前にパスやニックネームをご確認ください。';

  @override
  String get logViewerPrivacyHint =>
      '今回と前回のアプリ内マスク済みログを表示します。共有時は「診断要約をコピー」を優先してください。';

  @override
  String get issueCommentDeleteConfirmTitle => 'この返信を削除しますか？';

  @override
  String get issueCommentDeleteConfirmBody =>
      '削除すると元に戻せません。この返信を引用した他プレイヤーの返信は残り、引用表示のみ解除されます。';

  @override
  String get issueCommentDeletedToast => '返信を削除しました';

  @override
  String get livePortraitHomeStyleTitle => 'ホーム表示スタイル';

  @override
  String get livePortraitHomeStyleStageDrawer => 'ステージ';

  @override
  String get livePortraitHomeStyleStageDrawerDesc =>
      '上部に立ち絵を大きく表示し、下部のドロワーに Rating・同期・検索をまとめます。';

  @override
  String get livePortraitHomeStyleFullscreenHud => 'ロビー HUD';

  @override
  String get livePortraitHomeStyleFullscreenHudDesc =>
      'ほぼ全画面の立ち絵に操作アイコンと半透明 HUD を重ねて表示します。';

  @override
  String get livePortraitHomeStyleHeroHeader => 'ヒーローヘッダー';

  @override
  String get livePortraitHomeStyleHeroHeaderDesc =>
      '上部にバストアップと Rating を並べ、下部は従来の縦スクロールを維持します。';

  @override
  String get livePortraitHomeHideUi => 'UI を隠す';

  @override
  String get livePortraitHomeShowUi => 'UI を表示';

  @override
  String get livePortraitHomeExpandFavoritesHint => '上にスワイプでお気に入り';

  @override
  String livePortraitHomeStyleChangedToast(String style) {
    return 'ホーム表示を「$style」に切り替えました';
  }

  @override
  String get homeServerAllGood => '正常';

  @override
  String get homeServerPartialIssue => '一部異常';

  @override
  String get issueStatusPartial => '一部採用';

  @override
  String get issueStatusDeferred => '保留';

  @override
  String get issueVerificationVerified => '実機確認済';

  @override
  String get issueVerificationUnverified => '実機未確認';

  @override
  String get issueVerificationChangeTitle => '実機確認状態を更新';

  @override
  String get issueVerificationToggleVerified => '実機確認済にする';

  @override
  String get issueVerificationToggleUnverified => '実機未確認にする';

  @override
  String issueVerificationEventLabel(String from, String to) {
    return '実機確認: $from → $to';
  }

  @override
  String get issueFilterCollapse => '絞り込みを閉じる';

  @override
  String get issueFilterExpand => '絞り込みを開く';

  @override
  String issueFilterSummaryCount(String count) {
    return '絞り込み ($count)';
  }

  @override
  String get issueDraftSavedToast => '下書きを保存しました';

  @override
  String get issueDraftRestoredBanner => '保存した下書きを復元しました';

  @override
  String get issueDraftClear => '下書きを削除';

  @override
  String get issueDraftClearedToast => '下書きを削除しました';

  @override
  String get issueDraftExitTitle => '入力内容を保存しますか？';

  @override
  String get issueDraftExitBody =>
      'テキストと選択内容を端末に保存し、次回自動で入力します（診断ログと未アップロード画像は除外されます）。';

  @override
  String get issueDraftSaveAndLeave => '保存して戻る';

  @override
  String get issueDraftDiscardAndLeave => '破棄して戻る';

  @override
  String get issueDraftContinueEditing => '入力を続ける';

  @override
  String get issueTemplateNotice =>
      '迅速に調査・検討するため、テンプレートの各項目を入力してください。パスワードやトークン、QR コード原文は含めないでください。';

  @override
  String get issueTemplateBugLocationLabel => '発生場所';

  @override
  String get issueTemplateBugLocationHint => '例：楽曲詳細 → コミュニティ → 譜面評価';

  @override
  String get issueTemplateBugFrequencyLabel => '発生頻度';

  @override
  String get issueTemplateBugFreqAlways => '毎回発生';

  @override
  String get issueTemplateBugFreqOften => '頻繁に発生';

  @override
  String get issueTemplateBugFreqSometimes => 'たまに発生';

  @override
  String get issueTemplateBugFreqOnce => '一度だけ';

  @override
  String get issueTemplateBugFreqUnknown => '不明';

  @override
  String get issueTemplateBugActualLabel => '問題の内容';

  @override
  String get issueTemplateBugActualHint => '実際に起きた現象やエラー文を記入してください（8文字以上）';

  @override
  String get issueTemplateBugStepsLabel => '再現手順';

  @override
  String get issueTemplateBugStepsHint =>
      '操作順に入力してください：\n1. 〜を開く\n2. 〜をタップ\n（6文字以上）';

  @override
  String get issueTemplateBugExpectedLabel => '期待される動作';

  @override
  String get issueTemplateBugExpectedHint => '本来どうなるべきかを記入してください（4文字以上）';

  @override
  String get issueTemplateBugAdditionalLabel => '補足情報（任意）';

  @override
  String get issueTemplateBugAdditionalHint => '例：通信環境、アカウント/言語切替、同期先とルート';

  @override
  String get issueTemplateFeatureUseCaseLabel => '利用シーンと課題';

  @override
  String get issueTemplateFeatureUseCaseHint =>
      'どのような場面で必要ですか？今の不便さを教えてください（10文字以上）';

  @override
  String get issueTemplateFeatureExpectedLabel => '希望する動作';

  @override
  String get issueTemplateFeatureExpectedHint =>
      '何ができるようになってほしいですか？具体例があると助かります（10文字以上）';

  @override
  String get issueTemplateFeatureEntryLabel => '希望の導線・操作（任意）';

  @override
  String get issueTemplateFeatureEntryHint => 'どの画面に配置してほしいか、使い方のイメージ';

  @override
  String get issueTemplateFeatureRefsLabel => '代替手段・参考情報（任意）';

  @override
  String get issueTemplateFeatureRefsHint => '現在の代替方法や参考リンクなど';

  @override
  String get issueTemplateOtherTopicLabel => '対象モジュール・件名';

  @override
  String get issueTemplateOtherTopicHint => '例：用語の提案、譜面作者情報の修正など';

  @override
  String get issueTemplateOtherDetailLabel => '詳細説明';

  @override
  String get issueTemplateOtherDetailHint => '確認しやすいよう具体的に記入してください（10文字以上）';

  @override
  String issueTemplateFieldTooShort(String field, int min) {
    return '$fieldは $min 文字以上で入力してください';
  }

  @override
  String get rivalSetAction => 'ライバルに登録';

  @override
  String get rivalUpdateSnapshotAction => 'ライバル記録を更新';

  @override
  String rivalSavedToast(String name) {
    return '「$name」のライバル記録を保存しました';
  }

  @override
  String get rivalManageTitle => 'ライバル管理';

  @override
  String get rivalManageEmpty =>
      '登録済みライバルはありません。フレンド比較後に「ライバルに登録」すると、譜面詳細でオフライン比較できます。';

  @override
  String get rivalManageSubtitle => '最大 5 人まで端末に保存。譜面詳細を開く際に通信は発生しません。';

  @override
  String rivalManageChartCount(String count) {
    return '$count 譜面';
  }

  @override
  String get rivalRemoveAction => '削除';

  @override
  String get rivalRemovedToast => 'ライバルを削除しました';

  @override
  String get rivalSectionTitle => 'ライバル比較';

  @override
  String get rivalAhead => 'リード';

  @override
  String get rivalBehind => 'ビハインド';

  @override
  String get rivalTie => '同点';

  @override
  String get rivalSnapshotHint => 'ローカル記録 · タップで比較';

  @override
  String get lastPlaySectionTitle => '前回のプレイ記録';

  @override
  String get lastPlaySourceRecent => '最近のプレイ';

  @override
  String get lastPlaySourceLxnsHistory => '落雪履歴';

  @override
  String get lastPlaySourceLocalHistory => 'ローカル記録';

  @override
  String get lastPlaySourceManual => '手動入力';

  @override
  String lastPlayExpandMore(String count) {
    return 'さらに $count 件表示';
  }

  @override
  String get lastPlayCollapse => '記録を閉じる';

  @override
  String get lastPlayCoverageHint => 'この端末に同期・保存済みの記録のみ表示';

  @override
  String get communityTabMine => 'マイサークル';

  @override
  String get communityTabSquare => 'サークル広場';

  @override
  String get communityQrReasonNote =>
      '筐体サークル API は毎回最新の本人 QR コードが必要なため、スキャン不要の取得には対応していません。';

  @override
  String get communitySquareReadonlyNotice =>
      'メンバー一覧や個人 ID を含まない公開概要のみを表示します（読み取り専用）。プレイヤーが QR で照会すると自動更新されます。';

  @override
  String get communitySquareSearchHint => 'サークル名または ID を検索';

  @override
  String get communitySquareEmpty => '収録済みのサークル概要はまだありません';

  @override
  String get communitySquareSearchEmpty => '一致するサークルが見つかりません';

  @override
  String get communitySquareLoadFailed => 'サークル広場を読み込めませんでした。しばらくしてからお試しください。';

  @override
  String communitySquareUpdatedAt(String time) {
    return '更新: $time';
  }

  @override
  String get communitySquareRankTitle => '収録サークル順位（閲覧専用）';

  @override
  String get csvExportRatingTrend => 'Rating 推移 CSV を書き出し';

  @override
  String get csvImportHistory => 'CSV 履歴を読み込み';

  @override
  String get csvExportPlays => '現在の記録を CSV 出力';

  @override
  String csvExportSuccess(String path) {
    return 'CSV を保存しました: $path';
  }

  @override
  String csvExportFallbackWarning(String path) {
    return '共有ダウンロードフォルダに書き込めなかったためアプリ領域へ保存しました: $path';
  }

  @override
  String get csvExportFailed => 'CSV の書き出しに失敗しました';

  @override
  String get csvExportNoData => '書き出す記録がありません';

  @override
  String get csvImportPreviewTitle => 'CSV を読み込みますか？';

  @override
  String get csvImportKindRating => 'Rating 推移';

  @override
  String get csvImportKindPlays => 'プレイ履歴';

  @override
  String get csvImportKindUnknown => '認識できない CSV ヘッダー';

  @override
  String csvImportSummary(String kind, String valid, String skipped) {
    return '種別: $kind\n有効: $valid 件\nスキップ: $skipped 件';
  }

  @override
  String csvImportRange(String start, String end) {
    return '期間: $start 〜 $end';
  }

  @override
  String get csvImportConfirm => 'マージして読み込み';

  @override
  String csvImportSuccessRating(String count) {
    return 'Rating 記録を $count 件マージしました';
  }

  @override
  String csvImportSuccessPlays(String count) {
    return 'プレイ記録を $count 件マージしました';
  }

  @override
  String get csvImportNoValidRows => '読み込める有効な行がありません。ヘッダーと形式を確認してください。';

  @override
  String get csvImportFailed => 'CSV の読み込みに失敗しました。UTF-8 形式か確認してください。';

  @override
  String get csvImportWrongKindPlays =>
      'プレイ履歴の CSV ファイルを選択してください（Rating 推移は Rating 履歴画面で読み込んでください）。';

  @override
  String get csvImportWrongKindRating => 'Rating 推移の CSV ファイルを選択してください。';

  @override
  String get scoreResultPreviewTitle => 'リザルト画面プレビュー';

  @override
  String get scoreResultPreviewSubtitle =>
      '筐体風リザルト画像を作成。サブモニターの背景・プレート、パートナー立ち絵、任意の判定詳細に対応';

  @override
  String get scoreResultShortLabel => 'リザルト';

  @override
  String get scoreResultTabScore => '楽曲・スコア';

  @override
  String get scoreResultTabStyle => '見た目・キャラ';

  @override
  String get scoreResultTabDetails => '詳細・文字';

  @override
  String get scoreResultLayoutDualCabinet => '上下筐体風';

  @override
  String get scoreResultLayoutSquare => '1:1 画面';

  @override
  String get scoreResultLayoutCircle => '透過円形';

  @override
  String get scoreResultLoadBest => '自己ベストを反映';

  @override
  String get scoreResultLoadLastPlay => '前回の記録を反映';

  @override
  String get scoreResultNoLastPlay => 'この譜面のローカル記録がありません';

  @override
  String get scoreResultEditSubMonitor => '上画面を編集（背景・プレート）';

  @override
  String get scoreResultPartnerPicker => 'パートナー立ち絵を選択';

  @override
  String get scoreResultUseMascot => '内蔵マスコットを使用';

  @override
  String get scoreResultPartnerSearchHint => 'パートナー名または ID を検索';

  @override
  String get scoreResultDetailsToggle => '判定詳細と Fast/Late を表示';

  @override
  String get scoreResultDetailsNotice =>
      'スコアツールには単発の判定詳細や Fast/Late が含まれないため既定では非表示です。必要な場合のみ手動で入力してください。';

  @override
  String get scoreResultTopTableToggle => '上画面に判定表を重ねる';

  @override
  String get scoreResultBottomAction => '下部ボタン表記';

  @override
  String get scoreResultNewRecord => '新記録バッジを表示';

  @override
  String get scoreResultPreviousBest => '更新前の自己ベスト';

  @override
  String get scoreResultDxDelta => 'でらっくすスコア差分（任意）';

  @override
  String get scoreResultRatingDelta => 'Rating 変動（任意）';

  @override
  String get scoreResultVersionText => '筐体バージョン表記';

  @override
  String get scoreResultFullscreen => '全画面';

  @override
  String get scoreResultExport => '書き出し';

  @override
  String get scoreResultSavedDraft => '下書きを自動保存しました';

  @override
  String get nextPlayScopeSharedShort => '共有';

  @override
  String get nextPlayScopeIsolatedShort => '個別';

  @override
  String get nextPlayScopeLinkedShort => '連携';

  @override
  String get nextPlayScopeButtonTooltip => 'キューの帰属とアカウント分離';

  @override
  String get nextPlayScopeSheetTitle => 'キューの帰属とアカウント分離';

  @override
  String nextPlayScopeCurrentAccount(String account) {
    return '現在のアカウント：$account';
  }

  @override
  String get nextPlayScopeNoNamedAccount =>
      'まだアカウントが連携されていないため、共有キューを使用しています。ログインまたは同期すると、アカウントごとに個別管理や連携共有ができます。';

  @override
  String get nextPlayScopeSharedTitle => '共有キュー（デフォルト）';

  @override
  String nextPlayScopeSharedSubtitleEmpty(String count) {
    return '個別設定されていないアカウントはこのキューを共有します（現在 $count 曲）';
  }

  @override
  String nextPlayScopeSharedSubtitleMembers(String count, String members) {
    return '現在 $count 曲 · 共有中：$members';
  }

  @override
  String get nextPlayScopeIsolatedTitle => '個別キュー（このアカウントのみ）';

  @override
  String get nextPlayScopeIsolatedSubtitle => '他のアカウントと完全に分離し、目標達成率の混在を防ぎます';

  @override
  String nextPlayScopeIsolatedActiveSubtitle(String count) {
    return '現在の個別キューは $count 曲です（このアカウントのみ表示）';
  }

  @override
  String get nextPlayScopeLinkedSectionTitle => '他のアカウントと連携共有';

  @override
  String nextPlayScopeLinkedBucketSubtitle(String count) {
    return '現在 $count 曲 · タップしてこのキューを共有';
  }

  @override
  String nextPlayScopeLinkedBucketCurrent(String count) {
    return '現在使用中 · $count 曲';
  }

  @override
  String get nextPlayScopeLinkedHint =>
      'デフォルトの「共有キュー」内のアカウントは自動で共有されます。特定のアカウントだけを組にして共有したい場合は、先に1つを「個別キュー」にしてから、別のアカウントに切り替えてここで選択してください。';

  @override
  String get nextPlayScopeIsolateDialogTitle => '個別キューを有効化';

  @override
  String nextPlayScopeIsolateDialogBody(String count) {
    return '現在のキューには $count 曲あります。個別キューをどのように初期化しますか？';
  }

  @override
  String get nextPlayScopeIsolateBlank => '空のキューで開始';

  @override
  String get nextPlayScopeIsolateCopy => '現在のキューをコピー';

  @override
  String get nextPlayScopeLeaveDialogTitle => '現在の個別キューの処理';

  @override
  String nextPlayScopeLeaveDialogBody(String count) {
    return 'この個別キューはこのアカウントのみが使用しており、$count 曲含まれています。切り替え後、これらの曲をどうしますか？';
  }

  @override
  String get nextPlayScopeLeaveMerge => '切り替え先に統合';

  @override
  String get nextPlayScopeLeaveDiscard => 'そのまま切り替え（破棄）';

  @override
  String get nextPlayScopeSwitchedShared => '共有キューに切り替えました';

  @override
  String get nextPlayScopeSwitchedIsolated => 'このアカウントの個別キューを有効にしました';

  @override
  String get nextPlayScopeSwitchedLinked => '指定したキューと連携共有しました';

  @override
  String get nextPlayScopeSwitchFailed =>
      'キューの帰属を切り替えられませんでした。空き容量を確認して再試行してください';

  @override
  String get cabinetAppearanceCachedTitle => '筐体コーデのローカルキャッシュがあります';

  @override
  String cabinetAppearanceCachedSubtitle(String time) {
    return '前回取得：$time。再スキャンせずにそのまま利用できます';
  }

  @override
  String get cabinetAppearanceUseCached => 'キャッシュを使う';

  @override
  String get livePortraitOwnedBadge => '所持済み';

  @override
  String get livePortraitEquippedBadge => '筐体で装備中';

  @override
  String get livePortraitFilterAll => 'すべて';

  @override
  String livePortraitFilterOwned(String count) {
    return '所持済み ($count)';
  }

  @override
  String get livePortraitUseEquippedAction => '装備中のパートナーへ';

  @override
  String get livePortraitSyncOwnedHint =>
      '所持コレクションや筐体コーデを同期すると、所持済み・装備中を自動表示できます';

  @override
  String get livePortraitGoSyncOwned => '同期へ';

  @override
  String get livePortraitHomePartnerModeTitle => 'ホーム表示パートナーの選択元';

  @override
  String get livePortraitHomePartnerModeManual => '手動指定';

  @override
  String get livePortraitHomePartnerModeManualDesc => '下で選んだパートナーを固定表示します';

  @override
  String get livePortraitHomePartnerModeFollow => '装備中に追従';

  @override
  String get livePortraitHomePartnerModeFollowDesc =>
      '筐体で装備中のパートナーを自動表示します（未取得時は手動指定を使用）';

  @override
  String get livePortraitHomePartnerModeRotate => '所持済みで切替';

  @override
  String get livePortraitHomePartnerModeRotateDesc =>
      'ホームを開くたびに「所持済みかつ取得済み」のパートナーから切り替えます';

  @override
  String livePortraitEquippedNotDownloadedHint(String name) {
    return '装備中のパートナー「$name」はまだダウンロードされていません。下から取得して使えます';
  }

  @override
  String get livePortraitDownloadEquippedButton => '装備中パートナーを取得';

  @override
  String get livePortraitCabinetJumpBadge => '動く立ち絵';

  @override
  String livePortraitEquippedSwitchedToast(String name) {
    return '装備中のパートナーに切り替えました：$name';
  }
}
