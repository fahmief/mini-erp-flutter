import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/account_database.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/goods_receipt_database.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/account_fixture.dart';
import 'support/receipt_fixture.dart';

void main() {
  late Database database;
  late SqliteAccountRepository accounts;
  late SqliteInventoryRepository inventory;
  late SqliteMasterDataRepository master;
  final denied = throwsA(isA<ErpInputException>());
  const procurementUser = 'pengadaan-uji';
  const warehouseUser = 'gudang-uji';

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openErpDatabase(databasePath: inMemoryDatabasePath);
    accounts = SqliteAccountRepository(() async => database);
    inventory = SqliteInventoryRepository(
      () async => database,
      accounts.requirePermission,
    );
    master = SqliteMasterDataRepository(
      () async => database,
      accounts.requirePermission,
    );
  });

  tearDown(() => database.close());

  Future<void> setUpAdmin() => accounts.setUpAdmin(
    name: testAdmin.name,
    username: testAdmin.username,
    password: testPassword,
  );

  Future<void> switchTo(
    String username, {
    String password = testPassword,
  }) async {
    accounts.signOut();
    await accounts.signIn(username: username, password: password);
  }

  test(
    'UJI-13 hanya satu setup admin berhasil dan kata sandi memakai salt berbeda',
    () async {
      expect(await accounts.needsSetup(), isTrue);
      final otherSession = SqliteAccountRepository(() async => database);
      final results = await Future.wait([
        for (final repository in [accounts, otherSession])
          () async {
            try {
              await repository.setUpAdmin(
                name: testAdmin.name,
                username: testAdmin.username,
                password: testPassword,
              );
              return true;
            } on ErpInputException {
              return false;
            }
          }(),
      ]);
      expect(results, unorderedEquals([true, false]));
      expect(await database.query('users'), hasLength(1));
      expect(await accounts.needsSetup(), isFalse);

      await switchTo(' ADMIN-UJI ');
      expect(accounts.currentAccount!.role, UserRole.admin);
      await accounts.createAccount(
        name: 'Bagian Pengadaan Uji',
        username: procurementUser,
        password: testPassword,
        role: UserRole.procurement,
      );
      await expectLater(
        accounts.createAccount(
          name: 'Duplikat Uji',
          username: ' PENGADAAN-UJI ',
          password: testPassword,
          role: UserRole.warehouse,
        ),
        denied,
      );
      final rows = await database.query('users');
      expect(rows, hasLength(2));
      final digests = rows
          .map((row) => row['password_digest'] as String)
          .toList();
      expect(digests[0], startsWith('pbkdf2-sha256-v1:'));
      expect(digests[0].split(':')[1], isNot(digests[1].split(':')[1]));
      expect(digests.every((digest) => !digest.contains(testPassword)), isTrue);

      accounts.signOut();
      await expectLater(
        accounts.signIn(username: procurementUser, password: 'Sandi-Uji-Salah'),
        denied,
      );
      expect(accounts.currentAccount, isNull);
    },
  );

  test(
    'UJI-13 admin terakhir terlindungi dan perubahan peran mengakhiri sesi sendiri',
    () async {
      await setUpAdmin();
      final id = accounts.currentAccount!.id;
      for (final (role, active) in [
        (UserRole.admin, false),
        (UserRole.warehouse, true),
      ]) {
        await expectLater(
          accounts.updateAccount(
            accountId: id,
            name: 'Admin Uji',
            role: role,
            isActive: active,
          ),
          denied,
        );
      }
      expect((await accounts.listAccounts()).single.role, UserRole.admin);
      expect((await accounts.listAccounts()).single.isActive, isTrue);

      await accounts.createAccount(
        name: 'Admin Cadangan',
        username: 'cadangan-uji',
        password: testPassword,
        role: UserRole.admin,
      );
      await accounts.updateAccount(
        accountId: id,
        name: 'Staf Uji',
        role: UserRole.warehouse,
        isActive: true,
      );
      expect(accounts.currentAccount, isNull);
      await switchTo(testAdmin.username);
      expect(accounts.currentAccount!.role, UserRole.warehouse);
      await expectLater(accounts.listAccounts(), denied);
    },
  );

  test(
    'UJI-13 izin diperiksa di repository sebelum perubahan stok dan master',
    () async {
      await expectLater(inventory.listStock(), denied);
      await setUpAdmin();
      await inventory.addProduct(
        sku: 'KOPI-01',
        name: 'Kopi Bubuk',
        sellingPrice: 12000,
      );
      final productId = (await inventory.listStock()).single.product.id;
      await master.saveMasterData(
        MasterDataKind.supplier,
        name: 'Pemasok Uji',
        code: 'SUP-01',
      );
      await accounts.createAccount(
        name: 'Pengadaan Uji',
        username: procurementUser,
        password: testPassword,
        role: UserRole.procurement,
      );
      await accounts.createAccount(
        name: 'Gudang Uji',
        username: warehouseUser,
        password: testPassword,
        role: UserRole.warehouse,
      );
      final sale = [SaleItemInput(productId: productId, quantity: 1)];

      await switchTo(procurementUser);
      final order = await saveTestOrder(
        SqlitePurchaseOrderRepository(
          () async => database,
          accounts.requirePermission,
        ),
        supplierId: (await master.listMasterData(
          MasterDataKind.supplier,
        )).single.id,
        items: [PurchaseItemInput(productId, 10, 8000)],
      );
      final receipts = SqliteGoodsReceiptRepository(
        () async => database,
        accounts.requirePermission,
      );
      Future<int> receive() => receipts.receive(
        orderId: order.id,
        warehouseId: defaultWarehouseId,
        date: DateTime.now(),
        quantities: orderedQuantities(order),
      );
      expect(
        (await master.listMasterData(MasterDataKind.supplier)).single.code,
        'SUP-01',
      );
      await expectLater(
        master.saveMasterData(
          MasterDataKind.supplier,
          name: 'Pemasok Lain',
          code: 'SUP-02',
        ),
        denied,
      );
      await expectLater(
        inventory.addProduct(
          sku: 'BARU-01',
          name: 'Data lain',
          sellingPrice: 5000,
        ),
        denied,
      );
      await expectLater(
        inventory.updateProduct(
          productId: productId,
          name: 'Nama lain',
          sellingPrice: 5000,
        ),
        denied,
      );
      await expectLater(receive(), denied);
      await expectLater(inventory.saveSale(sale), denied);
      await expectLater(inventory.listSalesForDay(DateTime.now()), denied);
      expect((await inventory.listStock()).single.available, 0);

      await switchTo(warehouseUser);
      await receive();
      await expectLater(inventory.saveSale(sale), denied);
      await expectLater(master.listMasterData(MasterDataKind.supplier), denied);
      await expectLater(
        accounts.createAccount(
          name: 'Akun Uji',
          username: 'akun-uji',
          password: testPassword,
          role: UserRole.admin,
        ),
        denied,
      );
      expect((await inventory.listStock()).single.available, 10);

      accounts.signOut();
      await expectLater(receive(), denied);
      await switchTo(testAdmin.username);
      await inventory.saveSale(sale);
      expect((await inventory.listStock()).single.available, 9);
      expect(await database.query('sales'), hasLength(1));
    },
  );

  test(
    'UJI-13 reset, perubahan peran, dan penonaktifan akun tersimpan',
    () async {
      const newPassword = 'Sandi-Uji-Pengganti';
      await setUpAdmin();
      await accounts.createAccount(
        name: 'Pengadaan Uji',
        username: procurementUser,
        password: testPassword,
        role: UserRole.procurement,
      );
      final operator = (await accounts.listAccounts()).singleWhere(
        (account) => account.username == procurementUser,
      );
      await accounts.updateAccount(
        accountId: operator.id,
        name: 'Gudang Uji',
        role: UserRole.warehouse,
        isActive: true,
        newPassword: newPassword,
      );
      await expectLater(switchTo(procurementUser), denied);
      await switchTo(procurementUser, password: newPassword);
      expect(accounts.currentAccount!.role, UserRole.warehouse);

      await switchTo(testAdmin.username);
      await accounts.updateAccount(
        accountId: operator.id,
        name: 'Gudang Uji',
        role: UserRole.warehouse,
        isActive: false,
      );
      await expectLater(
        switchTo(procurementUser, password: newPassword),
        denied,
      );
      expect(accounts.currentAccount, isNull);
      await switchTo(testAdmin.username);
      await accounts.updateAccount(
        accountId: operator.id,
        name: 'Gudang Uji',
        role: UserRole.warehouse,
        isActive: true,
      );
      await switchTo(procurementUser, password: newPassword);
      expect(accounts.currentAccount!.isActive, isTrue);
    },
  );
}
