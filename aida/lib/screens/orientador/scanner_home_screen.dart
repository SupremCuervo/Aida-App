import "package:flutter/material.dart";

import "../../services/document_scanner_pages.dart";
import "../../services/ocr/aida_ocr_client.dart";
import "../../services/orientador_api.dart";
import "../../theme/aida_theme.dart";
import "pdf_compose_screen.dart";

class ScannerHomeScreen extends StatelessWidget {
	const ScannerHomeScreen({super.key, required this.orientadorApi, required this.ocrClient});

	final OrientadorApi orientadorApi;
	final AidaOcrClient ocrClient;

	Future<void> _abrirFlujoPdf(BuildContext context, {required bool esPlantilla}) async {
		final salida = await escanearPaginasConOcrPrepare(context, ocrClient);
		if (!context.mounted) {
			return;
		}
		if (salida == null || salida.imagenes.isEmpty) {
			return;
		}
		final listaPaginas = salida.imagenes;
		await Navigator.push<void>(
			context,
			MaterialPageRoute(
				builder: (_) => PdfComposeScreen(
					orientadorApi: orientadorApi,
					ocrClient: ocrClient,
					jpegsIniciales: listaPaginas,
					esPlantilla: esPlantilla,
				),
			),
		);
	}

	@override
	Widget build(BuildContext context) {
		return LayoutBuilder(
			builder: (context, c) {
				final ancho = c.maxWidth - 40;
				final lado = ancho.clamp(200.0, 320.0);
				return SingleChildScrollView(
					padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
					child: Column(
						mainAxisAlignment: MainAxisAlignment.center,
						crossAxisAlignment: CrossAxisAlignment.center,
						children: [
							const Text(
								"Escaneo de documento",
								textAlign: TextAlign.center,
								style: TextStyle(
									fontSize: 20,
									fontWeight: FontWeight.w800,
									color: AidaColors.textoPrincipal,
								),
							),
							const SizedBox(height: 28),
							Center(
								child: _botonCuadrado(
									lado: lado,
									titulo: "Escanear y crear archivo PDF",
									colorBorde: AidaColors.violeta600,
									sombra: const Color(0xFFE9D5FF),
									icono: Icons.document_scanner_outlined,
									onTap: () => _abrirFlujoPdf(context, esPlantilla: false),
								),
							),
							const SizedBox(height: 22),
							Center(
								child: _botonCuadrado(
									lado: lado,
									titulo: "Escanear y crear plantilla",
									colorBorde: AidaColors.azul600,
									sombra: const Color(0xFFBFDBFE),
									icono: Icons.description_outlined,
									onTap: () => _abrirFlujoPdf(context, esPlantilla: true),
								),
							),
						],
					),
				);
			},
		);
	}

	static Widget _botonCuadrado({
		required double lado,
		required String titulo,
		required Color colorBorde,
		required Color sombra,
		required IconData icono,
		required VoidCallback onTap,
	}) {
		return Material(
			elevation: 6,
			shadowColor: colorBorde.withOpacity(0.2),
			borderRadius: BorderRadius.circular(20),
			color: Colors.white,
			child: InkWell(
				borderRadius: BorderRadius.circular(20),
				onTap: onTap,
				child: SizedBox(
					width: lado,
					height: lado,
					child: DecoratedBox(
						decoration: BoxDecoration(
							borderRadius: BorderRadius.circular(20),
							border: Border.all(color: colorBorde, width: 3),
							boxShadow: [
								BoxShadow(
									color: sombra,
									offset: const Offset(0, 6),
									blurRadius: 0,
								),
							],
						),
						child: Padding(
							padding: const EdgeInsets.all(14),
							child: Column(
								mainAxisAlignment: MainAxisAlignment.center,
								children: [
									Icon(icono, size: lado * 0.28, color: colorBorde),
									const SizedBox(height: 12),
									Text(
										titulo,
										textAlign: TextAlign.center,
										maxLines: 3,
										overflow: TextOverflow.ellipsis,
										style: const TextStyle(
											fontSize: 15,
											fontWeight: FontWeight.w800,
											height: 1.2,
											color: AidaColors.textoPrincipal,
										),
									),
								],
							),
						),
					),
				),
			),
		);
	}
}
