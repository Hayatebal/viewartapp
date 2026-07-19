import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/firestore_service.dart';

/// Holds the current user's favorite artwork IDs.
class FavoritesProvider extends ChangeNotifier {
  final FirestoreService _fs = FirestoreService.instance;

  List<String> _favoriteArtworkIds = [];
  StreamSubscription<List<String>>? _sub;
  String? _userId;

  List<String> get favoriteArtworkIds => _favoriteArtworkIds;
  int get count => _favoriteArtworkIds.length;

  void init(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _sub?.cancel();
    _sub = _fs.streamFavoriteArtworkIds(userId).listen((ids) {
      _favoriteArtworkIds = ids;
      notifyListeners();
    });
  }

  Future<void> toggleFavorite(String artworkId, {required String artworkTitle}) async {
    if (_userId == null) return;
    final isFav = _favoriteArtworkIds.contains(artworkId);

    if (isFav) {
      _favoriteArtworkIds.remove(artworkId);
    } else {
      _favoriteArtworkIds.add(artworkId);
    }
    notifyListeners();

    try {
      if (isFav) {
        await _fs.removeFavorite(_userId!, artworkId);
        await _fs.addNotification(
          NotificationModel(
            id: '',
            userId: _userId!,
            title: 'Removed from Favorites',
            message: 'You removed "$artworkTitle" from your favorites.',
            type: 'favorites',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      } else {
        await _fs.addFavorite(_userId!, artworkId);
        await _fs.addNotification(
          NotificationModel(
            id: '',
            userId: _userId!,
            title: 'Added to Favorites',
            message: 'You saved "$artworkTitle" to your favorites.',
            type: 'favorites',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      }
    } catch (_) {
      if (isFav) {
        _favoriteArtworkIds.add(artworkId);
      } else {
        _favoriteArtworkIds.remove(artworkId);
      }
      notifyListeners();
      rethrow;
    }
  }

  void reset() {
    _sub?.cancel();
    _sub = null;
    _userId = null;
    _favoriteArtworkIds = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
