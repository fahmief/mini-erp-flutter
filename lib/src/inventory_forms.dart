import 'package:material_ui/material_ui.dart';

import 'inventory.dart';
import 'inventory_view_model.dart';
import 'master_data.dart';

class ProductDialog extends StatefulWidget {
  const ProductDialog({super.key, required this.model, this.product});

  final InventoryViewModel model;
  final Product? product;

  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  late final _sku = TextEditingController(text: widget.product?.sku);
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(
    text: widget.product?.sellingPrice.toString(),
  );
  late final _unit = TextEditingController(
    text: widget.product?.unit ?? defaultProductUnit,
  );
  late final _minimumStock = TextEditingController(
    text: (widget.product?.minimumStock ?? 0).toString(),
  );
  late final _categories = [
    for (final category in widget.model.categories)
      if (category.isActive || category.id == widget.product?.categoryId)
        category,
  ];
  late int? _categoryId =
      widget.product?.categoryId ??
      (_categories.any((category) => category.id == defaultProductCategoryId)
          ? defaultProductCategoryId
          : _categories.firstOrNull?.id);
  late bool _isActive = widget.product?.isActive ?? true;

  @override
  void dispose() {
    _sku.dispose();
    _name.dispose();
    _price.dispose();
    _unit.dispose();
    _minimumStock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.product != null;
    return SaveDialog(
      title: editing ? 'Ubah produk' : 'Tambah produk',
      onSave: () => widget.model.saveProduct(
        original: widget.product,
        sku: _sku.text,
        name: _name.text,
        sellingPrice: int.parse(_price.text.trim()),
        categoryId: _categoryId!,
        unit: _unit.text,
        minimumStock: int.parse(_minimumStock.text.trim()),
        isActive: _isActive,
      ),
      fields: [
        TextFormField(
          key: const ValueKey('product-sku'),
          controller: _sku,
          readOnly: editing,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'SKU'),
          validator: (value) =>
              requiredFieldError(value, 'Masukkan SKU produk.'),
          textInputAction: TextInputAction.next,
        ),
        TextFormField(
          key: const ValueKey('product-name'),
          controller: _name,
          decoration: const InputDecoration(labelText: 'Nama produk'),
          validator: (value) =>
              requiredFieldError(value, 'Masukkan nama produk.'),
          textInputAction: TextInputAction.next,
        ),
        TextFormField(
          key: const ValueKey('product-price'),
          controller: _price,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Harga jual (Rp)'),
          validator: (value) => positiveIntegerError(value, 'Harga'),
        ),
        DropdownButtonFormField<int>(
          key: const ValueKey('product-category'),
          initialValue: _categoryId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Kategori',
            helperText: _categories.isEmpty
                ? 'Tambahkan kategori aktif dari Master data.'
                : null,
          ),
          items: [
            for (final category in _categories)
              DropdownMenuItem(
                value: category.id,
                child: Text(
                  category.isActive
                      ? category.name
                      : '${category.name} (nonaktif)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: _categories.isEmpty
              ? null
              : (id) => setState(() => _categoryId = id),
          validator: (id) => id == null ? 'Pilih kategori.' : null,
        ),
        TextFormField(
          key: const ValueKey('product-unit'),
          controller: _unit,
          decoration: const InputDecoration(labelText: 'Satuan'),
          validator: (value) => requiredFieldError(value, 'Masukkan satuan.'),
          textInputAction: TextInputAction.next,
        ),
        TextFormField(
          key: const ValueKey('product-minimum-stock'),
          controller: _minimumStock,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Stok minimum'),
          validator: (value) {
            final minimum = int.tryParse(value?.trim() ?? '', radix: 10);
            if (minimum == null || minimum < 0) {
              return 'Stok minimum harus berupa bilangan bulat nol atau lebih.';
            }
            return null;
          },
        ),
        if (editing)
          SwitchListTile(
            key: const ValueKey('product-active'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Produk aktif'),
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
          ),
      ],
    );
  }
}

class ReceiptDialog extends StatefulWidget {
  const ReceiptDialog({super.key, required this.model, required this.products});

  final InventoryViewModel model;
  final List<Product> products;

  @override
  State<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<ReceiptDialog> {
  final _quantity = TextEditingController();
  late int? _productId = widget.products.length == 1
      ? widget.products.single.id
      : null;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SaveDialog(
      title: 'Barang masuk',
      onSave: () => widget.model.receiveStock(
        productId: _productId!,
        quantity: int.parse(_quantity.text.trim()),
      ),
      fields: [
        DropdownButtonFormField<int>(
          key: const ValueKey('receipt-product'),
          initialValue: _productId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Produk'),
          items: [
            for (final product in widget.products)
              DropdownMenuItem(
                value: product.id,
                child: Text(
                  '${product.name} (${product.sku})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) => setState(() => _productId = id),
          validator: (id) => id == null ? 'Pilih produk.' : null,
        ),
        TextFormField(
          key: const ValueKey('receipt-quantity'),
          controller: _quantity,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Jumlah masuk'),
          validator: (value) => positiveIntegerError(value, 'Jumlah'),
        ),
      ],
    );
  }
}

class SaveDialog extends StatefulWidget {
  const SaveDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.onSave,
    this.submitLabel = 'Simpan',
  });

  final String title;
  final List<Widget> fields;
  final Future<void> Function() onSave;
  final String submitLabel;

  @override
  State<SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends State<SaveDialog> {
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.of(context).pop(true);
    } on ErpInputException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.title),
        scrollable: true,
        content: Form(
          key: _form,
          child: AbsorbPointer(
            absorbing: _saving,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final field in widget.fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: field,
                  ),
                if (_error case final error?)
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? 'Menyimpan…' : widget.submitLabel),
          ),
        ],
      ),
    );
  }
}

String? requiredFieldError(String? value, String message) {
  return value == null || value.trim().isEmpty ? message : null;
}

String? positiveIntegerError(String? value, String field) {
  final text = value?.trim() ?? '';
  final parsed = int.tryParse(text, radix: 10);
  if (parsed == null || parsed <= 0) {
    return '$field harus berupa bilangan bulat positif.';
  }
  return null;
}
