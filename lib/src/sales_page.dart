import 'package:material_ui/material_ui.dart';

import 'inventory.dart';
import 'inventory_forms.dart';
import 'inventory_pages.dart';
import 'sales.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({
    super.key,
    required this.stock,
    required this.saving,
    required this.onSave,
  });

  final List<StockBalance> stock;
  final bool saving;
  final Future<Sale> Function(List<SaleItemInput>) onSave;

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final _cart = <int, int>{};
  String? _error;
  String? _confirmation;
  bool _submitting = false;

  bool get _busy => _submitting || widget.saving;

  Future<void> _openItem({int? productId}) async {
    if (_busy) return;
    final editing = productId != null;
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CartItemDialog(
        stock: editing
            ? widget.stock
            : widget.stock
                  .where((balance) => balance.product.isActive)
                  .toList(),
        productId: productId,
        initialQuantity: editing ? _cart[productId]! : 1,
        onSave: (id, quantity) {
          final previous = editing ? 0 : _cart[id] ?? 0;
          final combined = BigInt.from(previous) + BigInt.from(quantity);
          if (!combined.isValidInt) {
            throw const ErpInputException('Jumlah produk terlalu besar.');
          }
          setState(() {
            _cart[id] = combined.toInt();
            _error = null;
            _confirmation = null;
          });
        },
      ),
    );
  }

  void _removeItem(int productId) {
    setState(() {
      _cart.remove(productId);
      _error = null;
    });
  }

  Future<void> _checkout() async {
    if (_busy || _cart.isEmpty) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final sale = await widget.onSave([
        for (final entry in _cart.entries)
          SaleItemInput(productId: entry.key, quantity: entry.value),
      ]);
      if (!mounted) return;
      setState(() {
        _cart.clear();
        _confirmation =
            'Penjualan #${sale.id} tersimpan · ${_formatTotal(sale.total)}';
      });
    } on ErpInputException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal menyimpan penjualan. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasActiveProduct = widget.stock.any(
      (balance) => balance.product.isActive,
    );
    final rows = [
      for (final balance in widget.stock)
        if (_cart[balance.product.id] case final int quantity)
          (
            balance: balance,
            item: SaleItem(
              product: balance.product,
              quantity: quantity,
              unitPrice: balance.product.sellingPrice,
            ),
          ),
    ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              if (widget.stock.isEmpty)
                const InventoryEmptyState(
                  message:
                      'Tambahkan produk dari menu Produk untuk mulai menjual.',
                )
              else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _busy || !hasActiveProduct ? null : _openItem,
                    icon: const Icon(Icons.add_shopping_cart_outlined),
                    label: const Text('Tambah ke keranjang'),
                  ),
                ),
                const SizedBox(height: 12),
                if (_confirmation case final message?)
                  Semantics(
                    liveRegion: true,
                    child: Card(
                      color: theme.colorScheme.primaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.check_circle_outline),
                        title: Text(message),
                        textColor: theme.colorScheme.onPrimaryContainer,
                        iconColor: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  )
                else if (_cart.isEmpty)
                  InventoryEmptyState(
                    message: hasActiveProduct
                        ? 'Keranjang masih kosong.'
                        : 'Aktifkan produk dari menu Produk untuk mulai menjual.',
                  ),
                for (final row in rows)
                  Card(
                    child: ListTile(
                      title: Text(row.balance.product.name),
                      subtitle: Text(
                        '${row.item.quantity} × ${rupiah(row.item.unitPrice)}'
                        '\n${row.balance.product.sku} · Stok ${row.balance.available}',
                      ),
                      isThreeLine: true,
                      onTap: _busy
                          ? null
                          : () => _openItem(productId: row.item.productId),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Ubah jumlah ${row.balance.product.name}',
                            onPressed: _busy
                                ? null
                                : () =>
                                      _openItem(productId: row.item.productId),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip:
                                'Hapus ${row.balance.product.name} dari keranjang',
                            onPressed: _busy
                                ? null
                                : () => _removeItem(row.item.productId),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (_cart.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Text('Total', style: theme.textTheme.titleMedium),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _formatTotal(
                          totalSaleItems(rows.map((row) => row.item)),
                        ),
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _busy ? null : _checkout,
                  icon: const Icon(Icons.check),
                  label: Text(_busy ? 'Menyimpan…' : 'Simpan penjualan'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CartItemDialog extends StatefulWidget {
  const _CartItemDialog({
    required this.stock,
    required this.productId,
    required this.initialQuantity,
    required this.onSave,
  });

  final List<StockBalance> stock;
  final int? productId;
  final int initialQuantity;
  final void Function(int productId, int quantity) onSave;

  @override
  State<_CartItemDialog> createState() => _CartItemDialogState();
}

class _CartItemDialogState extends State<_CartItemDialog> {
  late final _quantity = TextEditingController(
    text: '${widget.initialQuantity}',
  );
  late int? _productId =
      widget.productId ??
      (widget.stock.length == 1 ? widget.stock.single.product.id : null);

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.productId != null;
    final selected = widget.stock
        .where((balance) => balance.product.id == _productId)
        .firstOrNull;
    return SaveDialog(
      title: editing ? 'Ubah jumlah' : 'Tambah ke keranjang',
      submitLabel: editing ? 'Simpan jumlah' : 'Tambah',
      onSave: () async =>
          widget.onSave(_productId!, int.parse(_quantity.text.trim())),
      fields: [
        if (editing)
          Text(selected!.product.name)
        else
          DropdownButtonFormField<int>(
            key: const ValueKey('sale-product'),
            initialValue: _productId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Produk'),
            items: [
              for (final balance in widget.stock)
                DropdownMenuItem(
                  value: balance.product.id,
                  child: Text(
                    '${balance.product.name} (${balance.product.sku})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) => setState(() => _productId = id),
            validator: (id) => id == null ? 'Pilih produk.' : null,
          ),
        if (selected != null) Text('Stok tersedia ${selected.available} unit'),
        TextFormField(
          key: const ValueKey('sale-quantity'),
          controller: _quantity,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Jumlah jual'),
          validator: (value) => positiveIntegerError(value, 'Jumlah'),
        ),
      ],
    );
  }
}

String _formatTotal(BigInt amount) {
  if (amount.isValidInt) return rupiah(amount.toInt());
  final groups = amount.toString().replaceAll(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    '.',
  );
  return 'Rp$groups';
}
