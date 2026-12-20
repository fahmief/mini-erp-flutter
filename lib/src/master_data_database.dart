import 'package:sqflite/sqflite.dart';

import 'account_database.dart';
import 'accounts.dart';
import 'inventory.dart';
import 'master_data.dart';

Future<void> addMasterDataSchema(Database database) async {
  await database.execute('''
    CREATE TABLE categories (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      normalized_name TEXT NOT NULL UNIQUE,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
    )
  ''');
  await database.execute('''
    CREATE TABLE suppliers (
      id INTEGER PRIMARY KEY,
      code TEXT NOT NULL UNIQUE CHECK (length(trim(code)) > 0),
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      phone TEXT,
      address TEXT,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
    )
  ''');
  await database.execute('''
    CREATE TABLE warehouses (
      id INTEGER PRIMARY KEY,
      code TEXT NOT NULL UNIQUE CHECK (length(trim(code)) > 0),
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      location TEXT,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
    )
  ''');
  await database.insert('categories', {
    'id': defaultProductCategoryId,
    'name': defaultProductCategoryName,
    'normalized_name': defaultProductCategoryName.toLowerCase(),
  });
  await database.insert('warehouses', {
    'id': defaultWarehouseId,
    'code': 'GDG-UTAMA',
    'name': defaultWarehouseName,
  });

  await database.execute(
    'ALTER TABLE products ADD COLUMN category_id INTEGER REFERENCES categories(id)',
  );
  await database.execute('''
    ALTER TABLE products ADD COLUMN unit TEXT NOT NULL
      DEFAULT '$defaultProductUnit' CHECK (length(trim(unit)) > 0)
  ''');
  await database.execute('''
    ALTER TABLE products ADD COLUMN minimum_stock INTEGER NOT NULL
      DEFAULT 0 CHECK (minimum_stock >= 0)
  ''');
  await database.execute('''
    ALTER TABLE products ADD COLUMN is_active INTEGER NOT NULL
      DEFAULT 1 CHECK (is_active IN (0, 1))
  ''');
  await database.update('products', {'category_id': defaultProductCategoryId});
}

class SqliteMasterDataRepository implements MasterDataRepository {
  const SqliteMasterDataRepository(this._open, this._requirePermission);

  final Future<Database> Function() _open;
  final RequireErpPermission _requirePermission;

  @override
  Future<List<MasterDataRecord>> listMasterData(MasterDataKind kind) async {
    final database = await _open();
    await _requirePermission(database, switch (kind) {
      MasterDataKind.category => ErpPermission.manageMasterData,
      MasterDataKind.supplier => ErpPermission.viewSuppliers,
      MasterDataKind.warehouse => ErpPermission.viewStock,
    });
    final rows = await database.query(
      _table(kind),
      orderBy: 'name COLLATE NOCASE, id',
    );
    return [
      for (final row in rows)
        MasterDataRecord(
          id: row['id'] as int,
          name: row['name'] as String,
          code: row['code'] as String?,
          phone: row['phone'] as String?,
          address: row['address'] as String? ?? row['location'] as String?,
          isActive: row['is_active'] == 1,
        ),
    ];
  }

  @override
  Future<void> saveMasterData(
    MasterDataKind kind, {
    int? recordId,
    required String name,
    String? code,
    String? phone,
    String? address,
    bool isActive = true,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ErpInputException('Masukkan nama ${kind.label.toLowerCase()}.');
    }
    final normalizedCode = code?.trim().toUpperCase() ?? '';
    if (kind.hasCode && normalizedCode.isEmpty) {
      throw ErpInputException('Masukkan kode ${kind.label.toLowerCase()}.');
    }
    final values = <String, Object?>{
      'name': trimmedName,
      'is_active': isActive ? 1 : 0,
      if (kind.hasCode) 'code': normalizedCode,
      if (kind == MasterDataKind.category)
        'normalized_name': trimmedName.toLowerCase(),
      if (kind == MasterDataKind.supplier) 'phone': phone?.trim(),
      if (kind == MasterDataKind.supplier) 'address': address?.trim(),
      if (kind == MasterDataKind.warehouse) 'location': address?.trim(),
    };
    final database = await _open();
    final table = _table(kind);
    try {
      await database.transaction((transaction) async {
        await _requirePermission(transaction, ErpPermission.manageMasterData);
        if (recordId == null) {
          await transaction.insert(table, values);
        } else {
          final updated = await transaction.update(
            table,
            values,
            where: 'id = ?',
            whereArgs: [recordId],
          );
          if (updated == 0) {
            throw ErpInputException('${kind.label} tidak ditemukan.');
          }
        }
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        final key = kind.hasCode ? 'Kode' : 'Nama';
        throw ErpInputException(
          '$key ${kind.label.toLowerCase()} sudah dipakai.',
        );
      }
      rethrow;
    }
  }
}

Future<String> requireActiveWarehouse(
  DatabaseExecutor database,
  int warehouseId,
) async {
  final found = await database.query(
    'warehouses',
    columns: ['name'],
    where: 'id = ? AND is_active = 1',
    whereArgs: [warehouseId],
  );
  if (found.isEmpty) {
    throw const ErpInputException('Pilih gudang yang aktif.');
  }
  return found.single['name'] as String;
}

String _table(MasterDataKind kind) => switch (kind) {
  MasterDataKind.category => 'categories',
  MasterDataKind.supplier => 'suppliers',
  MasterDataKind.warehouse => 'warehouses',
};
