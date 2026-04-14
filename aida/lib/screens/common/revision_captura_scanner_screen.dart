import "dart:typed_data";

import "package:flutter/material.dart";

import "../../theme/aida_theme.dart";

/// Resultado de la pantalla de revisión tras el escáner.
enum ResultadoRevisionCaptura {
	/// Volver a abrir el escáner para esta página.
	repetir,

	/// Aceptar esta imagen y seguir el flujo (OCR / más páginas).
	enviar,
}

/// Muestra la imagen capturada y dos acciones claras.
Future<ResultadoRevisionCaptura?> mostrarRevisionCapturaScanner(
	BuildContext context,
	Uint8List jpegBytes, {
	String etiquetaContinuar = "Enviar",
}) {
	return Navigator.push<ResultadoRevisionCaptura>(
		context,
		MaterialPageRoute(
			fullscreenDialog: true,
			builder: (ctx) => _RevisionCapturaBody(jpegBytes: jpegBytes, etiquetaContinuar: etiquetaContinuar),
		),
	);
}

class _RevisionCapturaBody extends StatelessWidget {
	const _RevisionCapturaBody({required this.jpegBytes, required this.etiquetaContinuar});

	final Uint8List jpegBytes;
	final String etiquetaContinuar;

	@override
	Widget build(BuildContext context) {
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
					Expanded(
						child: InteractiveViewer(
							minScale: 0.6,
							maxScale: 4,
							child: Center(
								child: Image.memory(jpegBytes, fit: BoxFit.contain),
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
										onPressed: () => Navigator.pop(context, ResultadoRevisionCaptura.repetir),
										style: OutlinedButton.styleFrom(
											foregroundColor: Colors.white,
											side: const BorderSide(color: Colors.white54),
											padding: const EdgeInsets.symmetric(vertical: 14),
										),
										child: const Text("Sacar foto de nuevo"),
									),
									const SizedBox(height: 10),
									FilledButton(
										onPressed: () => Navigator.pop(context, ResultadoRevisionCaptura.enviar),
										style: FilledButton.styleFrom(
											backgroundColor: AidaColors.violeta600,
											padding: const EdgeInsets.symmetric(vertical: 14),
										),
										child: Text(etiquetaContinuar),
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
