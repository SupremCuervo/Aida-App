import "dart:typed_data";

import "package:dio/dio.dart";
import "package:flutter/material.dart";

import "../../core/mensaje_error_red.dart";
import "../../services/ocr/aida_ocr_client.dart";
import "../../services/ocr/campos_editables_por_tipo_documento_alumno.dart";
import "../../services/ocr/mensaje_ocr_corto.dart";
import "../../services/ocr/ocr_extraccion_resultado.dart";
import "../../theme/aida_theme.dart";

/// Resultado de [mostrarRevisionPostOcr]. Si [subir] es false o es null (cerrar), no se sube.
/// [ocrCamposReemplazo] null → quien llamó conserva el mapa OCR que ya tenía antes del diálogo.
/// [reiniciarDesdeEscaneo] true → volver a abrir el flujo de cámara desde cero (no solo cerrar).
class RevisionPostOcrDecision {
	const RevisionPostOcrDecision({
		required this.subir,
		this.ocrCamposReemplazo,
		this.reiniciarDesdeEscaneo = false,
		this.ocrErrorFinal,
	});

	final bool subir;
	final Map<String, dynamic>? ocrCamposReemplazo;
	final bool reiniciarDesdeEscaneo;
	final String? ocrErrorFinal;
}

String _textoValorCampoOcr(dynamic v) {
	if (v == null) {
		return "—";
	}
	if (v is Map) {
		final val = v["value"];
		if (val == null || (val is String && val.trim().isEmpty)) {
			return "—";
		}
		return "$val".trim();
	}
	return "$v".trim();
}

String _etiquetaClaveCampo(String clave) {
	if (clave.isEmpty) {
		return clave;
	}
	return clave.replaceAll("_", " ");
}

/// Tras `/ocr/prepare`: imagen(es) del servicio antes de armar el PDF.
/// **Subir** → [RevisionPostOcrDecision.subir] true (con campos OCR ajustados si el alumno editó).
/// **Volver a escanear** → `subir` false. Cerrar (X) → `null`.
Future<RevisionPostOcrDecision?> mostrarRevisionPostOcr(
	BuildContext context,
	List<Uint8List> imagenes, {
	Map<String, dynamic>? camposOcr,
	String? tramiteOcr,
	String? errorOcr,
	bool mostrarBloqueDatosOcr = false,
	bool ocrServicioNoConfigurado = false,
	String? etiquetaVistaPrevia,
	String? tipoDocumentoAlumno,
	String etiquetaRechazar = "Sacar foto de nuevo",
	String etiquetaConfirmar = "Enviar",
	AidaOcrClient? ocrClient,
}) {
	if (imagenes.isEmpty) {
		return Future.value(null);
	}
	return Navigator.push<RevisionPostOcrDecision>(
		context,
		MaterialPageRoute(
			fullscreenDialog: true,
			builder: (ctx) => RevisionPostOcrScreen(
				imagenes: imagenes,
				camposOcr: camposOcr,
				tramiteOcr: tramiteOcr,
				errorOcr: errorOcr,
				mostrarBloqueDatosOcr: mostrarBloqueDatosOcr,
				ocrServicioNoConfigurado: ocrServicioNoConfigurado,
				etiquetaVistaPrevia: etiquetaVistaPrevia,
				tipoDocumentoAlumno: tipoDocumentoAlumno,
				etiquetaRechazar: etiquetaRechazar,
				etiquetaConfirmar: etiquetaConfirmar,
				ocrClient: ocrClient,
			),
		),
	);
}

class RevisionPostOcrScreen extends StatefulWidget {
	const RevisionPostOcrScreen({
		super.key,
		required this.imagenes,
		this.camposOcr,
		this.tramiteOcr,
		this.errorOcr,
		this.mostrarBloqueDatosOcr = false,
		this.ocrServicioNoConfigurado = false,
		this.etiquetaVistaPrevia,
		this.tipoDocumentoAlumno,
		this.etiquetaRechazar = "Sacar foto de nuevo",
		this.etiquetaConfirmar = "Enviar",
		this.ocrClient,
	});

	final List<Uint8List> imagenes;
	final Map<String, dynamic>? camposOcr;
	final String? tramiteOcr;
	final String? errorOcr;
	final bool mostrarBloqueDatosOcr;
	final bool ocrServicioNoConfigurado;
	final String? etiquetaVistaPrevia;
	final String? tipoDocumentoAlumno;
	final String etiquetaRechazar;
	final String etiquetaConfirmar;
	final AidaOcrClient? ocrClient;

	@override
	State<RevisionPostOcrScreen> createState() => _RevisionPostOcrScreenState();
}

class _RevisionPostOcrScreenState extends State<RevisionPostOcrScreen> {
	late final PageController _pageCtrl;
	int _i = 0;
	final Map<String, TextEditingController> _ctrlsEditables = {};
	bool _usaCamposEditablesPorTipo = false;
	Map<String, dynamic>? _camposLocales;
	String? _errorLocal;
	bool _extrayendo = false;

	@override
	void initState() {
		super.initState();
		_pageCtrl = PageController();
		_camposLocales = widget.camposOcr;
		_errorLocal = widget.errorOcr;
		if (widget.mostrarBloqueDatosOcr) {
			final tipo = (widget.tipoDocumentoAlumno ?? "").trim();
			final plantilla = camposEditablesPorTipoDocumentoAlumno[tipo];
			if (plantilla != null && plantilla.isNotEmpty) {
				_usaCamposEditablesPorTipo = true;
				for (final c in plantilla) {
					_ctrlsEditables[c.clave] = TextEditingController(
						text: _valorInicialDesdeMapaOcr(_camposLocales, c.clave),
					);
				}
			}
		}
	}

	static String _valorInicialDesdeMapaOcr(Map<String, dynamic>? m, String clave) {
		if (m == null) {
			return "";
		}
		final v = m[clave];
		if (v is Map) {
			final val = v["value"];
			if (val is String) {
				return val.trim();
			}
			if (val != null) {
				return "$val".trim();
			}
		}
		if (v is String) {
			return v.trim();
		}
		return "";
	}

	Map<String, dynamic>? _construirOcrCamposParaSubir() {
		if (!_usaCamposEditablesPorTipo) {
			return _camposLocales;
		}
		final out = <String, dynamic>{};
		for (final e in _ctrlsEditables.entries) {
			final t = e.value.text.trim();
			if (t.isNotEmpty) {
				out[e.key] = <String, dynamic>{"value": t};
			}
		}
		final prev = _camposLocales;
		if (prev != null) {
			for (final entry in prev.entries) {
				final k = entry.key;
				if (out.containsKey(k)) {
					continue;
				}
				final raw = entry.value;
				if (raw is Map) {
					final val = raw["value"];
					final s = val == null ? "" : "$val".trim();
					if (s.isNotEmpty) {
						out[k] = Map<String, dynamic>.from(Map<Object?, Object?>.from(raw));
					}
				}
			}
		}
		return out.isEmpty ? null : out;
	}

	void _cerrarSubir() {
		final err = _errorLocal;
		Navigator.pop(
			context,
			RevisionPostOcrDecision(
				subir: true,
				ocrCamposReemplazo: _construirOcrCamposParaSubir(),
				ocrErrorFinal: err != null && err.trim().isNotEmpty ? mensajeOcrCortoParaUsuario(err) : null,
			),
		);
	}

	void _cerrarRechazar() {
		Navigator.pop(
			context,
			const RevisionPostOcrDecision(subir: false, reiniciarDesdeEscaneo: true),
		);
	}

	Future<void> _extraerDatosOcrManual() async {
		final client = widget.ocrClient;
		final tramite = widget.tramiteOcr;
		if (client == null || !client.isConfigured || tramite == null || tramite.trim().isEmpty) {
			return;
		}
		if (widget.imagenes.isEmpty) {
			return;
		}
		setState(() {
			_extrayendo = true;
			_errorLocal = null;
		});
		try {
			final data = await client.extract(primeraPaginaJpeg: widget.imagenes.first, tramite: tramite.trim());
			final interp = interpretarRespuestaExtractComoOrientador(data);
			if (!mounted) {
				return;
			}
			setState(() {
				_camposLocales = interp.camposFields;
				_errorLocal = interp.mensajeUsuario != null ? mensajeOcrCortoParaUsuario(interp.mensajeUsuario) : null;
			});
			if (_usaCamposEditablesPorTipo) {
				for (final e in _ctrlsEditables.entries) {
					e.value.text = _valorInicialDesdeMapaOcr(_camposLocales, e.key);
				}
				setState(() {});
			}
		} on DioException catch (e) {
			if (mounted) {
				setState(() {
					_errorLocal = mensajeOcrCortoParaUsuario(mensajeUsuarioOcrFalloRed(e));
				});
			}
		} catch (e) {
			if (mounted) {
				setState(() {
					_errorLocal = mensajeOcrCortoParaUsuario("Error: ${mensajeErrorRedAmigable(e)}");
				});
			}
		} finally {
			if (mounted) {
				setState(() => _extrayendo = false);
			}
		}
	}

	@override
	void dispose() {
		for (final c in _ctrlsEditables.values) {
			c.dispose();
		}
		_pageCtrl.dispose();
		super.dispose();
	}

	void _mostrarVistaPreviaAmpliadaAlumno() {
		final n = widget.imagenes.length;
		if (n == 0) {
			return;
		}
		final ix = _i.clamp(0, n - 1);
		showDialog<void>(
			context: context,
			builder: (ctx) => Dialog(
				insetPadding: const EdgeInsets.all(16),
				child: Column(
					mainAxisSize: MainAxisSize.min,
					children: [
						Padding(
							padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
							child: Row(
								children: [
									Expanded(
										child: Text(
											n > 1 ? "Página ${ix + 1} de $n · zoom con dos dedos" : "Zoom con dos dedos",
											style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
										),
									),
									IconButton(
										onPressed: () => Navigator.pop(ctx),
										icon: const Icon(Icons.close_rounded),
									),
								],
							),
						),
						SizedBox(
							height: MediaQuery.sizeOf(ctx).height * 0.72,
							width: double.maxFinite,
							child: InteractiveViewer(
								minScale: 0.4,
								maxScale: 4,
								child: Image.memory(
									widget.imagenes[ix],
									fit: BoxFit.contain,
								),
							),
						),
					],
				),
			),
		);
	}

	@override
	Widget build(BuildContext context) {
		if (widget.mostrarBloqueDatosOcr) {
			return _buildEstiloAlumnoComoOrientador(context);
		}
		return _buildSoloVistaPreviaOscura(context);
	}

	Widget _buildSoloVistaPreviaOscura(BuildContext context) {
		final n = widget.imagenes.length;

		return Scaffold(
			backgroundColor: Colors.black,
			appBar: AppBar(
				backgroundColor: Colors.black,
				foregroundColor: Colors.white,
				title: const Text("Vista previa", style: TextStyle(fontWeight: FontWeight.w800)),
				leading: IconButton(
					icon: const Icon(Icons.close_rounded),
					onPressed: () => Navigator.pop(context),
					tooltip: "Cerrar",
				),
			),
			body: Column(
				children: [
					if (n > 1)
						Padding(
							padding: const EdgeInsets.only(top: 8),
							child: Text(
								"Página ${_i + 1} de $n · desliza",
								style: const TextStyle(color: Colors.white70, fontSize: 13),
							),
						),
					Expanded(
						child: PageView.builder(
							controller: _pageCtrl,
							itemCount: n,
							onPageChanged: (ix) => setState(() => _i = ix),
							itemBuilder: (ctx, ix) {
								return InteractiveViewer(
									minScale: 0.5,
									maxScale: 4,
									child: Center(
										child: Image.memory(widget.imagenes[ix], fit: BoxFit.contain),
									),
								);
							},
						),
					),
					SafeArea(
						top: false,
						child: Padding(
							padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
							child: Column(
								crossAxisAlignment: CrossAxisAlignment.stretch,
								children: [
									OutlinedButton(
										onPressed: _cerrarRechazar,
										style: OutlinedButton.styleFrom(
											foregroundColor: Colors.white,
											side: const BorderSide(color: Colors.white54),
											padding: const EdgeInsets.symmetric(vertical: 14),
										),
										child: Text(widget.etiquetaRechazar),
									),
									const SizedBox(height: 10),
									FilledButton(
										onPressed: () => Navigator.pop(
											context,
											const RevisionPostOcrDecision(
												subir: true,
												reiniciarDesdeEscaneo: false,
											),
										),
										style: FilledButton.styleFrom(
											backgroundColor: AidaColors.violeta600,
											padding: const EdgeInsets.symmetric(vertical: 14),
										),
										child: Text(widget.etiquetaConfirmar),
									),
								],
							),
						),
					),
				],
			),
		);
	}

	Widget _buildEstiloAlumnoComoOrientador(BuildContext context) {
		final n = widget.imagenes.length;
		final clavesOrdenadas = (_camposLocales?.keys.toList() ?? [])..sort();
		final plantilla = widget.tipoDocumentoAlumno != null
			? camposEditablesPorTipoDocumentoAlumno[widget.tipoDocumentoAlumno!.trim()]
			: null;
		final tituloDoc = (widget.etiquetaVistaPrevia ?? "").trim();
		final puedeExtraerManual = widget.mostrarBloqueDatosOcr &&
				widget.ocrClient != null &&
				widget.ocrClient!.isConfigured &&
				widget.tramiteOcr != null &&
				widget.tramiteOcr!.trim().isNotEmpty;

		return Scaffold(
			backgroundColor: AidaColors.fondoClaro,
			appBar: AppBar(
				title: const Text("Vista previa", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
				leading: IconButton(
					icon: const Icon(Icons.close_rounded),
					onPressed: () => Navigator.pop(context),
					tooltip: "Cerrar",
				),
			),
			body: Column(
				crossAxisAlignment: CrossAxisAlignment.stretch,
				children: [
					Expanded(
						child: SingleChildScrollView(
							padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
							child: Column(
								crossAxisAlignment: CrossAxisAlignment.stretch,
								children: [
									if (tituloDoc.isNotEmpty)
										Padding(
											padding: const EdgeInsets.only(bottom: 4),
											child: Text(
												tituloDoc,
												textAlign: TextAlign.center,
												style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
											),
										),
									Text(
										n > 1 ? "Página ${_i + 1} de $n · desliza la miniatura" : "Revisa la imagen",
										textAlign: TextAlign.center,
										style: const TextStyle(color: AidaColors.textoSecundario, fontSize: 12),
									),
									const SizedBox(height: 8),
									Material(
										color: Colors.black12,
										borderRadius: BorderRadius.circular(12),
										child: InkWell(
											onTap: _mostrarVistaPreviaAmpliadaAlumno,
											borderRadius: BorderRadius.circular(12),
											child: Container(
												height: 220,
												decoration: BoxDecoration(
													border: Border.all(color: AidaColors.borde),
													borderRadius: BorderRadius.circular(12),
												),
												clipBehavior: Clip.antiAlias,
												alignment: Alignment.center,
												child: Stack(
													alignment: Alignment.bottomCenter,
													children: [
														PageView.builder(
															controller: _pageCtrl,
															itemCount: n,
															onPageChanged: (ix) => setState(() => _i = ix),
															itemBuilder: (ctx, ix) {
																return Image.memory(
																	widget.imagenes[ix],
																	fit: BoxFit.contain,
																);
															},
														),
														Container(
															width: double.infinity,
															padding: const EdgeInsets.symmetric(vertical: 6),
															color: Colors.black54,
															child: const Text(
																"Toca para ampliar",
																textAlign: TextAlign.center,
																style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
															),
														),
													],
												),
											),
										),
									),
									const SizedBox(height: 14),
									Container(
										width: double.infinity,
										padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
										decoration: BoxDecoration(
											color: Colors.white,
											borderRadius: BorderRadius.circular(12),
											border: Border.all(color: AidaColors.borde),
										),
										child: Column(
											crossAxisAlignment: CrossAxisAlignment.stretch,
											children: [
												Text(
													widget.tramiteOcr != null && widget.tramiteOcr!.isNotEmpty
														? "Datos (${widget.tramiteOcr})"
														: "Datos",
													style: const TextStyle(
														color: AidaColors.textoPrincipal,
														fontWeight: FontWeight.w700,
														fontSize: 14,
													),
												),
												const SizedBox(height: 8),
												if (puedeExtraerManual)
													Padding(
														padding: const EdgeInsets.only(bottom: 10),
														child: OutlinedButton(
															onPressed: _extrayendo ? null : () => _extraerDatosOcrManual(),
															style: OutlinedButton.styleFrom(
																foregroundColor: AidaColors.violeta600,
																side: const BorderSide(color: AidaColors.violeta600),
																padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
															),
															child: Text(_extrayendo ? "Extrayendo…" : "Extraer datos (OCR)"),
														),
													),
												if (widget.ocrServicioNoConfigurado)
													Padding(
														padding: const EdgeInsets.only(bottom: 8),
														child: Text(
															"OCR no configurado: el archivo se sube sin lectura automática.",
															style: TextStyle(color: Colors.blue.shade700, fontSize: 13),
														),
													),
												if (_errorLocal != null && _errorLocal!.trim().isNotEmpty)
													Padding(
														padding: const EdgeInsets.only(bottom: 8),
														child: Text(
															_errorLocal!,
															style: TextStyle(color: Colors.orange.shade800, fontSize: 13),
														),
													),
												if (_usaCamposEditablesPorTipo &&
													_errorLocal != null &&
													_errorLocal!.trim().isNotEmpty)
													const Padding(
														padding: EdgeInsets.only(bottom: 8),
														child: Text(
															"Puedes corregir abajo y subir.",
															style: TextStyle(color: AidaColors.textoSecundario, fontSize: 12),
														),
													),
												if (_usaCamposEditablesPorTipo && plantilla != null) ...[
													...plantilla.map((c) {
														final ctrl = _ctrlsEditables[c.clave];
														if (ctrl == null) {
															return const SizedBox.shrink();
														}
														final multilinea = c.clave == "direccion";
														return Padding(
															padding: const EdgeInsets.only(bottom: 10),
															child: Column(
																crossAxisAlignment: CrossAxisAlignment.start,
																children: [
																	Text(
																		c.etiqueta,
																		style: const TextStyle(
																			color: AidaColors.textoSecundario,
																			fontSize: 11,
																			fontWeight: FontWeight.w600,
																		),
																	),
																	const SizedBox(height: 4),
																	TextField(
																		controller: ctrl,
																		maxLines: multilinea ? 3 : 1,
																		decoration: InputDecoration(
																			filled: true,
																			fillColor: const Color(0xFFF8FAFC),
																			border: OutlineInputBorder(
																				borderRadius: BorderRadius.circular(8),
																				borderSide: const BorderSide(color: AidaColors.borde),
																			),
																			enabledBorder: OutlineInputBorder(
																				borderRadius: BorderRadius.circular(8),
																				borderSide: const BorderSide(color: AidaColors.borde),
																			),
																			isDense: true,
																			contentPadding: const EdgeInsets.symmetric(
																				horizontal: 12,
																				vertical: 10,
																			),
																		),
																		style: const TextStyle(
																			color: AidaColors.textoPrincipal,
																			fontSize: 14,
																		),
																	),
																],
															),
														);
													}),
												] else ...[
													if (clavesOrdenadas.isEmpty &&
														(_errorLocal == null || _errorLocal!.trim().isEmpty) &&
														!widget.ocrServicioNoConfigurado &&
														puedeExtraerManual)
														const Text(
															"Pulsa «Extraer datos (OCR)» o sube sin datos.",
															style: TextStyle(color: AidaColors.textoSecundario, fontSize: 13),
														),
													if (clavesOrdenadas.isEmpty &&
														(_errorLocal == null || _errorLocal!.trim().isEmpty) &&
														!widget.ocrServicioNoConfigurado &&
														!puedeExtraerManual)
														const Text(
															"Sin lectura automática. Puedes subir el archivo.",
															style: TextStyle(color: AidaColors.textoSecundario, fontSize: 13),
														),
													...clavesOrdenadas.map((k) {
														final texto = _textoValorCampoOcr(_camposLocales![k]);
														return Padding(
															padding: const EdgeInsets.only(bottom: 8),
															child: Column(
																crossAxisAlignment: CrossAxisAlignment.start,
																children: [
																	Text(
																		_etiquetaClaveCampo(k),
																		style: const TextStyle(
																			color: AidaColors.textoSecundario,
																			fontSize: 11,
																			fontWeight: FontWeight.w600,
																		),
																	),
																	const SizedBox(height: 2),
																	Text(
																		texto,
																		style: const TextStyle(color: AidaColors.textoPrincipal, fontSize: 14),
																	),
																],
															),
														);
													}),
												],
											],
										),
									),
								],
							),
						),
					),
					SafeArea(
						top: false,
						child: Padding(
							padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
							child: Column(
								crossAxisAlignment: CrossAxisAlignment.stretch,
								children: [
									OutlinedButton(
										onPressed: _cerrarRechazar,
										style: OutlinedButton.styleFrom(
											foregroundColor: AidaColors.textoPrincipal,
											side: const BorderSide(color: AidaColors.borde),
											padding: const EdgeInsets.symmetric(vertical: 14),
										),
										child: Text(widget.etiquetaRechazar),
									),
									const SizedBox(height: 10),
									FilledButton(
										onPressed: _cerrarSubir,
										style: FilledButton.styleFrom(
											backgroundColor: AidaColors.violeta600,
											padding: const EdgeInsets.symmetric(vertical: 14),
										),
										child: Text(widget.etiquetaConfirmar),
									),
								],
							),
						),
					),
				],
			),
		);
	}
}
