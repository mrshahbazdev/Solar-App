import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:solar_billing/models/bill_model.dart';

class PdfGenerator {
  static Future<Uint8List> generate(BillModel bill) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              pw.SizedBox(height: 20),
              _buildCustomerInfo(bill),
              pw.SizedBox(height: 20),
              _buildTable(bill),
              pw.Spacer(),
              _buildFooter(bill),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'SOLAR INSTALLATION SERVICES',
          style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text('Professional Solar Solutions'),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _buildCustomerInfo(BillModel bill) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Bill To:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text('Name: ${bill.customerName}'),
        pw.Text('Phone: ${bill.customerPhone}'),
        pw.Text('Date: ${DateFormat('dd MMM yyyy').format(bill.date)}'),
      ],
    );
  }

  static pw.Widget _buildTable(BillModel bill) {
    final headers = ['Item Name', 'Unit', 'Qty', 'Rate', 'Total'];
    final data = bill.items.map((item) {
      return [
        item.itemName ?? 'Unknown',
        item.itemUnit ?? '-',
        item.qty.toString(),
        item.unitPrice.toStringAsFixed(2),
        item.lineTotal.toStringAsFixed(2),
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      border: null,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      cellHeight: 30,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.center,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
    );
  }

  static pw.Widget _buildFooter(BillModel bill) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Divider(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Grand Total:', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Text(
              bill.total.toStringAsFixed(2),
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
        pw.SizedBox(height: 50),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              children: [
                pw.Container(width: 100, height: 1, color: PdfColors.black),
                pw.SizedBox(height: 4),
                pw.Text('Installer Signature'),
              ],
            ),
            pw.Column(
              children: [
                pw.Container(width: 100, height: 1, color: PdfColors.black),
                pw.SizedBox(height: 4),
                pw.Text('Customer Signature'),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
