import "dart:typed_data";

import "package:flutter/material.dart";
import "package:uuid/uuid.dart";

import "../../core/mensaje_error_red.dart";
import "../../services/ocr/aida_ocr_client.dart";
import "../../services/orientador_api.dart";
import "../../services/pdf_from_jpegs.dart";
import "../../theme/aida_theme.dart";
import "plantilla_publish_screen.dart";
import "upload_expediente_screen.dart";

class _PaginaEdicion {
	_PaginaEdicion({required this.id, required this.bytes});

	final String id;
	final Uint8List bytes;
}

class PdfComposeScreen extends StatefulWidget {
	const PdfComposeScreen({
		super.key,
		required this.orientadorApi,
		required this.ocrClient,
		required this.jpegsIniciales,
		required this.esPlantilla,
		this.cuentaIdPreupload,
		this.padronIdPreupload,
	});

	final OrientadorApi orientadorApi;
	final AidaOcrClient ocrClient;
	final List<Uint8List> jpegsIniciales;
	final bool esPlantilla;
	final String? cuentaIdPreupload;
	final String? padronIdPreupload;

	@override
	State<PdfComposeScreen> createState() => _PdfComposeScreenState();
}

class _PdfComposeScreenState extends State<PdfComposeScreen> {
	final _nombre = TextEditingController();
	final Uuid _uuid = const Uuid();
	late List<_PaginaEdicion> _paginas;
	bool _creando = false;
	String? _error;

	@override
	void initState() {
		super.initState();
		_paginas = widget.jpegsIniciales
			.map((b) => _PaginaEdicion(id: _uuid.v4(), bytes: b))
			.toList();
	}

	@override
	void dispose() {
		_nombre.dispose();
		super.dispose();
	}

	void _eliminar(String id) {
		setState(() => _paginas.removeWhere((p) => p.id == id));
	}

	void _mover(String id, int delta) {
		final i = _paginas.indexWhere((p) => p.id == id);
		final j = i + delta;
		if (i < 0 || j < 0 || j >= _paginas.length) {
			return;
		}
		setState(() {
			final t = _paginas[i];
			_paginas[i] = _paginas[j];
			_paginas[j] = t;
		});
	}

	Future<void> _crearPdf() async {
		final n = _nombre.text.trim();
		if (n.isEmpty) {
			setState(() => _error = "Escribe un nombre para el archivo.");
			return;
		}
		if (_paginas.isEmpty) {
			setState(() => _error = "Agrega al menos una página.");
			return;
		}
		setState(() {
			_error = null;
			_creando = true;
		});
		try {
			final jpegs = _paginas.map((p) => p.bytes).toList();
			final pdfBytes = await jpegsAPdf(jpegs);
			final nombreArchivo = n.toLowerCase().endsWith(".pdf") ? n : "$n.pdf";
			if (!mounted) {
				return;
			}
			if (widget.esPlantilla) {
				await Navigator.pushReplacement<void, void>(
					context,
					MaterialPageRoute<void>(
						builder: (_) => PlantillaPublishScreen(
							orientadorApi: widget.orientadorApi,
							pdfBytes: pdfBytes,
							nombreSugerido: nombreArchivo,
							primeraPaginaJpeg: jpegs.first,
						),
					),
				);
			} else {
				if (!mounted) {
					return;
				}
				await Navigator.pushReplacement<void, void>(
					context,
					MaterialPageRoute<void>(
						builder: (_) => UploadExpedienteScreen(
							orientadorApi: widget.orientadorApi,
							ocrClient: widget.ocrClient,
							pdfBytes: pdfBytes,
							nombreArchivo: nombreArchivo,
							primeraPaginaJpeg: jpegs.first,
							cuentaIdPreseleccionado: widget.cuentaIdPreupload,
							padronIdPreseleccionado: widget.padronIdPreupload,
						),
					),
				);
			}
		} catch (e) {
			setState(() => _error = "No se pudo generar el PDF: ${mensajeErrorRedAmigable(e)}");
		} finally {
			if (mounted) {
				setState(() => _creando = false);
			}
		}
	}

	void _verAmpliado(Uint8List bytes) {
		showDialog<void>(
			context: context,
			builder: (ctx) => Dialog(
				child: InteractiveViewer(
					minScale: 0.5,
					maxScale: 4,
					child: Image.memory(bytes, fit: BoxFit.contain),
				),
			),
		);
	}

	@override
	Widget build(BuildContext context) {
		return PopScope(
			canPop: !_creando,
			child: Stack(
				fit: StackFit.expand,
				children: [
					Scaffold(
			appBar: AppBar(
				leading: IconButton(
					icon: const Icon(Icons.arrow_back_rounded),
					onPressed: _creando ? null : () => Navigator.pop(context),
				),
				title: const Text("Crear Archivo PDF", style: TextStyle(fontWeight: FontWeight.w800)),
			),
			body: Column(
				crossAxisAlignment: CrossAxisAlignment.stretch,
				children: [
					Padding(
						padding: const EdgeInsets.all(16),
						child: Row(
							children: [
								const Text("Nombre:", style: TextStyle(fontWeight: FontWeight.w700)),
								const SizedBox(width: 8),
								Expanded(
									child: TextField(
										controller: _nombre,
										decoration: const InputDecoration(
											hintText: "Ej. Acta escaneada",
											isDense: true,
										),
									),
								),
							],
						),
					),
					if (_error != null)
						Padding(
							padding: const EdgeInsets.symmetric(horizontal: 16),
							child: Text(_error!, style: const TextStyle(color: Colors.red)),
						),
					Expanded(
						child: GridView.builder(
							padding: const EdgeInsets.all(16),
							gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
								crossAxisCount: 2,
								mainAxisSpacing: 12,
								crossAxisSpacing: 12,
								childAspectRatio: 0.85,
							),
							itemCount: _paginas.length,
							itemBuilder: (ctx, i) {
								final p = _paginas[i];
								return Card(
									elevation: 2,
									child: Stack(
										children: [
											Positioned.fill(
												child: Padding(
													padding: const EdgeInsets.all(28),
													child: Image.memory(p.bytes, fit: BoxFit.contain),
												),
											),
											Positioned(
												top: 4,
												left: 4,
												child: IconButton(
													icon: const Icon(Icons.swap_vert, size: 20),
													tooltip: "Mover",
													onPressed: () => _mover(p.id, -1),
													style: IconButton.styleFrom(
														backgroundColor: Colors.white70,
														padding: const EdgeInsets.all(4),
														minimumSize: const Size(32, 32),
													),
												),
											),
											Positioned(
												top: 4,
												right: 4,
												child: IconButton(
													icon: const Icon(Icons.open_in_full, size: 20),
													tooltip: "Ampliar",
													onPressed: () => _verAmpliado(p.bytes),
													style: IconButton.styleFrom(
														backgroundColor: Colors.white70,
														padding: const EdgeInsets.all(4),
														minimumSize: const Size(32, 32),
													),
												),
											),
											Positioned(
												bottom: 4,
												right: 4,
												child: IconButton(
													icon: const Icon(Icons.delete_outline, size: 20),
													color: Colors.red,
													tooltip: "Quitar",
													onPressed: () => _eliminar(p.id),
													style: IconButton.styleFrom(
														backgroundColor: Colors.white70,
														padding: const EdgeInsets.all(4),
														minimumSize: const Size(32, 32),
													),
												),
											),
											Positioned(
												bottom: 4,
												left: 4,
												child: IconButton(
													icon: const Icon(Icons.arrow_downward, size: 20),
													tooltip: "Bajar",
													onPressed: () => _mover(p.id, 1),
													style: IconButton.styleFrom(
														backgroundColor: Colors.white70,
														padding: const EdgeInsets.all(4),
														minimumSize: const Size(32, 32),
													),
												),
											),
										],
									),
								);
							},
						),
					),
					Padding(
						padding: const EdgeInsets.all(16),
						child: FilledButton.icon(
							onPressed: _creando ? null : _crearPdf,
							style: FilledButton.styleFrom(
								backgroundColor: AidaColors.botonGrisOscuro,
								padding: const EdgeInsets.symmetric(vertical: 16),
							),
							icon: _creando
								? const SizedBox(
										width: 22,
										height: 22,
										child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
									)
								: const Icon(Icons.picture_as_pdf),
							label: Text(_creando ? "Creando…" : "Crear PDF"),
						),
					),
				],
			),
					),
					if (_creando)
						Positioned.fill(
							child: Material(
								color: Colors.black54,
								child: Center(
									child: ConstrainedBox(
										constraints: const BoxConstraints(maxWidth: 320),
										child: Card(
											elevation: 8,
											child: Padding(
												padding: const EdgeInsets.all(28),
												child: Column(
													mainAxisSize: MainAxisSize.min,
													children: [
														const CircularProgressIndicator(),
														const SizedBox(height: 24),
														const Text(
															"Generando PDF",
															textAlign: TextAlign.center,
															style: TextStyle(
																fontSize: 18,
																fontWeight: FontWeight.w800,
															),
														),
														const SizedBox(height: 12),
														Text(
															widget.ocrClient.isConfigured
																? "Las páginas ya pasaron por OCR al escanear (si la red respondió). Ahora se compactan en un solo archivo; con varias páginas o imágenes grandes puede tardar un poco. Es normal."
																: "Armando el documento a partir de las imágenes. Con varias páginas o archivos grandes puede tardar un poco. Es normal.",
															textAlign: TextAlign.center,
															style: const TextStyle(fontSize: 14, height: 1.35),
														),
													],
												),
											),
										),
									),
								),
							),
						),
				],
			),
		);
	}
}
