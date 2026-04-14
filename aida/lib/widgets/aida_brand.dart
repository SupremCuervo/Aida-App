import "package:flutter/material.dart";

import "../core/aida_assets.dart";
import "../theme/aida_theme.dart";

/// Marca tipográfica con gradiente (equivalente visual a NameLogo en aida-web).
class AidaWordmark extends StatelessWidget {
	const AidaWordmark({super.key, this.fontSize = 34});

	final double fontSize;

	@override
	Widget build(BuildContext context) {
		return ShaderMask(
			blendMode: BlendMode.srcIn,
			shaderCallback: (b) => const LinearGradient(
				colors: [AidaColors.azul600, AidaColors.violeta600],
			).createShader(b),
			child: Text(
				"A.I.D.A",
				textAlign: TextAlign.center,
				style: TextStyle(
					fontSize: fontSize,
					fontWeight: FontWeight.w900,
					letterSpacing: 0.5,
					height: 1.05,
					color: Colors.white,
				),
			),
		);
	}
}

/// Isotipo en tarjeta (sustituye la “A” plana cuando no hay PNG en assets).
class AidaLogoMark extends StatelessWidget {
	const AidaLogoMark({super.key, this.size = 56});

	final double size;

	@override
	Widget build(BuildContext context) {
		return Container(
			width: size,
			height: size,
			decoration: BoxDecoration(
				shape: BoxShape.circle,
				color: const Color(0xFFEDE9FE),
				border: Border.all(color: const Color(0xFFC4B5FD), width: 2),
				boxShadow: [
					BoxShadow(
						color: AidaColors.violeta600.withOpacity(0.2),
						blurRadius: 12,
						offset: const Offset(0, 4),
					),
				],
			),
			padding: EdgeInsets.all(size * 0.14),
			child: ClipOval(
				child: Image.asset(
					AidaAssets.logo,
					fit: BoxFit.contain,
					filterQuality: FilterQuality.high,
				),
			),
		);
	}
}
