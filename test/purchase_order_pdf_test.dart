import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_erp_toko/src/inventory.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  PurchaseOrder order(PurchaseStatus status, {int lines = 2}) => PurchaseOrder(
    id: 1,
    supplier: const MasterDataRecord(
      id: 1,
      code: 'SUP-01',
      name: 'Pemasok Uji',
      phone: '0800000000',
      address: 'Jalan Contoh',
    ),
    date: DateTime(2026, 12, 20),
    status: status,
    revision: 1,
    createdBy: 1,
    approvedBy: status == PurchaseStatus.draft ? null : 1,
    approvedAt: status == PurchaseStatus.draft ? null : DateTime(2026, 12, 20),
    lines: [
      for (var i = 1; i <= lines; i++)
        PurchaseLine(i, (
          id: i,
          sku: 'SKU-$i',
          name: 'Produk Uji $i',
          unit: 'Pcs',
        ), PurchaseItemInput(i, 10, 8000)),
    ],
  );

  test('UJI-20 PDF dapat dibuka dari PO disetujui atau selesai', () async {
    for (final status in [PurchaseStatus.approved, PurchaseStatus.completed]) {
      final pdf = await buildPurchaseOrderPdf(order(status, lines: 80));
      expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
      expect(pdf.length, greaterThan(1000));
    }
  });

  test('PDF menolak draf yang pesanan dan harganya belum dikunci', () async {
    await expectLater(
      buildPurchaseOrderPdf(order(PurchaseStatus.draft)),
      throwsA(isA<ErpInputException>()),
    );
  });
}
