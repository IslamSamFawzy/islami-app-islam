package com.thecofounderstudio.islami

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.util.Log
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Foreground service that plays the full adhan when a prayer time fires, even
 * with the app closed. Fajr uses adhan_fajr.mp3; every other prayer uses
 * adhan.mp3. Shows an ongoing notification with a Stop action and stops itself
 * when playback completes.
 *
 * The audio is played by MediaPlayer (full length + a working Stop action), so
 * the notification channels are intentionally SILENT — a channel sound would
 * play a second, uncontrollable adhan on top of the MediaPlayer one.
 *
 * Silent is not the same as quiet, though: the channels are high importance
 * and the notification is not marked silent, so it drops down as a heads-up
 * and shows in full on the lock screen, where Stop works without unlocking.
 *
 * The adhan always wins over the app's own player: it takes the audio focus
 * for as long as it plays (transient, so the Quran or radio pauses and then
 * resumes when the focus comes back), and [isPlaying] lets the app refuse to
 * start anything meanwhile.
 */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var focusRequest: AudioFocusRequest? = null

    // Pre-O focus is keyed by its listener. The adhan keeps playing whatever
    // happens to the focus: nothing else should take it from a prayer call.
    private val focusListener = AudioManager.OnAudioFocusChangeListener { }

    companion object {
        /** True from the moment the adhan starts until it stops. */
        @Volatile
        var isPlaying = false
            private set

        const val ACTION_STOP = "com.thecofounderstudio.islami.ACTION_STOP_ADHAN"
        // v3: v2 was posted silent, so it never peeked. A channel's settings
        // are fixed once created; new ids are how they change.
        private const val CHANNEL_REGULAR = "adhan_regular_v3"
        private const val CHANNEL_FAJR = "adhan_fajr_v3"
        private val OLD_CHANNELS = listOf(
            "adhan_channel",
            "adhan_regular_v2",
            "adhan_fajr_v2",
        )
        private const val NOTIF_ID = 7001
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopEverything()
            return START_NOT_STICKY
        }

        val prayer = intent?.getStringExtra(AdhanScheduler.EXTRA_PRAYER) ?: "الصلاة"
        val isFajr = intent?.getBooleanExtra(AdhanScheduler.EXTRA_IS_FAJR, false) ?: false

        ensureChannels()
        val channelId = if (isFajr) CHANNEL_FAJR else CHANNEL_REGULAR
        startInForeground(channelId, prayer)
        playAdhan(isFajr)
        return START_NOT_STICKY
    }

    private fun startInForeground(channelId: String, prayer: String) {
        val stopIntent = Intent(this, AdhanService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val openApp = PendingIntent.getActivity(
            this,
            3,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        // Not setSilent: that would also stop the heads-up. The channel has
        // no sound and no vibration, so the only thing heard is the adhan.
        val notification = NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.drawable.ic_stat_islami)
            .setColor(ContextCompat.getColor(this, R.color.notification_gold))
            .setContentTitle("الأذان")
            .setContentText("حان وقت صلاة $prayer")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setForegroundServiceBehavior(
                NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE,
            )
            .setContentIntent(openApp)
            .addAction(0, "إيقاف", stopPending)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIF_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(NOTIF_ID, notification)
        }
    }

    private fun playAdhan(isFajr: Boolean) {
        player?.release()
        val resId = if (isFajr) R.raw.adhan_fajr else R.raw.adhan
        Log.i("AdhanService", "playing ${if (isFajr) "fajr" else "regular"} adhan")
        // Alarm attributes must be set before prepare(), so use the create()
        // overload that takes them (MediaPlayer.create() already prepares).
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        isPlaying = true
        requestFocus(attrs)
        player = MediaPlayer.create(
            this,
            resId,
            attrs,
            AudioManager.AUDIO_SESSION_ID_GENERATE,
        )?.apply {
            setOnCompletionListener { stopEverything() }
            setOnErrorListener { _, _, _ ->
                stopEverything()
                true
            }
            start()
        }
        if (player == null) stopEverything()
    }

    /**
     * Transient focus: the app's player (and any other) pauses now and is
     * told it may resume once [abandonFocus] runs.
     */
    private fun requestFocus(attrs: AudioAttributes) {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attrs)
                .setOnAudioFocusChangeListener(focusListener)
                .build()
            focusRequest = request
            am.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            am.requestAudioFocus(
                focusListener,
                AudioManager.STREAM_ALARM,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
            )
        }
    }

    private fun abandonFocus() {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { am.abandonAudioFocusRequest(it) }
            focusRequest = null
        } else {
            @Suppress("DEPRECATION")
            am.abandonAudioFocus(focusListener)
        }
    }

    private fun stopEverything() {
        player?.let {
            if (it.isPlaying) it.stop()
            it.release()
        }
        player = null
        isPlaying = false
        abandonFocus()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        // adhan_channel baked in the default sound; v2 never peeked. Neither
        // can be changed, so both go.
        OLD_CHANNELS.forEach(nm::deleteNotificationChannel)
        for ((id, name) in listOf(
            CHANNEL_REGULAR to "Adhan",
            CHANNEL_FAJR to "Adhan (Fajr)",
        )) {
            val channel = NotificationChannel(
                id,
                name,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Adhan playback notification"
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        player?.release()
        player = null
        isPlaying = false
        abandonFocus()
        super.onDestroy()
    }
}
