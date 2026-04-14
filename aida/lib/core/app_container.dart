import "package:flutter/foundation.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "../services/alumno_api.dart";
import "../services/ocr/aida_ocr_client.dart";
import "../services/orientador_api.dart";
import "app_env.dart";

/// Estado global: Supabase (Auth + Edge Functions) y OCR opcional.
class AppContainer extends ChangeNotifier {
	AppContainer();

	bool ready = false;
	final AidaOcrClient ocr = AidaOcrClient(
		AppEnv.ocrApiBase,
		httpTimeout: Duration(seconds: AppEnv.ocrTimeoutSeconds),
	);

	SupabaseClient? get supabase {
		if (!AppEnv.hasSupabase) {
			return null;
		}
		try {
			return Supabase.instance.client;
		} catch (_) {
			return null;
		}
	}

	OrientadorApi? get orientadorApi {
		final c = supabase;
		if (c == null) {
			return null;
		}
		return OrientadorApi(c);
	}

	AlumnoApi? get alumnoApi {
		final c = supabase;
		if (c == null) {
			return null;
		}
		return AlumnoApi(c);
	}

	Future<void> init() async {
		ready = true;
		notifyListeners();
	}
}
