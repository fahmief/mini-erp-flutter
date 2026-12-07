import 'package:flutter/foundation.dart';

import 'master_data.dart';

class MasterDataViewModel extends ChangeNotifier {
  MasterDataViewModel(this._repository, this._kind);

  final MasterDataRepository _repository;
  final MasterDataKind _kind;
  List<MasterDataRecord> _records = const [];
  bool _loading = false;
  bool _disposed = false;
  String? _loadError;
  int _request = 0;

  List<MasterDataRecord> get records => _records;
  bool get loading => _loading;
  String? get loadError => _loadError;

  Future<void> refresh() async {
    if (_disposed) return;
    final request = ++_request;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final records = await _repository.listMasterData(_kind);
      if (request == _request) _records = List.unmodifiable(records);
    } catch (_) {
      if (request == _request) {
        _loadError = 'Data ${_kind.label.toLowerCase()} gagal dimuat.';
      }
    } finally {
      if (request == _request) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> save({
    int? recordId,
    required String name,
    String? code,
    String? phone,
    String? address,
    required bool isActive,
  }) async {
    await _repository.saveMasterData(
      _kind,
      recordId: recordId,
      name: name,
      code: code,
      phone: phone,
      address: address,
      isActive: isActive,
    );
    await refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    super.dispose();
  }
}
