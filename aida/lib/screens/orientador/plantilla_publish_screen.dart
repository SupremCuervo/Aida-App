import "dart:typed_data";

import "package:flutter/material.dart";

import "../../core/mensaje_error_red.dart";
import "../../services/orientador_api.dart";
import "../../theme/aida_theme.dart";

/// Botón / vista alineados con morado del panel orientador.
const Color _moradoClaro = Color(0xFFEDE9FE);
const Color _moradoBorde = Color(0xFF7C3AED);
const Color _moradoTexto = Color(0xFF5B21B6);

class PlantillaPublishScreen extends StatefulWidget {
	const PlantillaPublishScreen({
		super.key,
		required this.orientadorApi,
		required this.pdfBytes,
		required this.nombreSugerido,
		required this.primeraPaginaJpeg,
	});

	final OrientadorApi orientadorApi;
	final Uint8List pdfBytes;
	final String nombreSugerido;
	/// Primera página del PDF para vista breve centrada.
	final Uint8List primeraPaginaJpeg;

	@override
	State<PlantillaPublishScreen> createState() => _PlantillaPublishScreenState();
}

class _PlantillaPublishScreenState extends State<PlantillaPublishScreen> {
	bool _guardando = false;
	String? _error;

	Future<void> _guardar() async {
		setState(() {
			_error = null;
			_guardando = true;
		});
		try {
			var titulo = widget.nombreSugerido.replaceAll(RegExp(r"\.pdf$", caseSensitive: false), "").trim();
			if (titulo.isEmpty) {
				titulo = "Plantilla escaneada";
			}
			await widget.orientadorApi.publicarPlantilla(
				titulo: titulo,
				pdfBytes: widget.pdfBytes,
				nombreArchivo: widget.nombreSugerido,
			);
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(
					const SnackBar(
						content: Text(
							"Plantilla enviada a la web correctamente.",
						),
					),
				);
				Navigator.pop(context);
			}
		} catch (e) {
			setState(() => _error = mensajeErrorRedAmigable(e));
		} finally {
			if (mounted) {
				setState(() => _guardando = false);
			}
		}
	}

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			appBar: AppBar(
				title: const Text("Publicar plantilla", style: TextStyle(fontWeight: FontWeight.w800)),
			),
			body: Padding(
				padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
				child: Column(
					crossAxisAlignment: CrossAxisAlignment.stretch,
					children: [
						const Text(
							"La plantilla se enviará directamente a la web sin campos adicionales.",
							style: TextStyle(fontSize: 13, color: AidaColors.textoSecundario),
						),
						if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
						const SizedBox(height: 12),
						const Text(
							"Vista de la primera página",
							textAlign: TextAlign.center,
							style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AidaColors.textoSecundario),
						),
						const SizedBox(height: 8),
						Expanded(
							child: Center(
								child: LayoutBuilder(
									builder: (context, c) {
										final maxH = (c.maxHeight - 8).clamp(120.0, 520.0);
										final maxW = c.maxWidth;
										return ConstrainedBox(
											constraints: BoxConstraints(maxHeight: maxH, maxWidth: maxW),
											child: DecoratedBox(
												decoration: BoxDecoration(
													color: Colors.white,
													borderRadius: BorderRadius.circular(14),
													border: Border.all(color: _moradoBorde, width: 1.4),
													boxShadow: [
														BoxShadow(
															color: Colors.black.withOpacity(0.08),
															blurRadius: 12,
															offset: const Offset(0, 4),
														),
													],
												),
												child: ClipRRect(
													borderRadius: BorderRadius.circular(12.5),
													child: InteractiveViewer(
														minScale: 0.5,
														maxScale: 3,
														child: Image.memory(
															widget.primeraPaginaJpeg,
															fit: BoxFit.contain,
															gaplessPlayback: true,
														),
													),
												),
											),
										);
									},
								),
							),
						),
						const SizedBox(height: 16),
						FilledButton.icon(
							onPressed: _guardando ? null : _guardar,
							style: FilledButton.styleFrom(
								backgroundColor: _moradoClaro,
								foregroundColor: _moradoTexto,
								elevation: 0,
								padding: const EdgeInsets.symmetric(vertical: 16),
								side: const BorderSide(color: _moradoBorde, width: 1.8),
								shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
							),
							icon: _guardando
								? SizedBox(
										height: 22,
										width: 22,
										child: CircularProgressIndicator(strokeWidth: 2, color: _moradoTexto),
									)
								: const Icon(Icons.cloud_upload_outlined),
							label: Text(_guardando ? "Enviando..." : "Enviar plantilla a la web"),
						),
					],
				),
			),
		);
	}
}
