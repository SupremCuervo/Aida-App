/// Claves alineadas con `API-OCR-main/extractors/*.py` (return de `extract()`).
class CampoEditableTipoAlumno {
	const CampoEditableTipoAlumno({required this.clave, required this.etiqueta});

	final String clave;
	final String etiqueta;
}

/// Campos editables bajo la vista previa del alumno: mismas claves que devuelve cada trámite en `/ocr/extract`.
const Map<String, List<CampoEditableTipoAlumno>> camposEditablesPorTipoDocumentoAlumno = {
	"acta_nacimiento": [
		CampoEditableTipoAlumno(clave: "nombre", etiqueta: "Nombre completo (persona registrada)"),
		CampoEditableTipoAlumno(clave: "fecha_nacimiento", etiqueta: "Fecha de nacimiento"),
		CampoEditableTipoAlumno(clave: "folio", etiqueta: "Folio"),
		CampoEditableTipoAlumno(clave: "padre", etiqueta: "Nombre del padre"),
		CampoEditableTipoAlumno(clave: "madre", etiqueta: "Nombre de la madre"),
	],
	"curp": [
		CampoEditableTipoAlumno(clave: "curp", etiqueta: "CURP"),
		CampoEditableTipoAlumno(clave: "nombre", etiqueta: "Nombre"),
		CampoEditableTipoAlumno(clave: "entidad", etiqueta: "Entidad (estado de nacimiento)"),
	],
	"ine_tutor": [
		CampoEditableTipoAlumno(clave: "nombre_tutor", etiqueta: "Nombre (titular INE)"),
		CampoEditableTipoAlumno(clave: "clave_elector", etiqueta: "Clave de elector"),
		CampoEditableTipoAlumno(clave: "codigo_postal", etiqueta: "Código postal"),
		CampoEditableTipoAlumno(clave: "ocr_id", etiqueta: "ID en credencial (o respaldo C.P.)"),
		CampoEditableTipoAlumno(clave: "vigencia", etiqueta: "Vigencia"),
	],
	"comprobante_domicilio": [
		CampoEditableTipoAlumno(clave: "nombre_titular", etiqueta: "Nombre del titular"),
		CampoEditableTipoAlumno(clave: "direccion", etiqueta: "Dirección"),
		CampoEditableTipoAlumno(clave: "fecha_emision", etiqueta: "Fecha de emisión"),
	],
	"certificado_medico": [
		CampoEditableTipoAlumno(clave: "nombre_alumno", etiqueta: "Nombre del alumno"),
		CampoEditableTipoAlumno(clave: "direccion", etiqueta: "Dirección"),
		CampoEditableTipoAlumno(clave: "fecha_expedicion", etiqueta: "Fecha de expedición"),
	],
};
