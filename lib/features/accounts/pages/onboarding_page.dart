import 'package:flutter/material.dart';

import '../models/account_user.dart';
import 'account_preferences_page.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.user,
    required this.onCompleted,
  });
  final AccountUser user;
  final ValueChanged<AccountUser> onCompleted;

  @override
  Widget build(BuildContext context) =>
      AccountPreferencesPage(user: user, onCompleted: onCompleted);
}
