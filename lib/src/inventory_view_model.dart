import 'package:flutter/foundation.dart';

import 'inventory.dart';
import 'master_data.dart';
import 'sales.dart';
import 'stock_movement.dart';

class InventoryViewModel extends ChangeNotifier {
  InventoryViewModel(
    this._repository,
    this._salesRepository,
    this._masterDataRepository, {
    required this.canEditProducts,
  });

  final InventoryRepository _repository;
  final SalesRepository _salesRepository;
  final MasterDataRepository _masterDataRepository;
  final bool canEditProducts;
  List<StockBalance> _stock = const [];
  List<MasterDataRecord> _categories = const [];
  List<MasterDataRecord> _warehouses = const [];
  int _warehouseId = defaultWarehouseId;
  bool _loading = false;
  bool _saving = false;
  bool _disposed = false;
  String? _loadError;
  int _request = 0;

  List<StockBalance> get stock => _stock;
  List<MasterDataRecord> get categories => _categories;
  List<MasterDataRecord> get warehouses => _warehouses;
  int get warehouseId => _warehouseId;
  bool get loading => _loading;
  bool get saving => _saving;
  String? get loadError => _loadError;

  Future<void> refresh() async {
    final request = ++_request;
    _loading = true;
    _loadError = null;
    _notify();
    try {
      final stock = await _repository.listStock(warehouseId: _warehouseId);
      final warehouses = await _masterDataRepository.listMasterData(
        MasterDataKind.warehouse,
      );
      final categories = canEditProducts
          ? await _masterDataRepository.listMasterData(MasterDataKind.category)
          : const <MasterDataRecord>[];
      if (request == _request) {
        _stock = List.unmodifiable(stock);
        _categories = List.unmodifiable(categories);
        _warehouses = List.unmodifiable(warehouses);
      }
    } catch (_) {
      if (request == _request) _loadError = 'Data persediaan gagal dimuat.';
    } finally {
      if (request == _request) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<void> selectWarehouse(int id) async {
    if (_saving || _warehouseId == id) return;
    _warehouseId = id;
    await refresh();
  }

  Future<List<StockMovement>> loadMovements({
    required int warehouseId,
    required int productId,
  }) =>
      _repository.listMovements(warehouseId: warehouseId, productId: productId);

  Future<void> saveProduct({
    Product? original,
    required String sku,
    required String name,
    required int sellingPrice,
    required int categoryId,
    required String unit,
    required int minimumStock,
    required bool isActive,
  }) {
    return _save(() {
      if (original == null) {
        return _repository.addProduct(
          sku: sku,
          name: name,
          sellingPrice: sellingPrice,
          categoryId: categoryId,
          unit: unit,
          minimumStock: minimumStock,
        );
      }
      return _repository.updateProduct(
        productId: original.id,
        name: name,
        sellingPrice: sellingPrice,
        categoryId: categoryId,
        unit: unit,
        minimumStock: minimumStock,
        isActive: isActive,
      );
    });
  }

  Future<Sale> saveSale(List<SaleItemInput> items) {
    final warehouse = _warehouseId;
    return _save(
      () => _salesRepository.saveSale(items, warehouseId: warehouse),
    );
  }

  Future<T> _save<T>(Future<T> Function() save) async {
    if (_saving) throw const ErpInputException('Penyimpanan sedang berjalan.');
    _saving = true;
    _notify();
    try {
      final result = await save();
      await refresh();
      return result;
    } finally {
      _saving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
