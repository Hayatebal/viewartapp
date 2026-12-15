import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/art_material_model.dart';
import '../../providers/cart_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/cart_icon_button.dart';
import '../../widgets/material_card.dart';
import 'art_material_details_screen.dart';

class ArtMaterialsScreen extends StatefulWidget {
  const ArtMaterialsScreen({super.key});
  @override
  State<ArtMaterialsScreen> createState() => _ArtMaterialsScreenState();
}

class _ArtMaterialsScreenState extends State<ArtMaterialsScreen> {
  String? _category;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Art Materials'),
        actions: [
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search materials...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _Chip(
                        'All',
                        _category == null,
                        () => setState(() => _category = null),
                      ),
                      ...AppConstants.materialCategories.map(
                        (c) => _Chip(
                          c,
                          _category == c,
                          () => setState(() => _category = c),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ArtMaterialModel>>(
              stream: FirestoreService.instance.streamMaterials(
                category: _category,
              ),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var list = snap.data ?? [];
                if (_search.isNotEmpty) {
                  list = list
                      .where(
                        (m) =>
                            m.name.toLowerCase().contains(_search) ||
                            m.brand.toLowerCase().contains(_search),
                      )
                      .toList();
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
                    childAspectRatio: 0.48,
                  ),
                  itemCount: list.length,
                  itemBuilder: (_, i) => MaterialCard(
                    material: list[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ArtMaterialDetailsScreen(material: list[i]),
                      ),
                    ),
                    onAddToCart: () async {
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

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Chip(this.label, this.selected, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.purple : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? AppColors.purple : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: selected ? Colors.white : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    ),
  );
}
