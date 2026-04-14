import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "../../core/app_container.dart";
import "../../core/mensaje_error_red.dart";
import "../../theme/aida_theme.dart";
import "../../widgets/aida_brand.dart";
import "expedientes_list_screen.dart";
import "scanner_home_screen.dart";

class OrientadorMainShell extends StatefulWidget {
	const OrientadorMainShell({super.key});

	@override
	State<OrientadorMainShell> createState() => _OrientadorMainShellState();
}

class _OrientadorMainShellState extends State<OrientadorMainShell> {
	String _email = "";
	int _pestana = 0;
	bool _esperandoSesion = true;
	String? _falloSesion;

	@override
	void initState() {
		super.initState();
		_cargarSesion();
	}

	Future<void> _cargarSesion() async {
		final back = context.read<AppContainer>();
		final api = back.orientadorApi;
		if (api == null) {
			if (mounted) {
				setState(() => _esperandoSesion = false);
			}
			return;
		}
		if (mounted) {
			setState(() {
				_esperandoSesion = true;
				_falloSesion = null;
			});
		}
		Object? ultimo;
		for (var i = 0; i < 3; i++) {
			try {
				final s = await api.sesion();
				if (mounted) {
					setState(() {
						_email = "${s["email"] ?? ""}";
						_esperandoSesion = false;
						_falloSesion = null;
					});
				}
				return;
			} catch (e) {
				ultimo = e;
				await Future<void>.delayed(const Duration(milliseconds: 200));
			}
		}
		if (!mounted) {
			return;
		}
		final msg = ultimo == null
			? "Error al comprobar la sesión"
			: mensajeErrorRedAmigable(ultimo);
		setState(() {
			_esperandoSesion = false;
			_falloSesion = msg;
		});
	}

	Future<void> _salir() async {
		final back = context.read<AppContainer>();
		final api = back.orientadorApi;
		if (api != null) {
			try {
				await api.salir();
			} catch (_) {
				/* ignore */
			}
		}
		if (mounted) {
			Navigator.popUntil(context, (r) => r.isFirst);
		}
	}

	@override
	Widget build(BuildContext context) {
		final back = context.watch<AppContainer>();
		final api = back.orientadorApi;
		if (api == null) {
			return const Scaffold(body: Center(child: CircularProgressIndicator()));
		}
		if (_esperandoSesion) {
			return const Scaffold(
				body: Center(child: CircularProgressIndicator()),
			);
		}
		if (_falloSesion != null) {
			return Scaffold(
				backgroundColor: AidaColors.fondoClaro,
				appBar: AppBar(title: const Text("Orientador")),
				body: Center(
					child: Padding(
						padding: const EdgeInsets.all(24),
						child: Column(
							mainAxisAlignment: MainAxisAlignment.center,
							children: [
								Text(
									_falloSesion!,
									textAlign: TextAlign.center,
									style: const TextStyle(fontSize: 15, height: 1.35),
								),
								const SizedBox(height: 24),
								FilledButton(
									onPressed: _cargarSesion,
									child: const Text("Reintentar"),
								),
								const SizedBox(height: 8),
								TextButton(
									onPressed: () {
										if (Navigator.canPop(context)) {
											Navigator.pop(context);
										}
									},
									child: const Text("Volver al inicio"),
								),
							],
						),
					),
				),
			);
		}

		return Scaffold(
			backgroundColor: AidaColors.fondoClaro,
			body: SafeArea(
				child: Column(
					children: [
						_cabeceraOrientador(context),
						Padding(
							padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
							child: Row(
								crossAxisAlignment: CrossAxisAlignment.center,
								children: [
									Expanded(
										child: _pestanaCabecera(
											activa: _pestana == 0,
											texto: "Escaner",
											onTap: () => setState(() => _pestana = 0),
										),
									),
									Padding(
										padding: const EdgeInsets.symmetric(horizontal: 6),
										child: AidaLogoMark(size: 44),
									),
									Expanded(
										child: _pestanaCabecera(
											activa: _pestana == 1,
											texto: "Expedientes",
											onTap: () => setState(() => _pestana = 1),
										),
									),
								],
							),
						),
						Expanded(
							child: IndexedStack(
								index: _pestana,
								children: [
									ScannerHomeScreen(orientadorApi: api, ocrClient: back.ocr),
									ExpedientesListScreen(orientadorApi: api, ocrClient: back.ocr),
								],
							),
						),
					],
				),
			),
		);
	}

	static const Color _rojoSesion = Color(0xFFDC2626);

	/// Pestañas: inactivo morado claro; activo morado; borde morado.
	static const Color _pestanaMoradoClaro = Color(0xFFEDE9FE);
	static const Color _pestanaMoradoBorde = Color(0xFF7C3AED);
	static const Color _pestanaMoradoActiva = Color(0xFF6D28D9);
	static const Color _pestanaMoradoTextoInactiva = Color(0xFF5B21B6);

	Widget _cabeceraOrientador(BuildContext context) {
		final email = _email.isEmpty ? "Orientador" : _email;
		final botonSalir = IconButton(
			tooltip: "Cerrar sesión",
			padding: EdgeInsets.zero,
			constraints: const BoxConstraints.tightFor(width: 50, height: 50),
			visualDensity: VisualDensity.standard,
			iconSize: 26,
			style: IconButton.styleFrom(
				backgroundColor: _rojoSesion,
				foregroundColor: Colors.white,
				shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
				tapTargetSize: MaterialTapTargetSize.shrinkWrap,
			),
			onPressed: _salir,
			icon: const Icon(Icons.logout_rounded),
		);
		final textoCorreo = Text(
			email,
			style: const TextStyle(
				fontSize: 13,
				fontWeight: FontWeight.w600,
				color: AidaColors.textoPrincipal,
			),
			maxLines: 2,
			overflow: TextOverflow.ellipsis,
		);
		return LayoutBuilder(
			builder: (context, c) {
				final estrecho = c.maxWidth < 400;
				if (estrecho) {
					return Padding(
						padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
						child: Row(
							crossAxisAlignment: CrossAxisAlignment.center,
							children: [
								Expanded(child: textoCorreo),
								botonSalir,
							],
						),
					);
				}
				return Padding(
					padding: const EdgeInsets.fromLTRB(12, 10, 8, 14),
					child: Row(
						crossAxisAlignment: CrossAxisAlignment.center,
						children: [
							Expanded(
								child: Align(
									alignment: Alignment.centerLeft,
									child: textoCorreo,
								),
							),
							SizedBox(
								width: 54,
								child: Align(
									alignment: Alignment.centerRight,
									child: botonSalir,
								),
							),
						],
					),
				);
			},
		);
	}

	Widget _pestanaCabecera({
		required bool activa,
		required String texto,
		required VoidCallback onTap,
	}) {
		final Color fondo = activa ? _pestanaMoradoActiva : _pestanaMoradoClaro;
		final Color textoColor = activa ? Colors.white : _pestanaMoradoTextoInactiva;
		return Material(
			color: fondo,
			borderRadius: BorderRadius.circular(12),
			child: InkWell(
				borderRadius: BorderRadius.circular(12),
				onTap: onTap,
				child: Container(
					padding: const EdgeInsets.symmetric(vertical: 14),
					decoration: BoxDecoration(
						borderRadius: BorderRadius.circular(12),
						border: Border.all(color: _pestanaMoradoBorde, width: activa ? 2 : 1.4),
					),
					alignment: Alignment.center,
					child: Text(
						texto,
						style: TextStyle(
							fontWeight: FontWeight.w800,
							color: textoColor,
						),
					),
				),
			),
		);
	}
}
