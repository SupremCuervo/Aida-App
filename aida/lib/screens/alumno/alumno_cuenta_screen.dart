import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../core/aida_assets.dart";
import "../../core/app_container.dart";
import "../../core/mensaje_error_red.dart";
import "../../services/alumno_api.dart";
import "../../theme/aida_theme.dart";
import "../../widgets/aida_login_chrome.dart";
import "../../widgets/pie_upt.dart";
import "alumno_home_screen.dart";

class AlumnoCuentaScreen extends StatefulWidget {
	const AlumnoCuentaScreen({
		super.key,
		required this.ticket,
		required this.grupoLetra,
		this.grado = "",
	});

	final String ticket;
	final String grupoLetra;
	final String grado;

	@override
	State<AlumnoCuentaScreen> createState() => _AlumnoCuentaScreenState();
}

class _AlumnoCuentaScreenState extends State<AlumnoCuentaScreen> {
	final _nombre = TextEditingController();
	final _pass = TextEditingController();
	bool _ocultar = true;
	bool _cargando = false;
	String? _error;

	@override
	void dispose() {
		_nombre.dispose();
		_pass.dispose();
		super.dispose();
	}

	String get _etiquetaGrado {
		final g = widget.grado.trim();
		if (g.isEmpty) {
			return "—";
		}
		return "$g°";
	}

	Future<void> _entrar() async {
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
			await api.acceso(
				ticket: widget.ticket,
				nombreCompleto: _nombre.text,
				password: _pass.text,
			);
			if (!mounted) {
				return;
			}
			Navigator.pushAndRemoveUntil<void>(
				context,
				MaterialPageRoute<void>(builder: (_) => const AlumnoHomeScreen()),
				(r) => r.isFirst,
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
		final grupo = widget.grupoLetra.trim();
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
													BotonVolverInicio(
														onPressed: () => Navigator.pop(context),
													),
													const SizedBox(height: 20),
													ClipRRect(
														borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
														child: Container(
															width: double.infinity,
															padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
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
																		"Tu identidad",
																		textAlign: TextAlign.center,
																		style: TextStyle(
																			fontSize: 24,
																			fontWeight: FontWeight.bold,
																			color: Colors.white,
																		),
																	),
																	SizedBox(height: 10),
																	Text(
																		"Escribe tu nombre tal como lo registró el orientador.",
																		textAlign: TextAlign.center,
																		style: TextStyle(
																			fontSize: 14,
																			fontWeight: FontWeight.w600,
																			color: Colors.white,
																			height: 1.4,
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
																		right: 6,
																		top: -26,
																		child: Image.asset(
																			AidaAssets.alumno,
																			width: 92,
																			height: 92,
																			fit: BoxFit.cover,
																			filterQuality: FilterQuality.medium,
																		),
																	),
																	Padding(
																		padding: const EdgeInsets.fromLTRB(22, 32, 22, 24),
																		child: Column(
																			crossAxisAlignment: CrossAxisAlignment.stretch,
																			children: [
																				Container(
																					padding: const EdgeInsets.symmetric(
																						horizontal: 14,
																						vertical: 12,
																					),
																					decoration: BoxDecoration(
																						color: const Color(0xFFF5F3FF),
																						borderRadius: BorderRadius.circular(12),
																						border: Border.all(
																							color: AidaColors.violeta600.withOpacity(0.25),
																						),
																					),
																					child: Row(
																						children: [
																							const Icon(
																								Icons.check_circle_rounded,
																								color: AidaColors.violeta600,
																								size: 22,
																							),
																							const SizedBox(width: 10),
																							Expanded(
																								child: Text(
																									"Clave correcta — completa tus datos para entrar.",
																									style: TextStyle(
																										fontSize: 13,
																										fontWeight: FontWeight.w600,
																										color: AidaColors.violeta700,
																									),
																								),
																							),
																						],
																					),
																				),
																				const SizedBox(height: 16),
																				Text(
																					"Grado $_etiquetaGrado · Grupo ${grupo.isEmpty ? "—" : grupo}",
																					textAlign: TextAlign.center,
																					style: const TextStyle(
																						fontSize: 15,
																						fontWeight: FontWeight.w600,
																						color: AidaColors.textoPrincipal,
																					),
																				),
																				const SizedBox(height: 18),
																				Row(
																					children: [
																						const Icon(
																							Icons.person_outline_rounded,
																							color: AidaColors.textoSecundario,
																							size: 22,
																						),
																						const SizedBox(width: 8),
																						Expanded(
																							child: TextField(
																								controller: _nombre,
																								textCapitalization: TextCapitalization.words,
																								autofillHints: const [AutofillHints.name],
																								decoration: decoracionCampoWeb(
																									hint: "Nombre completo",
																								),
																							),
																						),
																					],
																				),
																				const SizedBox(height: 14),
																				Row(
																					children: [
																						const Icon(
																							Icons.lock_outline_rounded,
																							color: AidaColors.textoSecundario,
																							size: 22,
																						),
																						const SizedBox(width: 8),
																						Expanded(
																							child: TextField(
																								controller: _pass,
																								obscureText: _ocultar,
																								autofillHints: const [AutofillHints.newPassword],
																								decoration: decoracionCampoWeb().copyWith(
																									hintText: "Contraseña",
																									suffixIcon: IconButton(
																										icon: Icon(
																											_ocultar
																													? Icons.visibility_outlined
																													: Icons.visibility_off_outlined,
																										),
																										onPressed: () =>
																												setState(() => _ocultar = !_ocultar),
																									),
																								),
																							),
																						),
																					],
																				),
																				const SizedBox(height: 10),
																				const Text(
																					"Recuerda bien esta información para volver a acceder. "
																					"No hay recuperación de contraseña.",
																					style: TextStyle(
																						fontSize: 11,
																						color: AidaColors.textoSecundario,
																						height: 1.35,
																					),
																				),
																				if (_error != null) ...[
																					const SizedBox(height: 10),
																					Text(
																						_error!,
																						style: const TextStyle(
																							color: Color(0xFFDC2626),
																							fontSize: 13,
																						),
																					),
																				],
																				const SizedBox(height: 16),
																				SizedBox(
																					width: double.infinity,
																					child: FilledButton(
																						onPressed: _cargando ? null : _entrar,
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
																										"Entrar al expediente",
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
