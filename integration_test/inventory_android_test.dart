import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/account_fixture.dart';
import '../test/support/receipt_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Penjualan dan riwayat tetap tersedia setelah SQLite dibuka ulang',
    (tester) async {
      final file = path.join(
        await getDatabasesPath(),
        'inventory_test_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      final database = await openErpDatabase(databasePath: file);
      addTearDown(() async {
        if (database.isOpen) await database.close();
        await deleteDatabase(file);
      });

      final accounts = await authenticateTestAdmin(database);
      final repository = SqliteInventoryRepository(
        () async => database,
        accounts.requirePermission,
      );
      Widget buildApp() => MiniErpApp(
        repository: repository,
        salesRepository: repository,
        masterDataRepository: SqliteMasterDataRepository(
          () async => database,
          accounts.requirePermission,
        ),
        accountRepository: accounts,
      );
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah produk'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('product-sku')),
        'kopi-01',
      );
      await tester.enterText(
        find.byKey(const ValueKey('product-name')),
        'Kopi Bubuk',
      );
      await tester.enterText(
        find.byKey(const ValueKey('product-price')),
        '12000',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('KOPI-01 · Rp12.000'), findsOneWidget);

      Future<void> selectTab(String tab) async {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> addSaleQuantity(String quantity) async {
        await tester.tap(find.text('Tambah ke keranjang'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('sale-quantity')),
          quantity,
        );
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
      }

      await selectTab('Stok');
      expect(find.text('0 unit'), findsOneWidget);

      await receiveTestStock(
        database,
        productId: (await repository.listStock()).single.product.id,
        quantity: 10,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await selectTab('Stok');
      expect(find.text('10 unit'), findsOneWidget);

      await selectTab('Penjualan');
      await addSaleQuantity('3');
      expect(find.text('Rp36.000'), findsOneWidget);
      await tester.tap(find.text('Simpan penjualan'));
      await tester.pumpAndSettle();
      expect(find.text('Penjualan #1 tersimpan · Rp36.000'), findsOneWidget);

      await selectTab('Stok');
      expect(find.text('7 unit'), findsOneWidget);
      expect(find.textContaining('Masuk 10 · Terjual 3'), findsOneWidget);
      await tester.tap(find.text('Kopi Bubuk'));
      await tester.pumpAndSettle();
      expect(find.text('Kartu mutasi'), findsOneWidget);
      expect(find.text('Masuk 10'), findsOneWidget);
      expect(find.text('Keluar 3'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await selectTab('Penjualan');
      await addSaleQuantity('8');
      await tester.tap(find.text('Simpan penjualan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Stok Kopi Bubuk kurang. Tersedia 7 unit.'),
        findsOneWidget,
      );
      expect(find.text('Rp96.000'), findsOneWidget);

      await selectTab('Produk');
      await tester.tap(find.byTooltip('Ubah Kopi Bubuk'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('product-price')),
        '15000',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      await selectTab('Riwayat');
      await tester.tap(find.text('Penjualan #1'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Rp12.000 per unit'), findsOneWidget);

      await tester.tap(find.byTooltip('Hari sebelumnya'));
      await tester.pumpAndSettle();
      expect(
        find.text('Belum ada penjualan pada tanggal ini.'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await database.close();
      final reopened = await openErpDatabase(databasePath: file);
      try {
        final accounts = await authenticateTestAdmin(reopened);
        final repository = SqliteInventoryRepository(
          () async => reopened,
          accounts.requirePermission,
        );
        final balance = (await repository.listStock()).single;
        expect(balance.product.sku, 'KOPI-01');
        expect(balance.product.sellingPrice, 15000);
        expect(balance.available, 7);
        expect(balance.sold, 3);
        expect(await reopened.query('sales'), hasLength(1));
        final detail = (await reopened.query('sale_items')).single;
        expect(detail['quantity'], 3);
        expect(detail['unit_price'], 12000);

        await tester.pumpWidget(
          MiniErpApp(
            repository: repository,
            salesRepository: repository,
            masterDataRepository: SqliteMasterDataRepository(
              () async => reopened,
              accounts.requirePermission,
            ),
            accountRepository: accounts,
          ),
        );
        await tester.pumpAndSettle();
        await selectTab('Riwayat');
        expect(find.text('Penjualan #1'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        await reopened.close();
      }
    },
  );
}
