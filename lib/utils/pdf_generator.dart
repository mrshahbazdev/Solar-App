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
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        build: (pw.Context context) {
          return pw.Container(
            color: PdfColors.white,
            child: pw.Padding(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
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
              ),
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          'BILAL ELECTRONICS & REPAIRING CENTER',
          style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Prop: Muhammad Bilal',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'WhatsApp / Phone: 0304-4166115',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Divider(thickness: 2),
      ],
    );
  }

  static pw.Widget _buildCustomerInfo(BillModel bill) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Bill To:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text('Name: ${bill.customerName}'),
            pw.Text('Phone: ${bill.customerPhone}'),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('Invoice #: ${bill.id}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text('Date: ${DateFormat('dd MMM yyyy').format(bill.date)}'),
          ],
        ),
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
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
      cellHeight: 25,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.center,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      rowDecoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
    );
  }

  static pw.Widget _buildFooter(BillModel bill) {
    final subTotal = (bill.total + (bill.discount ?? 0));
    final discount = bill.discount ?? 0.0;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Sub Total:  ${subTotal.toStringAsFixed(2)}'),
                if (discount > 0)
                  pw.Text('Discount: -${discount.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.red)),
                pw.Divider(),
                pw.Text(
                  'Grand Total:  ${bill.total.toStringAsFixed(2)}',
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 30),
        pw.Text('Terms & Conditions:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
        pw.Text('1. Warranty is valid only for the specific fault repaired.', style: const pw.TextStyle(fontSize: 9)),
        pw.Text('2. We are not responsible for devices left for more than 30 days.', style: const pw.TextStyle(fontSize: 9)),
        pw.Text('3. Dead sets (powered off) are repaired at owner\'s risk.', style: const pw.TextStyle(fontSize: 9)),
        pw.Text('4. No warranty on burnt or water-damaged parts.', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 30),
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
        pw.SizedBox(height: 20),
        pw.Divider(color: PdfColors.grey300),
        pw.SizedBox(height: 5),
        pw.Center(
          child: pw.Text(
            'We Deal In: Solar, AC, Fridge, Oven, UPS, Electric, etc.',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
          ),
        ),
      ],
    );
  }
}

