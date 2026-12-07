import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Produk dan barang masuk tersimpan di SQLite Android', (
    tester,
  ) async {
    final file = path.join(
      await getDatabasesPath(),
      'inventory_test_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    final database = await openErpDatabase(databasePath: file);
    addTearDown(() async {
      if (database.isOpen) await database.close();
      await deleteDatabase(file);
    });

    await tester.pumpWidget(
      MiniErpApp(repository: SqliteInventoryRepository(() async => database)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah produk'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('product-sku')),
      'kopi-01',
    );
    await tester.enterText(
      find.byKey(const ValueKey('product-name')),
      'Kopi Bubuk',
    );
    await tester.enterText(
      find.byKey(const ValueKey('product-price')),
      '12000',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('KOPI-01 · Rp12.000'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Stok'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('0 unit'), findsOneWidget);

    await tester.tap(find.text('Barang masuk'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('receipt-quantity')),
      '10',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('10 unit'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await database.close();
    final reopened = await openErpDatabase(databasePath: file);
    try {
      final repository = SqliteInventoryRepository(() async => reopened);
      final balance = (await repository.listStock()).single;
      expect(balance.product.sku, 'KOPI-01');
      expect(balance.available, 10);
    } finally {
      await reopened.close();
    }
  });
}
