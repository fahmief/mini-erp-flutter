import 'package:material_ui/material_ui.dart';

import 'inventory.dart';
import 'inventory_forms.dart';
import 'inventory_pages.dart';
import 'purchase_order.dart';
import 'purchase_orders_view_model.dart';

class PurchaseOrderEditor extends StatefulWidget {
  const PurchaseOrderEditor({super.key, required this.model, this.original});

  final PurchaseOrdersViewModel model;
  final PurchaseOrder? original;

  @override
  State<PurchaseOrderEditor> createState() => _PurchaseOrderEditorState();
}

class _PurchaseOrderEditorState extends State<PurchaseOrderEditor> {
  late Future<PurchaseOptions> _options = widget.model.draftOptions();

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          original == null ? 'Buat Purchase Order' : 'Ubah ${original.number}',
        ),
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<PurchaseOptions>(
          future: _options,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () {
                    final request = widget.model.draftOptions();
                    setState(() {
                      _options = request;
                    });
                  },
                  child: const Text('Data gagal dimuat. Coba lagi'),
                ),
              );
            }
            if (snapshot.data case final options?) {
              return _PurchaseForm(
                model: widget.model,
                options: options,
                original: original,
              );
            }
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }
}

class _PurchaseForm extends StatefulWidget {
  const _PurchaseForm({
    required this.model,
    required this.options,
    required this.original,
  });

  final PurchaseOrdersViewModel model;
  final PurchaseOptions options;
  final PurchaseOrder? original;

  @override
  State<_PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<_PurchaseForm> {
  final _form = GlobalKey<FormState>();
  late DateTime _date =
      widget.original?.date ?? DateUtils.dateOnly(DateTime.now());
  late int? _supplierId = widget.original?.supplier.id;
  late final List<_PurchaseLineFields> _lines = [
    for (final line in widget.original?.lines ?? const <PurchaseLine>[])
      _PurchaseLineFields(
        productId: line.product.id,
        quantity: '${line.input.quantity}',
        unitPrice: '${line.input.unitPrice}',
      ),
    if (widget.original == null) _PurchaseLineFields(),
  ];
  bool _saving = false;
  String? _error;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(9999, 12, 31),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) return;
    if (_lines.isEmpty) {
      setState(() => _error = 'Tambahkan minimal satu barang.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.model.saveDraft(
        original: widget.original,
        supplierId: _supplierId!,
        date: _date,
        items: [for (final line in _lines) line.toInput()],
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ErpInputException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Draf gagal disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    final canOrder =
        options.suppliers.isNotEmpty && options.products.isNotEmpty;
    final selectedSupplier =
        options.suppliers.any((supplier) => supplier.id == _supplierId)
        ? _supplierId
        : null;
    final total = _lines.fold(BigInt.zero, (sum, line) => sum + line.subtotal);
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _form,
            child: Column(
              children: [
                Expanded(
                  child: AbsorbPointer(
                    absorbing: _saving,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!canOrder)
                            const Text(
                              'Siapkan pemasok dan produk aktif di Master Data.',
                            ),
                          DropdownButtonFormField<int>(
                            key: const ValueKey('po-supplier'),
                            initialValue: selectedSupplier,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pemasok',
                            ),
                            items: [
                              for (final supplier in options.suppliers)
                                DropdownMenuItem(
                                  value: supplier.id,
                                  child: Text(
                                    '${supplier.name} (${supplier.code})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _supplierId = value),
                            validator: (value) =>
                                value == null ? 'Pilih pemasok aktif.' : null,
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: _pickDate,
                              icon: const Icon(Icons.event_outlined),
                              label: Text(
                                'Tanggal PO · ${MaterialLocalizations.of(context).formatCompactDate(_date)}',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (var index = 0; index < _lines.length; index++)
                            _lineCard(_lines[index], index),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: !canOrder
                                  ? null
                                  : () => setState(
                                      () => _lines.add(_PurchaseLineFields()),
                                    ),
                              icon: const Icon(Icons.add),
                              label: const Text('Tambah barang'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_error case final error?)
                        Text(
                          error,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      Text(
                        'Total ${rupiahTotal(total)}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      FilledButton(
                        onPressed: _saving || !canOrder ? null : _save,
                        child: Text(_saving ? 'Menyimpan…' : 'Simpan draf'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lineCard(_PurchaseLineFields line, int index) {
    final products = widget.options.products;
    final selected = products
        .where((product) => product.id == line.productId)
        .firstOrNull;
    return Card(
      key: ObjectKey(line),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Barang ${index + 1}'),
                IconButton(
                  tooltip: 'Hapus barang ${index + 1}',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => _lines.remove(line)),
                ),
              ],
            ),
            DropdownButtonFormField<int>(
              key: ValueKey('po-product-$index'),
              initialValue: selected?.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Produk'),
              items: [
                for (final product in products)
                  DropdownMenuItem(
                    value: product.id,
                    child: Text(
                      '${product.name} (${product.sku})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              validator: (value) =>
                  value == null ? 'Pilih produk aktif.' : null,
              onChanged: (value) => setState(() => line.productId = value),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey('po-quantity-$index'),
                    initialValue: line.quantity,
                    decoration: InputDecoration(
                      labelText: selected == null
                          ? 'Jumlah'
                          : 'Jumlah (${selected.unit})',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) => positiveIntegerError(value, 'Jumlah'),
                    onChanged: (value) => setState(() => line.quantity = value),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('po-price-$index'),
                    initialValue: line.unitPrice,
                    decoration: const InputDecoration(
                      labelText: 'Harga beli (Rp)',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) => positiveIntegerError(value, 'Harga'),
                    onChanged: (value) =>
                        setState(() => line.unitPrice = value),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseLineFields {
  _PurchaseLineFields({
    this.productId,
    this.quantity = '1',
    this.unitPrice = '',
  });

  int? productId;
  String quantity;
  String unitPrice;

  int? get _quantity => int.tryParse(quantity.trim(), radix: 10);
  int? get _unitPrice => int.tryParse(unitPrice.trim(), radix: 10);

  BigInt get subtotal {
    final count = _quantity ?? 0;
    final price = _unitPrice ?? 0;
    return count > 0 && price > 0
        ? BigInt.from(count) * BigInt.from(price)
        : BigInt.zero;
  }

  PurchaseItemInput toInput() =>
      PurchaseItemInput(productId!, _quantity!, _unitPrice!);
}
