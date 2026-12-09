import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'features/accounts/pages/login_page.dart';
import 'features/accounts/widgets/account_gate.dart';

class MosslyApp extends StatefulWidget {
  const MosslyApp({super.key, required this.session, this.apiClient});

  final Session session;
  // Klien dapat diganti saat test agar tidak mengirim request ke server asli.
  final ApiClient? apiClient;

  @override
  State<MosslyApp> createState() => _MosslyAppState();
}

class _MosslyAppState extends State<MosslyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sessionChanged);
  }

  @override
  void didUpdateWidget(MosslyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_sessionChanged);
      widget.session.addListener(_sessionChanged);
      _sessionChanged();
    }
  }

  void _sessionChanged() {
    if (widget.session.isLoggedIn) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.session.isLoggedIn) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });
  }

  @override
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<Session>.value(value: widget.session),
        Provider<ApiClient>(
          create: (_) => widget.apiClient ?? ApiClient(widget.session),
        ),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Mossly',
        debugShowCheckedModeBanner: false,
        theme: buildMosslyTheme(),
        home: Consumer<Session>(
          builder: (context, session, child) => session.isLoggedIn
              ? AccountGate(key: ValueKey(session.token), token: session.token!)
              : const LoginPage(),
        ),
      ),
    );
  }
}
