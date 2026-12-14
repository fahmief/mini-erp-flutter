import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'account_view_model.dart';
import 'accounts.dart';
import 'sign_in_page.dart';

class SessionHome extends StatefulWidget {
  const SessionHome({
    super.key,
    required this.repository,
    required this.signedIn,
  });

  final AccountRepository repository;
  final Widget Function(AccountViewModel, LocalAccount) signedIn;

  @override
  State<SessionHome> createState() => _SessionHomeState();
}

class _SessionHomeState extends State<SessionHome> {
  late final AccountViewModel _model;
  late bool _signedIn;

  @override
  void initState() {
    super.initState();
    _model = AccountViewModel(widget.repository);
    _signedIn = _model.account != null;
    _model.addListener(_handleSessionChange);
    unawaited(_model.checkSetup());
  }

  void _handleSessionChange() {
    final signedIn = _model.account != null;
    if (_signedIn && !signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _model.account != null) return;
        ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
        Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
    _signedIn = signedIn;
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        if (_model.account case final account?) {
          return widget.signedIn(_model, account);
        }
        if (_model.loadError case final error?) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error),
                  TextButton(
                    onPressed: _model.checkSetup,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        if (_model.needsSetup case final needsSetup?) {
          return SignInPage(
            key: ValueKey(needsSetup),
            model: _model,
            setUpAdmin: needsSetup,
          );
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}
