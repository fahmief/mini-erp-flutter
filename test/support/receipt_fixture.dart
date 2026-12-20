import 'package:mini_erp_toko/src/goods_receipt_database.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:sqflite/sqflite.dart';

import 'account_fixture.dart';

Future<PurchaseOrder> saveTestOrder(
  PurchaseOrderRepository orders, {
  required int supplierId,
  required List<PurchaseItemInput> items,
  bool approve = true,
}) async {
  final id = await orders.saveDraft(
    supplierId: supplierId,
    date: DateTime.now(),
    items: items,
  );
  final draft = (await orders.listOrders()).singleWhere(
    (order) => order.id == id,
  );
  if (!approve) return draft;
  await orders.approve(draft);
  return (await orders.listOrders()).singleWhere((order) => order.id == id);
}

Map<int, int> orderedQuantities(PurchaseOrder order) => {
  for (final line in order.lines) line.id: line.input.quantity,
};

Future<void> receiveTestStock(
  Database database, {
  required int productId,
  required int quantity,
}) async {
  final suppliers = await database.query(
    'suppliers',
    columns: ['id'],
    limit: 1,
  );
  final supplierId = suppliers.isEmpty
      ? await database.insert('suppliers', {
          'code': 'SUP-UJI',
          'name': 'Pemasok Uji',
        })
      : suppliers.single['id'] as int;
  final orders = SqlitePurchaseOrderRepository(
    () async => database,
    permitTestAccount,
  );
  final order = await saveTestOrder(
    orders,
    supplierId: supplierId,
    items: [PurchaseItemInput(productId, quantity, 8000)],
  );
  final receipts = SqliteGoodsReceiptRepository(
    () async => database,
    permitTestAccount,
  );
  await receipts.receive(
    orderId: order.id,
    warehouseId: defaultWarehouseId,
    date: DateTime.now(),
    quantities: orderedQuantities(order),
  );
}
