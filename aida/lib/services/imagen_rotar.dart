import "dart:typed_data";

import "package:image/image.dart" as img;

/// Rota JPEG; [grados] típico 0, 90, 180, 270.
Uint8List rotarJpeg(Uint8List jpegBytes, int grados) {
	if (grados % 360 == 0) {
		return jpegBytes;
	}
	final dec = img.decodeJpg(jpegBytes);
	if (dec == null) {
		return jpegBytes;
	}
	final rot = img.copyRotate(dec, angle: grados);
	return Uint8List.fromList(img.encodeJpg(rot, quality: 92));
}
