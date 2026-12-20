import 'master_data.dart';

String purchaseOrderNumber(int id) => 'PO-${id.toString().padLeft(6, '0')}';

enum PurchaseStatus {
  draft('DRAFT', 'Draf'),
  approved('APPROVED', 'Disetujui'),
  completed('COMPLETED', 'Selesai');

  const PurchaseStatus(this.code, this.label);
  final String code;
  final String label;
}

typedef PurchaseProduct = ({int id, String sku, String name, String unit});
typedef PurchaseOptions = ({
  List<MasterDataRecord> suppliers,
  List<PurchaseProduct> products,
});

class PurchaseItemInput {
  const PurchaseItemInput(this.productId, this.quantity, this.unitPrice);
  final int productId;
  final int quantity;
  final int unitPrice;

  BigInt get subtotal => BigInt.from(quantity) * BigInt.from(unitPrice);
}

class PurchaseLine {
  const PurchaseLine(this.id, this.product, this.input);
  final int id;
  final PurchaseProduct product;
  final PurchaseItemInput input;
}

class PurchaseOrder {
  PurchaseOrder({
    required this.id,
    required this.supplier,
    required this.date,
    required this.status,
    required this.revision,
    required this.createdBy,
    required this.approvedBy,
    required this.approvedAt,
    required List<PurchaseLine> lines,
  }) : lines = List.unmodifiable(lines);

  final int id;
  final MasterDataRecord supplier;
  final DateTime date;
  final PurchaseStatus status;
  final int revision;
  final int createdBy;
  final int? approvedBy;
  final DateTime? approvedAt;
  final List<PurchaseLine> lines;

  String get number => purchaseOrderNumber(id);
  BigInt get total =>
      lines.fold(BigInt.zero, (sum, line) => sum + line.input.subtotal);
}

abstract interface class PurchaseOrderRepository {
  Future<List<PurchaseOrder>> listOrders();
  Future<PurchaseOptions> draftOptions();

  Future<int> saveDraft({
    PurchaseOrder? original,
    required int supplierId,
    required DateTime date,
    required List<PurchaseItemInput> items,
  });

  Future<void> approve(PurchaseOrder order);
}
