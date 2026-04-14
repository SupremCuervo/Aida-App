import "dart:io";

import "package:dio/dio.dart";
import "package:http/http.dart" as http;

import "aida_edge_invoke.dart" show AidaEdgeHttpException;
import "../services/alumno_api.dart" show AlumnoApiException;

const String mensajeSinConexionInternet = "No hay conexión a internet";

/// Si [texto] parece fallo de red, devuelve [mensajeSinConexionInternet]; si no, [texto].
String mensajeErrorRedAmigableTexto(String texto) {
	final t = texto.trim();
	if (t.isEmpty) {
		return texto;
	}
	if (_textoIndicaSinRed(t.toLowerCase())) {
		return mensajeSinConexionInternet;
	}
	return texto;
}

/// Evita mostrar textos crudos del sistema (p. ej. "Failed host lookup", "Software caused connection abort").
String mensajeErrorRedAmigable(Object error) {
	if (_esErrorSinInternet(error)) {
		return mensajeSinConexionInternet;
	}
	var s = error.toString();
	if (s.startsWith("Exception: ")) {
		s = s.substring(11);
	}
	return mensajeErrorRedAmigableTexto(s);
}

bool _esErrorSinInternet(Object error) {
	if (error is SocketException) {
		return true;
	}
	if (error is http.ClientException) {
		return _textoIndicaSinRed(error.message.toLowerCase());
	}
	if (error is AlumnoApiException) {
		return _textoIndicaSinRed(error.message.toLowerCase());
	}
	if (error is AidaEdgeHttpException) {
		return _textoIndicaSinRed(error.message.toLowerCase());
	}
	if (error is DioException) {
		final t = error.type;
		if (t == DioExceptionType.connectionError ||
				t == DioExceptionType.connectionTimeout ||
				t == DioExceptionType.sendTimeout) {
			return true;
		}
		final combined = "${error.message ?? ""} ${error.error}".toLowerCase();
		if (_textoIndicaSinRed(combined)) {
			return true;
		}
	}
	return _textoIndicaSinRed(error.toString().toLowerCase());
}

const int _maxDetalleOcrRespuestaChars = 720;

String _truncarDetalleOcrServidor(String s) {
	final t = s.trim();
	if (t.length <= _maxDetalleOcrRespuestaChars) {
		return t;
	}
	return "${t.substring(0, _maxDetalleOcrRespuestaChars)}…";
}

/// Cuerpo JSON típico de FastAPI (`detail` string o lista de validación).
String? _detalleCuerpoRespuestaOcr(Response<dynamic>? resp) {
	if (resp == null) {
		return null;
	}
	final data = resp.data;
	if (data is Map) {
		final d = data["detail"];
		if (d is String && d.trim().isNotEmpty) {
			return _truncarDetalleOcrServidor(d);
		}
		if (d is List) {
			final parts = <String>[];
			for (final x in d) {
				if (x is Map && x["msg"] != null) {
					parts.add("${x["msg"]}");
				} else {
					parts.add("$x");
				}
			}
			final joined = parts.join("; ").trim();
			if (joined.isNotEmpty) {
				return _truncarDetalleOcrServidor(joined);
			}
		}
		final err = data["error"];
		if (err is String && err.trim().isNotEmpty) {
			return _truncarDetalleOcrServidor(err);
		}
	}
	if (data is String && data.trim().isNotEmpty) {
		return _truncarDetalleOcrServidor(data);
	}
	return null;
}

bool _textoIndicaSinRed(String s) {
	if (s.isEmpty) {
		return false;
	}
	return s.contains("socketexception") ||
			s.contains("clientexception") ||
			s.contains("failed host lookup") ||
			s.contains("host lookup") ||
			s.contains("lookup failed") ||
			s.contains("getaddrinfo") ||
			s.contains("name resolution") ||
			s.contains("temporary failure in name resolution") ||
			s.contains("network is unreachable") ||
			s.contains("no address associated with hostname") ||
			s.contains("connection refused") ||
			s.contains("connection reset") ||
			s.contains("connection aborted") ||
			s.contains("software caused connection abort") ||
			s.contains("connection timed out") ||
			s.contains("timed out waiting for socket") ||
			s.contains("network_error") ||
			s.contains("network error") ||
			s.contains("errno = 7") ||
			s.contains("errno = 8") ||
			s.contains("errno = 51") ||
			s.contains("errno = 101") ||
			s.contains("errno = 103") ||
			s.contains("os error") && (s.contains("host") || s.contains("network") || s.contains("unreachable")) ||
			s.contains("unable to connect") ||
			s.contains("could not connect") ||
			s.contains("no route to host") ||
			s.contains("failed to connect") ||
			s.contains("xmlhttprequest error") ||
			s.contains("internet connection appears to be offline") ||
			s.contains("err_internet_disconnected") ||
			(s.contains("dioexception") && s.contains("connection error")) ||
			(s.contains("dioexception") && s.contains("connection timeout"));
}

/// Mensaje para el usuario cuando falla `/ocr/extract` u otra llamada al OCR vía Dio.
/// Evita el texto largo en inglés de Dio (p. ej. «status code of 504»).
///
/// **Nota:** API-OCR puede devolver HTTP 504 con `detail` cuando **no hubo texto OCR** (no siempre es timeout de red).
/// Si el cuerpo trae `detail`, se muestra primero.
String mensajeUsuarioOcrFalloRed(DioException e) {
	if (_esErrorSinInternet(e)) {
		return "$mensajeSinConexionInternet. Puedes continuar sin autocompletado.";
	}
	final code = e.response?.statusCode;
	final detalle = _detalleCuerpoRespuestaOcr(e.response);
	const sufijoMano = "Puedes rellenar los datos a mano y subir igual.";

	if (detalle != null && detalle.isNotEmpty) {
		if (code == 504) {
			return "$detalle · (Código 504: a veces indica “sin texto leído”, no solo lentitud.) · $sufijoMano";
		}
		return "$detalle · $sufijoMano";
	}

	if (code == 504) {
		return "El OCR respondió 504 sin detalle: puede ser tiempo agotado en red/proxy o el servicio no devolvió texto. $sufijoMano";
	}
	if (code == 502 || code == 503) {
		return "El servidor de OCR no está disponible o está saturado. $sufijoMano";
	}
	if (code == 408) {
		return "La petición superó el tiempo de espera (408). Suele ser el servicio OCR o la red. $sufijoMano";
	}
	final t = e.type;
	if (t == DioExceptionType.receiveTimeout ||
			t == DioExceptionType.sendTimeout ||
			t == DioExceptionType.connectionTimeout) {
		return "Tiempo de espera agotado. $sufijoMano";
	}
	if (t == DioExceptionType.badResponse && code != null) {
		if (code >= 500) {
			return "El servidor de OCR devolvió un error ($code). $sufijoMano";
		}
		if (code >= 400) {
			return "El servicio de OCR rechazó la petición ($code). $sufijoMano";
		}
	}
	return "No se pudo contactar al servicio de OCR. Comprueba la red, VPN y AIDA_OCR_API_BASE. Puedes continuar sin autocompletado.";
}
