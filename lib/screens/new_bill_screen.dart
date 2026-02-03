import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:solar_billing/models/bill_item_model.dart';
import 'package:solar_billing/models/bill_model.dart';
import 'package:solar_billing/models/item_model.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/providers/item_provider.dart';
import 'package:solar_billing/widgets/item_row_widget.dart';
import 'package:solar_billing/widgets/total_card_widget.dart';

class NewBillScreen extends StatefulWidget {
  final BillModel? existingBill;

  const NewBillScreen({super.key, this.existingBill});

  @override
  State<NewBillScreen> createState() => _NewBillScreenState();
}

class _NewBillScreenState extends State<NewBillScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  List<BillItemModel> _billItems = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingBill?.customerName ?? '');
    _phoneController = TextEditingController(text: widget.existingBill?.customerPhone ?? '');

    if (widget.existingBill != null) {
      _billItems = List.from(widget.existingBill!.items);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  double get _totalAmount {
    return _billItems.fold(0, (sum, item) => sum + item.lineTotal);
  }

  void _addItem(ItemModel item) {
    setState(() {
      _billItems.add(BillItemModel(
        itemId: item.id!,
        qty: 1, // Default qty
        unitPrice: item.defaultPrice,
        lineTotal: item.defaultPrice,
        itemName: item.name,
        itemUnit: item.unit,
      ));
    });
  }

  void _updateItem(int index, BillItemModel updatedItem) {
    setState(() {
      _billItems[index] = updatedItem;
    });
  }

  void _removeItem(int index) {
    setState(() {
      _billItems.removeAt(index);
    });
  }

  void _showItemSelectionSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Consumer<ItemProvider>(
          builder: (context, provider, child) {
            // Ensure items are loaded
            if (provider.items.isEmpty && !provider.isLoading) {
               provider.loadItems();
            }

            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Select Item', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: provider.items.isEmpty
                      ? const Center(child: Text('No items available. Add items first.'))
                      : ListView.builder(
                          itemCount: provider.items.length,
                          itemBuilder: (context, index) {
                            final item = provider.items[index];
                            return ListTile(
                              title: Text(item.name),
                              subtitle: Text('${item.defaultPrice} / ${item.unit}'),
                              onTap: () {
                                _addItem(item);
                                Navigator.pop(context);
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _saveBill() async {
    if (_formKey.currentState!.validate()) {
      if (_billItems.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one item')),
        );
        return;
      }

      final bill = BillModel(
        id: widget.existingBill?.id,
        customerName: _nameController.text,
        customerPhone: _phoneController.text,
        date: widget.existingBill?.date ?? DateTime.now(),
        total: _totalAmount,
        lastUpdated: DateTime.now(),
        items: _billItems,
      );

      final provider = Provider.of<BillProvider>(context, listen: false);

      try {
        if (widget.existingBill == null) {
          await provider.addBill(bill);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bill Saved')));
            Navigator.pop(context);
          }
        } else {
          await provider.updateBill(bill);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bill Updated')));
            Navigator.pop(context);
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingBill == null ? 'New Estimate' : 'Edit Bill'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveBill,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _billItems.length,
              itemBuilder: (context, index) {
                return ItemRowWidget(
                  key: ValueKey(_billItems[index].itemId.toString() + index.toString()), // simple key
                  item: _billItems[index],
                  onChanged: (updatedItem) => _updateItem(index, updatedItem),
                  onRemove: () => _removeItem(index),
                );
              },
            ),
          ),
          TotalCardWidget(total: _totalAmount),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _showItemSelectionSheet,
                icon: const Icon(Icons.add),
                label: const Text('Add Item'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
