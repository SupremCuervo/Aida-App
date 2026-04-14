import "package:flutter/material.dart";
import "package:flutter_dotenv/flutter_dotenv.dart";
import "package:provider/provider.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "core/app_container.dart";
import "core/app_env.dart";
import "screens/home_role_screen.dart";
import "theme/aida_theme.dart";

Future<void> main() async {
	WidgetsFlutterBinding.ensureInitialized();
	await dotenv.load(fileName: "assets/env/app.env");
	if (!AppEnv.hasSupabase) {
		runApp(
			MaterialApp(
				debugShowCheckedModeBanner: false,
				theme: buildAidaTheme(),
				home: const Scaffold(
					body: Center(
						child: Padding(
							padding: EdgeInsets.all(24),
							child: Text(
								"Configura SUPABASE_URL y SUPABASE_ANON_KEY:\n\n"
								"• Edita assets/env/app.env en el proyecto, o\n"
								"• En Windows (solo escritorio), variables de entorno del sistema, o\n"
								"• flutter run --dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=…",
								textAlign: TextAlign.center,
							),
						),
					),
				),
			),
		);
		return;
	}
	await Supabase.initialize(
		url: AppEnv.supabaseUrl.trim(),
		anonKey: AppEnv.supabaseAnonKey.trim(),
	);
	runApp(
		ChangeNotifierProvider(
			create: (_) => AppContainer()..init(),
			child: const AidaApp(),
		),
	);
}

class AidaApp extends StatelessWidget {
	const AidaApp({super.key});

	@override
	Widget build(BuildContext context) {
		return Consumer<AppContainer>(
			builder: (context, app, _) {
				if (!app.ready) {
					return MaterialApp(
						debugShowCheckedModeBanner: false,
						theme: buildAidaTheme(),
						home: const Scaffold(
							body: Center(child: CircularProgressIndicator()),
						),
					);
				}
				return MaterialApp(
					debugShowCheckedModeBanner: false,
					title: "A.I.D.A",
					theme: buildAidaTheme(),
					home: const HomeRoleScreen(),
				);
			},
		);
	}
}
