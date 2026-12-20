import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'inventory.dart';
import 'inventory_pages.dart';
import 'purchase_order.dart';

Future<Uint8List> buildPurchaseOrderPdf(PurchaseOrder order) async {
  if (order.status == PurchaseStatus.draft || order.approvedAt == null) {
    throw const ErpInputException('Setujui PO sebelum membuka PDF.');
  }
  final regularData = await rootBundle.load('assets/fonts/roboto-regular.ttf');
  final boldData = await rootBundle.load('assets/fonts/roboto-bold.ttf');
  final base = pw.Font.ttf(regularData);
  final bold = pw.Font.ttf(boldData);
  final date = DateFormat('dd/MM/yyyy');
  final pdf = pw.Document(
    title: 'Purchase Order ${order.number}',
    creator: 'Mini ERP Toko',
    theme: pw.ThemeData.withFont(base: base, bold: bold),
  );

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      maxPages: order.lines.length + 2,
      build: (_) => [
        pw.Text(
          'Purchase Order',
          style: pw.TextStyle(
            fontSize: 26,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromInt(0xff226147),
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          '${order.number}  |  Tanggal pesanan ${date.format(order.date)}',
        ),
        pw.Text('Tanggal persetujuan ${date.format(order.approvedAt!)}'),
        pw.SizedBox(height: 16),
        pw.Text('Pemasok', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text('${order.supplier.code}  ${order.supplier.name}'),
        if (order.supplier.address case final address? when address.isNotEmpty)
          pw.Text(address),
        if (order.supplier.phone case final phone? when phone.isNotEmpty)
          pw.Text(phone),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headers: const ['SKU', 'Barang', 'Jumlah', 'Harga beli', 'Subtotal'],
          data: [
            for (final line in order.lines)
              [
                line.product.sku,
                line.product.name,
                '${line.input.quantity} ${line.product.unit}',
                rupiah(line.input.unitPrice),
                rupiahTotal(line.input.subtotal),
              ],
          ],
          columnWidths: const {
            0: pw.FlexColumnWidth(1.2),
            1: pw.FlexColumnWidth(2.2),
            2: pw.FlexColumnWidth(1),
            3: pw.FlexColumnWidth(1.35),
            4: pw.FlexColumnWidth(1.35),
          },
          headerAlignment: pw.Alignment.centerLeft,
          headerDecoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xffe3efe9),
          ),
          headerStyle: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
          ),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: const {
            3: pw.Alignment.topRight,
            4: pw.Alignment.topRight,
          },
          border: pw.TableBorder(
            horizontalInside: pw.BorderSide(
              color: PdfColor.fromInt(0xffd8e3dd),
            ),
            bottom: pw.BorderSide(color: PdfColor.fromInt(0xffd8e3dd)),
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Total  ${rupiahTotal(order.total)}',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ),
      ],
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          '${order.number}  |  ${context.pageNumber}/${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ),
    ),
  );
  return pdf.save();
}

class PurchaseOrderPdfPage extends StatefulWidget {
  const PurchaseOrderPdfPage({super.key, required this.order});

  final PurchaseOrder order;

  @override
  State<PurchaseOrderPdfPage> createState() => _PurchaseOrderPdfPageState();
}

class _PurchaseOrderPdfPageState extends State<PurchaseOrderPdfPage> {
  late final _preview = _loadPreview();
  bool _printing = false;

  Future<({Uint8List pdf, List<Uint8List> pages})> _loadPreview() async {
    final pdf = await buildPurchaseOrderPdf(widget.order);
    final pages = await Printing.raster(
      pdf,
      dpi: 96,
    ).asyncMap((page) => page.toPng()).toList();
    return (pdf: pdf, pages: pages);
  }

  Future<void> _print(Uint8List pdf) async {
    setState(() => _printing = true);
    try {
      await Printing.layoutPdf(
        name: widget.order.number,
        format: PdfPageFormat.a4,
        dynamicLayout: false,
        onLayout: (_) async => pdf,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Menu cetak PDF gagal dibuka.')),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final number = widget.order.number;
    return FutureBuilder(
      future: _preview,
      builder: (context, snapshot) => Scaffold(
        appBar: AppBar(
          title: Text('PDF $number'),
          actions: [
            if (snapshot.data case final preview?)
              IconButton(
                tooltip: 'Cetak atau simpan PDF',
                icon: const Icon(Icons.print_outlined),
                onPressed: _printing ? null : () => _print(preview.pdf),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: switch (snapshot.data) {
            final preview? => ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: preview.pages.length,
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Image.memory(
                  preview.pages[index],
                  semanticLabel: 'Halaman ${index + 1} $number',
                ),
              ),
            ),
            _ when snapshot.hasError => const Center(
              child: Text('PDF PO gagal dibuka.'),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}
