import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'inventory.dart';

String rupiah(int value) =>
    'Rp${NumberFormat.decimalPattern('id').format(value)}';

String rupiahTotal(BigInt amount) {
  if (amount.isValidInt) return rupiah(amount.toInt());
  final groups = amount.toString().replaceAll(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    '.',
  );
  return 'Rp$groups';
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({
    super.key,
    required this.stock,
    required this.onEdit,
    required this.onRefresh,
  });

  final List<StockBalance> stock;
  final ValueChanged<Product>? onEdit;
  final RefreshCallback onRefresh;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final onEdit = widget.onEdit;
    final products = widget.stock
        .map((balance) => balance.product)
        .where(
          (product) =>
              product.sku.toLowerCase().contains(_query) ||
              product.name.toLowerCase().contains(_query),
        );
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          TextField(
            key: const ValueKey('product-search'),
            decoration: const InputDecoration(
              labelText: 'Cari nama atau SKU',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
          ),
          const SizedBox(height: 16),
          if (products.isEmpty)
            InventoryEmptyState(
              message: widget.stock.isEmpty
                  ? 'Tambahkan produk untuk mulai mencatat stok.'
                  : 'Produk yang cocok tidak ditemukan.',
            ),
          for (final product in products)
            Card(
              child: ListTile(
                isThreeLine: true,
                title: Text(product.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${product.sku} · ${rupiah(product.sellingPrice)}'),
                    Text(
                      '${product.categoryName} · ${product.unit}'
                      ' · Stok minimum ${product.minimumStock}'
                      '${product.isActive ? '' : ' · Nonaktif'}',
                    ),
                  ],
                ),
                trailing: onEdit == null
                    ? null
                    : IconButton(
                        tooltip: 'Ubah ${product.name}',
                        onPressed: () => onEdit(product),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                onTap: onEdit == null ? null : () => onEdit(product),
              ),
            ),
        ],
      ),
    );
  }
}

class StockPage extends StatelessWidget {
  const StockPage({
    super.key,
    required this.stock,
    required this.onRefresh,
    this.onShowMovements,
  });

  final List<StockBalance> stock;
  final RefreshCallback onRefresh;
  final ValueChanged<Product>? onShowMovements;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (stock.isEmpty)
            const InventoryEmptyState(
              message: 'Tambahkan produk dari menu Produk untuk melihat stok.',
            ),
          for (final balance in stock)
            Card(
              child: ListTile(
                isThreeLine: true,
                title: Text(balance.product.name),
                onTap: onShowMovements == null
                    ? null
                    : () => onShowMovements!(balance.product),
                subtitle: Text(
                  '${balance.product.sku}'
                  '${balance.product.isActive ? '' : ' · Nonaktif'}'
                  '\nMasuk ${balance.received} · Terjual ${balance.sold}'
                  '${balance.belowMinimum ? ' · Di bawah minimum' : ''}',
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: balance.belowMinimum
                        ? colors.errorContainer
                        : colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${balance.available} unit',
                    style: TextStyle(
                      color: balance.belowMinimum
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class InventoryEmptyState extends StatelessWidget {
  const InventoryEmptyState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 12),
      child: Center(child: Text(message, textAlign: TextAlign.center)),
    );
  }
}
