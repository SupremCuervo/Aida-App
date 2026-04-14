import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../core/aida_assets.dart";
import "../../core/app_container.dart";
import "../../core/mensaje_error_red.dart";
import "../../services/alumno_api.dart";
import "../../theme/aida_theme.dart";
import "../../widgets/aida_login_chrome.dart";
import "../../widgets/pie_upt.dart";
import "alumno_cuenta_screen.dart";

class AlumnoTokenScreen extends StatefulWidget {
	const AlumnoTokenScreen({super.key});

	@override
	State<AlumnoTokenScreen> createState() => _AlumnoTokenScreenState();
}

class _AlumnoTokenScreenState extends State<AlumnoTokenScreen> {
	final _clave = TextEditingController();
	bool _cargando = false;
	String? _error;

	@override
	void dispose() {
		_clave.dispose();
		super.dispose();
	}

	Future<void> _validar() async {
		setState(() {
			_error = null;
			_cargando = true;
		});
		try {
			final back = context.read<AppContainer>();
			final api = back.alumnoApi;
			if (api == null) {
				throw Exception("Supabase no está configurado");
			}
			final res = await api.validarClave(_clave.text);
			final ticket = res["ticket"] as String?;
			final grupo = res["grupo"] != null ? "${res["grupo"]}" : "";
			final gradoRaw = res["grado"];
			final grado = gradoRaw != null ? "$gradoRaw".trim() : "";
			if (ticket == null || ticket.isEmpty) {
				throw Exception("Respuesta inválida del servidor");
			}
			if (!mounted) {
				return;
			}
			Navigator.pushReplacement<void, void>(
				context,
				MaterialPageRoute<void>(
					builder: (_) => AlumnoCuentaScreen(
						ticket: ticket,
						grupoLetra: grupo,
						grado: grado,
					),
				),
			);
		} on AlumnoApiException catch (e) {
			setState(() => _error = mensajeErrorRedAmigable(e));
		} catch (e) {
			setState(() => _error = mensajeErrorRedAmigable(e));
		} finally {
			if (mounted) {
				setState(() => _cargando = false);
			}
		}
	}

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
								child: Center(
									child: SingleChildScrollView(
										padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
										child: ConstrainedBox(
											constraints: const BoxConstraints(maxWidth: 520),
											child: Column(
												mainAxisAlignment: MainAxisAlignment.center,
												crossAxisAlignment: CrossAxisAlignment.stretch,
												children: [
													BotonVolverInicio(onPressed: () => Navigator.pop(context)),
													const SizedBox(height: 20),
													ClipRRect(
														borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
														child: Container(
															width: double.infinity,
															padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
															decoration: const BoxDecoration(
																gradient: LinearGradient(
																	colors: [
																		Color(0xFF2563EB),
																		Color(0xFF3B82F6),
																		Color(0xFF7C3AED),
																	],
																),
															),
															child: const Column(
																children: [
																	Text(
																		"Entra a tu expediente",
																		textAlign: TextAlign.center,
																		style: TextStyle(
																			fontSize: 26,
																			fontWeight: FontWeight.bold,
																			color: Colors.white,
																			height: 1.15,
																		),
																	),
																	SizedBox(height: 14),
																	Text(
																		"Primero valida la clave que te dio el orientador; "
																		"después podrás escribir tu nombre con mayúsculas y tu contraseña.",
																		textAlign: TextAlign.center,
																		style: TextStyle(
																			fontSize: 15,
																			fontWeight: FontWeight.w600,
																			color: Colors.white,
																			height: 1.45,
																		),
																	),
																],
															),
														),
													),
													Material(
														elevation: 10,
														shadowColor: AidaColors.azul600.withOpacity(0.12),
														borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
														color: Colors.white,
														child: Container(
															decoration: BoxDecoration(
																border: Border.all(color: AidaColors.borde),
																borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
															),
															child: Stack(
																clipBehavior: Clip.none,
																children: [
																	Positioned(
																		right: 8,
																		top: -28,
																		child: Image.asset(
																			AidaAssets.alumno,
																			width: 100,
																			height: 100,
																			fit: BoxFit.cover,
																			filterQuality: FilterQuality.medium,
																		),
																	),
																	Padding(
																		padding: const EdgeInsets.fromLTRB(22, 36, 22, 26),
																		child: Column(
																			crossAxisAlignment: CrossAxisAlignment.stretch,
																			children: [
																				Row(
																					children: [
																						Container(
																							width: 44,
																							height: 44,
																							decoration: BoxDecoration(
																								color: const Color(0xFFDBEAFE),
																								borderRadius: BorderRadius.circular(12),
																							),
																							child: const Icon(
																								Icons.vpn_key_rounded,
																								color: AidaColors.azul600,
																								size: 22,
																							),
																						),
																						const SizedBox(width: 12),
																						const Expanded(
																							child: Column(
																								crossAxisAlignment: CrossAxisAlignment.start,
																								children: [
																									Text(
																										"Clave de acceso",
																										style: TextStyle(
																											fontSize: 17,
																											fontWeight: FontWeight.w600,
																											color: AidaColors.textoPrincipal,
																										),
																									),
																									SizedBox(height: 2),
																									Text(
																										"Identifica tu grupo en el sistema.",
																										style: TextStyle(
																											fontSize: 13,
																											color: AidaColors.textoSecundario,
																										),
																									),
																								],
																							),
																						),
																					],
																				),
																				const SizedBox(height: 18),
																				TextField(
																					controller: _clave,
																					autocorrect: false,
																					textCapitalization: TextCapitalization.characters,
																					onChanged: (_) => setState(() {}),
																					style: const TextStyle(
																						fontFamily: "monospace",
																						letterSpacing: 1.2,
																					),
																					decoration: decoracionCampoWeb(
																						hint: "Escribe la clave",
																					),
																				),
																				if (_error != null) ...[
																					const SizedBox(height: 10),
																					Text(
																						_error!,
																						style: const TextStyle(
																							color: Color(0xFFDC2626),
																							fontSize: 13,
																							fontWeight: FontWeight.w500,
																						),
																					),
																				],
																				const SizedBox(height: 18),
																				SizedBox(
																					width: double.infinity,
																					child: FilledButton(
																						onPressed: _cargando || _clave.text.trim().isEmpty
																								? null
																								: _validar,
																						style: FilledButton.styleFrom(
																							backgroundColor: AidaColors.azul600,
																							padding: const EdgeInsets.symmetric(vertical: 14),
																							shape: RoundedRectangleBorder(
																								borderRadius: BorderRadius.circular(12),
																							),
																						),
																						child: _cargando
																								? const SizedBox(
																										height: 22,
																										width: 22,
																										child: CircularProgressIndicator(
																											strokeWidth: 2,
																											color: Colors.white,
																										),
																									)
																								: const Text(
																										"Validar clave",
																										style: TextStyle(
																											fontWeight: FontWeight.w600,
																											fontSize: 15,
																										),
																									),
																					),
																				),
																			],
																		),
																	),
																],
															),
														),
													),
												],
											),
										),
									),
								),
							),
						),
						const PieUpt(),
					],
				),
			),
		);
	}
}
