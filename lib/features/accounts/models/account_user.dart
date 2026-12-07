import 'transport_mode.dart';

/// Data akun sendiri dari GET /api/v1/auth/me/.
class AccountUser {
  const AccountUser({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    required this.isOnboarded,
    this.age,
    this.avatar = 'sprout',
    this.primaryMode,
    this.focusAreas = const [],
    this.shareAchievements = true,
  });

  final int id;
  final String username;
  final String email;
  final String displayName;
  final int? age;
  final bool isOnboarded;
  final String avatar;
  final TransportMode? primaryMode;
  final List<String> focusAreas;
  final bool shareAchievements;

  factory AccountUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final username = json['username'];
    final email = json['email'];
    final displayName = json['display_name'];
    final age = json['umur'];
    if (id is! int ||
        username is! String ||
        username.isEmpty ||
        email is! String ||
        (age != null && age is! int) ||
        json['is_onboarded'] is! bool ||
        (json['avatar'] != null && json['avatar'] is! String) ||
        (json['primary_mode'] != null &&
            json['primary_mode'] is! Map<String, dynamic>) ||
        (json['focus_areas'] != null &&
            (json['focus_areas'] is! List ||
                (json['focus_areas'] as List).any(
                  (area) => area is! String,
                ))) ||
        (json['share_achievements'] != null &&
            json['share_achievements'] is! bool)) {
      throw const FormatException('Data akun tidak valid.');
    }
    return AccountUser(
      id: id,
      username: username,
      email: email,
      displayName: displayName is String && displayName.trim().isNotEmpty
          ? displayName
          : username,
      age: age as int?,
      isOnboarded: json['is_onboarded'] as bool,
      avatar: json['avatar'] as String? ?? 'sprout',
      primaryMode: json['primary_mode'] == null
          ? null
          : TransportMode.fromJson(
              json['primary_mode'] as Map<String, dynamic>,
            ),
      focusAreas: List<String>.unmodifiable(json['focus_areas'] as List? ?? []),
      shareAchievements: json['share_achievements'] as bool? ?? true,
    );
  }
}
