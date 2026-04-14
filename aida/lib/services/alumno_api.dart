import "dart:typed_data";

import "package:supabase_flutter/supabase_flutter.dart";

import "../core/aida_edge_invoke.dart";

class AlumnoSesion {
	AlumnoSesion({
		required this.autenticado,
		this.nombreCompleto,
		this.grupo,
		this.grado,
		this.porcentajeDocumentos,
		this.documentosSubidos,
		this.documentosTotales,
	});

	final bool autenticado;
	final String? nombreCompleto;
	final String? grupo;
	final String? grado;
	final int? porcentajeDocumentos;
	final int? documentosSubidos;
	final int? documentosTotales;
}

class FilaDocumentoAlumno {
	FilaDocumentoAlumno({
		required this.tipo,
		required this.etiqueta,
		required this.estado,
		required this.motivoRechazo,
		required this.puedeDescargar,
	});

	final String tipo;
	final String etiqueta;
	final String estado;
	final String? motivoRechazo;
	final bool puedeDescargar;
}

class AlumnoApi {
	AlumnoApi(this._sb);

	final SupabaseClient _sb;

	Future<Map<String, dynamic>> _data(String action, Map<String, dynamic> payload) async {
		return aidaInvokeJson(_sb, "aida-data", {"action": action, "payload": payload});
	}

	Future<Map<String, dynamic>> validarClave(String clave) async {
		try {
			return await aidaInvokeJson(_sb, "alumno-validar-clave", {"clave": clave.trim()});
		} on AidaEdgeHttpException catch (e) {
			throw AlumnoApiException(code: e.code, message: mensajeAidaEdgeHttpParaUsuario(e));
		}
	}

	/// Crea o valida cuenta vía Edge y abre sesión Supabase.
	Future<void> acceso({
		required String ticket,
		required String nombreCompleto,
		required String password,
	}) async {
		Map<String, dynamic> map;
		try {
			map = await aidaInvokeJson(_sb, "alumno-acceso", {
				"ticket": ticket,
				"nombreCompleto": nombreCompleto.trim(),
				"password": password,
			});
		} on AidaEdgeHttpException catch (e) {
			throw AlumnoApiException(code: e.code, message: mensajeAidaEdgeHttpParaUsuario(e));
		}
		if (map["ok"] != true) {
			throw AlumnoApiException(
				code: map["code"] as String?,
				message: map["error"]?.toString() ?? "No se pudo acceder",
			);
		}
		final authEmail = map["authEmail"] as String?;
		if (authEmail == null || authEmail.isEmpty) {
			throw AlumnoApiException(message: "Respuesta inválida del servidor");
		}
		await _sb.auth.signInWithPassword(email: authEmail, password: password);
	}

	Future<AlumnoSesion> sesion() async {
		try {
			final d = await _data("alumno.sesion", {});
			return AlumnoSesion(
				autenticado: d["autenticado"] == true,
				nombreCompleto: d["nombreCompleto"] as String?,
				grupo: d["grupo"] as String?,
				grado: d["grado"] as String?,
				porcentajeDocumentos: (d["porcentajeDocumentos"] as num?)?.toInt(),
				documentosSubidos: (d["documentosSubidos"] as num?)?.toInt(),
				documentosTotales: (d["documentosTotales"] as num?)?.toInt(),
			);
		} on AidaEdgeHttpException catch (e) {
			if (e.status == 401) {
				return AlumnoSesion(autenticado: false);
			}
			rethrow;
		}
	}

	Future<List<FilaDocumentoAlumno>> documentos() async {
		final res = await _data("alumno.documentos", {});
		final list = res["documentos"] as List<dynamic>? ?? [];
		return list.map((e) {
			final m = e as Map<String, dynamic>;
			return FilaDocumentoAlumno(
				tipo: "${m["tipo"]}",
				etiqueta: "${m["etiqueta"]}",
				estado: "${m["estado"]}",
				motivoRechazo: m["motivoRechazo"] as String?,
				puedeDescargar: m["puedeDescargar"] == true,
			);
		}).toList();
	}

	Future<void> subirDocumento({
		required String tipoDocumento,
		required Uint8List bytes,
		required String nombreArchivo,
		Map<String, dynamic>? ocrCampos,
		String? ocrTramite,
		String? ocrError,
	}) async {
		try {
			final payload = <String, dynamic>{"tipoDocumento": tipoDocumento};
			if (ocrCampos != null && ocrCampos.isNotEmpty) {
				payload["ocrCampos"] = ocrCampos;
			}
			if (ocrTramite != null && ocrTramite.trim().isNotEmpty) {
				payload["ocrTramite"] = ocrTramite.trim();
			}
			if (ocrError != null && ocrError.trim().isNotEmpty) {
				payload["ocrError"] = ocrError.trim();
			}
			await aidaInvokeAidaDataMultipart(
				_sb,
				action: "alumno.documento.subir",
				payload: payload,
				archivoBytes: bytes,
				nombreArchivo: nombreArchivo,
			);
		} on AidaEdgeHttpException catch (e) {
			throw AlumnoApiException(code: e.code, message: mensajeAidaEdgeHttpParaUsuario(e));
		}
	}

	Future<Uint8List> descargarDocumento(String tipo) async {
		final map = await _data("alumno.documento.descargar", {"tipo": tipo});
		return aidaDecodeBase64Data(map);
	}

	Future<void> eliminarDocumento(String tipo) async {
		await _data("alumno.documento.eliminar", {"tipo": tipo});
	}

	Future<void> salir() async {
		await _sb.auth.signOut();
	}
}

class AlumnoApiException implements Exception {
	AlumnoApiException({this.code, required this.message});

	final String? code;
	final String message;

	@override
	String toString() => message;
}
