import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/screens/new_bill_screen.dart'; // To edit estimates
import 'package:solar_billing/screens/bill_preview_screen.dart'; // To view/print if needed
import 'package:solar_billing/utils/confirmation_dialog.dart';

class EstimateListScreen extends StatefulWidget {
  const EstimateListScreen({super.key});

  @override
  State<EstimateListScreen> createState() => _EstimateListScreenState();
}

class _EstimateListScreenState extends State<EstimateListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<BillProvider>(context, listen: false).loadEstimates();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Estimates', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<BillProvider>(
        builder: (context, provider, child) {
          if (provider.isLoadingEstimates) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.estimates.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.description_outlined, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text('No estimates found', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: provider.estimates.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final bill = provider.estimates[index];
              return Card(
                elevation: 3,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: InkWell(
                  onTap: () {
                    // Open NewBillScreen to Edit/Confirm Estimate
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NewBillScreen(existingBill: bill),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9A825).withOpacity(0.1), // Gold tint for estimates
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Icon(Icons.description, color: Color(0xFFF9A825)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bill.customerName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('dd MMM yyyy').format(bill.date),
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              bill.total.toStringAsFixed(0),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1A237E)),
                            ),
                             const Text(
                              'Estimate',
                              style: TextStyle(fontSize: 10, color: Color(0xFFF9A825), fontWeight: FontWeight.bold),
                            ),
                             IconButton(
                                constraints: const BoxConstraints(), 
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                                onPressed: () async {
                                  final confirm = await showDeleteConfirmationDialog(
                                    context,
                                    title: 'Delete Estimate',
                                    content: 'Are you sure you want to delete this estimate for ${bill.customerName}?',
                                  );
                                  if (confirm && context.mounted) {
                                    await Provider.of<BillProvider>(context, listen: false).deleteBill(bill.id!, isEstimate: true);
                                  }
                                },
                             ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
