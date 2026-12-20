import 'package:mini_erp_toko/src/account_database.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:sqflite/sqflite.dart';

const testAdmin = LocalAccount(
  id: 1,
  username: 'admin-uji',
  name: 'Admin Uji',
  role: UserRole.admin,
  isActive: true,
);

const testPassword = 'Sandi-Fiktif-2026';

Future<void> seedTestAccount(Database database) async {
  await database.insert('users', {
    'id': testAdmin.id,
    'username': testAdmin.username,
    'name': testAdmin.name,
    'role': testAdmin.role.name,
    'password_digest': 'akun-fixture-tanpa-login',
  });
}

Future<LocalAccount> permitTestAccount(
  DatabaseExecutor database,
  ErpPermission permission,
) async => testAdmin;

Future<SqliteAccountRepository> authenticateTestAdmin(Database database) async {
  final accounts = SqliteAccountRepository(() async => database);
  if (await accounts.needsSetup()) {
    await accounts.setUpAdmin(
      name: testAdmin.name,
      username: testAdmin.username,
      password: testPassword,
    );
  } else {
    await accounts.signIn(username: testAdmin.username, password: testPassword);
  }
  return accounts;
}
