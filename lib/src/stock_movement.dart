enum StockMovementDirection {
  inbound('IN', 'Masuk'),
  outbound('OUT', 'Keluar');

  const StockMovementDirection(this.code, this.label);

  final String code;
  final String label;
}

class StockMovement {
  const StockMovement({
    required this.date,
    required this.direction,
    required this.quantity,
    required this.document,
  });

  final DateTime date;
  final StockMovementDirection direction;
  final int quantity;
  final String document;
}
