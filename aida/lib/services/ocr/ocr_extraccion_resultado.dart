import "mensaje_ocr_corto.dart";

/// Interpretación de `/ocr/extract` alineada con
/// [UploadExpedienteScreen._ejecutarExtract] (orientador en la app).
class OcrExtraccionInterpretado {
	OcrExtraccionInterpretado({
		required this.camposFields,
		this.mensajeUsuario,
	});

	/// `null` = no hay mapa de campos usable (error fuerte).
	/// `{}` o con datos = mismo criterio que el orientador.
	final Map<String, dynamic>? camposFields;

	/// Texto naranja / aviso; el usuario puede seguir y subir igual.
	final String? mensajeUsuario;
}

/// Replica la rama de éxito/error de la respuesta JSON tras [AidaOcrClient.extract]
/// en la pantalla de subida del orientador.
OcrExtraccionInterpretado interpretarRespuestaExtractComoOrientador(Map<String, dynamic>? data) {
	if (data == null) {
		return OcrExtraccionInterpretado(
			camposFields: null,
			mensajeUsuario: "Sin respuesta del OCR. Puedes subir igual.",
		);
	}

	final rawFields = data["fields"];
	final hayMapaCampos = rawFields is Map;
	final explicitoFallo = data["success"] == false || data["success"] == 0;
	final exitoDeclarado = data["success"] == true || data["success"] == 1;

	if (!hayMapaCampos) {
		if (explicitoFallo || !exitoDeclarado) {
			final hint = mensajeOcrCortoParaUsuario("${data["error"] ?? data["message"] ?? ""}".trim());
			return OcrExtraccionInterpretado(
				camposFields: null,
				mensajeUsuario: hint.isNotEmpty
					? "$hint Puedes completar a mano y subir."
					: "Sin datos del OCR. Puedes completar a mano y subir.",
			);
		}
		return OcrExtraccionInterpretado(camposFields: <String, dynamic>{}, mensajeUsuario: null);
	}

	final fm = Map<String, dynamic>.from(Map<dynamic, dynamic>.from(rawFields));

	if (explicitoFallo && fm.isEmpty) {
		final hint = mensajeOcrCortoParaUsuario("${data["error"] ?? data["message"] ?? ""}".trim());
		return OcrExtraccionInterpretado(
			camposFields: fm,
			mensajeUsuario: hint.isNotEmpty
				? "$hint Puedes editar y subir."
				: "OCR sin datos. Puedes completar a mano y subir.",
		);
	}

	return OcrExtraccionInterpretado(camposFields: fm, mensajeUsuario: null);
}
