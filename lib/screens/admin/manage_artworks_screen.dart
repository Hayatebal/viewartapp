import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../models/artwork_model.dart';
import '../../models/notification_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';

class ManageArtworksScreen extends StatefulWidget {
  const ManageArtworksScreen({super.key});
  @override
  State<ManageArtworksScreen> createState() => _ManageArtworksScreenState();
}

class _ManageArtworksScreenState extends State<ManageArtworksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _search = '';
  String? _category;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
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
        title: const Text('Manage Artworks'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.khaki,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          isScrollable: true,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search title or artist...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String?>(
                  value: _category,
                  hint: const Text('Category', style: TextStyle(fontSize: 12)),
                  isDense: true,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ...AppConstants.artCategories.map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(c, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _category = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ArtworkModel>>(
              stream: FirestoreService.instance.streamAllArtworks(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var all = snap.data ?? [];
                if (_search.isNotEmpty) {
                  all = all
                      .where(
                        (a) =>
                            a.title.toLowerCase().contains(_search) ||
                            a.artistName.toLowerCase().contains(_search),
                      )
                      .toList();
                }
                if (_category != null) {
                  all = all.where((a) => a.category == _category).toList();
                }
                return TabBarView(
                  controller: _tab,
                  children: [
                    _ArtworkList(artworks: all),
                    _ArtworkList(
                      artworks: all
                          .where((a) => a.status == 'pending')
                          .toList(),
                    ),
                    _ArtworkList(
                      artworks: all
                          .where((a) => a.status == 'approved')
                          .toList(),
                    ),
                    _ArtworkList(
                      artworks: all
                          .where((a) => a.status == 'rejected')
                          .toList(),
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

class _ArtworkList extends StatelessWidget {
  final List<ArtworkModel> artworks;
  const _ArtworkList({required this.artworks});

  @override
  Widget build(BuildContext context) {
    if (artworks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.palette_outlined, size: 64, color: AppColors.border),
            SizedBox(height: 12),
            Text(
              'No artworks found',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: artworks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _ArtworkCard(artwork: artworks[i]),
    );
  }
}

class _ArtworkCard extends StatelessWidget {
  final ArtworkModel artwork;
  const _ArtworkCard({required this.artwork});

  Color get _statusColor => switch (artwork.status) {
    'approved' => AppColors.success,
    'rejected' => AppColors.error,
    _ => AppColors.warning,
  };

  Future<void> _viewDetails(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ArtworkDetailSheet(artwork: artwork),
  );

  Future<void> _approve(BuildContext context) async {
    await FirestoreService.instance.approveArtwork(artwork.id);
    await FirestoreService.instance.addNotification(
      NotificationModel(
        id: '',
        userId: artwork.artistId,
        title: 'Artwork approved',
        message:
            'Your artwork "${artwork.title}" has been approved and is now live in the gallery.',
        type: 'artworks',
        isRead: false,
        createdAt: DateTime.now(),
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Artwork approved'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _reject(BuildContext context) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reject Artwork'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for rejection',
            hintText: 'Please explain why this artwork is rejected...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty) {
      await FirestoreService.instance.rejectArtwork(artwork.id, reason);
      await FirestoreService.instance.addNotification(
        NotificationModel(
          id: '',
          userId: artwork.artistId,
          title: 'Artwork rejected',
          message:
              'Your artwork "${artwork.title}" was rejected. Reason: $reason',
          type: 'artworks',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Artwork rejected'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Artwork'),
        content: Text('Delete "${artwork.title}"? This cannot be undone.'),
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
      await FirestoreService.instance.deleteArtwork(artwork.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Artwork deleted'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(14),
            bottomLeft: Radius.circular(14),
          ),
          child: CachedNetworkImage(
            imageUrl: artwork.imageUrls.isNotEmpty
                ? artwork.imageUrls.first
                : '',
            width: 120,
            height: 120,
            fit: BoxFit.fill,
            placeholder: (_, _) => Container(
              width: 120,
              height: 120,
              color: AppColors.shimmerBase,
            ),
            errorWidget: (_, _, _) => Container(
              width: 120,
              height: 120,
              color: AppColors.surface,
              child: const Icon(Icons.image_outlined, color: AppColors.border),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        artwork.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        artwork.status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          color: _statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'by ${artwork.artistName}',
                  style: const TextStyle(fontSize: 12, color: AppColors.purple),
                ),
                Text(
                  '${artwork.category} · ${artwork.medium}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₱${artwork.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.khakiDark,
                  ),
                ),
              ],
            ),
          ),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
          onSelected: (v) {
            switch (v) {
              case 'view':
                _viewDetails(context);
                break;
              case 'approve':
                _approve(context);
                break;
              case 'reject':
                _reject(context);
                break;
              case 'delete':
                _delete(context);
                break;
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'view',
              child: _PopupMenuRow(
                icon: Icons.visibility_outlined,
                label: 'View Details',
              ),
            ),
            if (artwork.status != 'approved')
              const PopupMenuItem(
                value: 'approve',
                child: _PopupMenuRow(
                  icon: Icons.check_circle_outline,
                  label: 'Approve',
                  iconColor: AppColors.success,
                  textColor: AppColors.success,
                ),
              ),
            if (artwork.status != 'rejected')
              const PopupMenuItem(
                value: 'reject',
                child: _PopupMenuRow(
                  icon: Icons.cancel_outlined,
                  label: 'Reject',
                  iconColor: AppColors.warning,
                  textColor: AppColors.warning,
                ),
              ),
            const PopupMenuItem(
              value: 'delete',
              child: _PopupMenuRow(
                icon: Icons.delete_outline,
                label: 'Delete',
                iconColor: AppColors.error,
                textColor: AppColors.error,
              ),
            ),
          ],
        ),
      ],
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

class _ArtworkDetailSheet extends StatelessWidget {
  final ArtworkModel artwork;
  const _ArtworkDetailSheet({required this.artwork});

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: 0.75,
    maxChildSize: 0.95,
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
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (artwork.imageUrls.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: artwork.imageUrls.first,
                height: 220,
                fit: BoxFit.fill,
              ),
            ),
          const SizedBox(height: 16),
          Text(
            artwork.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(
            'by ${artwork.artistName}',
            style: const TextStyle(color: AppColors.purple, fontSize: 14),
          ),
          const SizedBox(height: 12),
          _Row('Category', artwork.category),
          _Row('Medium', artwork.medium),
          _Row('Price', '₱${artwork.price.toStringAsFixed(2)}'),
          _Row('Status', artwork.status.toUpperCase()),
          if (artwork.dimensions != null)
            _Row('Dimensions', artwork.dimensions!),
          if (artwork.yearCreated != null)
            _Row('Year', '${artwork.yearCreated}'),
          _Row('Views', '${artwork.viewCount}'),
          const Divider(height: 20),
          const Text(
            'Description',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            artwork.description,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          if (artwork.adminNote != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Admin Note: ${artwork.adminNote}',
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  final String l, v;
  const _Row(this.l, this.v);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(
            l,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
