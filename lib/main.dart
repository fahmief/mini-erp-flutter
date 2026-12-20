import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'src/erp_database.dart';
import 'src/inventory.dart';
import 'src/inventory_forms.dart';
import 'src/inventory_pages.dart';
import 'src/inventory_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MiniErpApp(repository: SqliteInventoryRepository(openErpDatabase)));
}

class MiniErpApp extends StatelessWidget {
  const MiniErpApp({super.key, required this.repository});

  final InventoryRepository repository;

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
      home: _InventoryHome(repository: repository),
    );
  }
}

class _InventoryHome extends StatefulWidget {
  const _InventoryHome({required this.repository});

  final InventoryRepository repository;

  @override
  State<_InventoryHome> createState() => _InventoryHomeState();
}

class _InventoryHomeState extends State<_InventoryHome> {
  late final InventoryViewModel _model;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _model = InventoryViewModel(widget.repository);
    unawaited(_model.refresh());
  }

  @override
  void dispose() {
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

  Future<void> _openReceipt() async {
    if (_model.saving) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReceiptDialog(
        model: _model,
        products: [for (final balance in _model.stock) balance.product],
      ),
    );
    if (mounted && saved == true) _showMessage('Barang masuk tersimpan.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        final productsPage = _page == 0;
        return Scaffold(
          appBar: AppBar(title: Text(productsPage ? 'Produk' : 'Stok')),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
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
                  child: _model.loading && _model.stock.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: IndexedStack(
                              index: _page,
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
              : productsPage
              ? FloatingActionButton.extended(
                  onPressed: _openEditor,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah produk'),
                )
              : _model.stock.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: _openReceipt,
                  icon: const Icon(Icons.move_to_inbox_outlined),
                  label: const Text('Barang masuk'),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _page,
            onDestinationSelected: (page) => setState(() => _page = page),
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
            ],
          ),
        );
      },
    );
  }
}
