import '../l10n/app_localizations.dart';
import 'AppError.dart';

/// 只有调用方知道提交是否成功，不能从超时或本地化文案推断。
enum SyncResultContext { submitted, checkResult }

/// 仅供展示。保留原始错误码、请求号和脱敏详情用于排查。
class ErrorRecovery {
  final String message;
  final String steps;

  const ErrorRecovery(this.message, this.steps);

  // 技术响应可能是整页 HTML、内部代号或包含地址的异常。仅在展示时过滤，
  // 业务处理仍读取原始字段，诊断信息由原有脱敏流程保留。
  static final _technical = RegExp(
    r'(^\s*(?:HTTP\s*\d{3}\b|[A-Za-z0-9]+(?:[_-][A-Za-z0-9]+)+\s*$|[\[{]|<(!doctype|html|body|head|br)\b))'
    r'|(?:Exception|StateError|TypeError|Error):|Bad state:|https?://|SQLSTATE|errno\s*=|returnCode=|retryAfterSeconds|quota\.resetAt|(?:^|\s)(?:upstream|gateway)\b|上游|网关|網關',
    caseSensitive: false,
  );

  static String summary(String? raw, String fallback) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty || text == 'null' || _technical.hasMatch(text)) {
      return fallback;
    }
    return AppErrorMapper.cleanText(text);
  }

  /// 旧同步流程只返回简短原因，失败后仍须区分已提交和未确认。
  static String syncFailure(String? raw, AppLocalizations l,
      {bool submitted = false}) {
    final reason =
        summary(raw, submitted ? l.helpAfterSync : l.featureSyncFailed);
    return '$reason\n${submitted ? l.helpSynced : l.helpSync}';
  }

  static String authorization(String? raw, AppLocalizations l, {String? code}) {
    final steps =
        _businessSteps(code?.toUpperCase().replaceAll('_', '-') ?? '', l) ??
            l.helpOAuth;
    if (code?.toUpperCase().endsWith('_DENIED') == true)
      return l.helpOAuthDenied;
    return '${summary(raw, l.helpAuthTitle)}\n$steps';
  }

  /// 独立页面没有诊断按钮时，用页面自己的操作指引，避免提示点击不存在的按钮。
  static String inline(
    Object error,
    AppLocalizations l, {
    required String fallback,
    required String steps,
  }) {
    final mapped = AppErrorMapper.from(error);
    final help = resolve(mapped, l);
    final reason = mapped.code == 'APP-STATE' || mapped.code == 'APP-UNKNOWN'
        ? fallback
        : summary(help.message, fallback);
    final advice =
        _businessSteps(mapped.code.toUpperCase().replaceAll('_', '-'), l) ??
            switch (mapped.code) {
              'NET-OFFLINE' || 'NET-TIMEOUT' || 'NET-CLIENT' => l.helpLoad,
              'NET-TLS' => l.helpClock,
              'EXP-FILE-IO' => l.helpStorage,
              _
                  when mapped.httpStatus == 429 ||
                      mapped.code.endsWith('RATE-LIMITED') =>
                l.helpWait,
              _
                  when mapped.httpStatus == 404 ||
                      mapped.code.endsWith('NOT-FOUND') =>
                l.helpMissing,
              _ when mapped.httpStatus == 403 => l.helpForbidden,
              _ => steps,
            };
    return '$reason\n$advice';
  }

  // 优先处理服务端的业务错误。相同的 403、409 或 429 可能需要完全不同的操作。
  static String? _businessSteps(String code, AppLocalizations l) =>
      switch (code) {
        'ACCOUNT-FROZEN' || 'ACCOUNT-BLACKLISTED' => l.participationHelp,
        'ACCOUNT-REQUIRED' => l.participationLogin,
        'SYNC-QR-GATEWAY' ||
        'SYNC-QUICK-GATEWAY' ||
        'SRV-GATEWAY-FAILED' =>
          l.helpSync,
        'SRV-SURVEY-CLOSED' || 'SRV-SURVEY-EXPIRED' => l.helpSurveyClosed,
        'SRV-SURVEY-NOT-FOUND' => l.helpMissing,
        'SRV-MISSING-CLIENT-TOKEN' => l.helpDevice,
        'SRV-ISSUES-CREATE' => l.helpIssueSubmitUncertain,
        'SRV-ISSUES-ERROR' || 'SRV-SURVEYS-ERROR' => l.helpServer,
        'SRV-RANKING-REMOVAL' => l.helpRankingRemove,
        'AUTH-ISSUES-FORBIDDEN' ||
        'SRV-SURVEYS-STATS-FORBIDDEN' ||
        'SRV-AWMC-ROUTE-BLOCKED' =>
          l.helpPermission,
        'AUTH-OWNER-MISMATCH' ||
        'AUTH-PROFILE-IDENTITY' ||
        'SRV-RANKING-INVALID-USER' ||
        'SRV-RANKING-INVALID-SOURCE' =>
          l.helpAccountCheck,
        'AUTH-FISH-OAUTH-REQUIRED' ||
        'AUTH-FISH-OWNER-REQUIRED' ||
        'AUTH-FISH-TOKEN' ||
        'SRV-PROBER-BIND' =>
          l.helpFish,
        'AUTH-INVALID-OAUTH-REQUEST' ||
        'AUTH-INVALID-OAUTH-SESSION' ||
        'AWMC-OAUTH-MISSING-CODE' ||
        'FISH-OAUTH-MISSING-CODE' ||
        'LXNS-OAUTH-MISSING-CODE' ||
        'LXNS-OAUTH-TOKEN-MISSING' ||
        'LXNS-OAUTH-DECRYPT-FAILED' =>
          l.helpOAuth,
        'AWMC-OAUTH-DENIED' ||
        'FISH-OAUTH-DENIED' ||
        'LXNS-OAUTH-DENIED' =>
          l.helpOAuthDenied,
        'SRV-PROBER-MISSING-QQ' ||
        'SRV-AWMC-NET-INVALID-LOOKUP' ||
        'SYNC-INIT-INVALID' ||
        'SYNC-MIGRATE-INVALID' ||
        'SYNC-INVALID-REQUEST' =>
          l.helpAccount,
        'SYNC-QR-INVALID' || 'SRV-QR-INVALID' => l.helpQr,
        'SYNC-QUICK-INVALID' || 'SYNC-AUTO-INVALID-CONFIG' => l.helpCredentials,
        'SYNC-AUTO-ALREADY-REGISTERED' ||
        'SYNC-AUTO-TASK-RUNNING' =>
          l.helpAutoRunning,
        'SYNC-AUTO-KEEPALIVE-DISABLED' => l.helpConfig,
        'SYNC-AUTO-KEEPALIVE-EXPIRED' => l.helpAutoRenew,
        'SYNC-AUTO-TASK-NOT-FOUND' => l.helpAutoMissing,
        'SYNC-AUTO-CAPACITY-REACHED' => l.helpAutoFull,
        'SYNC-AUTO-UPLOAD-CREDENTIAL-INVALID' => l.helpCredentials,
        'SYNC-AUTO-QUOTA-UNAVAILABLE' ||
        'SYNC-AUTO-UPSTREAM-WAIT' ||
        'SYNC-AUTO-QUOTA-WAIT' ||
        'SYNC-AUTO-GATEWAY-SUSPENDED' =>
          l.helpAuto,
        'SRV-UPSTREAM-QUOTA' ||
        'SRV-AWMC-BUSY' ||
        'SRV-AWMC-DELETION-PAUSED' =>
          l.helpWait,
        'SRV-RANKING-WARMING' ||
        'SRV-RANKING-INVALID-INPUT' ||
        'SRV-SPECIAL-RANKING-LIMIT' ||
        'SRV-SPECIAL-RANKING-TYPE' ||
        'SRV-SPECIAL-RANKING-UNAVAILABLE' =>
          l.helpRankingLoad,
        'SRV-PROFILE-CONFLICT' || 'SRV-ISSUES-INVALID-STATE' => l.helpConflict,
        'SRV-RANKING-CONFLICT' => l.helpRanking,
        'SRV-ISSUES-INVALID-IMAGE' ||
        'SRV-ISSUES-UNSUPPORTED-IMAGE' ||
        'SRV-ISSUES-IMAGE-TOO-LARGE' ||
        'SRV-IMAGE-TOO-LARGE' ||
        'SRV-UNSUPPORTED-IMAGE-FORMAT' ||
        'SRV-EMPTY-IMAGE' =>
          l.helpAttachment,
        'SRV-ISSUES-CLIENT-TOKEN' || 'SRV-SURVEYS-CLIENT-TOKEN' => l.helpDevice,
        'SRV-PAYLOAD-TOO-LARGE' => l.helpLarge,
        'SRV-SURVEYS-CLOSED' || 'SRV-SURVEYS-EXPIRED' => l.helpSurveyClosed,
        'SRV-SURVEYS-ALREADY-SUBMITTED' ||
        'SRV-ALREADY-SUBMITTED' =>
          l.helpSurveyDone,
        'SRV-SURVEYS-INVALID-ANSWERS' ||
        'SRV-SURVEYS-INVALID-INPUT' ||
        'SRV-SURVEYS-SLUG-EXISTS' ||
        'SRV-ISSUES-INVALID-INPUT' ||
        'SRV-LOADING-TIPS-INVALID' ||
        'SRV-PROFILE-INVALID' ||
        'SRV-TRANSLATE-INVALID' ||
        'SRV-COMMENT-INVALID-REASON' =>
          l.helpCheckFields,
        'SRV-COMMENT-DELETE' ||
        'SRV-COMMENT-BULK-DELETE' ||
        'SRV-RATING-DELETE' =>
          l.helpDeleted,
        'SRV-COMMENT-CREATE' ||
        'SRV-RATING-WRITE' ||
        'SRV-PROFILE-WRITE' ||
        'SRV-KNOWLEDGE-WRITE' ||
        'SRV-BILI-UPLOAD' =>
          l.helpSubmit,
        'SRV-WS-ROOM-MIN-PLAYERS' ||
        'SRV-WS-ROOM-NOT-READY' ||
        'SRV-WS-GAME-START' =>
          l.helpRoomReady,
        'SRV-WS-PLAYER-OFFLINE' => l.helpOfflinePlayer,
        'SRV-WS-ROOM-PERMISSION' => l.helpRoomHost,
        'SRV-WS-GUESS-INVALID' || 'SRV-WS-LETTER-INVALID' => l.helpGuess,
        'SRV-WS-GUESS-LIMIT' ||
        'SRV-WS-GAME-ENDED' ||
        'SRV-WS-ROUND-OVER' ||
        'SRV-WS-ROUND-NOT-OVER' ||
        'SRV-WS-PLAYER-SURRENDERED' ||
        'SRV-WS-GAME-STATE' =>
          l.helpRound,
        'SRV-WS-SONG-POOL-EMPTY' => l.helpRoomPool,
        'SRV-WS-ROOM-ALREADY-IN' => l.helpAlreadyIn,
        'SRV-WS-GAME-MODE' || 'SRV-WS-INVALID-PARAM' => l.helpCheckFields,
        'SRV-INTERNAL' ||
        'SRV-INVALID-JSON' ||
        'SRV-REDIS-UNAVAILABLE' ||
        'SRV-DB-UNAVAILABLE' ||
        'NET-HTTPS-REQUIRED' ||
        'AUTH-UNSUPPORTED-GRANT' =>
          l.helpConfig,
        _
            when code.endsWith('-NOT-CONFIGURED') ||
                code.endsWith('-OAUTH-CONFIG') ||
                code == 'SRV-AUTH-CONFIG' =>
          l.helpConfig,
        _
            when code.startsWith('SRV-') &&
                !code.startsWith('SRV-WS-') &&
                (code.endsWith('-NOT-FOUND') || code.endsWith('-INVALID-ID')) =>
          l.helpMissing,
        _ => null,
      };

  static ErrorRecovery resolve(
    AppError error,
    AppLocalizations l, {
    SyncResultContext? sync,
  }) {
    final code = error.code.toUpperCase().replaceAll('_', '-');
    final status = error.httpStatus;
    ErrorRecovery guide(String steps, [String? summary]) => ErrorRecovery(
        summary ?? ErrorRecovery.summary(error.userMessage, l.helpTechnical),
        steps);

    if (sync == SyncResultContext.submitted ||
        code == 'SYNC-REFRESH-INCOMPLETE') {
      return guide(l.helpSynced, summary(error.userMessage, l.helpAfterSync));
    }
    if (code == 'SRV-WS-PLAYER-OFFLINE')
      return guide(l.helpOfflinePlayer, l.helpOfflineTitle);
    if (code.endsWith('UPSTREAM-CAPABILITY-MISSING'))
      return guide(l.helpFullUnavailable);
    if (code.endsWith('AWMC-NET-AUTH-FAILED'))
      return guide(l.helpConfig, l.helpServiceTitle);
    if (code.endsWith('AWMC-NET-TARGET-CHANGED'))
      return guide(l.helpScoreChanged, l.helpScoreUncertain);
    if (code.endsWith('ACCOUNT-READ-UNCERTAIN') ||
        code.endsWith('AWMC-NET-NOT-PERSISTED') ||
        code.endsWith('AWMC-NET-COUNT-MISMATCH'))
      return guide(l.helpSync, l.helpScoreUncertain);
    if (code.endsWith('ACCOUNT-INCOMPLETE') ||
        code.endsWith('INVALID-PAGINATION') ||
        code.endsWith('TARGET-RECORDS-INVALID') ||
        code.endsWith('AWMC-NET-VALIDATION-FAILED')) {
      return guide(l.helpPartialScores);
    }
    if (code.endsWith('ACCOUNT-CATALOG-INCOMPLETE') ||
        code.endsWith('NO-MATCHING-RECORDS')) return guide(l.helpMatchScores);
    if (code.endsWith('AWMC-NET-TARGET-NOT-FOUND'))
      return guide(l.helpAccountCheck);
    if (code.endsWith('EMPTY-SCORES')) return guide(l.helpNoScores);
    if (code.endsWith('LX-BADGE-MERGE-REQUIRED')) return guide(l.helpUpdate);
    if (code.endsWith('CATALOG-UNAVAILABLE') ||
        code.endsWith('AWMC-NET-CIRCUIT-OPEN')) return guide(l.helpWait);
    if (code.endsWith('FISH-AUTH-FAILED')) return guide(l.helpFish);
    if (code.endsWith('TARGET-RECORDS-FAILED') ||
        code.endsWith('AWMC-NET-UNAVAILABLE')) return guide(l.helpServer);
    if (code.endsWith('AWMC-NET-UPLOAD-FAILED') ||
        code.endsWith('FISH-UPLOAD-FAILED')) return guide(l.helpSync);
    if (error.stage == '好友成绩对比' &&
        (code == 'AUTH-FISH-CONSENT' || code.endsWith('FORBIDDEN')))
      return guide(l.helpFriendConsent, l.helpFriendTitle);
    if (error.stage == '验证开发者密钥' || error.stage == 'verify_admin_key') {
      if (status == 401 || status == 403) return guide(l.helpAdminKey);
    }
    if ((error.stage == 'create_issue' || error.stage == '提交反馈') &&
        (code == 'NET-TIMEOUT' ||
            code == 'NET-CLIENT' ||
            code == 'NET-OFFLINE' ||
            code == 'SRV-ISSUES-CREATE')) {
      return guide(l.helpIssueSubmitUncertain);
    }
    final business = _businessSteps(code, l);
    if (business != null) return guide(business);
    if (status == 413) return guide(l.helpLarge);
    if (code.endsWith('ACCOUNT-CHANGED') ||
        code.endsWith('ACCOUNT-MISMATCH') ||
        code == 'AUTH-AVATAR-MISMATCH' ||
        code == 'DATA-ACCOUNT-ID' ||
        code == 'DATA-ACCOUNT-SWITCH') return guide(l.helpAccountCheck);
    if (code.endsWith('QR-USER-MISMATCH')) {
      return guide(l.helpMismatch);
    }
    if (code.endsWith('FISH-CONSENT-REQUIRED') ||
        code.endsWith('FISH-WRITE-CONSENT-REQUIRED') ||
        code == 'AUTH-FISH-CONSENT' ||
        code == 'AUTH-FISH-UNAUTHORIZED') {
      return guide(l.helpFish);
    }
    if (code.endsWith('AWMC-OAUTH-REQUIRED') ||
        code == 'AUTH-AWMC-PLAYER-UNAUTHORIZED') {
      return guide(l.helpAwmc);
    }
    if (code.endsWith('EMPTY-SOURCE-SCORES') ||
        code.endsWith('FISH-SCORES-MASKED')) return guide(l.helpSyncSource);
    if (error.stage == '迁移成绩' &&
        status != 429 &&
        status != 401 &&
        status != 403 &&
        !code.endsWith('MAINTENANCE')) return guide(l.helpMigration);
    if (code == 'SRV-PROBER-QUOTA') return guide(l.helpWait);
    if (code.endsWith('QUOTA-EXCEEDED')) {
      return guide(l.helpWait, l.helpQuotaTitle);
    }
    if (code.startsWith('SYNC-AUTO-') && status != 429)
      return guide(l.helpAuto);
    if (status == 429 ||
        code.endsWith('RATE-LIMITED') ||
        code.endsWith('MAINTENANCE')) return guide(l.helpWait);
    if (code == 'SRV-AWMC-UPSTREAM' ||
        code.endsWith('AWMC-UPSTREAM-UNAVAILABLE')) {
      return guide(l.helpWait);
    }
    if (code == 'SRV-AWMC-GATEWAY') {
      return guide(l.helpGateway, l.helpGatewayTitle);
    }
    if (code.endsWith('GATEWAY-FAILED') ||
        code.endsWith('UPSTREAM-UNAVAILABLE') ||
        code.endsWith('UPSTREAM-ERROR')) {
      return guide(
          sync == null ? l.helpServer : l.helpSync, l.helpServiceTitle);
    }
    if (code.endsWith('-BUSY') || code == 'DATA-RESTORE-CRED-MIGRATING') {
      return guide(l.helpBusy);
    }
    if (code.contains('SONG-LIST') ||
        code == 'DATA-SONGS-MISSING' ||
        code == 'DATA-SYNC-NO-MATCH' ||
        code == 'DATA-SYNC-SONGS-EMPTY' ||
        code == 'DATA-MP-SONG-ID' ||
        code == 'DATA-OCR-SONG-ID') return guide(l.helpCatalog);
    if (code.contains('-AUDIO-') ||
        code.contains('-MAIDATA-') ||
        code.contains('-MEDIA-') ||
        code == 'DATA-MP-COVER') return guide(l.helpMedia);
    if (code.startsWith('DATA-COVER-') || code.startsWith('DATA-OCR-'))
      return guide(l.helpImage);
    if (code.startsWith('DATA-COMPARE-')) return guide(l.helpCompare);
    if (code == 'SRV-WS-ROOM-CREATE') return guide(l.helpRoomCreate);
    if (code.startsWith('NET-WS-') ||
        code.startsWith('SRV-WS-') ||
        code == 'NET-MP-LEAVE-TIMEOUT') return guide(l.helpRoom);
    if (code == 'SRV-RANKING-UPLOAD') return guide(l.helpRankingRetry);
    if (code.startsWith('SRV-RANKING-')) return guide(l.helpRanking);
    if (code.startsWith('AUTH-LXNS-') && !code.endsWith('FORBIDDEN'))
      return guide(l.helpLx);

    final specific = switch (code) {
      'APP-UPGRADE-REQUIRED' => l.helpUpdate,
      'AUTH-MAIMAI-HUB' => l.helpOcrLogin,
      'AUTH-SYNC-CRED-MISSING' => l.helpCredentials,
      'AUTH-QUICK-IDENTITY-MISSING' ||
      'SRV-AWMC-QR-REQUIRED' ||
      'SRV-AWMC-UNSUPPORTED' =>
        l.helpQuick,
      'DATA-QR-DECODE' => l.helpQr,
      'DATA-SYNC-NO-SCORES' => l.helpNoScores,
      'DATA-ACCOUNT-TX' ||
      'DATA-SYNC-NEED-REFRESH' ||
      'DATA-ACCOUNT-NEED-REFRESH' ||
      'DATA-ACCOUNT-CACHE-INVALID' ||
      'DATA-RECOMMEND-EMPTY' =>
        l.helpRefresh,
      'DATA-BACKUP-VERSION' => l.helpBackupVersion,
      'DATA-BACKUP-TOO-LARGE' || 'EXP-BACKUP-TOO-LARGE' => l.helpBackupSize,
      'DATA-BACKUP-INVALID' || 'DATA-BACKUP-EMPTY' => l.helpBackup,
      'DATA-RESTORE-CLEAR' ||
      'DATA-RESTORE-WRITE' ||
      'DATA-ACCOUNT-ROLLBACK' ||
      'DATA-ACCOUNT-RECOVERY' ||
      'DATA-ACCOUNT-RESTORE' ||
      'DATA-ACCOUNT-HISTORY-MIGRATE' =>
        l.helpRestore,
      'EXP-FILE-IO' ||
      'EXP-NO-STORAGE-DIR' ||
      'EXP-PUBLIC-DIR-UNWRITABLE' ||
      'EXP-COVER-SAVE' ||
      'DATA-AVATAR-SAVE' ||
      'DATA-PREF-SAVE' ||
      'DATA-ACCOUNT-WRITE' ||
      'DATA-ACCOUNT-SOURCE-SAVE' ||
      'DATA-SAVE-ALIASES' ||
      'DATA-SAVE-QQ' =>
        l.helpStorage,
      'DATA-ARCADE-EMPTY' ||
      'DATA-SPECIAL-RANKING' ||
      'DATA-KALEID-MISMATCH' ||
      'DATA-LOADING-TIPS-FORMAT' ||
      'DATA-LXNS-CONVERT' =>
        l.helpServer,
      'CFG-MP-ENV-MISSING' => l.helpUpdate,
      'SYS-LOCATION-UNAVAILABLE' => l.helpLocation,
      'SYS-LAUNCH-AUTH' => l.helpLaunch,
      'SRV-LOADING-TIPS-SUBMIT' || 'SRV-AVATAR-UNCONFIRMED' => l.helpSubmit,
      'NET-TLS' => l.helpTls,
      'SRV-LXNS-UPLOAD' => l.helpSync,
      _ => null,
    };
    if (specific != null) return guide(specific);
    if (code.startsWith('EXP-')) return guide(l.helpCapture);
    if (status == 403 || code.endsWith('FORBIDDEN'))
      return guide(l.helpForbidden);
    if (status == 401 || code.startsWith('AUTH-')) return guide(l.helpAccount);
    // 这些是调用方传入的固定诊断阶段，不匹配玩家看到的译文。
    final byStage = switch (error.stage) {
      '提交反馈' ||
      '发表评论' ||
      '提交谱面评分' ||
      '提交问卷' ||
      'create_issue' ||
      'post_issue_comment' =>
        l.helpSubmit,
      '搜索成绩' => l.helpSearch,
      '构建曲绘索引' => l.helpIndex,
      '读取收藏品进度' => l.helpServer,
      '识别曲绘' || '选择识别图片' || '选取图片' => l.helpImage,
      '扫码识别二维码' || '识别相册二维码' => l.helpQr,
      '导入自制谱面包' || '重新解析历史谱面包' => l.helpPack,
      '同步成绩至水鱼' || '同步成绩至落雪' => l.helpSync,
      '配置自动同步' => l.helpAuto,
      '重新拉取全量谱面' => l.helpCatalog,
      '检查应用更新' => l.helpCheckUpdate,
      '登出水鱼账号' || '退出账号' => l.helpSignOut,
      '配置同步凭据' => l.helpCredentials,
      '试听音频' => l.helpPreview,
      '下载音频' => l.helpAudio,
      '修改成绩历史' => l.helpSaveHistory,
      '保存图片' => l.helpImageSave,
      '选择壁纸' => l.helpWallpaper,
      '选择导出目录' => l.helpSaveFolder,
      '打开链接' => l.helpLaunch,
      '同步机台装扮' => l.helpStyle,
      '导入正解音' || '导入皮肤包' || '导入贴图' || '导入判定音效' => l.helpPickFile,
      '授权登录' => l.helpOAuth,
      '抽取谱面' => l.helpRandom,
      '编辑设置' || '保存反馈' => l.helpSettings,
      '导出成绩图片' => l.helpCapture,
      '迁移成绩' => l.helpMigration,
      '上传反馈图片' || 'upload_issue_image' => l.helpAttachment,
      '读取备份文件' || '导入并恢复备份' => l.helpBackup,
      '获取谱面代码' => l.helpMedia,
      '导出谱面包' || '导出收藏夹' || '导出本地备份' || '导出完整日志' || '导出运行日志' => l.helpStorage,
      _ => null,
    };
    if (byStage != null) return guide(byStage);
    if (sync == SyncResultContext.checkResult || code.startsWith('SYNC-')) {
      return guide(l.helpSync);
    }
    if (status == 404) return guide(l.helpMissing);
    if ((status ?? 0) >= 500 ||
        code.startsWith('SRV-') ||
        code == 'DATA-FORMAT' ||
        code == 'DATA-AWMC-NET' ||
        code.endsWith('-FETCH') ||
        code == 'DATA-AWMC-TREND') {
      return guide(l.helpServer);
    }
    if (code.startsWith('NET-')) return guide(l.helpNetwork);
    return guide(l.helpUnknown);
  }
}
