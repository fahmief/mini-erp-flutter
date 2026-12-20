import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/goods_receipt_database.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:mini_erp_toko/src/stock_movement.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/account_fixture.dart';
import 'support/legacy_erp_database.dart';
import 'support/receipt_fixture.dart';

void main() {
  late Database db;
  late SqliteInventoryRepository inventory;
  late SqlitePurchaseOrderRepository orders;
  late SqliteGoodsReceiptRepository receipts;
  late int supplierId;
  late int otherWarehouse;
  const badInput = TypeMatcher<ErpInputException>();
  const date = '2026-12-14';

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await openErpDatabase(databasePath: inMemoryDatabasePath);
    addTearDown(db.close);
    await seedTestAccount(db);
    inventory = SqliteInventoryRepository(() async => db, permitTestAccount);
    orders = SqlitePurchaseOrderRepository(() async => db, permitTestAccount);
    receipts = SqliteGoodsReceiptRepository(() async => db, permitTestAccount);
    supplierId = await db.insert('suppliers', {
      'code': 'SUP-01',
      'name': 'Pemasok Uji',
    });
    otherWarehouse = await db.insert('warehouses', {
      'code': 'GDG-02',
      'name': 'Gudang Cadangan',
    });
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
  });

  Future<PurchaseOrder> makeOrder({bool approve = true}) => saveTestOrder(
    orders,
    supplierId: supplierId,
    approve: approve,
    items: const [
      PurchaseItemInput(1, 10, 8000),
      PurchaseItemInput(2, 5, 4000),
    ],
  );

  Future<int> receive(
    PurchaseOrder order, {
    int warehouse = defaultWarehouseId,
    Map<int, int>? physical,
  }) => receipts.receive(
    orderId: order.id,
    warehouseId: warehouse,
    date: DateTime.parse(date),
    quantities: physical ?? orderedQuantities(order),
  );

  Future<StockBalance> coffee(int warehouse) async =>
      (await inventory.listStock(
        warehouseId: warehouse,
      )).singleWhere((item) => item.product.sku == 'KOPI-01');

  test(
    'UJI-16 draf, jumlah tidak tepat, dan gudang nonaktif ditolak',
    () async {
      final draft = await makeOrder(approve: false);
      await expectLater(receive(draft), throwsA(badInput));
      await orders.approve(draft);
      final first = draft.lines.first.id;
      for (final input in [
        {first: 10},
        {...orderedQuantities(draft), first: 9},
        {...orderedQuantities(draft), first: 11},
        {...orderedQuantities(draft), first: 0},
      ]) {
        await expectLater(receive(draft, physical: input), throwsA(badInput));
      }
      await db.update(
        'warehouses',
        {'is_active': 0},
        where: 'id = ?',
        whereArgs: [otherWarehouse],
      );
      await expectLater(
        receive(draft, warehouse: otherWarehouse),
        throwsA(badInput),
      );
      expect(
        (await orders.listOrders()).single.status,
        PurchaseStatus.approved,
      );
      expect(await db.query('goods_receipts'), isEmpty);
      expect(await db.query('stock_movements'), isEmpty);
    },
  );

  test('UJI-17 dua permintaan hanya mencatat satu GR dan dua mutasi', () async {
    final order = await makeOrder();
    final results = await Future.wait([
      for (var i = 0; i < 2; i++)
        receive(
          order,
        ).then<Object>((id) => id, onError: (Object error) => error),
    ]);
    expect(results.whereType<int>(), [1]);
    expect(
      results.whereType<ErpInputException>().single.message,
      'Pesanan ini sudah diterima.',
    );
    expect((await orders.listOrders()).single.status, PurchaseStatus.completed);
    expect(await db.query('goods_receipts'), hasLength(1));
    expect(await db.query('goods_receipt_items'), hasLength(2));
    expect(await db.query('stock_movements'), hasLength(2));
    expect((await coffee(defaultWarehouseId)).available, 10);
    expect((await coffee(otherWarehouse)).available, 0);
  });

  test('UJI-18 rollback GR dan stok jika mutasi kedua gagal', () async {
    final order = await makeOrder();
    await db.execute('''
      CREATE TRIGGER fail_second_in BEFORE INSERT ON stock_movements
      WHEN NEW.product_id = 2 AND NEW.direction = 'IN'
      BEGIN
        SELECT RAISE(ABORT, 'simulasi gagal menulis mutasi');
      END
    ''');
    await expectLater(receive(order), throwsA(isA<DatabaseException>()));
    for (final table in [
      'goods_receipts',
      'goods_receipt_items',
      'stock_movements',
    ]) {
      expect(await db.query(table), isEmpty, reason: table);
    }
    expect((await orders.listOrders()).single.status, PurchaseStatus.approved);
    expect((await coffee(defaultWarehouseId)).available, 0);
    await db.execute('DROP TRIGGER fail_second_in');
    expect(await receive(order), 1);
  });

  test(
    'UJI-19 stok, penjualan, dan kartu mutasi memakai gudang yang sama',
    () async {
      final order = await makeOrder();
      await receive(order);
      final sale = await inventory.saveSale(const [
        SaleItemInput(productId: 1, quantity: 3),
      ], warehouseId: defaultWarehouseId);
      await expectLater(
        inventory.saveSale(const [SaleItemInput(productId: 1, quantity: 8)]),
        throwsA(badInput),
      );
      await expectLater(
        inventory.saveSale(const [
          SaleItemInput(productId: 1, quantity: 1),
        ], warehouseId: otherWarehouse),
        throwsA(badInput),
      );
      final stock = await coffee(defaultWarehouseId);
      expect(stock.available, 7);
      expect(stock.belowMinimum, isTrue);
      final history = (await inventory.listSalesForDay(sale.soldAt)).single;
      expect(history.warehouseId, defaultWarehouseId);
      expect(history.warehouseName, defaultWarehouseName);
      expect(history.items.single.unitPrice, 12000);
      final movements = await inventory.listMovements(
        warehouseId: defaultWarehouseId,
        productId: stock.product.id,
      );
      expect(
        movements.map((entry) => entry.direction),
        unorderedEquals([
          StockMovementDirection.inbound,
          StockMovementDirection.outbound,
        ]),
      );
      expect(
        movements.map((entry) => entry.document),
        unorderedEquals(['GR-000001', 'Penjualan #1']),
      );
      expect(
        await inventory.listMovements(
          warehouseId: otherWarehouse,
          productId: stock.product.id,
        ),
        isEmpty,
      );
    },
  );

  test(
    'UJI-20 riwayat GR memakai tanggal inklusif dan filter gudang',
    () async {
      final first = await makeOrder();
      await receive(first);
      final second = await makeOrder();
      await receipts.receive(
        orderId: second.id,
        warehouseId: otherWarehouse,
        date: DateTime.parse(date).add(const Duration(days: 1)),
        quantities: orderedQuantities(second),
      );
      await inventory.updateProduct(
        productId: 1,
        name: 'Kopi Baru',
        sellingPrice: 15000,
      );
      final today = DateTime.parse(date);
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      final current = await receipts.listReceipts(start: today, end: today);
      expect(current.single.orderNumber, first.number);
      expect(current.single.items.first.name, 'Kopi Bubuk');
      expect(current.single.items.map((item) => item.quantity), [10, 5]);
      expect(
        await receipts.listReceipts(
          start: today,
          end: today,
          warehouseId: otherWarehouse,
        ),
        isEmpty,
      );
      final ranged = await receipts.listReceipts(start: today, end: tomorrow);
      expect(ranged.map((entry) => entry.orderNumber), [
        second.number,
        first.number,
      ]);
      expect(ranged.first.warehouseName, 'Gudang Cadangan');
    },
  );

  test('UJI-24 upgrade skema 5 menjaga PO dan asal mutasi lama', () async {
    final folder = await Directory.systemTemp.createTemp('erp_v5_');
    final file = path.join(folder.path, 'legacy.db');
    addTearDown(() async {
      await deleteDatabase(file);
      await folder.delete();
    });
    final legacy = await openLegacyErpDatabase(file, version: 5);
    try {
      await seedTestAccount(legacy);
      await legacy.insert('suppliers', {
        'id': 1,
        'name': 'Pemasok Uji',
        'code': 'SUP-01',
      });
      await legacy.insert('products', {
        'id': 11,
        'sku': 'GULA-01',
        'name': 'Gula',
        'selling_price': 5000,
        'category_id': 1,
      });
      await legacy.insert('stock_receipts', {
        'id': 17,
        'product_id': 11,
        'quantity': 10,
        'received_at': 1000,
      });
      await legacy.insert('sales', {'id': 21, 'sold_at': 2000});
      await legacy.insert('sale_items', {
        'id': 31,
        'sale_id': 21,
        'product_id': 11,
        'quantity': 3,
        'unit_price': 4000,
      });
      await saveTestOrder(
        SqlitePurchaseOrderRepository(() async => legacy, permitTestAccount),
        supplierId: 1,
        items: const [PurchaseItemInput(11, 5, 3500)],
      );
    } finally {
      await legacy.close();
    }
    for (var i = 0; i < 2; i++) {
      final upgraded = await openErpDatabase(databasePath: file);
      try {
        expect(await upgraded.getVersion(), 6);
        expect(await upgraded.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        final migrated = SqliteInventoryRepository(
          () async => upgraded,
          permitTestAccount,
        );
        expect((await migrated.listStock()).single.available, 7);
        expect((await upgraded.query('sale_items')).single['unit_price'], 4000);
        final movements = await migrated.listMovements(
          warehouseId: defaultWarehouseId,
          productId: 11,
        );
        expect(movements.map((entry) => entry.document), [
          'Penjualan #21',
          'Barang masuk lama #17',
        ]);
        final orders = SqlitePurchaseOrderRepository(
          () async => upgraded,
          permitTestAccount,
        );
        expect(
          (await orders.listOrders()).single.status,
          PurchaseStatus.approved,
        );
      } finally {
        await upgraded.close();
      }
    }
  });
}
