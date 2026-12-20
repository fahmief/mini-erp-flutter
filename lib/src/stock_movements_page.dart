import 'package:material_ui/material_ui.dart';

import 'inventory_pages.dart';
import 'stock_movement.dart';

class StockMovementsPage extends StatefulWidget {
  const StockMovementsPage({
    super.key,
    required this.product,
    required this.warehouse,
    required this.load,
  });

  final String product;
  final String warehouse;
  final Future<List<StockMovement>> Function() load;

  @override
  State<StockMovementsPage> createState() => _StockMovementsPageState();
}

class _StockMovementsPageState extends State<StockMovementsPage> {
  late Future<List<StockMovement>> _movements = widget.load();

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Kartu mutasi')),
      body: SafeArea(
        top: false,
        child: FutureBuilder(
          future: _movements,
          builder: (context, snapshot) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.product,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(widget.warehouse),
              const SizedBox(height: 12),
              if (snapshot.connectionState != ConnectionState.done)
                const Center(child: CircularProgressIndicator())
              else if (snapshot.hasError)
                ListTile(
                  title: const Text('Kartu mutasi gagal dimuat.'),
                  trailing: TextButton(
                    onPressed: () => setState(() => _movements = widget.load()),
                    child: const Text('Coba lagi'),
                  ),
                )
              else if (snapshot.data!.isEmpty)
                const InventoryEmptyState(
                  message: 'Belum ada mutasi di gudang ini.',
                )
              else
                for (final movement in snapshot.data!)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        movement.direction == StockMovementDirection.inbound
                            ? Icons.south_west
                            : Icons.north_east,
                      ),
                      title: Text(
                        '${movement.direction.label} ${movement.quantity}',
                      ),
                      subtitle: Text(
                        '${movement.document} · '
                        '${localizations.formatCompactDate(movement.date)}',
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
