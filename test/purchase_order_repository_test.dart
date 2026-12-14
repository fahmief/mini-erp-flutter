import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/accounts.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/account_fixture.dart';

void main() {
  late Database database;
  late SqliteMasterDataRepository master;
  late SqliteInventoryRepository inventory;
  late SqlitePurchaseOrderRepository purchases;
  late UserRole role;
  late int supplierId;
  late int coffeeId;
  late int sugarId;
  late List<PurchaseItemInput> items;
  final orderDate = DateTime(2026, 12, 14);
  final rejected = throwsA(isA<ErpInputException>());

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openErpDatabase(databasePath: inMemoryDatabasePath);
    inventory = SqliteInventoryRepository(
      () async => database,
      permitTestAccount,
    );
    master = SqliteMasterDataRepository(
      () async => database,
      permitTestAccount,
    );
    await database.insert('users', {
      'id': 1,
      'username': 'pengadaan-uji',
      'name': 'Pengadaan Uji',
      'role': UserRole.procurement.name,
      'password_digest': 'fixture',
    });
    role = UserRole.procurement;
    purchases = SqlitePurchaseOrderRepository(() async => database, (
      _,
      permission,
    ) async {
      if (!role.allows(permission)) {
        throw const ErpInputException('Akses ditolak.');
      }
      return LocalAccount(
        id: 1,
        username: 'pengadaan-uji',
        name: 'Pengadaan Uji',
        role: role,
        isActive: true,
      );
    });
    await master.saveMasterData(
      MasterDataKind.supplier,
      name: 'Pemasok Uji',
      code: 'SUP-01',
    );
    await inventory.addProduct(
      sku: 'KOPI-01',
      name: 'Kopi Bubuk',
      sellingPrice: 12000,
    );
    await inventory.addProduct(
      sku: 'GULA-01',
      name: 'Gula',
      sellingPrice: 5000,
    );
    final choices = await purchases.draftOptions();
    supplierId = choices.suppliers.single.id;
    coffeeId = choices.products
        .singleWhere((product) => product.sku == 'KOPI-01')
        .id;
    sugarId = choices.products
        .singleWhere((product) => product.sku == 'GULA-01')
        .id;
    items = [
      PurchaseItemInput(coffeeId, 10, 8000),
      PurchaseItemInput(sugarId, 5, 4000),
    ];
  });

  tearDown(() => database.close());

  Future<int> save({PurchaseOrder? original, List<PurchaseItemInput>? lines}) =>
      purchases.saveDraft(
        original: original,
        supplierId: supplierId,
        date: orderDate,
        items: lines ?? items,
      );

  test('UJI-14 nomor unik dan perubahan draf mempertahankan ID', () async {
    final id = await save();
    final first = (await purchases.listOrders()).single;
    expect(first.total, BigInt.from(100000));
    expect(first.lines, hasLength(2));
    expect(first.date, orderDate);
    expect(first.createdBy, 1);
    expect(first.status, PurchaseStatus.draft);

    expect(
      await save(
        original: first,
        lines: [PurchaseItemInput(coffeeId, 11, 8000), items.last],
      ),
      id,
    );
    final changed = (await purchases.listOrders()).single;
    expect(changed.total, BigInt.from(108000));
    expect(changed.number, first.number);
    expect(changed.revision, first.revision + 1);
    expect(await save(), isNot(id));
    expect(
      (await purchases.listOrders()).map((order) => order.number).toSet(),
      hasLength(2),
    );
    expect(
      (await inventory.listStock()).every((item) => item.available == 0),
      isTrue,
    );
  });

  test(
    'UJI-14 draf invalid ditolak dan opsi menampilkan master aktif',
    () async {
      for (final invalid in [
        <PurchaseItemInput>[],
        [items.first, items.first],
        [PurchaseItemInput(coffeeId, 0, 8000)],
        [PurchaseItemInput(coffeeId, 1, -8000)],
      ]) {
        await expectLater(save(lines: invalid), rejected);
      }
      await inventory.updateProduct(
        productId: coffeeId,
        name: 'Kopi Bubuk',
        sellingPrice: 12000,
        isActive: false,
      );
      expect(
        (await purchases.draftOptions()).products.map((product) => product.id),
        [sugarId],
      );
      await expectLater(save(), rejected);
      await master.saveMasterData(
        MasterDataKind.supplier,
        recordId: supplierId,
        name: 'Pemasok Uji',
        code: 'SUP-01',
        isActive: false,
      );
      expect((await purchases.draftOptions()).suppliers, isEmpty);
      await expectLater(save(lines: [items.last]), rejected);
      expect(await purchases.listOrders(), isEmpty);
    },
  );

  test(
    'UJI-15 persetujuan mengunci revisi, menyimpan snapshot dan memeriksa izin',
    () async {
      await save();
      final initial = (await purchases.listOrders()).single;
      await save(original: initial);
      await expectLater(purchases.approve(initial), rejected);
      final draft = (await purchases.listOrders()).single;
      role = UserRole.warehouse;
      expect(await purchases.listOrders(), isEmpty);
      await expectLater(purchases.approve(draft), rejected);
      role = UserRole.admin;
      expect(
        (await purchases.listOrders()).single.status,
        PurchaseStatus.draft,
      );
      await expectLater(save(), rejected);
      role = UserRole.procurement;
      await purchases.approve(draft);
      await expectLater(purchases.approve(draft), rejected);
      await expectLater(save(original: draft, lines: [items.first]), rejected);

      await master.saveMasterData(
        MasterDataKind.supplier,
        recordId: supplierId,
        name: 'Nama Baru',
        code: 'SUP-02',
        isActive: false,
      );
      await inventory.updateProduct(
        productId: coffeeId,
        name: 'Produk Baru',
        sellingPrice: 15000,
        unit: 'Box',
        isActive: false,
      );
      role = UserRole.warehouse;
      final locked = (await purchases.listOrders()).single;
      expect(locked.status, PurchaseStatus.approved);
      expect(locked.approvedBy, 1);
      expect(locked.approvedAt, isNotNull);
      expect(locked.supplier.name, 'Pemasok Uji');
      expect(locked.supplier.code, 'SUP-01');
      expect(locked.lines.first.product.name, 'Kopi Bubuk');
      expect(locked.lines.first.product.unit, 'Pcs');
      expect(locked.total, BigInt.from(100000));
    },
  );

  test(
    'UJI-14 kegagalan menyimpan detail membatalkan perubahan seluruh draf',
    () async {
      await save();
      final draft = (await purchases.listOrders()).single;
      await database.execute('''
      CREATE TRIGGER stop_sugar BEFORE INSERT ON purchase_order_items
      WHEN NEW.product_id = $sugarId
      BEGIN SELECT RAISE(ABORT, 'simulasi penyimpanan gagal'); END
    ''');
      await expectLater(
        save(
          original: draft,
          lines: [PurchaseItemInput(coffeeId, 1, 1), items.last],
        ),
        throwsA(isA<DatabaseException>()),
      );
      final retained = (await purchases.listOrders()).single;
      expect(retained.revision, draft.revision);
      expect(retained.total, draft.total);
      expect(
        retained.lines.map((line) => line.id),
        draft.lines.map((line) => line.id),
      );
    },
  );
}
