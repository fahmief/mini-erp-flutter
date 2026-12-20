import 'package:flutter/foundation.dart';

import 'sales.dart';

class SalesHistoryViewModel extends ChangeNotifier {
  SalesHistoryViewModel(this._repository);

  final SalesRepository _repository;
  DateTime _day = _calendarDay(DateTime.now());
  List<Sale> _sales = const [];
  bool _loading = false;
  bool _disposed = false;
  String? _loadError;
  int _request = 0;

  DateTime get day => _day;
  List<Sale> get sales => _sales;
  bool get loading => _loading;
  String? get loadError => _loadError;

  Future<void> refresh() => selectDay(_day);

  Future<void> selectDay(DateTime date) async {
    if (_disposed) return;
    final day = _calendarDay(date);
    if (day != _day) {
      _day = day;
      _sales = const [];
    }
    final request = ++_request;
    _loading = true;
    _loadError = null;
    notifyListeners();

    try {
      final sales = await _repository.listSalesForDay(day);
      if (_isCurrent(request)) _sales = List.unmodifiable(sales);
    } catch (_) {
      if (_isCurrent(request)) _loadError = 'Riwayat gagal dimuat.';
    } finally {
      if (_isCurrent(request)) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  bool _isCurrent(int request) => !_disposed && request == _request;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

DateTime _calendarDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);
