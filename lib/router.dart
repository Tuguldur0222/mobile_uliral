import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'models/account.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/my_cargos_screen.dart';

GoRouter createRouter(AuthProvider auth, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: auth,
    redirect: (context, state) {
      final path = state.uri.path;
      if (auth.restoring) return path == '/' ? null : '/';
      final account = auth.account;
      if (account == null) {
        return path == '/login' || path == '/register' ? null : '/login';
      }
      final home = account.role == AccountRole.admin ? '/admin' : '/home';
      return path == home ? null : home;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const _RestoreScreen()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const AuthScreen(register: false),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const AuthScreen(register: true),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) {
          final account = auth.account;
          if (account == null) return const _RestoreScreen();
          return MyCargosScreen(key: ValueKey(account.id), account: account);
        },
      ),
      GoRoute(
        path: '/admin',
        builder: (_, _) => const _HomeScreen(title: 'Админ'),
      ),
    ],
  );
}

class _RestoreScreen extends StatelessWidget {
  const _RestoreScreen();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Миний Карго')),
      body: Center(
        child: auth.error == null
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(auth.error!),
                  TextButton(
                    onPressed: auth.restore,
                    child: const Text('Дахин оролдох'),
                  ),
                  TextButton(
                    onPressed: auth.signOut,
                    child: const Text('Гарах'),
                  ),
                ],
              ),
      ),
    );
  }
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: auth.busy ? null : auth.signOut,
            child: const Text('Гарах'),
          ),
        ],
      ),
      body: Center(
        child: Text(auth.error ?? 'Сайн байна уу, ${auth.account?.name ?? ''}'),
      ),
    );
  }
}
