package com.haylen.plugins.qrscanner

import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import com.haylen.plugins.systempermissions.Permission
import com.haylen.plugins.systempermissions.Permissions
import dev.haylen.plugin.HaylenFailure
import dev.haylen.plugin.HaylenPlugin
import dev.haylen.plugin.HaylenPluginContext
import dev.haylen.plugin.HaylenReply
import org.json.JSONObject

// Native part of the QR Scanner plugin on Android, which reads a QR code through the code scanner of Google Play services. The scanner shows its own screen and needs no permission of the app, so the permission `camera` of the plugin needs nothing of the manifest and is always granted.
class QrScannerPlugin : HaylenPlugin() {
    override fun start(context: HaylenPluginContext) {
        Permissions.add(context, Permission("camera", "the camera"))
        context.addHandler("scan") { _, reply -> scan(context, reply) }
    }

    private fun scan(context: HaylenPluginContext, reply: HaylenReply) {
        val activity = context.activity() ?: throw HaylenFailure("The app has no activity yet.", "noWindow", null)
        val options = GmsBarcodeScannerOptions.Builder().setBarcodeFormats(Barcode.FORMAT_QR_CODE).build()

        context.coverApp()
        GmsBarcodeScanning.getClient(activity, options).startScan()
            .addOnSuccessListener { code ->
                context.uncoverApp()
                val text = code.rawValue
                if (text == null) {
                    reply.failure("The QR code contains no text.", "failed", null)
                } else {
                    reply.success(JSONObject().put("text", text))
                }
            }
            .addOnCanceledListener {
                context.uncoverApp()
                reply.failure("The scan was cancelled.", "cancelled", null)
            }
            .addOnFailureListener { error ->
                context.uncoverApp()
                reply.failure("This device cannot scan codes: ${error.message}", "unsupported", null)
            }
    }
}
