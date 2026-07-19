import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/firestore_service.dart';

class NotificationsProvider extends ChangeNotifier {
  final FirestoreService _fs = FirestoreService.instance;

  List<NotificationModel> _notifications = [];
  StreamSubscription<List<NotificationModel>>? _sub;
  String? _userId;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void init(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _sub?.cancel();
    _sub = _fs.streamUserNotifications(userId).listen((items) {
      _notifications = items;
      notifyListeners();
    });
  }

  Future<void> markRead(String notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      notifyListeners();
    }
    await _fs.markNotificationRead(notificationId);
  }

  Future<void> deleteNotification(String notificationId) async {
    _notifications.removeWhere((n) => n.id == notificationId);
    notifyListeners();
    await _fs.deleteNotification(notificationId);
  }

  Future<void> clearAll() async {
    if (_userId == null) return;
    _notifications = [];
    notifyListeners();
    await _fs.clearUserNotifications(_userId!);
  }

  void reset() {
    _sub?.cancel();
    _sub = null;
    _userId = null;
    _notifications = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
