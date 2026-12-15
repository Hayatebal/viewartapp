import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/notification_model.dart';
import '../../providers/notifications_provider.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Future<void> _markAllRead() async {
    final provider = context.read<NotificationsProvider>();
    final unread = provider.notifications.where((n) => !n.isRead).toList();
    if (unread.isEmpty) return;

    for (final notification in unread) {
      await provider.markRead(notification.id);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications marked as read')),
      );
    }
  }

  Future<void> _dismissAll() async {
    await context.read<NotificationsProvider>().clearAll();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications cleared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final notifications = provider.notifications;
    final unread = provider.unreadCount;
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: Text(unread > 0 ? 'Notifications ($unread)' : 'Notifications'),
        actions: [
          if (notifications.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                if (v == 'read') await _markAllRead();
                if (v == 'clear') await _dismissAll();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'read',
                  child: _PopupMenuRow(
                    icon: Icons.done_all_outlined,
                    label: 'Mark all read',
                  ),
                ),
                PopupMenuItem(
                  value: 'clear',
                  child: _PopupMenuRow(
                    icon: Icons.clear_all_outlined,
                    label: 'Clear all',
                  ),
                ),
              ],
            ),
        ],
      ),
      body: notifications.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_none_outlined,
                    size: 80,
                    color: AppColors.border,
                  ),
                  SizedBox(height: 16),
                  Text(
                    "You're all caught up!",
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No new notifications',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                ],
              ),
            )
          : ListView.separated(
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final n = notifications[i];
                return Dismissible(
                  key: Key('notif_${n.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: AppColors.error,
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.white,
                    ),
                  ),
                  onDismissed: (_) => context
                      .read<NotificationsProvider>()
                      .deleteNotification(n.id),
                  child: _NotifTile(
                    data: n,
                    onTap: () =>
                        context.read<NotificationsProvider>().markRead(n.id),
                  ),
                );
              },
            ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final NotificationModel data;
  final VoidCallback onTap;
  const _NotifTile({required this.data, required this.onTap});

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      color: data.isRead
          ? null
          : _notificationColor(data.type).withValues(alpha: 0.04),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _notificationColor(data.type).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _notificationIcon(data.type),
              color: _notificationColor(data.type),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        style: TextStyle(
                          fontWeight: data.isRead
                              ? FontWeight.w500
                              : FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      _formatTime(data.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  data.message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!data.isRead) ...[
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: _notificationColor(data.type),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

IconData _notificationIcon(String type) {
  switch (type) {
    case 'orders':
      return Icons.shopping_bag_outlined;
    case 'sales':
      return Icons.trending_up_outlined;
    case 'bids':
      return Icons.gavel_outlined;
    case 'favorites':
      return Icons.favorite;
    default:
      return Icons.notifications_outlined;
  }
}

class _PopupMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;

  const _PopupMenuRow({
    required this.icon,
    required this.label,
  }) : iconColor = Colors.black54,
       textColor = Colors.black87;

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

Color _notificationColor(String type) {
  switch (type) {
    case 'orders':
      return AppColors.khakiDark;
    case 'sales':
      return AppColors.success;
    case 'bids':
      return AppColors.warning;
    case 'favorites':
      return AppColors.purple;
    default:
      return AppColors.textHint;
  }
}
