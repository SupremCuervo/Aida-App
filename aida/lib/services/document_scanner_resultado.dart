import "dart:typed_data";

/// Salida de [escanearPaginasConOcrPrepare]: imágenes tras `/ocr/prepare` y metadatos OCR opcionales (alumno).
class EscanerOcrSalida {
	EscanerOcrSalida({
		required this.imagenes,
		this.ocrCampos,
		this.ocrTramite,
		this.ocrError,
	});

	final List<Uint8List> imagenes;
	/// Objeto `fields` del JSON de `/ocr/extract` (cada clave suele ser `{ value, confidence }`).
	final Map<String, dynamic>? ocrCampos;
	final String? ocrTramite;
	final String? ocrError;
}
