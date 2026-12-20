import 'master_data.dart';
import 'stock_movement.dart';

class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.sellingPrice,
    this.categoryId = defaultProductCategoryId,
    this.categoryName = defaultProductCategoryName,
    this.unit = defaultProductUnit,
    this.minimumStock = 0,
    this.isActive = true,
  });

  final int id;
  final String sku;
  final String name;
  final int sellingPrice;
  final int categoryId;
  final String categoryName;
  final String unit;
  final int minimumStock;
  final bool isActive;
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
  bool get belowMinimum => available < product.minimumStock;
}

class ErpInputException implements Exception {
  const ErpInputException(this.message);

  final String message;
}

abstract interface class InventoryRepository {
  Future<List<StockBalance>> listStock({int warehouseId = defaultWarehouseId});

  Future<List<StockMovement>> listMovements({
    required int warehouseId,
    required int productId,
  });

  Future<void> addProduct({
    required String sku,
    required String name,
    required int sellingPrice,
    int categoryId = defaultProductCategoryId,
    String unit = defaultProductUnit,
    int minimumStock = 0,
  });

  Future<void> updateProduct({
    required int productId,
    required String name,
    required int sellingPrice,
    int? categoryId,
    String? unit,
    int? minimumStock,
    bool? isActive,
  });
}
