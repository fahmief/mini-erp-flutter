import 'package:flutter/foundation.dart';

import 'goods_receipt.dart';
import 'purchase_order.dart';

class PurchaseOrdersViewModel extends ChangeNotifier {
  PurchaseOrdersViewModel(this._repository, this._receipts);

  final PurchaseOrderRepository _repository;
  final GoodsReceiptRepository? _receipts;
  List<PurchaseOrder> _orders = const [];
  bool _loading = true;
  bool _disposed = false;
  String? _error;
  int _loadRevision = 0;

  bool get loading => _loading;
  String? get error => _error;
  bool get isEmpty => _orders.isEmpty;
  bool get canReceive => _receipts != null;

  Iterable<PurchaseOrder> filteredOrders(String query, PurchaseStatus? status) {
    final text = query.trim().toLowerCase();
    return _orders.where(
      (order) =>
          (status == null || order.status == status) &&
          (order.number.toLowerCase().contains(text) ||
              order.supplier.name.toLowerCase().contains(text) ||
              (order.supplier.code?.toLowerCase().contains(text) ?? false)),
    );
  }

  Future<void> loadOrders() async {
    final revision = ++_loadRevision;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final orders = await _repository.listOrders();
      if (revision == _loadRevision) _orders = orders;
    } catch (_) {
      if (revision == _loadRevision) _error = 'Daftar pesanan gagal dimuat.';
    } finally {
      if (revision == _loadRevision) {
        _loading = false;
        if (!_disposed) notifyListeners();
      }
    }
  }

  Future<PurchaseOptions> draftOptions() => _repository.draftOptions();

  Future<void> saveDraft({
    required PurchaseOrder? original,
    required int supplierId,
    required DateTime date,
    required List<PurchaseItemInput> items,
  }) async {
    await _repository.saveDraft(
      original: original,
      supplierId: supplierId,
      date: date,
      items: items,
    );
  }

  Future<void> approve(PurchaseOrder order) => _repository.approve(order);

  Future<int> receive(
    PurchaseOrder order,
    int warehouseId,
    DateTime date,
    Map<int, int> quantities,
  ) => _receipts!.receive(
    orderId: order.id,
    warehouseId: warehouseId,
    date: date,
    quantities: quantities,
  );

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
