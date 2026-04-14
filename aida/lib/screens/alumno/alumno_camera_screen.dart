import "dart:io";

import "package:camera/camera.dart";
import "package:flutter/material.dart";
import "package:permission_handler/permission_handler.dart";

import "../../core/mensaje_error_red.dart";
import "../../services/imagen_rotar.dart";
import "../../services/ocr/aida_ocr_client.dart";

/// Captura y envía el JPEG a `/ocr/prepare` (solo archivo; el servidor define el procesamiento).
class AlumnoCameraScreen extends StatefulWidget {
	const AlumnoCameraScreen({super.key, required this.ocrClient});

	final AidaOcrClient ocrClient;

	@override
	State<AlumnoCameraScreen> createState() => _AlumnoCameraScreenState();
}

class _AlumnoCameraScreenState extends State<AlumnoCameraScreen> {
	CameraController? _ctrl;
	List<CameraDescription> _cams = [];
	int _indiceCamara = 0;
	int _rotacionGrados = 0;
	bool _ini = true;
	bool _cap = false;
	String? _err;

	@override
	void initState() {
		super.initState();
		_start();
	}

	Future<void> _start() async {
		final st = await Permission.camera.request();
		if (!st.isGranted) {
			setState(() {
				_err = "Permiso de cámara denegado.";
				_ini = false;
			});
			return;
		}
		try {
			_cams = await availableCameras();
			if (_cams.isEmpty) {
				setState(() {
					_err = "No hay cámara.";
					_ini = false;
				});
				return;
			}
			_indiceCamara = _cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
			if (_indiceCamara < 0) {
				_indiceCamara = 0;
			}
			await _open(_indiceCamara);
		} catch (e) {
			setState(() {
				_err = mensajeErrorRedAmigable(e);
				_ini = false;
			});
		}
	}

	Future<void> _open(int i) async {
		await _ctrl?.dispose();
		_ctrl = null;
		final c = CameraController(
			_cams[i],
			ResolutionPreset.high,
			enableAudio: false,
			imageFormatGroup: ImageFormatGroup.jpeg,
		);
		await c.initialize();
		if (!mounted) {
			await c.dispose();
			return;
		}
		setState(() {
			_ctrl = c;
			_indiceCamara = i;
			_ini = false;
		});
	}

	void _switchCam() {
		if (_cams.length < 2) {
			return;
		}
		setState(() => _ini = true);
		_open((_indiceCamara + 1) % _cams.length);
	}

	void _rotar() {
		setState(() => _rotacionGrados = (_rotacionGrados + 90) % 360);
	}

	Future<void> _foto() async {
		final c = _ctrl;
		if (c == null || !c.value.isInitialized || _cap) {
			return;
		}
		setState(() => _cap = true);
		try {
			final shot = await c.takePicture();
			final raw = await File(shot.path).readAsBytes();
			final rot = rotarJpeg(raw, _rotacionGrados);
			final out = await widget.ocrClient.prepare(rot);
			if (mounted) {
				Navigator.pop(context, out);
			}
		} catch (e) {
			if (mounted) {
				ScaffoldMessenger.of(context).showSnackBar(
					SnackBar(content: Text(mensajeErrorRedAmigable(e))),
				);
			}
		} finally {
			if (mounted) {
				setState(() => _cap = false);
			}
		}
	}

	@override
	void dispose() {
		_ctrl?.dispose();
		super.dispose();
	}

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			backgroundColor: Colors.black,
			appBar: AppBar(
				backgroundColor: Colors.black,
				foregroundColor: Colors.white,
				title: Text(
					widget.ocrClient.isConfigured ? "Foto (OCR prepare)" : "Tomar foto",
				),
			),
			body: _err != null
				? Center(child: Text(_err!, style: const TextStyle(color: Colors.white)))
				: _ini || _ctrl == null || !_ctrl!.value.isInitialized
				? const Center(child: CircularProgressIndicator(color: Colors.white))
				: Column(
					children: [
						Expanded(child: CameraPreview(_ctrl!)),
						Container(
							color: Colors.black,
							padding: const EdgeInsets.all(20),
							child: Row(
								mainAxisAlignment: MainAxisAlignment.spaceEvenly,
								children: [
									IconButton(
										icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white, size: 32),
										onPressed: _switchCam,
									),
									FloatingActionButton(
										onPressed: _cap ? null : _foto,
										child: _cap
											? const Padding(
													padding: EdgeInsets.all(12),
													child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
												)
											: const Icon(Icons.camera_alt),
									),
									IconButton(
										icon: const Icon(Icons.rotate_right_rounded, color: Colors.white, size: 32),
										onPressed: _rotar,
									),
								],
							),
						),
					],
				),
		);
	}
}
