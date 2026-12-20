import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'inventory_forms.dart';
import 'inventory_pages.dart';
import 'purchase_order.dart';
import 'purchase_order_editor.dart';
import 'purchase_orders_view_model.dart';

class PurchaseOrdersPage extends StatefulWidget {
  const PurchaseOrdersPage({
    super.key,
    required this.repository,
    required this.canEdit,
    required this.approvedOnly,
  });

  final PurchaseOrderRepository repository;
  final bool canEdit;
  final bool approvedOnly;

  @override
  State<PurchaseOrdersPage> createState() => _PurchaseOrdersPageState();
}

class _PurchaseOrdersPageState extends State<PurchaseOrdersPage> {
  late final PurchaseOrdersViewModel _model;
  String _query = '';
  PurchaseStatus? _status;

  @override
  void initState() {
    super.initState();
    _model = PurchaseOrdersViewModel(widget.repository);
    unawaited(_model.loadOrders());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => page));
    if (mounted) await _model.loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Order')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListenableBuilder(
              listenable: _model,
              builder: (context, _) {
                final orders = _model.filteredOrders(_query, _status);
                return RefreshIndicator(
                  onRefresh: _model.loadOrders,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Cari nomor atau pemasok',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      if (!widget.approvedOnly) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final status in [
                              null,
                              PurchaseStatus.draft,
                              PurchaseStatus.approved,
                            ])
                              ChoiceChip(
                                label: Text(status?.label ?? 'Semua'),
                                selected: _status == status,
                                onSelected: (_) =>
                                    setState(() => _status = status),
                              ),
                          ],
                        ),
                      ],
                      if (widget.canEdit)
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: () =>
                                _open(PurchaseOrderEditor(model: _model)),
                            icon: const Icon(Icons.add),
                            label: const Text('Buat PO'),
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (_model.loading)
                        const Center(child: CircularProgressIndicator())
                      else if (_model.error case final error?)
                        MaterialBanner(
                          content: Text(error),
                          actions: [
                            TextButton(
                              onPressed: _model.loadOrders,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        )
                      else if (orders.isEmpty)
                        InventoryEmptyState(
                          message: _model.isEmpty
                              ? 'Belum ada pesanan pembelian.'
                              : 'Pesanan yang cocok tidak ditemukan.',
                        )
                      else
                        for (final order in orders)
                          Card(
                            child: ListTile(
                              title: Text(order.number),
                              subtitle: Text(
                                '${order.supplier.name} · ${localizations.formatCompactDate(order.date)}'
                                '\n${order.status.label} · ${rupiahTotal(order.total)}',
                              ),
                              isThreeLine: true,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _open(
                                _PurchaseOrderDetail(
                                  order: order,
                                  model: _model,
                                  canEdit: widget.canEdit,
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PurchaseOrderDetail extends StatelessWidget {
  const _PurchaseOrderDetail({
    required this.order,
    required this.model,
    required this.canEdit,
  });

  final PurchaseOrder order;
  final PurchaseOrdersViewModel model;
  final bool canEdit;

  Future<void> _approve(BuildContext context) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SaveDialog(
        title: 'Setujui ${order.number}?',
        fields: const [
          Text(
            'Persetujuan mengunci pemasok, tanggal, dan semua barang pada pesanan.',
          ),
        ],
        submitLabel: 'Setujui',
        onSave: () => model.approve(order),
      ),
    );
    if (context.mounted && saved == true) Navigator.of(context).pop(true);
  }

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PurchaseOrderEditor(model: model, original: order),
      ),
    );
    if (context.mounted && saved == true) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(order.number)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(order.status.label, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Text(order.supplier.name, style: theme.textTheme.headlineSmall),
                Text(
                  '${order.supplier.code} · ${localizations.formatMediumDate(order.date)}',
                ),
                const SizedBox(height: 16),
                for (final line in order.lines)
                  Card(
                    child: ListTile(
                      title: Text(line.product.name),
                      subtitle: Text(
                        '${line.product.sku} · ${line.input.quantity} ${line.product.unit}'
                        ' × ${rupiah(line.input.unitPrice)}',
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  'Total ${rupiahTotal(order.total)}',
                  style: theme.textTheme.titleLarge,
                ),
                if (order.approvedAt case final time?) ...[
                  const SizedBox(height: 8),
                  Text('Disetujui ${localizations.formatMediumDate(time)}'),
                ],
                if (canEdit && order.status == PurchaseStatus.draft) ...[
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => _edit(context),
                        child: const Text('Ubah draf'),
                      ),
                      FilledButton(
                        onPressed: () => _approve(context),
                        child: const Text('Setujui PO'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
