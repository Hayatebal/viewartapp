// Shared drawer components + all three role-specific drawers.
// Drawers navigate via named routes to avoid circular imports with screen files.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/notifications_provider.dart';
import '../utils/app_colors.dart';

// ═══════════════════════════════════════════════════════════════════════════
// ADMIN DRAWER
// ═══════════════════════════════════════════════════════════════════════════
class AdminDrawer extends StatelessWidget {
  final String currentRoute;
  const AdminDrawer({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    final cartCount = context.watch<CartProvider>().itemCount;
    final notificationCount = context
        .watch<NotificationsProvider>()
        .unreadCount;
    final items = const [
      _DrawerItemData(
        Icons.dashboard_outlined,
        'Dashboard',
        '/admin/dashboard',
      ),
      _DrawerItemData(Icons.people_outline, 'Manage Users', '/admin/users'),
      _DrawerItemData(
        Icons.palette_outlined,
        'Manage Artworks',
        '/admin/artworks',
      ),
      _DrawerItemData(
        Icons.category_outlined,
        'Art Materials',
        '/admin/materials',
      ),
      _DrawerItemData(
        Icons.shopping_bag_outlined,
        'Manage Orders',
        '/admin/orders',
      ),
      _DrawerItemData(
        Icons.receipt_long_outlined,
        'Transactions',
        '/admin/transactions',
      ),
      _DrawerItemData(Icons.bar_chart_outlined, 'Reports', '/admin/reports'),
    ];
    final listItems = _buildDrawerItems(
      context,
      currentRoute,
      items,
      cartCount,
      notificationCount,
    );

    listItems.add(_divider());
    listItems.add(
      _DrawerItem(
        icon: Icons.person_outline,
        label: 'Profile',
        isActive: currentRoute == '/profile',
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != '/profile') {
            Navigator.pushNamed(context, '/profile');
          }
        },
      ),
    );
    listItems.add(
      _DrawerItem(
        icon: Icons.settings_outlined,
        label: 'Settings',
        isActive: currentRoute == '/settings',
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != '/settings') {
            Navigator.pushNamed(context, '/settings');
          }
        },
      ),
    );

    return Drawer(
      backgroundColor: AppColors.drawerBg,
      child: Column(
        children: [
          _DrawerHeader(user: user, roleBadge: 'ADMIN'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: listItems,
            ),
          ),
          _logoutTile(context),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ARTIST DRAWER
// ═══════════════════════════════════════════════════════════════════════════
class ArtistDrawer extends StatelessWidget {
  final String currentRoute;
  const ArtistDrawer({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    final cartCount = context.watch<CartProvider>().itemCount;
    final notificationCount = context
        .watch<NotificationsProvider>()
        .unreadCount;
    final items = const [
      // ── Overview ──────────────────────────────────────────────
      _DrawerItemData(
        Icons.dashboard_outlined,
        'Dashboard',
        '/artist/dashboard',
        group: 'Overview',
      ),
      _DrawerItemData(Icons.home_outlined, 'Home', '/home', group: 'Overview'),
      // ── Discover ──────────────────────────────────────────────
      _DrawerItemData(
        Icons.museum_outlined,
        'Virtual Museum',
        '/museum',
        group: 'Discover',
      ),
      _DrawerItemData(
        Icons.storefront_outlined,
        'Marketplace',
        '/marketplace',
        group: 'Discover',
      ),
      // ── My Studio ─────────────────────────────────────────────
      _DrawerItemData(
        Icons.collections_outlined,
        'My Artworks',
        '/artist/artworks',
        group: 'My Studio',
      ),
      _DrawerItemData(
        Icons.add_photo_alternate_outlined,
        'Add Artwork',
        '/artist/add-artwork',
        group: 'My Studio',
      ),
      _DrawerItemData(
        Icons.inventory_2_outlined,
        'Art Materials',
        '/artist/materials',
        group: 'My Studio',
      ),
      _DrawerItemData(
        Icons.add_box_outlined,
        'Add Art Material',
        '/artist/add-material',
        group: 'My Studio',
      ),
      // ── Business ──────────────────────────────────────────────
      _DrawerItemData(
        Icons.trending_up_outlined,
        'My Sales',
        '/artist/sales',
        group: 'Business',
      ),
      _DrawerItemData(
        Icons.receipt_long_outlined,
        'My Orders',
        '/artist/orders',
        group: 'Business',
      ),
      // ── Activity ──────────────────────────────────────────────
      _DrawerItemData(
        Icons.gavel_outlined,
        'My Bids',
        '/bids',
        group: 'Activity',
      ),
      _DrawerItemData(
        Icons.shopping_bag_outlined,
        'My Purchases',
        '/purchases',
        group: 'Activity',
      ),
      _DrawerItemData(
        Icons.shopping_cart_outlined,
        'Shopping Cart',
        '/cart',
        group: 'Activity',
      ),
      _DrawerItemData(
        Icons.favorite_border_outlined,
        'Favorites',
        '/favorites',
        group: 'Activity',
      ),
      _DrawerItemData(
        Icons.notifications_outlined,
        'Notifications',
        '/notifications',
        group: 'Activity',
      ),
      // ── Support ───────────────────────────────────────────────
      _DrawerItemData(
        Icons.help_outline_outlined,
        'Help & Support',
        '/help',
        group: 'Support',
      ),
    ];
    final listItems = _buildDrawerItems(
      context,
      currentRoute,
      items,
      cartCount,
      notificationCount,
    );

    listItems.add(_divider());
    listItems.add(
      _DrawerItem(
        icon: Icons.person_outline,
        label: 'Profile',
        isActive: currentRoute == '/profile',
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != '/profile') {
            Navigator.pushNamed(context, '/profile');
          }
        },
      ),
    );
    listItems.add(
      _DrawerItem(
        icon: Icons.settings_outlined,
        label: 'Settings',
        isActive: currentRoute == '/settings',
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != '/settings') {
            Navigator.pushNamed(context, '/settings');
          }
        },
      ),
    );

    return Drawer(
      backgroundColor: AppColors.drawerBg,
      child: Column(
        children: [
          _DrawerHeader(user: user, roleBadge: 'ARTIST'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: listItems,
            ),
          ),
          _logoutTile(context),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ENTHUSIAST DRAWER
// ═══════════════════════════════════════════════════════════════════════════
class EnthusiastDrawer extends StatelessWidget {
  final String currentRoute;
  const EnthusiastDrawer({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    final cartCount = context.watch<CartProvider>().itemCount;
    final notificationCount = context
        .watch<NotificationsProvider>()
        .unreadCount;
    final items = const [
      // ── Discover ──────────────────────────────────────────────
      _DrawerItemData(Icons.home_outlined, 'Home', '/home', group: 'Discover'),
      _DrawerItemData(
        Icons.museum_outlined,
        'Virtual Museum',
        '/museum',
        group: 'Discover',
      ),
      _DrawerItemData(
        Icons.search_outlined,
        'Browse Artworks',
        '/browse',
        group: 'Discover',
      ),
      _DrawerItemData(
        Icons.storefront_outlined,
        'Marketplace',
        '/marketplace',
        group: 'Discover',
      ),
      _DrawerItemData(
        Icons.category_outlined,
        'Art Materials',
        '/materials',
        group: 'Discover',
      ),
      _DrawerItemData(
        Icons.grid_view_outlined,
        'Categories',
        '/categories',
        group: 'Discover',
      ),
      // ── My Activity ───────────────────────────────────────────
      _DrawerItemData(
        Icons.favorite_border_outlined,
        'Favorites',
        '/favorites',
        group: 'My Activity',
      ),
      _DrawerItemData(
        Icons.shopping_cart_outlined,
        'Shopping Cart',
        '/cart',
        group: 'My Activity',
      ),
      _DrawerItemData(
        Icons.receipt_long_outlined,
        'My Orders',
        '/purchases',
        group: 'My Activity',
      ),
      _DrawerItemData(
        Icons.gavel_outlined,
        'My Bids',
        '/bids',
        group: 'My Activity',
      ),
      _DrawerItemData(
        Icons.notifications_outlined,
        'Notifications',
        '/notifications',
        group: 'My Activity',
      ),
      // ── Support ───────────────────────────────────────────────
      _DrawerItemData(
        Icons.help_outline_outlined,
        'Help & Support',
        '/help',
        group: 'Support',
      ),
    ];
    final listItems = _buildDrawerItems(
      context,
      currentRoute,
      items,
      cartCount,
      notificationCount,
    );

    listItems.add(_divider());
    listItems.add(
      _DrawerItem(
        icon: Icons.person_outline,
        label: 'Profile',
        isActive: currentRoute == '/profile',
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != '/profile') {
            Navigator.pushNamed(context, '/profile');
          }
        },
      ),
    );
    listItems.add(
      _DrawerItem(
        icon: Icons.settings_outlined,
        label: 'Settings',
        isActive: currentRoute == '/settings',
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != '/settings') {
            Navigator.pushNamed(context, '/settings');
          }
        },
      ),
    );

    return Drawer(
      backgroundColor: AppColors.drawerBg,
      child: Column(
        children: [
          _DrawerHeader(user: user, roleBadge: 'ENTHUSIAST'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: listItems,
            ),
          ),
          _logoutTile(context),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class DrawerLeading extends StatelessWidget {
  const DrawerLeading({super.key});

  @override
  Widget build(BuildContext context) => Builder(
    builder: (menuContext) => IconButton(
      icon: const Icon(Icons.menu),
      tooltip: 'Open navigation menu',
      onPressed: () => Scaffold.of(menuContext).openDrawer(),
    ),
  );
}

class BackToLandingLeading extends StatelessWidget {
  const BackToLandingLeading({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.arrow_back),
    tooltip: 'Back to dashboard or home',
    onPressed: () => _goToLandingPage(context),
  );
}

void _goToLandingPage(BuildContext context) {
  final role = context.read<AuthProvider>().userModel?.role;
  final landingRoute = switch (role) {
    'admin' => '/admin/dashboard',
    'artist' => '/artist/dashboard',
    _ => '/home',
  };
  final currentRoute = ModalRoute.of(context);
  if (currentRoute?.settings.name == landingRoute) return;
  if (currentRoute?.isFirst == true && currentRoute?.settings.name == null) {
    return;
  }
  Navigator.of(context).pushNamedAndRemoveUntil(landingRoute, (_) => false);
}

/// Chooses the drawer implementation based on the current authenticated role.
class AppDrawer extends StatelessWidget {
  final String currentRoute;
  const AppDrawer({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().userModel?.role;
    switch (role) {
      case 'admin':
        return AdminDrawer(currentRoute: currentRoute);
      case 'artist':
        return ArtistDrawer(currentRoute: currentRoute);
      default:
        return EnthusiastDrawer(currentRoute: currentRoute);
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SHARED BASE DRAWER
// ═══════════════════════════════════════════════════════════════════════════
class _DrawerItemData {
  final IconData icon;
  final String label;
  final String route;
  final String? group;
  const _DrawerItemData(this.icon, this.label, this.route, {this.group});
}

// ── Drawer header ─────────────────────────────────────────────────────────────
class _DrawerHeader extends StatelessWidget {
  final dynamic user;
  final String roleBadge;
  const _DrawerHeader({required this.user, required this.roleBadge});

  @override
  Widget build(BuildContext context) {
    final name = user?.fullName ?? 'User';
    final email = user?.email ?? '';
    final photoUrl = user?.photoUrl as String?;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        bottom: 20,
        left: 20,
        right: 20,
      ),
      color: AppColors.drawerHeader,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo row
          Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/logo.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'ViewArt',
                style: TextStyle(
                  color: AppColors.khaki,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Avatar
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.khaki,
            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
            child: photoUrl == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: AppColors.purpleDark,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            email,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.khaki.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.khaki.withValues(alpha: 0.5)),
            ),
            child: Text(
              roleBadge,
              style: const TextStyle(
                color: AppColors.khakiLight,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section group label ───────────────────────────────────────────────────────
class _GroupLabel extends StatelessWidget {
  final String label;
  const _GroupLabel(this.label);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
    child: Text(
      label.toUpperCase(),
      style: TextStyle(
        color: const Color(0xFFA9A1BC),
        fontSize: 10,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.4,
      ),
    ),
  );
}

// ── Drawer item ───────────────────────────────────────────────────────────────
class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int? badgeCount;
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: isActive ? AppColors.drawerActive : AppColors.drawerItemInactive,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isActive ? AppColors.drawerItemActive : AppColors.drawerItem,
          size: 22,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.drawerItemActive : AppColors.drawerItem,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        trailing: badgeCount != null && badgeCount! > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.khaki,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeCount! > 99 ? '99+' : badgeCount!.toString(),
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : null,
        onTap: onTap,
        dense: true,
        selected: isActive,
        tileColor: isActive
            ? AppColors.drawerActive
            : AppColors.drawerItemInactive,
        selectedTileColor: AppColors.drawerActive,
        splashColor: const Color(0x1FFFFFFF),
        hoverColor: const Color(0x14FFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

List<Widget> _buildDrawerItems(
  BuildContext context,
  String currentRoute,
  List<_DrawerItemData> items,
  int cartCount,
  int notificationCount,
) {
  final listItems = <Widget>[];
  String? lastGroup;
  for (final item in items) {
    if (item.group != null && item.group != lastGroup) {
      if (lastGroup != null) {
        listItems.add(_divider());
      }
      listItems.add(_GroupLabel(item.group!));
      lastGroup = item.group;
    }
    listItems.add(
      _DrawerItem(
        icon: item.icon,
        label: item.label,
        isActive: currentRoute == item.route,
        onTap: () {
          Navigator.pop(context);
          if (currentRoute != item.route) {
            Navigator.pushNamed(context, item.route);
          }
        },
        badgeCount: item.route == '/cart'
            ? cartCount
            : item.route == '/notifications'
            ? notificationCount
            : null,
      ),
    );
  }
  return listItems;
}

Widget _divider() => Divider(
  color: Colors.white.withValues(alpha: 0.1),
  height: 20,
  indent: 20,
  endIndent: 20,
);

Widget _logoutTile(BuildContext context) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: AppColors.drawerItemInactive,
      borderRadius: BorderRadius.circular(10),
    ),
    child: ListTile(
      leading: const Icon(Icons.logout, color: Color(0xFFE9A2A2)),
      title: const Text(
        'Logout',
        style: TextStyle(color: Color(0xFFE9A2A2), fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFFE9A2A2)),
      tileColor: AppColors.drawerItemInactive,
      selectedTileColor: AppColors.drawerItemInactive,
      splashColor: const Color(0x1FFFFFFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: () async {
        if (!context.mounted) return;
        final confirm = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Logout'),
              ),
            ],
          ),
        );
        if (confirm != true || !context.mounted) return;
        try {
          await context.read<AuthProvider>().logout();
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Logout failed: ${error.toString()}')),
            );
          }
          return;
        }
        if (!context.mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      },
      dense: true,
    ),
  );
}
