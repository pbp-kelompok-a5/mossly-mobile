import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../services/auth_service.dart';
import 'auth_error.dart';

/// Tetap bisa keluar jika profil atau pilihan onboarding gagal dimuat.
class AuthLogoutButton extends StatefulWidget {
  const AuthLogoutButton({super.key, this.enabled = true});
  final bool enabled;

  @override
  State<AuthLogoutButton> createState() => _AuthLogoutButtonState();
}

class _AuthLogoutButtonState extends State<AuthLogoutButton> {
  bool _loading = false;
  String? _error;

  Future<void> _logout() async {
    final session = context.read<Session>();
    final token = session.token;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService(context.read<ApiClient>()).logout();
      if (session.token == token) await session.signOut();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(error, action: AuthAction.logout),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_error != null) AuthError(message: _error!),
      TextButton.icon(
        onPressed: _loading || !widget.enabled ? null : _logout,
        icon: const Icon(Icons.logout),
        label: Text(_loading ? 'Sedang keluar...' : 'Keluar dari akun'),
      ),
    ],
  );
}
