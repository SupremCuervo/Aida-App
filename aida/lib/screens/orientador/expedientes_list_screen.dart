import "package:flutter/material.dart";

import "../../services/ocr/aida_ocr_client.dart";
import "../../core/mensaje_error_red.dart";
import "../../services/orientador_api.dart";
import "../../theme/aida_theme.dart";
import "expediente_detail_screen.dart";

const Color _expedienteCardFondoMorado = Color(0xFFEDE9FE);
const Color _expedienteCardBordeMorado = Color(0xFF7C3AED);

class ExpedientesListScreen extends StatefulWidget {
	const ExpedientesListScreen({super.key, required this.orientadorApi, required this.ocrClient});

	final OrientadorApi orientadorApi;
	final AidaOcrClient ocrClient;

	@override
	State<ExpedientesListScreen> createState() => _ExpedientesListScreenState();
}

class _ExpedientesListScreenState extends State<ExpedientesListScreen> {
	List<AlumnoExpedienteLista> _listaCompleta = [];
	List<CarreraCat> _carreras = [];
	bool _cargando = true;
	String? _error;
	String _estado = "activo";

	final TextEditingController _nombreCtrl = TextEditingController();
	final TextEditingController _matriculaCtrl = TextEditingController();
	final TextEditingController _gradoCtrl = TextEditingController();
	final TextEditingController _grupoCtrl = TextEditingController();
	String? _carreraIdFiltro;

	@override
	void initState() {
		super.initState();
		_cargar();
	}

	@override
	void dispose() {
		_nombreCtrl.dispose();
		_matriculaCtrl.dispose();
		_gradoCtrl.dispose();
		_grupoCtrl.dispose();
		super.dispose();
	}

	Future<void> _cargar() async {
		setState(() {
			_cargando = true;
			_error = null;
		});
		try {
			final bundle = await widget.orientadorApi.expedienteListar(estado: _estado);
			if (mounted) {
				setState(() {
					_listaCompleta = bundle.alumnos;
					_carreras = bundle.carreras;
					if (_carreraIdFiltro != null &&
						!bundle.carreras.any((c) => c.id == _carreraIdFiltro)) {
						_carreraIdFiltro = null;
					}
					_cargando = false;
				});
			}
		} catch (e) {
			if (mounted) {
				setState(() {
					_error = mensajeErrorRedAmigable(e);
					_cargando = false;
				});
			}
		}
	}

	List<AlumnoExpedienteLista> _filtrados() {
		final n = _nombreCtrl.text.trim().toLowerCase();
		final m = _matriculaCtrl.text.trim().toLowerCase();
		final g = _gradoCtrl.text.trim().toLowerCase();
		final gr = _grupoCtrl.text.trim().toUpperCase();
		final cid = _carreraIdFiltro;
		return _listaCompleta.where((a) {
			if (n.isNotEmpty && !a.nombreCompleto.toLowerCase().contains(n)) {
				return false;
			}
			if (m.isNotEmpty && !a.matricula.toLowerCase().contains(m)) {
				return false;
			}
			if (g.isNotEmpty && !a.grado.trim().toLowerCase().contains(g)) {
				return false;
			}
			if (gr.isNotEmpty && !a.grupo.toUpperCase().contains(gr)) {
				return false;
			}
			if (cid != null && cid.isNotEmpty && a.carreraId != cid) {
				return false;
			}
			return true;
		}).toList();
	}

	void _limpiarFiltros() {
		setState(() {
			_nombreCtrl.clear();
			_matriculaCtrl.clear();
			_gradoCtrl.clear();
			_grupoCtrl.clear();
			_carreraIdFiltro = null;
		});
	}

	@override
	Widget build(BuildContext context) {
		if (_cargando) {
			return const Center(child: CircularProgressIndicator());
		}
		if (_error != null) {
			return Center(
				child: Padding(
					padding: const EdgeInsets.all(24),
					child: Column(
						mainAxisSize: MainAxisSize.min,
						children: [
							Text(_error!, textAlign: TextAlign.center),
							const SizedBox(height: 12),
							FilledButton(onPressed: _cargar, child: const Text("Reintentar")),
						],
					),
				),
			);
		}

		final lista = _filtrados();

		return Column(
			crossAxisAlignment: CrossAxisAlignment.stretch,
			children: [
				Padding(
					padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
					child: Wrap(
						spacing: 8,
						runSpacing: 8,
						crossAxisAlignment: WrapCrossAlignment.center,
						children: [
							FilterChip(
								label: const Text("Activos"),
								selected: _estado == "activo",
								onSelected: (v) {
									if (v && _estado != "activo") {
										setState(() => _estado = "activo");
										_cargar();
									}
								},
							),
							FilterChip(
								label: const Text("Inactivos"),
								selected: _estado == "inactivo",
								onSelected: (v) {
									if (v && _estado != "inactivo") {
										setState(() => _estado = "inactivo");
										_cargar();
									}
								},
							),
							TextButton.icon(
								onPressed: _limpiarFiltros,
								icon: const Icon(Icons.clear_all_rounded, size: 20),
								label: const Text("Limpiar filtros"),
							),
						],
					),
				),
				Padding(
					padding: const EdgeInsets.symmetric(horizontal: 16),
					child: Column(
						crossAxisAlignment: CrossAxisAlignment.stretch,
						children: [
							TextField(
								controller: _nombreCtrl,
								decoration: const InputDecoration(
									labelText: "Nombre",
									isDense: true,
									border: OutlineInputBorder(),
								),
								textCapitalization: TextCapitalization.words,
								onChanged: (_) => setState(() {}),
							),
							const SizedBox(height: 8),
							TextField(
								controller: _matriculaCtrl,
								decoration: const InputDecoration(
									labelText: "Matrícula",
									isDense: true,
									border: OutlineInputBorder(),
								),
								onChanged: (_) => setState(() {}),
							),
							const SizedBox(height: 8),
							Row(
								children: [
									Expanded(
										child: TextField(
											controller: _gradoCtrl,
											decoration: const InputDecoration(
												labelText: "Grado",
												isDense: true,
												border: OutlineInputBorder(),
											),
											keyboardType: TextInputType.text,
											onChanged: (_) => setState(() {}),
										),
									),
									const SizedBox(width: 10),
									Expanded(
										child: TextField(
											controller: _grupoCtrl,
											decoration: const InputDecoration(
												labelText: "Grupo",
												isDense: true,
												border: OutlineInputBorder(),
											),
											textCapitalization: TextCapitalization.characters,
											onChanged: (_) => setState(() {}),
										),
									),
								],
							),
							const SizedBox(height: 8),
							DropdownButtonFormField<String?>(
								value: _carreraIdFiltro,
								isDense: true,
								decoration: const InputDecoration(
									labelText: "Carrera",
									border: OutlineInputBorder(),
									isDense: true,
								),
								items: [
									const DropdownMenuItem<String?>(
										value: null,
										child: Text("Todas"),
									),
									..._carreras.map(
										(c) => DropdownMenuItem<String?>(
											value: c.id,
											child: Text(c.nombre, overflow: TextOverflow.ellipsis),
										),
									),
								],
								onChanged: (v) => setState(() => _carreraIdFiltro = v),
							),
							const SizedBox(height: 6),
							Text(
								"${lista.length} de ${_listaCompleta.length} expedientes",
								style: const TextStyle(fontSize: 12, color: AidaColors.textoSecundario),
							),
						],
					),
				),
				const SizedBox(height: 6),
				Expanded(
					child: RefreshIndicator(
						onRefresh: _cargar,
						child: lista.isEmpty
							? ListView(
									physics: const AlwaysScrollableScrollPhysics(),
									children: const [
										SizedBox(height: 48),
										Center(child: Text("No hay resultados con estos filtros.")),
									],
								)
							: ListView.separated(
									padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
									itemCount: lista.length,
									separatorBuilder: (_, __) => const SizedBox(height: 10),
									itemBuilder: (ctx, i) {
										final a = lista[i];
										final sinCuenta = a.cuentaId == null || a.cuentaId!.trim().isEmpty;
										return Card(
											color: _expedienteCardFondoMorado,
											elevation: 0,
											shape: RoundedRectangleBorder(
												borderRadius: BorderRadius.circular(12),
												side: const BorderSide(color: _expedienteCardBordeMorado, width: 1.4),
											),
											child: ListTile(
												title: Text(a.nombreCompleto, style: const TextStyle(fontWeight: FontWeight.w700)),
												subtitle: Text(
													"${a.grado}° ${a.grupo} · ${a.matricula.isEmpty ? "Sin matrícula" : a.matricula}\n"
													"${a.carreraNombre.isEmpty ? "Sin carrera" : a.carreraNombre}",
												),
												isThreeLine: true,
												trailing: sinCuenta
													? const Chip(label: Text("Sin cuenta", style: TextStyle(fontSize: 11)))
													: const Icon(Icons.chevron_right_rounded),
												onTap: sinCuenta
													? null
													: () {
															Navigator.push<void>(
																context,
																MaterialPageRoute<void>(
																	builder: (_) => ExpedienteDetailScreen(
																		orientadorApi: widget.orientadorApi,
																		ocrClient: widget.ocrClient,
																		cuentaId: a.cuentaId!,
																		resumenNombre: a.nombreCompleto,
																		resumenSub: "${a.grado}° ${a.grupo} | ${a.matricula} | ${a.carreraNombre}",
																	),
																),
															).then((_) => _cargar());
														},
											),
										);
									},
								),
					),
				),
			],
		);
	}
}
