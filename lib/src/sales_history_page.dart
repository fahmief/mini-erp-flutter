import 'package:material_ui/material_ui.dart';

import 'inventory_pages.dart';
import 'sales_history_view_model.dart';

class SalesHistoryPage extends StatelessWidget {
  const SalesHistoryPage({super.key, required this.model});

  final SalesHistoryViewModel model;

  static final _firstDate = DateTime(1970);

  Future<void> _pickDate(BuildContext context, DateTime today) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: model.day,
      firstDate: _firstDate,
      lastDate: model.day.isAfter(today) ? model.day : today,
      helpText: 'Pilih tanggal penjualan',
    );
    if (selected != null) await model.selectDay(selected);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final day = model.day;
        final today = DateUtils.dateOnly(DateTime.now());
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Hari sebelumnya',
                    onPressed: day.isAfter(_firstDate)
                        ? () =>
                              model.selectDay(DateUtils.addDaysToDate(day, -1))
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('history-date'),
                      onPressed: () => _pickDate(context, today),
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        localizations.formatFullDate(day),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hari berikutnya',
                    onPressed: day.isBefore(today)
                        ? () => model.selectDay(DateUtils.addDaysToDate(day, 1))
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            if (model.loading) const LinearProgressIndicator(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: model.refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (model.loadError case final error?)
                      ListTile(
                        title: Text(error),
                        trailing: TextButton(
                          onPressed: model.refresh,
                          child: const Text('Coba lagi'),
                        ),
                      )
                    else if (!model.loading && model.sales.isEmpty)
                      const InventoryEmptyState(
                        message: 'Belum ada penjualan pada tanggal ini.',
                      ),
                    for (final sale in model.sales)
                      Card(
                        child: ExpansionTile(
                          key: PageStorageKey('history-sale-${sale.id}'),
                          title: Text('Penjualan #${sale.id}'),
                          subtitle: Text(
                            localizations.formatTimeOfDay(
                              TimeOfDay.fromDateTime(sale.soldAt),
                              alwaysUse24HourFormat: true,
                            ),
                          ),
                          children: [
                            for (final item in sale.items)
                              ListTile(
                                title: Text(item.product.name),
                                subtitle: Text(
                                  '${item.product.sku} · ${item.quantity} unit'
                                  '\n${rupiah(item.unitPrice)} per unit',
                                ),
                                isThreeLine: true,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
