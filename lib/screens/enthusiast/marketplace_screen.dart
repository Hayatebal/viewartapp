import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/art_material_model.dart';
import '../../models/artwork_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/artwork_card.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/material_card.dart';
import 'art_material_details_screen.dart';
import 'artwork_details_screen.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});
  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  String _artworkSearch = '';
  String? _artworkCategory;
  String _sort = 'newest';
  String? _materialCategory;
  String _materialSort = 'newest';
  late Stream<List<ArtworkModel>> _artworksStream;
  late Stream<List<ArtMaterialModel>> _materialsStream;

  @override
  void initState() {
    super.initState();
    _artworksStream = FirestoreService.instance.streamVisibleArtworks();
    _materialsStream = FirestoreService.instance.streamMaterials();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: const BackToLandingLeading(),
          title: const Text('Marketplace'),
          actions: [
            CartIconButton(
              onPressed: () => Navigator.pushNamed(context, '/cart'),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: AppColors.khaki,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: [
              Tab(text: 'Artworks'),
              Tab(text: 'Materials'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildArtworkTab(context), _buildMaterialsTab(context)],
        ),
      ),
    );
  }

  Widget _buildArtworkTab(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search artworks, artists...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) =>
                    setState(() => _artworkSearch = v.toLowerCase()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _artworkCategory,
                      isDense: true,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text(
                            'All Categories',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...AppConstants.artCategories.map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _artworkCategory = value;
                          _artworksStream = FirestoreService.instance
                              .streamVisibleArtworks(category: value);
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _sort,
                      isDense: true,
                      isExpanded: true,
                      selectedItemBuilder: (_) => const [
                        Text(
                          'Newest',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Low → High',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'High → Low',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Most Viewed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Sort by',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'newest',
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: 'price_asc',
                          child: Text('Price: Low→High'),
                        ),
                        DropdownMenuItem(
                          value: 'price_desc',
                          child: Text('Price: High→Low'),
                        ),
                        DropdownMenuItem(
                          value: 'popular',
                          child: Text('Most Viewed'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _sort = v!),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<ArtworkModel>>(
            stream: _artworksStream,
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting &&
                  !snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              var list = snap.data ?? [];
              if (_artworkSearch.isNotEmpty) {
                list = list
                    .where(
                      (a) =>
                          a.title.toLowerCase().contains(_artworkSearch) ||
                          a.artistName.toLowerCase().contains(_artworkSearch),
                    )
                    .toList();
              }
              switch (_sort) {
                case 'price_asc':
                  list = [...list]..sort((a, b) => a.price.compareTo(b.price));
                  break;
                case 'price_desc':
                  list = [...list]..sort((a, b) => b.price.compareTo(a.price));
                  break;
                case 'popular':
                  list = [...list]
                    ..sort((a, b) => b.viewCount.compareTo(a.viewCount));
                  break;
              }
              if (list.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 64,
                        color: AppColors.border,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No artworks found',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }
              final favorites = ctx.watch<FavoritesProvider>();
              final favoriteArtworkIds = favorites.favoriteArtworkIds;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 4, 0),
                    child: Text(
                      '${list.length} artwork${list.length == 1 ? '' : 's'} available',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 290,
                          ),
                      itemCount: list.length,
                      itemBuilder: (_, i) => ArtworkCard(
                        artwork: list[i],
                        compact: true,
                        imageHeight: 200,
                        isFavorite: favoriteArtworkIds.contains(list[i].id),
                        onToggleFavorite: () => favorites.toggleFavorite(
                          list[i].id,
                          artworkTitle: list[i].title,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ArtworkDetailsScreen(artwork: list[i]),
                          ),
                        ),
                        onAddToCart: () async {
                          try {
                            await context.read<CartProvider>().addArtwork(
                              list[i],
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Added artwork to cart'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to add to cart: $e'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialsTab(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _materialCategory,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'All Categories',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...AppConstants.materialCategories.map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _materialCategory = value;
                      _materialsStream = FirestoreService.instance
                          .streamMaterials(category: value);
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _materialSort,
                  isDense: true,
                  isExpanded: true,
                  selectedItemBuilder: (_) => const [
                    Text(
                      'Newest',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Low → High',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'High → Low',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('A → Z', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Sort by',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'newest', child: Text('Newest')),
                    DropdownMenuItem(
                      value: 'price_asc',
                      child: Text('Price: Low → High'),
                    ),
                    DropdownMenuItem(
                      value: 'price_desc',
                      child: Text('Price: High → Low'),
                    ),
                    DropdownMenuItem(
                      value: 'name_asc',
                      child: Text('Name: A → Z'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _materialSort = value);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ArtMaterialModel>>(
            stream: _materialsStream,
            builder: (ctx, snap) {
              if (snap.hasError) {
                return Center(
                  child: Text(
                    'Could not load materials: ${snap.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                );
              }
              if (snap.connectionState == ConnectionState.waiting &&
                  !snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              var list = snap.data ?? [];
              switch (_materialSort) {
                case 'price_asc':
                  list = [...list]..sort((a, b) => a.price.compareTo(b.price));
                  break;
                case 'price_desc':
                  list = [...list]..sort((a, b) => b.price.compareTo(a.price));
                  break;
                case 'name_asc':
                  list = [...list]
                    ..sort(
                      (a, b) =>
                          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                    );
                  break;
              }
              if (list.isEmpty) {
                return const Center(
                  child: Text(
                    'No materials found',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                );
              }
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
                  mainAxisExtent: 320,
                ),
                itemCount: list.length,
                itemBuilder: (_, i) => MaterialCard(
                  material: list[i],
                  compact: true,
                  imageHeight: 190,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ArtMaterialDetailsScreen(material: list[i]),
                    ),
                  ),
                  onAddToCart: list[i].stockQuantity > 0
                      ? () async {
                          try {
                            await context.read<CartProvider>().addMaterial(
                              list[i],
                            );
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Added to cart'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          } catch (e) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text('Failed to add to cart: $e'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        }
                      : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
