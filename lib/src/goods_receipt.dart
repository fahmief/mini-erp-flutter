String goodsReceiptNumber(int id) => 'GR-${id.toString().padLeft(6, '0')}';

abstract interface class GoodsReceiptRepository {
  Future<int> receive({
    required int orderId,
    required int warehouseId,
    required DateTime date,
    required Map<int, int> quantities,
  });
}
