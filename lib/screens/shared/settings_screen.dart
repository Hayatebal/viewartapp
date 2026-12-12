import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Change password controllers
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _hideOld = true, _hideNew = true, _hideConfirm = true;
  bool _changingPass = false;

  // Notification toggles (persisted in SharedPreferences)
  bool _notifOrders = true;
  bool _notifArtworks = true;
  bool _notifPromo = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notifOrders = prefs.getBool('notif_orders') ?? true;
      _notifArtworks = prefs.getBool('notif_artworks') ?? true;
      _notifPromo = prefs.getBool('notif_promo') ?? false;
    });
  }

  Future<void> _saveNotif(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  void dispose() {
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (_oldPassCtrl.text.isEmpty) {
      _snack('Enter your current password', AppColors.warning);
      return;
    }
    if (_newPassCtrl.text.length < 6) {
      _snack('Password must be at least 6 characters', AppColors.warning);
      return;
    }
    if (_newPassCtrl.text != _confirmPassCtrl.text) {
      _snack('Passwords do not match', AppColors.error);
      return;
    }
    setState(() => _changingPass = true);
    try {
      await context.read<AuthProvider>().changePassword(
        currentPassword: _oldPassCtrl.text,
        newPassword: _newPassCtrl.text,
      );
      if (mounted) {
        _oldPassCtrl.clear();
        _newPassCtrl.clear();
        _confirmPassCtrl.clear();
        _snack('Password changed successfully!', AppColors.success);
      }
    } catch (e) {
      if (mounted) _snack('Error: $e', AppColors.error);
    } finally {
      if (mounted) setState(() => _changingPass = false);
    }
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  Future<void> _showPrivacyPolicy() => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Privacy Policy'),
      content: const SingleChildScrollView(
        child: Text(
          'VieWArt Privacy Policy\n\n'
          'Last updated: 2025\n\n'
          'VieWArt collects and uses personal information to facilitate art transactions between artists and enthusiasts on our platform.\n\n'
          'Information We Collect:\n'
          '• Account details (name, email, phone)\n'
          '• Profile photos stored on Cloudinary\n'
          '• Transaction and order records\n'
          '• Artwork listings and related images\n\n'
          'How We Use Your Information:\n'
          '• To process orders and payments\n'
          '• To display your artworks in the marketplace\n'
          '• To communicate about your account\n\n'
          'Data Security:\n'
          'We use Firebase and industry-standard encryption to protect your data.\n\n'
          'Contact us at: support@viewart.ph',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _showTerms() => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Terms and Conditions'),
      content: const SingleChildScrollView(
        child: Text(
          'VieWArt Terms and Conditions\n\n'
          'By using VieWArt, you agree to:\n\n'
          '1. Account Responsibilities\n'
          'You are responsible for maintaining the security of your account. All activities under your account are your responsibility.\n\n'
          '2. Artwork Listings\n'
          'Artists must own the rights to all artworks they list. Plagiarism or copyright infringement will result in account termination.\n\n'
          '3. Transactions\n'
          'VieWArt charges a platform fee on all transactions. Orders placed are binding.\n\n'
          '4. Prohibited Content\n'
          'No offensive, illegal, or inappropriate content is allowed.\n\n'
          '5. Dispute Resolution\n'
          'Contact our support team for order disputes. VieWArt decision is final.\n\n'
          'For questions: support@viewart.ph',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _deactivateAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Deactivate Account'),
        content: const Text(
          'Your account will be deactivated. You can contact support to reactivate it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    await auth.updateProfile({'isActive': false});
    await auth.logout();
    if (!mounted) return;
    navigator.pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _logoutAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;

    try {
      await context.read<AuthProvider>().logout();
    } catch (e) {
      if (mounted) _snack('Logout failed: $e', AppColors.error);
      return;
    }

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    if (user == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Notifications ────────────────────────────────────────────
            _SectionHeader(
              'Notification Settings',
              Icons.notifications_outlined,
            ),
            const SizedBox(height: 12),
            _SettingsCard(
              children: [
                _SwitchTile(
                  Icons.shopping_bag_outlined,
                  'Order Updates',
                  'Notifications about your orders',
                  _notifOrders,
                  (v) {
                    setState(() => _notifOrders = v);
                    _saveNotif('notif_orders', v);
                  },
                ),
                _SwitchTile(
                  Icons.palette_outlined,
                  'Artwork Activity',
                  'Approvals, rejections, new listings',
                  _notifArtworks,
                  (v) {
                    setState(() => _notifArtworks = v);
                    _saveNotif('notif_artworks', v);
                  },
                ),
                _SwitchTile(
                  Icons.local_offer_outlined,
                  'Promotions',
                  'Special offers and discounts',
                  _notifPromo,
                  (v) {
                    setState(() => _notifPromo = v);
                    _saveNotif('notif_promo', v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Change Password ──────────────────────────────────────────
            _SectionHeader('Change Password', Icons.lock_outline),
            const SizedBox(height: 14),
            TextFormField(
              controller: _oldPassCtrl,
              obscureText: _hideOld,
              decoration: InputDecoration(
                labelText: 'Current Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _hideOld
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _hideOld = !_hideOld),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newPassCtrl,
              obscureText: _hideNew,
              decoration: InputDecoration(
                labelText: 'New Password',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _hideNew
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _hideNew = !_hideNew),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmPassCtrl,
              obscureText: _hideConfirm,
              decoration: InputDecoration(
                labelText: 'Confirm New Password',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _hideConfirm
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _changingPass ? null : _changePassword,
                child: _changingPass
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Update Password'),
              ),
            ),
            const SizedBox(height: 28),

            // ── App Information ──────────────────────────────────────────
            _SectionHeader('App Information', Icons.info_outline),
            const SizedBox(height: 12),
            _SettingsCard(
              children: [
                _InfoTile(Icons.apps_outlined, 'App Name', 'ViewArt'),
                _Divider(),
                _InfoTile(Icons.tag_outlined, 'Version', '1.0.0'),
                _Divider(),
                _InfoTile(Icons.flag_outlined, 'Country', 'Philippines'),
                _Divider(),
                _InfoTile(
                  Icons.support_agent_outlined,
                  'Support',
                  'customer-relations@viewart.ph',
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Legal ────────────────────────────────────────────────────
            _SectionHeader('Legal', Icons.gavel_outlined),
            const SizedBox(height: 12),
            _SettingsCard(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.privacy_tip_outlined,
                    color: AppColors.purple,
                  ),
                  title: const Text(
                    'Privacy Policy',
                    style: TextStyle(fontSize: 14),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textHint,
                  ),
                  onTap: _showPrivacyPolicy,
                  dense: true,
                ),
                _Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.article_outlined,
                    color: AppColors.purple,
                  ),
                  title: const Text(
                    'Terms and Conditions',
                    style: TextStyle(fontSize: 14),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textHint,
                  ),
                  onTap: _showTerms,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Danger zone ──────────────────────────────────────────────
            _SectionHeader('Danger Zone', Icons.warning_amber_outlined),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.error.withAlpha((0.3 * 255).round()),
                ),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.error),
                    title: const Text(
                      'Logout',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Log out of your account',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.error,
                    ),
                    onTap: _logoutAccount,
                    dense: true,
                  ),
                  const Divider(color: AppColors.error, height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.person_off_outlined,
                      color: AppColors.error,
                    ),
                    title: const Text(
                      'Deactivate Account',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Disable your account temporarily',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.error,
                    ),
                    onTap: _deactivateAccount,
                    dense: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader(this.title, this.icon);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.purple, size: 20),
      const SizedBox(width: 8),
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
      ),
    ],
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(children: children),
  );
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final void Function(bool) onChanged;
  const _SwitchTile(
    this.icon,
    this.title,
    this.subtitle,
    this.value,
    this.onChanged,
  );
  @override
  Widget build(BuildContext context) => SwitchListTile(
    secondary: Icon(icon, color: AppColors.purple, size: 22),
    title: Text(
      title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(fontSize: 11, color: AppColors.textHint),
    ),
    value: value,
    onChanged: onChanged,
    dense: true,
    activeThumbColor: AppColors.purple,
  );
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoTile(this.icon, this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Icon(icon, size: 20, color: AppColors.purple),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
        ),
      ],
    ),
  );
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 50, endIndent: 0);
}
