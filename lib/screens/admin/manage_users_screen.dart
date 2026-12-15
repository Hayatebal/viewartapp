import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});
  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Manage Users'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.khaki,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Artists'),
            Tab(text: 'Enthusiasts'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: FirestoreService.instance.streamAllUsers(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var all = snap.data ?? [];
                if (_search.isNotEmpty) {
                  all = all
                      .where(
                        (u) =>
                            u.fullName.toLowerCase().contains(_search) ||
                            u.email.toLowerCase().contains(_search),
                      )
                      .toList();
                }
                return TabBarView(
                  controller: _tab,
                  children: [
                    _UserList(users: all),
                    _UserList(
                      users: all.where((u) => u.role == 'artist').toList(),
                    ),
                    _UserList(
                      users: all.where((u) => u.role == 'enthusiast').toList(),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UserList extends StatelessWidget {
  final List<UserModel> users;
  const _UserList({required this.users});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: AppColors.border),
            SizedBox(height: 12),
            Text(
              'No users found',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: users.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _UserCard(user: users[i]),
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserModel user;
  const _UserCard({required this.user});

  Color get _roleColor => switch (user.role) {
    'admin' => AppColors.error,
    'artist' => AppColors.purple,
    _ => AppColors.info,
  };

  Future<void> _viewProfile(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _UserProfileSheet(user: user),
  );

  Future<void> _editUser(BuildContext context) async {
    final nameCtrl = TextEditingController(text: user.fullName);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final addressCtrl = TextEditingController(text: user.address ?? '');
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit ${user.fullName}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await FirestoreService.instance.updateUser(user.uid, {
        'fullName': nameCtrl.text.trim(),
        'phone': phoneCtrl.text.trim(),
        'address': addressCtrl.text.trim(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User updated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _toggleActive(BuildContext context) async {
    final action = user.isActive ? 'disable' : 'enable';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${_cap(action)} Account'),
        content: Text('${_cap(action)} ${user.fullName}\'s account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: user.isActive
                  ? AppColors.warning
                  : AppColors.success,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_cap(action)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await FirestoreService.instance.toggleUserActive(
        user.uid,
        !user.isActive,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Account ${action}d'),
            backgroundColor: user.isActive
                ? AppColors.warning
                : AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _deleteUser(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete User'),
        content: Text(
          'Permanently delete ${user.fullName}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await FirestoreService.instance.deleteUser(user.uid);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User deleted'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: _roleColor.withValues(alpha: 0.12),
        backgroundImage: user.photoUrl != null
            ? NetworkImage(user.photoUrl!)
            : null,
        child: user.photoUrl == null
            ? Text(
                user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                style: TextStyle(
                  color: _roleColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              )
            : null,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              user.fullName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (!user.isActive)
            Container(
              margin: const EdgeInsets.only(left: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'DISABLED',
                style: TextStyle(
                  fontSize: 9,
                  color: AppColors.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user.email, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: _roleColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              user.role.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                color: _roleColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
        onSelected: (v) {
          switch (v) {
            case 'view':
              _viewProfile(context);
              break;
            case 'edit':
              _editUser(context);
              break;
            case 'toggle':
              _toggleActive(context);
              break;
            case 'delete':
              _deleteUser(context);
              break;
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(
            value: 'view',
            child: _PopupMenuRow(
              icon: Icons.person_outline,
              label: 'View Profile',
            ),
          ),
          const PopupMenuItem(
            value: 'edit',
            child: _PopupMenuRow(icon: Icons.edit_outlined, label: 'Edit Info'),
          ),
          PopupMenuItem(
            value: 'toggle',
            child: _PopupMenuRow(
              icon: user.isActive
                  ? Icons.block_outlined
                  : Icons.check_circle_outline,
              label: user.isActive ? 'Disable Account' : 'Enable Account',
              iconColor: user.isActive ? AppColors.warning : AppColors.success,
              textColor: user.isActive ? AppColors.warning : AppColors.success,
            ),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: _PopupMenuRow(
              icon: Icons.delete_outline,
              label: 'Delete User',
              iconColor: AppColors.error,
              textColor: AppColors.error,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PopupMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;

  const _PopupMenuRow({
    required this.icon,
    required this.label,
    this.iconColor = Colors.black54,
    this.textColor = Colors.black87,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: textColor, fontSize: 14)),
      ],
    );
  }
}

class _UserProfileSheet extends StatelessWidget {
  final UserModel user;
  const _UserProfileSheet({required this.user});

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: 0.7,
    maxChildSize: 0.95,
    minChildSize: 0.4,
    expand: false,
    builder: (_, ctrl) => Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        controller: ctrl,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundImage: user.photoUrl != null
                  ? NetworkImage(user.photoUrl!)
                  : null,
              backgroundColor: AppColors.purpleSurface,
              child: user.photoUrl == null
                  ? Text(
                      user.fullName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 36,
                        color: AppColors.purple,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              user.fullName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Center(
            child: Text(
              user.email,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 20),
          _Row('Role', _cap(user.role)),
          _Row('Phone', user.phone ?? 'Not provided'),
          _Row('Address', user.address ?? 'Not provided'),
          _Row(
            'Bio',
            user.bio?.trim().isNotEmpty == true
                ? user.bio!.trim()
                : 'Not provided',
          ),
          _Row(
            'Member Since',
            DateFormat('MMMM d, yyyy').format(user.createdAt),
          ),
          _Row('Status', user.isActive ? 'Active' : 'Disabled'),
          if (user.role == 'artist') ...[
            if (user.artistStatement != null)
              _Row('Statement', user.artistStatement!),
            _Row('Total Sales', '₱${user.totalSales.toStringAsFixed(2)}'),
          ],
        ],
      ),
    ),
  );

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _Row extends StatelessWidget {
  final String label, value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
