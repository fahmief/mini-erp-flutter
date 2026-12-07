import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'inventory.dart';

Future<Database> openErpDatabase({String? databasePath}) async {
  final filename =
      databasePath ?? path.join(await getDatabasesPath(), 'mini_erp.db');
  return openDatabase(
    filename,
    version: 1,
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
    },
  );
}

class SqliteInventoryRepository implements InventoryRepository {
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
  Future<List<StockBalance>> listStock() async {
    final database = await _database();
    final rows = await database.rawQuery('''
      SELECT p.id, p.sku, p.name, p.selling_price,
             COALESCE(r.received, 0) AS received
      FROM products p
      LEFT JOIN (
        SELECT product_id, SUM(quantity) AS received
        FROM stock_receipts
        GROUP BY product_id
      ) r ON r.product_id = p.id
      ORDER BY p.name COLLATE NOCASE, p.sku
    ''');
    return [
      for (final row in rows)
        StockBalance(
          product: Product(
            id: row['id'] as int,
            sku: row['sku'] as String,
            name: row['name'] as String,
            sellingPrice: row['selling_price'] as int,
          ),
          received: row['received'] as int,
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

  void _validateProduct(String name, int sellingPrice) {
    if (name.trim().isEmpty) {
      throw const ErpInputException('Masukkan nama produk.');
    }
    if (sellingPrice <= 0) {
      throw const ErpInputException('Harga harus lebih dari nol.');
    }
  }
}
