import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/account_fixture.dart';

void main() {
  late Database database;
  late SqliteInventoryRepository repository;
  late SqliteMasterDataRepository master;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openErpDatabase(databasePath: inMemoryDatabasePath);
    repository = SqliteInventoryRepository(
      () async => database,
      permitTestAccount,
    );
    master = SqliteMasterDataRepository(
      () async => database,
      permitTestAccount,
    );
  });

  tearDown(() => database.close());

  Future<void> addCoffee({String sku = 'KOPI-01'}) {
    return repository.addProduct(
      sku: sku,
      name: 'Kopi Bubuk',
      sellingPrice: 12000,
    );
  }

  test('UJI-01 menolak SKU yang sama setelah normalisasi', () async {
    await addCoffee();
    await expectLater(
      addCoffee(sku: ' kopi-01 '),
      throwsA(isA<ErpInputException>()),
    );
    final stock = await repository.listStock();
    expect(stock.single.product.sku, 'KOPI-01');
  });

  test('FR-01 mengubah nama dan harga dengan identitas tetap', () async {
    await addCoffee();
    final product = (await repository.listStock()).single.product;
    await repository.updateProduct(
      productId: product.id,
      name: ' Kopi Robusta ',
      sellingPrice: 15000,
    );
    final updated = (await repository.listStock()).single.product;
    expect(updated.id, product.id);
    expect(updated.sku, product.sku);
    expect(updated.name, 'Kopi Robusta');
    expect(updated.sellingPrice, 15000);
  });

  test('UJI-04 stok awal nol dan penerimaan menambah stok produk', () async {
    await addCoffee();
    final initial = (await repository.listStock()).single;
    expect(initial.available, 0);

    await repository.receiveStock(productId: initial.product.id, quantity: 10);
    final updated = (await repository.listStock()).single;
    expect(updated.received, 10);
    expect(updated.available, 10);
  });

  test('FR-02 menolak jumlah nol dan tetap mempertahankan stok', () async {
    await addCoffee();
    final product = (await repository.listStock()).single.product;
    await expectLater(
      repository.receiveStock(productId: product.id, quantity: 0),
      throwsA(isA<ErpInputException>()),
    );
    expect((await repository.listStock()).single.available, 0);
  });

  test('UJI-12 menormalkan kunci dan menyimpan perubahan master', () async {
    await master.saveMasterData(MasterDataKind.category, name: ' Minuman ');
    await expectLater(
      master.saveMasterData(MasterDataKind.category, name: 'minuman'),
      throwsA(isA<ErpInputException>()),
    );

    await master.saveMasterData(
      MasterDataKind.supplier,
      name: 'Sumber Pangan',
      code: ' sup-01 ',
      phone: '0800000000',
      address: 'Jalan Contoh',
    );
    final supplier = (await master.listMasterData(
      MasterDataKind.supplier,
    )).single;
    expect(supplier.code, 'SUP-01');
    expect(supplier.phone, '0800000000');
    expect(supplier.address, 'Jalan Contoh');
    await expectLater(
      master.saveMasterData(
        MasterDataKind.supplier,
        name: 'Lain',
        code: 'SUP-01',
      ),
      throwsA(isA<ErpInputException>()),
    );
    await master.saveMasterData(
      MasterDataKind.supplier,
      recordId: supplier.id,
      name: 'Sumber Kopi',
      code: 'SUP-01',
      isActive: false,
    );
    final updated = (await master.listMasterData(
      MasterDataKind.supplier,
    )).single;
    expect(updated.name, 'Sumber Kopi');
    expect(updated.isActive, isFalse);

    await master.saveMasterData(
      MasterDataKind.warehouse,
      name: 'Gudang Cadangan',
      code: ' gdg-02 ',
      address: 'Blok B',
    );
    await expectLater(
      master.saveMasterData(
        MasterDataKind.warehouse,
        name: 'Duplikat',
        code: 'GDG-02',
      ),
      throwsA(isA<ErpInputException>()),
    );
    final warehouses = await master.listMasterData(MasterDataKind.warehouse);
    expect(warehouses.map((entry) => entry.code), ['GDG-02', 'GDG-UTAMA']);
    expect(warehouses.first.address, 'Blok B');
  });

  test(
    'FR-01 menyimpan atribut produk dan memvalidasi pilihan kategori',
    () async {
      await master.saveMasterData(MasterDataKind.category, name: 'Minuman');
      final categories = await master.listMasterData(MasterDataKind.category);
      final category = categories.singleWhere(
        (entry) => entry.name == 'Minuman',
      );
      await repository.addProduct(
        sku: 'KOPI-01',
        name: 'Kopi Bubuk',
        sellingPrice: 12000,
        categoryId: category.id,
        unit: ' Box ',
        minimumStock: 8,
      );
      final product = (await repository.listStock()).single.product;
      expect(product.categoryId, category.id);
      expect(product.categoryName, 'Minuman');
      expect(product.unit, 'Box');
      expect(product.minimumStock, 8);

      await master.saveMasterData(
        MasterDataKind.category,
        recordId: category.id,
        name: 'Kopi',
        isActive: false,
      );
      await expectLater(
        repository.addProduct(
          sku: 'KOPI-02',
          name: 'Kopi Arabika',
          sellingPrice: 13000,
          categoryId: category.id,
        ),
        throwsA(isA<ErpInputException>()),
      );
      await expectLater(
        repository.updateProduct(
          productId: product.id,
          name: product.name,
          sellingPrice: 13000,
          minimumStock: -1,
        ),
        throwsA(isA<ErpInputException>()),
      );
      await repository.updateProduct(
        productId: product.id,
        name: product.name,
        sellingPrice: 13000,
        categoryId: category.id,
      );
      final updated = (await repository.listStock()).single.product;
      expect(updated.categoryName, 'Kopi');
      expect(updated.unit, 'Box');
      expect(updated.minimumStock, 8);
      expect(updated.sellingPrice, 13000);
    },
  );

  test(
    'UJI-12 produk nonaktif menolak transaksi dan riwayat tetap terbaca',
    () async {
      await addCoffee();
      final product = (await repository.listStock()).single.product;
      await repository.receiveStock(productId: product.id, quantity: 10);
      final items = [SaleItemInput(productId: product.id, quantity: 3)];
      final sale = await repository.saveSale(items);
      await repository.updateProduct(
        productId: product.id,
        name: product.name,
        sellingPrice: 15000,
        isActive: false,
      );

      await expectLater(
        repository.receiveStock(productId: product.id, quantity: 2),
        throwsA(isA<ErpInputException>()),
      );
      await expectLater(
        repository.saveSale(items),
        throwsA(isA<ErpInputException>()),
      );
      expect((await repository.listStock()).single.available, 7);
      final history = (await repository.listSalesForDay(sale.soldAt)).single;
      expect(history.id, sale.id);
      expect(history.items.single.unitPrice, 12000);
      expect(history.items.single.product.isActive, isFalse);

      await repository.updateProduct(
        productId: product.id,
        name: product.name,
        sellingPrice: 15000,
        isActive: true,
      );
      await repository.saveSale(items);
      expect((await repository.listStock()).single.available, 4);
    },
  );
}
