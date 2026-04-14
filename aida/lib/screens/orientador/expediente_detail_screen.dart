import "dart:io";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:open_filex/open_filex.dart";
import "package:path_provider/path_provider.dart";

import "../../core/mensaje_error_red.dart";
import "../../services/document_scanner_pages.dart";
import "../../services/ocr/aida_ocr_client.dart";
import "../../services/orientador_api.dart";
import "../../theme/aida_theme.dart";
import "pdf_compose_screen.dart";

class ExpedienteDetailScreen extends StatefulWidget {
	const ExpedienteDetailScreen({
		super.key,
		required this.orientadorApi,
		required this.ocrClient,
		required this.cuentaId,
		required this.resumenNombre,
		required this.resumenSub,
	});

	final OrientadorApi orientadorApi;
	final AidaOcrClient ocrClient;
	final String cuentaId;
	final String resumenNombre;
	final String resumenSub;

	@override
	State<ExpedienteDetailScreen> createState() => _ExpedienteDetailScreenState();
}

class _ExpedienteDetailScreenState extends State<ExpedienteDetailScreen> {
	ExpedienteDetalle? _det;
	bool _cargando = true;
	String? _error;

	@override
	void initState() {
		super.initState();
		_cargar();
	}

	Future<void> _cargar() async {
		setState(() {
			_cargando = true;
			_error = null;
		});
		try {
			final d = await widget.orientadorApi.expedientePorCuenta(widget.cuentaId);
			if (mounted) {
				setState(() {
					_det = d;
					_cargando = false;
				});
			}
		} catch (e) {
			if (mounted) {
				setState(() {
					_error = mensajeErrorRedAmigable(e);
					_cargando = false;
				});
			}
		}
	}

	Future<void> _abrirBytes(
		Uint8List bytes,
		String nombre, {
		String type = "application/pdf",
	}) async {
		final dir = await getTemporaryDirectory();
		final seguro = nombre.replaceAll(RegExp(r'[/\\?%*:|"<>]'), "_").trim();
		final nom = seguro.isEmpty ? "documento.pdf" : seguro;
		final f = File("${dir.path}/$nom");
		await f.writeAsBytes(bytes, flush: true);
		await OpenFilex.open(f.path, type: type);
	}

	Future<void> _descargarTodo() async {
		try {
			final z = await widget.orientadorApi.descargarExpedienteZip(widget.cuentaId);
			final rn = widget.resumenNombre.replaceAll(RegExp(r"\s+"), "_");
			final slug = rn.length > 24 ? rn.substring(0, 24) : rn;
			await _abrirBytes(z, "expediente_$slug.zip", type: "application/zip");
		} catch (e) {
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(
					SnackBar(content: Text(mensajeErrorRedAmigable(e))),
				);
			}
		}
	}

	Future<void> _masArchivo() async {
		final salida = await escanearPaginasConOcrPrepare(context, widget.ocrClient);
		if (!mounted || salida == null || salida.imagenes.isEmpty) {
			return;
		}
		final paginasFinal = salida.imagenes;
		await Navigator.push<void>(
			context,
			MaterialPageRoute(
				builder: (_) => PdfComposeScreen(
					orientadorApi: widget.orientadorApi,
					ocrClient: widget.ocrClient,
					jpegsIniciales: paginasFinal,
					esPlantilla: false,
					cuentaIdPreupload: widget.cuentaId,
				),
			),
		);
		if (mounted) {
			await _cargar();
		}
	}

	String _textoEstado(String estado) {
		switch (estado) {
			case "validado":
				return "Aceptado";
			case "rechazado":
				return "Rechazado";
			case "pendiente_revision_manual":
				return "Subido";
			case "pendiente_carga":
				return "Pendiente";
			default:
				return estado;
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

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			appBar: AppBar(
				title: Text(
					widget.resumenNombre,
					style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
					overflow: TextOverflow.ellipsis,
				),
			),
			body: _cargando
				? const Center(child: CircularProgressIndicator())
				: _error != null
				? Center(child: Text(_error!))
				: Column(
					crossAxisAlignment: CrossAxisAlignment.stretch,
					children: [
						Padding(
							padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
							child: Text(
								widget.resumenSub,
								textAlign: TextAlign.center,
								style: const TextStyle(fontSize: 13, color: AidaColors.textoSecundario),
							),
						),
						Expanded(
							child: GridView.builder(
								padding: const EdgeInsets.all(12),
								gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
									crossAxisCount: 2,
									childAspectRatio: 0.72,
									crossAxisSpacing: 10,
									mainAxisSpacing: 10,
								),
								itemCount: (_det == null) ? 0 : _det!.documentos.length + _det!.documentosExtras.length,
								itemBuilder: (ctx, i) {
									final base = [..._det!.documentos, ..._det!.documentosExtras];
									final d = base[i];
									return Card(
										child: Padding(
											padding: const EdgeInsets.all(8),
											child: Column(
												children: [
													const Icon(Icons.picture_as_pdf, size: 40),
													const SizedBox(height: 6),
													Expanded(
														child: Text(
															d.etiqueta,
															textAlign: TextAlign.center,
															maxLines: 3,
															overflow: TextOverflow.ellipsis,
															style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
														),
													),
													Container(
														padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
														decoration: BoxDecoration(
															color: _colorEstado(d.estado).withOpacity(0.12),
															borderRadius: BorderRadius.circular(20),
														),
														child: Text(
															_textoEstado(d.estado),
															style: TextStyle(fontSize: 10, color: _colorEstado(d.estado), fontWeight: FontWeight.w700),
														),
													),
													const SizedBox(height: 6),
													Row(
														mainAxisAlignment: MainAxisAlignment.center,
														children: [
															IconButton(
																icon: const Icon(Icons.visibility_outlined, size: 20),
																onPressed: !d.puedeDescargar
																	? null
																	: () async {
																			try {
																				final b = await widget.orientadorApi.descargarDocumento(
																					cuentaId: widget.cuentaId,
																					tipo: d.tipo,
																					inline: true,
																				);
																				if (context.mounted) {
																					await _abrirBytes(b, "vista_${d.tipo}.pdf");
																				}
																			} catch (e) {
																				if (context.mounted) {
																					ScaffoldMessenger.of(context).showSnackBar(
																						SnackBar(content: Text(mensajeErrorRedAmigable(e))),
																					);
																				}
																			}
																		},
															),
															IconButton(
																icon: const Icon(Icons.download_outlined, size: 20),
																onPressed: !d.puedeDescargar
																	? null
																	: () async {
																			try {
																				final b = await widget.orientadorApi.descargarDocumento(
																					cuentaId: widget.cuentaId,
																					tipo: d.tipo,
																				);
																				if (context.mounted) {
																					await _abrirBytes(b, "${d.etiqueta}.pdf");
																				}
																			} catch (e) {
																				if (context.mounted) {
																					ScaffoldMessenger.of(context).showSnackBar(
																						SnackBar(content: Text(mensajeErrorRedAmigable(e))),
																					);
																				}
																			}
																		},
															),
															if (d.puedeEliminarOrientador)
																IconButton(
																	icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
																	onPressed: () async {
																		final ok = await showDialog<bool>(
																			context: context,
																			builder: (x) => AlertDialog(
																				title: const Text("Eliminar documento"),
																				content: Text("¿Eliminar «${d.etiqueta}»?"),
																				actions: [
																					TextButton(onPressed: () => Navigator.pop(x, false), child: const Text("No")),
																					FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text("Sí")),
																				],
																			),
																		);
																		if (ok != true || !context.mounted) {
																			return;
																		}
																		try {
																			await widget.orientadorApi.eliminarAdjunto(
																				cuentaId: widget.cuentaId,
																				tipoDocumento: d.tipo,
																			);
																			await _cargar();
																		} catch (e) {
																			if (context.mounted) {
																				ScaffoldMessenger.of(context).showSnackBar(
																					SnackBar(content: Text(mensajeErrorRedAmigable(e))),
																				);
																			}
																		}
																	},
																),
														],
													),
												],
											),
										),
									);
								},
							),
						),
						Padding(
							padding: const EdgeInsets.all(12),
							child: Row(
								children: [
									Expanded(
										child: FilledButton.icon(
											style: FilledButton.styleFrom(backgroundColor: AidaColors.botonGrisOscuro),
											onPressed: _descargarTodo,
											icon: const Icon(Icons.downloading_rounded),
											label: const Text("Descargar todo"),
										),
									),
									const SizedBox(width: 10),
									Expanded(
										child: FilledButton.icon(
											style: FilledButton.styleFrom(backgroundColor: AidaColors.azul600),
											onPressed: _masArchivo,
											icon: const Icon(Icons.add),
											label: const Text("Agregar archivo"),
										),
									),
								],
							),
						),
					],
				),
		);
	}
}
