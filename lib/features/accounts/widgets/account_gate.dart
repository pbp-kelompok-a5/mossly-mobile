import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../../../shell/home_shell.dart';
import '../models/account_user.dart';
import '../pages/onboarding_page.dart';
import '../services/auth_service.dart';
import 'auth_error.dart';
import 'auth_layout.dart';
import 'auth_logout_button.dart';
import 'auth_theme.dart';

/// Status onboarding berasal dari server, bukan flag perangkat.
class AccountGate extends StatefulWidget {
  const AccountGate({super.key, required this.token});
  final String token;

  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  Future<AccountUser>? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _profile ??= _load();
  }

  Future<AccountUser> _load() async {
    final session = context.read<Session>();
    try {
      return await AuthService(context.read<ApiClient>()).getProfile();
    } on ApiException catch (error) {
      if (error.statusCode == 401 && session.token == widget.token) {
        await session.signOut();
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AccountUser>(
    future: _profile,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        final user = snapshot.data!;
        if (user.isOnboarded) return HomeShell(user: user);
        return OnboardingPage(
          user: user,
          onCompleted: (user) {
            if (mounted) {
              setState(() {
                _profile = Future.value(user);
              });
            }
          },
        );
      }
      return MosslyAuthTheme(
        child: Scaffold(
          body: SafeArea(
            child: AuthLayout(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AuthError(
                          message: authErrorMessage(
                            snapshot.error!,
                            action: AuthAction.profile,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _profile = _load();
                            });
                          },
                          child: const Text('Coba lagi'),
                        ),
                        const AuthLogoutButton(),
                      ],
                    )
                  : const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Memuat akunmu...'),
                      ],
                    ),
            ),
          ),
        ),
      );
    },
  );
}
