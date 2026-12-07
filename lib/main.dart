import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'src/erp_database.dart';
import 'src/inventory.dart';
import 'src/inventory_forms.dart';
import 'src/inventory_pages.dart';
import 'src/inventory_view_model.dart';
import 'src/master_data.dart';
import 'src/master_data_database.dart';
import 'src/master_data_page.dart';
import 'src/sales.dart';
import 'src/sales_history_page.dart';
import 'src/sales_history_view_model.dart';
import 'src/sales_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = SqliteInventoryRepository(openErpDatabase);
  runApp(
    MiniErpApp(
      repository: repository,
      salesRepository: repository,
      masterDataRepository: const SqliteMasterDataRepository(openErpDatabase),
    ),
  );
}

class MiniErpApp extends StatelessWidget {
  const MiniErpApp({
    super.key,
    required this.repository,
    required this.salesRepository,
    required this.masterDataRepository,
  });

  final InventoryRepository repository;
  final SalesRepository salesRepository;
  final MasterDataRepository masterDataRepository;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xff226147));
    return MaterialApp(
      title: 'Mini ERP Toko',
      debugShowCheckedModeBanner: false,
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: colors.surfaceContainerLow,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: _InventoryHome(
        repository: repository,
        salesRepository: salesRepository,
        masterDataRepository: masterDataRepository,
      ),
    );
  }
}

class _InventoryHome extends StatefulWidget {
  const _InventoryHome({
    required this.repository,
    required this.salesRepository,
    required this.masterDataRepository,
  });

  final InventoryRepository repository;
  final SalesRepository salesRepository;
  final MasterDataRepository masterDataRepository;

  @override
  State<_InventoryHome> createState() => _InventoryHomeState();
}

class _InventoryHomeState extends State<_InventoryHome> {
  late final InventoryViewModel _model;
  late final SalesHistoryViewModel _history;
  _ErpPage _page = _ErpPage.products;

  @override
  void initState() {
    super.initState();
    _model = InventoryViewModel(
      widget.repository,
      widget.salesRepository,
      widget.masterDataRepository,
    );
    _history = SalesHistoryViewModel(widget.salesRepository);
    unawaited(_model.refresh());
  }

  @override
  void dispose() {
    _history.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _openEditor({Product? product}) async {
    if (_model.saving) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductDialog(model: _model, product: product),
    );
    if (mounted && saved == true) _showMessage('Produk tersimpan.');
  }

  Future<void> _openMasterData() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MasterDataPage(repository: widget.masterDataRepository),
      ),
    );
    if (mounted) await _model.refresh();
  }

  Future<void> _openReceipt() async {
    if (_model.saving) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReceiptDialog(
        model: _model,
        products: [
          for (final balance in _model.stock)
            if (balance.product.isActive) balance.product,
        ],
      ),
    );
    if (mounted && saved == true) _showMessage('Barang masuk tersimpan.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<Sale> _saveSale(List<SaleItemInput> items) async {
    final sale = await _model.saveSale(items);
    if (mounted && _page == _ErpPage.history) unawaited(_history.refresh());
    return sale;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        final isHistory = _page == _ErpPage.history;
        return Scaffold(
          appBar: AppBar(
            title: Text(_page.title),
            actions: [
              if (_page == _ErpPage.products)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    onPressed: _openMasterData,
                    icon: const Icon(Icons.layers_outlined),
                    label: const Text('Master data'),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                if (!isHistory)
                  if (_model.loadError case final error?)
                    MaterialBanner(
                      content: Text(error),
                      actions: [
                        TextButton(
                          onPressed: _model.refresh,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                Expanded(
                  child: !isHistory && _model.loading && _model.stock.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: IndexedStack(
                              index: _page.index,
                              children: [
                                ProductsPage(
                                  stock: _model.stock,
                                  onEdit: (product) =>
                                      _openEditor(product: product),
                                  onRefresh: _model.refresh,
                                ),
                                StockPage(
                                  stock: _model.stock,
                                  onRefresh: _model.refresh,
                                ),
                                SalesPage(
                                  stock: _model.stock,
                                  saving: _model.saving,
                                  onSave: _saveSale,
                                ),
                                SalesHistoryPage(model: _history),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          floatingActionButton: _model.saving
              ? null
              : switch (_page) {
                  _ErpPage.products => FloatingActionButton.extended(
                    onPressed: _model.loading && _model.categories.isEmpty
                        ? null
                        : _openEditor,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah produk'),
                  ),
                  _ErpPage.stock
                      when _model.stock.any(
                        (balance) => balance.product.isActive,
                      ) =>
                    FloatingActionButton.extended(
                      onPressed: _openReceipt,
                      icon: const Icon(Icons.move_to_inbox_outlined),
                      label: const Text('Barang masuk'),
                    ),
                  _ => null,
                },
          bottomNavigationBar: NavigationBar(
            selectedIndex: _page.index,
            onDestinationSelected: (index) {
              final destination = _ErpPage.values[index];
              if (destination == _page) return;
              ScaffoldMessenger.of(context).removeCurrentSnackBar();
              setState(() => _page = destination);
              if (destination == _ErpPage.history) {
                unawaited(_history.refresh());
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Produk',
              ),
              NavigationDestination(
                icon: Icon(Icons.warehouse_outlined),
                selectedIcon: Icon(Icons.warehouse),
                label: 'Stok',
              ),
              NavigationDestination(
                icon: Icon(Icons.point_of_sale_outlined),
                selectedIcon: Icon(Icons.point_of_sale),
                label: 'Penjualan',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                label: 'Riwayat',
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _ErpPage {
  products('Produk'),
  stock('Stok'),
  sales('Penjualan'),
  history('Riwayat');

  const _ErpPage(this.title);
  final String title;
}
