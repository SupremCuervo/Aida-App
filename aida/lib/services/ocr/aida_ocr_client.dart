import "dart:typed_data";

import "package:dio/dio.dart";

/// Cliente directo al servicio API-OCR (misma forma que el proxy `/api/orientador/ocr/*` de aida-web).
/// Referencia de rutas: `/ocr/prepare` y `/ocr/extract` (multipart).
class AidaOcrClient {
	AidaOcrClient(String base, {Duration? httpTimeout})
		: _root = _sinBarrasFinales(base.trim()),
			_httpTimeout = httpTimeout ?? const Duration(seconds: 180);

	final String _root;
	final Duration _httpTimeout;

	static String _sinBarrasFinales(String u) {
		var s = u.trim();
		while (s.endsWith("/")) {
			s = s.substring(0, s.length - 1);
		}
		return s;
	}

	bool get isConfigured => _root.isNotEmpty;

	Dio get _dio => Dio(
		BaseOptions(
			baseUrl: _root,
			connectTimeout: _httpTimeout,
			receiveTimeout: _httpTimeout,
			sendTimeout: _httpTimeout,
		),
	);

	/// Preservación en color en API-OCR: sin `legacy` ni `fuerza_mejora` (el pipeline “mejorado”
	/// termina siempre en **gris** aunque `binarizar=false`). Solo HSV opcional sobre RGB.
	Future<Uint8List> prepare(Uint8List jpegOriginal) async {
		if (!isConfigured) {
			return jpegOriginal;
		}
		try {
			final form = FormData.fromMap({
				"file": MultipartFile.fromBytes(jpegOriginal, filename: "captura.jpg"),
				"binarizar": "false",
				"aplicar_saturacion_hsv": "true",
			});
			final res = await _dio.post<List<int>>(
				"/ocr/prepare",
				data: form,
				options: Options(responseType: ResponseType.bytes),
			);
			if (res.statusCode == 200 && res.data != null && res.data!.isNotEmpty) {
				return Uint8List.fromList(res.data!);
			}
		} on DioException {
			/* red / timeout / TLS */
		} catch (_) {
			/* respuesta no válida */
		}
		return jpegOriginal;
	}

	/// `/ocr/extract`: trámite, `lang=spa`, fallback OCR.space, preproceso y HSV (API-OCR).
	Future<Map<String, dynamic>?> extract({
		required Uint8List primeraPaginaJpeg,
		required String tramite,
	}) async {
		if (!isConfigured) {
			return null;
		}
		try {
			final form = FormData.fromMap({
				"file": MultipartFile.fromBytes(primeraPaginaJpeg, filename: "pagina1.jpg"),
				"tramite": tramite,
				"lang": "spa",
				"use_ocr_space_fallback": "true",
				"aplicar_preproceso_ocr": "true",
				"aplicar_saturacion_hsv": "true",
			});
			final res = await _dio.post<Map<String, dynamic>>(
				"/ocr/extract",
				data: form,
				options: Options(responseType: ResponseType.json),
			);
			if (res.statusCode != null && res.statusCode! >= 200 && res.statusCode! < 300) {
				return res.data;
			}
		} on DioException {
			rethrow;
		} catch (_) {
			return null;
		}
		return null;
	}
}
