import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../services/auth_service.dart';
import '../models/account_user.dart';
import '../widgets/auth_error.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_theme.dart';
import 'account_preferences_page.dart';
import 'delete_account_page.dart';

/// Profil akun aktif dan logout.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.initialUser, this.onProfileChanged});
  final AccountUser? initialUser;
  final ValueChanged<AccountUser>? onProfileChanged;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<AccountUser>? _profile;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _profile ??= widget.initialUser == null
        ? _fetchProfile()
        : Future.value(widget.initialUser);
  }

  Future<AccountUser> _fetchProfile() async {
    final session = context.read<Session>();
    final token = session.token;
    try {
      final user = await AuthService(context.read<ApiClient>()).getProfile();
      if (mounted && session.token == token) {
        widget.onProfileChanged?.call(user);
      }
      return user;
    } on ApiException catch (error) {
      // Jangan menghapus sesi yang lebih baru karena respons request lama.
      if (error.statusCode == 401 && session.token == token) {
        await session.signOut();
      }
      rethrow;
    }
  }

  void _reloadProfile() {
    setState(() {
      _profile = _fetchProfile();
    });
  }

  String? _error;

  Future<void> _editProfile(AccountUser user) async {
    final session = context.read<Session>();
    final token = session.token;
    final saved = await Navigator.of(context).push<AccountUser>(
      MaterialPageRoute(
        builder: (context) => AccountPreferencesPage(
          user: user,
          editingProfile: true,
          onCompleted: (updated) => Navigator.of(context).pop(updated),
        ),
      ),
    );
    if (mounted && saved != null && session.token == token) {
      setState(() {
        _profile = Future.value(saved);
      });
      widget.onProfileChanged?.call(saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
    }
  }

  Future<void> _logout() async {
    if (_loading) {
      return;
    }
    final service = AuthService(context.read<ApiClient>());
    final session = context.read<Session>();
    final token = session.token;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await service.logout();
      if (session.token == token) await session.signOut();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = authErrorMessage(error, action: AuthAction.logout);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MosslyAuthTheme(child: Builder(builder: _buildPage));
  }

  Widget _buildPage(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _reloadProfile,
            tooltip: 'Muat ulang profil',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: AuthLayout(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Kamu sudah masuk', style: text.headlineSmall),
              const SizedBox(height: MosslySpace.s4),
              FutureBuilder<AccountUser>(
                future: _profile,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(MosslySpace.s4),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthError(
                          message: authErrorMessage(
                            snapshot.error!,
                            action: AuthAction.profile,
                          ),
                        ),
                        TextButton(
                          onPressed: _loading ? null : _reloadProfile,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    );
                  }
                  final user = snapshot.data;
                  if (user == null) {
                    return const Text('Data akun belum tersedia.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        label:
                            'Avatar ${switch (user.avatar) {
                              'leaf' => 'Daun',
                              'tree' => 'Pohon',
                              _ => 'Tunas',
                            }}',
                        child: CircleAvatar(
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          radius: 28,
                          child: Icon(switch (user.avatar) {
                            'leaf' => Icons.eco_outlined,
                            'tree' => Icons.park_outlined,
                            _ => Icons.spa_outlined,
                          }, size: 32),
                        ),
                      ),
                      const SizedBox(height: MosslySpace.s4),
                      Text(user.displayName, style: text.titleLarge),
                      const SizedBox(height: MosslySpace.s2),
                      Text('@${user.username}'),
                      const SizedBox(height: MosslySpace.s2),
                      Text(
                        user.email.isEmpty ? 'Email belum diisi.' : user.email,
                      ),
                      if (user.age != null) ...[
                        const SizedBox(height: MosslySpace.s2),
                        Text('Umur: ${user.age} tahun'),
                      ],
                      const SizedBox(height: MosslySpace.s4),
                      Text(
                        'Moda transportasi utama: ${user.primaryMode?.name ?? 'Belum memilih'}',
                      ),
                      const SizedBox(height: MosslySpace.s2),
                      Text(
                        'Area fokus: ${user.focusAreas.isEmpty ? 'Belum memilih' : user.focusAreas.map((area) => area[0].toUpperCase() + area.substring(1)).join(', ')}',
                      ),
                      const SizedBox(height: MosslySpace.s2),
                      Text(
                        'Bagikan achievement ke komunitas: ${user.shareAchievements ? 'Aktif' : 'Nonaktif'}',
                      ),
                      const SizedBox(height: MosslySpace.s6),
                      FilledButton.icon(
                        onPressed: _loading ? null : () => _editProfile(user),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit profil'),
                      ),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) => DeleteAccountPage(
                                    username: user.username,
                                  ),
                                ),
                              ),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        child: const Text('Hapus akun'),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: MosslySpace.s4),
              Text(
                'Keluar dari akun setelah selesai menggunakan Mossly.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              if (_error != null) ...[
                const SizedBox(height: MosslySpace.s4),
                AuthError(message: _error!),
              ],
              const SizedBox(height: MosslySpace.s6),
              FilledButton.icon(
                onPressed: _loading ? null : _logout,
                icon: _loading
                    ? SizedBox(
                        width: MosslySpace.s4,
                        height: MosslySpace.s4,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : const Icon(Icons.logout, size: 20),
                label: Text(_loading ? 'Sedang keluar...' : 'Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
