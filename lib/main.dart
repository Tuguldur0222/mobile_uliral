import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/auth_repository.dart';
import 'data/cargo_repository.dart';
import 'data/local_database.dart';
import 'providers/auth_provider.dart';
import 'router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  if ([apiKey, appId, projectId, senderId].any((value) => value.isEmpty)) {
    runApp(
      const _SetupScreen('Firebase-ийн тохиргоог README заавраар оруулна уу.'),
    );
    return;
  }
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: senderId,
        projectId: projectId,
      ),
    );
  } catch (_) {
    runApp(const _SetupScreen('Firebase-ийн тохиргоог уншиж чадсангүй.'));
    return;
  }
  final database = LocalDatabase();
  runApp(
    CargoApp(
      repository: FirebaseAuthRepository(
        FirebaseAuth.instance,
        FirebaseFirestore.instance,
        database,
      ),
      cargos: FirebaseCargoRepository(FirebaseFirestore.instance, database),
    ),
  );
}

class CargoApp extends StatefulWidget {
  const CargoApp({
    super.key,
    required this.repository,
    required this.cargos,
    this.initialLocation = '/',
  });

  final AuthRepository repository;
  final CargoRepository cargos;
  final String initialLocation;

  @override
  State<CargoApp> createState() => _CargoAppState();
}

class _CargoAppState extends State<CargoApp> {
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _auth = AuthProvider(widget.repository);
    _router = createRouter(_auth, initialLocation: widget.initialLocation);
    unawaited(_auth.restore());
  }

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        Provider<CargoRepository>.value(value: widget.cargos),
      ],
      child: MaterialApp.router(
        title: 'Миний Карго',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.blue),
        routerConfig: _router,
      ),
    );
  }
}

class _SetupScreen extends StatelessWidget {
  const _SetupScreen(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Миний Карго',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: Scaffold(
        appBar: AppBar(title: const Text('Миний Карго')),
        body: Center(child: Text(message)),
      ),
    );
  }
}
