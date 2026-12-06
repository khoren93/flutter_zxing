package com.markosyan.zx_camera

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import java.io.File
import kotlinx.coroutines.CompletableDeferred

/** Whether the app may use the camera. On the main thread. */
internal class Permission(private val context: Context) :
    PluginRegistry.RequestPermissionsResultListener {
    private var binding: ActivityPluginBinding? = null
    private var question: CompletableDeferred<PermissionMessage>? = null

    /**
     * Is there when the user has said no: Android tells that only until the second no, and after
     * that it looks as if the user had never been asked. Not a part of backups, which go to other
     * devices.
     */
    private val refusal = File(context.noBackupFilesDir, "zx_camera_refused")

    /** Whether the user had said no before the question that has no answer yet. */
    private var hadRefused = false

    fun attach(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    fun detach() {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
    }

    /** Nobody is there to answer any more. */
    fun cancel() {
        question?.complete(PermissionMessage.DENIED)
        question = null
    }

    val isGranted: Boolean
        get() = ContextCompat.checkSelfPermission(context, PERMISSION) ==
            PackageManager.PERMISSION_GRANTED

    /** Android tells whether it would ask again only after it was asked to. */
    fun check(): PermissionMessage =
        if (isGranted) PermissionMessage.GRANTED else PermissionMessage.DENIED

    suspend fun request(): PermissionMessage {
        if (isGranted) return PermissionMessage.GRANTED
        question?.let { return it.await() }
        val activity = binding?.activity
            ?: throw CameraError(ErrorMessage.FAILED, "There is no activity to ask the user.")
        val asked = CompletableDeferred<PermissionMessage>()
        question = asked
        hadRefused = refusal.exists() ||
            ActivityCompat.shouldShowRequestPermissionRationale(activity, PERMISSION)
        ActivityCompat.requestPermissions(activity, arrayOf(PERMISSION), REQUEST)
        return asked.await()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST) return false
        val activity = binding?.activity
        val answer = when {
            isGranted -> {
                refusal.delete()
                PermissionMessage.GRANTED
            }
            // The question went away without an answer.
            grantResults.isEmpty() || activity == null -> PermissionMessage.DENIED
            // No, and Android would ask again.
            ActivityCompat.shouldShowRequestPermissionRationale(activity, PERMISSION) -> {
                runCatching { refusal.createNewFile() }
                PermissionMessage.DENIED
            }
            // It would not: after a no before this one, or without having asked now.
            hadRefused -> PermissionMessage.BLOCKED
            // The user closed the first question without an answer, which is not a no.
            else -> PermissionMessage.DENIED
        }
        question?.complete(answer)
        question = null
        return true
    }

    fun openSettings() {
        val page = Uri.fromParts("package", context.packageName, null)
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, page)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        (binding?.activity ?: context).startActivity(intent)
    }

    private companion object {
        const val PERMISSION = Manifest.permission.CAMERA
        const val REQUEST = 29317
    }
}
