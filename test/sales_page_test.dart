import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:mini_erp_toko/src/sales_page.dart';

void main() {
  testWidgets('keranjang menggabungkan produk dan mencegah simpan ganda', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 740);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final pendingSale = Completer<Sale>();
    final submissions = <List<SaleItemInput>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SalesPage(
            stock: const [
              StockBalance(
                product: Product(
                  id: 1,
                  sku: 'KOPI-01',
                  name: 'Kopi Bubuk',
                  sellingPrice: 12000,
                ),
                received: 10,
              ),
              StockBalance(
                product: Product(
                  id: 2,
                  sku: 'GULA-01',
                  name: 'Gula',
                  sellingPrice: 5000,
                ),
                received: 8,
              ),
            ],
            saving: false,
            onSave: (items) {
              submissions.add(items);
              return pendingSale.future;
            },
          ),
        ),
      ),
    );

    Future<void> addItem(String product, String quantity) async {
      await tester.tap(find.text('Tambah ke keranjang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sale-product')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(product).last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sale-quantity')),
        quantity,
      );
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
    }

    await addItem('Kopi Bubuk (KOPI-01)', '1');
    await addItem('Kopi Bubuk (KOPI-01)', '2');
    await addItem('Gula (GULA-01)', '2');
    expect(find.text('Kopi Bubuk'), findsOneWidget);
    expect(find.textContaining('3 × Rp12.000'), findsOneWidget);
    expect(find.text('Rp46.000'), findsOneWidget);

    final checkout = find.text('Simpan penjualan');
    await tester.tap(checkout);
    await tester.tap(checkout);
    await tester.pump();
    expect(submissions, hasLength(1));
    expect(submissions.single.map((item) => item.quantity), [3, 2]);
    expect(find.text('Menyimpan…'), findsOneWidget);

    pendingSale.completeError(
      const ErpInputException('Stok Gula kurang. Tersedia 1 unit.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Stok Gula kurang. Tersedia 1 unit.'), findsOneWidget);
    expect(find.text('Rp46.000'), findsOneWidget);
    expect(checkout, findsOneWidget);
  });
}
