import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/account_fixture.dart';
import 'support/legacy_erp_database.dart';
import 'support/receipt_fixture.dart';

void main() {
  late Database database;
  late SqliteInventoryRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openErpDatabase(databasePath: inMemoryDatabasePath);
    await seedTestAccount(database);
    repository = SqliteInventoryRepository(
      () async => database,
      permitTestAccount,
    );
  });

  tearDown(() => database.close());

  Future<int> seedStock(
    String sku,
    String name,
    int price,
    int quantity,
  ) async {
    await repository.addProduct(sku: sku, name: name, sellingPrice: price);
    final stock = await repository.listStock();
    final productId = stock
        .singleWhere((row) => row.product.sku == sku)
        .product
        .id;
    await receiveTestStock(database, productId: productId, quantity: quantity);
    return productId;
  }

  Future<Map<int, StockBalance>> stockByProduct() async => {
    for (final row in await repository.listStock()) row.product.id: row,
  };

  test(
    'UJI-05 menyimpan dua detail penjualan dan menghitung sisa tiap produk',
    () async {
      final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 6);
      await receiveTestStock(database, productId: coffee, quantity: 4);
      final sugar = await seedStock('GULA-01', 'Gula', 5000, 8);

      final sale = await repository.saveSale([
        SaleItemInput(productId: coffee, quantity: 3),
        SaleItemInput(productId: sugar, quantity: 2),
      ]);

      expect(sale.total, BigInt.from(46000));
      final header = (await database.query('sales')).single;
      expect(header['id'], sale.id);
      expect(header['sold_at'], sale.soldAt.millisecondsSinceEpoch);
      expect(await database.query('sale_items'), hasLength(2));
      final persisted = (await repository.listSalesForDay(sale.soldAt)).single;
      expect(persisted.id, sale.id);
      expect(persisted.items.map((item) => item.product.sku), [
        'KOPI-01',
        'GULA-01',
      ]);
      expect(persisted.total, BigInt.from(46000));
      final initial = await stockByProduct();
      expect(initial[coffee]!.received, 10);
      expect(initial[coffee]!.sold, 3);
      expect(initial[coffee]!.available, 7);
      expect(initial[sugar]!.available, 6);

      await repository.saveSale([
        SaleItemInput(productId: coffee, quantity: 1),
      ]);
      final updated = (await stockByProduct())[coffee]!;
      expect(updated.received, 10);
      expect(updated.sold, 4);
      expect(updated.available, 6);
    },
  );

  test('UJI-06 menggabungkan SKU yang sama dan menerima stok pas', () async {
    final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 7);

    await expectLater(
      repository.saveSale([
        SaleItemInput(productId: coffee, quantity: 3),
        SaleItemInput(productId: coffee, quantity: 5),
      ]),
      throwsA(isA<ErpInputException>()),
    );
    expect((await stockByProduct())[coffee]!.available, 7);

    final sale = await repository.saveSale([
      SaleItemInput(productId: coffee, quantity: 3),
      SaleItemInput(productId: coffee, quantity: 4),
    ]);
    expect(sale.items.single.quantity, 7);
    expect((await database.query('sale_items')).single['quantity'], 7);
    expect((await stockByProduct())[coffee]!.available, 0);
  });

  test(
    'UJI-07 menolak seluruh penjualan saat satu produk kekurangan stok',
    () async {
      final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 10);
      final sugar = await seedStock('GULA-01', 'Gula', 5000, 2);
      await expectLater(
        repository.saveSale([
          SaleItemInput(productId: coffee, quantity: 1),
          SaleItemInput(productId: sugar, quantity: 3),
        ]),
        throwsA(
          isA<ErpInputException>().having(
            (error) => error.message,
            'message',
            contains('Gula'),
          ),
        ),
      );
      final stock = await stockByProduct();
      expect(stock[coffee]!.available, 10);
      expect(stock[sugar]!.available, 2);
      expect(await database.query('sales'), isEmpty);
      expect(await database.query('sale_items'), isEmpty);
    },
  );

  test('UJI-08 dan UJI-25 rollback saat mutasi keluar kedua gagal', () async {
    final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 10);
    final sugar = await seedStock('GULA-01', 'Gula', 5000, 2);
    await database.execute('''
      CREATE TRIGGER fail_second_movement BEFORE INSERT ON stock_movements
      WHEN NEW.direction = 'OUT' AND NEW.product_id = $sugar
      BEGIN
        SELECT RAISE(ABORT, 'simulasi kegagalan penyimpanan mutasi');
      END
    ''');

    await expectLater(
      repository.saveSale([
        SaleItemInput(productId: coffee, quantity: 1),
        SaleItemInput(productId: sugar, quantity: 1),
      ]),
      throwsA(isA<DatabaseException>()),
    );
    expect(await database.query('sales'), isEmpty);
    expect(await database.query('sale_items'), isEmpty);
    expect(
      await database.query('stock_movements', where: "direction = 'OUT'"),
      isEmpty,
    );
    final stock = await stockByProduct();
    expect(stock[coffee]!.available, 10);
    expect(stock[sugar]!.available, 2);
  });

  test(
    'UJI-09 harga satuan tersimpan mengikuti harga saat penjualan',
    () async {
      final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 2);
      final items = [SaleItemInput(productId: coffee, quantity: 1)];
      final first = await repository.saveSale(items);
      await repository.updateProduct(
        productId: coffee,
        name: 'Kopi Bubuk',
        sellingPrice: 15000,
      );
      final second = await repository.saveSale(items);

      final oldHistory = await repository.listSalesForDay(first.soldAt);
      final newHistory = await repository.listSalesForDay(second.soldAt);
      expect(
        oldHistory
            .singleWhere((sale) => sale.id == first.id)
            .items
            .single
            .unitPrice,
        12000,
      );
      expect(
        newHistory
            .singleWhere((sale) => sale.id == second.id)
            .items
            .single
            .unitPrice,
        15000,
      );
    },
  );

  test(
    'UJI-11 riwayat memakai batas hari lokal dan menampilkan yang terbaru',
    () async {
      final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 10);

      Future<int> recordAt(DateTime date) async {
        final id = await database.insert('sales', {
          'sold_at': date.millisecondsSinceEpoch,
          'warehouse_id': defaultWarehouseId,
        });
        await database.insert('sale_items', {
          'sale_id': id,
          'product_id': coffee,
          'quantity': 1,
          'unit_price': 12000,
        });
        return id;
      }

      final day = DateTime(2026, 12, 7);
      final previousDay = DateTime(2026, 12, 6);
      final nextDay = DateTime(2026, 12, 8);
      final previous = await recordAt(
        day.subtract(const Duration(milliseconds: 1)),
      );
      final morning = await recordAt(day);
      final evening = await recordAt(
        nextDay.subtract(const Duration(milliseconds: 1)),
      );
      final next = await recordAt(nextDay);

      expect((await repository.listSalesForDay(day)).map((sale) => sale.id), [
        evening,
        morning,
      ]);
      expect(
        (await repository.listSalesForDay(previousDay)).single.id,
        previous,
      );
      expect((await repository.listSalesForDay(nextDay)).single.id, next);
      expect(await repository.listSalesForDay(DateTime(2026, 12, 9)), isEmpty);
    },
  );

  test('dua transaksi bersamaan tidak dapat menjual stok yang sama', () async {
    final coffee = await seedStock('KOPI-01', 'Kopi Bubuk', 12000, 5);
    final items = [SaleItemInput(productId: coffee, quantity: 4)];

    Future<bool> save() async {
      try {
        await repository.saveSale(items);
        return true;
      } on ErpInputException {
        return false;
      }
    }

    expect(await Future.wait([save(), save()]), unorderedEquals([true, false]));
    expect(await database.query('sales'), hasLength(1));
    expect((await stockByProduct())[coffee]!.available, 1);
  });

  test(
    'migrasi SQLite versi 1 mempertahankan produk dan barang masuk',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'mini_erp_migration_',
      );
      final file = path.join(directory.path, 'legacy.db');
      addTearDown(() async {
        await deleteDatabase(file);
        await directory.delete();
      });
      final legacy = await openLegacyErpDatabase(file, version: 1);
      try {
        await legacy.insert('products', {
          'id': 17,
          'sku': 'BISKUIT-01',
          'name': 'Biskuit',
          'selling_price': 10000,
        });
        await legacy.insert('stock_receipts', {
          'product_id': 17,
          'quantity': 5,
          'received_at': 1,
        });
      } finally {
        await legacy.close();
      }

      final upgraded = await openErpDatabase(databasePath: file);
      addTearDown(upgraded.close);
      final migrated = SqliteInventoryRepository(
        () async => upgraded,
        permitTestAccount,
      );
      final stock = (await migrated.listStock()).single;
      expect(await upgraded.getVersion(), 6);
      expect(stock.product.id, 17);
      expect(stock.product.sku, 'BISKUIT-01');
      expect(stock.product.categoryName, 'Umum');
      expect(stock.product.unit, 'Pcs');
      expect(stock.product.minimumStock, 0);
      expect(stock.product.isActive, isTrue);
      expect(stock.available, 5);
      final movements = await migrated.listMovements(
        warehouseId: defaultWarehouseId,
        productId: stock.product.id,
      );
      expect(movements.single.document, 'Barang masuk lama #1');
      await seedTestAccount(upgraded);
      await migrated.saveSale([
        const SaleItemInput(productId: 17, quantity: 2),
      ]);
      expect((await migrated.listStock()).single.available, 3);
    },
  );
}
