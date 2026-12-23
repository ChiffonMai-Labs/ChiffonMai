package com.example.my_first_flutter_app

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest

/**
 * 校验当前运行应用的包名与签名证书 SHA-256 指纹是否与官方正式发布版本一致。
 */
object AppIntegrityVerifier {
    const val EXPECTED_PACKAGE_NAME = "cloud.chiffonmai.app"

    // 官方正式发布证书公钥 SHA-256 指纹（小写十六进制无冒号），支持后续渠道重签追加。
    private val ALLOWED_RELEASE_SHA256 = setOf(
        "044aa15ec4e4579e75676d5c98098d3653a7689289b67e15ef96b6bf7b0f8510"
    )

    @Suppress("DEPRECATION")
    fun verify(context: Context): Map<String, Any?> {
        val isDebuggable = (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        val packageName = context.packageName ?: ""
        val packageValid = packageName == EXPECTED_PACKAGE_NAME
        return try {
            val manager = context.packageManager
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageManager.GET_SIGNING_CERTIFICATES
            } else {
                PackageManager.GET_SIGNATURES
            }
            val info = manager.getPackageInfo(packageName, flags)
            val signers = extractSignerSha256(info)
            val signatureValid =
                signers.isNotEmpty() && signers.all { it in ALLOWED_RELEASE_SHA256 }
            val passed = !isDebuggable && packageValid && signatureValid
            mapOf(
                "supported" to true,
                "platform" to "android",
                "debuggable" to isDebuggable,
                "packageName" to packageName,
                "expectedPackageName" to EXPECTED_PACKAGE_NAME,
                "packageValid" to packageValid,
                "signatureValid" to signatureValid,
                "passed" to passed,
                "signers" to signers.toList(),
            )
        } catch (error: Exception) {
            mapOf(
                "supported" to true,
                "platform" to "android",
                "debuggable" to isDebuggable,
                "packageName" to packageName,
                "expectedPackageName" to EXPECTED_PACKAGE_NAME,
                "packageValid" to packageValid,
                "signatureValid" to false,
                "passed" to false,
                "error" to (error.message ?: "integrity_check_failed"),
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun extractSignerSha256(info: PackageInfo): Set<String> {
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            info.signatures
        }
        return signatures?.map { signature ->
            MessageDigest.getInstance("SHA-256")
                .digest(signature.toByteArray())
                .joinToString("") { byte -> "%02x".format(byte.toInt() and 0xff) }
        }?.toSet() ?: emptySet()
    }
}
