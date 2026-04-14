/// Misma convención que [aida-web/src/lib/ocr/extract-servidor.ts] (`tramiteOcrDesdeTipoDocumento`).
String? tramiteOcrDesdeTipoDocumentoAlumno(String tipoDocumento) {
	switch (tipoDocumento) {
		case "acta_nacimiento":
			return "acta_nacimiento";
		case "curp":
			return "curp";
		case "ine_tutor":
			return "ine";
		case "comprobante_domicilio":
			return "comprobante";
		case "certificado_medico":
			return "certificado_medico";
		default:
			return null;
	}
}
