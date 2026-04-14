import "package:flutter/foundation.dart";
import "package:flutter/services.dart";

/// Android: ML Kit Document Scanner en modo base (sin filtros “full”) y 1 página por llamada.
/// Ver [MainActivity] nativo (`com.example.aida/ml_doc_scan`).
class AidaAndroidMlDocScan {
	static const MethodChannel _ch = MethodChannel("com.example.aida/ml_doc_scan");

	static Future<List<String>?> scanOnePage({required bool galleryAllowed}) async {
		if (kIsWeb) {
			return null;
		}
		final dynamic r = await _ch.invokeMethod<dynamic>("scanOnePage", {"gallery": galleryAllowed});
		if (r == null) {
			return null;
		}
		if (r is List) {
			return r.map((e) => "$e").toList();
		}
		return null;
	}
}
