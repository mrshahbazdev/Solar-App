import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:solar_billing/models/bill_model.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/screens/new_bill_screen.dart';
import 'package:solar_billing/utils/pdf_generator.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Preview'),
        actions: [
          if (_bill != null)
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
