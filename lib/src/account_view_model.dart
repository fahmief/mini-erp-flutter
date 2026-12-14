import 'package:flutter/foundation.dart';

import 'accounts.dart';

class AccountViewModel extends ChangeNotifier {
  AccountViewModel(this._repository);

  final AccountRepository _repository;
  bool? _needsSetup;
  String? _loadError;
  bool _disposed = false;

  bool? get needsSetup => _needsSetup;
  String? get loadError => _loadError;
  LocalAccount? get account => _repository.currentAccount;

  Future<void> checkSetup() async {
    _loadError = null;
    _notify();
    try {
      _needsSetup = await _repository.needsSetup();
    } catch (_) {
      _loadError = 'Data akun gagal dimuat.';
    }
    _notify();
  }

  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    await _repository.signIn(username: username, password: password);
    _notify();
  }

  Future<void> setUpAdmin({
    required String name,
    required String username,
    required String password,
  }) async {
    await _repository.setUpAdmin(
      name: name,
      username: username,
      password: password,
    );
    _needsSetup = false;
    _notify();
  }

  void signOut() {
    _repository.signOut();
    _notify();
  }

  Future<List<LocalAccount>> listAccounts() => _repository.listAccounts();

  Future<void> saveAccount({
    required LocalAccount? original,
    required String name,
    required String username,
    required String password,
    required UserRole role,
    required bool isActive,
  }) async {
    if (original == null) {
      await _repository.createAccount(
        name: name,
        username: username,
        password: password,
        role: role,
      );
    } else {
      await _repository.updateAccount(
        accountId: original.id,
        name: name,
        role: role,
        isActive: isActive,
        newPassword: password.isEmpty ? null : password,
      );
    }
    _notify();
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
