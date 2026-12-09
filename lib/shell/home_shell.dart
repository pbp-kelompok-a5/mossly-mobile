import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/session.dart';
import '../core/theme.dart';
import '../features/accounts/pages/profile_page.dart';
import '../features/accounts/models/account_user.dart';
import '../features/carbon/pages/carbon_page.dart';
import '../features/community/pages/community_page.dart';
import '../features/dashboard/pages/dashboard_page.dart';
import '../features/habits/pages/habits_page.dart';

/// kerangka utama, lima tab di bawah, satu untuk setiap modul.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});
  final AccountUser user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  int _dashboardVersion = 0;
  int _profileVersion = 0;
  late AccountUser _user;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  void _profileChanged(AccountUser user) {
    unawaited(context.read<Session>().refreshCommunityCache());
    setState(() {
      _user = user;
      _profileVersion++;
    });
  }

  List<Widget> get _pages => [
    DashboardPage(key: ValueKey(_dashboardVersion)),
    CarbonPage(key: ValueKey(_profileVersion)),
    const HabitsPage(),
    CommunityPage(key: ValueKey(_profileVersion)),
    ProfilePage(initialUser: _user, onProfileChanged: _profileChanged),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack menjaga isi setiap tab saat berpindah tab
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: MosslyColors.neutral0,
        indicatorColor: MosslyColors.moss100,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 10,
            color: states.contains(WidgetState.selected)
                ? MosslyColors.moss500
                : MosslyColors.neutral600,
          ),
        ),
        selectedIndex: _index,
        onDestinationSelected: (int index) {
          setState(() {
            if (index == 0 && _index != 0) _dashboardVersion++;
            _index = index;
          });
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Carbon',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco),
            label: 'Habit & Goal',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: 'Komunitas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
