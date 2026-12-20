import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/sales.dart';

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

  testWidgets('UJI-03 form menolak jumlah masuk yang tidak valid', (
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
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Stok'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barang masuk'));
    await tester.pumpAndSettle();

    final quantity = find.byKey(const ValueKey('receipt-quantity'));
    for (final invalid in ['0', '-1', 'teks']) {
      await tester.enterText(quantity, invalid);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Jumlah harus berupa bilangan bulat positif.'),
        findsOneWidget,
      );
    }
    expect(repository.stockWrites, 0);
  });
}

class _InventoryStub
    implements InventoryRepository, SalesRepository, MasterDataRepository {
  int stockWrites = 0;

  @override
  Future<List<StockBalance>> listStock() async => const [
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
  Future<void> receiveStock({
    required int productId,
    required int quantity,
  }) async {
    stockWrites++;
  }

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
  Future<Sale> saveSale(List<SaleItemInput> items) =>
      throw UnimplementedError();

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
