package com.markosyan.zxscanner

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.wifi.WifiConfiguration
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSuggestion
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.MediaStore
import android.provider.Settings
import android.telephony.euicc.EuiccManager
import android.view.WindowManager
import com.markosyan.zxscanner.widgets.WidgetStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.FileOutputStream
import java.util.concurrent.Executors

/**
 * The system's own screens for what the app does with a code, over the
 * channel `zxscanner/system`: the new-contact and new-event screens, joining
 * Wi‑Fi, the eSIM settings, the print dialog, the photo library, the
 * window's brightness, and the phone's biometric sensors; the files
 * shared to the app ([SharedFiles]); and what the home-screen widgets show
 * ([WidgetStore]). Answers are "done", "cancelled" or
 * "failed" (Wi‑Fi: "joined", "saved", "cancelled", "failed").
 */
class SystemChannel(
  private val activity: Activity,
  messenger: BinaryMessenger,
  private val shared: SharedFiles? = null,
) {
  private val channel = MethodChannel(messenger, "zxscanner/system")
  private val main = Handler(Looper.getMainLooper())
  private val background = Executors.newSingleThreadExecutor()

  /** The answer for the system's Wi‑Fi dialog, while it is open. */
  private var pendingWifi: MethodChannel.Result? = null

  init {
    channel.setMethodCallHandler { call, result -> handle(call, result) }
  }

  private fun handle(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "abilities" -> result.success(mapOf("wifi" to canJoinWifi(), "esim" to canAddEsim()))
      "biometricKinds" -> result.success(biometricKinds())
      "joinWifi" -> joinWifi(call, result)
      "addContact" -> result.success(start(contactIntent(call)))
      "addEvent" -> result.success(start(eventIntent(call)))
      "addEsim" -> result.success(openEsimSettings())
      "brightness" -> {
        setBrightness(call.argument<Boolean>("raise") == true)
        result.success(null)
      }
      "saveToPhotos" -> saveToPhotos(
        call.argument<ByteArray>("bytes") ?: ByteArray(0),
        call.argument<String>("name") ?: "code.png",
        result,
      )
      "printPdf" -> result.success(
        printPdf(call.argument<ByteArray>("bytes") ?: ByteArray(0), call.argument<String>("name") ?: "code.pdf"),
      )
      "loadSounds" -> {
        @Suppress("UNCHECKED_CAST")
        val wavs = call.argument<Map<String, ByteArray>>("sounds") ?: emptyMap()
        ScanSounds.load(wavs, call.argument<Int>("rate") ?: 44100, call.argument<Int>("header") ?: 44)
        result.success(null)
      }
      "playSound" -> {
        ScanSounds.play(call.argument<String>("name") ?: "")
        result.success(null)
      }
      "takeShared" -> if (shared != null) shared.take(result) else result.success(emptyList<Any>())
      "updateWidgets" -> WidgetStore.save(activity, call.arguments) { result.success(null) }
      "hideInSwitcher" -> {
        hideInSwitcher(call.argument<Boolean>("hide") == true)
        result.success(null)
      }
      else -> result.notImplemented()
    }
  }

  /**
   * Keeps the app's screen out of Recents while History is locked. Android
   * 13 can leave out only the picture; older versions could do it only by
   * forbidding screenshots too, which would stop people keeping their codes,
   * so they show the picture.
   */
  private fun hideInSwitcher(hide: Boolean) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      activity.setRecentsScreenshotEnabled(!hide)
    }
  }

  fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (requestCode != WIFI_REQUEST) return
    val result = pendingWifi ?: return
    pendingWifi = null
    if (resultCode != Activity.RESULT_OK) {
      result.success("cancelled")
      return
    }
    // One code per network asked: added, or there already.
    val codes = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      data?.getIntegerArrayListExtra(Settings.EXTRA_WIFI_NETWORK_RESULT_LIST)
    } else {
      null
    }
    val added = codes.isNullOrEmpty() || codes.all {
      it == Settings.ADD_WIFI_RESULT_SUCCESS || it == Settings.ADD_WIFI_RESULT_ALREADY_EXISTS
    }
    result.success(if (added) "joined" else "failed")
  }

  private fun start(intent: Intent): String = try {
    activity.startActivity(intent)
    "done"
  } catch (e: ActivityNotFoundException) {
    "failed"
  }

  // ---------------------------------------------------------------------------
  // Contacts and events.

  /** The new-contact screen of Contacts, filled in; nothing is saved until the user does. */
  private fun contactIntent(call: MethodCall): Intent {
    val rows = ArrayList<ContentValues>()
    fun row(mime: String, vararg values: Pair<String, Any>) {
      rows.add(
        ContentValues().apply {
          put(ContactsContract.Data.MIMETYPE, mime)
          for ((key, value) in values) {
            when (value) {
              is Int -> put(key, value)
              else -> put(key, value.toString())
            }
          }
        },
      )
    }
    for (phone in call.argument<List<String>>("phones").orEmpty()) {
      row(
        ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE,
        ContactsContract.CommonDataKinds.Phone.NUMBER to phone,
        ContactsContract.CommonDataKinds.Phone.TYPE to ContactsContract.CommonDataKinds.Phone.TYPE_MOBILE,
      )
    }
    for (email in call.argument<List<String>>("emails").orEmpty()) {
      row(
        ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE,
        ContactsContract.CommonDataKinds.Email.ADDRESS to email,
        ContactsContract.CommonDataKinds.Email.TYPE to ContactsContract.CommonDataKinds.Email.TYPE_OTHER,
      )
    }
    for (url in call.argument<List<String>>("urls").orEmpty()) {
      row(
        ContactsContract.CommonDataKinds.Website.CONTENT_ITEM_TYPE,
        ContactsContract.CommonDataKinds.Website.URL to url,
        ContactsContract.CommonDataKinds.Website.TYPE to ContactsContract.CommonDataKinds.Website.TYPE_OTHER,
      )
    }
    for (address in call.argument<List<String>>("addresses").orEmpty()) {
      row(
        ContactsContract.CommonDataKinds.StructuredPostal.CONTENT_ITEM_TYPE,
        ContactsContract.CommonDataKinds.StructuredPostal.FORMATTED_ADDRESS to address,
        ContactsContract.CommonDataKinds.StructuredPostal.TYPE to
          ContactsContract.CommonDataKinds.StructuredPostal.TYPE_OTHER,
      )
    }
    call.argument<String>("birthday")?.let {
      row(
        ContactsContract.CommonDataKinds.Event.CONTENT_ITEM_TYPE,
        ContactsContract.CommonDataKinds.Event.START_DATE to it,
        ContactsContract.CommonDataKinds.Event.TYPE to ContactsContract.CommonDataKinds.Event.TYPE_BIRTHDAY,
      )
    }
    return Intent(ContactsContract.Intents.Insert.ACTION).apply {
      type = ContactsContract.RawContacts.CONTENT_TYPE
      call.argument<String>("name")?.let { putExtra(ContactsContract.Intents.Insert.NAME, it) }
      call.argument<String>("organization")?.let { putExtra(ContactsContract.Intents.Insert.COMPANY, it) }
      call.argument<String>("title")?.let { putExtra(ContactsContract.Intents.Insert.JOB_TITLE, it) }
      call.argument<String>("note")?.let { putExtra(ContactsContract.Intents.Insert.NOTES, it) }
      putParcelableArrayListExtra(ContactsContract.Intents.Insert.DATA, rows)
      // Back to the app after saving, not into Contacts.
      putExtra("finishActivityOnSaveCompleted", true)
    }
  }

  /** The new-event screen of the calendar, filled in. */
  private fun eventIntent(call: MethodCall): Intent =
    Intent(Intent.ACTION_INSERT).setData(CalendarContract.Events.CONTENT_URI).apply {
      putExtra(CalendarContract.Events.TITLE, call.argument<String>("title") ?: "")
      call.argument<Number>("start")?.let { putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, it.toLong()) }
      call.argument<Number>("end")?.let { putExtra(CalendarContract.EXTRA_EVENT_END_TIME, it.toLong()) }
      putExtra(CalendarContract.EXTRA_EVENT_ALL_DAY, call.argument<Boolean>("allDay") == true)
      call.argument<String>("location")?.let { putExtra(CalendarContract.Events.EVENT_LOCATION, it) }
      call.argument<String>("notes")?.let { putExtra(CalendarContract.Events.DESCRIPTION, it) }
    }

  // ---------------------------------------------------------------------------
  // Wi‑Fi.

  private fun wifiManager(): WifiManager? =
    activity.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager

  /**
   * The phone's biometric sensors, to name the History lock's button:
   * Android does not say which kind unlocks.
   */
  private fun biometricKinds(): Map<String, Boolean> {
    val pm = activity.packageManager
    return mapOf(
      "fingerprint" to pm.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT),
      "face" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
        pm.hasSystemFeature(PackageManager.FEATURE_FACE)),
    )
  }

  private fun canJoinWifi(): Boolean =
    wifiManager() != null && activity.packageManager.hasSystemFeature(PackageManager.FEATURE_WIFI)

  /**
   * Android 11 and later: the system's "Save this network?" dialog, which
   * joins it. Android 10: a suggestion the user allows in a notification.
   * Older: the network is added and joined at once.
   */
  private fun joinWifi(call: MethodCall, result: MethodChannel.Result) {
    val ssid = call.argument<String>("ssid") ?: ""
    val password = call.argument<String>("password") ?: ""
    val security = call.argument<String>("security") ?: "wpa"
    val hidden = call.argument<Boolean>("hidden") == true
    val manager = wifiManager()
    if (ssid.isEmpty() || manager == null) {
      result.success("failed")
      return
    }
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      // Suggestions take no WEP networks.
      val suggestion = suggestion(ssid, password, security, hidden)
      if (suggestion == null) {
        result.success("failed")
        return
      }
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        pendingWifi?.success("cancelled")
        pendingWifi = result
        try {
          activity.startActivityForResult(
            Intent(Settings.ACTION_WIFI_ADD_NETWORKS)
              .putParcelableArrayListExtra(Settings.EXTRA_WIFI_NETWORK_LIST, arrayListOf(suggestion)),
            WIFI_REQUEST,
          )
        } catch (e: ActivityNotFoundException) {
          pendingWifi = null
          result.success("failed")
        }
        return
      }
      val status = manager.addNetworkSuggestions(listOf(suggestion))
      result.success(
        if (status == WifiManager.STATUS_NETWORK_SUGGESTIONS_SUCCESS ||
          status == WifiManager.STATUS_NETWORK_SUGGESTIONS_ERROR_ADD_DUPLICATE
        ) "saved" else "failed",
      )
      return
    }
    result.success(if (addNetworkLegacy(manager, ssid, password, security, hidden)) "joined" else "failed")
  }

  private fun suggestion(ssid: String, password: String, security: String, hidden: Boolean): WifiNetworkSuggestion? {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
    val builder = WifiNetworkSuggestion.Builder().setSsid(ssid).setIsHiddenSsid(hidden)
    when (security) {
      "none" -> {}
      "wep" -> return null
      "wpa3" -> builder.setWpa3Passphrase(password)
      else -> builder.setWpa2Passphrase(password)
    }
    return builder.build()
  }

  @Suppress("DEPRECATION")
  private fun addNetworkLegacy(
    manager: WifiManager,
    ssid: String,
    password: String,
    security: String,
    hidden: Boolean,
  ): Boolean {
    val config = WifiConfiguration().apply {
      SSID = "\"" + ssid + "\""
      hiddenSSID = hidden
      when (security) {
        "none" -> allowedKeyManagement.set(WifiConfiguration.KeyMgmt.NONE)
        "wep" -> {
          allowedKeyManagement.set(WifiConfiguration.KeyMgmt.NONE)
          allowedAuthAlgorithms.set(WifiConfiguration.AuthAlgorithm.OPEN)
          allowedAuthAlgorithms.set(WifiConfiguration.AuthAlgorithm.SHARED)
          val hex = password.matches(Regex("^[0-9A-Fa-f]{10}$|^[0-9A-Fa-f]{26}$"))
          wepKeys[0] = if (hex) password else "\"" + password + "\""
          wepTxKeyIndex = 0
        }
        else -> preSharedKey = "\"" + password + "\""
      }
    }
    val id = manager.addNetwork(config)
    if (id == -1) return false
    manager.disconnect()
    val enabled = manager.enableNetwork(id, true)
    manager.reconnect()
    return enabled
  }

  // ---------------------------------------------------------------------------
  // eSIM.

  private fun euicc(): EuiccManager? =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
      activity.getSystemService(Context.EUICC_SERVICE) as? EuiccManager
    } else {
      null
    }

  private fun canAddEsim(): Boolean =
    Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && euicc()?.isEnabled == true

  /** The eSIM settings, where the user adds one with the copied code. */
  private fun openEsimSettings(): String {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return "failed"
    return start(Intent(EuiccManager.ACTION_MANAGE_EMBEDDED_SUBSCRIPTIONS))
  }

  // ---------------------------------------------------------------------------
  // Brightness, photos, printing.

  /** Full brightness for this window only; the system's own comes back after. */
  private fun setBrightness(raise: Boolean) {
    val window = activity.window
    window.attributes = window.attributes.apply {
      screenBrightness =
        if (raise) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
        else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
    }
  }

  /**
   * Pictures/ZXScanner in the photo library, with no permission (Android 10
   * and later). Older systems answer "unsupported": the share sheet saves it.
   */
  private fun saveToPhotos(png: ByteArray, name: String, result: MethodChannel.Result) {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
      result.success("unsupported")
      return
    }
    val resolver = activity.contentResolver
    background.execute {
      val answer = try {
        val values = ContentValues().apply {
          put(MediaStore.Images.Media.DISPLAY_NAME, name)
          put(MediaStore.Images.Media.MIME_TYPE, "image/png")
          put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/ZXScanner")
          put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values)
        if (uri == null) {
          "failed"
        } else {
          resolver.openOutputStream(uri)?.use { it.write(png) }
          values.clear()
          values.put(MediaStore.Images.Media.IS_PENDING, 0)
          resolver.update(uri, values, null, null)
          "done"
        }
      } catch (e: Exception) {
        "failed"
      }
      main.post { result.success(answer) }
    }
  }

  /** The system's print dialog for a PDF. */
  private fun printPdf(pdf: ByteArray, name: String): String {
    val manager = activity.getSystemService(Context.PRINT_SERVICE) as? PrintManager ?: return "failed"
    manager.print(
      name,
      object : PrintDocumentAdapter() {
        override fun onLayout(
          oldAttributes: PrintAttributes?,
          newAttributes: PrintAttributes,
          cancellationSignal: CancellationSignal,
          callback: LayoutResultCallback,
          extras: Bundle?,
        ) {
          if (cancellationSignal.isCanceled) {
            callback.onLayoutCancelled()
            return
          }
          callback.onLayoutFinished(
            PrintDocumentInfo.Builder(name).setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build(),
            oldAttributes != newAttributes,
          )
        }

        override fun onWrite(
          pages: Array<out PageRange>,
          destination: ParcelFileDescriptor,
          cancellationSignal: CancellationSignal,
          callback: WriteResultCallback,
        ) {
          try {
            FileOutputStream(destination.fileDescriptor).use { it.write(pdf) }
            callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
          } catch (e: Exception) {
            callback.onWriteFailed(e.message)
          }
        }
      },
      null,
    )
    return "done"
  }

  private companion object {
    const val WIFI_REQUEST = 0x5A57
  }
}
