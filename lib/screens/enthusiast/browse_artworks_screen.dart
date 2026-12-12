import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/artwork_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/artwork_card.dart';
import '../../widgets/cart_icon_button.dart';
import 'artwork_details_screen.dart';

class BrowseArtworksScreen extends StatefulWidget {
  const BrowseArtworksScreen({super.key});
  @override
  State<BrowseArtworksScreen> createState() => _BrowseArtworksScreenState();
}

class _BrowseArtworksScreenState extends State<BrowseArtworksScreen> {
  String _search = '';
  String? _category;
  String? _medium;
  double _minPrice = 0, _maxPrice = 100000;
  bool _showFilters = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Browse Artworks'),
        actions: [
          IconButton(
            icon: Icon(
              _showFilters ? Icons.filter_list_off : Icons.filter_list,
              color: Colors.white,
            ),
            onPressed: () => setState(() => _showFilters = !_showFilters),
          ),
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by title, artist...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          if (_showFilters)
            _FilterPanel(
              category: _category,
              medium: _medium,
              minPrice: _minPrice,
              maxPrice: _maxPrice,
              onCategoryChanged: (v) => setState(() => _category = v),
              onMediumChanged: (v) => setState(() => _medium = v),
              onPriceChanged: (min, max) => setState(() {
                _minPrice = min;
                _maxPrice = max;
              }),
            ),
          Expanded(
            child: StreamBuilder<List<ArtworkModel>>(
              stream: FirestoreService.instance.streamVisibleArtworks(
                category: _category,
              ),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                var list = snap.data ?? [];
                if (_search.isNotEmpty)
                  list = list
                      .where(
                        (a) =>
                            a.title.toLowerCase().contains(_search) ||
                            a.artistName.toLowerCase().contains(_search),
                      )
                      .toList();
                if (_medium != null)
                  list = list.where((a) => a.medium == _medium).toList();
                list = list
                    .where((a) => a.price >= _minPrice && a.price <= _maxPrice)
                    .toList();

                if (list.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: AppColors.border,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No artworks found',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Try different filters',
                          style: TextStyle(color: AppColors.textHint),
                        ),
                      ],
                    ),
                  );
                }
                final favorites = ctx.watch<FavoritesProvider>();
                final favoriteArtworkIds = favorites.favoriteArtworkIds;
                return GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + MediaQuery.of(context).padding.bottom,
                  ),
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
                      context,
                      MaterialPageRoute(
                        builder: (_) => ArtworkDetailsScreen(artwork: list[i]),
                      ),
                    ),
                    onAddToCart: () {
                      // Immediate UI confirmation for optimistic add-to-cart
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Added artwork to cart'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                      // Perform add in background; provider will rollback on failure
                      context
                          .read<CartProvider>()
                          .addArtwork(list[i])
                          .catchError((e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to add to cart: $e'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          });
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  final String? category, medium;
  final double minPrice, maxPrice;
  final void Function(String?) onCategoryChanged, onMediumChanged;
  final void Function(double, double) onPriceChanged;

  const _FilterPanel({
    required this.category,
    required this.medium,
    required this.minPrice,
    required this.maxPrice,
    required this.onCategoryChanged,
    required this.onMediumChanged,
    required this.onPriceChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surface,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Filters', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                initialValue: category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All')),
                  ...AppConstants.artCategories.map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: onCategoryChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String?>(
                initialValue: medium,
                decoration: const InputDecoration(
                  labelText: 'Medium',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All')),
                  ...AppConstants.artMediums.map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text(m, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: onMediumChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Price: ₱${minPrice.toInt()} – ₱${maxPrice.toInt()}',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        RangeSlider(
          values: RangeValues(minPrice, maxPrice),
          min: 0,
          max: 100000,
          divisions: 100,
          onChanged: (v) => onPriceChanged(v.start, v.end),
        ),
      ],
    ),
  );
}
