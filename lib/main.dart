import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'services/api_service.dart';
import 'login/view/halaman_login_baru.dart';
import 'halaman_utama.dart';
import 'service_locator.dart';
import 'permission/halaman_permission.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  if (dotenv.env['API_BASE_URL'] == null ||
      dotenv.env['API_BASE_URL']!.isEmpty) {
    throw Exception("FATAL: API_BASE_URL tidak disetel di file .env");
  }

  await setupLocator();
  await initializeDateFormatting('id_ID', null);

  runApp(
    MultiProvider(
      providers: [
        // Menyediakan ApiService untuk akses global
        Provider<ApiService>(create: (_) => locator<ApiService>()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    _checkInitialRoute();
  }

  // Cek status route awal pengguna (Permissions & Login)
  Future<void> _checkInitialRoute() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Cek apakah pengguna sudah melihat halaman izin
    final bool hasSeenPermissions =
        prefs.getBool('has_seen_permissions') ?? false;

    if (!mounted) return;

    if (!hasSeenPermissions) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const PermissionScreen()),
      );
      return;
    }

    // 2. Jika sudah, cek status login
    final String? token = prefs.getString('user_token');

    if (token != null && token.isNotEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => HomeScreen(key: UniqueKey())),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginPageBaru()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
