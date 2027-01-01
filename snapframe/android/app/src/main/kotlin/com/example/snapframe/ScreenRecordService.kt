package com.example.snapframe

import android.app.*
import android.content.*
import android.content.pm.ServiceInfo
import android.hardware.display.*
import android.media.MediaRecorder
import android.media.projection.*
import android.os.*
import androidx.core.app.NotificationCompat
import java.io.File

class ScreenRecordService : Service() {
    companion object {
        var instance: ScreenRecordService? = null
        var lastError: String = ""
        var onDoneCallback: ((String, String) -> Unit)? = null
        var pendingCode: Int = Activity.RESULT_CANCELED
        var pendingData: Intent? = null
    }

    private var projection: MediaProjection? = null
    private var recorder: MediaRecorder? = null
    private var virtualDisplay: VirtualDisplay? = null
    private var videoPath = ""
    private var isPaused = false
    private var isFinished = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        instance = this
        android.util.Log.e("SNAPFRAME_REC", "onStartCommand pendingCode=$pendingCode hasData=${pendingData != null} recorder=${recorder != null}")
        lastError = ""
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                val ch = NotificationChannel("snapframe_rec", "Snapframe Recording", NotificationManager.IMPORTANCE_LOW)
                getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
            }
            val notif = NotificationCompat.Builder(this, "snapframe_rec")
                .setContentTitle("Snapframe đang quay màn hình")
                .setSmallIcon(android.R.drawable.ic_media_play).build()
            if (Build.VERSION.SDK_INT >= 29) startForeground(101, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
            else startForeground(101, notif)
            if (recorder != null) return START_NOT_STICKY
            val code = pendingCode
            val data = pendingData
            pendingCode = Activity.RESULT_CANCELED
            pendingData = null
            if (code == Activity.RESULT_OK && data != null) startCapture(code, data)
            else if (lastError.isEmpty()) lastError = "Thiếu dữ liệu MediaProjection (code=$code, hasData=${data != null})"
        } catch (e: Exception) {
            lastError = "onStartCommand: ${e.javaClass.simpleName}: ${e.message}"
        }
        return START_NOT_STICKY
    }

    private fun startCapture(code: Int, data: Intent) {
        try {
            val m = resources.displayMetrics
            val maxSide = maxOf(m.widthPixels, m.heightPixels).toFloat()
            val scale = if (maxSide > 1280f) 1280f / maxSide else 1f
            val w = maxOf(((m.widthPixels * scale).toInt() / 16) * 16, 16)
            val h = maxOf(((m.heightPixels * scale).toInt() / 16) * 16, 16)
            videoPath = File(cacheDir, "rec_raw_${System.currentTimeMillis()}.mp4").absolutePath
            recorder = (if (Build.VERSION.SDK_INT >= 31) MediaRecorder(this) else @Suppress("DEPRECATION") MediaRecorder()).apply {
                setVideoSource(MediaRecorder.VideoSource.SURFACE)
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setVideoEncoder(MediaRecorder.VideoEncoder.H264)
                setVideoSize(w, h)
                setVideoEncodingBitRate(4000000)
                setVideoFrameRate(30)
                setOutputFile(videoPath)
                prepare()
                start()
            }
            projection = (getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager).getMediaProjection(code, data)?.apply {
                registerCallback(object : MediaProjection.Callback() {
                    override fun onStop() {}
                }, Handler(Looper.getMainLooper()))
            }
            virtualDisplay = projection?.createVirtualDisplay("Snap", w, h, m.densityDpi, DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, recorder?.surface, null, null)
        } catch (e: Exception) {
            lastError = "startCapture: ${e.javaClass.simpleName}: ${e.message}"; android.util.Log.e("SNAPFRAME_REC", lastError, e)
        }
    }

    fun togglePauseState(): Boolean {
        if (Build.VERSION.SDK_INT >= 24) {
            isPaused = !isPaused
            runCatching { if (isPaused) recorder?.pause() else recorder?.resume() }
        }
        return isPaused
    }

    fun finishRecording(cancel: Boolean) {
        if (isFinished) return
        isFinished = true
        instance = null
        if (isPaused && Build.VERSION.SDK_INT >= 24) runCatching { recorder?.resume() }
        runCatching { recorder?.stop() }.onFailure { if (lastError.isEmpty()) lastError = "stop: ${it.javaClass.simpleName}: ${it.message}" }
        runCatching { recorder?.release() }; recorder = null
        runCatching { virtualDisplay?.release() }; virtualDisplay = null
        runCatching { projection?.stop() }; projection = null
        val f = if (videoPath.isNotEmpty()) File(videoPath) else null
        val out = if (!cancel && f != null && f.exists() && f.length() > 1024) videoPath else ""
        if (out.isEmpty() && lastError.isEmpty()) lastError = "path='$videoPath', exists=${f?.exists()}, len=${f?.length() ?: 0}"
        if (out.isEmpty() && f != null && f.exists()) runCatching { f.delete() }
        if (!cancel) onDoneCallback?.invoke(out, lastError)
        onDoneCallback = null
        stopSelf()
    }

    override fun onDestroy() { finishRecording(cancel = true); super.onDestroy() }
}
