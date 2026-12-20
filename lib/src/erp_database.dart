import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'inventory.dart';
import 'sales.dart';

Future<Database> openErpDatabase({String? databasePath}) async {
  final filename =
      databasePath ?? path.join(await getDatabasesPath(), 'mini_erp.db');
  return openDatabase(
    filename,
    version: 2,
    onConfigure: (database) => database.execute('PRAGMA foreign_keys = ON'),
    onCreate: (database, _) async {
      await database.execute('''
        CREATE TABLE products (
          id INTEGER PRIMARY KEY,
          sku TEXT NOT NULL UNIQUE CHECK (length(trim(sku)) > 0),
          name TEXT NOT NULL CHECK (length(trim(name)) > 0),
          selling_price INTEGER NOT NULL CHECK (selling_price > 0)
        )
      ''');
      await database.execute('''
        CREATE TABLE stock_receipts (
          id INTEGER PRIMARY KEY,
          product_id INTEGER NOT NULL REFERENCES products(id),
          quantity INTEGER NOT NULL CHECK (quantity > 0),
          received_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE INDEX stock_receipts_by_product ON stock_receipts(product_id)
      ''');
      await _createSalesTables(database);
    },
    onUpgrade: (database, oldVersion, _) async {
      if (oldVersion < 2) await _createSalesTables(database);
    },
  );
}

Future<void> _createSalesTables(Database database) async {
  await database.execute('''
    CREATE TABLE sales (
      id INTEGER PRIMARY KEY,
      sold_at INTEGER NOT NULL
    )
  ''');
  await database.execute('''
    CREATE TABLE sale_items (
      id INTEGER PRIMARY KEY,
      sale_id INTEGER NOT NULL REFERENCES sales(id),
      product_id INTEGER NOT NULL REFERENCES products(id),
      quantity INTEGER NOT NULL CHECK (quantity > 0),
      unit_price INTEGER NOT NULL CHECK (unit_price > 0),
      UNIQUE (sale_id, product_id)
    )
  ''');
  await database.execute('''
    CREATE INDEX sale_items_by_product ON sale_items(product_id)
  ''');
}

class SqliteInventoryRepository
    implements InventoryRepository, SalesRepository {
  SqliteInventoryRepository(this._open);

  final Future<Database> Function() _open;
  Future<Database>? _connection;

  Future<Database> _database() async {
    final connection = _connection ??= _open();
    try {
      return await connection;
    } catch (_) {
      if (identical(_connection, connection)) _connection = null;
      rethrow;
    }
  }

  @override
  Future<List<StockBalance>> listStock() async => _readStock(await _database());

  Future<List<StockBalance>> _readStock(DatabaseExecutor database) async {
    final rows = await database.rawQuery('''
      SELECT p.id, p.sku, p.name, p.selling_price,
             COALESCE(r.received, 0) AS received,
             COALESCE(s.sold, 0) AS sold
      FROM products p
      LEFT JOIN (
        SELECT product_id, SUM(quantity) AS received
        FROM stock_receipts
        GROUP BY product_id
      ) r ON r.product_id = p.id
      LEFT JOIN (
        SELECT product_id, SUM(quantity) AS sold
        FROM sale_items
        GROUP BY product_id
      ) s ON s.product_id = p.id
      ORDER BY p.name COLLATE NOCASE, p.sku
    ''');
    return [
      for (final row in rows)
        StockBalance(
          product: _productFromRow(row),
          received: row['received'] as int,
          sold: row['sold'] as int,
        ),
    ];
  }

  @override
  Future<void> addProduct({
    required String sku,
    required String name,
    required int sellingPrice,
  }) async {
    final normalizedSku = sku.trim().toUpperCase();
    if (normalizedSku.isEmpty) {
      throw const ErpInputException('Masukkan SKU produk.');
    }
    _validateProduct(name, sellingPrice);
    final database = await _database();
    try {
      await database.insert('products', {
        'sku': normalizedSku,
        'name': name.trim(),
        'selling_price': sellingPrice,
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const ErpInputException('SKU sudah dipakai oleh produk lain.');
      }
      rethrow;
    }
  }

  @override
  Future<void> updateProduct({
    required int productId,
    required String name,
    required int sellingPrice,
  }) async {
    _validateProduct(name, sellingPrice);
    final database = await _database();
    final updated = await database.update(
      'products',
      {'name': name.trim(), 'selling_price': sellingPrice},
      where: 'id = ?',
      whereArgs: [productId],
    );
    if (updated == 0) throw const ErpInputException('Produk tidak ditemukan.');
  }

  @override
  Future<void> receiveStock({
    required int productId,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      throw const ErpInputException('Jumlah masuk harus lebih dari nol.');
    }
    final database = await _database();
    await database.transaction((transaction) async {
      final product = await transaction.query(
        'products',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );
      if (product.isEmpty) {
        throw const ErpInputException('Produk tidak ditemukan.');
      }
      await transaction.insert('stock_receipts', {
        'product_id': productId,
        'quantity': quantity,
        'received_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }

  @override
  Future<Sale> saveSale(List<SaleItemInput> items) async {
    if (items.isEmpty) {
      throw const ErpInputException('Tambahkan produk ke keranjang.');
    }
    final quantities = <int, BigInt>{};
    for (final item in items) {
      if (item.quantity <= 0) {
        throw const ErpInputException('Jumlah jual harus lebih dari nol.');
      }
      final quantity = BigInt.from(item.quantity);
      quantities.update(
        item.productId,
        (current) => current + quantity,
        ifAbsent: () => quantity,
      );
    }

    final database = await _database();
    return database.transaction((transaction) async {
      final stockByProduct = {
        for (final balance in await _readStock(transaction))
          balance.product.id: balance,
      };
      final saleItems = <SaleItem>[];
      for (final entry in quantities.entries) {
        final balance = stockByProduct[entry.key];
        if (balance == null) {
          throw const ErpInputException('Produk tidak ditemukan.');
        }
        if (entry.value > BigInt.from(balance.available)) {
          throw ErpInputException(
            'Stok ${balance.product.name} kurang. Tersedia ${balance.available} unit.',
          );
        }
        saleItems.add(
          SaleItem(
            product: balance.product,
            quantity: entry.value.toInt(),
            unitPrice: balance.product.sellingPrice,
          ),
        );
      }

      final soldAt = DateTime.now();
      final saleId = await transaction.insert('sales', {
        'sold_at': soldAt.millisecondsSinceEpoch,
      });
      for (final item in saleItems) {
        await transaction.insert('sale_items', {
          'sale_id': saleId,
          'product_id': item.productId,
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
        });
      }
      return Sale(id: saleId, soldAt: soldAt, items: saleItems);
    });
  }

  @override
  Future<List<Sale>> listSalesForDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final database = await _database();
    final rows = await database.rawQuery(
      '''
      SELECT s.id AS sale_id, s.sold_at, p.id, p.sku, p.name, p.selling_price,
             i.quantity, i.unit_price
      FROM sales s
      JOIN sale_items i ON i.sale_id = s.id
      JOIN products p ON p.id = i.product_id
      WHERE s.sold_at >= ? AND s.sold_at < ?
      ORDER BY s.sold_at DESC, s.id DESC, i.id
      ''',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );

    final sales = <int, ({DateTime soldAt, List<SaleItem> items})>{};
    for (final row in rows) {
      final sale = sales.putIfAbsent(
        row['sale_id'] as int,
        () => (
          soldAt: DateTime.fromMillisecondsSinceEpoch(row['sold_at'] as int),
          items: <SaleItem>[],
        ),
      );
      sale.items.add(
        SaleItem(
          product: _productFromRow(row),
          quantity: row['quantity'] as int,
          unitPrice: row['unit_price'] as int,
        ),
      );
    }
    return [
      for (final entry in sales.entries)
        Sale(
          id: entry.key,
          soldAt: entry.value.soldAt,
          items: entry.value.items,
        ),
    ];
  }

  void _validateProduct(String name, int sellingPrice) {
    if (name.trim().isEmpty) {
      throw const ErpInputException('Masukkan nama produk.');
    }
    if (sellingPrice <= 0) {
      throw const ErpInputException('Harga harus lebih dari nol.');
    }
  }
}

Product _productFromRow(Map<String, Object?> row) {
  return Product(
    id: row['id'] as int,
    sku: row['sku'] as String,
    name: row['name'] as String,
    sellingPrice: row['selling_price'] as int,
  );
}
