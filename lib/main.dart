import 'package:flutter/material.dart';
import 'core/api_client.dart';
import 'models/user_model.dart';
import 'screens/auth/login_screen.dart';
import 'screens/masyarakat/masyarakat_home_screen.dart';
import 'service/auth_service.dart';
import 'service/bookmark_service.dart';
import 'service/internship_service.dart';
import 'screens/admin/admin_dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final apiClient = ApiClient();
  final authService = AuthService(apiClient);
  final internshipService = InternshipService(apiClient);
  final bookmarkService = BookmarkService(apiClient);

  runApp(
    MagangKuApp(
      authService: authService,
      apiClient: apiClient,
      internshipService: internshipService,
      bookmarkService: bookmarkService,
    ),
  );
}

class MagangKuApp extends StatefulWidget {
  final AuthService authService;
  final InternshipService internshipService;
  final BookmarkService bookmarkService;
  final ApiClient apiClient;

  const MagangKuApp({
    super.key,
    required this.apiClient,
    required this.authService,
    required this.internshipService,
    required this.bookmarkService,
  });

  @override
  State<MagangKuApp> createState() => _MagangKuAppState();
}

class _MagangKuAppState extends State<MagangKuApp> {
  late Future<UserModel?> _sessionFuture;
  UserModel? _currentUser;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.authService.checkCurrentSession();
  }

  void _handleAuthSuccess(UserModel user) {
    setState(() => _currentUser = user);
  }

  Future<void> _handleLogout() async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() {
      _currentUser = null;
      _sessionFuture = Future.value(null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'magangKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_currentUser != null) {
      return _buildAuthenticatedHome(_currentUser!);
    }

    return FutureBuilder<UserModel?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final savedUser = snapshot.data;
        if (savedUser != null) {
          return _buildAuthenticatedHome(savedUser);
        }

        return LoginScreen(
          authService: widget.authService,
          onLoginSuccess: _handleAuthSuccess,
        );
          },
        );

  }

  Widget _buildAuthenticatedHome(UserModel user) {
    if (user.isAdmin) {
      return AdminDashboardScreen(
        apiClient: widget.apiClient,
        currentUser: user,
        onLogout: _handleLogout,
      );
    }

    return MasyarakatHomeScreen(
      user: user,
      internshipService: widget.internshipService,
      bookmarkService: widget.bookmarkService,
      onLogout: _handleLogout,
    );
  }
}