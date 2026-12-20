import 'package:sqflite/sqflite.dart';

import 'accounts.dart';
import 'inventory.dart';
import 'password_digest.dart';

typedef RequireErpPermission =
    Future<LocalAccount> Function(DatabaseExecutor, ErpPermission);

Future<void> addAccountsSchema(Database database) {
  final roles = UserRole.values.map((role) => "'${role.name}'").join(', ');
  return database.execute('''
    CREATE TABLE users (
      id INTEGER PRIMARY KEY,
      username TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL CHECK (length(trim(name)) > 0),
      role TEXT NOT NULL CHECK (role IN ($roles)),
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
      password_digest TEXT NOT NULL
    )
  ''');
}

class SqliteAccountRepository implements AccountRepository {
  SqliteAccountRepository(this._open);

  final Future<Database> Function() _open;
  LocalAccount? _account;
  int _sessionRevision = 0;

  @override
  LocalAccount? get currentAccount => _account;

  @override
  Future<bool> needsSetup() async {
    final database = await _open();
    return (await database.query('users', columns: ['id'], limit: 1)).isEmpty;
  }

  @override
  Future<void> setUpAdmin({
    required String name,
    required String username,
    required String password,
  }) async {
    final sessionRevision = _sessionRevision;
    _validateNewAccount(name, username, password);
    final digest = await hashAccountPassword(password);
    final database = await _open();
    final account = await database.transaction((transaction) async {
      final rows = await transaction.query('users', columns: ['id'], limit: 1);
      if (rows.isNotEmpty) {
        throw const ErpInputException(
          'Akun pertama sudah dibuat. Silakan masuk.',
        );
      }
      return _insertAccount(
        transaction,
        name: name,
        username: username,
        role: UserRole.admin,
        digest: digest,
      );
    });
    _startSession(account, sessionRevision);
  }

  @override
  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    const invalidCredentials = ErpInputException(
      'Nama pengguna atau kata sandi salah, atau akun nonaktif.',
    );
    final sessionRevision = _sessionRevision;
    if (password.isEmpty || password.length > 128) throw invalidCredentials;
    final database = await _open();
    final matches = await database.query(
      'users',
      where: 'username = ? AND is_active = 1',
      whereArgs: [normalizeUsername(username)],
    );
    if (matches.isEmpty) throw invalidCredentials;

    final record = matches.single;
    final digest = record['password_digest'] as String;
    if (!await verifyAccountPassword(password, digest)) {
      throw invalidCredentials;
    }

    final latest = await _findAccount(database, record['id'] as int);
    if (latest == null ||
        latest['is_active'] != 1 ||
        latest['password_digest'] != digest) {
      throw invalidCredentials;
    }
    _startSession(_accountFromRow(latest), sessionRevision);
  }

  @override
  void signOut() {
    _account = null;
    _sessionRevision++;
  }

  Future<LocalAccount> requirePermission(
    DatabaseExecutor database,
    ErpPermission permission,
  ) async {
    final account = _account;
    final revision = _sessionRevision;
    if (account == null) {
      throw const ErpInputException('Masuk terlebih dahulu.');
    }
    final record = await _findAccount(database, account.id);
    _checkSession(revision);
    if (record == null || record['is_active'] != 1) {
      signOut();
      throw const ErpInputException('Sesi sudah berakhir. Masuk kembali.');
    }
    final current = _accountFromRow(record);
    if (!current.role.allows(permission)) {
      throw const ErpInputException('Peran ini tidak memiliki akses.');
    }
    return current;
  }

  @override
  Future<List<LocalAccount>> listAccounts() async {
    final database = await _open();
    await requirePermission(database, ErpPermission.manageAccounts);
    final rows = await database.query(
      'users',
      columns: ['id', 'username', 'name', 'role', 'is_active'],
      orderBy: 'name COLLATE NOCASE, id',
    );
    return rows.map(_accountFromRow).toList();
  }

  @override
  Future<void> createAccount({
    required String name,
    required String username,
    required String password,
    required UserRole role,
  }) async {
    final revision = _sessionRevision;
    final database = await _open();
    await requirePermission(database, ErpPermission.manageAccounts);
    _validateNewAccount(name, username, password);
    final digest = await hashAccountPassword(password);
    await database.transaction((transaction) async {
      _checkSession(revision);
      await requirePermission(transaction, ErpPermission.manageAccounts);
      await _insertAccount(
        transaction,
        name: name,
        username: username,
        role: role,
        digest: digest,
      );
    });
  }

  @override
  Future<void> updateAccount({
    required int accountId,
    required String name,
    required UserRole role,
    required bool isActive,
    String? newPassword,
  }) async {
    final revision = _sessionRevision;
    final database = await _open();
    await requirePermission(database, ErpPermission.manageAccounts);
    _validateName(name);
    if (newPassword != null) _validatePassword(newPassword);
    final digest = newPassword == null
        ? null
        : await hashAccountPassword(newPassword);

    final updated = await database.transaction((transaction) async {
      _checkSession(revision);
      await requirePermission(transaction, ErpPermission.manageAccounts);
      final record = await _findAccount(transaction, accountId);
      if (record == null) {
        throw const ErpInputException('Akun tidak ditemukan.');
      }
      final current = _accountFromRow(record);
      if (current.role == UserRole.admin &&
          current.isActive &&
          (role != UserRole.admin || !isActive)) {
        final otherAdmins = await transaction.query(
          'users',
          columns: ['id'],
          where: 'role = ? AND is_active = 1 AND id != ?',
          whereArgs: [UserRole.admin.name, accountId],
          limit: 1,
        );
        if (otherAdmins.isEmpty) {
          throw const ErpInputException(
            'Harus ada setidaknya satu Admin aktif.',
          );
        }
      }
      await transaction.update(
        'users',
        {
          'name': name.trim(),
          'role': role.name,
          'is_active': isActive ? 1 : 0,
          'password_digest': ?digest,
        },
        where: 'id = ?',
        whereArgs: [accountId],
      );
      return LocalAccount(
        id: accountId,
        username: current.username,
        name: name.trim(),
        role: role,
        isActive: isActive,
      );
    });

    final account = _account;
    if (revision == _sessionRevision &&
        account != null &&
        account.id == accountId) {
      if (!isActive || role != account.role || digest != null) {
        signOut();
      } else {
        _account = updated;
      }
    }
  }

  void _startSession(LocalAccount account, int revision) {
    _checkSession(revision);
    _account = account;
    _sessionRevision++;
  }

  void _checkSession(int revision) {
    if (revision != _sessionRevision) {
      throw const ErpInputException('Sesi sudah berakhir. Masuk kembali.');
    }
  }
}

Future<Map<String, Object?>?> _findAccount(
  DatabaseExecutor database,
  int id,
) async {
  final accounts = await database.query(
    'users',
    where: 'id = ?',
    whereArgs: [id],
  );
  return accounts.singleOrNull;
}

Future<LocalAccount> _insertAccount(
  DatabaseExecutor database, {
  required String name,
  required String username,
  required UserRole role,
  required String digest,
}) async {
  final record = <String, Object?>{
    'username': normalizeUsername(username),
    'name': name.trim(),
    'role': role.name,
    'is_active': 1,
    'password_digest': digest,
  };
  try {
    record['id'] = await database.insert('users', record);
    return _accountFromRow(record);
  } on DatabaseException catch (error) {
    if (error.isUniqueConstraintError()) {
      throw const ErpInputException('Nama pengguna sudah dipakai.');
    }
    rethrow;
  }
}

LocalAccount _accountFromRow(Map<String, Object?> row) {
  return LocalAccount(
    id: row['id'] as int,
    username: row['username'] as String,
    name: row['name'] as String,
    role: UserRole.values.byName(row['role'] as String),
    isActive: row['is_active'] == 1,
  );
}

void _validateNewAccount(String name, String username, String password) {
  _validateName(name);
  if (accountUsernameError(username) case final error?) {
    throw ErpInputException(error);
  }
  _validatePassword(password);
}

void _validateName(String name) {
  if (name.trim().isEmpty) {
    throw const ErpInputException('Masukkan nama lengkap.');
  }
}

void _validatePassword(String password) {
  if (accountPasswordError(password) case final error?) {
    throw ErpInputException(error);
  }
}
