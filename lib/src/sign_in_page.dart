import 'package:material_ui/material_ui.dart';

import 'account_view_model.dart';
import 'accounts.dart';
import 'inventory.dart';
import 'inventory_forms.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.model, required this.setUpAdmin});

  final AccountViewModel model;
  final bool setUpAdmin;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      if (widget.setUpAdmin) {
        await widget.model.setUpAdmin(
          name: _name.text,
          username: _username.text,
          password: _password.text,
        );
      } else {
        await widget.model.signIn(
          username: _username.text,
          password: _password.text,
        );
      }
    } on ErpInputException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Akun gagal diproses. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingUp = widget.setUpAdmin;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      settingUp ? 'Buat akun Admin' : 'Masuk ke Lite ERP',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      settingUp
                          ? 'Siapkan akun pertama untuk mengelola master data dan akun petugas.'
                          : 'Gunakan akun yang terdaftar di perangkat ini.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    if (settingUp) ...[
                      TextFormField(
                        key: const ValueKey('setup-name'),
                        enabled: !_submitting,
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Nama lengkap',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (value) =>
                            requiredFieldError(value, 'Masukkan nama lengkap.'),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      key: const ValueKey('sign-in-username'),
                      enabled: !_submitting,
                      controller: _username,
                      decoration: const InputDecoration(
                        labelText: 'Nama pengguna',
                      ),
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.next,
                      validator: settingUp
                          ? accountUsernameError
                          : (value) => requiredFieldError(
                              value,
                              'Masukkan nama pengguna.',
                            ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('sign-in-password'),
                      enabled: !_submitting,
                      controller: _password,
                      obscureText: !_showPassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Kata sandi',
                        helperText: settingUp ? '12–128 karakter' : null,
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? 'Sembunyikan kata sandi'
                              : 'Tampilkan kata sandi',
                          onPressed: _submitting
                              ? null
                              : () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: settingUp
                          ? accountPasswordError
                          : (value) => value == null || value.isEmpty
                                ? 'Masukkan kata sandi.'
                                : null,
                    ),
                    if (_error case final error?) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      child: Text(
                        _submitting
                            ? 'Memproses…'
                            : settingUp
                            ? 'Buat Admin'
                            : 'Masuk',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
