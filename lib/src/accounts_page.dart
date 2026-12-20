import 'package:material_ui/material_ui.dart';

import 'account_view_model.dart';
import 'accounts.dart';
import 'inventory_forms.dart';
import 'inventory_pages.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key, required this.model});

  final AccountViewModel model;

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  late Future<List<LocalAccount>> _accounts = widget.model.listAccounts();

  Future<void> _reload() async {
    final request = widget.model.listAccounts();
    setState(() {
      _accounts = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder menampilkan galat dan menyediakan aksi coba lagi.
    }
  }

  Future<void> _openEditor({LocalAccount? account}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AccountDialog(model: widget.model, account: account),
    );
    if (mounted && saved == true && widget.model.account != null) {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Akun pengguna')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<List<LocalAccount>>(
              future: _accounts,
              builder: (context, snapshot) {
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _openEditor,
                          icon: const Icon(Icons.person_add_outlined),
                          label: const Text('Tambah akun'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (snapshot.hasError)
                        MaterialBanner(
                          content: const Text('Daftar akun gagal dimuat.'),
                          actions: [
                            TextButton(
                              onPressed: _reload,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        )
                      else if (snapshot.data case final accounts?)
                        for (final account in accounts)
                          Card(
                            child: ListTile(
                              title: Text(account.name),
                              subtitle: Text(
                                '${account.username} · ${account.role.label}'
                                '${account.isActive ? '' : ' · Nonaktif'}',
                              ),
                              onTap: () => _openEditor(account: account),
                              trailing: IconButton(
                                tooltip: 'Ubah akun ${account.username}',
                                onPressed: () => _openEditor(account: account),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                            ),
                          )
                      else if (snapshot.connectionState ==
                          ConnectionState.waiting)
                        const Center(child: CircularProgressIndicator())
                      else
                        const InventoryEmptyState(message: 'Belum ada akun.'),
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

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({required this.model, required this.account});

  final AccountViewModel model;
  final LocalAccount? account;

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  late final _name = TextEditingController(text: widget.account?.name);
  late final _username = TextEditingController(text: widget.account?.username);
  final _password = TextEditingController();
  late UserRole _role = widget.account?.role ?? UserRole.procurement;
  late bool _isActive = widget.account?.isActive ?? true;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.account != null;
    return SaveDialog(
      title: editing ? 'Ubah akun' : 'Tambah akun',
      onSave: () => widget.model.saveAccount(
        original: widget.account,
        name: _name.text,
        username: _username.text,
        password: _password.text,
        role: _role,
        isActive: _isActive,
      ),
      fields: [
        TextFormField(
          key: const ValueKey('account-name'),
          controller: _name,
          decoration: const InputDecoration(labelText: 'Nama lengkap'),
          validator: (value) =>
              requiredFieldError(value, 'Masukkan nama lengkap.'),
          textInputAction: TextInputAction.next,
        ),
        TextFormField(
          key: const ValueKey('account-username'),
          controller: _username,
          readOnly: editing,
          decoration: const InputDecoration(labelText: 'Nama pengguna'),
          autocorrect: false,
          enableSuggestions: false,
          validator: accountUsernameError,
          textInputAction: TextInputAction.next,
        ),
        DropdownButtonFormField<UserRole>(
          key: const ValueKey('account-role'),
          initialValue: _role,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Peran'),
          items: [
            for (final role in UserRole.values)
              DropdownMenuItem(value: role, child: Text(role.label)),
          ],
          onChanged: (role) {
            if (role != null) setState(() => _role = role);
          },
        ),
        TextFormField(
          key: const ValueKey('account-password'),
          controller: _password,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: editing ? 'Kata sandi baru (opsional)' : 'Kata sandi',
            helperText: '12–128 karakter',
          ),
          validator: (value) => editing && (value == null || value.isEmpty)
              ? null
              : accountPasswordError(value),
        ),
        if (editing)
          SwitchListTile(
            key: const ValueKey('account-active'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Akun aktif'),
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
          ),
      ],
    );
  }
}
