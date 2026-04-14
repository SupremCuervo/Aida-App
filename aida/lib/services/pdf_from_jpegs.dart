import "dart:typed_data";

import "package:pdf/pdf.dart";
import "package:pdf/widgets.dart" as pw;

Future<Uint8List> jpegsAPdf(List<Uint8List> jpegs) async {
	final doc = pw.Document();
	final fmt = PdfPageFormat.a4;
	for (final jpeg in jpegs) {
		final im = pw.MemoryImage(jpeg);
		doc.addPage(
			pw.Page(
				pageFormat: fmt,
				margin: pw.EdgeInsets.zero,
				build: (ctx) => pw.SizedBox(
					width: fmt.width,
					height: fmt.height,
					child: pw.Image(im, fit: pw.BoxFit.cover),
				),
			),
		);
	}
	return Uint8List.fromList(await doc.save());
}
