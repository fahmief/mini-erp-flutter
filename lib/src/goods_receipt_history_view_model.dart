import 'package:flutter/foundation.dart';

import 'goods_receipt.dart';

class GoodsReceiptHistoryViewModel extends ChangeNotifier {
  GoodsReceiptHistoryViewModel(this._repository);

  final GoodsReceiptRepository _repository;
  DateTime _start = _today();
  late DateTime _end = _start;
  int? _warehouseId;
  List<GoodsReceipt> _receipts = const [];
  String? _error;
  bool _loading = true;
  bool _disposed = false;
  int _revision = 0;

  DateTime get start => _start;
  DateTime get end => _end;
  int? get warehouseId => _warehouseId;
  List<GoodsReceipt> get receipts => _receipts;
  String? get error => _error;
  bool get loading => _loading;

  Future<void> setDates(DateTime from, DateTime to) {
    _start = from;
    _end = to;
    return load();
  }

  Future<void> setWarehouse(int? id) {
    _warehouseId = id;
    return load();
  }

  Future<void> load() async {
    final revision = ++_revision;
    _loading = true;
    _receipts = const [];
    _error = null;
    notifyListeners();
    try {
      final found = await _repository.listReceipts(
        start: start,
        end: end,
        warehouseId: warehouseId,
      );
      if (revision == _revision) _receipts = List.unmodifiable(found);
    } catch (_) {
      if (revision == _revision) _error = 'Riwayat penerimaan gagal dimuat.';
    } finally {
      if (revision == _revision && !_disposed) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}
