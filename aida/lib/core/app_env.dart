import "dart:io";

import "package:flutter_dotenv/flutter_dotenv.dart";

/// Supabase y OCR: por prioridad
/// 1) Variables de entorno del proceso (`Platform.environment`) — útil en Windows/macOS/Linux al ejecutar.
/// 2) `assets/env/app.env` (edítalo una vez; sin `--dart-define` en cada comando).
/// 3) `--dart-define=...` al compilar/ejecutar (CI o preferencia tuya).
///
/// En Android/iOS empaquetado, [Platform.environment] no trae el PATH de tu PC;
/// usa el archivo `.env` embebido o `dart-define`.
class AppEnv {
	AppEnv._();

	static String _v(String key) {
		final sys = Platform.environment[key];
		if (sys != null && sys.trim().isNotEmpty) {
			return sys.trim();
		}
		final dot = dotenv.env[key];
		if (dot != null && dot.trim().isNotEmpty) {
			return dot.trim();
		}
		switch (key) {
			case "SUPABASE_URL":
				return const String.fromEnvironment(
					"SUPABASE_URL",
					defaultValue: "",
				);
			case "SUPABASE_ANON_KEY":
				return const String.fromEnvironment(
					"SUPABASE_ANON_KEY",
					defaultValue: "",
				);
			case "AIDA_OCR_API_BASE":
				return const String.fromEnvironment(
					"AIDA_OCR_API_BASE",
					defaultValue: "",
				);
			default:
				return "";
		}
	}

	/// Igual que `NEXT_PUBLIC_SUPABASE_URL`.
	static String get supabaseUrl => _v("SUPABASE_URL");

	/// Igual que `NEXT_PUBLIC_SUPABASE_ANON_KEY` (nunca uses service_role en la app).
	static String get supabaseAnonKey => _v("SUPABASE_ANON_KEY");

	/// Igual que `AIDA_OCR_API_BASE_URL` en aida-web.
	static String get ocrApiBase => _v("AIDA_OCR_API_BASE");

	/// Segundos para conexión/envío/recepción al OCR (Dio). Alineado con `AIDA_OCR_TIMEOUT_MS` en aida-web.
	/// Rango 15–300; por defecto 180 (hosts fríos / Render). `Platform` → `app.env` → `--dart-define=AIDA_OCR_TIMEOUT_SECONDS=240`.
	static int get ocrTimeoutSeconds {
		final sys = Platform.environment["AIDA_OCR_TIMEOUT_SECONDS"]?.trim();
		final dot = dotenv.env["AIDA_OCR_TIMEOUT_SECONDS"]?.trim();
		final def = const String.fromEnvironment(
			"AIDA_OCR_TIMEOUT_SECONDS",
			defaultValue: "",
		).trim();
		final s = (sys != null && sys.isNotEmpty
				? sys
				: (dot != null && dot.isNotEmpty ? dot : def))
			.trim();
		final n = int.tryParse(s);
		if (n == null) {
			return 180;
		}
		if (n < 15) {
			return 15;
		}
		if (n > 300) {
			return 300;
		}
		return n;
	}

	static bool get hasSupabase =>
		supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
