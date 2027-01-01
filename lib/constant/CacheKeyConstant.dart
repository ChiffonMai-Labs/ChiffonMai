/// 缓存键常量统一管理
class CacheKeyConstant {
  static const String awmcPlayerSession = 'awmc_player_session';
  static const String searchInteractionMode = 'search_interaction_mode';

  /// 全球机厅地图：收藏的机厅（NearCade 的数字 ID）。
  static const String arcadeMapFavorites = 'arcade_map_favorites';

  /// 全球机厅地图：上次选择的机台筛选（titleId）。
  static const String arcadeMapSelectedTitles = 'arcade_map_selected_titles';

  /// 首页搜索框搜什么（功能 / 歌曲 / 功能和歌曲）。
  static const String homeSearchScope = 'home_search_scope';

  /// 歌曲搜索结果是否显示匹配字段。
  static const String searchShowMatchInfo = 'search_show_match_info';

  /// 乐曲查询结果列表左右滑动快捷操作。
  static const String songSearchLeftSwipeAction =
      'song_search_left_swipe_action';
  static const String songSearchRightSwipeAction =
      'song_search_right_swipe_action';

  /// 第一梯队列表页左右滑动快捷操作总开关。
  static const String listSwipeActionsEnabled = 'list_swipe_actions_enabled';

  /// 首页搜索区域是否避让输入法。
  static const String searchAvoidKeyboard = 'search_avoid_keyboard';

  /// 上分潜力与达成率-得分对照表的分段方式。
  static const String ratingSegmentMode = 'rating_segment_mode';

  /// 仅在本机安全存储中保留的查询结果。
  static const awmcOfficialQuery = 'awmc_official_query_v1';
  static const awmcKnowledgeQuery = 'awmc_knowledge_query_v1';
  static const awmcCommunityQuery = 'awmc_community_query_v1';

  /// 三个数据源共用的快速同步凭据，仅存入系统安全存储；兼容旧的逐源映射。
  static const String awmcQuickIdentities = 'awmc_quick_identities_v1';

  /// AWMC NET 首次自动建档/同步提示是否已展示（按 QQ 记录列表）。
  static const String awmcNetFirstProfileNoticedQqs =
      'awmc_net_first_profile_noticed_qqs_v1';

  /// 反向迁移提示是否已询问（按 `platform:id` 记录列表，避免重复弹窗）。
  static const String proberReverseMigrationPrompted =
      'prober_reverse_migration_prompted_v1';

  /// 自动同步任务的专用管理令牌，仅存入系统安全存储，不参与备份。
  static const String autoSyncTasks = 'auto_sync_tasks_v1';
  // 音乐数据相关
  static const String cachedSongs = 'cached_songs';
  static const String cachedSongsTimestamp = 'cached_songs_timestamp';

  // Maidata相关
  static const String maidataCatalogTimestamp = 'maidata_catalog_timestamp';
  static const String maidataCatalogEtag = 'maidata_catalog_etag';
  static const String maidataFullCache = 'maidata_full_cache';
  static const String maidataFullCacheTimestamp =
      'maidata_full_cache_timestamp';
  static const String maidataAddedSongs = 'maidata_added_songs';
  static const String maidataAddedSongsTimestamp =
      'maidata_added_songs_timestamp';
  static const String maidataIndexCache = 'maidata_index_cache';
  static const String maidataIndexCacheTimestamp =
      'maidata_index_cache_timestamp';

  // Union API 独有歌曲（仅在新API中存在，不参与推荐系统）
  static const String unionExtraSongIds = 'union_extra_song_ids';
  // union 元数据缓存（含 cn/jp 可游玩地区等）
  static const String unionCache = 'union_cache';
  static const String unionCacheTimestamp = 'union_cache_timestamp';

  // 落雪歌曲相关
  static const String luoxueSongsCache = 'luoxue_songs_cache';
  static const String luoxueSongsCacheTimestamp =
      'luoxue_songs_cache_timestamp';
  static const int luoxueSongsTtlDays = 1;

  // ===== 随身听相关 =====
  // 悬浮球位置（可拖动，记住用户摆的地方）
  static const String portableBallOffset = 'portable_ball_offset';
  // 是否已经申请过通知权限（首次进随身听页申请一次，不要每次进都弹）
  static const String portableNotificationAsked = 'portable_notification_asked';
  // 离开随身听页面时是否重新显示悬浮球
  static const String portableShowBallOnLibraryExit =
      'portable_show_ball_on_library_exit';

  // 落雪OAuth相关
  static const String luoxueAccessToken = 'luoxue_access_token';
  static const String luoxueRefreshToken = 'luoxue_refresh_token';
  static const String luoxueExpiresAt = 'luoxue_expires_at';
  static const String luoxueTokenType = 'luoxue_token_type';

  // 收藏的功能相关
  static const String favoriteFeatures = 'favorite_features';

  // 收藏数据相关
  static const String trophiesCollectionsCacheData =
      'trophies_collections_cache_data';
  static const String iconsCollectionsCacheData =
      'icons_collections_cache_data';
  static const String platesCollectionsCacheData =
      'plates_collections_cache_data';
  static const String framesCollectionsCacheData =
      'frames_collections_cache_data';
  static const String travelBuddiesCollectionsCacheData =
      'travel_buddies_collections_cache_data';
  static const String travelBuddiesCollectionsTimestamp =
      'travel_buddies_collections_last_update';
  static const String partnersCollectionsCacheData =
      'partners_collections_cache_data';
  static const String partnersCollectionsTimestamp =
      'partners_collections_last_update';
  static const int collectionCatalogTtlDays = 1;

  // 标签数据相关
  static const String maiTagsCache = 'mai_tags_cache';
  static const String maiTagsCacheTimestamp = 'mai_tags_cache_timestamp';
  static const String maiTagsCacheEtag = 'mai_tags_cache_etag';
  /// AWMC 单谱标签缓存合集（旧版每张谱面各占一个偏好键，数量会随浏览持续增长）。
  static const String awmcChartTagsBundle = 'awmc_chart_tags_bundle_v1';
  /// 随身听曲库映射缓存，后接映射规则版本号。
  static const String portableSongLibraryPrefix = 'portable_song_library_v';
  /// 用户自定义标签（名称、颜色、谱面），属于用户数据，随备份导出。
  static const String customTags = 'custom_tags_v1';
  /// 谱面代码页的字体选择（默认 / Inconsolata）。
  static const String chartCodeFont = 'chart_code_font';
  static const String chartCodeHighlight = 'chart_code_highlight';

  // 用户数据相关
  static const String userPlayData = 'user_play_data';

  // 自定义 Best50 手动录入数据（50 个固定卡位）
  static const String customBest50Data = 'custom_best50_data_v1';

  /// 服务端下发的全局应用配置缓存（如 DX 2027 AP 额外加分开关）。
  static const String appRemoteConfigCache = 'app_remote_config_v1';

  /// Best50 系列页的显示模式。
  static const String best50DisplayMode = 'best50_display_mode';

  /// Best50 末尾同分谱面的自选结果（按账号与榜单类型分键持久化）。
  static const String best50TieSelections = 'best50_tie_selections_v1';

  // ===== 多账号系统（单数据源可同时缓存并切换多个账号）=====
  // 账号元信息（兼容 v1 活跃账号镜像 + v2 全量多账号表）
  static const String accountStore = 'account_store_v1';
  static const String accountStoreV2 = 'account_store_v2';
  // 当前生效账号（format: <source>__<base64Url(id)>）
  static const String activeAccountKey = 'active_account_key_v2';
  // 分账号安全凭据库（保存在系统安全存储，不进明文备份）
  static const String accountCredentialsVault = 'account_credentials_vault_v1';
  // 账号身份存档（昵称 / QQ / id / 评论身份 / 排行榜参与开关）：属于用户数据，进备份
  static const String accountArchiveIdentityPrefix =
      'account_archive_identity_';
  // 账号成绩存档（游玩数据 / Best50 / 推荐结果）：可重新拉取，不进备份
  static const String accountArchivePlayPrefix = 'account_archive_play_';
  // 活动槽事务恢复日志（JSON；兼容旧版仅保存目标源 key 的标记），不进备份
  static const String accountRotationPending = 'account_rotation_pending';

  // 舞萌CN探针相关
  static const String maimaiCNUserId = 'maimai_cn_user_id';
  static const String maimaiCNT = 'maimai_cn_t';

  // 难度数据相关
  static const String diffMusicData = 'diff_music_data';
  static const String diffMusicDataTimestamp = 'diff_music_data_timestamp';

  // 推荐结果相关
  static const String recommendationResults = 'recommendation_results';

  // 谱面数据缓存前缀
  static const String maidataCachePrefix = 'maidata_cache_';

  // 猜歌游戏设置相关
  static const String guessChartSelectedVersions =
      'guessChart_selectedVersions';
  static const String guessChartMasterMinDx = 'guessChart_masterMinDx';
  static const String guessChartMasterMaxDx = 'guessChart_masterMaxDx';
  static const String guessChartSelectedGenres = 'guessChart_selectedGenres';
  static const String guessChartMaxGuesses = 'guessChart_maxGuesses';
  static const String guessChartTimeLimit = 'guessChart_timeLimit';
  static const String guessChartBlurLevel = 'guessChart_blurLevel';
  static const String guessChartPixelationLevel = 'guessChart_pixelationLevel';
  static const String guessChartSongCount = 'guessChart_songCount';
  static const String guessChartNonEnglishCharThreshold =
      'guessChart_nonEnglishCharThreshold';
  static const String guessChartFlashDuration = 'guessChart_flashDuration';
  static const String guessChartTileCount = 'guessChart_tileCount';
  static const String guessTileRevealInterval = 'guessTile_revealInterval';
  static const String guessChartPeekDuration = 'guessChart_peekDuration';
  static const String guessChartPeekFlowSpeed = 'guessChart_peekFlowSpeed';
  static const String guessChartPeekTouchSpeed = 'guessChart_peekTouchSpeed';
  static const String guessChartPeekSlideDisplayTiming =
      'guessChart_peekSlideDisplayTiming';
  static const String guessChartPeekPlaybackRate =
      'guessChart_peekPlaybackRate';
  static const String guessChartPeekMirror = 'guessChart_peekMirror';
  static const String guessChartPeekNoteStyle = 'guessChart_peekNoteStyle';
  static const String guessChartPeekHoldStyle = 'guessChart_peekHoldStyle';
  static const String guessChartPeekBackgroundMode =
      'guessChart_peekBackgroundMode';
  static const String guessChartPeekDifficulties =
      'guessChart_peekDifficulties';
  // 歌曲片段猜歌的音频片段播放时长
  static const String guessChartPlayDuration = 'guessChart_playDuration';
  static const String guessChartAudioRate = 'guess_chart_audio_rate';
  static const String guessChartTagSource = 'guessChart_tagSource';

  // KaleidXScope 标记歌曲相关
  static const String kaleidXBlackGateMarkedSongs =
      'kaleidx_black_gate_marked_songs';
  static const String kaleidXBlueGateMarkedSongs =
      'kaleidx_blue_gate_marked_songs';
  static const String kaleidXYellowGateMarkedSongs =
      'kaleidx_yellow_gate_marked_songs';
  static const String kaleidXRedGateMarkedSongs =
      'kaleidx_red_gate_marked_songs';

  // 上次更新使用的数据源
  static const String lastDataSource = 'last_data_source';

  // 排行榜相关设置
  static const String participateRankings = 'participate_rankings';
  static const String pendingRatingRemoval = 'pending_rating_removal';
  static const String pendingSongRemoval = 'pending_song_removal';
  static const String showNickname = 'show_nickname';
  static const String showBriefProfile = 'show_brief_profile';
  static const String rankingHideAnonymous = 'ranking_hide_anonymous';
  static const String forceFullRefresh = 'force_full_refresh';

  // 高级刷新模式下用户上次勾选的强制刷新缓存源 ID 列表（来自 CacheSourceRegistry）
  static const String advancedRefreshForceSources =
      'advanced_refresh_force_sources';

  // 排行榜缓存相关
  static const String totalRankingsCache = 'total_rankings_cache';
  static const String totalRankingsCacheTimestamp =
      'total_rankings_cache_timestamp';
  static const String shuiyuRankingsCache = 'shuiyu_rankings_cache';
  static const String shuiyuRankingsCacheTimestamp =
      'shuiyu_rankings_cache_timestamp';
  static const String luoxueRankingsCache = 'luoxue_rankings_cache';
  static const String luoxueRankingsCacheTimestamp =
      'luoxue_rankings_cache_timestamp';
  // AWMC NET（net.wmc.pub）总 Rating 榜
  static const String awmcRankingsCache = 'awmc_rankings_cache';
  static const String awmcRankingsCacheTimestamp =
      'awmc_rankings_cache_timestamp';

  // 平均值排行榜缓存相关（平均达成率 / 平均DX分数）
  static const String avgRankingsCache = 'avg_rankings_cache';
  static const String avgRankingsCacheTimestamp =
      'avg_rankings_cache_timestamp';
  static const String avgRankingsLastMetric = 'avg_rankings_last_metric';

  // 拟合总Rating排行榜缓存相关（按模式拼接 key）
  static const String fittedRankingsCachePrefix = 'fitted_rankings_cache_';
  static const String fittedRankingsCacheTimestampPrefix =
      'fitted_rankings_cache_timestamp_';

  // 免责声明相关
  static const String songRankingDisclaimerShown =
      'song_ranking_disclaimer_shown';

  // 歌曲评论缓存相关
  static const String songCommentsCachePrefix = 'song_comments_cache_';
  static const String songCommentsCacheTimestampPrefix =
      'song_comments_cache_timestamp_';

  // 评论身份相关
  static const String commentDataSource = 'comment_data_source';
  static const String commentOriginalId = 'comment_original_id';
  static const String commentNickname = 'comment_nickname';

  // 用户身份相关（与HomePage共用，用于自动构建评论身份）
  static const String userNickname = 'userNickname';
  static const String cachedQQ = 'cachedQQ';
  static const String luoxueUserId = 'luoxue_user_id';
  static const String shuiyuUserId = 'shuiyu_user_id';

  // 用户当前选中的姓名框 ID（用于姓名框选择与导出图片显示）
  static const String selectedPlateIdCache = 'selected_plate_id_cache';

  // 用户当前选中的背景（Frame）ID（用于背景选择与导出图片头部展示）
  static const String selectedFrameIdCache = 'selected_frame_id_cache';

  // 首页后台初始化时间戳（用于控制初始化频率）
  static const String lastInitializationTimestamp =
      'last_initialization_timestamp';

  // 曲绘识别相关
  static const String coverHashCache = 'cover_hash_cache_v5';
  static const String coverHashCacheTimestamp = 'cover_hash_cache_timestamp_v5';

  // 主题设置
  static const String themeMode = 'theme_mode';
  static const String pureBlackEnabled = 'pure_black_enabled';
  static const String lightOverlayOpacity = 'light_overlay_opacity';
  // 自定义主题 seed 色（int, ARGB），null = 使用 AppTheme 默认
  static const String themeSeedColor = 'theme_seed_color';
  // 自定义背景图绝对路径（应用文档目录下），null/空 = 使用 assets/background.png
  static const String customBackgroundPath = 'custom_background_path';
  // chiffon2.png 装饰图透明度（0.0 ~ 1.0），默认 0.40
  static const String chiffonOpacity = 'chiffon_opacity';

  // 纸屑特效偏好
  static const String confettiEnabled = 'confetti_enabled';
  static const String confettiGravityEnabled = 'confetti_gravity_enabled';
  static const String confettiHarmonyColor = 'confetti_harmony_color';
  static const String confettiHarmonyLevel = 'confetti_harmony_level';
  static const String confettiPaperType = 'confetti_paper_type';
  static const String confettiPosition = 'confetti_position';

  // 是否启用 Material 3 风格波浪线进度条（仅作用于活跃任务与随身听播放条）。
  static const String wavyProgressEnabled = 'wavy_progress_enabled';

  // 首页个人信息展示风格（true=卡片式，false=经典式）
  static const String profileCardStyle = 'profile_card_style';

  // 系统 hub 个人信息区域的展开状态，未设置时默认收起。
  static const String communityProfileExpanded = 'community_profile_expanded';

  // ===== AWMC 网关（api.wmc.pub）相关 =====
  // 旧版网关令牌键，仅为升级兼容保留；当前开发者令牌只在服务端保存。
  // 注意：机台 qrcode **不落盘**，只在一次会话的内存里保存。
  static const String awmcToken = 'awmc_token';
  // AWMC 调用审计日志（JSON 数组，不含 qrcode / 令牌 / 请求体）
  static const String awmcAuditLog = 'awmc_audit_log';
  // 游玩次数缓存（/v1/user/music 的 (musicId, level, playCount)）：
  // 属于可重新拉取的缓存，且与具体账号绑定，不进备份。
  //
  // ⚠️ **按数据源分开存**（`awmc_play_counts_v1_<source>`）：水鱼 / 落雪 / AWMC NET
  // 在账号系统里是三类**互不相干**的账号，机台游玩次数自然也各算各的 ——
  // 共用一个键的话，换到另一个账号后谱面详情与 PC50 会显示**上一个账号**的次数。
  /// 按源区分的游玩次数键前缀（后面接 `RefreshDataSource.key`）。
  static const String awmcPlayCountsPrefix = 'awmc_play_counts_v1_';

  /// 旧版的**共享**游玩次数键：只用于「首次读取时迁移到对应源」与备份排除，
  /// 任何地方都不要再往里写。
  static const String awmcPlayCountsLegacy = 'awmc_play_counts_v1';

  /// AWMC 机台查询：游玩地区本地缓存（无过期时间，不进备份）。
  static const String awmcCabinetRegionsCache = 'awmc_cabinet_regions_cache_v1';

  /// AWMC 机台查询：已拥有道具本地缓存（无过期时间，不进备份）。
  static const String awmcCabinetItemsCache = 'awmc_cabinet_items_cache_v1';

  /// AWMC 机台装扮：最近一次同步的机台当前装备装扮本地缓存（按账号隔离，不进备份）。
  static const String awmcCabinetAppearanceCache =
      'awmc_cabinet_appearance_cache_v1';

  // ===== AWMC NET 查分器（net.wmc.pub）=====
  // 按源区分的身份标记（`awmc:<QQ>`），与 shuiyuUserId / luoxueUserId 对等。
  // 作用见 AccountStore._resolveActiveId：共用的 cachedQQ 在异常路径下会被别的源串号。
  static const String awmcUserId = 'awmc_user_id';

  /// AWMC NET 的成绩导入 Token（用户在 net.wmc.pub 官网「个人资料」里生成）。
  ///
  /// 它**等同该账号的上传权限**，所以：日志、错误文案、审计记录里都不要回显它。
  /// 不进入明文备份；实际值保存在系统安全存储中。
  static const String awmcNetImportToken = 'awmc_net_import_token';

  /// 多端同步中补充的 AWMC NET QQ；只作同步设置，不切换当前成绩账号。
  static const String awmcLookupQQ = 'awmc_lookup_qq';
  static const String awmcNetSyncQQ = 'awmc_net_sync_qq';

  /// AWMC 论坛 OAuth 授权后由服务端签发的会话令牌与已核验 QQ（保存于安全存储）。
  static const String awmcOAuthToken = 'awmc_oauth_token';
  static const String awmcOAuthVerifiedQq = 'awmc_oauth_verified_qq';

  // ===== 同步成绩的线路选择 =====
  // 0 = 线路2 maimai Score Hub（原有流程），1 = 线路1 AWMC 网关
  // 整数值沿用历史命名不换（详见 SyncRouteStore 顶部注释）。
  static const String syncRouteDivingFish = 'sync_route_diving_fish';
  static const String syncRouteLuoXue = 'sync_route_luoxue';

  /// AWMC 网关「同步前探活」的超时（秒）。
  /// 缺省与允许范围见 `AwmcGatewaySettings`（默认 15 秒，5–60 秒）。
  static const String awmcGatewayProbeTimeoutSeconds =
      'awmc_gateway_probe_timeout_seconds';

  // maimai Score Hub 探针同步相关
  static const String probeAuthToken = 'probe_auth_token';
  static const String probeFriendCode = 'probe_friend_code';
  static const String probeLastSyncTime = 'probe_last_sync_time';
  static const String probeDivingFishToken = 'probe_diving_fish_token';
  static const String probeDivingFishImportToken =
      'probe_diving_fish_import_token';
  static const String probeDivingFishBindQQ = 'probe_diving_fish_bind_qq';
  static const String fishOAuthToken = 'fish_oauth_token';
  static const String fishOAuthVerifiedQq = 'fish_oauth_verified_qq';

  /// 水鱼 `/player/profile` 的 `mask`：用户是否「对非网页查询的成绩使用掩码」。
  static const String probeDivingFishMask = 'probe_diving_fish_mask';
  static const String probeLxnsImportToken = 'probe_lxns_import_token';

  /// 导出图片选的主题（浅色 / 深色 / 纯黑）。
  static const String exportChartRates = 'personalized_export_chart_rates';
  static const String exportImageTheme = 'export_image_theme';
  static const String best50ExportBackground = 'best50_export_background';

  /// 界面模式（standard = 常规模式，simple = 简洁模式）。
  static const String appDisplayMode = 'app_display_mode';

  /// 手机端是否启用统一界面缩放（按 360dp 基准等比适配，默认开启）。
  static const String appUnifiedDisplayScale = 'app_unified_display_scale';

  /// 国服歌曲解禁条件明细缓存（来自服务端 `/api/song-unlocks`）。
  static const String songUnlocksCache = 'song_unlocks_cache';
  static const String songUnlocksCacheTimestamp =
      'song_unlocks_cache_timestamp';

  /// 问题反馈与功能许愿中心：本机匿名追踪令牌与开发者管理密钥。
  static const String issueClientToken = 'issue_client_token_v1';
  static const String issueAdminKey = 'issue_admin_key_v1';
  static const String issueUnreadState = 'issue_unread_state_v1';
  static const String issueCreateDraft = 'issue_create_draft_v1';
  static const String songBottleClientToken = 'song_bottle_client_token_v1';
  static const String songBottleHeldId = 'song_bottle_held_id_v1';
  static const String songBottleHiddenContent = 'song_bottle_hidden_content_v1';

  /// 纯自研动态立绘系统：远端目录地址、当前选中包、已安装包索引、语音开关与首页看板搭档开关。
  static const String livePortraitCatalogUrl = 'live_portrait_catalog_url_v1';
  static const String livePortraitSelectedId = 'live_portrait_selected_id_v1';
  static const String livePortraitPackIndex = 'live_portrait_pack_index_v1';
  static const String livePortraitVoiceEnabled = 'live_portrait_voice_enabled_v1';
  static const String livePortraitHomeCompanion =
      'live_portrait_home_companion_v1';
  static const String livePortraitHomeStyle = 'live_portrait_home_style_v1';
  static const String livePortraitHomePartnerMode =
      'live_portrait_home_partner_mode_v1';

  /// 首页「上次同步变化」摘要持久化与用户收起时间戳。
  static const String latestSyncSummary = 'latest_sync_summary_v1';
  static const String latestSyncSummaryDismissedAt =
      'latest_sync_summary_dismissed_at_v1';
}
