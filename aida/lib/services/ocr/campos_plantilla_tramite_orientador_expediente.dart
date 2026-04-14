import "campos_editables_por_tipo_documento_alumno.dart";

/// Misma plantilla que aida-web `campos-editables-por-tramite-ocr.ts` (valores del desplegable OCR del orientador).
List<CampoEditableTipoAlumno>? plantillaCamposTramiteOcrExpediente(String tramite) {
	switch (tramite) {
		case "curp":
			return camposEditablesPorTipoDocumentoAlumno["curp"];
		case "ine":
			return camposEditablesPorTipoDocumentoAlumno["ine_tutor"];
		case "acta_nacimiento":
			return camposEditablesPorTipoDocumentoAlumno["acta_nacimiento"];
		case "comprobante":
			return camposEditablesPorTipoDocumentoAlumno["comprobante_domicilio"];
		case "certificado_medico":
			return camposEditablesPorTipoDocumentoAlumno["certificado_medico"];
		default:
			return null;
	}
}
