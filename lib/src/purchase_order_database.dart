import 'package:sqflite/sqflite.dart';

import 'account_database.dart';
import 'accounts.dart';
import 'inventory.dart';
import 'master_data.dart';
import 'purchase_order.dart';

Future<void> addPurchaseOrderSchema(Database database) async {
  await database.execute('''
    CREATE TABLE purchase_orders (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      supplier_id INTEGER NOT NULL REFERENCES suppliers(id),
      supplier_code TEXT NOT NULL,
      supplier_name TEXT NOT NULL,
      supplier_phone TEXT,
      supplier_address TEXT,
      order_date TEXT NOT NULL,
      created_by INTEGER NOT NULL REFERENCES users(id),
      approved_by INTEGER REFERENCES users(id),
      approved_at INTEGER,
      status TEXT NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'APPROVED', 'COMPLETED')),
      revision INTEGER NOT NULL DEFAULT 0 CHECK (revision >= 0),
      CHECK (
        (status = 'DRAFT' AND approved_by IS NULL AND approved_at IS NULL)
        OR (status <> 'DRAFT' AND approved_by IS NOT NULL AND approved_at IS NOT NULL)
      )
    )
  ''');
  await database.execute('''
    CREATE TABLE purchase_order_items (
      id INTEGER PRIMARY KEY,
      purchase_order_id INTEGER NOT NULL REFERENCES purchase_orders(id),
      product_id INTEGER NOT NULL REFERENCES products(id),
      sku TEXT NOT NULL,
      product_name TEXT NOT NULL,
      unit TEXT NOT NULL,
      quantity INTEGER NOT NULL CHECK (quantity > 0),
      unit_price INTEGER NOT NULL CHECK (unit_price > 0),
      UNIQUE (purchase_order_id, product_id)
    )
  ''');
}

class SqlitePurchaseOrderRepository implements PurchaseOrderRepository {
  const SqlitePurchaseOrderRepository(this._open, this._requirePermission);

  final Future<Database> Function() _open;
  final RequireErpPermission _requirePermission;

  @override
  Future<List<PurchaseOrder>> listOrders() async {
    final database = await _open();
    final account = await _requirePermission(
      database,
      ErpPermission.viewPurchaseOrders,
    );
    final rows = await database.rawQuery('''
      SELECT o.*, i.id AS line_id, i.product_id, i.sku, i.product_name,
             i.unit, i.quantity, i.unit_price
      FROM purchase_orders o
      JOIN purchase_order_items i ON i.purchase_order_id = o.id
      ${account.role == UserRole.warehouse ? "WHERE o.status = 'APPROVED'" : ''}
      ORDER BY o.order_date DESC, o.id DESC, i.id
    ''');
    final headers = <int, Map<String, Object?>>{};
    final lines = <int, List<PurchaseLine>>{};
    for (final row in rows) {
      final id = row['id'] as int;
      headers[id] = row;
      lines
          .putIfAbsent(id, () => [])
          .add(
            PurchaseLine(
              row['line_id'] as int,
              _product(row, idColumn: 'product_id', nameColumn: 'product_name'),
              _itemInput(row),
            ),
          );
    }
    return [
      for (final entry in headers.entries)
        _order(entry.value, lines[entry.key]!),
    ];
  }

  @override
  Future<PurchaseOptions> draftOptions() async {
    final database = await _open();
    await _requirePermission(database, ErpPermission.managePurchaseOrders);
    final suppliers = await database.query(
      'suppliers',
      where: 'is_active = 1',
      orderBy: 'name COLLATE NOCASE, id',
    );
    final products = await _activeProducts(database);
    return (
      suppliers: suppliers.map(_supplier).toList(),
      products: products.values.toList(),
    );
  }

  @override
  Future<int> saveDraft({
    PurchaseOrder? original,
    required int supplierId,
    required DateTime date,
    required List<PurchaseItemInput> items,
  }) async {
    final entries = List<PurchaseItemInput>.of(items);
    final database = await _open();
    return database.transaction((transaction) async {
      final actor = await _requirePermission(
        transaction,
        ErpPermission.managePurchaseOrders,
      );
      if (original != null) await _requireDraft(transaction, original);
      final snapshots = await _snapshots(transaction, supplierId, entries);
      final dateOnly = DateTime.utc(date.year, date.month, date.day);
      final values = {
        ..._supplierColumns(snapshots.supplier),
        'order_date': dateOnly.toIso8601String().split('T').first,
      };
      final int id;
      if (original == null) {
        id = await transaction.insert('purchase_orders', {
          ...values,
          'created_by': actor.id,
        });
      } else {
        id = original.id;
        await transaction.update(
          'purchase_orders',
          {...values, 'revision': original.revision + 1},
          where: 'id = ?',
          whereArgs: [id],
        );
        await transaction.delete(
          'purchase_order_items',
          where: 'purchase_order_id = ?',
          whereArgs: [id],
        );
      }
      for (final item in entries) {
        await transaction.insert('purchase_order_items', {
          'purchase_order_id': id,
          'product_id': item.productId,
          ..._productColumns(snapshots.products[item.productId]!),
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
        });
      }
      return id;
    });
  }

  @override
  Future<void> approve(PurchaseOrder order) async {
    final database = await _open();
    await database.transaction((transaction) async {
      final actor = await _requirePermission(
        transaction,
        ErpPermission.managePurchaseOrders,
      );
      final stored = await _requireDraft(transaction, order);
      final lines = await transaction.query(
        'purchase_order_items',
        where: 'purchase_order_id = ?',
        whereArgs: [order.id],
      );
      final snapshots = await _snapshots(
        transaction,
        stored['supplier_id'] as int,
        lines.map(_itemInput).toList(),
      );
      for (final line in lines) {
        final product = snapshots.products[line['product_id'] as int]!;
        await transaction.update(
          'purchase_order_items',
          _productColumns(product),
          where: 'id = ?',
          whereArgs: [line['id']],
        );
      }
      await transaction.update(
        'purchase_orders',
        {
          ..._supplierColumns(snapshots.supplier),
          'status': PurchaseStatus.approved.code,
          'approved_by': actor.id,
          'approved_at': DateTime.now().millisecondsSinceEpoch,
          'revision': order.revision + 1,
        },
        where: 'id = ?',
        whereArgs: [order.id],
      );
    });
  }
}

Future<Map<String, Object?>> _requireDraft(
  DatabaseExecutor database,
  PurchaseOrder order,
) async {
  final rows = await database.query(
    'purchase_orders',
    where: 'id = ?',
    whereArgs: [order.id],
  );
  if (rows.isEmpty) throw const ErpInputException('Pesanan tidak ditemukan.');
  final row = rows.single;
  if (row['status'] != PurchaseStatus.draft.code) {
    throw const ErpInputException('Pesanan sudah disetujui dan terkunci.');
  }
  if (row['revision'] != order.revision) {
    throw const ErpInputException('Draf sudah berubah. Buka ulang pesanan.');
  }
  return row;
}

Future<({MasterDataRecord supplier, Map<int, PurchaseProduct> products})>
_snapshots(
  DatabaseExecutor database,
  int supplierId,
  List<PurchaseItemInput> items,
) async {
  if (items.isEmpty) {
    throw const ErpInputException('Tambahkan minimal satu barang.');
  }
  final suppliers = await database.query(
    'suppliers',
    where: 'id = ? AND is_active = 1',
    whereArgs: [supplierId],
  );
  if (suppliers.isEmpty) throw const ErpInputException('Pilih pemasok aktif.');
  final products = await _activeProducts(database);
  final seen = <int>{};
  for (final item in items) {
    if (!products.containsKey(item.productId)) {
      throw const ErpInputException('Semua barang pesanan harus aktif.');
    }
    if (!seen.add(item.productId)) {
      throw const ErpInputException(
        'Setiap barang hanya boleh muncul satu kali.',
      );
    }
    if (item.quantity <= 0 || item.unitPrice <= 0) {
      throw const ErpInputException(
        'Jumlah dan harga beli harus lebih dari nol.',
      );
    }
  }
  return (supplier: _supplier(suppliers.single), products: products);
}

Future<Map<int, PurchaseProduct>> _activeProducts(
  DatabaseExecutor database,
) async {
  final rows = await database.query(
    'products',
    columns: ['id', 'sku', 'name', 'unit'],
    where: 'is_active = 1',
    orderBy: 'name COLLATE NOCASE, id',
  );
  return {for (final row in rows) row['id'] as int: _product(row)};
}

PurchaseProduct _product(
  Map<String, Object?> row, {
  String idColumn = 'id',
  String nameColumn = 'name',
}) => (
  id: row[idColumn] as int,
  sku: row['sku'] as String,
  name: row[nameColumn] as String,
  unit: row['unit'] as String,
);

MasterDataRecord _supplier(Map<String, Object?> row) => MasterDataRecord(
  id: row['id'] as int,
  name: row['name'] as String,
  code: row['code'] as String,
  phone: row['phone'] as String?,
  address: row['address'] as String?,
);

Map<String, Object?> _supplierColumns(MasterDataRecord supplier) => {
  'supplier_id': supplier.id,
  'supplier_code': supplier.code,
  'supplier_name': supplier.name,
  'supplier_phone': supplier.phone,
  'supplier_address': supplier.address,
};

Map<String, String> _productColumns(PurchaseProduct product) => {
  'sku': product.sku,
  'product_name': product.name,
  'unit': product.unit,
};

PurchaseItemInput _itemInput(Map<String, Object?> row) => PurchaseItemInput(
  row['product_id'] as int,
  row['quantity'] as int,
  row['unit_price'] as int,
);

PurchaseOrder _order(Map<String, Object?> row, List<PurchaseLine> lines) =>
    PurchaseOrder(
      id: row['id'] as int,
      supplier: MasterDataRecord(
        id: row['supplier_id'] as int,
        code: row['supplier_code'] as String,
        name: row['supplier_name'] as String,
        phone: row['supplier_phone'] as String?,
        address: row['supplier_address'] as String?,
      ),
      date: DateTime.parse(row['order_date'] as String),
      status: PurchaseStatus.values.singleWhere(
        (status) => status.code == row['status'],
      ),
      revision: row['revision'] as int,
      createdBy: row['created_by'] as int,
      approvedBy: row['approved_by'] as int?,
      approvedAt: row['approved_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row['approved_at'] as int),
      lines: lines,
    );
