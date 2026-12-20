import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/account_database.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/account_fixture.dart';
import '../test/support/legacy_erp_database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('UJI-14 dan UJI-15 PO multi-item terkunci setelah persetujuan', (
    tester,
  ) async {
    final file = path.join(
      await getDatabasesPath(),
      'po_uji_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    addTearDown(() => deleteDatabase(file));
    final legacy = await openLegacyErpDatabase(file, version: 4);
    try {
      final admin = await authenticateTestAdmin(legacy);
      await admin.createAccount(
        name: 'Pengadaan Uji',
        username: 'pengadaan-uji',
        password: testPassword,
        role: UserRole.procurement,
      );
      final master = SqliteMasterDataRepository(
        () async => legacy,
        admin.requirePermission,
      );
      final inventory = SqliteInventoryRepository(
        () async => legacy,
        admin.requirePermission,
      );
      await master.saveMasterData(
        MasterDataKind.supplier,
        name: 'Pemasok Uji',
        code: 'SUP-01',
      );
      await inventory.addProduct(
        sku: 'KOPI-01',
        name: 'Kopi Bubuk',
        sellingPrice: 12000,
      );
      await inventory.addProduct(
        sku: 'GULA-01',
        name: 'Gula',
        sellingPrice: 5000,
      );
    } finally {
      await legacy.close();
    }

    final database = await openErpDatabase(databasePath: file);
    addTearDown(() async {
      if (database.isOpen) await database.close();
    });
    expect(await database.getVersion(), 5);
    expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    final accounts = SqliteAccountRepository(() async => database);
    await accounts.signIn(username: 'pengadaan-uji', password: testPassword);
    final inventory = SqliteInventoryRepository(
      () async => database,
      accounts.requirePermission,
    );
    final purchases = SqlitePurchaseOrderRepository(
      () async => database,
      accounts.requirePermission,
    );
    await tester.pumpWidget(
      MiniErpApp(
        repository: inventory,
        salesRepository: inventory,
        masterDataRepository: SqliteMasterDataRepository(
          () async => database,
          accounts.requirePermission,
        ),
        accountRepository: accounts,
        purchaseOrderRepository: purchases,
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> enter(String field, String value) async {
      final finder = find.byKey(ValueKey(field));
      await tester.ensureVisible(finder);
      await tester.enterText(finder, value);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Purchase Order'));
    await tap(find.text('Buat PO'));
    await tap(find.byKey(const ValueKey('po-supplier')));
    await tap(find.text('Pemasok Uji (SUP-01)').last);
    await tap(find.byKey(const ValueKey('po-product-0')));
    await tap(find.text('Kopi Bubuk (KOPI-01)').last);
    await enter('po-quantity-0', '10');
    await enter('po-price-0', '8000');
    await tap(find.text('Tambah barang'));
    await tap(find.byKey(const ValueKey('po-product-1')));
    await tap(find.text('Gula (GULA-01)').last);
    await enter('po-quantity-1', '5');
    await enter('po-price-1', '4000');
    expect(find.text('Total Rp100.000'), findsOneWidget);
    await tap(find.text('Simpan draf'));

    await tap(find.text('PO-000001'));
    expect(find.text('Total Rp100.000'), findsOneWidget);
    await tap(find.text('Ubah draf'));
    await enter('po-quantity-0', '11');
    await tap(find.text('Simpan draf'));
    await tap(find.text('PO-000001'));
    expect(find.text('Total Rp108.000'), findsOneWidget);
    await tap(find.text('Setujui PO'));
    await tap(find.text('Setujui'));
    await tap(find.text('PO-000001'));
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Ubah draf'), findsNothing);
    expect(find.text('Setujui PO'), findsNothing);
    expect(
      (await inventory.listStock()).every((balance) => balance.available == 0),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await database.close();

    final reopened = await openErpDatabase(databasePath: file);
    try {
      final accounts = await authenticateTestAdmin(reopened);
      final orders = SqlitePurchaseOrderRepository(
        () async => reopened,
        accounts.requirePermission,
      );
      final approved = (await orders.listOrders()).single;
      expect(approved.number, 'PO-000001');
      expect(approved.status, PurchaseStatus.approved);
      expect(approved.total, BigInt.from(108000));
      expect(approved.lines, hasLength(2));
      expect(approved.approvedBy, isNotNull);
    } finally {
      await reopened.close();
    }
  });
}
