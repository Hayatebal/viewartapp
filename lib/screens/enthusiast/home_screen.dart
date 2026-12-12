import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/artwork_model.dart';
import '../../providers/favorites_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/artwork_card.dart';
import '../../widgets/cart_icon_button.dart';
import 'artwork_details_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerLeading(),
        title: const Text('ViewArt'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.pushNamed(context, '/browse'),
          ),
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/home'),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero banner
            Container(
              height: 180,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [AppColors.drawerBg, AppColors.purple],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Opacity(
                        opacity: 0.15,
                        child: Image.asset(
                          'assets/logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text(
                          'Discover Original Art',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Unique pieces by Filipino artists',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.khaki,
                            foregroundColor: AppColors.drawerBg,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () =>
                              Navigator.pushNamed(context, '/browse'),
                          child: const Text(
                            'Browse Gallery',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Featured artworks
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Featured Artworks',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/browse'),
                    child: const Text('See All'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<List<ArtworkModel>>(
              stream: FirestoreService.instance.streamVisibleArtworks(),
              builder: (ctx, snap) {
                final favorites = context.watch<FavoritesProvider>();
                final favoriteArtworkIds = favorites.favoriteArtworkIds;
                final artworks = (snap.data ?? [])
                    .where((a) => !a.isSold)
                    .take(6)
                    .toList();
                if (artworks.isEmpty) {
                  if (snap.connectionState == ConnectionState.waiting)
                    return const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  return const SizedBox(
                    height: 100,
                    child: Center(
                      child: Text(
                        'No artworks yet',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }
                return SizedBox(
                  height: 260,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: artworks.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, i) => SizedBox(
                      width: 160,
                      child: ArtworkCard(
                        artwork: artworks[i],
                        compact: true,
                        isFavorite: favoriteArtworkIds.contains(artworks[i].id),
                        onToggleFavorite: () => favorites.toggleFavorite(
                          artworks[i].id,
                          artworkTitle: artworks[i].title,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ArtworkDetailsScreen(artwork: artworks[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Art categories
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Browse by Category',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _CategoryTile(
                    'Paintings',
                    Icons.brush_outlined,
                    AppColors.purple,
                  ),
                  _CategoryTile(
                    'Drawings',
                    Icons.draw_outlined,
                    AppColors.khakiDark,
                  ),
                  _CategoryTile(
                    'Sculptures',
                    Icons.architecture_outlined,
                    AppColors.info,
                  ),
                  _CategoryTile(
                    'Digital',
                    Icons.computer_outlined,
                    AppColors.success,
                  ),
                  _CategoryTile(
                    'Photography',
                    Icons.camera_alt_outlined,
                    AppColors.warning,
                  ),
                  _CategoryTile(
                    'Mixed Media',
                    Icons.layers_outlined,
                    AppColors.error,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // New arrivals
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'New Arrivals',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<ArtworkModel>>(
              stream: FirestoreService.instance.streamVisibleArtworks(),
              builder: (ctx, snap) {
                final favorites = context.watch<FavoritesProvider>();
                final favoriteArtworkIds = favorites.favoriteArtworkIds;
                final artworks = (snap.data ?? []).reversed
                    .where((a) => !a.isSold)
                    .take(6)
                    .toList();
                if (artworks.isEmpty) return const SizedBox.shrink();
                return GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + MediaQuery.of(context).padding.bottom,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: 340,
                  ),
                  itemCount: artworks.length,
                  itemBuilder: (_, i) => ArtworkCard(
                    artwork: artworks[i],
                    compact: true,
                    isFavorite: favoriteArtworkIds.contains(artworks[i].id),
                    onToggleFavorite: () => favorites.toggleFavorite(
                      artworks[i].id,
                      artworkTitle: artworks[i].title,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ArtworkDetailsScreen(artwork: artworks[i]),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _CategoryTile(this.label, this.icon, this.color);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pushNamed(context, '/browse'),
    child: Container(
      width: 78,
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
