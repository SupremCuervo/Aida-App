import "package:flutter/material.dart";

import "../core/aida_assets.dart";
import "../theme/aida_theme.dart";

/// Misma mascota/personaje que el login web del orientador (`orientador.png`).
class AidaMascotaOrientador extends StatelessWidget {
	const AidaMascotaOrientador({super.key, this.height = 140});

	final double height;

	@override
	Widget build(BuildContext context) {
		return Image.asset(
			AidaAssets.orientador,
			height: height,
			fit: BoxFit.contain,
			filterQuality: FilterQuality.medium,
		);
	}
}

/// Marca principal (`assets/imagenes/Fotos/Logo.png`).
class AidaNameLogo extends StatelessWidget {
	const AidaNameLogo({super.key, this.maxWidth = 280});

	final double maxWidth;

	@override
	Widget build(BuildContext context) {
		return Image.asset(
			AidaAssets.logo,
			width: maxWidth,
			fit: BoxFit.contain,
			filterQuality: FilterQuality.medium,
		);
	}
}

/// “Volver al inicio” como en aida-web (pastilla azul claro).
class BotonVolverInicio extends StatelessWidget {
	const BotonVolverInicio({super.key, required this.onPressed});

	final VoidCallback onPressed;

	@override
	Widget build(BuildContext context) {
		return Align(
			alignment: Alignment.centerLeft,
			child: Material(
				color: Colors.white.withOpacity(0.88),
				borderRadius: BorderRadius.circular(999),
				child: InkWell(
					borderRadius: BorderRadius.circular(999),
					onTap: onPressed,
					child: Container(
						padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
						decoration: BoxDecoration(
							borderRadius: BorderRadius.circular(999),
							border: Border.all(color: const Color(0xFFDBEAFE)),
							boxShadow: [
								BoxShadow(
									color: Colors.black.withOpacity(0.04),
									blurRadius: 8,
									offset: const Offset(0, 2),
								),
							],
						),
						child: const Text(
							"Volver al inicio",
							style: TextStyle(
								fontSize: 16,
								fontWeight: FontWeight.w600,
								color: Color(0xFF1D4ED8),
							),
						),
					),
				),
			),
		);
	}
}

/// Botón “Entrar al panel” con gradiente web (azul → índigo).
class BotonGradienteAcceso extends StatelessWidget {
	const BotonGradienteAcceso({
		super.key,
		required this.onPressed,
		required this.label,
		this.cargando = false,
	});

	final VoidCallback? onPressed;
	final String label;
	final bool cargando;

	@override
	Widget build(BuildContext context) {
		return Material(
			borderRadius: BorderRadius.circular(12),
			clipBehavior: Clip.antiAlias,
			child: InkWell(
				onTap: cargando ? null : onPressed,
				child: Ink(
					decoration: const BoxDecoration(
						gradient: LinearGradient(
							colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
						),
					),
					child: Container(
						width: double.infinity,
						padding: const EdgeInsets.symmetric(vertical: 14),
						alignment: Alignment.center,
						child: cargando
							? const SizedBox(
									height: 22,
									width: 22,
									child: CircularProgressIndicator(
										strokeWidth: 2,
										color: Colors.white,
									),
								)
							: Text(
									label,
									style: const TextStyle(
										fontWeight: FontWeight.w600,
										fontSize: 16,
										color: Colors.white,
									),
								),
					),
				),
			),
		);
	}
}

/// Campos tipo web: fondo #F8FAFC, borde #E2E8F0.
InputDecoration decoracionCampoWeb({
	String? hint,
	Widget? suffix,
}) {
	return InputDecoration(
		hintText: hint,
		suffixIcon: suffix,
		filled: true,
		fillColor: const Color(0xFFF8FAFC),
		contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
		border: OutlineInputBorder(
			borderRadius: BorderRadius.circular(12),
			borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
		),
		enabledBorder: OutlineInputBorder(
			borderRadius: BorderRadius.circular(12),
			borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
		),
		focusedBorder: OutlineInputBorder(
			borderRadius: BorderRadius.circular(12),
			borderSide: const BorderSide(color: AidaColors.azul600, width: 2),
		),
	);
}
