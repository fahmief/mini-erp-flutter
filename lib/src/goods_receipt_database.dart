import 'package:sqflite/sqflite.dart';

import 'account_database.dart';
import 'accounts.dart';
import 'goods_receipt.dart';
import 'inventory.dart';
import 'master_data.dart';
import 'master_data_database.dart';
import 'purchase_order.dart';

Future<void> addWarehouseInventorySchema(Database db) async {
  await db.execute('''
    CREATE TABLE sales_v6 (
      id INTEGER PRIMARY KEY,
      sold_at INTEGER NOT NULL,
      warehouse_id INTEGER NOT NULL REFERENCES warehouses(id),
      sold_by INTEGER REFERENCES users(id)
    )
  ''');
  await db.execute('''
    CREATE TABLE sale_items_v6 (
      id INTEGER PRIMARY KEY,
      sale_id INTEGER NOT NULL REFERENCES sales_v6(id),
      product_id INTEGER NOT NULL REFERENCES products(id),
      quantity INTEGER NOT NULL CHECK (quantity > 0),
      unit_price INTEGER NOT NULL CHECK (unit_price > 0),
      UNIQUE (sale_id, product_id)
    )
  ''');
  await db.execute(
    '''
    INSERT INTO sales_v6(id, sold_at, warehouse_id)
    SELECT id, sold_at, ? FROM sales
  ''',
    [defaultWarehouseId],
  );
  await db.execute('''
    INSERT INTO sale_items_v6(id, sale_id, product_id, quantity, unit_price)
    SELECT id, sale_id, product_id, quantity, unit_price FROM sale_items
  ''');
  await db.execute('DROP TABLE sale_items');
  await db.execute('DROP TABLE sales');
  await db.execute('ALTER TABLE sales_v6 RENAME TO sales');
  await db.execute('ALTER TABLE sale_items_v6 RENAME TO sale_items');
  await db.execute(
    'CREATE INDEX sale_items_by_product ON sale_items(product_id)',
  );
  await db.execute('CREATE INDEX sales_by_date ON sales(sold_at)');

  await db.execute('''
    CREATE TABLE goods_receipts (
      id INTEGER PRIMARY KEY,
      purchase_order_id INTEGER NOT NULL UNIQUE REFERENCES purchase_orders(id),
      warehouse_id INTEGER NOT NULL REFERENCES warehouses(id),
      received_at INTEGER NOT NULL,
      received_by INTEGER NOT NULL REFERENCES users(id)
    )
  ''');
  await db.execute('''
    CREATE TABLE goods_receipt_items (
      id INTEGER PRIMARY KEY,
      goods_receipt_id INTEGER NOT NULL REFERENCES goods_receipts(id),
      purchase_order_item_id INTEGER NOT NULL UNIQUE
        REFERENCES purchase_order_items(id),
      quantity INTEGER NOT NULL CHECK (quantity > 0)
    )
  ''');
  await db.execute('''
    CREATE TABLE stock_movements (
      id INTEGER PRIMARY KEY,
      product_id INTEGER NOT NULL REFERENCES products(id),
      warehouse_id INTEGER NOT NULL REFERENCES warehouses(id),
      direction TEXT NOT NULL,
      quantity INTEGER NOT NULL CHECK (quantity > 0),
      occurred_at INTEGER NOT NULL,
      goods_receipt_item_id INTEGER UNIQUE REFERENCES goods_receipt_items(id),
      sale_item_id INTEGER UNIQUE REFERENCES sale_items(id),
      legacy_receipt_id INTEGER UNIQUE REFERENCES stock_receipts(id),
      CHECK (
        (direction = 'IN' AND sale_item_id IS NULL AND
          ((goods_receipt_item_id IS NULL) <> (legacy_receipt_id IS NULL)))
        OR (direction = 'OUT' AND sale_item_id IS NOT NULL AND
          goods_receipt_item_id IS NULL AND legacy_receipt_id IS NULL)
      )
    )
  ''');
  await db.execute('''
    CREATE INDEX stock_movements_by_warehouse_product
    ON stock_movements(warehouse_id, product_id, occurred_at)
  ''');
  await db.execute(
    '''
    INSERT INTO stock_movements
      (product_id, warehouse_id, direction, quantity, occurred_at, legacy_receipt_id)
    SELECT product_id, ?, 'IN', quantity, received_at, id FROM stock_receipts
  ''',
    [defaultWarehouseId],
  );
  await db.execute('''
    INSERT INTO stock_movements
      (product_id, warehouse_id, direction, quantity, occurred_at, sale_item_id)
    SELECT i.product_id, s.warehouse_id, 'OUT', i.quantity, s.sold_at, i.id
    FROM sale_items i JOIN sales s ON s.id = i.sale_id
  ''');
}

class SqliteGoodsReceiptRepository implements GoodsReceiptRepository {
  const SqliteGoodsReceiptRepository(this._open, this._requirePermission);

  final Future<Database> Function() _open;
  final RequireErpPermission _requirePermission;

  @override
  Future<List<GoodsReceipt>> listReceipts({
    required DateTime start,
    required DateTime end,
    int? warehouseId,
  }) async {
    final first = DateTime(start.year, start.month, start.day);
    final until = DateTime(end.year, end.month, end.day + 1);
    final database = await _open();
    await _requirePermission(database, ErpPermission.viewGoodsReceipts);
    final rows = await database.rawQuery(
      '''
      SELECT g.id, g.purchase_order_id, g.received_at,
             w.name AS warehouse, o.supplier_name,
             i.sku, i.product_name, i.unit, d.quantity
      FROM goods_receipts g
      JOIN warehouses w ON w.id = g.warehouse_id
      JOIN purchase_orders o ON o.id = g.purchase_order_id
      JOIN goods_receipt_items d ON d.goods_receipt_id = g.id
      JOIN purchase_order_items i ON i.id = d.purchase_order_item_id
      WHERE g.received_at >= ? AND g.received_at < ?
        ${warehouseId == null ? '' : 'AND g.warehouse_id = ?'}
      ORDER BY g.received_at DESC, g.id DESC, d.id
      ''',
      [
        first.millisecondsSinceEpoch,
        until.millisecondsSinceEpoch,
        ?warehouseId,
      ],
    );
    final groups =
        <int, ({Map<String, Object?> header, List<GoodsReceiptLine> items})>{};
    for (final row in rows) {
      final group = groups.putIfAbsent(
        row['id'] as int,
        () => (header: row, items: <GoodsReceiptLine>[]),
      );
      group.items.add((
        sku: row['sku'] as String,
        name: row['product_name'] as String,
        unit: row['unit'] as String,
        quantity: row['quantity'] as int,
      ));
    }
    return [
      for (final entry in groups.entries)
        GoodsReceipt(
          id: entry.key,
          orderId: entry.value.header['purchase_order_id'] as int,
          date: DateTime.fromMillisecondsSinceEpoch(
            entry.value.header['received_at'] as int,
          ),
          warehouseName: entry.value.header['warehouse'] as String,
          supplierName: entry.value.header['supplier_name'] as String,
          items: entry.value.items,
        ),
    ];
  }

  @override
  Future<int> receive({
    required int orderId,
    required int warehouseId,
    required DateTime date,
    required Map<int, int> quantities,
  }) async {
    final physical = Map<int, int>.of(quantities);
    final receivedAt = DateTime(
      date.year,
      date.month,
      date.day,
    ).millisecondsSinceEpoch;
    final database = await _open();
    return database.transaction((txn) async {
      final actor = await _requirePermission(txn, ErpPermission.receiveStock);
      final header = (await txn.query(
        'purchase_orders',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [orderId],
      )).firstOrNull;
      if (header == null) {
        throw const ErpInputException('Pesanan tidak ditemukan.');
      }
      if (header['status'] == PurchaseStatus.completed.code) {
        throw const ErpInputException('Pesanan ini sudah diterima.');
      }
      if (header['status'] != PurchaseStatus.approved.code) {
        throw const ErpInputException('Setujui pesanan sebelum penerimaan.');
      }
      await requireActiveWarehouse(txn, warehouseId);
      final lines = await txn.query(
        'purchase_order_items',
        columns: ['id', 'product_id', 'quantity'],
        where: 'purchase_order_id = ?',
        whereArgs: [orderId],
        orderBy: 'id',
      );
      if (lines.isEmpty ||
          physical.length != lines.length ||
          !lines.every((line) => physical[line['id']] == line['quantity'])) {
        throw const ErpInputException(
          'Jumlah fisik setiap barang harus sama dengan pesanan.',
        );
      }

      final receiptId = await txn.insert('goods_receipts', {
        'purchase_order_id': orderId,
        'warehouse_id': warehouseId,
        'received_at': receivedAt,
        'received_by': actor.id,
      });
      for (final line in lines) {
        final detailId = await txn.insert('goods_receipt_items', {
          'goods_receipt_id': receiptId,
          'purchase_order_item_id': line['id'],
          'quantity': line['quantity'],
        });
        await txn.insert('stock_movements', {
          'product_id': line['product_id'],
          'warehouse_id': warehouseId,
          'direction': 'IN',
          'quantity': line['quantity'],
          'occurred_at': receivedAt,
          'goods_receipt_item_id': detailId,
        });
      }
      final updated = await txn.rawUpdate(
        '''
        UPDATE purchase_orders SET status = ?, revision = revision + 1
        WHERE id = ? AND status = ?
      ''',
        [PurchaseStatus.completed.code, orderId, PurchaseStatus.approved.code],
      );
      if (updated != 1) {
        throw const ErpInputException('Status pesanan berubah. Buka ulang PO.');
      }
      return receiptId;
    });
  }
}
