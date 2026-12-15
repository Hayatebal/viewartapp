import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/bid_model.dart';
import '../../models/artwork_model.dart';
import '../../providers/auth_provider.dart';
import '../../screens/enthusiast/artwork_details_screen.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class BidsScreen extends StatefulWidget {
  const BidsScreen({super.key});
  @override
  State<BidsScreen> createState() => _BidsScreenState();
}

class _BidsScreenState extends State<BidsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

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

  Future<List<_BidWithArtwork>> _decorateBids(List<BidModel> bids) async {
    final artworkFutures = bids
        .map((b) => FirestoreService.instance.getArtwork(b.artworkId))
        .toList();
    final artworks = await Future.wait(artworkFutures);
    return List.generate(
      bids.length,
      (index) => _BidWithArtwork(bid: bids[index], artwork: artworks[index]),
    );
  }

  bool _matchesStatus(_BidWithArtwork item, String status, String userId) {
    final artwork = item.artwork;
    if (artwork == null || !artwork.isAuction || artwork.auctionEndAt == null) {
      return status == 'active';
    }

    final ended = !artwork.auctionEndAt!.isAfter(DateTime.now());
    final isWinner = artwork.highestBidderId == userId;

    return switch (status) {
      'active' => !ended,
      'won' => ended && isWinner,
      'lost' => ended && !isWinner,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().userModel?.uid;
    if (uid == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackToLandingLeading(),
          title: const Text('My Bids'),
        ),
        body: const Center(child: Text('Please sign in to view your bids')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('My Bids'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.khaki,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Won'),
            Tab(text: 'Lost'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _BidStatusTab(
            status: 'active',
            userId: uid,
            decorateBids: _decorateBids,
            matcher: _matchesStatus,
          ),
          _BidStatusTab(
            status: 'won',
            userId: uid,
            decorateBids: _decorateBids,
            matcher: _matchesStatus,
          ),
          _BidStatusTab(
            status: 'lost',
            userId: uid,
            decorateBids: _decorateBids,
            matcher: _matchesStatus,
          ),
        ],
      ),
    );
  }
}

class _BidStatusTab extends StatelessWidget {
  final String status;
  final String userId;
  final Future<List<_BidWithArtwork>> Function(List<BidModel>) decorateBids;
  final bool Function(_BidWithArtwork, String, String) matcher;

  const _BidStatusTab({
    required this.status,
    required this.userId,
    required this.decorateBids,
    required this.matcher,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BidModel>>(
      stream: FirestoreService.instance.streamUserBids(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 72,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Failed to load bids',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        final bids = snapshot.data ?? [];
        if (bids.isEmpty) {
          return _emptyState();
        }

        return FutureBuilder<List<_BidWithArtwork>>(
          future: decorateBids(bids),
          builder: (context, decorateSnap) {
            if (decorateSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = decorateSnap.data ?? [];
            final filtered = items
                .where((item) => matcher(item, status, userId))
                .toList();
            if (filtered.isEmpty) {
              return _emptyState();
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _BidCard(item: filtered[index], status: status),
            );
          },
        );
      },
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.gavel_outlined, size: 72, color: AppColors.border),
          const SizedBox(height: 16),
          Text(
            status == 'active'
                ? 'No active bids'
                : status == 'won'
                ? 'No winning bids yet'
                : 'No lost bids',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Browse auctions and place bids from the Marketplace.',
            style: TextStyle(color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _BidCard extends StatelessWidget {
  final _BidWithArtwork item;
  final String status;
  const _BidCard({required this.item, required this.status});

  @override
  Widget build(BuildContext context) {
    final bid = item.bid;
    final artwork = item.artwork;
    final currentBid = artwork?.currentBid ?? bid.amount;
    final endsAt = artwork?.auctionEndAt ?? bid.createdAt;
    final statusColor = status == 'won'
        ? AppColors.success
        : status == 'lost'
        ? AppColors.error
        : AppColors.purple;
    final statusIcon = status == 'won'
        ? Icons.emoji_events_outlined
        : status == 'lost'
        ? Icons.close_outlined
        : Icons.gavel_outlined;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    artwork?.title ?? bid.artworkTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (artwork != null) ...[
              Text(
                'by ${artwork.artistName}',
                style: const TextStyle(color: AppColors.purple, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _BidStat(
                    'Your Bid',
                    '₱${bid.amount.toStringAsFixed(2)}',
                    AppColors.purple,
                  ),
                ),
                Expanded(
                  child: _BidStat(
                    'Current Bid',
                    '₱${currentBid.toStringAsFixed(2)}',
                    AppColors.khakiDark,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ends',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),
                      Text(
                        status == 'active'
                            ? _timeLeft(endsAt)
                            : DateFormat('MMM d').format(endsAt),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: status == 'active'
                              ? AppColors.warning
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (artwork != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => _openArtwork(context),
                  child: Text(
                    status == 'active'
                        ? 'View Auction'
                        : status == 'won' && !artwork.isSold
                        ? 'Complete Checkout'
                        : 'View Details',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _timeLeft(DateTime endsAt) {
    final diff = endsAt.difference(DateTime.now());
    if (diff.inDays > 0) return '${diff.inDays}d ${diff.inHours % 24}h left';
    if (diff.inHours > 0) {
      return '${diff.inHours}h ${diff.inMinutes % 60}m left';
    }
    return '${diff.inMinutes}m left';
  }

  void _openArtwork(BuildContext context) {
    if (item.artwork == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ArtworkDetailsScreen(artwork: item.artwork!),
      ),
    );
  }
}

class _BidStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BidStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textHint),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _BidWithArtwork {
  final BidModel bid;
  final ArtworkModel? artwork;

  _BidWithArtwork({required this.bid, required this.artwork});
}
