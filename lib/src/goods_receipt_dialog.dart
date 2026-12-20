import 'package:material_ui/material_ui.dart';

import 'inventory_forms.dart';
import 'master_data.dart';
import 'purchase_order.dart';

class GoodsReceiptDialog extends StatefulWidget {
  const GoodsReceiptDialog({
    super.key,
    required this.order,
    required this.warehouses,
    required this.onSave,
  });

  final PurchaseOrder order;
  final List<MasterDataRecord> warehouses;
  final Future<void> Function(int, DateTime, Map<int, int>) onSave;

  @override
  State<GoodsReceiptDialog> createState() => _GoodsReceiptDialogState();
}

class _GoodsReceiptDialogState extends State<GoodsReceiptDialog> {
  late final _activeWarehouses = widget.warehouses
      .where((warehouse) => warehouse.isActive)
      .toList();
  late int? _warehouseId = _activeWarehouses.length == 1
      ? _activeWarehouses.single.id
      : null;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  late final _physical = {
    for (final line in widget.order.lines) line.id: TextEditingController(),
  };

  @override
  void dispose() {
    for (final controller in _physical.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1970),
      lastDate: DateUtils.dateOnly(DateTime.now()),
      helpText: 'Pilih tanggal penerimaan',
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return SaveDialog(
      title: 'Terima ${widget.order.number}',
      submitLabel: 'Simpan penerimaan',
      onSave: () => widget.onSave(_warehouseId!, _date, {
        for (final entry in _physical.entries)
          entry.key: int.parse(entry.value.text.trim(), radix: 10),
      }),
      fields: [
        DropdownButtonFormField<int>(
          key: const ValueKey('gr-warehouse'),
          initialValue: _warehouseId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Gudang penerima',
            helperText: _activeWarehouses.isEmpty
                ? 'Minta Admin mengaktifkan gudang penerima.'
                : null,
          ),
          items: [
            for (final warehouse in _activeWarehouses)
              DropdownMenuItem(
                value: warehouse.id,
                child: Text(warehouse.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => setState(() => _warehouseId = id),
          validator: (id) => id == null ? 'Pilih gudang penerima.' : null,
        ),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.event_outlined),
          label: Text(
            'Tanggal terima · ${localizations.formatCompactDate(_date)}',
          ),
        ),
        for (final line in widget.order.lines)
          TextFormField(
            key: ValueKey('gr-quantity-${line.product.sku}'),
            controller: _physical[line.id],
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Jumlah fisik · ${line.product.name}',
              helperText:
                  '${line.product.sku} · Pesanan ${line.input.quantity} ${line.product.unit}',
            ),
            validator: (value) =>
                int.tryParse(value?.trim() ?? '', radix: 10) ==
                    line.input.quantity
                ? null
                : 'Masukkan tepat ${line.input.quantity} ${line.product.unit}.',
          ),
      ],
    );
  }
}
