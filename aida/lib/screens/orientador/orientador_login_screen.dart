import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../core/aida_assets.dart";
import "../../core/app_container.dart";
import "../../core/mensaje_error_red.dart";
import "../../theme/aida_theme.dart";
import "../../widgets/aida_login_chrome.dart";
import "../../widgets/pie_upt.dart";
import "orientador_main_shell.dart";

class OrientadorLoginScreen extends StatefulWidget {
	const OrientadorLoginScreen({super.key});

	@override
	State<OrientadorLoginScreen> createState() => _OrientadorLoginScreenState();
}

class _OrientadorLoginScreenState extends State<OrientadorLoginScreen> {
	final _email = TextEditingController();
	final _pass = TextEditingController();
	bool _ocultar = true;
	bool _cargando = false;
	String? _error;
	String? _mensajeOk;

	@override
	void dispose() {
		_email.dispose();
		_pass.dispose();
		super.dispose();
	}

	Future<void> _entrar() async {
		setState(() {
			_error = null;
			_mensajeOk = null;
			_cargando = true;
		});
		try {
			final back = context.read<AppContainer>();
			final api = back.orientadorApi;
			if (api == null) {
				throw Exception("Supabase no está configurado");
			}
			final r = await api.login(_email.text, _pass.text);
			if (!mounted) {
				return;
			}
			if (!r.sesionIniciada) {
				setState(() => _mensajeOk = r.mensaje ?? "Solicitud enviada. Espera aprobación.");
				return;
			}
			Navigator.pushReplacement<void, void>(
				context,
				MaterialPageRoute<void>(builder: (_) => const OrientadorMainShell()),
			);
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
										clipBehavior: Clip.none,
										padding: const EdgeInsets.fromLTRB(12, 52, 12, 16),
										child: ConstrainedBox(
											constraints: const BoxConstraints(maxWidth: 440),
											child: Column(
												mainAxisAlignment: MainAxisAlignment.center,
												crossAxisAlignment: CrossAxisAlignment.stretch,
												children: [
													BotonVolverInicio(onPressed: () => Navigator.pop(context)),
													const SizedBox(height: 20),
													Material(
														elevation: 8,
														clipBehavior: Clip.none,
														shadowColor: AidaColors.azul600.withOpacity(0.08),
														borderRadius: BorderRadius.circular(16),
														color: Colors.white,
														child: Container(
															decoration: BoxDecoration(
																borderRadius: BorderRadius.circular(16),
																border: Border.all(color: AidaColors.borde),
															),
															clipBehavior: Clip.none,
															child: Column(
																crossAxisAlignment: CrossAxisAlignment.stretch,
																children: [
																	Stack(
																		clipBehavior: Clip.none,
																		children: [
																			Padding(
																				padding: const EdgeInsets.fromLTRB(22, 28, 22, 6),
																				child: Row(
																					crossAxisAlignment: CrossAxisAlignment.end,
																					children: [
																						const Expanded(
																							child: Text(
																								"Panel Orientador",
																								style: TextStyle(
																									fontSize: 22,
																									fontWeight: FontWeight.bold,
																									height: 1.2,
																									color: AidaColors.textoPrincipal,
																								),
																							),
																						),
																						const SizedBox(width: 72),
																					],
																				),
																			),
																			Positioned(
																				right: -18,
																				top: -56,
																				child: Image.asset(
																					AidaAssets.orientador,
																					width: 168,
																					height: 168,
																					fit: BoxFit.contain,
																					filterQuality: FilterQuality.medium,
																				),
																			),
																		],
																	),
																	Padding(
																		padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
																		child: Column(
																			crossAxisAlignment: CrossAxisAlignment.stretch,
																			children: [
																				_rowEtiqueta(
																					iconBg: const Color(0xFFEFF6FF),
																					iconColor: AidaColors.azul600,
																					icon: Icons.mail_outline_rounded,
																					texto: "Correo electrónico",
																				),
																				const SizedBox(height: 8),
																				TextField(
																					controller: _email,
																					keyboardType: TextInputType.emailAddress,
																					autocorrect: false,
																					autofillHints: const [AutofillHints.email],
																					decoration: decoracionCampoWeb(),
																				),
																				const SizedBox(height: 16),
																				_rowEtiqueta(
																					iconBg: const Color(0xFFF5F3FF),
																					iconColor: AidaColors.violeta600,
																					icon: Icons.lock_outline_rounded,
																					texto: "Contraseña",
																				),
																				const SizedBox(height: 8),
																				TextField(
																					controller: _pass,
																					obscureText: _ocultar,
																					autofillHints: const [AutofillHints.password],
																					decoration: decoracionCampoWeb().copyWith(
																						suffixIcon: IconButton(
																							icon: Icon(
																								_ocultar
																										? Icons.visibility_outlined
																										: Icons.visibility_off_outlined,
																							),
																							onPressed: () => setState(() => _ocultar = !_ocultar),
																						),
																					),
																				),
																				if (_mensajeOk != null) ...[
																					const SizedBox(height: 12),
																					Container(
																						padding: const EdgeInsets.symmetric(
																							horizontal: 12,
																							vertical: 10,
																						),
																						decoration: BoxDecoration(
																							color: const Color(0xFFF0FDF4),
																							borderRadius: BorderRadius.circular(12),
																							border: Border.all(color: const Color(0xFFBBF7D0)),
																						),
																						child: Text(
																							_mensajeOk!,
																							style: const TextStyle(
																								color: Color(0xFF166534),
																								fontSize: 13,
																							),
																						),
																					),
																				],
																				if (_error != null) ...[
																					const SizedBox(height: 12),
																					Container(
																						padding: const EdgeInsets.symmetric(
																							horizontal: 12,
																							vertical: 10,
																						),
																						decoration: BoxDecoration(
																							color: const Color(0xFFFEF2F2),
																							borderRadius: BorderRadius.circular(12),
																							border: Border.all(color: const Color(0xFFFECACA)),
																						),
																						child: Text(
																							_error!,
																							style: const TextStyle(
																								color: Color(0xFFDC2626),
																								fontSize: 13,
																							),
																						),
																					),
																				],
																				const SizedBox(height: 18),
																				BotonGradienteAcceso(
																					cargando: _cargando,
																					onPressed: _entrar,
																					label: _cargando ? "Entrando…" : "Entrar al panel",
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

	static Widget _rowEtiqueta({
		required Color iconBg,
		required Color iconColor,
		required IconData icon,
		required String texto,
	}) {
		return Row(
			children: [
				Container(
					width: 30,
					height: 30,
					decoration: BoxDecoration(
						color: iconBg,
						borderRadius: BorderRadius.circular(8),
					),
					alignment: Alignment.center,
					child: Icon(icon, size: 18, color: iconColor),
				),
				const SizedBox(width: 10),
				Text(
					texto,
					style: const TextStyle(
						fontWeight: FontWeight.bold,
						fontSize: 16,
						color: AidaColors.textoPrincipal,
					),
				),
			],
		);
	}
}
