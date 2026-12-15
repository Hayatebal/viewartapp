import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/artwork_model.dart';
import '../utils/app_colors.dart';

class ArtworkCard extends StatelessWidget {
  final ArtworkModel artwork;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final VoidCallback? onToggleFavorite;
  final bool isFavorite;
  final bool showStatus;
  final bool compact;
  final double? imageHeight;

  const ArtworkCard({
    super.key,
    required this.artwork,
    this.onTap,
    this.onAddToCart,
    this.onToggleFavorite,
    this.isFavorite = false,
    this.showStatus = false,
    this.compact = false,
    this.imageHeight,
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
              height: imageHeight ?? (compact ? 170 : 200),
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  artwork.imageUrls.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: artwork.imageUrls.first,
                          fit: BoxFit.fill,
                          placeholder: (context, url) => _shimmer(),
                          errorWidget: (context, url, error) => _placeholder(),
                        )
                      : _placeholder(),

                  if (showStatus)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _StatusBadge(artwork.status),
                    ),

                  if (onToggleFavorite != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: GestureDetector(
                        onTap: onToggleFavorite,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite
                                ? Colors.redAccent.shade100
                                : Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),

                  if (onAddToCart != null &&
                      !artwork.isAuction &&
                      artwork.isAvailable &&
                      !artwork.isSold)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: onAddToCart,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.add_shopping_cart_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),

                  if (artwork.isSold)
                    Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: const RotatedBox(
                        quarterTurns: 0,
                        child: Text(
                          "SOLD",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 3,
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
                  compact ? 5 : 8,
                  10,
                  compact ? 5 : 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      artwork.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: compact ? 14 : 15,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      artwork.artistName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11 : 12,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        artwork.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.khakiDark,
                        ),
                      ),
                    ],

                    const SizedBox(height: 6),

                    Text(
                      "₱${artwork.price.toStringAsFixed(2)}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.purple,
                        fontWeight: FontWeight.bold,
                        fontSize: compact ? 14 : 15,
                      ),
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
    color: AppColors.purpleSurface,
    child: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.palette_outlined, size: 48, color: AppColors.purpleLight),
          SizedBox(height: 8),
          Text(
            'Image pending',
            style: TextStyle(color: AppColors.purpleLight, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge(this.status);

  @override
  Widget build(BuildContext context) {
    Color bg;

    switch (status) {
      case 'approved':
        bg = AppColors.success;
        break;
      case 'rejected':
        bg = AppColors.error;
        break;
      default:
        bg = AppColors.warning;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
