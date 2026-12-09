import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../services/auth_service.dart';
import '../widgets/auth_error.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_theme.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key, required this.username});
  final String username;

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _confirmed = false;
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    if (!_confirmed) {
      setState(() => _error = 'Centang persetujuan penghapusan akun.');
      return;
    }
    FocusScope.of(context).unfocus();
    final session = context.read<Session>();
    final token = session.token;
    final navigator = Navigator.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService(context.read<ApiClient>())
          .deleteAccount(password: _password.text, confirmed: _confirmed);
      if (session.token == token) {
        await session.signOut();
        if (mounted) navigator.popUntil((route) => route.isFirst);
      }
    } catch (error) {
      if (error is ApiException &&
          error.statusCode == 401 &&
          session.token == token) {
        await session.signOut();
        if (mounted) navigator.popUntil((route) => route.isFirst);
      } else if (mounted) {
        setState(
          () => _error = authErrorMessage(
            error,
            action: AuthAction.deleteAccount,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => MosslyAuthTheme(
    child: Builder(
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return PopScope(
          canPop: !_loading,
          child: Scaffold(
            appBar: AppBar(title: const Text('Hapus akun')),
            body: SafeArea(
              child: AuthLayout(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Hapus akun permanen?',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Akun @${widget.username}, profil, riwayat perjalanan, habit, goal, target emisi, dan achievement milikmu akan dihapus. Tindakan ini tidak bisa dibatalkan.',
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Thread milikmu beserta balasan dan like di dalamnya juga ikut terhapus. Balasan dan like milikmu pada thread lain akan dihapus. Thread pengguna lain tetap ada.',
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _password,
                        enabled: !_loading,
                        obscureText: _obscure,
                        keyboardType: TextInputType.visiblePassword,
                        autofillHints: const [AutofillHints.password],
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'Kata sandi saat ini',
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            onPressed: _loading
                                ? null
                                : () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Kata sandi wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Material(
                        color: Colors.transparent,
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Saya memahami bahwa akun dan data terkait akan dihapus permanen.',
                          ),
                          value: _confirmed,
                          onChanged: _loading
                              ? null
                              : (value) =>
                                    setState(() => _confirmed = value ?? false),
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        AuthError(message: _error!),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        ),
                        onPressed: _loading ? null : _delete,
                        child: Text(
                          _loading
                              ? 'Menghapus akun...'
                              : 'Hapus akun saya permanen',
                        ),
                      ),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Batal, kembali ke profil'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
