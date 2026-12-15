import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/artwork_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/artwork_card.dart';
import '../../widgets/cart_icon_button.dart';
import 'add_artwork_screen.dart';

class MyArtworksScreen extends StatefulWidget {
  const MyArtworksScreen({super.key});
  @override
  State<MyArtworksScreen> createState() => _MyArtworksScreenState();
}

class _MyArtworksScreenState extends State<MyArtworksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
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
    final user = context.watch<AuthProvider>().userModel;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackToLandingLeading(),
          title: const Text('My Artworks'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final uid = user.uid;
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('My Artworks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border_outlined),
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
          ),
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.khaki,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Approved'),
            Tab(text: 'Pending'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddArtworkScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<ArtworkModel>>(
        stream: FirestoreService.instance.streamArtistArtworks(uid),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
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
                      'Failed to load artworks',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snap.error.toString(),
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
          final all = snap.data ?? [];
          final pendingCount = all.where((a) => a.status == 'pending').length;
          return Column(
            children: [
              if (pendingCount > 0)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(8, 4, 4, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'You have $pendingCount artwork${pendingCount == 1 ? '' : 's'} waiting for admin approval.',
                        style: const TextStyle(
                          color: AppColors.khakiDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Pending artwork stays in My Artworks. Check the Pending tab if it seems to disappear from the Approved view.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tab,
                  children: [
                    _Grid(
                      artworks: all,
                      onTap: (a) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddArtworkScreen(artwork: a),
                        ),
                      ),
                    ),
                    _Grid(
                      artworks: all
                          .where((a) => a.status == 'approved')
                          .toList(),
                      onTap: (a) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddArtworkScreen(artwork: a),
                        ),
                      ),
                    ),
                    _Grid(
                      artworks: all
                          .where((a) => a.status == 'pending')
                          .toList(),
                      onTap: (a) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddArtworkScreen(artwork: a),
                        ),
                      ),
                    ),
                    _Grid(
                      artworks: all
                          .where((a) => a.status == 'rejected')
                          .toList(),
                      onTap: (a) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddArtworkScreen(artwork: a),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  final List<ArtworkModel> artworks;
  final void Function(ArtworkModel) onTap;
  const _Grid({required this.artworks, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (artworks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.palette_outlined, size: 64, color: AppColors.border),
              SizedBox(height: 12),
              Text(
                'No artworks here',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }
    final bottom = MediaQuery.of(context).padding.bottom;
    return GridView.builder(
      key: const PageStorageKey('artist-my-artworks-grid'),
      padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + bottom),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.68,
      ),
      itemCount: artworks.length,
      itemBuilder: (_, i) => ArtworkCard(
        artwork: artworks[i],
        compact: true,
        showStatus: true,
        onTap: () => onTap(artworks[i]),
      ),
    );
  }
}
