import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database database;
  late SqliteInventoryRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openErpDatabase(databasePath: inMemoryDatabasePath);
    repository = SqliteInventoryRepository(() async => database);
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
}
