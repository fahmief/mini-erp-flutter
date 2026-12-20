import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/goods_receipt_database.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:mini_erp_toko/src/purchase_order_pdf.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/account_fixture.dart';
import '../test/support/receipt_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('UJI-20 dan UJI-21 pengadaan sampai laporan pada Android', (
    tester,
  ) async {
    final file = path.join(
      await getDatabasesPath(),
      'erp_final_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    var db = await openErpDatabase(databasePath: file);
    addTearDown(() async {
      if (db.isOpen) await db.close();
      await deleteDatabase(file);
    });
    final accounts = await authenticateTestAdmin(db);
    await accounts.createAccount(
      name: 'Pengadaan Uji',
      username: 'pengadaan-uji',
      password: testPassword,
      role: UserRole.procurement,
    );
    await accounts.createAccount(
      name: 'Gudang Uji',
      username: 'gudang-uji',
      password: testPassword,
      role: UserRole.warehouse,
    );
    final master = SqliteMasterDataRepository(
      () async => db,
      accounts.requirePermission,
    );
    final inventory = SqliteInventoryRepository(
      () async => db,
      accounts.requirePermission,
    );
    final orders = SqlitePurchaseOrderRepository(
      () async => db,
      accounts.requirePermission,
    );
    final receipts = SqliteGoodsReceiptRepository(
      () async => db,
      accounts.requirePermission,
    );
    await inventory.addProduct(
      sku: 'KOPI-01',
      name: 'Kopi Bubuk',
      sellingPrice: 12000,
      minimumStock: 8,
    );
    await inventory.addProduct(
      sku: 'GULA-01',
      name: 'Gula',
      sellingPrice: 5000,
    );
    await master.saveMasterData(
      MasterDataKind.supplier,
      name: 'Pemasok Uji',
      code: 'SUP-01',
    );
    await master.saveMasterData(
      MasterDataKind.warehouse,
      name: 'Gudang Cadangan',
      code: 'GDG-02',
    );
    final supplier = (await master.listMasterData(
      MasterDataKind.supplier,
    )).single;
    accounts.signOut();
    await accounts.signIn(username: 'pengadaan-uji', password: testPassword);
    final order = await saveTestOrder(
      orders,
      supplierId: supplier.id,
      items: const [
        PurchaseItemInput(1, 10, 8000),
        PurchaseItemInput(2, 5, 4000),
      ],
    );

    await tester.pumpWidget(
      MiniErpApp(
        repository: inventory,
        salesRepository: inventory,
        masterDataRepository: master,
        accountRepository: accounts,
        purchaseOrderRepository: orders,
        goodsReceiptRepository: receipts,
      ),
    );
    await tester.pumpAndSettle();

    Future<void> waitFor(Finder finder) async {
      final elapsed = Stopwatch()..start();
      while (finder.evaluate().isEmpty &&
          elapsed.elapsed < const Duration(seconds: 35)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsOneWidget);
      await tester.pumpAndSettle();
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> enter(String field, String value) async {
      final input = find.byKey(ValueKey(field));
      await tester.ensureVisible(input);
      await tester.enterText(input, value);
    }

    Future<void> switchTo(String username) async {
      await tap(find.byTooltip('Menu akun'));
      await tap(find.text('Keluar'));
      await enter('sign-in-username', username);
      await enter('sign-in-password', testPassword);
      await tap(find.text('Masuk'));
      await waitFor(find.byTooltip('Menu akun'));
    }

    Future<void> tab(String label) =>
        tap(find.widgetWithText(NavigationDestination, label));
    Future<void> back() => tap(find.byType(BackButton));

    await tap(find.byTooltip('Purchase Order'));
    await tap(find.text(order.number));
    expect(find.text('Total Rp100.000'), findsOneWidget);
    await tap(find.text('Buka PDF PO'));
    final preview = find.byType(PurchaseOrderPdfPage);
    expect(preview, findsOneWidget);
    final rasterized = find.descendant(
      of: preview,
      matching: find.byType(Image),
    );
    final clock = Stopwatch()..start();
    while (rasterized.evaluate().isEmpty &&
        clock.elapsed < const Duration(seconds: 25)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(rasterized, findsWidgets);
    expect(find.byTooltip('Cetak atau simpan PDF'), findsOneWidget);
    expect(find.text('PDF PO gagal dibuka.'), findsNothing);
    await back();
    await back();
    await back();

    await switchTo('gudang-uji');
    await tap(find.byTooltip('Purchase Order'));
    await tap(find.text(order.number));
    await tap(find.text('Terima barang'));
    await tap(find.byKey(const ValueKey('gr-warehouse')));
    await tap(find.text('Gudang Utama').last);
    await enter('gr-quantity-KOPI-01', '10');
    await enter('gr-quantity-GULA-01', '5');
    await tap(find.text('Simpan penerimaan'));
    expect(find.text('GR-000001 tersimpan. PO selesai.'), findsOneWidget);
    await back();
    expect(find.text('10 unit'), findsOneWidget);
    expect(find.text('5 unit'), findsOneWidget);

    await tap(find.byTooltip('Riwayat penerimaan'));
    await tap(find.text('GR-000001'));
    expect(find.text('GULA-01 · 5 Pcs'), findsOneWidget);
    expect(
      find.textContaining('${order.number} · Gudang Utama'),
      findsOneWidget,
    );
    await tap(find.byKey(const ValueKey('gr-history-warehouse')));
    await tap(find.text('Gudang Cadangan').last);
    expect(find.text('Belum ada penerimaan untuk filter ini.'), findsOneWidget);
    await back();

    await switchTo(testAdmin.username);
    await tab('Penjualan');
    await tap(find.text('Tambah ke keranjang'));
    await tap(find.byKey(const ValueKey('sale-product')));
    await tap(find.text('Kopi Bubuk (KOPI-01)').last);
    await enter('sale-quantity', '3');
    await tap(find.text('Tambah'));
    await tap(find.text('Simpan penjualan'));
    expect(find.text('Penjualan #1 tersimpan · Rp36.000'), findsOneWidget);
    await tap(find.byKey(const ValueKey('inventory-warehouse')));
    await tap(find.text('Gudang Cadangan').last);
    await tap(find.text('Tambah ke keranjang'));
    await tap(find.byKey(const ValueKey('sale-product')));
    await tap(find.text('Kopi Bubuk (KOPI-01)').last);
    await tap(find.text('Tambah'));
    await tap(find.text('Simpan penjualan'));
    expect(
      find.text('Stok Kopi Bubuk kurang. Tersedia 0 unit.'),
      findsOneWidget,
    );
    await tap(find.byKey(const ValueKey('inventory-warehouse')));
    await tap(find.text('Gudang Utama').last);
    await tab('Stok');
    expect(find.text('7 unit'), findsOneWidget);
    expect(find.textContaining('Di bawah minimum'), findsOneWidget);
    await tap(find.text('Kopi Bubuk'));
    expect(find.text('Masuk 10'), findsOneWidget);
    expect(find.text('Keluar 3'), findsOneWidget);
    await back();
    await tab('Riwayat');
    expect(find.text('Penjualan #1'), findsOneWidget);
    expect(find.textContaining('Gudang Utama ·'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await db.close();
    db = await openErpDatabase(databasePath: file);
    final reopened = SqliteInventoryRepository(
      () async => db,
      permitTestAccount,
    );
    final persistedOrders = SqlitePurchaseOrderRepository(
      () async => db,
      permitTestAccount,
    );
    expect(
      (await persistedOrders.listOrders()).single.status,
      PurchaseStatus.completed,
    );
    final balances = await reopened.listStock();
    expect(
      balances.singleWhere((row) => row.product.sku == 'KOPI-01').available,
      7,
    );
    expect(await db.query('goods_receipts'), hasLength(1));
    expect(await db.query('sales'), hasLength(1));
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });
}
