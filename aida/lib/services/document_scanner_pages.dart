import "dart:io";
import "dart:typed_data";

import "package:cunning_document_scanner/cunning_document_scanner.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:flutter/material.dart";

import "../core/mensaje_error_red.dart";
import "../screens/common/revision_captura_scanner_screen.dart";
import "../screens/common/revision_post_ocr_screen.dart";
import "document_scanner_android.dart";
import "document_scanner_resultado.dart";
import "ocr/aida_ocr_client.dart";
import "ocr/tramite_desde_tipo_documento.dart";

/// Android: ML Kit en modo [SCANNER_MODE_BASE] (sin limpieza ML “full”) y 1 página por sesión vía [MainActivity].
/// iOS: VisionKit vía plugin (sin la UI de filtros de Google).
Future<List<String>?> _escanerUnaSesionNativo({
	required bool galeria,
	required int maxPaginasSesion,
}) async {
	if (kIsWeb) {
		return null;
	}
	if (Platform.isAndroid) {
		return AidaAndroidMlDocScan.scanOnePage(galleryAllowed: galeria);
	}
	return CunningDocumentScanner.getPictures(
		noOfPages: maxPaginasSesion,
		isGalleryImportAllowed: galeria,
	);
}

/// Escaneo con revisión en Flutter: tras cada captura, “Sacar foto de nuevo” o “Enviar”.
/// Luego cada página confirmada pasa por [AidaOcrClient.prepare] (/ocr/prepare).
///
/// Si [tipoDocumentoAlumno] no es null, la vista previa final incluye botón **Extraer datos (OCR)**;
/// no se llama a `/ocr/extract` hasta que el alumno lo pulse (misma idea que subir expediente en web).
Future<EscanerOcrSalida?> escanearPaginasConOcrPrepare(
	BuildContext context,
	AidaOcrClient ocrClient, {
	String? tipoDocumentoAlumno,
	String? etiquetaDocumentoAlumno,
}) async {
	if (kIsWeb) {
		if (context.mounted) {
			ScaffoldMessenger.of(context).showSnackBar(
				const SnackBar(content: Text("El escáner no está disponible en web.")),
			);
		}
		return null;
	}

	const galeria = true;
	final maxIos = 30;

	try {
		final confirmadas = <Uint8List>[];
		var seguirAgregando = true;

		while (seguirAgregando && context.mounted) {
			final maxSesion = Platform.isAndroid ? 1 : maxIos;
			final paths = await _escanerUnaSesionNativo(galeria: galeria, maxPaginasSesion: maxSesion);
			if (paths == null || paths.isEmpty) {
				if (confirmadas.isEmpty) {
					return null;
				}
				break;
			}

			for (final path in paths) {
				if (!context.mounted) {
					return confirmadas.isEmpty
						? null
						: EscanerOcrSalida(imagenes: confirmadas);
				}
				var bytes = await File(path).readAsBytes();
				if (!context.mounted) {
					return confirmadas.isEmpty
						? null
						: EscanerOcrSalida(imagenes: confirmadas);
				}

				while (context.mounted) {
					final revision = await mostrarRevisionCapturaScanner(
						context,
						bytes,
						etiquetaContinuar: tipoDocumentoAlumno != null && tipoDocumentoAlumno.trim().isNotEmpty
								? "Continuar"
								: "Enviar",
					);
					if (!context.mounted) {
						return null;
					}
					if (revision == null) {
						return null;
					}
					if (revision == ResultadoRevisionCaptura.repetir) {
						final otra = await _escanerUnaSesionNativo(galeria: galeria, maxPaginasSesion: maxSesion);
						if (otra == null || otra.isEmpty) {
							continue;
						}
						bytes = await File(otra.first).readAsBytes();
						continue;
					}
					confirmadas.add(bytes);
					break;
				}
			}

			if (!context.mounted) {
				break;
			}
			final mas = await showDialog<bool>(
				context: context,
				builder: (x) => AlertDialog(
					title: const Text("¿Otra página?"),
					content: Text("Llevas ${confirmadas.length} página(s) confirmada(s)."),
					actions: [
						TextButton(onPressed: () => Navigator.pop(x, false), child: const Text("No, continuar")),
						FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text("Sí, otra")),
					],
				),
			);
			seguirAgregando = mas == true;
		}

		if (confirmadas.isEmpty) {
			return null;
		}
		if (!context.mounted) {
			return null;
		}

		showDialog<void>(
			context: context,
			barrierDismissible: false,
			builder: (ctx) => PopScope(
				canPop: false,
				child: AlertDialog(
					title: const Text("Enviando a OCR"),
					content: SizedBox(
						width: 280,
						child: Column(
							mainAxisSize: MainAxisSize.min,
							children: [
								const LinearProgressIndicator(),
							],
						),
					),
				),
			),
		);
		final out = <Uint8List>[];
		try {
			for (final raw in confirmadas) {
				final prep = await ocrClient.prepare(raw);
				out.add(prep);
			}
		} finally {
			if (context.mounted) {
				Navigator.of(context, rootNavigator: true).pop();
			}
		}
		if (!context.mounted) {
			return null;
		}

		String? ocrTramite;
		final tipoAlumno = tipoDocumentoAlumno;
		final esAlumnoConTipo = tipoAlumno != null && tipoAlumno.isNotEmpty;
		if (esAlumnoConTipo && ocrClient.isConfigured) {
			final tramite = tramiteOcrDesdeTipoDocumentoAlumno(tipoAlumno);
			if (tramite != null && out.isNotEmpty) {
				ocrTramite = tramite;
			}
		}

		if (!context.mounted) {
			return null;
		}
		final decisionOcr = await mostrarRevisionPostOcr(
			context,
			out,
			camposOcr: null,
			tramiteOcr: ocrTramite,
			errorOcr: null,
			mostrarBloqueDatosOcr: esAlumnoConTipo,
			ocrServicioNoConfigurado: esAlumnoConTipo && !ocrClient.isConfigured,
			etiquetaVistaPrevia: etiquetaDocumentoAlumno,
			tipoDocumentoAlumno: tipoAlumno,
			etiquetaRechazar: esAlumnoConTipo ? "Volver a escanear" : "Sacar foto de nuevo",
			etiquetaConfirmar: esAlumnoConTipo ? "Subir documento" : "Enviar",
			ocrClient: esAlumnoConTipo ? ocrClient : null,
		);
		if (!context.mounted) {
			return null;
		}
		if (decisionOcr == null) {
			return null;
		}
		if (!decisionOcr.subir) {
			if (decisionOcr.reiniciarDesdeEscaneo) {
				return escanearPaginasConOcrPrepare(
					context,
					ocrClient,
					tipoDocumentoAlumno: tipoDocumentoAlumno,
					etiquetaDocumentoAlumno: etiquetaDocumentoAlumno,
				);
			}
			return null;
		}
		return EscanerOcrSalida(
			imagenes: out,
			ocrCampos: decisionOcr.ocrCamposReemplazo,
			ocrTramite: ocrTramite,
			ocrError: decisionOcr.ocrErrorFinal,
		);
	} catch (e) {
		if (context.mounted) {
			ScaffoldMessenger.of(context).showSnackBar(
				SnackBar(content: Text("Error en el escaneo: ${mensajeErrorRedAmigable(e)}")),
			);
		}
		return null;
	}
}
