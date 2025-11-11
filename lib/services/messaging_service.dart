import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:final_cc/models/app_user.dart';

enum NotificationAccess { unknown, needsRequest, granted, blocked }

class MessagingService extends ChangeNotifier {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  NotificationAccess _access = NotificationAccess.unknown;
  String? _lastError;

  NotificationAccess get access => _access;
  String? get lastError => _lastError;
  bool get isGranted => _access == NotificationAccess.granted;

  Future<void> initForUser(AppUser user) async {
    try {
      // On web: do not auto-prompt. Read current settings and let UI ask the user.
      // On mobile/desktop: request permission up-front.
      if (kIsWeb) {
        final settings = await _messaging.getNotificationSettings();
        _mapSettings(settings);
      } else {
        final settings = await _messaging.requestPermission();
        _mapSettings(settings);
      }

      // Set foreground message handler (simple log for now)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint(
            'FCM foreground message: ${message.messageId} - ${message.notification?.title}');
      });

      // Get token if allowed. On web this requires firebase-messaging-sw.js and a VAPID key configured in Console.
      if (_access == NotificationAccess.granted) {
        final token = await _messaging.getToken();
        debugPrint('FCM token: $token');
        if (token != null && token.isNotEmpty) {
          await _saveToken(userId: user.id, token: token);
        }
      }

      // Subscribe admins/staff to topic on mobile platforms only
      if (!kIsWeb &&
          (user.role == UserRole.admin || user.role == UserRole.staff)) {
        await _messaging.subscribeToTopic('admin-expiry-alerts');
      }
    } catch (e) {
      _lastError = e.toString();
      debugPrint('Messaging init error: $e');
      notifyListeners();
    }
  }

  Future<void> requestPermissionFromUser({String? userId}) async {
    try {
      final settings = await _messaging.requestPermission();
      _mapSettings(settings);
      if (_access == NotificationAccess.granted) {
        final token = await _messaging.getToken();
        if (token != null && token.isNotEmpty) {
          if (userId != null && userId.isNotEmpty) {
            await _saveToken(userId: userId, token: token);
          }
        }
      }
    } on FirebaseException catch (e) {
      // Handle web-specific blocked state gracefully
      if (e.code == 'permission-blocked') {
        _access = NotificationAccess.blocked;
        _lastError = e.message;
        debugPrint('Notifications permission is blocked by the browser.');
        notifyListeners();
        return;
      }
      _lastError = e.toString();
      debugPrint('Permission request error: $e');
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('Permission request error: $e');
      notifyListeners();
    }
  }

  Future<void> _saveToken(
      {required String userId, required String token}) async {
    try {
      final fcmRef = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('fcm_tokens')
          .doc(token);
      await fcmRef.set({
        'createdAt': FieldValue.serverTimestamp(),
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'active': true,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Failed saving FCM token: $e');
    }
  }

  void _mapSettings(NotificationSettings settings) {
    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        _access = NotificationAccess.granted;
        break;
      case AuthorizationStatus.denied:
        _access =
            kIsWeb ? NotificationAccess.blocked : NotificationAccess.blocked;
        break;
      case AuthorizationStatus.notDetermined:
        _access = NotificationAccess.needsRequest;
        break;
    }
    notifyListeners();
  }
}
