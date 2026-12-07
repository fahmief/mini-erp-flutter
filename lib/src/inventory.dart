class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.sellingPrice,
  });

  final int id;
  final String sku;
  final String name;
  final int sellingPrice;
}

class StockBalance {
  const StockBalance({
    required this.product,
    required this.received,
    this.sold = 0,
  });

  final Product product;
  final int received;
  final int sold;

  int get available => received - sold;
}

class ErpInputException implements Exception {
  const ErpInputException(this.message);

  final String message;
}

abstract interface class InventoryRepository {
  Future<List<StockBalance>> listStock();

  Future<void> addProduct({
    required String sku,
    required String name,
    required int sellingPrice,
  });

  Future<void> updateProduct({
    required int productId,
    required String name,
    required int sellingPrice,
  });

  Future<void> receiveStock({required int productId, required int quantity});
}
