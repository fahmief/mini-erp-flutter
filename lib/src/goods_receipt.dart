import 'purchase_order.dart';

String goodsReceiptNumber(int id) => 'GR-${id.toString().padLeft(6, '0')}';

typedef GoodsReceiptLine = ({
  String sku,
  String name,
  String unit,
  int quantity,
});

class GoodsReceipt {
  GoodsReceipt({
    required this.id,
    required this.orderId,
    required this.date,
    required this.warehouseName,
    required this.supplierName,
    required List<GoodsReceiptLine> items,
  }) : items = List.unmodifiable(items);

  final int id;
  final int orderId;
  final DateTime date;
  final String warehouseName;
  final String supplierName;
  final List<GoodsReceiptLine> items;

  String get number => goodsReceiptNumber(id);
  String get orderNumber => purchaseOrderNumber(orderId);
}

abstract interface class GoodsReceiptRepository {
  Future<List<GoodsReceipt>> listReceipts({
    required DateTime start,
    required DateTime end,
    int? warehouseId,
  });

  Future<int> receive({
    required int orderId,
    required int warehouseId,
    required DateTime date,
    required Map<int, int> quantities,
  });
}
