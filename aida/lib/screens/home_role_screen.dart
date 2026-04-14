import "package:flutter/material.dart";

import "../core/aida_assets.dart";
import "../theme/aida_theme.dart";
import "../widgets/pie_upt.dart";
import "alumno/alumno_token_screen.dart";
import "orientador/orientador_login_screen.dart";

class HomeRoleScreen extends StatelessWidget {
	const HomeRoleScreen({super.key});

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			body: FondoAida(
				child: Column(
					crossAxisAlignment: CrossAxisAlignment.stretch,
					children: [
						Expanded(
							child: SafeArea(
								bottom: false,
								child: LayoutBuilder(
									builder: (context, constraints) {
										return Center(
											child: SingleChildScrollView(
												padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
												child: ConstrainedBox(
													constraints: BoxConstraints(minWidth: constraints.maxWidth),
													child: Column(
														mainAxisAlignment: MainAxisAlignment.center,
														mainAxisSize: MainAxisSize.min,
														children: [
															Image.asset(
																AidaAssets.logo,
																width: 120,
																height: 120,
																fit: BoxFit.contain,
																filterQuality: FilterQuality.high,
															),
															const SizedBox(height: 20),
															Text(
																"Selecciona tu rol para continuar.",
																textAlign: TextAlign.center,
																style: TextStyle(
																	fontSize: constraints.maxWidth >= 360 ? 20 : 18,
																	fontWeight: FontWeight.bold,
																	color: AidaColors.textoPrincipal.withOpacity(0.92),
																),
															),
															const SizedBox(height: 32),
															LayoutBuilder(
																builder: (context, c2) {
																	final ancho = c2.maxWidth;
																	final dosCols = ancho >= 560;
																	const padH = 56.0;
																	final tamCuadrado = dosCols
																			? ((ancho - 20) / 2 - padH).clamp(220.0, 320.0)
																			: (ancho - padH).clamp(240.0, 320.0);
																	final tarjetas = [
																		_tarjetaRol(
																			context,
																			imagen: AidaAssets.orientador,
																			titulo: "Orientador",
																			ladoImagen: tamCuadrado,
																			onTap: () {
																				Navigator.push<void>(
																					context,
																					MaterialPageRoute<void>(
																						builder: (_) => const OrientadorLoginScreen(),
																					),
																				);
																			},
																		),
																		_tarjetaRol(
																			context,
																			imagen: AidaAssets.alumno,
																			titulo: "Alumno",
																			ladoImagen: tamCuadrado,
																			onTap: () {
																				Navigator.push<void>(
																					context,
																					MaterialPageRoute<void>(
																						builder: (_) => const AlumnoTokenScreen(),
																					),
																				);
																			},
																		),
																	];
																	if (dosCols) {
																		return Row(
																			crossAxisAlignment: CrossAxisAlignment.start,
																			children: [
																				Expanded(child: tarjetas[0]),
																				const SizedBox(width: 20),
																				Expanded(child: tarjetas[1]),
																			],
																		);
																	}
																	return Column(
																		children: [
																			tarjetas[0],
																			const SizedBox(height: 20),
																			tarjetas[1],
																		],
																	);
																},
															),
														],
													),
												),
											),
										);
									},
								),
							),
						),
						const PieUpt(),
					],
				),
			),
		);
	}

	static Widget _tarjetaRol(
		BuildContext context, {
		required String imagen,
		required String titulo,
		required double ladoImagen,
		required VoidCallback onTap,
	}) {
		final lado = ladoImagen;
		return Material(
			elevation: 2,
			shadowColor: Colors.black26,
			borderRadius: BorderRadius.circular(24),
			color: Colors.white,
			child: InkWell(
				borderRadius: BorderRadius.circular(24),
				onTap: onTap,
				child: Container(
					decoration: BoxDecoration(
						borderRadius: BorderRadius.circular(24),
						border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
					),
					padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 28),
					child: Column(
						mainAxisSize: MainAxisSize.min,
						children: [
							SizedBox(
								width: lado,
								height: lado,
								child: ClipRRect(
									borderRadius: BorderRadius.circular(18),
									child: DecoratedBox(
										decoration: BoxDecoration(
											border: Border.all(color: const Color(0xFFE2E8F0)),
											borderRadius: BorderRadius.circular(18),
										),
										child: Image.asset(
											imagen,
											width: lado,
											height: lado,
											fit: BoxFit.cover,
											filterQuality: FilterQuality.medium,
										),
									),
								),
							),
							const SizedBox(height: 24),
							Text(
								titulo,
								textAlign: TextAlign.center,
								style: const TextStyle(
									fontSize: 28,
									fontWeight: FontWeight.bold,
									letterSpacing: -0.5,
									color: Color(0xFF0F172A),
								),
							),
						],
					),
				),
			),
		);
	}
}
