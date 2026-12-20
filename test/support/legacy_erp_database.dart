import 'package:mini_erp_toko/src/account_database.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:sqflite/sqflite.dart';

Future<Database> openLegacyErpDatabase(
  String filename, {
  required int version,
}) {
  return openDatabase(
    filename,
    version: version,
    onConfigure: (database) => database.execute('PRAGMA foreign_keys = ON'),
    onCreate: (database, version) async {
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
      if (version < 2) return;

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
      if (version >= 3) await addMasterDataSchema(database);
      if (version >= 4) await addAccountsSchema(database);
      if (version >= 5) await addPurchaseOrderSchema(database);
    },
  );
}
