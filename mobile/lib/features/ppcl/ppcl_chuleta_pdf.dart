import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/ppcl/ppcl_models.dart';

/// Genera la "chuleta PDF" del mes: una tabla por tabla PPCL con
/// Fecha, Punto de muestreo (abreviado), datos relevantes y estado.
class PpclChuletaPdf {
  static Future<Uint8List> build({
    required String mes,
    required List<(String tabla, List<PpclRecordDto> registros)> data,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final fechaGen =
        '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Residencia Virgen de las Nieves · PPCL · $mes',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#1E3A8A'),
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Generado: $fechaGen',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            pw.Divider(height: 8),
          ],
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
        build: (ctx) => [
          for (final (tabla, registros) in data) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              tabla,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#1E3A8A'),
              ),
            ),
            pw.SizedBox(height: 4),
            if (registros.isEmpty)
              pw.Text(
                '(Sin registros)',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: const ['Fecha', 'Punto', 'Datos', 'Estado'],
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#1E3A8A'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 8),
                cellAlignment: pw.Alignment.centerLeft,
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 3,
                ),
                data: registros.map((r) {
                  final fecha = r.datos['Fecha']?.toString() ?? '';
                  final punto = _short(
                    r.datos['PuntoMuestreoUuid']?.toString() ?? '',
                  );
                  final datos = _resumen(r.datos);
                  final estado = r.datos['Estado']?.toString() ?? '';
                  return [fecha, punto, datos, estado];
                }).toList(),
                columnWidths: {
                  0: const pw.FixedColumnWidth(58),
                  1: const pw.FixedColumnWidth(52),
                  2: const pw.FlexColumnWidth(),
                  3: const pw.FixedColumnWidth(60),
                },
              ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static String _short(String uuid) {
    if (uuid.length <= 8) return uuid;
    return '…${uuid.substring(uuid.length - 8)}';
  }

  static String _resumen(Map<String, dynamic> datos) {
    const omitir = {
      'Fecha',
      'PuntoMuestreoUuid',
      'Estado',
      'Mes',
      'Observaciones',
      'Medidas',
      'Firma',
      'PuntoRevisado',
    };
    final partes = <String>[];
    datos.forEach((k, v) {
      if (omitir.contains(k) || v == null) return;
      final s = v.toString();
      if (s.isEmpty) return;
      partes.add('$k=$s');
    });
    return partes.join(', ');
  }
}
