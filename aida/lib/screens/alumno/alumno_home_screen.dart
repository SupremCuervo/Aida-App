import "dart:io";
import "dart:typed_data";

import "package:file_picker/file_picker.dart";
import "package:flutter/material.dart";
import "package:open_filex/open_filex.dart";
import "package:path_provider/path_provider.dart";
import "package:provider/provider.dart";

import "../../core/app_container.dart";
import "../../core/mensaje_error_red.dart";
import "../../services/alumno_api.dart";
import "../../services/document_scanner_pages.dart";
import "../../services/pdf_from_jpegs.dart";
import "../../theme/aida_theme.dart";
import "../../widgets/aida_brand.dart";

class AlumnoHomeScreen extends StatefulWidget {
	const AlumnoHomeScreen({super.key});

	@override
	State<AlumnoHomeScreen> createState() => _AlumnoHomeScreenState();
}

class _AlumnoHomeScreenState extends State<AlumnoHomeScreen> {
	AlumnoSesion? _sesion;
	List<FilaDocumentoAlumno> _filas = [];
	bool _cargando = true;
	String? _msg;

	@override
	void initState() {
		super.initState();
		_refrescar();
	}

	Future<void> _refrescar() async {
		setState(() => _cargando = true);
		try {
			final back = context.read<AppContainer>();
			final api = back.alumnoApi;
			if (api == null) {
				return;
			}
			final s = await api.sesion();
			if (!s.autenticado) {
				if (mounted) {
					Navigator.popUntil(context, (r) => r.isFirst);
				}
				return;
			}
			final docs = await api.documentos();
			if (mounted) {
				setState(() {
					_sesion = s;
					_filas = docs;
					_cargando = false;
				});
			}
		} catch (e) {
			if (mounted) {
				setState(() {
					_cargando = false;
					_msg = mensajeErrorRedAmigable(e);
				});
			}
		}
	}

	Future<void> _salir() async {
		final back = context.read<AppContainer>();
		final api = back.alumnoApi;
		if (api != null) {
			try {
				await api.salir();
			} catch (_) {
				/* ignore */
			}
		}
		if (mounted) {
			Navigator.popUntil(context, (r) => r.isFirst);
		}
	}

	String _etiquetaEstado(FilaDocumentoAlumno f) {
		switch (f.estado) {
			case "pendiente_carga":
				return "Pendiente";
			case "pendiente_revision_manual":
				return "Subido";
			case "validado":
				return "Aceptado";
			case "rechazado":
				return "Rechazado";
			default:
				return f.estado;
		}
	}

	Color _colorEstado(String estado) {
		switch (estado) {
			case "validado":
				return const Color(0xFF0D9488);
			case "rechazado":
				return Colors.red.shade700;
			case "pendiente_revision_manual":
				return AidaColors.violeta700;
			default:
				return AidaColors.azul600;
		}
	}

	Future<void> _subirArchivo(FilaDocumentoAlumno f, Uint8List bytes, String nombre) async {
		final back = context.read<AppContainer>();
		final api = back.alumnoApi;
		if (api == null) {
			return;
		}
		setState(() => _msg = null);
		try {
			await api.subirDocumento(tipoDocumento: f.tipo, bytes: bytes, nombreArchivo: nombre);
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Archivo subido.")));
			}
			await _refrescar();
		} catch (e) {
			if (mounted) {
				setState(() => _msg = mensajeErrorRedAmigable(e));
			}
		}
	}

	Future<void> _elegirArchivo(FilaDocumentoAlumno f) async {
		final r = await FilePicker.platform.pickFiles(
			type: FileType.custom,
			allowedExtensions: const ["pdf", "png", "jpg", "jpeg", "webp"],
			withData: true,
		);
		if (r == null || r.files.isEmpty || r.files.first.bytes == null) {
			return;
		}
		final file = r.files.first;
		await _subirArchivo(f, file.bytes!, file.name);
	}

	Future<void> _camara(FilaDocumentoAlumno f) async {
		final back = context.read<AppContainer>();
		final salida = await escanearPaginasConOcrPrepare(
			context,
			back.ocr,
			tipoDocumentoAlumno: f.tipo,
			etiquetaDocumentoAlumno: f.etiqueta,
		);
		if (!mounted) {
			return;
		}
		if (salida == null || salida.imagenes.isEmpty) {
			return;
		}
		try {
			final pdf = await jpegsAPdf(salida.imagenes);
			if (!mounted) {
				return;
			}
			final api = back.alumnoApi;
			if (api == null) {
				return;
			}
			setState(() => _msg = null);
			await api.subirDocumento(
				tipoDocumento: f.tipo,
				bytes: pdf,
				nombreArchivo: "${f.tipo}.pdf",
				ocrCampos: salida.ocrCampos,
				ocrTramite: salida.ocrTramite,
				ocrError: salida.ocrError,
			);
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Archivo subido.")));
			}
			await _refrescar();
		} catch (e) {
			setState(() => _msg = mensajeErrorRedAmigable(e));
		}
	}

	Future<void> _descargar(FilaDocumentoAlumno f) async {
		final back = context.read<AppContainer>();
		final api = back.alumnoApi;
		if (api == null) {
			return;
		}
		try {
			final b = await api.descargarDocumento(f.tipo);
			final dir = await getTemporaryDirectory();
			final nombre = "${f.tipo}_alumno.pdf";
			final path = "${dir.path}/$nombre";
			await File(path).writeAsBytes(b, flush: true);
			await OpenFilex.open(path, type: "application/pdf");
		} catch (e) {
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(
					SnackBar(content: Text(mensajeErrorRedAmigable(e))),
				);
			}
		}
	}

	Future<void> _eliminar(FilaDocumentoAlumno f) async {
		final ok = await showDialog<bool>(
			context: context,
			builder: (x) => AlertDialog(
				title: const Text("Eliminar documento"),
				content: Text("¿Quitar «${f.etiqueta}»?"),
				actions: [
					TextButton(onPressed: () => Navigator.pop(x, false), child: const Text("No")),
					FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text("Sí")),
				],
			),
		);
		if (ok != true || !mounted) {
			return;
		}
		final back = context.read<AppContainer>();
		final api = back.alumnoApi;
		if (api == null) {
			return;
		}
		try {
			await api.eliminarDocumento(f.tipo);
			await _refrescar();
		} catch (e) {
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(
					SnackBar(content: Text(mensajeErrorRedAmigable(e))),
				);
			}
		}
	}

	@override
	Widget build(BuildContext context) {
		final s = _sesion;
		final pct = s?.porcentajeDocumentos ?? 0;
		final tot = s?.documentosTotales ?? 0;
		final progresoValor = tot > 0 ? pct / 100.0 : null;

		return Scaffold(
			backgroundColor: AidaColors.fondoClaro,
			appBar: AppBar(
				title: Text(
					s?.nombreCompleto ?? "Alumno",
					style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
					overflow: TextOverflow.ellipsis,
				),
				leading: const Padding(
					padding: EdgeInsets.all(8),
					child: AidaLogoMark(size: 36),
				),
				actions: [
					IconButton(
						tooltip: "Cerrar sesión",
						style: IconButton.styleFrom(
							backgroundColor: const Color(0xFFDC2626),
							foregroundColor: Colors.white,
						),
						icon: const Icon(Icons.logout_rounded),
						onPressed: _salir,
					),
				],
			),
			body: _cargando
				? const Center(child: CircularProgressIndicator())
				: RefreshIndicator(
					onRefresh: _refrescar,
					child: ListView(
						padding: const EdgeInsets.all(16),
						children: [
							if (_msg != null)
								Padding(
									padding: const EdgeInsets.only(bottom: 12),
									child: Text(_msg!, style: const TextStyle(color: Colors.red)),
								),
							const Text(
								"Tu progreso de expediente",
								textAlign: TextAlign.center,
								style: TextStyle(fontWeight: FontWeight.w600, color: AidaColors.textoSecundario),
							),
							const SizedBox(height: 12),
							Center(
								child: SizedBox(
									width: 120,
									height: 120,
									child: Stack(
										alignment: Alignment.center,
										children: [
											SizedBox(
												width: 120,
												height: 120,
												child: CircularProgressIndicator(
													value: progresoValor,
													strokeWidth: 10,
													backgroundColor: Colors.grey.shade300,
													color: AidaColors.violeta600,
												),
											),
											Text(
												"$pct%",
												style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
											),
										],
									),
								),
							),
							SizedBox(height: 6),
							Text(
								"$pct% de carga del documento",
								textAlign: TextAlign.center,
								style: const TextStyle(fontSize: 12, color: AidaColors.textoSecundario),
							),
							const SizedBox(height: 8),
							const Text(
								"Completa la carga antes de la fecha que indique tu orientador.",
								textAlign: TextAlign.center,
								style: TextStyle(fontSize: 12, color: AidaColors.textoSecundario),
							),
							const SizedBox(height: 8),
							const Text(
								"Si no completas la carga digital, lleva una USB con los faltantes al entregar tu expediente físico.",
								textAlign: TextAlign.center,
								style: TextStyle(fontSize: 11, color: AidaColors.textoSecundario),
							),
							const SizedBox(height: 20),
							Material(
								elevation: 2,
								borderRadius: BorderRadius.circular(16),
								color: Colors.white,
								child: Padding(
									padding: const EdgeInsets.all(16),
									child: Column(
										crossAxisAlignment: CrossAxisAlignment.start,
										children: [
											Row(
												mainAxisAlignment: MainAxisAlignment.spaceBetween,
												children: [
													const Text(
														"Carga de archivos",
														style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
													),
													Text(
														"Grupo ${s?.grupo ?? "—"}",
														style: const TextStyle(color: AidaColors.textoSecundario, fontWeight: FontWeight.w600),
													),
												],
											),
											const SizedBox(height: 6),
											const Text(
												"Usa cámara o subir archivo. Cuando el estado sea 'Aceptado' ya está validado.",
												style: TextStyle(fontSize: 12, color: AidaColors.textoSecundario),
											),
											const Divider(height: 24),
											..._filas.map((f) => _filaDoc(f)),
										],
									),
								),
							),
						],
					),
				),
		);
	}

	Widget _filaDoc(FilaDocumentoAlumno f) {
		return Padding(
			padding: const EdgeInsets.only(bottom: 14),
			child: Row(
				crossAxisAlignment: CrossAxisAlignment.start,
				children: [
					Expanded(
						child: Column(
							crossAxisAlignment: CrossAxisAlignment.start,
							children: [
								Text(f.etiqueta, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
								if (f.estado == "rechazado" && (f.motivoRechazo ?? "").isNotEmpty)
									Text(
										f.motivoRechazo!,
										style: const TextStyle(fontSize: 11, color: Colors.red),
									),
								const SizedBox(height: 6),
								Container(
									padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
									decoration: BoxDecoration(
										color: _colorEstado(f.estado).withOpacity(0.12),
										borderRadius: BorderRadius.circular(20),
										border: Border.all(color: _colorEstado(f.estado).withOpacity(0.35)),
									),
									child: Text(
										_etiquetaEstado(f),
										style: TextStyle(
											fontSize: 11,
											fontWeight: FontWeight.w700,
											color: _colorEstado(f.estado),
										),
									),
								),
							],
						),
					),
					IconButton(
						icon: const Icon(Icons.photo_camera_outlined, size: 22),
						tooltip: "Cámara",
						onPressed: f.estado == "validado" ? null : () => _camara(f),
					),
					IconButton(
						icon: const Icon(Icons.upload_file_outlined, size: 22),
						tooltip: "Subir archivo",
						onPressed: f.estado == "validado" ? null : () => _elegirArchivo(f),
					),
					IconButton(
						icon: const Icon(Icons.download_outlined, size: 22),
						tooltip: "Descargar",
						onPressed: !f.puedeDescargar ? null : () => _descargar(f),
					),
					IconButton(
						icon: const Icon(Icons.delete_outline, size: 22, color: Colors.red),
						tooltip: "Eliminar",
						onPressed: !f.puedeDescargar ? null : () => _eliminar(f),
					),
				],
			),
		);
	}
}
