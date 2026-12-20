import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'src/account_database.dart';
import 'src/account_view_model.dart';
import 'src/accounts.dart';
import 'src/accounts_page.dart';
import 'src/erp_database.dart';
import 'src/goods_receipt.dart';
import 'src/goods_receipt_database.dart';
import 'src/goods_receipt_history_page.dart';
import 'src/inventory.dart';
import 'src/inventory_forms.dart';
import 'src/inventory_pages.dart';
import 'src/inventory_view_model.dart';
import 'src/master_data.dart';
import 'src/master_data_database.dart';
import 'src/master_data_page.dart';
import 'src/purchase_order.dart';
import 'src/purchase_order_database.dart';
import 'src/purchase_orders_page.dart';
import 'src/sales.dart';
import 'src/sales_history_page.dart';
import 'src/sales_history_view_model.dart';
import 'src/sales_page.dart';
import 'src/session_home.dart';
import 'src/stock_movements_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final accounts = SqliteAccountRepository(openErpDatabase);
  final repository = SqliteInventoryRepository(
    openErpDatabase,
    accounts.requirePermission,
  );
  runApp(
    MiniErpApp(
      repository: repository,
      salesRepository: repository,
      masterDataRepository: SqliteMasterDataRepository(
        openErpDatabase,
        accounts.requirePermission,
      ),
      accountRepository: accounts,
      purchaseOrderRepository: SqlitePurchaseOrderRepository(
        openErpDatabase,
        accounts.requirePermission,
      ),
      goodsReceiptRepository: SqliteGoodsReceiptRepository(
        openErpDatabase,
        accounts.requirePermission,
      ),
    ),
  );
}

class MiniErpApp extends StatelessWidget {
  const MiniErpApp({
    super.key,
    required this.repository,
    required this.salesRepository,
    required this.masterDataRepository,
    required this.accountRepository,
    this.purchaseOrderRepository,
    this.goodsReceiptRepository,
  });

  final InventoryRepository repository;
  final SalesRepository salesRepository;
  final MasterDataRepository masterDataRepository;
  final AccountRepository accountRepository;
  final PurchaseOrderRepository? purchaseOrderRepository;
  final GoodsReceiptRepository? goodsReceiptRepository;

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
      home: SessionHome(
        repository: accountRepository,
        signedIn: (session, account) => _InventoryHome(
          key: ValueKey(account.id),
          repository: repository,
          salesRepository: salesRepository,
          masterDataRepository: masterDataRepository,
          purchaseOrderRepository: purchaseOrderRepository,
          goodsReceiptRepository: goodsReceiptRepository,
          session: session,
          account: account,
        ),
      ),
    );
  }
}

class _InventoryHome extends StatefulWidget {
  const _InventoryHome({
    super.key,
    required this.repository,
    required this.salesRepository,
    required this.masterDataRepository,
    required this.purchaseOrderRepository,
    required this.goodsReceiptRepository,
    required this.session,
    required this.account,
  });

  final InventoryRepository repository;
  final SalesRepository salesRepository;
  final MasterDataRepository masterDataRepository;
  final PurchaseOrderRepository? purchaseOrderRepository;
  final GoodsReceiptRepository? goodsReceiptRepository;
  final AccountViewModel session;
  final LocalAccount account;

  @override
  State<_InventoryHome> createState() => _InventoryHomeState();
}

class _InventoryHomeState extends State<_InventoryHome> {
  late final InventoryViewModel _model;
  late final SalesHistoryViewModel _history;
  late final List<_ErpPage> _pages;
  late _ErpPage _page;

  UserRole get _role => widget.account.role;
  bool get _canEditMaster => _role.allows(ErpPermission.manageMasterData);

  @override
  void initState() {
    super.initState();
    _pages = [
      if (_role != UserRole.warehouse) _ErpPage.products,
      _ErpPage.stock,
      if (_role.allows(ErpPermission.manageSales)) ...[
        _ErpPage.sales,
        _ErpPage.history,
      ],
    ];
    _page = _pages.first;
    _model = InventoryViewModel(
      widget.repository,
      widget.salesRepository,
      widget.masterDataRepository,
      canEditProducts: _canEditMaster,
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
        builder: (_) => MasterDataPage(
          repository: widget.masterDataRepository,
          canEdit: _canEditMaster,
        ),
      ),
    );
    if (mounted) await _model.refresh();
  }

  void _handleAccountAction(_AccountAction action) {
    switch (action) {
      case _AccountAction.manage:
        Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => AccountsPage(model: widget.session),
          ),
        );
      case _AccountAction.signOut:
        widget.session.signOut();
    }
  }

  Future<void> _openOrders(PurchaseOrderRepository repository) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PurchaseOrdersPage(
          repository: repository,
          canEdit: _role.allows(ErpPermission.managePurchaseOrders),
          approvedOnly: _role == UserRole.warehouse,
          canOpenPdf: _role.allows(ErpPermission.viewPurchaseOrderPdf),
          receipts: _role.allows(ErpPermission.receiveStock)
              ? widget.goodsReceiptRepository
              : null,
          warehouses: _model.warehouses,
        ),
      ),
    );
    if (mounted) await _model.refresh();
  }

  void _openReceiptHistory(GoodsReceiptRepository repository) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GoodsReceiptHistoryPage(
          repository: repository,
          warehouses: _model.warehouses,
        ),
      ),
    );
  }

  void _openMovements(Product product) {
    final warehouse = _selectedWarehouse;
    if (warehouse == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => StockMovementsPage(
          product: product.name,
          warehouse: warehouse.name,
          load: () => _model.loadMovements(
            warehouseId: warehouse.id,
            productId: product.id,
          ),
        ),
      ),
    );
  }

  MasterDataRecord? get _selectedWarehouse => _model.warehouses
      .where((warehouse) => warehouse.id == _model.warehouseId)
      .firstOrNull;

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
              if (widget.purchaseOrderRepository case final repository?)
                IconButton(
                  tooltip: 'Purchase Order',
                  icon: const Icon(Icons.assignment_outlined),
                  onPressed: _model.loading
                      ? null
                      : () => _openOrders(repository),
                ),
              if (_role.allows(ErpPermission.viewGoodsReceipts) &&
                  widget.goodsReceiptRepository != null)
                IconButton(
                  tooltip: 'Riwayat penerimaan',
                  icon: const Icon(Icons.fact_check_outlined),
                  onPressed: _model.loading
                      ? null
                      : () =>
                            _openReceiptHistory(widget.goodsReceiptRepository!),
                ),
              if (_page == _ErpPage.products)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    onPressed: _openMasterData,
                    icon: const Icon(Icons.layers_outlined),
                    label: Text(_canEditMaster ? 'Master data' : 'Pemasok'),
                  ),
                ),
              PopupMenuButton<_AccountAction>(
                tooltip: 'Menu akun',
                icon: const Icon(Icons.account_circle_outlined),
                onSelected: _handleAccountAction,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    enabled: false,
                    child: Text('${widget.account.name} · ${_role.label}'),
                  ),
                  const PopupMenuDivider(),
                  if (_role.allows(ErpPermission.manageAccounts))
                    const PopupMenuItem(
                      value: _AccountAction.manage,
                      child: Text('Akun pengguna'),
                    ),
                  const PopupMenuItem(
                    value: _AccountAction.signOut,
                    child: Text('Keluar'),
                  ),
                ],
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
                if ((_page == _ErpPage.stock || _page == _ErpPage.sales) &&
                    _model.warehouses.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Gudang'),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          key: const ValueKey('inventory-warehouse'),
                          isExpanded: true,
                          isDense: true,
                          value: _selectedWarehouse?.id,
                          items: [
                            for (final warehouse in _model.warehouses)
                              DropdownMenuItem(
                                value: warehouse.id,
                                enabled:
                                    _page != _ErpPage.sales ||
                                    warehouse.isActive,
                                child: Text(
                                  warehouse.isActive
                                      ? warehouse.name
                                      : '${warehouse.name} (nonaktif)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _model.loading || _model.saving
                              ? null
                              : (id) {
                                  if (id != null) {
                                    unawaited(_model.selectWarehouse(id));
                                  }
                                },
                        ),
                      ),
                    ),
                  ),
                if (!isHistory && _model.loading && _model.stock.isNotEmpty)
                  const LinearProgressIndicator(),
                Expanded(
                  child: !isHistory && _model.loading && _model.stock.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: IndexedStack(
                              index: _pages.indexOf(_page),
                              children: [
                                for (final page in _pages)
                                  switch (page) {
                                    _ErpPage.products => ProductsPage(
                                      stock: _model.stock,
                                      onEdit: _canEditMaster
                                          ? (product) =>
                                                _openEditor(product: product)
                                          : null,
                                      onRefresh: _model.refresh,
                                    ),
                                    _ErpPage.stock => StockPage(
                                      stock: _model.stock,
                                      onRefresh: _model.refresh,
                                      onShowMovements:
                                          _model.loading ||
                                              _model.loadError != null
                                          ? null
                                          : _openMovements,
                                    ),
                                    _ErpPage.sales => SalesPage(
                                      stock: _model.stock,
                                      saving: _model.saving,
                                      ready:
                                          !_model.loading &&
                                          _model.loadError == null &&
                                          _selectedWarehouse?.isActive == true,
                                      onSave: _saveSale,
                                    ),
                                    _ErpPage.history => SalesHistoryPage(
                                      model: _history,
                                    ),
                                  },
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
                  _ErpPage.products when _canEditMaster =>
                    FloatingActionButton.extended(
                      onPressed: _model.loading && _model.categories.isEmpty
                          ? null
                          : _openEditor,
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah produk'),
                    ),
                  _ => null,
                },
          bottomNavigationBar: _pages.length > 1
              ? NavigationBar(
                  selectedIndex: _pages.indexOf(_page),
                  onDestinationSelected: (index) {
                    final destination = _pages[index];
                    if (destination == _page) return;
                    ScaffoldMessenger.of(context).removeCurrentSnackBar();
                    setState(() => _page = destination);
                    if (destination == _ErpPage.history) {
                      unawaited(_history.refresh());
                    }
                  },
                  destinations: [for (final page in _pages) page.destination],
                )
              : null,
        );
      },
    );
  }
}

enum _AccountAction { manage, signOut }

enum _ErpPage {
  products('Produk', Icons.inventory_2_outlined, Icons.inventory_2),
  stock('Stok', Icons.warehouse_outlined, Icons.warehouse),
  sales('Penjualan', Icons.point_of_sale_outlined, Icons.point_of_sale),
  history('Riwayat', Icons.receipt_long_outlined, Icons.receipt_long_outlined);

  const _ErpPage(this.title, this.icon, this.selectedIcon);
  final String title;
  final IconData icon;
  final IconData selectedIcon;

  NavigationDestination get destination => NavigationDestination(
    icon: Icon(icon),
    selectedIcon: Icon(selectedIcon),
    label: title,
  );
}
