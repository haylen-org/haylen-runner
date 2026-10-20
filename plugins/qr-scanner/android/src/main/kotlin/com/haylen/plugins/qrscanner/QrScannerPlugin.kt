package com.haylen.plugins.qrscanner

import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import com.haylen.plugins.permissions.Permission
import com.haylen.plugins.permissions.Permissions
import dev.haylen.HaylenBridge
import dev.haylen.HaylenPlugin
import dev.haylen.HaylenPluginContext
import org.json.JSONObject

class QrScannerPlugin : HaylenPlugin() {
    override fun onLoad(context: HaylenPluginContext) {
        Permissions.register(context, Permission("camera", "the camera"))

        context.register("scan") { _, reply ->
            Permissions.require(context, "camera", reply) { scan(context, reply) }
        }
    }

    private fun scan(context: HaylenPluginContext, reply: HaylenBridge.Reply) {
        val activity = context.activity()
            ?: throw HaylenBridge.Failure("The app has no activity yet.", "noWindow", null)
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
