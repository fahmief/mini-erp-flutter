import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/account_fixture.dart';
import '../test/support/legacy_erp_database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('UJI-12 dan UJI-23 Master Data berfungsi setelah upgrade v2', (
    tester,
  ) async {
    final file = path.join(
      await getDatabasesPath(),
      'master_data_test_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    addTearDown(() => deleteDatabase(file));
    final saleDate = DateTime.now();
    final saleTime = saleDate.millisecondsSinceEpoch;
    final legacy = await openLegacyErpDatabase(file, version: 2);
    try {
      await legacy.insert('products', {
        'id': 17,
        'sku': 'KOPI-01',
        'name': 'Kopi Bubuk',
        'selling_price': 12000,
      });
      await legacy.insert('stock_receipts', {
        'product_id': 17,
        'quantity': 10,
        'received_at': saleTime,
      });
      await legacy.insert('sales', {'id': 21, 'sold_at': saleTime});
      await legacy.insert('sale_items', {
        'sale_id': 21,
        'product_id': 17,
        'quantity': 3,
        'unit_price': 12000,
      });
    } finally {
      await legacy.close();
    }

    final database = await openErpDatabase(databasePath: file);
    addTearDown(() async {
      if (database.isOpen) await database.close();
    });
    final accounts = await authenticateTestAdmin(database);
    final repository = SqliteInventoryRepository(
      () async => database,
      accounts.requirePermission,
    );
    final master = SqliteMasterDataRepository(
      () async => database,
      accounts.requirePermission,
    );
    expect(await database.getVersion(), 4);
    expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    await tester.pumpWidget(
      MiniErpApp(
        repository: repository,
        salesRepository: repository,
        masterDataRepository: master,
        accountRepository: accounts,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('KOPI-01 · Rp12.000'), findsOneWidget);
    expect(find.text('Umum · Pcs · Stok minimum 0'), findsOneWidget);

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> enter(String field, String value) async {
      final input = find.byKey(ValueKey(field));
      await tester.ensureVisible(input);
      await tester.enterText(input, value);
    }

    Future<void> selectPage(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    await tap('Master data');
    expect(find.text('Umum'), findsOneWidget);
    await tap('Tambah kategori');
    await enter('category-name', 'Minuman');
    await tap('Simpan');
    expect(find.text('Minuman'), findsOneWidget);

    await tap('Pemasok');
    await tap('Tambah pemasok');
    await enter('supplier-code', ' sup-01 ');
    await enter('supplier-name', 'Sumber Pangan Uji');
    await enter('supplier-phone', '0800000000');
    await enter('supplier-address', 'Jalan Contoh');
    await tap('Simpan');
    expect(find.text('Sumber Pangan Uji'), findsOneWidget);
    await enter('supplier-search', 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Pemasok yang cocok tidak ditemukan.'), findsOneWidget);
    await enter('supplier-search', 'sup-01');
    await tester.pumpAndSettle();
    expect(find.text('Sumber Pangan Uji'), findsOneWidget);

    await tap('Tambah pemasok');
    await enter('supplier-code', 'SUP-01');
    await enter('supplier-name', 'Duplikat Uji');
    await tap('Simpan');
    expect(find.text('Kode pemasok sudah dipakai.'), findsOneWidget);
    await tap('Batal');

    await tap('Gudang');
    expect(find.text('Gudang Utama'), findsOneWidget);
    await tap('Tambah gudang');
    await enter('warehouse-code', 'gdg-02');
    await enter('warehouse-name', 'Gudang Cadangan');
    await enter('warehouse-address', 'Blok B');
    await tap('Simpan');
    expect(find.text('Gudang Cadangan'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ubah Kopi Bubuk'));
    await tester.pumpAndSettle();
    final category = find.byKey(const ValueKey('product-category'));
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    await tap('Minuman');
    await enter('product-unit', 'Box');
    await enter('product-minimum-stock', '8');
    final active = find.byKey(const ValueKey('product-active'));
    await tester.ensureVisible(active);
    await tester.tap(active);
    await tester.pumpAndSettle();
    await tap('Simpan');
    expect(
      find.text('Minuman · Box · Stok minimum 8 · Nonaktif'),
      findsOneWidget,
    );

    await selectPage('Stok');
    expect(find.text('7 unit'), findsOneWidget);
    expect(find.text('Barang masuk'), findsNothing);
    await selectPage('Penjualan');
    final addToCart = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Tambah ke keranjang'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      ),
    );
    expect(addToCart.onPressed, isNull);
    await selectPage('Riwayat');
    await tap('Penjualan #21');
    expect(find.textContaining('Rp12.000 per unit'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await database.close();
    final reopened = await openErpDatabase(databasePath: file);
    try {
      final accounts = await authenticateTestAdmin(reopened);
      final inventory = SqliteInventoryRepository(
        () async => reopened,
        accounts.requirePermission,
      );
      final master = SqliteMasterDataRepository(
        () async => reopened,
        accounts.requirePermission,
      );
      final stock = (await inventory.listStock()).single;
      expect(stock.product.id, 17);
      expect(stock.product.categoryName, 'Minuman');
      expect(stock.product.unit, 'Box');
      expect(stock.product.minimumStock, 8);
      expect(stock.product.isActive, isFalse);
      expect(stock.available, 7);
      final history = (await inventory.listSalesForDay(saleDate)).single;
      expect(history.id, 21);
      expect(history.soldAt.millisecondsSinceEpoch, saleTime);
      expect(history.items.single.unitPrice, 12000);
      final supplier = (await master.listMasterData(
        MasterDataKind.supplier,
      )).single;
      expect(supplier.code, 'SUP-01');
      expect(supplier.address, 'Jalan Contoh');
      expect(
        (await master.listMasterData(
          MasterDataKind.warehouse,
        )).map((entry) => entry.code),
        containsAll(['GDG-UTAMA', 'GDG-02']),
      );
    } finally {
      await reopened.close();
    }
  });
}
