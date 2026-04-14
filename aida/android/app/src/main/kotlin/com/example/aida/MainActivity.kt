package com.example.aida

import android.app.Activity
import android.content.IntentSender
import android.os.Build
import android.os.Bundle
import com.google.mlkit.common.MlKitException
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private val channelName = "com.example.aida/ml_doc_scan"
	private val requestCodeScan = 0xA10A
	private var pendingResult: MethodChannel.Result? = null

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
			if (call.method == "scanOnePage") {
				val gallery = call.argument<Boolean>("gallery") ?: true
				if (pendingResult != null) {
					result.error("BUSY", "Escaneo en curso", null)
					return@setMethodCallHandler
				}
				pendingResult = result
				startDocScan(gallery)
			} else {
				result.notImplemented()
			}
		}
	}

	private fun startDocScan(galleryAllowed: Boolean) {
		val opts = GmsDocumentScannerOptions.Builder()
			.setGalleryImportAllowed(galleryAllowed)
			.setPageLimit(1)
			.setResultFormats(GmsDocumentScannerOptions.RESULT_FORMAT_JPEG)
			.setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_BASE)
			.build()
		val scanner = GmsDocumentScanning.getClient(opts)
		scanner.getStartScanIntent(this).addOnSuccessListener { intentSender ->
			try {
				startIntentSenderForResult(intentSender, requestCodeScan, null, 0, 0, 0)
			} catch (e: IntentSender.SendIntentException) {
				pendingResult?.error("SCAN", e.message, null)
				pendingResult = null
			}
		}.addOnFailureListener { e ->
			val msg = if (e is MlKitException) e.message else e.message
			pendingResult?.error("SCAN", msg, null)
			pendingResult = null
		}
	}

	@Deprecated("Deprecated in Java")
	override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
		if (requestCode == requestCodeScan) {
			val pr = pendingResult
			pendingResult = null
			when (resultCode) {
				Activity.RESULT_OK -> {
					val scan: GmsDocumentScanningResult? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
						data?.extras?.getParcelable("extra_scanning_result", GmsDocumentScanningResult::class.java)
					} else {
						@Suppress("DEPRECATION")
						data?.extras?.getParcelable("extra_scanning_result")
					}
					val paths = scan?.pages?.map { it.imageUri.toString().removePrefix("file://") } ?: emptyList()
					pr?.success(paths)
				}
				Activity.RESULT_CANCELED -> pr?.success(emptyList<String>())
				else -> pr?.success(emptyList<String>())
			}
			return
		}
		super.onActivityResult(requestCode, resultCode, data)
	}
}
