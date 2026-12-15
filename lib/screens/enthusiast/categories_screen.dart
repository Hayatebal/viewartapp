import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/artwork_model.dart';
import '../../providers/favorites_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/artwork_card.dart';
import 'artwork_details_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedCategory ?? 'Categories'),
        leading: _selectedCategory != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selectedCategory = null),
              )
            : const BackToLandingLeading(),
      ),
      body: _selectedCategory == null
          ? _CategoriesGrid(
              onSelect: (c) => setState(() => _selectedCategory = c),
            )
          : _CategoryArtworks(category: _selectedCategory!),
    );
  }
}

class _CategoriesGrid extends StatelessWidget {
  final void Function(String) onSelect;
  const _CategoriesGrid({required this.onSelect});

  static const _categoryIcons = <String, IconData>{
    'Paintings': Icons.brush_outlined,
    'Drawings': Icons.draw_outlined,
    'Sculptures': Icons.architecture_outlined,
    'Digital Art': Icons.computer_outlined,
    'Photography': Icons.camera_alt_outlined,
    'Mixed Media': Icons.layers_outlined,
    'Printmaking': Icons.print_outlined,
    'Ceramics': Icons.water_outlined,
    'Textile Art': Icons.texture_outlined,
    'Installations': Icons.view_in_ar_outlined,
  };

  static const _categoryColors = <String, Color>{
    'Paintings': AppColors.purple,
    'Drawings': AppColors.khakiDark,
    'Sculptures': AppColors.info,
    'Digital Art': AppColors.success,
    'Photography': AppColors.warning,
    'Mixed Media': AppColors.error,
    'Printmaking': Color(0xFF8B6914),
    'Ceramics': Color(0xFF6B8E9F),
    'Textile Art': Color(0xFF9B6B9B),
    'Installations': Color(0xFF5B8B6B),
  };

  @override
  Widget build(BuildContext context) {
    final categories = AppConstants.artCategories;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.drawerBg, AppColors.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Browse by Category',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${categories.length} categories · Artworks & Materials',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.0,
            ),
            itemCount: categories.length,
            itemBuilder: (_, i) {
              final cat = categories[i];
              final color =
                  _CategoriesGrid._categoryColors[cat] ?? AppColors.purple;
              final icon =
                  _CategoriesGrid._categoryIcons[cat] ?? Icons.palette_outlined;
              return GestureDetector(
                onTap: () => onSelect(cat),
                child: Container(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -10,
                        bottom: -10,
                        child: Icon(
                          icon,
                          size: 70,
                          color: color.withValues(alpha: 0.08),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(icon, color: color, size: 22),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              cat,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: color,
                                fontSize: 14,
                              ),
                            ),
                            StreamBuilder<List<ArtworkModel>>(
                              stream: FirestoreService.instance
                                  .streamVisibleArtworks(category: cat),
                              builder: (_, snap) => Text(
                                '${snap.data?.length ?? 0} artworks',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryArtworks extends StatelessWidget {
  final String category;
  const _CategoryArtworks({required this.category});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final favoriteArtworkIds = favorites.favoriteArtworkIds;
    return StreamBuilder<List<ArtworkModel>>(
      stream: FirestoreService.instance.streamVisibleArtworks(
        category: category,
      ),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.palette_outlined, size: 64, color: AppColors.border),
                SizedBox(height: 12),
                Text(
                  'No artworks in this category',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.66,
          ),
          itemCount: list.length,
          itemBuilder: (_, i) => ArtworkCard(
            artwork: list[i],
            compact: true,
            isFavorite: favoriteArtworkIds.contains(list[i].id),
            onToggleFavorite: () => favorites.toggleFavorite(
              list[i].id,
              artworkTitle: list[i].title,
            ),
            onTap: () => Navigator.push(
              ctx,
              MaterialPageRoute(
                builder: (_) => ArtworkDetailsScreen(artwork: list[i]),
              ),
            ),
          ),
        );
      },
    );
  }
}
