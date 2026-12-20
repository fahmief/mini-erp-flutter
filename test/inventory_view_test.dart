import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:mini_erp_toko/src/goods_receipt_dialog.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:mini_erp_toko/src/stock_movement.dart';

import 'support/account_fixture.dart';

void main() {
  testWidgets('UJI-02 mencari SKU, nama, dan menampilkan hasil kosong', (
    tester,
  ) async {
    final repository = _InventoryStub();
    await tester.pumpWidget(
      MiniErpApp(
        repository: repository,
        salesRepository: repository,
        masterDataRepository: repository,
        accountRepository: _TestAccountRepository(),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('product-search'));

    await tester.enterText(search, ' kopi-01 ');
    await tester.pump();
    expect(find.text('Kopi Bubuk'), findsOneWidget);

    await tester.enterText(search, 'bubuk');
    await tester.pump();
    expect(find.text('Kopi Bubuk'), findsOneWidget);

    await tester.enterText(search, 'oli');
    await tester.pump();
    expect(find.text('Produk yang cocok tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('UJI-03 dan UJI-16 form menolak jumlah fisik yang berbeda', (
    tester,
  ) async {
    final receipts = <Map<int, int>>[];
    final order = PurchaseOrder(
      id: 1,
      supplier: const MasterDataRecord(id: 1, name: 'Pemasok Uji'),
      date: DateTime(2026, 12, 1),
      status: PurchaseStatus.approved,
      revision: 1,
      createdBy: 1,
      approvedBy: 1,
      approvedAt: DateTime(2026, 12, 1),
      lines: const [
        PurchaseLine(1, (
          id: 1,
          sku: 'KOPI-01',
          name: 'Kopi Bubuk',
          unit: 'Pcs',
        ), PurchaseItemInput(1, 10, 8000)),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GoodsReceiptDialog(
            order: order,
            warehouses: const [
              MasterDataRecord(id: 1, name: defaultWarehouseName),
            ],
            onSave: (warehouseId, date, physical) async =>
                receipts.add(physical),
          ),
        ),
      ),
    );
    final quantity = find.byKey(const ValueKey('gr-quantity-KOPI-01'));
    for (final invalid in ['0', '-1', 'teks', '9', '11']) {
      await tester.enterText(quantity, invalid);
      await tester.tap(find.text('Simpan penerimaan'));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan tepat 10 Pcs.'), findsOneWidget);
    }
    expect(receipts, isEmpty);
  });
}

class _InventoryStub
    implements InventoryRepository, SalesRepository, MasterDataRepository {
  @override
  Future<List<StockBalance>> listStock({
    int warehouseId = defaultWarehouseId,
  }) async => const [
    StockBalance(
      product: Product(
        id: 1,
        sku: 'KOPI-01',
        name: 'Kopi Bubuk',
        sellingPrice: 12000,
      ),
      received: 0,
    ),
  ];

  @override
  Future<List<StockMovement>> listMovements({
    required int warehouseId,
    required int productId,
  }) async => const [];

  @override
  Future<void> addProduct({
    required String sku,
    required String name,
    required int sellingPrice,
    int categoryId = defaultProductCategoryId,
    String unit = defaultProductUnit,
    int minimumStock = 0,
  }) => throw UnimplementedError();

  @override
  Future<void> updateProduct({
    required int productId,
    required String name,
    required int sellingPrice,
    int? categoryId,
    String? unit,
    int? minimumStock,
    bool? isActive,
  }) => throw UnimplementedError();

  @override
  Future<Sale> saveSale(
    List<SaleItemInput> items, {
    int warehouseId = defaultWarehouseId,
  }) => throw UnimplementedError();

  @override
  Future<List<Sale>> listSalesForDay(DateTime day) async => const [];

  @override
  Future<List<MasterDataRecord>> listMasterData(MasterDataKind kind) async => [
    if (kind == MasterDataKind.category)
      const MasterDataRecord(
        id: defaultProductCategoryId,
        name: defaultProductCategoryName,
      ),
  ];

  @override
  Future<void> saveMasterData(
    MasterDataKind kind, {
    int? recordId,
    required String name,
    String? code,
    String? phone,
    String? address,
    bool isActive = true,
  }) => throw UnimplementedError();
}

class _TestAccountRepository implements AccountRepository {
  @override
  LocalAccount get currentAccount => testAdmin;

  @override
  Future<bool> needsSetup() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
