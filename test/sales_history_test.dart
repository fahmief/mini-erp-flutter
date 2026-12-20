import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/sales.dart';
import 'package:mini_erp_toko/src/sales_history_page.dart';
import 'package:mini_erp_toko/src/sales_history_view_model.dart';

void main() {
  testWidgets('riwayat membuka detail harga lama dan berpindah tanggal', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = DateUtils.addDaysToDate(today, -1);
    final model = SalesHistoryViewModel(
      _HistoryStub((day) async {
        if (day == today) return [_sale(12, today)];
        if (day == yesterday) return [_sale(9, yesterday)];
        return const [];
      }),
    );
    addTearDown(model.dispose);
    await model.refresh();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(body: SalesHistoryPage(model: model)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Penjualan #12'), findsOneWidget);
    await tester.tap(find.text('Penjualan #12'));
    await tester.pumpAndSettle();
    expect(find.textContaining('KOPI-01 · 3 unit'), findsOneWidget);
    expect(find.textContaining('Rp12.000 per unit'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('history-date')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih tanggal penjualan'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Penjualan #9'), findsOneWidget);
    expect(find.text('Penjualan #12'), findsNothing);

    await tester.tap(find.byTooltip('Hari sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada penjualan pada tanggal ini.'), findsOneWidget);

    await tester.tap(find.byTooltip('Hari berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Penjualan #9'), findsOneWidget);
  });

  test(
    'respons lama tidak menggantikan hasil tanggal yang baru dipilih',
    () async {
      final today = DateUtils.dateOnly(DateTime.now());
      final yesterday = DateUtils.addDaysToDate(today, -1);
      final oldRequest = Completer<List<Sale>>();
      final newRequest = Completer<List<Sale>>();
      final model = SalesHistoryViewModel(
        _HistoryStub((day) {
          return day == today ? oldRequest.future : newRequest.future;
        }),
      );
      addTearDown(model.dispose);

      final oldLoad = model.refresh();
      final newLoad = model.selectDay(yesterday);
      newRequest.complete([_sale(9, yesterday)]);
      await newLoad;
      oldRequest.complete([_sale(12, today)]);
      await oldLoad;

      expect(model.day, yesterday);
      expect(model.sales.single.id, 9);
      expect(model.loading, isFalse);
    },
  );
}

Sale _sale(int id, DateTime day) {
  return Sale(
    id: id,
    soldAt: day,
    items: const [
      SaleItem(
        product: Product(
          id: 1,
          sku: 'KOPI-01',
          name: 'Kopi Bubuk',
          sellingPrice: 15000,
        ),
        quantity: 3,
        unitPrice: 12000,
      ),
    ],
  );
}

class _HistoryStub implements SalesRepository {
  _HistoryStub(this._load);

  final Future<List<Sale>> Function(DateTime day) _load;

  @override
  Future<List<Sale>> listSalesForDay(DateTime day) => _load(day);

  @override
  Future<Sale> saveSale(
    List<SaleItemInput> items, {
    int warehouseId = defaultWarehouseId,
  }) => throw UnimplementedError();
}
