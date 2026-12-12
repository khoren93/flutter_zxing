package com.markosyan.zxscanner

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack

/**
 * The scan sounds the Dart side made (lib/platform/scan_sound_player.dart),
 * each kept in a static [AudioTrack] that already holds its samples, so a
 * sound starts the moment a code is read. They play as sonification: at the
 * volume of the system's sounds, silent when the phone is. Kept by the
 * process, so a new activity plays the sounds the Dart side gave before.
 */
object ScanSounds {
  private val tracks = HashMap<String, AudioTrack>()

  /** Takes the WAV files of [sounds], 16-bit mono at [rate], whose samples start after [header] bytes. */
  fun load(sounds: Map<String, ByteArray>, rate: Int, header: Int) {
    release()
    for ((name, wav) in sounds) {
      val size = (wav.size - header) and 1.inv()
      if (size <= 0) continue
      try {
        val track = AudioTrack.Builder()
          .setAudioAttributes(
            AudioAttributes.Builder()
              .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
              .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
              .build(),
          )
          .setAudioFormat(
            AudioFormat.Builder()
              .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
              .setSampleRate(rate)
              .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
              .build(),
          )
          .setTransferMode(AudioTrack.MODE_STATIC)
          .setBufferSizeInBytes(size)
          .build()
        track.write(wav, header, size)
        tracks[name] = track
      } catch (e: Exception) {
        // This one stays silent; the others still play.
      }
    }
  }

  /** Plays [name] from its start, cutting it off if it is still playing. */
  fun play(name: String) {
    val track = tracks[name] ?: return
    try {
      if (track.playState != AudioTrack.PLAYSTATE_STOPPED) track.stop()
      track.reloadStaticData()
      track.play()
    } catch (e: IllegalStateException) {
      // Released or never ready: silence.
    }
  }

  private fun release() {
    tracks.values.forEach { it.release() }
    tracks.clear()
  }
}
