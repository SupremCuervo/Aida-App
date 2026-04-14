import "dart:typed_data";

import "package:supabase_flutter/supabase_flutter.dart";

import "../core/aida_edge_invoke.dart";

/// Mismo criterio que la web: sesión Supabase o solicitud pendiente (202).
class OrientadorAccesoResult {
	const OrientadorAccesoResult._({required this.sesionIniciada, this.mensaje});
	final bool sesionIniciada;
	/// Texto informativo cuando solo se registró solicitud de acceso.
	final String? mensaje;

	static const sesion = OrientadorAccesoResult._(sesionIniciada: true, mensaje: null);

	factory OrientadorAccesoResult.solicitud(String mensaje) {
		return OrientadorAccesoResult._(sesionIniciada: false, mensaje: mensaje);
	}
}

class ExpedienteListarResult {
	ExpedienteListarResult({required this.alumnos, required this.carreras});

	final List<AlumnoExpedienteLista> alumnos;
	final List<CarreraCat> carreras;
}

class AlumnoExpedienteLista {
	AlumnoExpedienteLista({
		required this.padronId,
		required this.nombreCompleto,
		required this.matricula,
		required this.grado,
		required this.grupo,
		required this.grupoTokenId,
		required this.institucionGrupoId,
		required this.carreraId,
		required this.carreraNombre,
		required this.cuentaId,
	});

	final String padronId;
	final String nombreCompleto;
	final String matricula;
	final String grado;
	final String grupo;
	final String? grupoTokenId;
	final String? institucionGrupoId;
	final String? carreraId;
	final String carreraNombre;
	final String? cuentaId;
}

class CarreraCat {
	CarreraCat({required this.id, required this.nombre, required this.codigo});
	final String id;
	final String nombre;
	final String codigo;
}

class GrupoCat {
	GrupoCat({
		required this.id,
		required this.institucionGrupoId,
		required this.grado,
		required this.grupo,
	});
	final String? id;
	final String? institucionGrupoId;
	final String grado;
	final String grupo;

	String idDestino() {
		if (id != null && id!.trim().isNotEmpty) {
			return id!.trim();
		}
		if (institucionGrupoId != null && institucionGrupoId!.trim().isNotEmpty) {
			return institucionGrupoId!.trim();
		}
		return "";
	}
}

class DocumentoExpRow {
	DocumentoExpRow({
		required this.tipo,
		required this.etiqueta,
		required this.estado,
		required this.motivoRechazo,
		required this.puedeDescargar,
		required this.puedeEliminarOrientador,
	});

	final String tipo;
	final String etiqueta;
	final String estado;
	final String? motivoRechazo;
	final bool puedeDescargar;
	final bool puedeEliminarOrientador;
}

class ExpedienteDetalle {
	ExpedienteDetalle({
		required this.cuentaId,
		required this.padronId,
		required this.nombreCompleto,
		required this.grado,
		required this.grupo,
		required this.matricula,
		required this.carreraNombre,
		required this.documentos,
		required this.documentosExtras,
	});

	final String cuentaId;
	final String padronId;
	final String nombreCompleto;
	final String grado;
	final String grupo;
	final String? matricula;
	final String? carreraNombre;
	final List<DocumentoExpRow> documentos;
	final List<DocumentoExpRow> documentosExtras;
}

class OrientadorApi {
	OrientadorApi(this._sb);

	final SupabaseClient _sb;

	Future<void> _aidaData(String action, Map<String, dynamic> payload) async {
		await aidaInvokeJson(_sb, "aida-data", {"action": action, "payload": payload});
	}

	Future<Map<String, dynamic>> _aidaDataMap(String action, Map<String, dynamic> payload) {
		return aidaInvokeJson(_sb, "aida-data", {"action": action, "payload": payload});
	}

	/// Sincroniza credenciales en Auth (Edge) y abre sesión Supabase; o registra solicitud como en la web.
	Future<OrientadorAccesoResult> login(String email, String password) async {
		try {
			await _sb.auth.signOut();
		} catch (_) {
			/* sin sesión previa */
		}
		final sync = await aidaInvokeJson(_sb, "orientador-sync-auth", {
			"email": email.trim().toLowerCase(),
			"password": password,
		});
		if (sync["ok"] != true) {
			throw Exception(sync["error"]?.toString() ?? "Error al iniciar sesión");
		}
		if (sync["solicitudEnviada"] == true) {
			final m = sync["mensaje"]?.toString() ??
				"Solicitud enviada. Espera aprobación del orientador.";
			return OrientadorAccesoResult.solicitud(m);
		}
		final authEmail = sync["authEmail"] as String?;
		if (authEmail == null || authEmail.isEmpty) {
			throw Exception("Respuesta inválida del servidor");
		}
		await _sb.auth.signInWithPassword(email: authEmail, password: password);
		if (_sb.auth.currentSession?.accessToken == null ||
				_sb.auth.currentSession!.accessToken.isEmpty) {
			throw Exception(
				"No se guardó la sesión en el dispositivo tras iniciar sesión. Reintenta o revisa la configuración de Supabase Auth.",
			);
		}
		return OrientadorAccesoResult.sesion;
	}

	Future<void> salir() async {
		await _sb.auth.signOut();
	}

	Future<Map<String, dynamic>> sesion() async {
		try {
			await _sb.auth.refreshSession();
		} catch (_) {
			/* primera carga puede no necesitar refresh */
		}
		return _aidaDataMap("orientador.sesion", {});
	}

	Future<ExpedienteListarResult> expedienteListar({String estado = "activo"}) async {
		final res = await _aidaDataMap("orientador.expediente.listar", {"estado": estado});
		final list = res["alumnos"] as List<dynamic>? ?? [];
		final alumnos = list.map((e) {
			final m = e as Map<String, dynamic>;
			return AlumnoExpedienteLista(
				padronId: "${m["padronId"] ?? ""}",
				nombreCompleto: "${m["nombreCompleto"] ?? ""}",
				matricula: "${m["matricula"] ?? ""}",
				grado: "${m["grado"] ?? ""}",
				grupo: "${m["grupo"] ?? ""}",
				grupoTokenId: m["grupoTokenId"] as String?,
				institucionGrupoId: m["institucionGrupoId"] as String?,
				carreraId: m["carreraId"] as String?,
				carreraNombre: "${m["carreraNombre"] ?? ""}",
				cuentaId: m["cuentaId"] as String?,
			);
		}).toList();
		final carrerasRaw = res["carreras"] as List<dynamic>? ?? [];
		final carreras = carrerasRaw.map((e) {
			final m = e as Map<String, dynamic>;
			return CarreraCat(
				id: "${m["id"]}",
				nombre: "${m["nombre"]}",
				codigo: "${m["codigo"] ?? ""}",
			);
		}).toList();
		return ExpedienteListarResult(alumnos: alumnos, carreras: carreras);
	}

	Future<List<GrupoCat>> gruposCatalogo() async {
		final res = await _aidaDataMap("orientador.grupos", {});
		final list = res["grupos"] as List<dynamic>? ?? [];
		return list.map((e) {
			final m = e as Map<String, dynamic>;
			return GrupoCat(
				id: m["id"] as String?,
				institucionGrupoId: m["institucionGrupoId"] as String?,
				grado: "${m["grado"] ?? ""}",
				grupo: "${m["grupo"] ?? ""}",
			);
		}).toList();
	}

	Future<List<CarreraCat>> carrerasDesdeExpediente() async {
		final res = await _aidaDataMap("orientador.expediente.listar", {"estado": "activo"});
		final list = res["carreras"] as List<dynamic>? ?? [];
		return list.map((e) {
			final m = e as Map<String, dynamic>;
			return CarreraCat(
				id: "${m["id"]}",
				nombre: "${m["nombre"]}",
				codigo: "${m["codigo"] ?? ""}",
			);
		}).toList();
	}

	Future<ExpedienteDetalle> expedientePorCuenta(String cuentaId) async {
		final res = await _aidaDataMap("orientador.expediente.detalle", {"cuentaId": cuentaId});
		final alumno = res["alumno"] as Map<String, dynamic>? ?? {};
		List<DocumentoExpRow> mapDocs(List<dynamic>? src, {bool extra = false}) {
			return (src ?? []).map((e) {
				final m = e as Map<String, dynamic>;
				return DocumentoExpRow(
					tipo: "${m["tipo"]}",
					etiqueta: "${m["etiqueta"]}",
					estado: "${m["estado"]}",
					motivoRechazo: m["motivoRechazo"] as String?,
					puedeDescargar: m["puedeDescargar"] == true,
					puedeEliminarOrientador: extra || (m["puedeEliminarOrientador"] == true),
				);
			}).toList();
		}

		return ExpedienteDetalle(
			cuentaId: "${alumno["cuentaId"] ?? cuentaId}",
			padronId: "${alumno["padronId"] ?? ""}",
			nombreCompleto: "${alumno["nombreCompleto"] ?? ""}",
			grado: "${alumno["grado"] ?? ""}",
			grupo: "${alumno["grupo"] ?? ""}",
			matricula: alumno["matricula"] as String?,
			carreraNombre: alumno["carreraNombre"] as String?,
			documentos: mapDocs(res["documentos"] as List<dynamic>?),
			documentosExtras: mapDocs(res["documentosExtras"] as List<dynamic>?, extra: true),
		);
	}

	Future<void> patchPadron(
		String padronId,
		Map<String, dynamic> body,
	) async {
		await _aidaData("orientador.padron.patch", {"padronId": padronId, "patch": body});
	}

	Future<void> subirAdjunto({
		required String cuentaId,
		required String etiqueta,
		required Uint8List pdfBytes,
		required String nombreArchivo,
		Map<String, dynamic>? ocrCampos,
		String? ocrTramite,
		String? ocrError,
	}) async {
		final name = nombreArchivo.toLowerCase().endsWith(".pdf")
			? nombreArchivo
			: "$nombreArchivo.pdf";
		final payload = <String, dynamic>{
			"cuentaId": cuentaId,
			"etiqueta": etiqueta,
			"nombreArchivo": name,
			if (ocrCampos != null && ocrCampos.isNotEmpty) "ocrCampos": ocrCampos,
			if (ocrTramite != null && ocrTramite.trim().isNotEmpty) "ocrTramite": ocrTramite.trim(),
			if (ocrError != null && ocrError.trim().isNotEmpty) "ocrError": ocrError.trim(),
		};
		await aidaInvokeAidaDataMultipart(
			_sb,
			action: "orientador.documento.subir",
			payload: payload,
			archivoBytes: pdfBytes,
			nombreArchivo: name,
		);
	}

	Future<Uint8List> descargarDocumento({
		required String cuentaId,
		required String tipo,
		bool inline = false,
	}) async {
		final map = await _aidaDataMap("orientador.documento.descargar", {
			"cuentaId": cuentaId,
			"tipo": tipo,
			if (inline) "inline": true,
		});
		return aidaDecodeBase64Data(map);
	}

	Future<Uint8List> descargarExpedienteZip(String cuentaId) async {
		final map = await _aidaDataMap("orientador.expediente.zip", {"cuentaId": cuentaId});
		return aidaDecodeBase64Data(map);
	}

	Future<void> eliminarAdjunto({
		required String cuentaId,
		required String tipoDocumento,
	}) async {
		await _aidaData("orientador.documento.eliminar", {"cuentaId": cuentaId, "tipoDocumento": tipoDocumento});
	}

	Future<void> publicarPlantilla({
		required String titulo,
		required Uint8List pdfBytes,
		required String nombreArchivo,
	}) async {
		final nom = nombreArchivo.toLowerCase().endsWith(".pdf") ? nombreArchivo : "$nombreArchivo.pdf";
		await aidaInvokeAidaDataMultipart(
			_sb,
			action: "orientador.plantillas.crear",
			payload: {
				"titulo": titulo,
				"nombreArchivo": nom,
			},
			archivoBytes: pdfBytes,
			nombreArchivo: nom,
		);
	}
}
