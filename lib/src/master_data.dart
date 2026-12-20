const defaultProductCategoryId = 1;
const defaultProductCategoryName = 'Umum';
const defaultProductUnit = 'Pcs';
const defaultWarehouseId = 1;
const defaultWarehouseName = 'Gudang Utama';

enum MasterDataKind {
  category('Kategori'),
  supplier('Pemasok'),
  warehouse('Gudang');

  const MasterDataKind(this.label);

  final String label;

  bool get hasCode => this != category;
}

class MasterDataRecord {
  const MasterDataRecord({
    required this.id,
    required this.name,
    this.code,
    this.phone,
    this.address,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String? code;
  final String? phone;
  final String? address;
  final bool isActive;
}

abstract interface class MasterDataRepository {
  Future<List<MasterDataRecord>> listMasterData(MasterDataKind kind);

  Future<void> saveMasterData(
    MasterDataKind kind, {
    int? recordId,
    required String name,
    String? code,
    String? phone,
    String? address,
    bool isActive = true,
  });
}
