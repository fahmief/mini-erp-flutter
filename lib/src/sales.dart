import 'inventory.dart';
import 'master_data.dart';

class SaleItemInput {
  const SaleItemInput({required this.productId, required this.quantity});

  final int productId;
  final int quantity;
}

class SaleItem {
  const SaleItem({
    required this.product,
    required this.quantity,
    required this.unitPrice,
  });

  final Product product;
  final int quantity;
  final int unitPrice;

  int get productId => product.id;
  BigInt get subtotal => BigInt.from(quantity) * BigInt.from(unitPrice);
}

class Sale {
  Sale({
    required this.id,
    required this.soldAt,
    required List<SaleItem> items,
    this.warehouseId = defaultWarehouseId,
    this.warehouseName = defaultWarehouseName,
  }) : items = List.unmodifiable(items);

  final int id;
  final DateTime soldAt;
  final List<SaleItem> items;
  final int warehouseId;
  final String warehouseName;

  BigInt get total => totalSaleItems(items);
}

BigInt totalSaleItems(Iterable<SaleItem> items) {
  return items.fold(BigInt.zero, (total, item) => total + item.subtotal);
}

abstract interface class SalesRepository {
  Future<Sale> saveSale(
    List<SaleItemInput> items, {
    int warehouseId = defaultWarehouseId,
  });

  Future<List<Sale>> listSalesForDay(DateTime day);
}
