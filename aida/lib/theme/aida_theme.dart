import "package:flutter/material.dart";

/// Colores alineados con aida-web (gradientes azul–violeta y neutros).
class AidaColors {
	static const Color azul600 = Color(0xFF2563EB);
	static const Color azul500 = Color(0xFF3B82F6);
	static const Color violeta600 = Color(0xFF7C3AED);
	static const Color violeta700 = Color(0xFF6D28D9);
	static const Color fondoClaro = Color(0xFFF8FAFC);
	static const Color borde = Color(0xFFE2E8F0);
	static const Color textoPrincipal = Color(0xFF1E293B);
	static const Color textoSecundario = Color(0xFF64748B);
	static const Color botonGris = Color(0xFF64748B);
	static const Color botonGrisOscuro = Color(0xFF475569);
	static const Color pestanaActiva = Color(0xFF94A3B8);
	static const Color tarjetaSombra = Color(0x1A2563EB);
}

ThemeData buildAidaTheme() {
	final base = ThemeData(
		useMaterial3: true,
		colorScheme: ColorScheme.fromSeed(
			seedColor: AidaColors.azul600,
			brightness: Brightness.light,
			primary: AidaColors.azul600,
			secondary: AidaColors.violeta600,
			surface: Colors.white,
		),
		scaffoldBackgroundColor: AidaColors.fondoClaro,
		appBarTheme: const AppBarTheme(
			centerTitle: true,
			foregroundColor: AidaColors.textoPrincipal,
			backgroundColor: Colors.white,
			elevation: 0,
			shadowColor: Colors.transparent,
		),
		inputDecorationTheme: InputDecorationTheme(
			filled: true,
			fillColor: Colors.white,
			border: OutlineInputBorder(
				borderRadius: BorderRadius.circular(12),
				borderSide: const BorderSide(color: AidaColors.borde),
			),
			enabledBorder: OutlineInputBorder(
				borderRadius: BorderRadius.circular(12),
				borderSide: const BorderSide(color: AidaColors.borde),
			),
			focusedBorder: OutlineInputBorder(
				borderRadius: BorderRadius.circular(12),
				borderSide: const BorderSide(color: AidaColors.azul600, width: 2),
			),
		),
		elevatedButtonTheme: ElevatedButtonThemeData(
			style: ElevatedButton.styleFrom(
				backgroundColor: AidaColors.botonGrisOscuro,
				foregroundColor: Colors.white,
				padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
				shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
			),
		),
	);
	return base;
}
