import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mini_erp_toko/main.dart';
import 'package:mini_erp_toko/src/account_database.dart';
import 'package:mini_erp_toko/src/erp_database.dart';
import 'package:mini_erp_toko/src/goods_receipt_database.dart';
import 'package:mini_erp_toko/src/master_data.dart';
import 'package:mini_erp_toko/src/master_data_database.dart';
import 'package:mini_erp_toko/src/purchase_order.dart';
import 'package:mini_erp_toko/src/purchase_order_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/account_fixture.dart';
import '../test/support/legacy_erp_database.dart';
import '../test/support/receipt_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'UJI-13 pergantian peran dan login setelah upgrade dari SQLite 3',
    (tester) async {
      final file = path.join(
        await getDatabasesPath(),
        'accounts_test_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      addTearDown(() => deleteDatabase(file));
      final legacy = await openLegacyErpDatabase(file, version: 3);
      try {
        final now = DateTime.now().millisecondsSinceEpoch;
        await legacy.insert('products', {
          'id': 17,
          'sku': 'KOPI-01',
          'name': 'Kopi Bubuk',
          'selling_price': 15000,
          'category_id': 1,
        });
        await legacy.insert('stock_receipts', {
          'product_id': 17,
          'quantity': 10,
          'received_at': now,
        });
        await legacy.insert('sales', {'id': 21, 'sold_at': now});
        await legacy.insert('sale_items', {
          'sale_id': 21,
          'product_id': 17,
          'quantity': 3,
          'unit_price': 12000,
        });
        await legacy.insert('suppliers', {
          'code': 'SUP-01',
          'name': 'Pemasok Uji',
        });
      } finally {
        await legacy.close();
      }

      final database = await openErpDatabase(databasePath: file);
      addTearDown(database.close);
      expect(await database.getVersion(), 6);
      expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      final accounts = SqliteAccountRepository(() async => database);
      final inventory = SqliteInventoryRepository(
        () async => database,
        accounts.requirePermission,
      );
      final master = SqliteMasterDataRepository(
        () async => database,
        accounts.requirePermission,
      );
      final orders = SqlitePurchaseOrderRepository(
        () async => database,
        accounts.requirePermission,
      );
      await tester.pumpWidget(
        MiniErpApp(
          repository: inventory,
          salesRepository: inventory,
          masterDataRepository: master,
          accountRepository: accounts,
          purchaseOrderRepository: orders,
          goodsReceiptRepository: SqliteGoodsReceiptRepository(
            () async => database,
            accounts.requirePermission,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> waitFor(Finder finder) async {
        final elapsed = Stopwatch()..start();
        while (finder.evaluate().isEmpty &&
            elapsed.elapsed < const Duration(seconds: 35)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsOneWidget);
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> enter(String field, String value) async {
        final input = find.byKey(ValueKey(field));
        await tester.ensureVisible(input);
        await tester.enterText(input, value);
      }

      Future<void> signIn(String username, String password) async {
        await enter('sign-in-username', username);
        await enter('sign-in-password', password);
        await tap(find.text('Masuk'));
      }

      Future<void> signOut() async {
        await tap(find.byTooltip('Menu akun'));
        await tap(find.text('Keluar'));
        await waitFor(find.text('Masuk ke Lite ERP'));
      }

      await waitFor(find.text('Buat akun Admin'));
      await enter('setup-name', testAdmin.name);
      await enter('sign-in-username', testAdmin.username);
      await enter('sign-in-password', testPassword);
      await tap(find.text('Buat Admin'));
      await waitFor(find.text('Tambah produk'));
      expect(find.text('KOPI-01 · Rp15.000'), findsOneWidget);

      await tap(find.byTooltip('Menu akun'));
      await tap(find.text('Akun pengguna'));
      await waitFor(find.text(testAdmin.name));

      Future<void> addAccount(
        String name,
        String username, {
        bool warehouse = false,
      }) async {
        await tap(find.text('Tambah akun'));
        await enter('account-name', name);
        await enter('account-username', username);
        if (warehouse) {
          await tap(find.byKey(const ValueKey('account-role')));
          await tap(find.text('Gudang').last);
        }
        await enter('account-password', testPassword);
        await tap(find.text('Simpan'));
        await waitFor(find.widgetWithText(ListTile, name));
      }

      await addAccount('Petugas Pengadaan Uji', 'pengadaan-uji');
      await addAccount('Petugas Gudang Uji', 'gudang-uji', warehouse: true);
      await tap(find.byType(BackButton));
      await signOut();

      await signIn('pengadaan-uji', 'Sandi-Uji-Salah');
      await waitFor(
        find.text('Nama pengguna atau kata sandi salah, atau akun nonaktif.'),
      );
      await signIn(' PENGADAAN-UJI ', testPassword);
      await waitFor(find.text('Pemasok'));
      expect(find.text('Tambah produk'), findsNothing);
      expect(find.byTooltip('Ubah Kopi Bubuk'), findsNothing);
      expect(find.text('Penjualan'), findsNothing);
      await tap(find.text('Pemasok'));
      await waitFor(find.text('Pemasok Uji'));
      expect(find.text('Tambah pemasok'), findsNothing);
      await tap(find.byType(BackButton));
      final supplier = (await master.listMasterData(
        MasterDataKind.supplier,
      )).single;
      final order = await saveTestOrder(
        orders,
        supplierId: supplier.id,
        items: const [PurchaseItemInput(17, 2, 8000)],
      );
      await signOut();

      await signIn('gudang-uji', testPassword);
      await waitFor(find.text('7 unit'));
      expect(find.text('7 unit'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tap(find.byTooltip('Purchase Order'));
      await tap(find.text(order.number));
      await tap(find.text('Terima barang'));
      await enter('gr-quantity-KOPI-01', '2');
      await tap(find.text('Simpan penerimaan'));
      await waitFor(find.text('GR-000001 tersimpan. PO selesai.'));
      await tap(find.byType(BackButton));
      await waitFor(find.text('9 unit'));
      await signOut();

      await signIn(testAdmin.username, testPassword);
      await waitFor(find.text('Tambah produk'));
      await tap(find.text('Riwayat'));
      await waitFor(find.text('Penjualan #21'));
      await tap(find.text('Penjualan #21'));
      expect(find.textContaining('Rp12.000 per unit'), findsOneWidget);
      expect(find.textContaining('Gudang Utama ·'), findsOneWidget);

      const resetPassword = 'Sandi-Admin-Uji-Baru';
      await tap(find.byTooltip('Menu akun'));
      await tap(find.text('Akun pengguna'));
      await waitFor(find.byTooltip('Ubah akun admin-uji'));
      await tap(find.byTooltip('Ubah akun admin-uji'));
      await tap(find.byKey(const ValueKey('account-active')));
      await tap(find.text('Simpan'));
      await waitFor(find.text('Harus ada setidaknya satu Admin aktif.'));
      await tap(find.byKey(const ValueKey('account-active')));
      await enter('account-password', resetPassword);
      await tap(find.text('Simpan'));
      await waitFor(find.text('Masuk ke Lite ERP'));
      await signIn(testAdmin.username, resetPassword);
      await waitFor(find.text('Tambah produk'));
      expect((await accounts.listAccounts()), hasLength(3));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
