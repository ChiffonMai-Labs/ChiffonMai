package com.example.my_first_flutter_app

import android.app.Dialog
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Rect
import android.media.AudioManager
import android.media.MediaScannerConnection
import android.content.ContentUris
import android.content.ActivityNotFoundException
import android.database.Cursor
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.os.storage.StorageManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Log
import android.view.Display
import android.view.Surface
import android.view.SurfaceControl
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import android.view.animation.AlphaAnimation
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.WeakHashMap
import java.util.concurrent.Executors
import kotlin.math.roundToInt

/**
 * 主 Activity。
 *
 * ⚠️ 必须继承 [AudioServiceActivity]（它是 `FlutterActivity` 的子类），
 * **不能改回 `FlutterActivity`**：随身听的后台播放/通知栏走 audio_service，
 * 它要求承载的 Activity 是 AudioServiceActivity，否则 MediaSession 不会被正确
 * 关联，表现为「前台能播、切后台就没通知栏」。改了这里记得同步看
 * `AndroidManifest.xml` 里有没有 `com.ryanheise.audioservice.AudioService` 服务。
 *
 * 其余逻辑（三个 MethodChannel 与 intent 处理）与原来一致。
 */
class MainActivity : AudioServiceActivity() {
    override fun onStart() {
        super.onStart()
        AppUpdateAutoInstall.setForeground(this, true)
    }

    override fun onStop() {
        window.decorView.removeCallbacks(checkRatePower)
        cancelRateRecovery()
        stopPlaybackAnimation()
        super.onStop()
        AppUpdateAutoInstall.setForeground(this, false)
    }

    override fun onDestroy() {
        window.decorView.removeCallbacks(checkRatePower)
        cancelRateRecovery()
        stopPlaybackAnimation()
        detachSurfaceRateCallbacks()
        clearGameplayEdgeProtectionImmediately()
        if (keepScreenOn) {
            keepScreenOn = false
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        super.onDestroy()
    }

    companion object {
        private val galleryWriter = Executors.newSingleThreadExecutor()

        /** 桌面小组件点击时带的功能名，见 [HomeWidgetStore]。 */
        const val EXTRA_WIDGET_ACTION = "home_widget_action"

        /** 点击谱面视频导出通知时携带的跳转标记。 */
        const val EXTRA_OPEN_VIDEO_EXPORT = "open_video_export"

        /** 问题反馈可选附带的系统版本与设备型号通道。 */
        const val DEVICE_INFO_CHANNEL = "com.example.app/device_info"
    }

    private val CHANNEL = "com.example.app/media_store"
    private var appUpdateInstaller: AppUpdateInstaller? = null

    /** 桌面小组件：Dart 推数据过来，小组件上的点击再传回 Dart。 */
    private val HOME_WIDGET_CHANNEL = "com.example.app/home_widget"
    private var homeWidgetChannel: MethodChannel? = null

    /** 同导入通道的规则：Dart 准备好之前的点击先留着，等它来取。 */
    private var pendingWidgetAction: String? = null
    private var dartWidgetReady = false

    /** 收藏夹「一键导入」通道：把文件管理器/分享进来的文件路径交给 Dart。 */
    private val IMPORT_CHANNEL = "com.example.app/open_file"

    /**
     * 屏幕刷新率通道。
     *
     * Flutter 引擎从不调用 Android 的 `Surface.setFrameRate()`（见 flutter/flutter#160952），
     * 所以系统默认按 60Hz 合成，只在触摸后短暂升到 120Hz 再掉回去。
     * 谱面播放页必须自己投票要高刷，否则就会一直卡在「几秒 120 → 掉 60」的循环里。
     */
    private val DISPLAY_CHANNEL = "com.example.app/display"

    /** 只控制顶部状态栏；底部导航保持显示，避免沉浸全屏吃掉返回手势。 */
    private val SYSTEM_UI_CHANNEL = "com.example.app/system_ui"

    /** 读取系统已生成的动态配色，无需访问壁纸图片或申请存储权限。 */
    private val WALLPAPER_COLOR_CHANNEL = "com.example.app/wallpaper_color"

    /// 图片导出完成的系统通知。
    private val EXPORT_NOTIFICATION_CHANNEL = "com.example.app/export_notification"
    private val EXPORT_FILES_CHANNEL = "com.example.app/export_files"
    private val CRASH_REPORT_CHANNEL = "com.example.app/crash_report"
    private val NETWORK_TYPE_CHANNEL = "com.example.app/network_type"
    private val APP_INTEGRITY_CHANNEL = "com.example.app/app_integrity"
    private var statusBarHidden: Boolean? = null
    private var pvFullscreen = false

    /**
     * 随身听自定义通知栏通道。
     *
     * 为什么需要它：audio_service 的通知布局由系统 `MediaStyle` 决定，做不出
     * 「曲绘占左侧整高 + 右侧三行」的排版，所以通知改由
     * [PortableNotificationService] 用 RemoteViews 自绘（并用相同的通知 ID 顶掉
     * audio_service 那条）。Dart 侧负责把元数据、曲绘本地路径与播放状态推过来。
     */
    private val PORTABLE_NOTIFICATION_CHANNEL = "com.example.app/portable_notification"

    private var importChannel: MethodChannel? = null

    /** 随身听通知栏通道的引用：通知栏按钮被点时要用它 invokeMethod 回 Dart。 */
    private var portableNotificationChannel: MethodChannel? = null

    /** 谱面视频后台导出通知与前台保活通道。 */
    private val VIDEO_EXPORT_NOTIFICATION_CHANNEL = "com.example.app/video_export_notification"
    private var videoExportNotificationChannel: MethodChannel? = null
    private var pendingOpenVideoExport = false
    private var dartVideoExportReady = false

    /** 进入播放页前的窗口刷新率与 ARR 节能偏好，退出时原样还回去。 */
    private var savedDisplayModeId: Int? = null
    private var savedRefreshRate: Float? = null
    private var savedPowerSavingsBalanced: Boolean? = null
    private var highRefreshActive = false
    private var appliedRefreshRate: Float = 0f
    private var appliedRequestAtLeast = false
    private val surfaceRateCallbacks = WeakHashMap<SurfaceView, SurfaceHolder.Callback>()
    private var chartPlaying = false
    private var playbackView: FlutterView? = null
    private var playbackAnimation: AlphaAnimation? = null
    private val renewPlaybackAnimation = Runnable { updatePlaybackAnimation() }
    private val power by lazy { getSystemService(Context.POWER_SERVICE) as PowerManager }
    private val knownRateCap = Build.MODEL == "V2307A" && Build.VERSION.SDK_INT == 37
    private var compatibility = "off"
    private var detectedRateCap = false
    private var watchRatePower = false
    private var requestedRate: Float? = null
    private val cadenceProbe = PlaybackCadenceProbe {
        if ((currentDisplay()?.refreshRate?.roundToInt() ?: 0) >= 119) {
            detectedRateCap = true
            Log.i("ChartRefresh", "检测到应用持续收到 60Hz 帧信号")
        }
        updatePlaybackAnimation()
    }

    // 仅在支持的系统和高刷请求期间检查。省电或严重发热时撤回窗口与 Surface 投票。
    private val checkRatePower = object : Runnable {
        override fun run() {
            if (!watchRatePower || !hasWindowFocus() || isFinishing || isDestroyed) return
            val shouldRequestRate = !OriginOsRefresh.limited(power)
            if (shouldRequestRate != highRefreshActive) {
                setHighRefreshRate(requestedRate, true, compatibility)
            } else {
                window.decorView.postDelayed(this, 2000L)
            }
        }
    }
    private var rateRecoveryAttempted = false
    private var rateDialog: Dialog? = null
    private var rateChecksRemaining = 0
    private val dismissRateDialog = object : Runnable {
        override fun run() {
            if (--rateChecksRemaining > 0 && currentDisplay()?.refreshRate?.roundToInt() == 90) {
                window.decorView.postDelayed(this, 100L)
            } else {
                cancelRateRecovery()
            }
        }
    }

    // OriginOS 7 从安装器回到应用后可能沿用 90Hz，切换档位也无法解除。
    // 仅在系统仍未采用 120Hz 时短暂切换应用内窗口焦点，让系统重新评估前台窗口。
    // 恢复焦点会再次触发 Flutter 的 resumed，故每次进入播放页只尝试一次。
    private val recoverRate = Runnable {
        if (!highRefreshActive || compatibility == "off" || rateRecoveryAttempted || !hasWindowFocus() ||
            isFinishing || isDestroyed || isInMultiWindowMode ||
            appliedRefreshRate.roundToInt() < 120 || currentDisplay()?.refreshRate?.roundToInt() != 90 ||
            OriginOsRefresh.limited(power)
        ) return@Runnable
        rateRecoveryAttempted = true
        val dialog = Dialog(this)
        val popup = dialog.window ?: return@Runnable
        popup.setBackgroundDrawableResource(android.R.color.transparent)
        popup.clearFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND)
        popup.addFlags(WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL)
        popup.setWindowAnimations(0)
        popup.setLayout(1, 1)
        try {
            dialog.show()
            rateDialog = dialog
            // 档位更新后立即归还焦点，系统拒绝切换时最多等待一秒。
            rateChecksRemaining = 10
            window.decorView.postDelayed(dismissRateDialog, 100L)
        } catch (_: WindowManager.BadTokenException) {
            // 离页时窗口已失效，保留系统当前档位。
        }
    }

    private fun cancelRateRecovery() {
        window.decorView.removeCallbacks(recoverRate)
        window.decorView.removeCallbacks(dismissRateDialog)
        rateDialog?.dismiss()
        rateDialog = null
    }

    // iQOO 12 的 OriginOS 7 即使两层 Surface 都请求了 120Hz，也会在触摸结束后
    // 将 VSYNC-app 降到 60。原生动画能维持高刷，但同一个动画约 3 秒后失效。
    // 已验证机型提前启用，其他机型在自动模式下先确认是否持续限帧。
    private fun updatePlaybackAnimation() {
        if (compatibility == "off" || !chartPlaying || !highRefreshActive ||
            appliedRefreshRate.roundToInt() < 120 || !hasWindowFocus() ||
            isFinishing || isDestroyed || isInMultiWindowMode || OriginOsRefresh.limited(power)
        ) {
            stopPlaybackAnimation()
            return
        }
        if (compatibility == "auto" && !knownRateCap && !detectedRateCap) {
            cadenceProbe.start()
            return
        }
        cadenceProbe.stop()
        val view = playbackView ?: collectDisplayViews().first.filterIsInstance<FlutterView>()
            .firstOrNull() ?: return
        if (!view.isAttachedToWindow || (view.animation != null && view.animation !== playbackAnimation)) {
            stopPlaybackAnimation()
            return
        }
        view.removeCallbacks(renewPlaybackAnimation)
        if (playbackView == null) Log.i("ChartRefresh", "启用播放高刷兼容 $compatibility")
        playbackView = view
        val animation = AlphaAnimation(1f, 1f).apply { duration = 2650L }
        playbackAnimation = animation
        view.startAnimation(animation)
        view.postDelayed(renewPlaybackAnimation, 2000L)
    }

    private fun stopPlaybackAnimation() {
        cadenceProbe.stop()
        val view = playbackView ?: return
        Log.i("ChartRefresh", "停止播放高刷兼容")
        view.removeCallbacks(renewPlaybackAnimation)
        if (view.animation === playbackAnimation) view.clearAnimation()
        playbackView = null
        playbackAnimation = null
    }

    /** 谱面播放器音频硬件输出参数查询通道，供 SoLoud 初始化对齐采样率与缓冲帧数。 */
    private val SIMAI_AUDIO_CHANNEL = "simai_flutter/audio"

    /** 横屏游玩边沿手势保护状态：在左右边缘中段屏蔽侧滑返回手势，避免滑星贴边触发取消。 */
    private var gameplayEdgeProtectionEnabled = false
    private var edgeProtectionListenerAttached = false

    /** 谱面播放器屏幕常亮开关状态，恢复窗口时补设防息屏标志。 */
    private var keepScreenOn = false

    private val edgeProtectionLayoutListener = View.OnLayoutChangeListener { _, left, top, right, bottom, oldLeft, oldTop, oldRight, oldBottom ->
        if (!gameplayEdgeProtectionEnabled) return@OnLayoutChangeListener
        if ((right - left) != (oldRight - oldLeft) || (bottom - top) != (oldBottom - oldTop)) {
            applyGameplayEdgeProtection()
        }
    }

    /**
     * 待交给 Dart 处理的导入文件路径。
     *
     * 冷启动时 `configureFlutterEngine` 会先把路径存这里，等 Dart 侧注册好监听后
     * 主动调 `getInitialImportPath` 取走——直接 invokeMethod 会撞上「Dart 还没
     * 注册 handler」的竞态，消息就丢了。
     */
    private var pendingImportPath: String? = null

    /**
     * Dart 侧是否已经注册好导入监听。
     *
     * 由 Dart 启动后第一次调 `getInitialImportPath` 置位。只有它为 true 时，
     * 实时投递（`onFileOpened`）才是可靠的；否则必须留在 [pendingImportPath] 里等 Dart 来取。
     */
    private var dartImportReady = false

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        CrashReporter.install(this)
        super.onCreate(savedInstanceState)
    }

    /// 没有通知权限时系统会直接忽略，不影响导出结果。
    private fun showExportNotification(title: String, text: String) {
        val channelId = "com.example.my_first_flutter_app.channel.export"
        val manager = getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(channelId, NativeL10n.text(this, "图片导出"), NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(
                this,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, channelId)
        } else {
            Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        // 每次导出一条，互不覆盖
        manager.notify((System.currentTimeMillis() and 0x7FFFFFFF).toInt(), notification)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        appUpdateInstaller = AppUpdateInstaller(this).also { it.register(flutterEngine) }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WALLPAPER_COLOR_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "getSystemWallpaperColor") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                    result.success(null)
                } else {
                    try {
                        // 系统调色板的主色调，以中间明度作为 Flutter 主题的种子色。
                        val color = getColor(android.R.color.system_accent1_500)
                        result.success(color.toLong() and 0xFFFFFFFFL)
                    } catch (e: Exception) {
                        result.error("WALLPAPER_COLOR_UNAVAILABLE", NativeL10n.text(this, "无法读取系统壁纸配色"), null)
                    }
                }
            }

        val widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HOME_WIDGET_CHANNEL
        )
        homeWidgetChannel = widgetChannel
        widgetChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    @Suppress("UNCHECKED_CAST")
                    val values = call.arguments as? Map<String, Any?> ?: emptyMap()
                    HomeWidgetStore.write(applicationContext, values)
                    HomeWidgetStore.refreshAll(applicationContext)
                    result.success(true)
                }
                "refreshLanguage" -> {
                    HomeWidgetStore.refreshAll(applicationContext)
                    result.success(true)
                }
                "getNextPlayDone" ->
                    result.success(HomeWidgetStore.nextPlayDone(applicationContext).toList())
                "clearNextPlayDone" -> {
                    HomeWidgetStore.clearNextPlayDone(
                        applicationContext,
                        call.argument<List<String>>("ids").orEmpty()
                    )
                    result.success(true)
                }
                "takePendingAction" -> {
                    dartWidgetReady = true
                    result.success(pendingWidgetAction)
                    pendingWidgetAction = null
                }
                else -> result.notImplemented()
            }
        }
        handleWidgetIntent(intent)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CRASH_REPORT_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "takePendingCrash" -> result.success(CrashReporter.takePending(this))
                    "notifyCrashReport" -> {
                        CrashReporter.notify(
                            this,
                            call.argument<String>("title") ?: "ChiffonMai 上次异常退出",
                            call.argument<String>("text") ?: ""
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXPORT_NOTIFICATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "notifyExportDone") {
                    showExportNotification(
                        call.argument<String>("title") ?: "导出成功",
                        call.argument<String>("text") ?: ""
                    )
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXPORT_FILES_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openFolder") {
                    result.success(openExportFolder(call.argument<String>("path")))
                } else if (call.method == "saveToDownloads") {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName")
                    val subDir = call.argument<String>("subDir")
                    val mimeType = call.argument<String>("mimeType")
                    if (bytes == null || fileName == null || !isExportSegment(fileName) ||
                        subDir?.split('/')?.any { !isExportSegment(it) } == true
                    ) {
                        result.error("INVALID_ARGUMENTS", "请检查导出文件名和目录后重试。", null)
                        return@setMethodCallHandler
                    }
                    val root = "${Environment.DIRECTORY_DOWNLOADS}/ChiffonMai"
                    val directory = if (subDir == null) root else "$root/$subDir"
                    galleryWriter.execute {
                        val path = writeMediaStoreFile(
                            MediaStore.Downloads.EXTERNAL_CONTENT_URI, bytes, fileName,
                            mimeType?.takeIf { it.isNotBlank() } ?: exportMimeType(fileName),
                            directory
                        )
                        runOnUiThread { result.success(path) }
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_UI_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "setStatusBarHidden") {
                    statusBarHidden = call.argument<Boolean>("hidden") ?: false
                    pvFullscreen = call.argument<Boolean>("fullscreen") ?: false
                    applyStatusBarVisibility()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_INFO_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getDeviceInfo") {
                    result.success(
                        mapOf(
                            "osVersion" to (Build.VERSION.RELEASE ?: ""),
                            "brand" to (Build.MANUFACTURER ?: ""),
                            "model" to (Build.MODEL ?: "")
                        )
                    )
                } else {
                    result.notImplemented()
                }
            }

        // 随身听通知栏：Dart → 原生
        val notificationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PORTABLE_NOTIFICATION_CHANNEL
        )
        portableNotificationChannel = notificationChannel
        notificationChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?> ?: emptyMap()
                    PortableNotificationService.update(
                        applicationContext,
                        PortableNotificationState(
                            title = args["title"] as? String ?: "",
                            artist = args["artist"] as? String ?: "",
                            artPath = args["artPath"] as? String,
                            isPlaying = args["isPlaying"] as? Boolean ?: false,
                            hasNext = args["hasNext"] as? Boolean ?: false,
                            hasPrevious = args["hasPrevious"] as? Boolean ?: false
                        )
                    )
                    result.success(true)
                }
                "hide" -> {
                    PortableNotificationService.hide(applicationContext)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // 通知栏按钮点击 → 原生 → Dart。走和 App 内按钮同一条路径（都由
        // PortablePlayerController 执行），状态不会分叉。
        PortableNotificationBridge.dispatch = { action ->
            runOnUiThread {
                portableNotificationChannel?.invokeMethod("onMediaAction", action)
            }
        }

        val videoExportChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            VIDEO_EXPORT_NOTIFICATION_CHANNEL
        )
        videoExportNotificationChannel = videoExportChannel
        videoExportChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateProgress" -> {
                    VideoExportNotificationService.updateProgress(
                        context = applicationContext,
                        title = call.argument<String>("title") ?: "",
                        detailText = call.argument<String>("detailText") ?: "",
                        subText = call.argument<String>("subText"),
                        progressPermille = call.argument<Int>("progressPermille") ?: 0,
                        indeterminate = call.argument<Boolean>("indeterminate") ?: false,
                        cancelling = call.argument<Boolean>("cancelling") ?: false
                    )
                    result.success(null)
                }
                "finish" -> {
                    VideoExportNotificationService.finish(
                        context = applicationContext,
                        status = call.argument<String>("status") ?: "",
                        title = call.argument<String>("title") ?: "",
                        message = call.argument<String>("message")
                    )
                    result.success(null)
                }
                "clear" -> {
                    VideoExportNotificationService.clear(applicationContext)
                    result.success(null)
                }
                "takePendingOpenVideoExport" -> {
                    dartVideoExportReady = true
                    val open = pendingOpenVideoExport
                    pendingOpenVideoExport = false
                    result.success(open)
                }
                else -> result.notImplemented()
            }
        }
        VideoExportNotificationBridge.onCancelRequested = {
            runOnUiThread {
                videoExportNotificationChannel?.invokeMethod("onCancelRequested", null)
            }
        }
        handleVideoExportIntent(intent)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "viewImage") {
                viewImage(call.argument<String>("path"), result)
            } else if (call.method == "saveImage") {
                val imageBytes = call.argument<ByteArray>("imageBytes")
                val fileName = call.argument<String>("fileName")
                
                if (imageBytes != null && fileName != null) {
                    // MediaStore 的查询和写入可能较慢，放到后台串行执行。
                    galleryWriter.execute {
                        val path = saveImageToGallery(imageBytes, fileName)
                        runOnUiThread {
                            if (path != null) {
                                result.success(path)
                            } else {
                                result.error("FAILED", "无法保存到相册，请检查存储空间后重试。", null)
                            }
                        }
                    }
                } else {
                    result.error("INVALID_ARGUMENTS", "缺少图片或文件名，请重新导出。", null)
                }
            } else {
                result.notImplemented()
            }
        }

        importChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, IMPORT_CHANNEL)
        importChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                // Dart 启动后主动取走冷启动带来的文件；取一次即清空，避免重启后重复导入
                "getInitialImportPath" -> {
                    dartImportReady = true
                    val path = pendingImportPath
                    pendingImportPath = null
                    result.success(path)
                }
                else -> result.notImplemented()
            }
        }

        // 冷启动：Activity 的启动 intent 就带着文件
        handleImportIntent(intent)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DISPLAY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isOriginOs7" -> OriginOsRefresh.check { result.success(it) }
                "setHighRefreshRate" -> {
                    val targetRate = call.argument<Number>("targetRate")?.toFloat()
                    val chartPlayer = call.argument<Boolean>("chartPlayer") == true
                    val mode = call.argument<String>("compatibility") ?: "off"
                    result.success(setHighRefreshRate(targetRate, chartPlayer, mode))
                }
                "setChartPlaying" -> {
                    chartPlaying = call.arguments == true
                    // 暂停只停动画和采样。同一谱面继续播放时复用已确认的限帧结果。
                    updatePlaybackAnimation()
                    result.success(null)
                }
                "restoreRefreshRate" -> {
                    restoreRefreshRate()
                    result.success(null)
                }
                "queryRefreshRate" -> result.success(queryRefreshRateInfo())
                "setGameplayEdgeProtection" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    setGameplayEdgeProtection(enabled)
                    result.success(null)
                }
                "setKeepScreenOn" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    setKeepScreenOn(enabled)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SIMAI_AUDIO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAndroidAudioOutputConfig" -> result.success(queryAndroidAudioOutputConfig())
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NETWORK_TYPE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "isCellularNetwork") {
                    result.success(isCellularNetwork())
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_INTEGRITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "verifyIntegrity") {
                    result.success(AppIntegrityVerifier.verify(applicationContext))
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        // 横竖屏切换或窗口尺寸变化可能重建 Surface，补投目标刷新率并刷新边沿手势排除区。
        if (highRefreshActive && appliedRefreshRate > 0f) {
            window.decorView.post {
                if (highRefreshActive && appliedRefreshRate > 0f) {
                    applyRefreshRateToViewsAndSurfaces(appliedRefreshRate, appliedRequestAtLeast)
                }
            }
        }
        if (gameplayEdgeProtectionEnabled) {
            applyGameplayEdgeProtection()
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        window.decorView.removeCallbacks(checkRatePower)
        if (hasFocus && watchRatePower) checkRatePower.run()
        updatePlaybackAnimation()
        // Flutter 在窗口恢复时也会重设系统栏，等其完成后再恢复可见性偏好、高刷投票与边沿保护。
        if (hasFocus) {
            window.decorView.post {
                applyStatusBarVisibility()
                if (highRefreshActive && appliedRefreshRate > 0f) {
                    applyRefreshRateToViewsAndSurfaces(appliedRefreshRate, appliedRequestAtLeast)
                }
                if (gameplayEdgeProtectionEnabled) {
                    updateGameplayEdgeExclusionRects(window.decorView)
                }
            }
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        window.decorView.post {
            applyStatusBarVisibility()
            if (keepScreenOn) {
                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            }
            if (highRefreshActive && appliedRefreshRate > 0f) {
                applyRefreshRateToViewsAndSurfaces(appliedRefreshRate, appliedRequestAtLeast)
            }
            if (gameplayEdgeProtectionEnabled) {
                updateGameplayEdgeExclusionRects(window.decorView)
            }
        }
    }

    /** 开启或关闭谱面播放器的窗口防息屏标志。 */
    private fun setKeepScreenOn(enabled: Boolean) {
        keepScreenOn = enabled
        runOnUiThread {
            if (enabled) {
                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun applyStatusBarVisibility() {
        val hidden = statusBarHidden ?: return
        // 小窗 / 分屏里没有可控制的状态栏；HyperOS 上此时再 show 状态栏，
        // 恢复后会报出比窗口还高的顶部安全区（issue #4）。
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isInMultiWindowMode) return
        val decor = window.decorView
        // Android 14 及以前同时保留窗口级全屏标志，避免部分系统在刷新浅色
        // 状态栏外观时把 InsetsController 的隐藏请求覆盖。只隐藏顶部系统栏。
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            if (hidden || pvFullscreen) window.addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
            else window.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.insetsController?.let { controller ->
                if (pvFullscreen) {
                    controller.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                    controller.hide(WindowInsets.Type.systemBars())
                } else {
                    controller.systemBarsBehavior = WindowInsetsController.BEHAVIOR_DEFAULT
                    controller.show(WindowInsets.Type.navigationBars())
                    if (hidden) controller.hide(WindowInsets.Type.statusBars())
                    else controller.show(WindowInsets.Type.statusBars())
                }
            }
        } else {
            // 只切换 FULLSCREEN，清理会吞边缘手势的全屏导航标志。
            var flags = decor.systemUiVisibility and
                (View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE or
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY).inv()
            flags = when {
                pvFullscreen -> flags or View.SYSTEM_UI_FLAG_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                hidden -> flags or View.SYSTEM_UI_FLAG_FULLSCREEN
                else -> flags and View.SYSTEM_UI_FLAG_FULLSCREEN.inv()
            }
            decor.systemUiVisibility = flags
        }
        // 让 Flutter 重新取得真实的状态栏、刘海和导航栏安全区域，不补固定边距。
        decor.requestApplyInsets()
    }

    // ---------------------------------------------------------------------
    // 高刷新率
    // ---------------------------------------------------------------------

    /** 让窗口按指定刷新率（为空时取屏幕支持的最高刷新率）合成，返回实际生效的信息。 */
    private fun setHighRefreshRate(targetRate: Float?, chartPlayer: Boolean, mode: String): Map<String, Any?> {
        val info = mutableMapOf<String, Any?>()
        try {
            val display = currentDisplay()
            if (display == null) {
                info["ok"] = false
                info["error"] = "no display"
                return info
            }

            val lp = window.attributes
            val pool = sameResolutionModes(display)
            val rates = pool
                .map { it.refreshRate }
                .distinct()
                .sorted()
            info["supportedRates"] = rates

            val currentId = display.mode?.modeId ?: 0

            // 只在第一次进入时保存原始设置，避免重复调用把「已经是高刷」的状态存成基线
            if (!highRefreshActive) {
                savedDisplayModeId = lp.preferredDisplayModeId
                savedRefreshRate = lp.preferredRefreshRate
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                    savedPowerSavingsBalanced = window.isFrameRatePowerSavingsBalanced
                }
            }

            // 目标刷新率必须取自**实际选中的 mode**，不能用全局最高值：
            // 分辨率一致性约束可能让部分刷新率的 mode 落选，此时如果给 Surface 报不匹配的值，
            // 就会和真实 mode 对不上。
            val chosenMode = if (targetRate != null && targetRate > 0f) {
                pool.minByOrNull { kotlin.math.abs(it.refreshRate - targetRate) }
            } else {
                pool.maxByOrNull { it.refreshRate }
            }
            val effectiveRate = chosenMode?.refreshRate ?: display.refreshRate
            val maxPoolRate = pool.maxOfOrNull { it.refreshRate } ?: display.refreshRate
            val requestAtLeast = effectiveRate >= maxPoolRate - 0.5f

            window.decorView.removeCallbacks(checkRatePower)
            watchRatePower = chartPlayer && OriginOsRefresh.supported &&
                effectiveRate.roundToInt() >= 120 && (targetRate == null || targetRate >= 120f)
            requestedRate = targetRate
            val nextMode = if (watchRatePower && (mode == "force" || mode == "auto")) mode else "off"
            if (nextMode != compatibility || effectiveRate != appliedRefreshRate) {
                detectedRateCap = false
                stopPlaybackAnimation()
                cancelRateRecovery()
            }
            compatibility = nextMode
            info["compatibility"] = compatibility
            if (watchRatePower) {
                window.decorView.postDelayed(checkRatePower, 2000L)
                if (OriginOsRefresh.limited(power)) {
                    cancelRateRecovery()
                    stopPlaybackAnimation()
                    clearRateVotes()
                    info["powerLimited"] = true
                    info["ok"] = true
                    return info
                }
            }

            // preferredDisplayModeId 是 API 23+ 的窗口属性，会一直生效到窗口销毁，
            // 比给 Surface 投票更稳，是这里的主力手段。
            if (chosenMode != null && chosenMode.modeId != 0) {
                lp.preferredDisplayModeId = chosenMode.modeId
                info["modeId"] = chosenMode.modeId
                info["modeRate"] = effectiveRate
                info["modeResolution"] = "${chosenMode.physicalWidth}x${chosenMode.physicalHeight}"
            }
            // preferredRefreshRate 作为附加提示一起给上；两者一致时不会被系统当成冲突
            lp.preferredRefreshRate = effectiveRate
            // Android 15+ 默认启用 ARR 帧率节能平衡，会在触控增强窗口（约 3 秒）结束后回落到 60Hz；
            // 播放页需显式关闭窗口级节能平衡，避免被 ViewRootImpl 降频。
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                lp.setFrameRatePowerSavingsBalanced(false)
            }
            window.attributes = lp
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                window.setFrameRatePowerSavingsBalanced(false)
                info["powerSavingsBalanced"] = window.isFrameRatePowerSavingsBalanced
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
                info["hasArrSupport"] = display.hasArrSupport()
            }
            info["appliedRate"] = effectiveRate
            info["currentModeId"] = currentId
            info["currentRate"] = display.refreshRate
            highRefreshActive = true
            appliedRefreshRate = effectiveRate
            appliedRequestAtLeast = requestAtLeast

            // API 30+ 向 View、Surface 与 SurfaceControl 同步投票，避免子视图或 ARR 策略覆盖窗口设置
            applyRefreshRateToViewsAndSurfaces(effectiveRate, requestAtLeast)
            updatePlaybackAnimation()
            if (compatibility != "off" && !rateRecoveryAttempted) {
                window.decorView.removeCallbacks(recoverRate)
                if (display.refreshRate.roundToInt() == 90) {
                    window.decorView.postDelayed(recoverRate, 200L)
                }
            }
            info["ok"] = true
        } catch (e: Exception) {
            info["ok"] = false
            info["error"] = e.message
        }
        return info
    }

    /** 退出播放页：把刷新率交还给系统，并兜底清空游玩边沿手势保护。 */
    private fun restoreRefreshRate() {
        watchRatePower = false
        window.decorView.removeCallbacks(checkRatePower)
        compatibility = "off"
        detectedRateCap = false
        cancelRateRecovery()
        rateRecoveryAttempted = false
        chartPlaying = false
        stopPlaybackAnimation()
        if (gameplayEdgeProtectionEnabled) setGameplayEdgeProtection(false)
        clearRateVotes()
    }

    private fun clearRateVotes() {
        try {
            if (!highRefreshActive) return
            val lp = window.attributes
            lp.preferredDisplayModeId = savedDisplayModeId ?: 0
            lp.preferredRefreshRate = savedRefreshRate ?: 0f
            val restoreBalanced = savedPowerSavingsBalanced ?: true
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                lp.setFrameRatePowerSavingsBalanced(restoreBalanced)
            }
            window.attributes = lp
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                window.setFrameRatePowerSavingsBalanced(restoreBalanced)
            }
            detachSurfaceRateCallbacks()
            // rate 传 0 表示清除 View / Surface / SurfaceControl 的刷新率偏好
            applyRefreshRateToViewsAndSurfaces(0f, false)
        } catch (e: Exception) {
            e.printStackTrace()
        } finally {
            highRefreshActive = false
            appliedRefreshRate = 0f
            appliedRequestAtLeast = false
            savedDisplayModeId = null
            savedRefreshRate = null
            savedPowerSavingsBalanced = null
        }
    }

    // ---------------------------------------------------------------------
    // 横屏游玩边沿手势保护与音频硬件参数查询
    // ---------------------------------------------------------------------

    /** 开启或关闭横屏游玩时的左右边缘系统返回手势排除区，避免滑星贴边触发 ACTION_CANCEL。 */
    private fun setGameplayEdgeProtection(enabled: Boolean) {
        gameplayEdgeProtectionEnabled = enabled
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val decorView = window.decorView
        if (enabled) {
            if (!edgeProtectionListenerAttached) {
                decorView.addOnLayoutChangeListener(edgeProtectionLayoutListener)
                edgeProtectionListenerAttached = true
            }
        } else if (edgeProtectionListenerAttached) {
            decorView.removeOnLayoutChangeListener(edgeProtectionLayoutListener)
            edgeProtectionListenerAttached = false
        }
        applyGameplayEdgeProtection()
    }

    /** 在下一帧布局后应用或清空左右边缘的系统手势排除矩形。 */
    private fun applyGameplayEdgeProtection() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val decorView = window.decorView
        decorView.post {
            updateGameplayEdgeExclusionRects(decorView)
        }
    }

    private fun updateGameplayEdgeExclusionRects(decorView: View) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        try {
            if (!gameplayEdgeProtectionEnabled) {
                decorView.systemGestureExclusionRects = emptyList()
                return
            }
            val width = decorView.width
            val height = decorView.height
            if (width <= 0 || height <= 0) return

            val density = resources.displayMetrics.density
            // Android 10+ 单边手势排除高度上限为 200dp；在左右边缘纵向居中各保护宽 32dp 的矩形区域。
            val edgeWidth = (32f * density).roundToInt().coerceIn(1, width)
            val exclusionHeight = minOf((200f * density).toInt(), height).coerceAtLeast(1)
            val top = ((height - exclusionHeight) / 2).coerceAtLeast(0)
            val bottom = (top + exclusionHeight).coerceAtMost(height)

            decorView.systemGestureExclusionRects = listOf(
                Rect(0, top, edgeWidth, bottom),
                Rect((width - edgeWidth).coerceAtLeast(0), top, width, bottom),
            )
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    /** Activity 销毁前同步清空边沿手势排除区与布局监听。 */
    private fun clearGameplayEdgeProtectionImmediately() {
        if (!gameplayEdgeProtectionEnabled && !edgeProtectionListenerAttached) return
        gameplayEdgeProtectionEnabled = false
        try {
            val decorView = window.decorView
            if (edgeProtectionListenerAttached) {
                decorView.removeOnLayoutChangeListener(edgeProtectionLayoutListener)
                edgeProtectionListenerAttached = false
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                decorView.systemGestureExclusionRects = emptyList()
            }
        } catch (_: Exception) {
            // 销毁阶段忽略窗口不可用异常
        }
    }

    /** 检测当前活跃网络是否仅走移动蜂窝数据（排除 Wi-Fi 与以太网）。 */
    private fun isCellularNetwork(): Boolean {
        return try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val network = cm.activeNetwork ?: return false
                val caps = cm.getNetworkCapabilities(network) ?: return false
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) &&
                    !caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                    !caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
            } else {
                @Suppress("DEPRECATION")
                val info = cm.activeNetworkInfo ?: return false
                @Suppress("DEPRECATION")
                info.isConnected && info.type == ConnectivityManager.TYPE_MOBILE
            }
        } catch (_: Exception) {
            false
        }
    }

    /** 查询 Android 原生音频输出采样率与每缓冲帧数；读取或解析失败时返回空字段。 */
    private fun queryAndroidAudioOutputConfig(): Map<String, Int?> {
        val audioManager = try {
            getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
        val sampleRate = parsePositiveAudioProperty(
            audioManager,
            AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE,
        )
        val framesPerBuffer = parsePositiveAudioProperty(
            audioManager,
            AudioManager.PROPERTY_OUTPUT_FRAMES_PER_BUFFER,
        )
        return mapOf(
            "sampleRate" to sampleRate,
            "framesPerBuffer" to framesPerBuffer,
        )
    }

    private fun parsePositiveAudioProperty(audioManager: AudioManager?, key: String): Int? {
        return try {
            audioManager?.getProperty(key)?.trim()?.toIntOrNull()?.takeIf { it > 0 }
        } catch (_: Exception) {
            null
        }
    }

    private fun queryRefreshRateInfo(): Map<String, Any?> {
        val info = mutableMapOf<String, Any?>()
        try {
            val display = currentDisplay()
            info["supportedRates"] = display?.let { sameResolutionModes(it) }
                ?.map { it.refreshRate }
                ?.distinct()
                ?.sorted()
            info["currentRate"] = display?.refreshRate
            info["currentModeId"] = display?.mode?.modeId
            info["apiLevel"] = Build.VERSION.SDK_INT
            info["active"] = highRefreshActive
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                info["powerSavingsBalanced"] = window.isFrameRatePowerSavingsBalanced
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
                info["hasArrSupport"] = display?.hasArrSupport()
            }
        } catch (e: Exception) {
            info["error"] = e.message
        }
        return info
    }

    private fun currentDisplay(): Display? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                display
            } else {
                @Suppress("DEPRECATION")
                windowManager.defaultDisplay
            }
        } catch (e: Exception) {
            null
        }
    }

    /**
     * 获取与当前分辨率及无缝切换组一致的可用显示模式列表，避免误选不可无缝切入的私有模式组。
     */
    private fun sameResolutionModes(display: Display): List<Display.Mode> {
        val modes = display.supportedModes ?: return emptyList()
        if (modes.isEmpty()) return emptyList()

        val current = display.mode
        val sameResolution = modes.filter {
            it.physicalWidth == current.physicalWidth &&
                it.physicalHeight == current.physicalHeight
        }
        val resolutionPool = if (sameResolution.isNotEmpty()) sameResolution else modes.toList()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val altRates = current.alternativeRefreshRates
            if (altRates.isNotEmpty()) {
                val sameGroup = resolutionPool.filter { mode ->
                    mode.modeId == current.modeId ||
                        altRates.any { kotlin.math.abs(it - mode.refreshRate) < 0.5f }
                }
                if (sameGroup.isNotEmpty()) {
                    return sameGroup
                }
            }
        }
        return resolutionPool
    }

    /** 收集需要参与高刷投票的根视图、Flutter 视图以及所有 SurfaceView。 */
    private fun collectDisplayViews(): Pair<List<View>, List<SurfaceView>> {
        val root = window.decorView as? ViewGroup ?: return emptyList<View>() to emptyList()
        val voteViews = mutableListOf<View>()
        val surfaceViews = mutableListOf<SurfaceView>()
        val queue = ArrayDeque<View>()
        queue.addLast(root)
        while (queue.isNotEmpty()) {
            val view = queue.removeFirst()
            if (view === root || view is SurfaceView || view.javaClass.name.contains("Flutter")) {
                voteViews.add(view)
            }
            if (view is SurfaceView) {
                surfaceViews.add(view)
            }
            if (view is ViewGroup) {
                for (i in 0 until view.childCount) {
                    queue.addLast(view.getChildAt(i))
                }
            }
        }
        return voteViews to surfaceViews
    }

    /** 根据目标帧率与系统版本选择 Surface 兼容模式。 */
    private fun frameRateCompatibility(rate: Float, requestAtLeast: Boolean): Int {
        if (rate <= 0f) return Surface.FRAME_RATE_COMPATIBILITY_DEFAULT
        if (requestAtLeast && Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
            return Surface.FRAME_RATE_COMPATIBILITY_AT_LEAST
        }
        return Surface.FRAME_RATE_COMPATIBILITY_FIXED_SOURCE
    }

    /** 向 View 树（API 35+）及所有 SurfaceView / SurfaceControl 同步投票或清除目标刷新率。 */
    private fun applyRefreshRateToViewsAndSurfaces(rate: Float, requestAtLeast: Boolean) {
        val (voteViews, surfaceViews) = collectDisplayViews()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            val requestedRate = if (rate > 0f) rate else View.REQUESTED_FRAME_RATE_CATEGORY_DEFAULT
            for (view in voteViews) {
                try {
                    view.requestedFrameRate = requestedRate
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        for (surfaceView in surfaceViews) {
            if (rate > 0f && highRefreshActive) {
                ensureSurfaceRateCallback(surfaceView)
            }
            applyFrameRateToSurfaceView(surfaceView, rate, requestAtLeast)
        }
    }

    /** 同时通过 Surface.setFrameRate 与 SurfaceControl.Transaction 向 SurfaceFlinger 投票。 */
    private fun applyFrameRateToSurfaceView(
        surfaceView: SurfaceView,
        rate: Float,
        requestAtLeast: Boolean,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val compatibility = frameRateCompatibility(rate, requestAtLeast)
        try {
            val surface = surfaceView.holder.surface
            if (surface != null && surface.isValid) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    surface.setFrameRate(
                        rate,
                        compatibility,
                        Surface.CHANGE_FRAME_RATE_ALWAYS,
                    )
                } else {
                    surface.setFrameRate(rate, compatibility)
                }
            }
        } catch (e: Exception) {
            // 拿不到 Surface（比如正处于 hybrid composition 切换中）不影响其余通道
            e.printStackTrace()
        }
        try {
            val sc = surfaceView.surfaceControl
            if (sc != null && sc.isValid) {
                SurfaceControl.Transaction().use { tx ->
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        tx.setFrameRate(
                            sc,
                            rate,
                            compatibility,
                            Surface.CHANGE_FRAME_RATE_ALWAYS,
                        )
                    } else {
                        tx.setFrameRate(sc, rate, compatibility)
                    }
                    tx.apply()
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    /** 监听 Surface 重建或尺寸变化，在高刷激活期间自动补投帧率。 */
    private fun ensureSurfaceRateCallback(surfaceView: SurfaceView) {
        if (surfaceRateCallbacks.containsKey(surfaceView)) return
        val callback = object : SurfaceHolder.Callback {
            override fun surfaceCreated(holder: SurfaceHolder) {
                if (highRefreshActive && appliedRefreshRate > 0f) {
                    applyFrameRateToSurfaceView(surfaceView, appliedRefreshRate, appliedRequestAtLeast)
                }
            }

            override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
                if (highRefreshActive && appliedRefreshRate > 0f) {
                    applyFrameRateToSurfaceView(surfaceView, appliedRefreshRate, appliedRequestAtLeast)
                }
            }

            override fun surfaceDestroyed(holder: SurfaceHolder) = Unit
        }
        surfaceView.holder.addCallback(callback)
        surfaceRateCallbacks[surfaceView] = callback
    }

    /** 解绑已注册的 SurfaceHolder.Callback，避免退出或销毁后残留监听。 */
    private fun detachSurfaceRateCallbacks() {
        if (surfaceRateCallbacks.isEmpty()) return
        for ((surfaceView, callback) in surfaceRateCallbacks.entries) {
            try {
                surfaceView.holder.removeCallback(callback)
            } catch (_: Exception) {
                // 视图已分离或销毁时忽略异常
            }
        }
        surfaceRateCallbacks.clear()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        appUpdateInstaller?.notifyIntent()
        // 热启动：App 已在后台，用户又点开一个文件
        handleImportIntent(intent)
        handleWidgetIntent(intent)
        handleVideoExportIntent(intent)
    }

    /** 取出视频导出通知点击。用完清掉 extra，避免 Activity 重建时重复跳转。 */
    private fun handleVideoExportIntent(intent: Intent?) {
        val open = intent?.getBooleanExtra(EXTRA_OPEN_VIDEO_EXPORT, false) ?: false
        if (!open) return
        intent?.removeExtra(EXTRA_OPEN_VIDEO_EXPORT)
        if (dartVideoExportReady) {
            videoExportNotificationChannel?.invokeMethod("onOpenVideoExport", null)
        } else {
            pendingOpenVideoExport = true
        }
    }

    /** 取出小组件点击。用完要清掉 extra，否则 Activity 重建时会重放。 */
    private fun handleWidgetIntent(intent: Intent?) {
        val action = intent?.getStringExtra(EXTRA_WIDGET_ACTION) ?: return
        intent.removeExtra(EXTRA_WIDGET_ACTION)
        if (dartWidgetReady) {
            homeWidgetChannel?.invokeMethod("onAction", action)
        } else {
            pendingWidgetAction = action
        }
    }

    /** 核对系统传入的收藏夹文件，再转交给 Dart。 */
    private fun handleImportIntent(intent: Intent?) {
        if (intent?.action != Intent.ACTION_VIEW) return
        val uri = intent.data ?: return

        // 消费掉这个 intent。Activity 因进程被回收后重建时，系统会把 getIntent()
        // 原样重放一遍，不清掉的话同一个文件会被反复弹导入框。
        intent.action = null
        intent.data = null
        intent.removeExtra(Intent.EXTRA_STREAM)

        val displayName = when (uri.scheme) {
            "content" -> queryDisplayName(uri) ?: uri.lastPathSegment
            "file" -> uri.lastPathSegment
            else -> null
        } ?: return
        if (!displayName.endsWith(".cmf", ignoreCase = true)) return

        val localPath = copyToCache(uri, displayName) ?: return

        pendingImportPath = localPath

        // 只有 Dart 已经注册好监听时才实时投递；投递成功就把 pending 清掉，
        // 否则下次引擎重启会把这个旧文件当成「启动时带来的文件」再导一次。
        // Dart 还没就绪时保留 pending，由它的 getInitialImportPath 取走。
        if (dartImportReady) {
            importChannel?.invokeMethod("onFileOpened", localPath)
            pendingImportPath = null
        }
    }

    /**
     * 把 content:// 指向的文件复制进应用缓存目录。
     *
     * 文件管理器通常传来 content:// URI，需要落盘后交给 Dart 的 `File(path)` 读取。
     */
    private fun copyToCache(uri: Uri, displayName: String): String? {
        val maxImportBytes = 50L * 1024L * 1024L
        return try {
            val safeName = displayName.replace(Regex("[\\\\/:*?\"<>|]"), "_")
            val dir = File(cacheDir, "incoming_imports")
            if (!dir.exists()) dir.mkdirs()

            // 每次导入都会落一个新文件（文件名带时间戳），顺手清掉超过一天的旧副本，
            // 否则这个目录只增不减。留一天是为了不误删正在被 Dart 侧读取的文件。
            purgeOldImports(dir)

            // 前缀时间戳，避免同名文件互相覆盖
            val target = File(dir, "${System.currentTimeMillis()}_$safeName")
            contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output ->
                    val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
                    var total = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        total += count
                        if (total > maxImportBytes) {
                            target.delete()
                            return null
                        }
                        output.write(buffer, 0, count)
                    }
                }
            } ?: return null

            target.absolutePath
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }

    private fun purgeOldImports(dir: File) {
        try {
            val cutoff = System.currentTimeMillis() - 24L * 60 * 60 * 1000
            dir.listFiles()?.forEach { file ->
                if (file.isFile && file.lastModified() < cutoff) file.delete()
            }
        } catch (_: Exception) {
            // 清理失败不影响导入本身
        }
    }

    /** 读取 content:// URI 的显示名（含后缀）。 */
    private fun queryDisplayName(uri: Uri): String? {
        var cursor: Cursor? = null
        return try {
            cursor = contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null, null, null
            )
            if (cursor != null && cursor.moveToFirst()) {
                val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (index >= 0) cursor.getString(index) else null
            } else {
                null
            }
        } catch (e: Exception) {
            null
        } finally {
            cursor?.close()
        }
    }

    /** 用相册的大图界面打开图片；打不开就退回相册首页，都不行时返回 false。 */
    private fun viewImage(path: String?, result: MethodChannel.Result) {
        if (path == null) {
            result.success(openGallery())
            return
        }
        val uri = queryImageUri(path)
        if (uri != null) {
            result.success(startImageViewer(uri) || openGallery())
            return
        }
        // 不是通过 MediaStore 保存的图片，扫描一次才有 content uri。
        MediaScannerConnection.scanFile(applicationContext, arrayOf(path), null) { _, scanned ->
            runOnUiThread {
                result.success((scanned != null && startImageViewer(scanned)) || openGallery())
            }
        }
    }

    private fun queryImageUri(path: String): Uri? {
        return try {
            contentResolver.query(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                arrayOf(MediaStore.Images.Media._ID),
                "${MediaStore.Images.Media.DATA}=?",
                arrayOf(path),
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    ContentUris.withAppendedId(
                        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                        cursor.getLong(0),
                    )
                } else {
                    null
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }

    // 新开任务栈启动相册，避免在后台最近任务里仍归属于 ChiffonMai 进程。
    private fun startImageViewer(uri: Uri): Boolean {
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, contentResolver.getType(uri) ?: "image/*")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        return tryStartActivity(intent)
    }

    private fun openGallery(): Boolean {
        return tryStartActivity(
            Intent.makeMainSelectorActivity(Intent.ACTION_MAIN, Intent.CATEGORY_APP_GALLERY)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        ) || tryStartActivity(
            Intent(Intent.ACTION_VIEW, MediaStore.Images.Media.EXTERNAL_CONTENT_URI)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    private fun openExportFolder(path: String?): Boolean {
        if (path.isNullOrBlank()) return false
        return try {
            val folder = File(path).canonicalFile
            if (!folder.isDirectory) return false
            val primary = Environment.getExternalStorageDirectory().canonicalFile
            val (volumeId, volumeRoot) = if (folder.startsWith(primary)) {
                "primary" to primary
            } else {
                val storage = getSystemService(StorageManager::class.java)
                val volume = storage?.getStorageVolume(folder)
                val id = volume?.uuid ?: return false
                id to File("/storage", id).canonicalFile
            }
            if (!folder.startsWith(volumeRoot)) return false
            val relativePath = folder.toRelativeString(volumeRoot)
            // 外部存储提供器不向系统文件管理器暴露应用私有目录。
            val segments = relativePath.lowercase().split('/')
            if (segments.firstOrNull() == "android" &&
                segments.getOrNull(1) in listOf("data", "obb")
            ) return false

            val uri = DocumentsContract.buildDocumentUri(
                "com.android.externalstorage.documents",
                "$volumeId:$relativePath"
            )
            val viewFolder = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, DocumentsContract.Document.MIME_TYPE_DIR)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (tryStartActivity(viewFolder)) return true
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            // 文件管理器未注册目录查看时，使用系统文件浏览界面定位到同一目录。
            tryStartActivity(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, uri)
            })
        } catch (_: IOException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

    private fun tryStartActivity(intent: Intent): Boolean {
        return try {
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private fun isExportSegment(name: String): Boolean =
        name.isNotBlank() && name.trim() == name && name != "." && name != ".." &&
            name.none { it == '/' || it == '\\' || it.isISOControl() || it in ":*?\"<>|" }

    private fun exportMimeType(fileName: String): String =
        when (fileName.substringAfterLast('.', "").lowercase()) {
            "txt", "log" -> "text/plain"
            "json", "cmf" -> "application/json"
            "zip", "adx" -> "application/zip"
            "png" -> "image/png"
            "jpg", "jpeg" -> "image/jpeg"
            else -> "application/octet-stream"
        }

    private fun saveImageToGallery(imageBytes: ByteArray, fileName: String): String? {
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }
        val mimeType = if (exportMimeType(fileName) == "image/jpeg") "image/jpeg" else "image/png"
        return writeMediaStoreFile(collection, imageBytes, fileName, mimeType, Environment.DIRECTORY_PICTURES)
    }

    private fun writeMediaStoreFile(
        collection: Uri,
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        directory: String
    ): String? {
        val resolver = applicationContext.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.MediaColumns.RELATIVE_PATH, directory)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }
        val uri = try {
            resolver.insert(collection, values) ?: return null
        } catch (_: Exception) {
            return null
        }

        try {
            // 直接写入原始字节，关闭输出流后再发布，避免其他应用看到未完成的文件。
            val stream = resolver.openOutputStream(uri) ?: throw IOException("无法打开输出流")
            stream.use { it.write(bytes) }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                check(resolver.update(uri, values, null, null) > 0)
            }
        } catch (_: Exception) {
            runCatching { resolver.delete(uri, null, null) }
            return null
        }
        return getPathFromUri(applicationContext, uri)
    }

    private fun getPathFromUri(context: Context, uri: Uri): String {
        // 文件已发布，部分系统不提供真实路径，仍以内容 URI 表示成功。
        val column = MediaStore.Images.Media.DATA
        val path = try {
            context.contentResolver.query(uri, arrayOf(column), null, null, null)?.use {
                val index = it.getColumnIndex(column)
                if (index >= 0 && it.moveToFirst()) it.getString(index) else null
            }
        } catch (_: Exception) {
            null
        }
        return path?.takeIf { it.isNotBlank() } ?: uri.toString()
    }
}
