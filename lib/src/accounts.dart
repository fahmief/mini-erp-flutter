enum UserRole {
  admin('Admin'),
  procurement('Pengadaan'),
  warehouse('Gudang');

  const UserRole(this.label);

  final String label;

  bool allows(ErpPermission permission) => switch (permission) {
    ErpPermission.viewStock => true,
    ErpPermission.viewPurchaseOrders => true,
    ErpPermission.viewGoodsReceipts => this == admin || this == warehouse,
    ErpPermission.viewPurchaseOrderPdf => this == admin || this == procurement,
    ErpPermission.viewSuppliers => this == admin || this == procurement,
    ErpPermission.managePurchaseOrders => this == procurement,
    ErpPermission.receiveStock => this == warehouse,
    ErpPermission.manageAccounts ||
    ErpPermission.manageMasterData ||
    ErpPermission.manageSales => this == admin,
  };
}

enum ErpPermission {
  viewStock,
  viewPurchaseOrders,
  viewGoodsReceipts,
  viewPurchaseOrderPdf,
  managePurchaseOrders,
  viewSuppliers,
  manageMasterData,
  receiveStock,
  manageSales,
  manageAccounts,
}

class LocalAccount {
  const LocalAccount({
    required this.id,
    required this.username,
    required this.name,
    required this.role,
    required this.isActive,
  });

  final int id;
  final String username;
  final String name;
  final UserRole role;
  final bool isActive;
}

abstract interface class AccountRepository {
  LocalAccount? get currentAccount;

  Future<bool> needsSetup();

  Future<void> setUpAdmin({
    required String name,
    required String username,
    required String password,
  });

  Future<void> signIn({required String username, required String password});

  void signOut();

  Future<List<LocalAccount>> listAccounts();

  Future<void> createAccount({
    required String name,
    required String username,
    required String password,
    required UserRole role,
  });

  Future<void> updateAccount({
    required int accountId,
    required String name,
    required UserRole role,
    required bool isActive,
    String? newPassword,
  });
}

final _usernamePattern = RegExp(r'^[a-z0-9][a-z0-9._-]{2,31}$');

String normalizeUsername(String value) => value.trim().toLowerCase();

String? accountUsernameError(String? value) {
  if (!_usernamePattern.hasMatch(normalizeUsername(value ?? ''))) {
    return 'Gunakan 3–32 karakter dengan huruf, angka, titik, garis bawah, atau tanda hubung. Awali dengan huruf atau angka.';
  }
  return null;
}

String? accountPasswordError(String? value) {
  if (value == null ||
      value.length < 12 ||
      value.length > 128 ||
      value.trim().isEmpty) {
    return 'Gunakan kata sandi 12–128 karakter.';
  }
  return null;
}
