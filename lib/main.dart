import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'screens/home_shell.dart';
import 'screens/login_page.dart';
import 'services/session.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );
  final session = SessionController();
  await session.restore();
  runApp(DpplHrmsApp(session: session));
}

class DpplHrmsApp extends StatelessWidget {
  const DpplHrmsApp({super.key, required this.session});
  final SessionController session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DPPL HRMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedBuilder(
        animation: session,
        builder: (context, _) {
          if (session.user == null) return LoginPage(session: session);
          return HomeShell(session: session);
        },
      ),
    );
  }
}
