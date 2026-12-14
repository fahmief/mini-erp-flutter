import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'inventory_forms.dart';
import 'inventory_pages.dart';
import 'master_data.dart';
import 'master_data_view_model.dart';

class MasterDataPage extends StatelessWidget {
  const MasterDataPage({
    super.key,
    required this.repository,
    required this.canEdit,
  });

  final MasterDataRepository repository;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    if (!canEdit) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pemasok')),
        body: _MasterDataTab(
          kind: MasterDataKind.supplier,
          repository: repository,
          canEdit: false,
        ),
      );
    }
    return DefaultTabController(
      length: MasterDataKind.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Master data'),
          bottom: TabBar(
            tabs: [
              for (final kind in MasterDataKind.values) Tab(text: kind.label),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final kind in MasterDataKind.values)
              _MasterDataTab(kind: kind, repository: repository, canEdit: true),
          ],
        ),
      ),
    );
  }
}

class _MasterDataTab extends StatefulWidget {
  const _MasterDataTab({
    required this.kind,
    required this.repository,
    required this.canEdit,
  });

  final MasterDataKind kind;
  final MasterDataRepository repository;
  final bool canEdit;

  @override
  State<_MasterDataTab> createState() => _MasterDataTabState();
}

class _MasterDataTabState extends State<_MasterDataTab> {
  late final MasterDataViewModel _model;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _model = MasterDataViewModel(widget.repository, widget.kind);
    unawaited(_model.refresh());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _openEditor({MasterDataRecord? record}) async {
    FocusScope.of(context).unfocus();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _MasterDataDialog(kind: widget.kind, model: _model, record: record),
    );
    if (mounted && saved == true && _model.loadError == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${widget.kind.label} tersimpan.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final label = kind.label.toLowerCase();
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        final results = _model.records.where(
          (record) =>
              record.name.toLowerCase().contains(_query) ||
              (record.code?.toLowerCase().contains(_query) ?? false),
        );
        return SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: RefreshIndicator(
                onRefresh: _model.refresh,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    TextField(
                      key: ValueKey('${kind.name}-search'),
                      decoration: InputDecoration(
                        labelText: kind.hasCode
                            ? 'Cari nama atau kode $label'
                            : 'Cari kategori',
                        prefixIcon: const Icon(Icons.search),
                      ),
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                    ),
                    if (widget.canEdit) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _openEditor,
                          icon: const Icon(Icons.add),
                          label: Text('Tambah $label'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (_model.loading && _model.records.isEmpty)
                      const Center(child: CircularProgressIndicator())
                    else if (_model.loadError case final error?)
                      MaterialBanner(
                        content: Text(error),
                        actions: [
                          TextButton(
                            onPressed: _model.refresh,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      )
                    else if (results.isEmpty)
                      InventoryEmptyState(
                        message: _model.records.isEmpty
                            ? 'Belum ada $label.'
                            : '${kind.label} yang cocok tidak ditemukan.',
                      ),
                    for (final record in results)
                      _MasterDataTile(
                        record: record,
                        onEdit: widget.canEdit
                            ? () => _openEditor(record: record)
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MasterDataTile extends StatelessWidget {
  const _MasterDataTile({required this.record, required this.onEdit});

  final MasterDataRecord record;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final details = [
      ?record.code,
      if (record.phone case final phone? when phone.isNotEmpty) phone,
      if (record.address case final address? when address.isNotEmpty) address,
      if (!record.isActive) 'Nonaktif',
    ];
    return Card(
      child: ListTile(
        title: Text(record.name),
        subtitle: details.isEmpty ? null : Text(details.join(' · ')),
        trailing: onEdit == null
            ? null
            : IconButton(
                tooltip: 'Ubah ${record.name}',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
        onTap: onEdit,
      ),
    );
  }
}

class _MasterDataDialog extends StatefulWidget {
  const _MasterDataDialog({
    required this.kind,
    required this.model,
    required this.record,
  });

  final MasterDataKind kind;
  final MasterDataViewModel model;
  final MasterDataRecord? record;

  @override
  State<_MasterDataDialog> createState() => _MasterDataDialogState();
}

class _MasterDataDialogState extends State<_MasterDataDialog> {
  late final _name = TextEditingController(text: widget.record?.name);
  late final _code = widget.kind.hasCode
      ? TextEditingController(text: widget.record?.code)
      : null;
  late final _phone = widget.kind == MasterDataKind.supplier
      ? TextEditingController(text: widget.record?.phone)
      : null;
  late final _address = widget.kind.hasCode
      ? TextEditingController(text: widget.record?.address)
      : null;
  late bool _isActive = widget.record?.isActive ?? true;

  @override
  void dispose() {
    _name.dispose();
    _code?.dispose();
    _phone?.dispose();
    _address?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final label = kind.label.toLowerCase();
    final editing = widget.record != null;
    return SaveDialog(
      title: '${editing ? 'Ubah' : 'Tambah'} $label',
      onSave: () => widget.model.save(
        recordId: widget.record?.id,
        name: _name.text,
        code: _code?.text,
        phone: _phone?.text,
        address: _address?.text,
        isActive: _isActive,
      ),
      fields: [
        if (_code case final code?)
          TextFormField(
            key: ValueKey('${kind.name}-code'),
            controller: code,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: 'Kode $label'),
            validator: (value) =>
                requiredFieldError(value, 'Masukkan kode $label.'),
            textInputAction: TextInputAction.next,
          ),
        TextFormField(
          key: ValueKey('${kind.name}-name'),
          controller: _name,
          decoration: InputDecoration(labelText: 'Nama $label'),
          validator: (value) =>
              requiredFieldError(value, 'Masukkan nama $label.'),
          textInputAction: TextInputAction.next,
        ),
        if (_phone case final phone?)
          TextFormField(
            key: const ValueKey('supplier-phone'),
            controller: phone,
            decoration: const InputDecoration(labelText: 'Telepon'),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
          ),
        if (_address case final address?)
          TextFormField(
            key: ValueKey('${kind.name}-address'),
            controller: address,
            decoration: InputDecoration(
              labelText: kind == MasterDataKind.supplier ? 'Alamat' : 'Lokasi',
            ),
          ),
        if (editing)
          SwitchListTile(
            key: ValueKey('${kind.name}-active'),
            contentPadding: EdgeInsets.zero,
            title: Text('${kind.label} aktif'),
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
          ),
      ],
    );
  }
}
