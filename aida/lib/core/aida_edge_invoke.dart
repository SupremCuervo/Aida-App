import "dart:convert";
import "dart:typed_data";

import "package:http/http.dart" as http;
import "package:supabase_flutter/supabase_flutter.dart";

Map<String, dynamic> aidaJsonMap(dynamic data) {
	if (data == null) {
		return {};
	}
	if (data is Map<String, dynamic>) {
		return data;
	}
	if (data is Map) {
		return Map<String, dynamic>.from(data);
	}
	return {};
}

bool _statusOk(dynamic status) {
	if (status == null) {
		return true;
	}
	if (status is int) {
		return status >= 200 && status < 300;
	}
	if (status is String) {
		final n = int.tryParse(status);
		if (n == null) {
			return true;
		}
		return n >= 200 && n < 300;
	}
	return true;
}

/// Invoca una Edge Function con JSON y devuelve el cuerpo como mapa.
/// Lanza [AidaEdgeHttpException] si el estado HTTP no es exitoso.
///
/// [FunctionException] (p. ej. 404) sale del cliente cuando Supabase no encuentra la función:
/// hay que desplegarla en el proyecto (`supabase functions deploy …`).
Future<Map<String, dynamic>> aidaInvokeJson(
	SupabaseClient sb,
	String functionName,
	Map<String, dynamic> body,
) async {
	try {
		final res = await sb.functions.invoke(
			functionName,
			body: body,
		);
		final map = aidaJsonMap(res.data);
		if (!_statusOk(res.status)) {
			throw AidaEdgeHttpException(
				status: res.status,
				body: map,
				message: map["error"]?.toString() ?? "Error del servidor",
			);
		}
		return map;
	} on FunctionException catch (e) {
		if (e.status == 404) {
			throw AidaEdgeFunctionNoDesplegada(functionName);
		}
		final det = e.details;
		final map = det is Map ? Map<String, dynamic>.from(det) : <String, dynamic>{};
		throw AidaEdgeHttpException(
			status: e.status,
			body: map,
			message: map["message"]?.toString() ??
				map["error"]?.toString() ??
				e.reasonPhrase ??
				"Error de función (${e.status})",
		);
	}
}

/// [aida-data] con archivo binario (campo form `archivo`). Evita JSON enorme en base64 (menos errores TLS).
Future<Map<String, dynamic>> aidaInvokeAidaDataMultipart(
	SupabaseClient sb, {
	required String action,
	required Map<String, dynamic> payload,
	required Uint8List archivoBytes,
	required String nombreArchivo,
	String campoArchivo = "archivo",
	int intentos = 3,
}) async {
	Object? ultimo;
	for (var i = 0; i < intentos; i++) {
		try {
			final res = await sb.functions.invoke(
				"aida-data",
				body: {
					"action": action,
					"payload": jsonEncode(payload),
				},
				files: [
					http.MultipartFile.fromBytes(
						campoArchivo,
						archivoBytes,
						filename: nombreArchivo,
					),
				],
			);
			final map = aidaJsonMap(res.data);
			if (!_statusOk(res.status)) {
				throw AidaEdgeHttpException(
					status: res.status,
					body: map,
					message: map["error"]?.toString() ?? "Error del servidor",
				);
			}
			return map;
		} on FunctionException catch (e) {
			if (e.status == 404) {
				throw AidaEdgeFunctionNoDesplegada("aida-data");
			}
			final det = e.details;
			final map = det is Map ? Map<String, dynamic>.from(det) : <String, dynamic>{};
			final err = AidaEdgeHttpException(
				status: e.status,
				body: map,
				message: map["message"]?.toString() ??
					map["error"]?.toString() ??
					e.reasonPhrase ??
					"Error de función (${e.status})",
			);
			if (_esClienteHttpNoReintentar(err.status)) {
				throw err;
			}
			ultimo = err;
		} catch (e) {
			ultimo = e;
		}
		if (i < intentos - 1) {
			await Future<void>.delayed(Duration(milliseconds: 700 * (i + 1)));
		}
	}
	if (ultimo is AidaEdgeHttpException) {
		throw ultimo;
	}
	throw ultimo ?? Exception("aida-data multipart: error desconocido");
}

bool _esClienteHttpNoReintentar(dynamic status) {
	if (status is int) {
		return status >= 400 && status < 500 && status != 408 && status != 429;
	}
	return false;
}

Uint8List aidaDecodeBase64Data(Map<String, dynamic> map) {
	final s = map["data"];
	if (s is! String || s.isEmpty) {
		throw Exception("Respuesta sin datos");
	}
	return Uint8List.fromList(base64Decode(s));
}

class AidaEdgeHttpException implements Exception {
	AidaEdgeHttpException({
		required this.status,
		required this.body,
		required this.message,
	});

	final dynamic status;
	final Map<String, dynamic> body;
	final String message;

	String? get code => body["code"]?.toString();

	@override
	String toString() => message;
}

/// Mensaje legible para errores HTTP de Edge Functions (evita textos vacíos o solo códigos).
String mensajeAidaEdgeHttpParaUsuario(AidaEdgeHttpException e) {
	final st = e.status;
	if (st is int) {
		if (st == 504 || st == 408) {
			return "El servidor tardó demasiado en responder. Intenta de nuevo.";
		}
		if (st == 502 || st == 503) {
			return "El servicio no está disponible temporalmente. Intenta más tarde.";
		}
		if (st >= 500) {
			return "Error en el servidor ($st). Intenta de nuevo más tarde.";
		}
		if (st == 401) {
			return "Sesión no válida o caducada. Vuelve a iniciar sesión.";
		}
	}
	final m = e.message.trim();
	if (m.isEmpty) {
		return "Error al comunicarse con el servidor.";
	}
	return m;
}

/// La URL del proyecto no tiene esta Edge Function desplegada (HTTP 404).
class AidaEdgeFunctionNoDesplegada implements Exception {
	AidaEdgeFunctionNoDesplegada(this.functionName);

	final String functionName;

	@override
	String toString() =>
		"No existe la Edge Function «$functionName» en tu proyecto Supabase (error 404). "
		"La app móvil depende de esas funciones; la web usa otra vía (Next.js) y por eso allí no falla.\n\n"
		"Solución: instala Supabase CLI, enlaza el proyecto y despliega (una vez). "
		"Puedes ejecutar «AppAida\\aida\\scripts\\desplegar_edge_supabase.ps1» "
		"o desde la carpeta «aida-web\\supabase»:\n"
		"  supabase functions deploy orientador-sync-auth\n"
		"  supabase functions deploy alumno-validar-clave\n"
		"  supabase functions deploy alumno-acceso\n"
		"  supabase functions deploy aida-data\n"
		"Luego comprueba en el dashboard: Edge Functions.";
}
