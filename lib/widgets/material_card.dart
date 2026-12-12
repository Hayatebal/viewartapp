import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/art_material_model.dart';
import '../utils/app_colors.dart';

class MaterialCard extends StatelessWidget {
  final ArtMaterialModel material;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final bool showActions;
  final bool compact;
  final double imageHeight;

  const MaterialCard({
    super.key,
    required this.material,
    this.onTap,
    this.onAddToCart,
    this.showActions = true,
    this.compact = false,
    this.imageHeight = 170,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: imageHeight,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  material.imageUrls.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: material.imageUrls.first,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => _shimmer(),
                          errorWidget: (context, url, error) => _placeholder(),
                        )
                      : _placeholder(),

                  if (material.stockQuantity <= 0)
                    Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: const Text(
                        "OUT OF\nSTOCK",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),

                  if (material.stockQuantity > 0 && material.stockQuantity <= 5)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "Only ${material.stockQuantity} left",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Flexible(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  10,
                  compact ? 4 : 10,
                  10,
                  compact ? 4 : 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      material.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    SizedBox(height: compact ? 1 : 3),

                    Text(
                      material.brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),

                    SizedBox(height: compact ? 1 : 5),

                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: compact ? 1 : 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.khakiLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        material.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.khakiDark,
                        ),
                      ),
                    ),

                    SizedBox(height: compact ? 1 : 8),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "₱${material.price.toStringAsFixed(2)}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.purple,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),

                        if (showActions && onAddToCart != null)
                          InkWell(
                            onTap: material.stockQuantity > 0
                                ? onAddToCart
                                : null,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: material.stockQuantity > 0
                                    ? AppColors.purple
                                    : Colors.grey,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add_shopping_cart,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmer() => Shimmer.fromColors(
    baseColor: AppColors.khakiLight,
    highlightColor: Colors.white,
    child: Container(color: AppColors.khakiLight),
  );

  Widget _placeholder() => Container(
    color: AppColors.khakiSurface,
    child: const Center(
      child: Icon(Icons.image_outlined, size: 50, color: AppColors.khaki),
    ),
  );
}
