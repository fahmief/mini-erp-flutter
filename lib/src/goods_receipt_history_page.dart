import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'goods_receipt.dart';
import 'goods_receipt_history_view_model.dart';
import 'inventory_pages.dart';
import 'master_data.dart';

class GoodsReceiptHistoryPage extends StatefulWidget {
  const GoodsReceiptHistoryPage({
    super.key,
    required this.repository,
    required this.warehouses,
  });

  final GoodsReceiptRepository repository;
  final List<MasterDataRecord> warehouses;

  @override
  State<GoodsReceiptHistoryPage> createState() =>
      _GoodsReceiptHistoryPageState();
}

class _GoodsReceiptHistoryPageState extends State<GoodsReceiptHistoryPage> {
  late final GoodsReceiptHistoryViewModel _model;

  @override
  void initState() {
    super.initState();
    _model = GoodsReceiptHistoryViewModel(widget.repository);
    unawaited(_model.load());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1970),
      lastDate: DateUtils.dateOnly(DateTime.now()),
      initialDateRange: DateTimeRange(start: _model.start, end: _model.end),
      helpText: 'Pilih rentang penerimaan',
    );
    if (mounted && selected != null) {
      await _model.setDates(selected.start, selected.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat penerimaan')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _model.load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text(
                    _model.start == _model.end
                        ? localizations.formatCompactDate(_model.start)
                        : '${localizations.formatCompactDate(_model.start)} – '
                              '${localizations.formatCompactDate(_model.end)}',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  key: const ValueKey('gr-history-warehouse'),
                  initialValue: _model.warehouseId,
                  hint: const Text('Semua gudang'),
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Gudang'),
                  items: [
                    const DropdownMenuItem(child: Text('Semua gudang')),
                    for (final warehouse in widget.warehouses)
                      DropdownMenuItem(
                        value: warehouse.id,
                        child: Text(
                          warehouse.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _model.setWarehouse,
                ),
                const SizedBox(height: 12),
                if (_model.loading)
                  const Center(child: CircularProgressIndicator())
                else if (_model.error case final error?)
                  ListTile(
                    title: Text(error),
                    trailing: TextButton(
                      onPressed: _model.load,
                      child: const Text('Coba lagi'),
                    ),
                  )
                else if (_model.receipts.isEmpty)
                  const InventoryEmptyState(
                    message: 'Belum ada penerimaan untuk filter ini.',
                  )
                else
                  for (final receipt in _model.receipts)
                    _ReceiptTile(receipt, localizations),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile(this.receipt, this.localizations);

  final GoodsReceipt receipt;
  final MaterialLocalizations localizations;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      key: PageStorageKey(receipt.number),
      title: Text(receipt.number),
      subtitle: Text(
        '${receipt.orderNumber} · ${receipt.warehouseName}\n'
        '${localizations.formatCompactDate(receipt.date)} · ${receipt.supplierName}',
      ),
      children: [
        for (final item in receipt.items)
          ListTile(
            title: Text(item.name),
            subtitle: Text('${item.sku} · ${item.quantity} ${item.unit}'),
          ),
      ],
    ),
  );
}
