import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/artwork_model.dart';
import '../../providers/favorites_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';
import 'artwork_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final favoriteIds = favorites.favoriteArtworkIds;

    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: Text('Favorites (${favoriteIds.length})'),
      ),
      body: favoriteIds.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border_outlined,
                    size: 80,
                    color: AppColors.border,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No favorites yet',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap ♥ on any artwork to save it here',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                ],
              ),
            )
          : StreamBuilder<List<ArtworkModel>>(
              stream: FirestoreService.instance.streamVisibleArtworks(),
              builder: (ctx, snap) {
                final favoritesList = (snap.data ?? [])
                    .where((a) => favoriteIds.contains(a.id))
                    .toList();
                if (favoritesList.isEmpty && !snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (favoritesList.isEmpty) {
                  return const Center(
                    child: Text(
                      'Your saved artworks are no longer available',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                  itemCount: favoritesList.length,
                  itemBuilder: (_, i) => _FavoriteCard(
                    artwork: favoritesList[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ArtworkDetailsScreen(artwork: favoritesList[i]),
                      ),
                    ),
                    onRemove: () => favorites.toggleFavorite(
                      favoritesList[i].id,
                      artworkTitle: favoritesList[i].title,
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final ArtworkModel artwork;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _FavoriteCard({
    required this.artwork,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        elevation: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CachedNetworkImage(
                      imageUrl: artwork.imageUrls.isNotEmpty
                          ? artwork.imageUrls.first
                          : '',
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: AppColors.shimmerBase),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.surface,
                        child: const Icon(
                          Icons.image_outlined,
                          color: AppColors.border,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: onRemove,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.red,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                  if (artwork.isSold)
                    Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: const Text(
                        'SOLD',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    artwork.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    artwork.artistName,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '₱${artwork.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.khakiDark,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
