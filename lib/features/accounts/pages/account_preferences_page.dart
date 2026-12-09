import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../models/account_user.dart';
import '../models/transport_mode.dart';
import '../services/auth_service.dart';
import '../widgets/auth_error.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_logout_button.dart';
import '../widgets/auth_theme.dart';

class AccountPreferencesPage extends StatefulWidget {
  const AccountPreferencesPage({
    super.key,
    required this.user,
    required this.onCompleted,
    this.editingProfile = false,
  });
  final bool editingProfile;
  final AccountUser user;
  final ValueChanged<AccountUser> onCompleted;

  @override
  State<AccountPreferencesPage> createState() => _AccountPreferencesPageState();
}

class _AccountPreferencesPageState extends State<AccountPreferencesPage> {
  static const _avatars = {'sprout': 'Tunas', 'leaf': 'Daun', 'tree': 'Pohon'};
  static const _areas = {
    'transportasi': 'Transportasi',
    'sampah': 'Sampah',
    'plastik': 'Plastik',
    'energi': 'Energi',
    'makanan': 'Makanan',
  };
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayName;
  late String _avatar;
  late int? _modeId;
  late Set<String> _focusAreas;
  late bool _shareAchievements;
  List<TransportMode>? _modes;
  bool _loadingModes = true;
  bool _saving = false;
  String? _modesError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _displayName = TextEditingController(text: widget.user.displayName);
    _avatar = _avatars.containsKey(widget.user.avatar)
        ? widget.user.avatar
        : 'sprout';
    _modeId = widget.user.primaryMode?.id;
    _focusAreas = widget.user.focusAreas.where(_areas.containsKey).toSet();
    _shareAchievements = widget.user.shareAchievements;
    _loadModes();
  }

  @override
  void dispose() {
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _expireSession(
    Object error,
    Session session,
    String? token,
  ) async {
    if (error is ApiException &&
        error.statusCode == 401 &&
        session.token == token) {
      final navigator = Navigator.of(context);
      await session.signOut();
      if (mounted && widget.editingProfile) {
        navigator.popUntil((route) => route.isFirst);
      }
    }
  }

  Future<void> _loadModes() async {
    final session = context.read<Session>();
    final token = session.token;
    setState(() {
      _loadingModes = true;
      _modesError = null;
    });
    try {
      final modes = await AuthService(context.read<ApiClient>())
          .getTransportModes();
      if (mounted && session.token == token) {
        setState(() {
          _modes = modes;
          if (!modes.any((mode) => mode.id == _modeId)) _modeId = null;
        });
      }
    } catch (error) {
      await _expireSession(error, session, token);
      if (mounted) {
        setState(
          () => _modesError = authErrorMessage(
            error,
            action: AuthAction.transportModes,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingModes = false);
    }
  }

  Future<void> _submit() async {
    if (_saving ||
        _loadingModes ||
        _modes == null ||
        !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    final session = context.read<Session>();
    final token = session.token;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final service = AuthService(context.read<ApiClient>());
      final user = widget.editingProfile
          ? await service.updateProfile(
              displayName: _displayName.text,
              avatar: _avatar,
              primaryModeId: _modeId,
              focusAreas: _areas.keys.where(_focusAreas.contains).toList(),
              shareAchievements: _shareAchievements,
            )
          : await service.completeOnboarding(
              avatar: _avatar,
              primaryModeId: _modeId,
              focusAreas: _areas.keys.where(_focusAreas.contains).toList(),
              shareAchievements: _shareAchievements,
            );
      if (mounted && session.token == token) widget.onCompleted(user);
    } catch (error) {
      await _expireSession(error, session, token);
      if (mounted) {
        setState(
          () => _error = authErrorMessage(
            error,
            action: widget.editingProfile
                ? AuthAction.updateProfile
                : AuthAction.onboarding,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope(canPop: !_saving, child: _buildPreferences(context));

  Widget _buildPreferences(BuildContext context) => MosslyAuthTheme(
    child: Builder(
      builder: (context) {
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.editingProfile ? 'Edit profil' : 'Kenalan dulu'),
          ),
          body: SafeArea(
            child: AuthLayout(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.editingProfile
                          ? 'Atur profilmu'
                          : 'Langkah awalmu',
                      style: text.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Atur avatar dan preferensi yang akan digunakan modul lain.',
                    ),
                    const SizedBox(height: 24),
                    if (widget.editingProfile) ...[
                      TextFormField(
                        controller: _displayName,
                        enabled: !_saving,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Nama tampilan',
                        ),
                        textInputAction: TextInputAction.done,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nama tampilan wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text('Avatar', style: text.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _avatars.entries
                          .map(
                            (entry) => ChoiceChip(
                              label: Text(entry.value),
                              selected: _avatar == entry.key,
                              onSelected: _saving
                                  ? null
                                  : (_) => setState(() => _avatar = entry.key),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    if (_loadingModes) ...[
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 8),
                      const Text('Memuat pilihan transportasi...'),
                    ] else if (_modesError != null) ...[
                      AuthError(message: _modesError!),
                      TextButton(
                        onPressed: _loadModes,
                        child: const Text('Muat ulang transportasi'),
                      ),
                    ] else ...[
                      DropdownButtonFormField<int>(
                        initialValue: _modeId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Moda transportasi utama',
                        ),
                        items: [
                          const DropdownMenuItem<int>(
                            value: null,
                            child: Text('Belum memilih'),
                          ),
                          ..._modes!.map(
                            (mode) => DropdownMenuItem(
                              value: mode.id,
                              child: Text(mode.name),
                            ),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _modeId = value),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Opsional. Jadi pilihan awal di tracker, bukan catatan perjalanan.',
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('Area fokus', style: text.titleMedium),
                    const SizedBox(height: 8),
                    const Text('Boleh pilih lebih dari satu atau kosong.'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _areas.entries
                          .map(
                            (entry) => FilterChip(
                              label: Text(entry.value),
                              selected: _focusAreas.contains(entry.key),
                              onSelected: _saving
                                  ? null
                                  : (selected) => setState(() {
                                      selected
                                          ? _focusAreas.add(entry.key)
                                          : _focusAreas.remove(entry.key);
                                    }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: Colors.transparent,
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Bagikan achievement ke komunitas'),
                        subtitle: const Text(
                          'Jika dimatikan, achievement tetap didapat tanpa post otomatis.',
                        ),
                        value: _shareAchievements,
                        onChanged: _saving
                            ? null
                            : (value) =>
                                  setState(() => _shareAchievements = value),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      AuthError(message: _error!),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving || _loadingModes || _modes == null
                          ? null
                          : _submit,
                      child: Text(
                        _saving
                            ? 'Menyimpan...'
                            : widget.editingProfile
                            ? 'Simpan profil'
                            : 'Selesai, mulai perjalanan',
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!widget.editingProfile)
                      AuthLogoutButton(enabled: !_saving),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
