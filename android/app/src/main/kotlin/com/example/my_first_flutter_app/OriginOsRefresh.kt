package com.example.my_first_flutter_app

import android.os.Build
import android.os.PowerManager
import android.view.Choreographer
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/** 只在谱面页按需识别系统。Android API 等级和 vivo.os.version 都不是 OriginOS 的主版本。 */
internal object OriginOsRefresh {
    @Volatile private var cached: Boolean? = null
    val supported: Boolean get() = cached == true

    private fun readVersion(): Boolean =
        runCatching {
            val process = ProcessBuilder("/system/bin/getprop", "ro.vivo.os.build.display.id").start()
            try {
                if (!process.waitFor(1, TimeUnit.SECONDS)) return@runCatching false
                val value = process.inputStream.bufferedReader().use { it.readLine() }.orEmpty()
                Regex("""^OriginOS\s*7(?:\D|$)""", RegexOption.IGNORE_CASE).containsMatchIn(value.trim())
            } finally {
                process.destroy()
            }
        }.getOrDefault(false)

    fun check(callback: (Boolean) -> Unit) {
        cached?.let { callback(it); return }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            listOf(Build.BRAND, Build.MANUFACTURER).none {
                it.equals("vivo", true) || it.equals("iQOO", true)
            }
        ) {
            callback(false)
            return
        }
        thread(name = "OriginOsVersion") {
            cached = readVersion()
            callback(supported)
        }
    }

    fun limited(power: PowerManager): Boolean =
        power.isPowerSaveMode || (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            power.currentThermalStatus >= PowerManager.THERMAL_STATUS_SEVERE)
}

/** 在播放期间观察应用收到的帧信号，避免将单次耗时较长的渲染误判为系统锁帧。 */
internal class PlaybackCadenceProbe(private val onCapped: () -> Unit) : Choreographer.FrameCallback {
    private var running = false
    private var lastNs = 0L
    private var intervals = 0
    private var near60 = 0

    fun start() {
        if (running) return
        running = true
        Choreographer.getInstance().postFrameCallback(this)
    }

    fun stop() {
        if (!running) return
        running = false
        Choreographer.getInstance().removeFrameCallback(this)
        lastNs = 0L
        intervals = 0
        near60 = 0
    }

    override fun doFrame(frameTimeNanos: Long) {
        if (!running) return
        val delta = frameTimeNanos - lastNs
        lastNs = frameTimeNanos
        if (delta in 15_500_000L..17_800_000L) near60++
        // 约 0.8 秒稳定在 60Hz 才触发。持续正常高刷或偶发卡顿不启用原生动画。
        if (++intervals == 48) {
            if (near60 >= 44) {
                stop()
                onCapped()
                return
            }
            intervals = 0
            near60 = 0
        }
        Choreographer.getInstance().postFrameCallback(this)
    }
}
