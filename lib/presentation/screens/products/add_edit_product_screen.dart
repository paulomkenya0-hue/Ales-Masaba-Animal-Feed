
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/strings_sw.dart';
import '../../providers/product_provider.dart';
import '../../../data/models/product_model.dart';

class AddEditProductScreen extends StatefulWidget {
  final ProductModel? product;

  const AddEditProductScreen({
    super.key,
    this.product,
  });

  @override
  State<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState
    extends State<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _buyingCtrl;
  late TextEditingController _retailCtrl;
  late TextEditingController _wholesaleCtrl;
  late TextEditingController _quantityCtrl;
  late TextEditingController _lowStockCtrl;
  late TextEditingController _barcodeCtrl;

  String _unit = 'Kg';
  String? _categoryId;

  bool _isSaving = false;
  bool _isSaved = false;

  final _units = const [
    'Kg',
    'Gunia',
    'Lita',
    'Kipande',
  ];

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();

    final p = widget.product;

    _nameCtrl = TextEditingController(
      text: p?.name ?? '',
    );

    _buyingCtrl = TextEditingController(
      text: p?.buyingPrice.toString() ?? '',
    );

    _retailCtrl = TextEditingController(
      text: p?.retailPrice.toString() ?? '',
    );

    _wholesaleCtrl = TextEditingController(
      text: p?.wholesalePrice.toString() ?? '',
    );

    _quantityCtrl = TextEditingController(
      text: p?.quantity.toString() ?? '',
    );

    _lowStockCtrl = TextEditingController(
      text: p?.lowStockLimit.toString() ?? '10',
    );

    _barcodeCtrl = TextEditingController(
      text: p?.barcode ?? '',
    );

    _unit = p?.unit ?? 'Kg';
    _categoryId = p?.categoryId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _buyingCtrl.dispose();
    _retailCtrl.dispose();
    _wholesaleCtrl.dispose();
    _quantityCtrl.dispose();
    _lowStockCtrl.dispose();
    _barcodeCtrl.dispose();

    super.dispose();
  }

  String? _validateNumber(
    String? value, {
    bool required = true,
  }) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return required ? SW.required : null;
    }

    final number = double.tryParse(text);

    if (number == null || !number.isFinite) {
      return 'Weka namba sahihi';
    }

    if (number < 0) {
      return 'Kiasi hakiwezi kuwa hasi';
    }

    return null;
  }

  void _showMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);

    messenger?.hideCurrentSnackBar();

    messenger?.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _save() async {
    if (_isSaving || _isSaved || !mounted) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final provider = context.read<ProductProvider>();

    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);

    setState(() {
      _isSaving = true;
    });

    try {
      final now = DateTime.now().toIso8601String();

      final product = ProductModel(
        id: widget.product?.id,
        name: _nameCtrl.text.trim(),
        categoryId: _categoryId,
        buyingPrice:
            double.tryParse(_buyingCtrl.text.trim()) ?? 0,
        retailPrice:
            double.tryParse(_retailCtrl.text.trim()) ?? 0,
        wholesalePrice:
            double.tryParse(_wholesaleCtrl.text.trim()) ?? 0,
        quantity:
            double.tryParse(_quantityCtrl.text.trim()) ?? 0,
        unit: _unit,
        lowStockLimit:
            double.tryParse(_lowStockCtrl.text.trim()) ?? 10,
        barcode: _barcodeCtrl.text.trim().isEmpty
            ? null
            : _barcodeCtrl.text.trim(),
        createdAt: widget.product?.createdAt ?? now,
        updatedAt: now,
      );

      final ok = _isEditing
          ? await provider.updateProduct(product)
          : await provider.addProduct(product);

      if (!mounted) return;

      if (!ok) {
        _showMessage(
          'Imeshindikana kuhifadhi bidhaa. Hakiki taarifa zako.',
        );
        return;
      }

      setState(() {
        _isSaved = true;
      });

      _showMessage(
        _isEditing
            ? 'Taarifa za bidhaa zimeboreshwa.'
            : 'Bidhaa imehifadhiwa kikamilifu.',
      );

      if (navigator.mounted &&
          route?.isCurrent == true &&
          navigator.canPop()) {
        try {
          await navigator.maybePop();
        } catch (error, stackTrace) {
          debugPrint('Navigation error: $error');
          debugPrintStack(stackTrace: stackTrace);

          if (mounted) {
            _showMessage(
              'Bidhaa imehifadhiwa. Rudi kwenye orodha ya bidhaa.',
            );
          }
        }
      }
    } catch (error, stackTrace) {
      debugPrint('Product save error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showMessage(
          'Hitilafu imetokea. Hakiki orodha ya bidhaa kabla ya kujaribu tena.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showAddCategoryDialog() async {
    if (_isSaving || _isSaved) return;

    String categoryName = '';

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(SW.newCategory),
        content: TextField(
          autofocus: true,
          onChanged: (value) {
            categoryName = value;
          },
          decoration: const InputDecoration(
            hintText: 'mf. Pumba, Vitamini, Dawa',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
            },
            child: const Text(SW.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(
                categoryName.trim(),
              );
            },
            child: const Text(SW.save),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty || !mounted) {
      return;
    }

    try {
      final newId = await context
          .read<ProductProvider>()
          .addCategory(name);

      if (!mounted) return;

      if (newId != null) {
        setState(() {
          _categoryId = newId;
        });

        _showMessage(
          'Kundi "$name" limeongezwa.',
        );
      } else {
        _showMessage(
          'Imeshindikana kuongeza kundi.',
        );
      }
    } catch (error) {
      debugPrint('Category error: $error');

      _showMessage(
        'Hitilafu imetokea wakati wa kuongeza kundi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        context.watch<ProductProvider>().categories;

    final categoryItems =
        <DropdownMenuItem<String>>[];

    final categoryIds = <String>{};

    for (final category in categories) {
      final id = category.id;

      if (id != null && categoryIds.add(id)) {
        categoryItems.add(
          DropdownMenuItem<String>(
            value: id,
            child: Text(category.name),
          ),
        );
      }
    }

    final selectedCategory =
        categoryIds.contains(_categoryId)
            ? _categoryId
            : null;

    final availableUnits = <String>{
      ..._units,
      _unit,
    }.toList();

    final locked = _isSaving || _isSaved;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? SW.editProduct
              : SW.addProduct,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                enabled: !locked,
                decoration: const InputDecoration(
                  labelText: SW.productName,
                ),
                validator: (value) =>
                    value == null ||
                            value.trim().isEmpty
                        ? SW.required
                        : null,
              ),

              const SizedBox(height: 14),

              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: SW.category,
                      ),
                      items: categoryItems,
                      onChanged: locked
                          ? null
                          : (value) {
                              setState(() {
                                _categoryId = value;
                              });
                            },
                    ),
                  ),

                  const SizedBox(width: 8),

                  Padding(
                    padding: const EdgeInsets.only(
                      top: 4,
                    ),
                    child: IconButton.filledTonal(
                      icon: const Icon(Icons.add),
                      tooltip: SW.newCategory,
                      onPressed: locked
                          ? null
                          : _showAddCategoryDialog,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _buyingCtrl,
                      enabled: !locked,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: SW.buyingPrice,
                      ),
                      validator: (value) =>
                          _validateNumber(value),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: TextFormField(
                      controller: _retailCtrl,
                      enabled: !locked,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: SW.retailPrice,
                      ),
                      validator: (value) =>
                          _validateNumber(value),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              TextFormField(
                controller: _wholesaleCtrl,
                enabled: !locked,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: SW.wholesalePrice,
                ),
                validator: (value) =>
                    _validateNumber(
                  value,
                  required: false,
                ),
              ),

              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityCtrl,
                      enabled: !locked,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: SW.quantity,
                      ),
                      validator: (value) =>
                          _validateNumber(value),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _unit,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: SW.unit,
                      ),
                      items: availableUnits
                          .map(
                            (unit) => DropdownMenuItem<String>(
                              value: unit,
                              child: Text(unit),
                            ),
                          )
                          .toList(),
                      onChanged: locked
                          ? null
                          : (value) {
                              setState(() {
                                _unit = value ?? 'Kg';
                              });
                            },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              TextFormField(
                controller: _lowStockCtrl,
                enabled: !locked,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: SW.lowStockLimit,
                ),
                validator: (value) =>
                    _validateNumber(
                  value,
                  required: false,
                ),
              ),

              const SizedBox(height: 14),

              TextFormField(
                controller: _barcodeCtrl,
                enabled: !locked,
                decoration: const InputDecoration(
                  labelText: '${SW.barcode} (Hiari)',
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: locked ? null : _save,
                  child: _isSaving
                      ? const Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Inahifadhi...'),
                          ],
                        )
                      : Text(
                          _isSaved
                              ? 'Imehifadhiwa'
                              : SW.save,
                        ),
                ),
              ),

              if (_isSaved) ...[
                const SizedBox(height: 16),
                const Text(
                  'Bidhaa imehifadhiwa. Unaweza kurudi kwenye orodha ya bidhaa.',
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
