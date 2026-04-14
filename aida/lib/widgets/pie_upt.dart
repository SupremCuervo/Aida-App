import "package:flutter/material.dart";

import "../core/aida_assets.dart";

class PieUpt extends StatelessWidget {
	const PieUpt({super.key});

	@override
	Widget build(BuildContext context) {
		return Container(
			width: double.infinity,
			padding: const EdgeInsets.symmetric(vertical: 14),
			color: Colors.black,
			child: const Text(
				"Desarrollado por el equipo de AIDA / UPT",
				textAlign: TextAlign.center,
				style: TextStyle(
					color: Colors.white,
					fontSize: 12,
					fontWeight: FontWeight.w500,
				),
			),
		);
	}
}

/// Fondo tipo aida-web (gradiente suave).
class FondoAida extends StatelessWidget {
	const FondoAida({super.key, required this.child});

	final Widget child;

	@override
	Widget build(BuildContext context) {
		return Container(
			decoration: const BoxDecoration(
				gradient: LinearGradient(
					begin: Alignment.topLeft,
					end: Alignment.bottomRight,
					colors: [
						Color(0xFFEFF6FF),
						Colors.white,
						Color(0xFFF5F3FF),
					],
				),
			),
			child: child,
		);
	}
}

class LogoMascota extends StatelessWidget {
	const LogoMascota({super.key, this.size = 56});

	final double size;

	@override
	Widget build(BuildContext context) {
		return SizedBox(
			width: size,
			height: size,
			child: Image.asset(
				AidaAssets.orientador,
				fit: BoxFit.contain,
				filterQuality: FilterQuality.medium,
			),
		);
	}
}
