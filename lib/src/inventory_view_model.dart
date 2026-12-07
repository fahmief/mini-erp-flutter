import 'package:flutter/foundation.dart';

import 'inventory.dart';
import 'sales.dart';

class InventoryViewModel extends ChangeNotifier {
  InventoryViewModel(this._repository, this._salesRepository);

  final InventoryRepository _repository;
  final SalesRepository _salesRepository;
  List<StockBalance> _stock = const [];
  bool _loading = false;
  bool _saving = false;
  bool _disposed = false;
  String? _loadError;
  int _request = 0;

  List<StockBalance> get stock => _stock;
  bool get loading => _loading;
  bool get saving => _saving;
  String? get loadError => _loadError;

  Future<void> refresh() async {
    final request = ++_request;
    _loading = true;
    _loadError = null;
    _notify();
    try {
      final stock = await _repository.listStock();
      if (request == _request) _stock = List.unmodifiable(stock);
    } catch (_) {
      if (request == _request) _loadError = 'Data stok gagal dimuat.';
    } finally {
      if (request == _request) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<void> saveProduct({
    Product? original,
    required String sku,
    required String name,
    required int sellingPrice,
  }) {
    return _save(() {
      if (original == null) {
        return _repository.addProduct(
          sku: sku,
          name: name,
          sellingPrice: sellingPrice,
        );
      }
      return _repository.updateProduct(
        productId: original.id,
        name: name,
        sellingPrice: sellingPrice,
      );
    });
  }

  Future<void> receiveStock({required int productId, required int quantity}) {
    return _save(
      () => _repository.receiveStock(productId: productId, quantity: quantity),
    );
  }

  Future<Sale> saveSale(List<SaleItemInput> items) {
    return _save(() => _salesRepository.saveSale(items));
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
