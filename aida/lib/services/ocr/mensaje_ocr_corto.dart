/// Texto breve para UI y metadatos (evita párrafos largos del API-OCR).
String mensajeOcrCortoParaUsuario(String? raw) {
	if (raw == null) {
		return "";
	}
	final s = raw.trim();
	if (s.isEmpty) {
		return "";
	}
	final low = s.toLowerCase();
	if (low.contains("tesseract") &&
			(low.contains("no devolv") || low.contains("no detect") || low.contains("vacío") || low.contains("vacio"))) {
		return "Sin texto reconocible en la imagen.";
	}
	if (low.contains("timeout") && low.contains("tesseract")) {
		return "Tiempo agotado al leer la imagen.";
	}
	if (s.length <= 120) {
		return s;
	}
	return "${s.substring(0, 117)}…";
}
