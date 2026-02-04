import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:solar_billing/models/bill_item_model.dart';
import 'package:solar_billing/models/bill_model.dart';
import 'package:solar_billing/models/item_model.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/providers/item_provider.dart';
import 'package:solar_billing/providers/category_provider.dart';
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
  late TextEditingController _discountController;
  List<BillItemModel> _billItems = [];
  bool _isDraftLoaded = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existingBill?.customerName ?? '');
    _phoneController = TextEditingController(text: widget.existingBill?.customerPhone ?? '');
    _discountController = TextEditingController(text: widget.existingBill?.discount?.toString() ?? '0');

    if (widget.existingBill != null) {
      _billItems = List.from(widget.existingBill!.items);
    } else {
      // Only load draft if creating a NEW bill
      _loadDraft();
    }

    // Auto-save listeners
    _nameController.addListener(_saveDraft);
    _phoneController.addListener(_saveDraft);
    _discountController.addListener(_saveDraft);
  }

  @override
  void dispose() {
    _nameController.removeListener(_saveDraft);
    _phoneController.removeListener(_saveDraft);
    _discountController.removeListener(_saveDraft);
    _nameController.dispose();
    _phoneController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  // --- Draft Logic ---
  Future<void> _saveDraft() async {
    // Don't save draft if we are editing an existing valid bill
    if (widget.existingBill != null) return;
    
    // Don't save if loaded draft hasn't finished (prevent overwriting with empty)
    // if (!_isDraftLoaded) return; // Actually, we might want to overwrite if user types fast.
    // Let's safe guard:
    
    final prefs = await SharedPreferences.getInstance();
    final draftData = {
      'customerName': _nameController.text,
      'customerPhone': _phoneController.text,
      'discount': _discountController.text,
      'items': _billItems.map((e) => e.toMap()).toList(),
    };
    await prefs.setString('bill_draft', jsonEncode(draftData));
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('bill_draft')) {
      setState(() { _isDraftLoaded = true; });
      return;
    }

    try {
      final draftString = prefs.getString('bill_draft');
      if (draftString != null) {
        final data = jsonDecode(draftString) as Map<String, dynamic>;
        
        // Only verify mount if using context, but here we just set state
        if (!mounted) return;

        setState(() {
          _nameController.text = data['customerName'] ?? '';
          _phoneController.text = data['customerPhone'] ?? '';
          _discountController.text = data['discount'] ?? '0';
          
          if (data['items'] != null) {
            _billItems = (data['items'] as List).map((e) => BillItemModel.fromMap(e)).toList();
          }
          _isDraftLoaded = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('Draft restored form previous session'), duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      debugPrint('Error loading draft: $e');
      _clearDraft(); // Corrupt draft
    }
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bill_draft');
    if (widget.existingBill == null && mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('Draft Cleared')),
        );
       setState(() {
         _nameController.clear();
         _phoneController.clear();
         _discountController.text = '0';
         _billItems.clear();
       });
    }
  }
  // -------------------

  double get _subTotal {
    return _billItems.fold(0, (sum, item) => sum + item.lineTotal);
  }

  double get _discount {
    return double.tryParse(_discountController.text) ?? 0;
  }

  double get _totalAmount {
    return _subTotal - _discount;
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
    _saveDraft();
  }

  void _updateItem(int index, BillItemModel updatedItem) {
    setState(() {
      _billItems[index] = updatedItem;
    });
    _saveDraft();
  }

  void _removeItem(int index) {
    setState(() {
      _billItems.removeAt(index);
    });
    _saveDraft();
  }

  void _showItemSelectionSheet() {
    int? selectedCategoryFilter;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.8,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            const Icon(Icons.inventory_2, color: Color(0xFF1A237E)),
                            const SizedBox(width: 8),
                            Text(
                              'Select Item',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1A237E),
                                  ),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            )
                          ],
                        ),
                      ),
                      // Category Filter
                      Consumer<CategoryProvider>(
                        builder: (context, catProvider, child) {
                          if (catProvider.categories.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                FilterChip(
                                  label: const Text('All'),
                                  selected: selectedCategoryFilter == null,
                                  onSelected: (selected) {
                                    setSheetState(() => selectedCategoryFilter = null);
                                  },
                                  selectedColor: const Color(0xFF1A237E).withOpacity(0.2),
                                  checkmarkColor: const Color(0xFF1A237E),
                                ),
                                ...catProvider.categories.map((cat) {
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 8.0),
                                    child: FilterChip(
                                      label: Text(cat.name),
                                      selected: selectedCategoryFilter == cat.id,
                                      onSelected: (selected) {
                                        setSheetState(() => selectedCategoryFilter = selected ? cat.id : null);
                                      },
                                      selectedColor: Colors.deepPurple.withOpacity(0.2),
                                      checkmarkColor: Colors.deepPurple,
                                    ),
                                  );
                                }),
                              ],
                            ),
                          );
                        },
                      ),
                      const Divider(),
                      Expanded(
                        child: Consumer<ItemProvider>(
                          builder: (context, provider, child) {
                            if (provider.items.isEmpty && !provider.isLoading) {
                              provider.loadItems();
                            }

                            final filteredItems = selectedCategoryFilter == null
                                ? provider.items
                                : provider.items.where((i) => i.categoryId == selectedCategoryFilter).toList();

                            if (filteredItems.isEmpty) {
                              return const Center(child: Text('No items found.'));
                            }

                            return ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredItems.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final item = filteredItems[index];
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: ListTile(
                                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text('${item.defaultPrice} / ${item.unit}'),
                                    trailing: const Icon(Icons.add_circle_outline, color: Color(0xFF1A237E)),
                                    onTap: () {
                                      _addItem(item);
                                      Navigator.pop(context);
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _saveBill({required bool isEstimate}) async {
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
        discount: _discount,
        isEstimate: isEstimate,
        lastUpdated: DateTime.now(),
        items: _billItems,
      );

      final provider = Provider.of<BillProvider>(context, listen: false);

      try {
        if (widget.existingBill == null) {
          await provider.addBill(bill);
          
          // Clear draft after successful creation
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('bill_draft');

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(isEstimate ? 'Estimate Saved' : 'Bill Confirmed')),
            );
            Navigator.pop(context);
          }
        } else {
          await provider.updateBill(bill);
          // Don't clear draft if updating, as we didn't use draft for existing
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(isEstimate ? 'Estimate Updated' : 'Bill Confirmed')),
            );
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
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text(widget.existingBill == null ? 'New Bill' : 'Edit Bill',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (widget.existingBill == null)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear Draft',
              onPressed: _clearDraft,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Customer Name',
                          prefixIcon: const Icon(Icons.person, color: Colors.blueGrey),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _phoneController,
                        decoration: InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: const Icon(Icons.phone, color: Colors.blueGrey),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _billItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'No items added',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 18),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _showItemSelectionSheet,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Items'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A237E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _billItems.length,
                    itemBuilder: (context, index) {
                      return ItemRowWidget(
                        key: ValueKey(_billItems[index].itemId.toString() + index.toString()),
                        item: _billItems[index],
                        onChanged: (updatedItem) => _updateItem(index, updatedItem),
                        onRemove: () => _removeItem(index),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4)),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text('Discount:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _discountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '0.0',
                            prefixText: '- ',
                            prefixStyle: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                            filled: true,
                            fillColor: Colors.red.shade50,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                          ),
                          onChanged: (v) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TotalCardWidget(total: _totalAmount),
                  const SizedBox(height: 16),
                  if (_billItems.isNotEmpty) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showItemSelectionSheet,
                        icon: const Icon(Icons.add),
                        label: const Text('Add More Items'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1A237E),
                          side: const BorderSide(color: Color(0xFF1A237E)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _saveBill(isEstimate: true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF9A825), // Gold
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Estimate', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _saveBill(isEstimate: false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A237E), // Blue
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Confirm Bill', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
