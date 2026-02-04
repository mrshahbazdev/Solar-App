import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:solar_billing/models/bill_model.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/screens/new_bill_screen.dart';
import 'package:solar_billing/utils/pdf_generator.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BillPreviewScreen extends StatefulWidget {
  final int billId;

  const BillPreviewScreen({super.key, required this.billId});

  @override
  State<BillPreviewScreen> createState() => _BillPreviewScreenState();
}

class _BillPreviewScreenState extends State<BillPreviewScreen> {
  BillModel? _bill;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBill();
  }

  Future<void> _loadBill() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final bill = await Provider.of<BillProvider>(context, listen: false).getBill(widget.billId);
      setState(() {
        _bill = bill;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading bill: $e')));
      }
    }
  }

  Future<void> _saveAsImage() async {
    if (_bill == null) return;

    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Generating image...'), duration: Duration(seconds: 2)),
        );
      }

      // Generate PDF
      final pdfBytes = await PdfGenerator.generate(_bill!);
      
      // Convert PDF to image using Printing package
      final images = await Printing.raster(
        pdfBytes,
        pages: [0], // First page only
        dpi: 300, // High quality
      ).toList();

      if (images.isEmpty) {
        throw Exception('Failed to generate image from PDF');
      }

      final firstPage = images.first;
      final imageBytes = await firstPage.toPng();

      if (imageBytes.isEmpty) {
        throw Exception('Generated image is empty');
      }

      // Save to Downloads or Documents directory
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'Bill_${_bill!.customerName.replaceAll(' ', '_')}_${_bill!.id}.png';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(imageBytes);

      // Share the image
      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'Bill for ${_bill!.customerName} - Invoice #${_bill!.id}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image saved to: $filePath'),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {},
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error saving image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving image: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Preview'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        actions: [
          if (_bill != null) ...[
            IconButton(
              icon: const Icon(Icons.image),
              tooltip: 'Save as Image',
              onPressed: _saveAsImage,
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NewBillScreen(existingBill: _bill),
                  ),
                );
                _loadBill(); // Reload after edit
              },
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bill == null
              ? const Center(child: Text('Bill not found'))
              : PdfPreview(
                  build: (format) => PdfGenerator.generate(_bill!),
                  canDebug: false,
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                ),
    );
  }
}
