package com.example.snapframe

import android.app.Activity
import android.content.Intent
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CH = "com.snapframe/screen_recorder"
    private var startRes: MethodChannel.Result? = null

    private fun canOverlay() = Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CH).setMethodCallHandler { call, res ->
            when (call.method) {
                "hasScreenPerm" -> res.success(canOverlay())
                "requestPermission" -> {
                    if (!canOverlay()) startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
                    res.success(canOverlay())
                }
                "startRecording" -> {
                    startRes = res
                    val mgr = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                    startActivityForResult(mgr.createScreenCaptureIntent(), 901)
                }
                "togglePause" -> res.success(ScreenRecordService.instance?.togglePauseState() ?: false)
                "stopRecordingAndCrop" -> {
                    val svc = ScreenRecordService.instance
                    if (svc == null) {
                        res.error("NO_SVC", ScreenRecordService.lastError.ifEmpty { "Dịch vụ quay màn hình đã dừng trước đó." }, null)
                    } else {
                        ScreenRecordService.onDoneCallback = { path, err ->
                            runOnUiThread {
                                if (path.isNotEmpty()) res.success(path)
                                else res.error("REC_ERR", err.ifEmpty { "Không tạo được file video." }, null)
                            }
                        }
                        svc.finishRecording(cancel = false)
                    }
                }
                "cancelRecording" -> {
                    ScreenRecordService.instance?.finishRecording(cancel = true)
                    res.success(true)
                }
                else -> res.notImplemented()
            }
        }
    }

    override fun onActivityResult(req: Int, res: Int, data: Intent?) {
        super.onActivityResult(req, res, data)
        if (req == 901) {
            android.util.Log.e("SNAPFRAME_REC", "onActivityResult res=$res hasData=${data != null}")
            if (res == Activity.RESULT_OK && data != null) {
                ScreenRecordService.pendingCode = res
                ScreenRecordService.pendingData = data
                val i = Intent(this, ScreenRecordService::class.java)
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                startRes?.success(true)
            } else startRes?.error("DENIED", "Người dùng từ chối quay màn hình.", null)
            startRes = null
        }
    }
}
