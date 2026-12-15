import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/notifications_provider.dart';
import 'utils/app_theme.dart';

// Auth screens
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/forgot_password_screen.dart';

// Admin screens
import 'screens/admin/admin_dashboard.dart';
import 'screens/admin/manage_users_screen.dart';
import 'screens/admin/manage_artworks_screen.dart';
import 'screens/admin/manage_art_materials_screen.dart';
import 'screens/admin/manage_orders_screen.dart';
import 'screens/admin/transactions_screen.dart';
import 'screens/admin/reports_screen.dart';

// Artist screens
import 'screens/artist/artist_dashboard.dart';
import 'screens/artist/my_artworks_screen.dart';
import 'screens/artist/add_artwork_screen.dart';
import 'screens/artist/my_orders_screen.dart';
import 'screens/artist/my_sales_screen.dart';
import 'screens/artist/artist_art_materials_screen.dart';
import 'screens/artist/add_art_material_screen.dart';

// Enthusiast screens
import 'screens/enthusiast/home_screen.dart';
import 'screens/enthusiast/browse_artworks_screen.dart';
import 'screens/enthusiast/art_materials_screen.dart';
import 'screens/enthusiast/shopping_cart_screen.dart';
import 'screens/enthusiast/my_purchases_screen.dart';
import 'screens/enthusiast/virtual_museum_screen.dart';
import 'screens/enthusiast/marketplace_screen.dart';
import 'screens/enthusiast/categories_screen.dart';
import 'screens/enthusiast/favorites_screen.dart';
import 'screens/enthusiast/bids_screen.dart';
import 'screens/enthusiast/notifications_screen.dart';
import 'screens/enthusiast/help_screen.dart';

// Shared screens
import 'screens/shared/profile_screen.dart';
import 'screens/shared/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: const [SystemUiOverlay.top],
    );
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const VieWArtApp());
}

class VieWArtApp extends StatelessWidget {
  const VieWArtApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, CartProvider>(
          create: (_) => CartProvider(),
          update: (_, auth, cart) {
            final c = cart ?? CartProvider();
            if (auth.userModel != null) {
              c.init(auth.userModel!.uid);
            } else {
              c.reset();
            }
            return c;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, FavoritesProvider>(
          create: (_) => FavoritesProvider(),
          update: (_, auth, fav) {
            final f = fav ?? FavoritesProvider();
            if (auth.userModel != null) {
              f.init(auth.userModel!.uid);
            } else {
              f.reset();
            }
            return f;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificationsProvider>(
          create: (_) => NotificationsProvider(),
          update: (_, auth, notif) {
            final n = notif ?? NotificationsProvider();
            if (auth.userModel != null) {
              n.init(auth.userModel!.uid);
            } else {
              n.reset();
            }
            return n;
          },
        ),
      ],
      child: MaterialApp(
        title: 'ViewArt',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        home: const _RootRedirect(),
        routes: {
          // ── Auth ────────────────────────────────────────────────
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/forgot-password': (_) => const ForgotPasswordScreen(),

          // ── Admin ───────────────────────────────────────────────
          '/admin/dashboard': (_) => const AdminDashboard(),
          '/admin/users': (_) => const ManageUsersScreen(),
          '/admin/artworks': (_) => const ManageArtworksScreen(),
          '/admin/materials': (_) => const ManageArtMaterialsScreen(),
          '/admin/orders': (_) => const ManageOrdersScreen(),
          '/admin/transactions': (_) => const TransactionsScreen(),
          '/admin/reports': (_) => const ReportsScreen(),

          // ── Artist ──────────────────────────────────────────────
          '/artist/dashboard': (_) => const ArtistDashboard(),
          '/artist/artworks': (_) => const MyArtworksScreen(),
          '/artist/add-artwork': (_) => const AddArtworkScreen(),
          '/artist/orders': (_) => const ArtistOrdersScreen(),
          '/artist/sales': (_) => const MySalesScreen(),
          '/artist/materials': (_) => const ArtistArtMaterialsScreen(),
          '/artist/add-material': (_) => const AddArtMaterialScreen(),

          // ── Enthusiast ──────────────────────────────────────────
          '/home': (_) => const HomeScreen(),
          '/browse': (_) => const BrowseArtworksScreen(),
          '/materials': (_) => const ArtMaterialsScreen(),
          '/cart': (_) => const ShoppingCartScreen(),
          '/purchases': (_) => const MyPurchasesScreen(),
          '/museum': (_) => const VirtualMuseumScreen(),
          '/marketplace': (_) => const MarketplaceScreen(),
          '/categories': (_) => const CategoriesScreen(),
          '/favorites': (_) => const FavoritesScreen(),
          '/bids': (_) => const BidsScreen(),
          '/notifications': (_) => const NotificationsScreen(),
          '/help': (_) => const HelpScreen(),

          // ── Shared ──────────────────────────────────────────────
          '/profile': (_) => const ProfileScreen(),
          '/settings': (_) => const SettingsScreen(),
        },
        // Handle route with arguments (e.g. edit artwork)
        onGenerateRoute: (settings) {
          if (settings.name == '/artist/edit-artwork') {
            return MaterialPageRoute(
              builder: (_) =>
                  AddArtworkScreen(artwork: settings.arguments as dynamic),
            );
          }
          if (settings.name == '/artist/edit-material') {
            return MaterialPageRoute(
              builder: (_) =>
                  AddArtMaterialScreen(material: settings.arguments as dynamic),
            );
          }
          return null;
        },
      ),
    );
  }
}

/// Decides the initial screen based on auth state
class _RootRedirect extends StatefulWidget {
  const _RootRedirect();

  @override
  State<_RootRedirect> createState() => _RootRedirectState();
}

class _RootRedirectState extends State<_RootRedirect> {
  bool _splashElapsed = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() {
        _splashElapsed = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!_splashElapsed || auth.status == AuthStatus.unknown) {
      return const _SplashScreen();
    }

    if (auth.status == AuthStatus.unauthenticated) {
      return const LoginScreen();
    }

    final user = auth.userModel;
    if (user == null) return const LoginScreen();

    switch (user.role) {
      case 'admin':
        return const AdminDashboard();
      default:
        return const HomeScreen();
    }
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2D1F4A),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/logo.png', width: 120, height: 120),
                      const SizedBox(height: 24),
                      const Text(
                        'ViewArt',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const Text(
                        'Art Marketplace',
                        style: TextStyle(
                          color: Color(0xFFC8B89A),
                          fontSize: 14,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 32),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 0),
                        child: Text(
                          '"If you hear a voice within you say "you cannot paint," then by all means paint, and that voice will be silenced."',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFD9C9A1),
                            fontSize: 16,
                            fontStyle: FontStyle.italic,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '– Vincent van Gogh',
                        style: TextStyle(
                          color: Color(0xFFC8B89A),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 40),
                      const CircularProgressIndicator(
                        color: Color(0xFFC8B89A),
                        strokeWidth: 2,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
